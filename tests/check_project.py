"""Dependency-free integrity and reconciliation checks. Run with python tests/check_project.py."""
import csv
import json
from collections import Counter
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
p = ROOT / "powerbi"


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def records(name):
    with (ROOT / "data" / (name + ".csv")).open(encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


report = p / load(p / "SupplyChain.pbip")["artifacts"][0]["report"]["path"]
model_dir = report / load(report / "definition.pbir")["datasetReference"]["byPath"]["path"]
model = load(model_dir / "model.bim")["model"]
fields = {}
for t in model["tables"]:
    fields[t["name"]] = {k: {f["name"] for f in t.get(k.lower()+"s", [])} for k in ("Measure", "Column")}
    pq = (p / "queries" / (t["name"] + ".pq")).read_text(encoding="utf-8")
    assert pq.splitlines() == t["partitions"][0]["source"]["expression"]
for param in model["expressions"]:
    assert param["expression"] == (p / "queries" / (param["name"] + ".pq")).read_text(encoding="utf-8").strip()
for rel in model["relationships"]:
    for end in ["from", "to"]:
        assert rel[end+"Column"] in fields[rel[end+"Table"]]["Column"]
for pkg in load(report / "definition/report.json")["resourcePackages"]:
    for item in pkg["items"]:
        assert (report / "StaticResources" / pkg["name"] / item["path"]).exists()

pages = report / "definition/pages"
order = load(pages / "pages.json")["pageOrder"]
assert len(order) == 4 and len(model["relationships"]) == 4
visuals = 0
for pg in order:
    page = load(pages / pg / "page.json")
    boxes = []
    for file in (pages / pg).rglob("visual.json"):
        visual = load(file)
        visuals += 1
        assert file.parent.name == visual["name"]
        pos = visual["position"]
        x, y, w, h = (pos[i] for i in ["x", "y", "width", "height"])
        assert 0 <= x < x+w <= page["width"] and 0 <= y < y+h <= page["height"]
        for x0, y0, w0, h0 in boxes:
            assert x+w <= x0 or x0+w0 <= x or y+h <= y0 or y0+h0 <= y, file
        boxes.append((x,y,w,h))
        vis = visual["visual"]
        if vis["visualType"] == "textbox":
            continue
        q = vis["query"]["queryState"]
        for role in q.values():
            for projection in role["projections"]:
                for kind, item in projection["field"].items():
                    entity = item["Expression"]["SourceRef"]["Entity"]
                    assert item["Property"] in fields[entity][kind], projection

annual = records("annual")
assert [int(r["period_end"][:4]) for r in annual] == list(range(2016, 2026))
for r in annual:
    assert abs(int(r["stock_m"]) - sum(int(r[c]) for c in ("goods_m","raw_m","advances_m"))) <= 1
b, a = annual[-2:]
def average(col):
    return (int(a[col])+int(b[col]))/2
days = (date.fromisoformat(a["period_end"]) - date.fromisoformat(b["period_end"])).days
cost = int(a["cogs_m"])
dio = average("stock_m") * days / cost
dso = average("ar_m") * days / int(a["sales_m"])
dpo = average("ap_m") * days / cost
assert round(dio,1)==104.1 and round(dio+dso-dpo,1)==111.4
assert round(3*cost/days,1)==372.3
palm = records("palm")
assert len(palm)==6 and round(float(palm[-1]["oil_cert_pct"])-float(palm[-2]["oil_cert_pct"]),1)==-18.9
mills = records("mills_my")
assert len(mills)==len({(r["period_end"], r["mill_id"]) for r in mills})==914
assert len({r["state"] for r in mills})==12
assert Counter(r["source_key"] for r in mills)=={"h125":456,"h225":458}
assert Counter(r["source_key"] for r in mills if r["certified"]=="1")=={"h125":135,"h225":138}
print(f"Passed {len(order)} pages, {visuals} visuals, {sum(len(t['Measure']) for t in fields.values())} measures and all snapshot checks.")

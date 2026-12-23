"""Rebuild the numeric BASF extracts. Run from the project root with --output staging."""
import argparse
import csv
import re
from pathlib import Path
from urllib.request import urlopen

from bs4 import BeautifulSoup

ROOT = Path(__file__).resolve().parents[1]
YEARS = (2017, 2019, 2021, 2023, 2025)
SOURCES = {}
for y in YEARS:
    base = f"https://report.basf.com/{y}/en/financial-statements/"
    folder = {2017: "notes-on-balance-sheet/", 2019: "notes-to-the-balance-sheet/"}.get(y, "")
    SOURCES[f"inv{y}"] = base + f"notes/{folder}inventories.html"
    SOURCES[f"bal{y}"] = base + "balance-sheet.html"
    SOURCES[f"pl{y}"] = base + "statement-of-income.html"
SOURCES.update({
    "raw2021": "https://report.basf.com/2021/en/managements-report/sustainability-along-the-value-chain/responsible-procurement/raw-materials.html",
    "raw2023": "https://report.basf.com/2023/en/combined-managements-report/environmental-social-governance/environmental/raw-materials.html",
    "e42025": "https://report.basf.com/2025/en/combined-managements-report/consolidated-sustainability-statement/environment/e4-biodiversity-and-ecosystems.html",
    "h125": "https://care360.basf.com/dam/jcr:cab1cd82-3899-4c63-906f-dad122ba664a/care360/de/sustainable-palm-oil/BASF-Mill-LIst-H1-2025-send-public.pdf?vid=VW0VTqMOTZ0bkqKf4WJCkL5IeF5hUAVV",
    "h225": "https://care360.basf.com/dam/jcr:92530cf4-daec-4cc7-a70f-6a653e25aea9/care360/de/sustainable-palm-oil/BASF-Mill-LIst-H2-2025-send-public.pdf?vid=f26WR8wPaysQWiBkisJIkWtSpKz7gzQj",
})


def source(key, cache):
    if cache and (cache / key).exists():
        return (cache / key).read_bytes()
    with urlopen(SOURCES[key], timeout=60) as result:
        return result.read()


def rows(key, cache):
    doc = BeautifulSoup(source(key, cache), "html.parser")
    for tr in doc.select("tr"):
        cells = [" ".join(c.get_text(" ", strip=True).replace("\xad", "").split())
                 for c in tr.select("th,td")]
        if cells:
            yield cells


def pair(table, label, comparative=False):
    hits = [r for r in table if r[0].lower().startswith(label)]
    if len(hits) != 1:
        raise ValueError(f"Ambiguous row {label}: {hits}")
    # The 2019 income statement has current, restated prior, original prior.
    selected = hits[0][-3:-1] if comparative else hits[0][-2:]
    result = []
    for cell in selected:
        if not re.fullmatch(r"[(–−-]?[\d,]+\)?", cell):
            raise ValueError(f"Invalid EUR million amount: {cell}")
        result.append(int(re.sub(r"\D", "", cell)))  # Positive expense magnitude
    return result


def financials(cache):
    for year in YEARS:
        inv, bal, pl = (list(rows(f"{prefix}{year}", cache)) for prefix in ("inv", "bal", "pl"))
        total = pair(bal, "inventories")
        if pair(inv, "inventories") != total:
            raise ValueError(f"Balance sheet vs note mismatch in report {year}")
        fields = [pair(pl, "sales revenue", year == 2019), pair(pl, "cost of sales", year == 2019),
                  total, pair(inv, "raw materials"), pair(inv, "work"),
                  pair(inv, "advance payments"), pair(bal, "accounts receivable, trade"),
                  pair(bal, "accounts payable, trade")]
        for i in (1, 0):
            yield [f"{year-i}-12-31", *[x[i] for x in fields], year]


def mill_rows(cache):
    for key, dt, expected in [("h125", "2025-06-30", 456), ("h225", "2025-12-31", 458)]:
        if cache and (cache / (key + ".txt")).exists():
            text = (cache / (key + ".txt")).read_text(encoding="utf-8")
        else:
            import pymupdf
            with pymupdf.open(stream=source(key, cache), filetype="pdf") as pdf:
                text = "\n".join(" ".join(w[4] for w in page.get_text("words", sort=True))
                                 for page in pdf)
        records = {}
        for row in re.split(r"(?=PO\d{8,})", " ".join(text.split())):
            match = re.search(r"^(PO\d{8,}).*?Malaysia\s*(Negeri Sembilan|Pulau Pinang|[A-Za-z]+)\s+.*?(Not )?RSPO Certified", row)
            if not match:
                continue
            mid, state, uncertified = match.groups()
            state = {"Trengganu": "Terengganu"}.get(state, state)
            if mid in records:
                raise ValueError(f"Duplicate {mid} in {key}")
            records[mid] = [dt, mid, state, int(not uncertified), key]
        if len(records) != expected or sum(x[3] for x in records.values()) != (135 if key == "h125" else 138):
            raise ValueError(f"Review {key} layout before replacing the checked snapshot")
        yield from (records[mid] for mid in sorted(records))


def save(path, header, data):
    with path.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.writer(fh, lineterminator="\n")
        writer.writerow(header.split(","))
        writer.writerows(data)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cache", type=Path, help="Optional folder of HTML by source key and mill text by key.txt")
    parser.add_argument("--output", type=Path, default=ROOT / "staging")
    parser.add_argument("--finance-only", action="store_true")
    args = parser.parse_args()
    args.output.mkdir(exist_ok=True, parents=True)
    fin = list(financials(args.cache))
    save(args.output / "annual.csv", "period_end,sales_m,cogs_m,stock_m,raw_m,goods_m,advances_m,ar_m,ap_m,report_year", fin)
    save(args.output / "sources.csv", "source_key,url", SOURCES.items())
    if not args.finance_only:
        mills = list(mill_rows(args.cache))
        save(args.output / "mills_my.csv", "period_end,mill_id,state,certified,source_key", mills)
    print(f"Extracts written to {args.output}. The six narrative palm observations are curated separately.")


if __name__ == "__main__":
    main()

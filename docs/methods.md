# Data lineage and interpretation

## Scope

BASF Group annual financials, global palm sourcing and Malaysian mill disclosures answer different questions. A financial year connects them in time. The data cannot assign group inventory to a particular state, mill or raw material. The public disclosures contain no order-level delivery dates, agreed lead times, backorders or stockouts. No simulated transactions or supplier performance ratings were added.

## Source register

The [source index](../data/sources.csv) resolves every key to an original BASF disclosure. Each financial record points to three keys through its report year. The balance sheet provides inventory, trade receivables and trade payables. The inventory note provides the breakdown, and the income statement provides sales and cost of sales.

| Observation dates | Source keys | Treatment |
|---|---|---|
| 2016 and 2017 | bal2017, inv2017, pl2017 | FY2016 is the first closing balance. |
| 2018 and 2019 | bal2019, inv2019, pl2019 | The 2018 income statement uses the restated column. |
| 2020 and 2021 | bal2021, inv2021, pl2021 | Cost of sales is stored as a positive expense magnitude. |
| 2022 and 2023 | bal2023, inv2023, pl2023 | The 2023 categories sum to €13,875m versus the published €13,876m. The view retains the €1m rounding residual. |
| 2024 and 2025 | bal2025, inv2025, pl2025 | The income statement uses the restated 2024 figures as presented alongside 2025. |
| 2020–2025 palm measures | raw2021, raw2023, e42025 | The paired annual narratives supply the percentages. Meeting the commitment to source only certified palm and palm kernel oil is encoded as 100% in 2020–2023. Traceability figures are approximate. |
| H1 and H2 2025 Malaysian mills | h125, h225 | The study retains mill ID, state, reported certification flag and period. Half-year ends are model keys. |

The series pairs each odd-year report with its prior-year comparator. Consequently, comparisons across pairs can be affected by changes in the scope of continuing operations. Cost of sales and revenue may exclude activities whose balances were in the opening group balance sheet. Prices, reclassification, foreign exchange and divestments can change stock values without a matching operational improvement.

## Model

The PostgreSQL schema contains four tables and six views. The report uses four import views. The two other views support independent financial reconciliation and comparison of mill IDs. The date dimension contains every day in the period so prior-year DAX can traverse leap years. Annual data stays at 31 December. There is no artificial monthly split.

| Power BI table | Grain and origin | Role |
|---|---|---|
| Calendar | Daily, 2016–2025, generated in M | Marked date table. The Date key filters Annual, Palm and Mills. |
| Annual | Fiscal year, v_annual | Eight financial inputs in millions of euros |
| Palm | Year, v_palm | Two different global percentage measures |
| Geography | Malaysian state, v_states | State key filters Mills only |
| Mills | State and half year, v_mills | Listed and certified counts, aggregated after key checks |
| Scenario | 1, 3, 5, 7 or 10 days, generated in M | Disconnected selection feeding the cash illustration |

Every relationship filters from the dimension to the fact. Card measures select the last visible observation. The SQL view v_metrics joins a fiscal year to the exact prior year, and DAX removes the current calendar filter before evaluating the comparator. A missing opening year produces a blank for days, turnover and YoY. The three-year inventory measure requires three observations.

## Business definitions

| Metric | Calculation |
|---|---|
| Average stock, AR or AP | Mean of two consecutive year-end balances |
| Inventory turnover | Annual cost of sales divided by average inventory |
| Days inventory outstanding (DIO) | Average inventory × days in year ÷ annual cost of sales |
| Days sales outstanding (DSO) | Average trade receivables × days in year ÷ sales |
| Days payable outstanding (DPO) | Average trade payables × days in year ÷ cost of sales, a proxy for purchases |
| Cash conversion cycle | DIO + DSO − DPO, using unrounded inputs |
| Trade working capital | Closing inventory + trade receivables − trade payables. The definition excludes other current assets and liabilities. |
| Cash sensitivity | Days saved × annual cost of sales ÷ actual days in that year. Default is three days. This is an illustration at constant cost and demand. |
| Certified oil | Reported share of palm and palm kernel oil purchases certified under RSPO |
| Mill traceability | Approximate share of the global palm footprint traced to an oil mill, including primary derivatives |
| State certification share | Sum of certified mill counts divided by the sum of listed counts for the latest selected half |
| Changes in rates | Current share minus previous share, expressed in percentage points (pp) |

The Roundtable on Sustainable Palm Oil (RSPO) flags describe supplier-reported records. BASF cautions that lists identify mills potentially connected to its chain. Do not infer actual sourcing, volume, legal compliance or purchasing decisions from a listing. The public list spelling Trengganu is normalized to Terengganu. The key is the mill ID within each period. Across the two periods, 454 IDs recur, four appear only in H2 and two appear only in H1. The two snapshots cover 460 distinct IDs and 914 observations.

## Rebuilding the source extracts

The verified CSV files are sufficient for a fully offline SQL load. A separate optional script retrieves financial tables and the two public mill lists. Run from the repository root.

```sh
python -m pip install -r requirements.txt
python scripts/extract.py --output staging
```

Use `--finance-only` to retrieve the financial statements and source index without the mill PDFs. Some BASF hosts restrict programmatic downloads. The script also accepts `--cache FOLDER` with HTML files named by source key (no extension) and one row per line of mill text named `h125.txt` and `h225.txt`. Keep the source column order. The distributed mill data was parsed from the publicly indexed text of the two BASF PDFs. The direct download path was unavailable during this build. The six global palm indicators were manually transcribed as annual pairs in [palm.csv](../data/palm.csv).

Inspect the staged results before replacing any checked CSV. Revisit report scope, date limits and fixed reconciliation expectations if you extend the series. Refresh PostgreSQL via the load script, then refresh the Power BI model. The embedded offline tables, standalone preview and SQL export are frozen copies of this release.

## Validation in Power BI

Open DAX Query View after refreshing. Run the queries in [desktop.dax](../tests/desktop.dax). Verify that the unfiltered cards, the 2024 and 2025 rows and the Selangor filter agree with the README. FY2016 has no preceding record. FY2024 uses 366 days and FY2025 uses 365. A five-day reduction at the FY2025 cost rate gives approximately €620.5m. Check the three-day default after clearing the scenario filter.

The tests for this release used PostgreSQL 16.2, Microsoft Analysis Services TOM 19.84.1, @microsoft/powerquery-parser 6.1.0, the Microsoft Fabric JSON schemas referenced in each file, and Chromium for the HTML preview. Structural validation cannot verify a live PostgreSQL session from Power BI Desktop.

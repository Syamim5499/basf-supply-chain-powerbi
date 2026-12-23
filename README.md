# BASF supply chain | Power BI and PostgreSQL

### [Open the interactive dashboard ↗](https://syamim5499.github.io/basf-supply-chain-powerbi/)

[Inventory](https://syamim5499.github.io/basf-supply-chain-powerbi/#inventory) · [Cash cycle](https://syamim5499.github.io/basf-supply-chain-powerbi/#cash-cycle) · [Palm sourcing](https://syamim5499.github.io/basf-supply-chain-powerbi/#palm-sourcing) · [Malaysia mills](https://syamim5499.github.io/basf-supply-chain-powerbi/#malaysia-mills)

**Which inventory categories tied up less cash in 2025, and where did certified palm sourcing fall short?** This independent case study uses BASF's annual reports and supplier disclosures to investigate both questions. It covers FY2016–2025, the latest ten complete fiscal years in the study, and two 2025 disclosures for Malaysia.

[![Open the interactive dashboard. Inventory trends, composition and days outstanding.](docs/inventory.png)](https://syamim5499.github.io/basf-supply-chain-powerbi/#inventory)

**Click the image to explore the dashboard in your browser.** Choose a year, test a change in inventory days, filter by Malaysian state or export a table as CSV. The web version uses a PostgreSQL snapshot and works without Power BI Desktop or a sign-in.

<details>
<summary>Preview the three other views on GitHub</summary>

[![Cash cycle and inventory sensitivity](docs/cash-cycle.png)](https://syamim5499.github.io/basf-supply-chain-powerbi/#cash-cycle)

[![Palm sourcing and traceability](docs/palm-sourcing.png)](https://syamim5499.github.io/basf-supply-chain-powerbi/#palm-sourcing)

[![Malaysian mill certification by state](docs/malaysia-mills.png)](https://syamim5499.github.io/basf-supply-chain-powerbi/#malaysia-mills)

</details>

[Power BI project](powerbi/SupplyChain.pbip) · [DAX measures](powerbi/measures.dax) · [Power Query](powerbi/queries) · [PostgreSQL](sql) · [Sources and methods](docs/methods.md)

## What the data shows

| Question | Finding | How a supply chain team could use it |
|---|---|---|
| Where did inventory fall? | Closing inventory fell €1,513m to **€12,168m** in FY2025. Goods, work in progress and merchandise accounted for €1,123m of the decrease. | Review changes in product mix, valuation and volumes before revising replenishment targets. |
| How did the cash cycle change? | Estimated inventory days fell from 109.1 to **104.1**. The estimated cash conversion cycle fell from 117.0 to **111.4 days**. | Test the effect of one to ten fewer inventory days on working capital. Compare with service-level data before changing buffers. |
| Did traceability imply certification? | Certified palm and palm kernel oil purchases fell from 98.1% to **79.2%**. About **98%** of the wider palm footprint was traceable to a mill. | Separate availability of certified material from traceability checks. These percentages cover different product sets. |
| What changed in Malaysia? | The H2 2025 list included **458** Malaysian mills, of which **138** carried an RSPO-certified flag. Three continuing IDs moved to certified status. | Start supplier verification with the larger uncertified populations. A listing alone cannot establish purchases or volume exposure. |

Sources include the [inventory note](https://report.basf.com/2025/en/financial-statements/notes/inventories.html), [balance sheet](https://report.basf.com/2025/en/financial-statements/balance-sheet.html), [income statement](https://report.basf.com/2025/en/financial-statements/statement-of-income.html), [sourcing disclosures](https://report.basf.com/2025/en/combined-managements-report/consolidated-sustainability-statement/environment/e4-biodiversity-and-ecosystems.html) and [20 source links](data/sources.csv). All cash cycle and scenario results are calculations for this study. BASF has no affiliation with this project.

## Run the report

Download the whole repository and extract it to a short path such as `C:\BI\basf`. Keep the report and semantic model folders next to the project file.

### 1. Choose a data source

**Existing PostgreSQL or pgAdmin.** Create an empty database named `basf_scm`. Open [snapshot.sql](sql/snapshot.sql) in its Query Tool and execute the entire file once. This portable export contains the tables, data, views and reconciliation tests. The file expects an empty database. For subsequent reloads use [load.sql](sql/load.sql) with psql from the repository root.

**Windows with Docker Desktop.** Start Docker Desktop, open PowerShell in the repository root and run the helper below. Choose a local password for `scm_owner` when prompted. Reuse the same password for the existing Docker volume. The script starts PostgreSQL, loads and checks the data, and opens the Power BI project.

```powershell
.\scripts\start.ps1
```

**Offline.** Open [docs/index.html](docs/index.html) in a browser for four interactive views with CSV export. To work offline in Power BI Desktop, open the project and set `SourceMode` to `Snapshot` under **Transform data → Edit parameters** before refreshing. The bundled M tables contain the checked SQL results. This mode stays fixed when PostgreSQL changes.

### 2. Import into Power BI Desktop on Windows

1. Use a current desktop build and open [SupplyChain.pbip](powerbi/SupplyChain.pbip). If your build lists **Power BI Project (.pbip) save option** or **Store reports using enhanced metadata format (PBIR)** under Preview features, enable the relevant options and restart Desktop.
2. Under **Transform data → Edit parameters**, keep `SourceMode = PostgreSQL` for database refresh. The defaults are `ServerName = localhost:5432` and `DatabaseName = basf_scm`. Change them for your instance if needed.
3. Select **Home → Refresh**. Choose **Database** authentication and use your local PostgreSQL credentials. In Docker the user is `scm_owner`. The repository contains no credentials or imported Power BI cache.
4. Compare the cards with the checks below. To produce a single-file report, use **File → Save As** and choose Power BI Desktop file (.pbix). Keep credentials and local caches outside version control.

The project uses Import mode. PostgreSQL changes appear after a refresh. The PostgreSQL instance belongs on the computer or server reachable from Power BI. This repository does not host a live database.

### 3. Reproduce the SQL load

From the project root, run these commands against a dedicated PostgreSQL database. Skip `createdb` if it exists. Add `-h`, `-p` and `-U` as needed.

```sh
createdb basf_scm
psql -X -d basf_scm -f sql/load.sql
psql -X -d basf_scm -f tests/reconcile.sql
python tests/check_project.py
```

The psql loader replaces only the four case-study tables in the `basf_scm` schema inside one transaction. It checks keys, counts, reconciliations and expected figures before commit. [snapshot.sql](sql/snapshot.sql) and [load.sql](sql/load.sql) are alternative starting points. The latter reads the CSV files and is the repeatable load.

## Power BI report

| Page | What to explore | Reference result |
|---|---|---|
| 01 Inventory | Inventory mix, prior year, turnover and days outstanding | FY2025 gives €12,168m, −11.1%, 3.50× and 104.1 days |
| 02 Cash cycle | Trade working capital, DSO, DPO and inventory-day sensitivity | FY2025 gives €15,009m and 111.4 cycle days. Three days represent €372.3m at the FY2025 cost rate. |
| 03 Palm sourcing | Certified purchases, target shortfall and mill traceability | FY2025 gives a 20.8 percentage point shortfall and a −18.9 point annual change |
| 04 Malaysia mills | State filter, half-year comparison and count-weighted certification | H2 2025 gives 138 of 458, or 30.1%. Selangor gives 5 of 21. |

Annual cards use the latest selected year. Mill cards use the latest selected half. None of the balance or mill measures add snapshots across periods. Report tables show separate observations by year or half. The HTML preview highlights the selected period while keeping history visible.

## Implementation and verification

- [PostgreSQL views](sql/views.sql) retain source links, aggregate distinct mill observations by state and half, and independently calculate the cycle metrics.
- [Power Query M](powerbi/queries) selects required columns, applies types, filters unusable rows, trims state names and converts reported percentages to fractions. The working model contains all nine expressions.
- The [semantic model](powerbi/SupplyChain.SemanticModel/model.bim) has six tables, four relationships and 40 DAX measures. [DAX Query View examples](tests/desktop.dax) exercise headline measures.
- [Methods and data lineage](docs/methods.md) explains the source pairs, reporting changes, calculation assumptions and optional public-data extraction.

Tested with PostgreSQL 16.2, including a repeat load, duplicate-key rollback and a restore into a second database. All 57 schema-bearing PBIP and PBIR files passed Microsoft's JSON schemas. Microsoft's Tabular Object Model read and reserialized the model. The Microsoft Power Query parser accepted the nine M expressions. The offline preview was tested at desktop and mobile widths. The Windows launcher, actual Desktop rendering, credentialed refresh and DAX execution require validation in Windows Power BI Desktop.

See Microsoft's [Power BI projects](https://learn.microsoft.com/en-us/power-bi/developer/projects/projects-overview) and [PostgreSQL connector](https://learn.microsoft.com/en-us/power-query/connectors/postgresql) documentation. The Microsoft base theme comes from [Fabric samples](https://github.com/microsoft/fabric-samples) under the [included MIT license](docs/Microsoft-theme-license.txt).

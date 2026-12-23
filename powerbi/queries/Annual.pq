let
    Connection = PostgreSQL.Database(ServerName, DatabaseName,
        [CreateNavigationProperties = false, CommandTimeout = #duration(0, 0, 5, 0)]),
    ViewData = Connection{[Schema = "basf_scm", Item = "v_annual"]}[Data],
    // Keep only analytic columns. URLs and audit fields remain in PostgreSQL.
    Projected = Table.SelectColumns(ViewData, {"period_end", "sales_m", "cogs_m", "stock_m", "raw_m", "goods_m", "advances_m", "ar_m", "ap_m"}),
    // M evaluates only the selected branch. This frozen copy comes from the tested SQL view.
    Snapshot = #table(
        {"period_end", "sales_m", "cogs_m", "stock_m", "raw_m", "goods_m", "advances_m", "ar_m", "ap_m"},
        {
            {#date(2016, 12, 31), 57550, 39265, 10005, 3107, 6808, 90, 10952, 4610},
            {#date(2017, 12, 31), 64475, 43929, 10303, 3255, 6979, 69, 11190, 4971},
            {#date(2018, 12, 31), 60220, 42914, 12166, 3541, 8507, 118, 10665, 5122},
            {#date(2019, 12, 31), 59316, 43061, 11223, 3379, 7742, 102, 9093, 5087},
            {#date(2020, 12, 31), 59149, 44040, 10010, 3105, 6784, 121, 9466, 5291},
            {#date(2021, 12, 31), 78598, 58801, 13868, 4414, 9337, 117, 11942, 7826},
            {#date(2022, 12, 31), 87327, 66260, 16028, 5255, 10686, 87, 12055, 8434},
            {#date(2023, 12, 31), 68902, 52200, 13876, 4543, 9257, 75, 10414, 6741},
            {#date(2024, 12, 31), 61444, 46225, 13681, 4602, 8980, 99, 10393, 6923},
            {#date(2025, 12, 31), 59657, 45298, 12168, 4201, 7857, 110, 8325, 5484}
        }),
    Input = if SourceMode = "Snapshot" then Snapshot else Projected,
    Typed = Table.TransformColumnTypes(Input, {{"period_end", type date}, {"sales_m", Int64.Type}, {"cogs_m", Int64.Type}, {"stock_m", Int64.Type}, {"raw_m", Int64.Type}, {"goods_m", Int64.Type}, {"advances_m", Int64.Type}, {"ar_m", Int64.Type}, {"ap_m", Int64.Type}}, "en-US"),
    Result = Table.SelectRows(Typed, each [period_end] <> null and [sales_m] > 0 and [cogs_m] > 0)
in
    Result

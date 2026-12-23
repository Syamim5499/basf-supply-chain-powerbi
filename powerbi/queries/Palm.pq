let
    Connection = PostgreSQL.Database(ServerName, DatabaseName,
        [CreateNavigationProperties = false, CommandTimeout = #duration(0, 0, 5, 0)]),
    ViewData = Connection{[Schema = "basf_scm", Item = "v_palm"]}[Data],
    // Keep only analytic columns. URLs and audit fields remain in PostgreSQL.
    Projected = Table.SelectColumns(ViewData, {"period_end", "oil_cert_pct", "trace_pct"}),
    // M evaluates only the selected branch. This frozen copy comes from the tested SQL view.
    Snapshot = #table(
        {"period_end", "oil_cert_pct", "trace_pct"},
        {
            {#date(2020, 12, 31), 100.0, 95.0},
            {#date(2021, 12, 31), 100.0, 96.0},
            {#date(2022, 12, 31), 100.0, 97.0},
            {#date(2023, 12, 31), 100.0, 96.0},
            {#date(2024, 12, 31), 98.1, 97.0},
            {#date(2025, 12, 31), 79.2, 98.0}
        }),
    Input = if SourceMode = "Snapshot" then Snapshot else Projected,
    Typed = Table.TransformColumnTypes(Input, {{"period_end", type date}, {"oil_cert_pct", type number}, {"trace_pct", type number}}, "en-US"),
    Fractions = Table.TransformColumns(Typed, {
        {"oil_cert_pct", each _ / 100, type number},
        {"trace_pct", each _ / 100, type number}}),
    Result = Table.AddColumn(Fractions, "Report year", each Text.From(Date.Year([period_end]), "en-US"), type text)
in
    Result

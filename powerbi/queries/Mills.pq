let
    Connection = PostgreSQL.Database(ServerName, DatabaseName,
        [CreateNavigationProperties = false, CommandTimeout = #duration(0, 0, 5, 0)]),
    ViewData = Connection{[Schema = "basf_scm", Item = "v_mills"]}[Data],
    // Keep only analytic columns. URLs and audit fields remain in PostgreSQL.
    Projected = Table.SelectColumns(ViewData, {"period_end", "state", "half_label", "listed", "certified"}),
    // M evaluates only the selected branch. This frozen copy comes from the tested SQL view.
    Snapshot = #table(
        {"period_end", "state", "half_label", "listed", "certified"},
        {
            {#date(2025, 6, 30), "Negeri Sembilan", "H1 2025", 15, 5},
            {#date(2025, 6, 30), "Pulau Pinang", "H1 2025", 3, 1},
            {#date(2025, 6, 30), "Johor", "H1 2025", 68, 25},
            {#date(2025, 6, 30), "Kedah", "H1 2025", 6, 2},
            {#date(2025, 6, 30), "Kelantan", "H1 2025", 10, 2},
            {#date(2025, 6, 30), "Melaka", "H1 2025", 3, 1},
            {#date(2025, 6, 30), "Pahang", "H1 2025", 69, 22},
            {#date(2025, 6, 30), "Perak", "H1 2025", 47, 12},
            {#date(2025, 6, 30), "Sabah", "H1 2025", 129, 49},
            {#date(2025, 6, 30), "Sarawak", "H1 2025", 73, 6},
            {#date(2025, 6, 30), "Selangor", "H1 2025", 20, 5},
            {#date(2025, 6, 30), "Terengganu", "H1 2025", 13, 5},
            {#date(2025, 12, 31), "Negeri Sembilan", "H2 2025", 15, 5},
            {#date(2025, 12, 31), "Pulau Pinang", "H2 2025", 3, 1},
            {#date(2025, 12, 31), "Johor", "H2 2025", 67, 26},
            {#date(2025, 12, 31), "Kedah", "H2 2025", 6, 2},
            {#date(2025, 12, 31), "Kelantan", "H2 2025", 11, 2},
            {#date(2025, 12, 31), "Melaka", "H2 2025", 3, 1},
            {#date(2025, 12, 31), "Pahang", "H2 2025", 70, 24},
            {#date(2025, 12, 31), "Perak", "H2 2025", 47, 12},
            {#date(2025, 12, 31), "Sabah", "H2 2025", 129, 49},
            {#date(2025, 12, 31), "Sarawak", "H2 2025", 72, 6},
            {#date(2025, 12, 31), "Selangor", "H2 2025", 21, 5},
            {#date(2025, 12, 31), "Terengganu", "H2 2025", 14, 5}
        }),
    Input = if SourceMode = "Snapshot" then Snapshot else Projected,
    Typed = Table.TransformColumnTypes(Input, {{"period_end", type date}, {"state", type text}, {"half_label", type text}, {"listed", Int64.Type}, {"certified", Int64.Type}}, "en-US"),
    Clean = Table.TransformColumns(Typed, {{"state", Text.Trim, type text}}),
    Result = Table.SelectRows(Clean, each [listed] > 0 and [certified] >= 0 and [certified] <= [listed])
in
    Result

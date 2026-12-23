let
    Connection = PostgreSQL.Database(ServerName, DatabaseName,
        [CreateNavigationProperties = false, CommandTimeout = #duration(0, 0, 5, 0)]),
    ViewData = Connection{[Schema = "basf_scm", Item = "v_states"]}[Data],
    // Keep only analytic columns. URLs and audit fields remain in PostgreSQL.
    Projected = Table.SelectColumns(ViewData, {"state"}),
    // M evaluates only the selected branch. This frozen copy comes from the tested SQL view.
    Snapshot = #table(
        {"state"},
        {
            {"Negeri Sembilan"},
            {"Pulau Pinang"},
            {"Johor"},
            {"Kedah"},
            {"Kelantan"},
            {"Melaka"},
            {"Pahang"},
            {"Perak"},
            {"Sabah"},
            {"Sarawak"},
            {"Selangor"},
            {"Terengganu"}
        }),
    Input = if SourceMode = "Snapshot" then Snapshot else Projected,
    Typed = Table.TransformColumnTypes(Input, {{"state", type text}}, "en-US"),
    Clean = Table.TransformColumns(Typed, {{"state", Text.Trim, type text}}),
    Result = Table.Distinct(Table.SelectRows(Clean, each [state] <> null and [state] <> ""))
in
    Result

let
    Start = #date(2016, 1, 1),
    Finish = #date(2025, 12, 31),
    Dates = List.Dates(Start, Duration.Days(Finish - Start) + 1, #duration(1, 0, 0, 0)),
    CalendarTable = Table.FromColumns({Dates}, type table [Date = date]),
    WithYear = Table.AddColumn(CalendarTable, "Year", each Date.Year([Date]), Int64.Type),
    FiscalYear = Table.AddColumn(WithYear, "Fiscal year", each Text.From([Year], "en-US"), type text)
in
    FiscalYear

let
    Options = #table({"Days saved"}, {{1}, {3}, {5}, {7}, {10}}),
    Result = Table.TransformColumnTypes(Options, {{"Days saved", Int64.Type}})
in
    Result

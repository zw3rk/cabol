module C = Cabol_midnight.Checked_input

let claims_source = Midnight_syntax.claims_source

let span (span : Midnight_syntax.span) : C.span =
  { filename = span.filename; line_start = span.line_start; col_start = span.col_start;
    line_end = span.line_end; col_end = span.col_end }

let parser_diagnostics diagnostics : C.diagnostic list =
  List.map (fun (diagnostic : Midnight_syntax.diagnostic) ->
    { C.code = diagnostic.code; message = diagnostic.message;
      span = span diagnostic.span }) diagnostics

let check_source ~filename ~source =
  match Midnight_syntax.parse ~filename source with
  | Error diagnostics -> Error (parser_diagnostics diagnostics)
  | Ok program ->
      (match Midnight_check.check program with
       | Midnight_check.Checked checked -> Ok checked
       | Midnight_check.Invalid diagnostics -> Error diagnostics
       | Midnight_check.Outside_subset ->
           Error [ { C.code = "KARDA-MIDNIGHT-OUTSIDE-SUBSET";
                     message = "Karda source is outside the supported Midnight Boolean subset";
                     span = span program.span } ])

module C = Cabol_midnight.Checked_input

type result =
  | Outside_subset
  | Invalid of C.diagnostic list
  | Checked of C.checked

let checked_span (span : Midnight_syntax.span) : C.span =
  { filename = span.filename; line_start = span.line_start; col_start = span.col_start;
    line_end = span.line_end; col_end = span.col_end }

let diagnostic span code message : C.diagnostic =
  { C.code; message; span = checked_span span }

let check (program : Midnight_syntax.program) =
  let open Midnight_syntax in
  let ledger_id = { C.frontend = "karda"; ordinal = 0 } in
  let argument_id = { C.frontend = "karda"; ordinal = 1 } in
  let entry_id = { C.frontend = "karda"; ordinal = 2 } in
  let errors = ref [] in
  let fail span code message = errors := diagnostic span code message :: !errors in
  let invalid span code message = fail span code message in
  let casefold = String.lowercase_ascii in
  let ledger_symbol = program.binding.ledger_symbol in
  if program.import_symbols <> ["MidnightV1"] then
    invalid program.span "KARDA-MIDNIGHT-IMPORT" "The Boolean frontend requires imports:`MidnightV1";
  if program.lambda.name <> program.binding.lambda_name then
    invalid program.binding.span "KARDA-MIDNIGHT-LAMBDA" "The transition binding must reference the declared q lambda";
  if program.binding.combinator_module <> "MidnightV1"
     || program.binding.combinator_name <> "booleanTransition" then
    invalid program.binding.span "KARDA-MIDNIGHT-COMBINATOR" "The entry must use MidnightV1.booleanTransition";
  if program.export.export_module <> "MidnightV1"
     || program.export.export_name <> "export" then
    invalid program.export.span "KARDA-MIDNIGHT-EXPORT" "The public entry must use MidnightV1.export";
  if program.export.export_symbol <> program.binding.name
     || program.export.binding_name <> program.binding.name then
    invalid program.export.span "KARDA-MIDNIGHT-EXPORT" "The export must name the transition binding exactly once";
  (match program.binding.initial_value with
   | Boolean_initial _ -> ()
   | Invalid_initial span -> invalid span "KARDA-MIDNIGHT-INITIALIZER" "The ledger cell must start at 0b or 1b");
  if List.length program.lambda.parameters <> 2 then
    invalid program.lambda.span "KARDA-MIDNIGHT-ARITY" "The q transition lambda needs current and proposed Boolean parameters";
  let current_name, proposed_name, proposed_span =
    match program.lambda.parameters with
    | [(current, _); (proposed, proposed_span)] -> current, proposed, proposed_span
    | _ -> "current", "proposed", program.lambda.span
  in
  if casefold current_name = casefold proposed_name then
    invalid proposed_span "KARDA-MIDNIGHT-NAME-COLLISION" "The current and proposed parameters must have distinct names";
  let native_names =
    [ ledger_symbol; proposed_name; program.binding.name; program.lambda.name ]
    |> List.map C.compact_name
  in
  if List.length (List.sort_uniq String.compare native_names) <> List.length native_names then
    invalid program.binding.span "KARDA-MIDNIGHT-NAME-COLLISION"
      "The ledger, public argument, entry, and policy names must have distinct native names";
  let declarations =
    let initial_value = match program.binding.initial_value with Boolean_initial value -> Some value | Invalid_initial _ -> None in
    [ { C.id = ledger_id; name = ledger_symbol; value_type = C.Boolean;
        storage = C.Public_ledger; initial_value; span = checked_span program.binding.span };
      { C.id = argument_id; name = proposed_name; value_type = C.Boolean;
        storage = C.Public_argument; initial_value = None; span = checked_span proposed_span } ]
  in
  let bindings = [(current_name, ledger_id); (proposed_name, argument_id)] in
  let rec expression (expr : Midnight_syntax.expression) : C.expression =
    let span = match expr with
      | Boolean (_, span) | Reference (_, span) | And (_, _, span)
      | Or (_, _, span) | Equal (_, _, span) | Not_equal (_, _, span) -> span
    in
    match expr with
    | Boolean (value, span) -> C.Boolean_literal (value, checked_span span)
    | Reference (name, span) ->
        (match List.find_opt (fun (candidate, _) -> candidate = name) bindings with
         | Some (_, id) -> C.Reference (id, checked_span span)
         | None ->
             invalid span "KARDA-MIDNIGHT-REFERENCE" ("Unknown Boolean reference " ^ name);
             C.Boolean_literal (false, checked_span span))
    | And (left, right, span) -> C.And (expression left, expression right, checked_span span)
    | Or (left, right, span) -> C.Or (expression left, expression right, checked_span span)
    | Equal (left, right, span) -> C.Equal (expression left, expression right, checked_span span)
    | Not_equal (left, right, span) ->
        C.Not (C.Equal (expression left, expression right, checked_span span), checked_span span)
  in
  let require_statements =
    List.map (function
      | Require { message; condition; span } ->
          C.Require { condition = expression condition; code = "KARDA-MIDNIGHT-REQUIRE";
                      message; span = checked_span span }
      | Write { span; _ } ->
          invalid span "KARDA-MIDNIGHT-WRITE-ORDER" "A write action must be the final expression of the q lambda";
          C.Reject { code = "KARDA-MIDNIGHT-WRITE-ORDER"; message = "Write must be final";
                     span = checked_span span })
      program.lambda.statements
  in
  let final_write = match program.lambda.final with
    | Some (Write { module_name; function_name; ledger_symbol = target; value; span }) ->
        if module_name <> "MidnightV1" || function_name <> "write" then
          invalid span "KARDA-MIDNIGHT-WRITE" "The q lambda must finish with MidnightV1.write";
        if target <> ledger_symbol then
          invalid span "KARDA-MIDNIGHT-WRITE-TARGET" "The write symbol must match the public ledger declaration";
        Some (C.Write_public { target = ledger_id; value = expression value; span = checked_span span }, span)
    | Some (Require { span; _ }) ->
        invalid span "KARDA-MIDNIGHT-RETURN" "The q lambda must return its write action as the final expression";
        None
    | None ->
        invalid program.lambda.span "KARDA-MIDNIGHT-RETURN" "The q lambda must return one explicit MidnightV1.write action";
        None
  in
  let effects = require_statements @
    (match final_write with
     | Some (write, span) -> [write; C.Return_unit (checked_span span)]
     | None -> [])
  in
  match List.rev !errors with
  | _ :: _ as errors -> Invalid errors
  | [] ->
      let entry = { C.id = entry_id; name = program.binding.name; arguments = [argument_id];
                   effects; result_type = C.Unit; span = checked_span program.lambda.span } in
      let contract = { C.frontend = "karda"; name = program.binding.name;
                       target = C.Midnight_zkir_v1; declarations; entries = [entry];
                       span = checked_span program.span } in
      (match C.check contract with
       | Ok checked -> Checked checked
       | Error diagnostics -> Invalid diagnostics)

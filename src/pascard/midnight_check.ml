type diagnostic = Cabol_midnight.Checked_input.diagnostic

open Midnight_syntax

let checked_span (span : Midnight_syntax.span) : Cabol_midnight.Checked_input.span =
  {
    filename = span.file;
    line_start = span.start_p.line;
    col_start = span.start_p.col;
    line_end = span.end_p.line;
    col_end = span.end_p.col;
  }

let diagnostic code message span : Cabol_midnight.Checked_input.diagnostic =
  { Cabol_midnight.Checked_input.code; message; span = checked_span span }

let check (program : Midnight_syntax.program) =
  let module C = Cabol_midnight.Checked_input in
  let errors = ref [] in
  let fail code message span = errors := diagnostic code message span :: !errors in
  let upper = String.uppercase_ascii in
  let target =
    if upper program.Midnight_syntax.target = "MIDNIGHTZKIRV1" then C.Midnight_zkir_v1
    else (
      fail "PASCARD-MIDNIGHT-TARGET"
        "PasCard Midnight source requires target MidnightZkirV1" program.span;
      C.Unsupported_target program.target)
  in
  let check_boolean_decl (decl : Midnight_syntax.declaration) =
    if upper decl.value_type <> "BOOLEAN" then
      fail "PASCARD-MIDNIGHT-TYPE"
        "The first PasCard Midnight frontend accepts Boolean declarations only"
        decl.span
  in
  check_boolean_decl program.ledger;
  check_boolean_decl program.parameters;
  if program.ledger.initial_value = None then
    fail "PASCARD-MIDNIGHT-INITIALIZER"
      "The public Boolean ledger cell requires an explicit initializer"
      program.ledger.span;
  (match program.ledger.initial_value with
   | Some (Midnight_syntax.Boolean_initializer _) | None -> ()
   | Some _ ->
       fail "PASCARD-MIDNIGHT-INITIALIZER"
         "The ledger initializer must be Boolean" program.ledger.span);
  (match program.parameters.initial_value with
   | None -> ()
   | Some _ ->
       fail "PASCARD-MIDNIGHT-ARGUMENT-INITIALIZER"
         "Public Boolean parameters cannot have initializers" program.parameters.span);
  let ledger_id = { C.frontend = "pascard"; ordinal = 0 } in
  let argument_id = { C.frontend = "pascard"; ordinal = 1 } in
  if upper program.ledger.name = upper program.parameters.name then
    fail "PASCARD-MIDNIGHT-NAME-COLLISION"
      "Ledger and parameter declarations must have distinct names" program.parameters.span;
  let bindings =
    [ upper program.ledger.name, ledger_id;
      upper program.parameters.name, argument_id ]
  in
  let rec expression (expr : Midnight_syntax.expression) =
    let _span = match expr with
      | Boolean (_, span) | Integer (_, span) | Reference (_, span)
      | Not (_, span) | And (_, _, span) | Or (_, _, span)
      | Equal (_, _, span) | Not_equal (_, _, span) -> span
    in
    match expr with
    | Boolean (value, span) -> C.Boolean_literal (value, checked_span span)
    | Integer (_, span) ->
        fail "PASCARD-MIDNIGHT-EXPRESSION-TYPE"
          "Integer values are outside the Boolean Midnight expression subset" span;
        C.Boolean_literal (false, checked_span span)
    | Reference (name, span) ->
        (match List.assoc_opt (upper name) bindings with
         | Some id -> C.Reference (id, checked_span span)
         | None ->
             fail "PASCARD-MIDNIGHT-UNKNOWN-REFERENCE"
               ("Unknown Boolean reference " ^ name) span;
             C.Boolean_literal (false, checked_span span))
    | Not (value, span) -> C.Not (expression value, checked_span span)
    | And (left, right, span) ->
        C.And (expression left, expression right, checked_span span)
    | Or (left, right, span) ->
        C.Or (expression left, expression right, checked_span span)
    | Equal (left, right, span) ->
        C.Equal (expression left, expression right, checked_span span)
    | Not_equal (left, right, span) ->
        C.Not
          ( C.Equal (expression left, expression right, checked_span span),
            checked_span span )
  in
  let write_count = ref 0 in
  let translated =
    List.map
      (function
        | Midnight_syntax.Require (condition, span) ->
            C.Require {
              condition = expression condition;
              code = "PASCARD-REQUIRE";
              message = "PasCard requirement failed";
              span = checked_span span;
            }
        | Midnight_syntax.Write write ->
            incr write_count;
            if upper write.module_name <> "MIDNIGHTV1"
               || upper write.function_name <> "WRITE" then
              fail "PASCARD-MIDNIGHT-WRITE"
                "Only MidnightV1.write is supported by this target" write.span;
            if upper write.target <> upper program.ledger.name then
              fail "PASCARD-MIDNIGHT-WRITE-TARGET"
                "MidnightV1.write must target the declared public ledger cell"
                write.span;
            C.Write_public {
              target = ledger_id;
              value = expression write.value;
              span = checked_span write.span;
            }
        | Midnight_syntax.Return_unit span ->
            C.Return_unit (checked_span span))
      program.body
  in
  if !write_count > 1 then
    fail "PASCARD-MIDNIGHT-MULTIPLE-WRITES"
      "At most one public ledger write is supported" program.span;
  if !write_count = 0 then
    fail "PASCARD-MIDNIGHT-WRITE"
      "The circuit must perform one public ledger write" program.span;
  (match List.rev translated with
   | C.Return_unit _ :: _ -> ()
   | _ ->
       fail "PASCARD-MIDNIGHT-RETURN"
         "The circuit must end with return unit" program.span);
  if !errors <> [] then Error (List.rev !errors)
  else
    let initial_value = match program.ledger.initial_value with
      | Some (Midnight_syntax.Boolean_initializer value) -> Some value
      | Some _ | None -> None
    in
    let declarations = [
      {
        C.id = ledger_id;
        name = program.ledger.name;
        value_type = C.Boolean;
        storage = C.Public_ledger;
        initial_value;
        span = checked_span program.ledger.span;
      };
      {
        C.id = argument_id;
        name = program.parameters.name;
        value_type = C.Boolean;
        storage = C.Public_argument;
        initial_value = None;
        span = checked_span program.parameters.span;
      };
    ] in
    let entry = {
      C.id = { C.frontend = "pascard"; ordinal = 2 };
      name = program.circuit;
      arguments = [argument_id];
      effects = translated;
      result_type = C.Unit;
      span = checked_span program.span;
    } in
    let contract = {
      C.frontend = "pascard";
      name = program.name;
      target;
      declarations;
      entries = [entry];
      span = checked_span program.span;
    } in
    match C.check contract with
    | Ok checked -> Ok checked
    | Error diagnostics -> Error diagnostics

type diagnostic = Cabol_midnight.Checked_input.diagnostic

let diagnostic code message span : diagnostic = { Cabol_midnight.Checked_input.code; message; span }

let normalize_target (s : string) : string =
  let b = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c <> '-' && c <> '_' && c <> '#' && c <> ' ' then Buffer.add_char b c)
    s;
  String.uppercase_ascii (Buffer.contents b)

let check (program : Midnight_syntax.program) =
  let module C = Cabol_midnight.Checked_input in
  let errors = ref [] in
  let fail code message span = errors := diagnostic code message span :: !errors in
  let upper = String.uppercase_ascii in
  let lower = String.lowercase_ascii in
  let target =
    if normalize_target program.Midnight_syntax.target = "MIDNIGHTZKIRV1" then C.Midnight_zkir_v1
    else (
      fail "OU-MIDNIGHT-MIDNIGHT-TARGET"
        "Obj-uplC Midnight source requires a Midnight ZKIR V1 target"
        program.span;
      C.Unsupported_target program.target)
  in
  let check_bool_decl (decl : Midnight_syntax.declaration) =
    let t = lower (String.trim decl.value_type) in
    if t <> "bool" && t <> "boolean" then
      fail "OU-MIDNIGHT-MIDNIGHT-TYPE"
        "The Obj-uplC Midnight frontend accepts Boolean declarations only"
        decl.span
  in
  check_bool_decl program.ledger;
  check_bool_decl program.parameter;
  if program.ledger.initial_value = None && not program.ledger.initial_nonbool then
    fail "OU-MIDNIGHT-MIDNIGHT-INITIALIZER"
      "The public Boolean ledger cell requires an explicit initializer"
      program.ledger.span;
  if program.ledger.initial_nonbool then
    fail "OU-MIDNIGHT-MIDNIGHT-INITIALIZER"
      "The ledger initializer must be Boolean" program.ledger.span;
  if program.parameter.initial_value <> None || program.parameter.initial_nonbool then
    fail "OU-MIDNIGHT-MIDNIGHT-ARGUMENT-INITIALIZER"
      "Public Boolean parameters cannot have initializers" program.parameter.span;
  let ledger_id = { C.frontend = "obj-uplc"; ordinal = 0 } in
  let argument_id = { C.frontend = "obj-uplc"; ordinal = 1 } in
  if upper program.ledger.name = upper program.parameter.name then
    fail "OU-MIDNIGHT-MIDNIGHT-NAME-COLLISION"
      "Ledger and parameter declarations must have distinct names" program.parameter.span;
  let bindings =
    [ (upper program.ledger.name, ledger_id);
      (upper program.parameter.name, argument_id) ]
  in
  let rec expression (expr : Midnight_syntax.expression) =
    match expr with
    | Midnight_syntax.Boolean (value, span) -> C.Boolean_literal (value, span)
    | Midnight_syntax.Integer (_, span) | Midnight_syntax.Other span ->
        fail "OU-MIDNIGHT-MIDNIGHT-EXPRESSION"
          "This expression is outside the Boolean Midnight subset" span;
        C.Boolean_literal (false, span)
    | Midnight_syntax.Reference (name, span) ->
        (match List.assoc_opt (upper name) bindings with
        | Some id -> C.Reference (id, span)
        | None ->
            fail "OU-MIDNIGHT-MIDNIGHT-UNKNOWN-REFERENCE"
              ("Unknown Boolean reference " ^ name) span;
            C.Boolean_literal (false, span))
    | Midnight_syntax.Not (value, span) -> C.Not (expression value, span)
    | Midnight_syntax.And (l, r, span) -> C.And (expression l, expression r, span)
    | Midnight_syntax.Or (l, r, span) -> C.Or (expression l, expression r, span)
    | Midnight_syntax.Equal (l, r, span) -> C.Equal (expression l, expression r, span)
    | Midnight_syntax.Not_equal (l, r, span) ->
        C.Not (C.Equal (expression l, expression r, span), span)
  in
  let write_count = ref 0 in
  let translated =
    List.map
      (function
        | Midnight_syntax.Require (condition, span) ->
            C.Require {
              condition = expression condition;
              code = "OU-MIDNIGHT-REQUIRE";
              message = "Obj-uplC requirement failed";
              span;
            }
        | Midnight_syntax.Write write ->
            incr write_count;
            if upper write.target <> upper program.ledger.name then
              fail "OU-MIDNIGHT-MIDNIGHT-WRITE-TARGET"
                "Write must target the declared public ledger cell" write.span;
            C.Write_public { target = ledger_id; value = expression write.value; span = write.span }
        | Midnight_syntax.Return_unit span -> C.Return_unit span)
      program.body
  in
  if !write_count > 1 then
    fail "OU-MIDNIGHT-MIDNIGHT-MULTIPLE-WRITES"
      "At most one public ledger write is supported" program.span;
  if !write_count = 0 then
    fail "OU-MIDNIGHT-MIDNIGHT-WRITE"
      "The circuit must perform one public ledger write" program.span;
  (match List.rev translated with
  | C.Return_unit _ :: _ -> ()
  | _ ->
      fail "OU-MIDNIGHT-MIDNIGHT-RETURN"
        "The circuit must end with a return" program.span);
  if !errors <> [] then Error (List.rev !errors)
  else
    let declarations = [
      { C.id = ledger_id; name = program.ledger.name; value_type = C.Boolean;
        storage = C.Public_ledger; initial_value = program.ledger.initial_value;
        span = program.ledger.span };
      { C.id = argument_id; name = program.parameter.name; value_type = C.Boolean;
        storage = C.Public_argument; initial_value = None;
        span = program.parameter.span };
    ] in
    let entry = {
      C.id = { C.frontend = "obj-uplc"; ordinal = 2 };
      name = program.circuit; arguments = [ argument_id ];
      effects = translated; result_type = C.Unit; span = program.span;
    } in
    let contract = {
      C.frontend = "obj-uplc"; name = program.name; target;
      declarations; entries = [ entry ]; span = program.span;
    } in
    C.check contract

let check_source ~filename ~source =
  match Midnight_syntax.parse ~filename source with
  | Ok program -> check program
  | Error ds -> Error ds

let claims_source ~filename ~source =
  Midnight_syntax.claims_source ~filename ~source

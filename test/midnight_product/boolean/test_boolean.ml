let fail message = failwith message
let check condition message = if not condition then fail message

let read path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      really_input_string channel (in_channel_length channel))

let assoc key = function
  | `Assoc fields -> List.assoc_opt key fields
  | _ -> None

let required key json =
  match assoc key json with Some value -> value | None -> fail ("missing " ^ key)

let list = function `List values -> values | _ -> fail "expected JSON list"
let string = function `String value -> value | _ -> fail "expected JSON string"

let parse source filename =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok program -> program
  | Error error -> fail (Cabol_parser.Parse.format_error error)

let lower source filename =
  let program = parse source filename in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  let errors =
    List.filter
      (fun (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) ->
        diagnostic.severity = Cabol_midnight.Midnight_ir.Error)
      ir.diagnostics
  in
  check (errors = [])
    ("Midnight lowering produced errors: "
    ^ String.concat "; " (List.map (fun d -> d.Cabol_midnight.Midnight_ir.code) errors));
  let abi =
    Cabol_midnight.Backend.midnight_abi_json
      ~backend_mode:Cabol_midnight.Backend.Official_direct_zkir ir
  in
  let exec = Cabol_midnight.Exec_ir_emit.to_yojson ir in
  (ir, abi, exec)

let validate_executor abi exec =
  match Direct_executor_template.validate ~abi ~exec with
  | Ok circuits -> check (circuits <> []) "executor accepted no circuits"
  | Error error -> fail (error.code ^ ": " ^ error.detail)

let assert_boolean_constant expected exec =
  let constants =
    list (required "circuits" exec)
    |> List.concat_map (fun circuit ->
           list (required "wires" circuit)
           |> List.filter_map (fun wire -> assoc "constant" wire))
  in
  check
    (List.mem
       (`Assoc [ ("kind", `String "boolean"); ("value", `Bool expected) ])
       constants)
    (Printf.sprintf "exec-IR omitted Boolean constant %b" expected)

let assert_boolean_cell expected exec =
  let initial_values =
    list (required "cells" exec)
    |> List.filter_map (fun cell -> assoc "initial" cell)
  in
  check
    (List.mem
       (`Assoc [ ("kind", `String "boolean"); ("value", `Bool expected) ])
       initial_values)
    (Printf.sprintf "exec-IR omitted typed Boolean cell initializer %b" expected)

let mutate_boolean_constant replacement wire_program =
  let changed = ref false in
  let circuits =
    list (required "circuits" wire_program)
    |> List.map (fun circuit ->
           let wires =
             list (required "wireTable" circuit)
             |> List.map (fun wire ->
                    let is_false_boolean =
                      assoc "type" wire = Some (`String "Boolean")
                      && assoc "constantValue" wire = Some (`String "false")
                    in
                    if is_false_boolean && not !changed then (
                      changed := true;
                      match wire with
                      | `Assoc fields ->
                          `Assoc
                            (("constantValue", `String replacement)
                            :: List.remove_assoc "constantValue" fields)
                      | _ -> wire)
                    else wire)
           in
           match circuit with
           | `Assoc fields ->
               `Assoc (("wireTable", `List wires) :: List.remove_assoc "wireTable" fields)
           | _ -> circuit)
  in
  check !changed "test fixture did not expose a false Boolean wire constant";
  match wire_program with
  | `Assoc fields ->
      `Assoc (("circuits", `List circuits) :: List.remove_assoc "circuits" fields)
  | _ -> fail "expected wire program object"

let assert_malformed_boolean_refused label replacement ir =
  let wire_program =
    Cabol_midnight.Direct_zkir_wire_program.to_yojson ir
    |> mutate_boolean_constant replacement
  in
  let exec =
    Cabol_midnight.Exec_ir_emit.to_yojson_from_wire_program wire_program ir
  in
  let circuit = List.hd (list (required "circuits" exec)) in
  let unavailable = required "unavailable" circuit in
  check (string (required "reason" unavailable) = "constant-type-mismatch")
    (label ^ " was not refused as a typed Boolean mismatch");
  check
    (match Direct_executor_template.validate
             ~abi:(Cabol_midnight.Backend.midnight_abi_json
                     ~backend_mode:Cabol_midnight.Backend.Official_direct_zkir ir)
             ~exec with
     | Error _ -> true
     | Ok _ -> false)
    (label ^ " malformed Boolean constant reached the executor")

let () =
  let source_path = Sys.getenv "BOOLEAN_TRANSITION_SOURCE" in
  let source = read source_path in
  let ir, abi, exec = lower source source_path in
  check (required "status" exec = `String "ready") "Boolean reference exec-IR is not ready";
  assert_boolean_constant false exec;
  assert_boolean_cell false exec;
  validate_executor abi exec;

  let true_source = Str.global_replace (Str.regexp_string "VALUE FALSE") "VALUE TRUE" source in
  check (true_source <> source) "test source has no Boolean initializer to flip";
  let _, true_abi, true_exec = lower true_source "boolean_transition_true.cabol" in
  check (required "status" true_exec = `String "ready") "true Boolean exec-IR is not ready";
  assert_boolean_constant true true_exec;
  assert_boolean_cell true true_exec;
  validate_executor true_abi true_exec;

  assert_malformed_boolean_refused "numeric" "0" ir;
  assert_malformed_boolean_refused "bytes" "pad(1, \"x\")" ir;
  print_endline "Boolean Midnight reference: false/true execution IR, ABI/executor consistency, and numeric/bytes type mismatches passed"

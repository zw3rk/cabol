open Midnight_ir

let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let unique_strings values =
  let seen = Hashtbl.create 16 in
  values
  |> List.filter (fun value ->
         if Hashtbl.mem seen value then false
         else (
           Hashtbl.add seen value ();
           true))

let names_for_storage storage (ir : t) =
  let names = Hashtbl.create 16 in
  ir.declarations
  |> List.iter (fun (decl : declaration) ->
         if decl.storage = storage then
           Hashtbl.replace names decl.compact_name ());
  names

let find_decl_by_compact (ir : t) name : declaration option =
  List.find_opt
    (fun (decl : declaration) -> String.equal decl.compact_name name)
    ir.declarations

let expression_references_names names expr =
  Compact_gen.identifiers_in_compact expr.compact
  |> List.filter (fun name -> Hashtbl.mem names name)
  |> unique_strings

let expr_reasons ledger_names witness_names expr =
  let ledger_refs = expression_references_names ledger_names expr in
  let witness_refs = expression_references_names witness_names expr in
  (if ledger_refs = [] then [] else [ "ledger-state" ])
  @ (if witness_refs = [] then [] else [ "witness-storage" ])

let rec statement_reasons ledger_names witness_names = function
  | Assign { target; source; disclosure; _ } ->
      (if disclosure then [ "disclosure-boundary" ] else [])
      @ expr_reasons ledger_names witness_names target
      @ expr_reasons ledger_names witness_names source
  | MapInsert { map_name; key; value; disclosure; _ } ->
      [ "map-operation" ]
      @ (if disclosure then [ "disclosure-boundary" ] else [])
      @ (if Hashtbl.mem ledger_names map_name then [ "ledger-state" ] else [])
      @ expr_reasons ledger_names witness_names key
      @ expr_reasons ledger_names witness_names value
  | If { condition; then_body; else_body; _ } ->
      expr_reasons ledger_names witness_names condition
      @ (then_body |> List.concat_map (statement_reasons ledger_names witness_names))
      @ (else_body |> List.concat_map (statement_reasons ledger_names witness_names))
  | HostCall { args; returning; _ } ->
      [ "witness-callback" ]
      @ (args |> List.concat_map (expr_reasons ledger_names witness_names))
      @ Option.value
          (Option.map (expr_reasons ledger_names witness_names) returning)
          ~default:[]
  | Display { message; _ } ->
      "display-diagnostic" :: expr_reasons ledger_names witness_names message
  | Return { value; _ } -> expr_reasons ledger_names witness_names value
  | Reject _ -> [ "contract-rejection" ]
  | ExitCircuit _ -> []

let reasons_for_circuit ledger_names witness_names (circuit : circuit) =
  circuit.body
  |> List.concat_map (statement_reasons ledger_names witness_names)
  |> unique_strings

let eligibility_rows (ir : t) =
  let ledger_names = names_for_storage Ledger ir in
  let witness_names = names_for_storage Witness ir in
  ir.circuits
  |> List.map (fun circuit ->
         ( circuit,
           reasons_for_circuit ledger_names witness_names circuit ))

let eligible_circuit_names (rows : (circuit * string list) list) =
  rows
  |> List.filter_map (fun ((circuit : circuit), reasons) ->
         if reasons = [] then Some circuit.compact_name else None)

let ineligible_circuit_names (rows : (circuit * string list) list) =
  rows
  |> List.filter_map (fun ((circuit : circuit), reasons) ->
         if reasons = [] then None else Some circuit.compact_name)

let circuit_eligibility_json (circuit, reasons) =
  `Assoc
    [
      ("sourceName", `String circuit.source_name);
      ("compactName", `String circuit.compact_name);
      ("eligible", `Bool (reasons = []));
      ("reasons", string_list_json reasons);
      ( "publicArgs",
        string_list_json
          (List.map
             (fun (decl : declaration) -> decl.compact_name)
             circuit.public_args) );
      ("returnType", `String circuit.return_type);
    ]

let eligibility_json ?plan_artifact ir =
  let rows = eligibility_rows ir in
  let opt_string name = function
    | None -> []
    | Some value -> [ (name, `String value) ]
  in
  `Assoc
    ([
       ("version", `Int 1);
       ("analysisScope", `String "pure-deterministic-circuit");
       ("directEmitterAvailable", `Bool false);
       ("planAvailable", `Bool (eligible_circuit_names rows <> []));
       ("eligibleCircuits", string_list_json (eligible_circuit_names rows));
       ("ineligibleCircuits", string_list_json (ineligible_circuit_names rows));
     ]
    @ opt_string "planArtifact" plan_artifact
    @ [ ("circuits", `List (List.map circuit_eligibility_json rows)) ])

let compact_type_starts_with compact_type prefix =
  let prefix_len = String.length prefix in
  String.length compact_type >= prefix_len
  && String.sub compact_type 0 prefix_len = prefix

let expression_type ir expr =
  match find_decl_by_compact ir expr.compact with
  | Some decl -> decl.value_type.compact_type
  | None -> (
      match expr.compact with
      | "true" | "false" -> "Boolean"
      | compact when compact_type_starts_with compact "persistentHash<" ->
          "Bytes<32>"
      | compact when String.length compact > 0 && compact.[0] = '"' ->
          "Bytes<32>"
      | compact -> (
          match int_of_string_opt compact with
          | Some _ -> "Uint<64>"
          | None -> "Field"))

let known_value_names ir circuit =
  let names = Hashtbl.create 32 in
  ir.declarations
  |> List.iter (fun (decl : declaration) ->
         Hashtbl.replace names decl.compact_name ());
  circuit.public_args
  |> List.iter (fun (decl : declaration) ->
         Hashtbl.replace names decl.compact_name ());
  names

let dependencies_for_expr known_names expr =
  Compact_gen.identifiers_in_compact expr.compact
  |> List.filter (fun name -> Hashtbl.mem known_names name)
  |> unique_strings

let expression_json ir known_names expr =
  `Assoc
    [
      ("source", `String expr.source);
      ("compact", `String expr.compact);
      ("type", `String (expression_type ir expr));
      ("dependencies", string_list_json (dependencies_for_expr known_names expr));
    ]

let declaration_ref_json (decl : declaration) =
  `Assoc
    [
      ("sourceName", `String decl.source_name);
      ("compactName", `String decl.compact_name);
      ("type", `String decl.value_type.compact_type);
      ("storage", `String (storage_to_string decl.storage));
    ]

let target_type_json ir target =
  match find_decl_by_compact ir target.compact with
  | Some decl -> `String decl.value_type.compact_type
  | None -> `String "unknown"

let rec operation_json ir known_names = function
  | Assign { target; source; disclosure; _ } ->
      `Assoc
        [
          ("op", `String "assign");
          ("target", `String target.compact);
          ("targetSource", `String target.source);
          ("targetType", target_type_json ir target);
          ("disclosure", `Bool disclosure);
          ("expression", expression_json ir known_names source);
        ]
  | If { condition; then_body; else_body; _ } ->
      `Assoc
        [
          ("op", `String "if");
          ("condition", expression_json ir known_names condition);
          ("then", `List (List.map (operation_json ir known_names) then_body));
          ("else", `List (List.map (operation_json ir known_names) else_body));
        ]
  | Return { value; value_type; _ } ->
      `Assoc
        [
          ("op", `String "return");
          ("value", expression_json ir known_names value);
          ("returnType", `String value_type);
        ]
  | ExitCircuit _ ->
      `Assoc [ ("op", `String "return-unit"); ("returnType", `String "[]") ]
  | MapInsert _ | HostCall _ | Display _ | Reject _ ->
      `Assoc [ ("op", `String "unsupported-in-eligible-plan") ]

let working_constant_json ir (decl : declaration) =
  match Compact_gen.compact_value_for_decl ir decl with
  | None -> None
  | Some value ->
      Some
        (`Assoc
          [
            ("sourceName", `String decl.source_name);
            ("compactName", `String decl.compact_name);
            ("type", `String decl.value_type.compact_type);
            ("value", `String value);
          ])

let working_constants_json ir =
  ir.declarations
  |> List.filter (fun (decl : declaration) ->
         decl.storage = Working && decl.value <> None)
  |> List.filter_map (working_constant_json ir)

let eligible_circuit_plan_json ir (circuit : circuit) =
  let known_names = known_value_names ir circuit in
  `Assoc
    [
      ("sourceName", `String circuit.source_name);
      ("compactName", `String circuit.compact_name);
      ("returnType", `String circuit.return_type);
      ("publicInputs", `List (List.map declaration_ref_json circuit.public_args));
      ("constants", `List (working_constants_json ir));
      ("operations", `List (List.map (operation_json ir known_names) circuit.body));
    ]

let skipped_circuit_json (circuit, reasons) =
  `Assoc
    [
      ("sourceName", `String circuit.source_name);
      ("compactName", `String circuit.compact_name);
      ("reasons", string_list_json reasons);
    ]

let to_yojson ir =
  let rows = eligibility_rows ir in
  let eligible =
    rows
    |> List.filter_map (fun (circuit, reasons) ->
           if reasons = [] then Some circuit else None)
  in
  let skipped =
    rows
    |> List.filter_map (fun row ->
           let _circuit, reasons = row in
           if reasons = [] then None else Some (skipped_circuit_json row))
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-plan");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String "plan-only");
      ("rawZkirEmitted", `Bool false);
      ("analysisScope", `String "pure-deterministic-circuit");
      ("contract", `String ir.contract_name);
      ("eligibleCircuits", string_list_json (eligible_circuit_names rows));
      ("skippedCircuits", `List skipped);
      ("circuits", `List (List.map (eligible_circuit_plan_json ir) eligible));
    ]

let render ir = pp_json (to_yojson ir)

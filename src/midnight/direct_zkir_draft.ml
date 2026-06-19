let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let assoc name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let assoc_string name json =
  match assoc name json with Some (`String value) -> Some value | _ -> None

let assoc_bool name json =
  match assoc name json with Some (`Bool value) -> Some value | _ -> None

let assoc_list name json =
  match assoc name json with Some (`List values) -> values | _ -> []

let assoc_string_list name json =
  assoc_list name json
  |> List.filter_map (function `String value -> Some value | _ -> None)

let bool_field_or_false name json =
  Option.value (assoc_bool name json) ~default:false

let build_value_lookup values =
  let lookup = Hashtbl.create 32 in
  values
  |> List.iter (fun value ->
         match assoc_string "compactName" value with
         | Some name -> Hashtbl.replace lookup name value
         | None -> ());
  lookup

let value_ref_json lookup name =
  match Hashtbl.find_opt lookup name with
  | Some value -> value
  | None -> `Assoc [ ("compactName", `String name); ("known", `Bool false) ]

let value_ref_list_json lookup names =
  `List (List.map (value_ref_json lookup) names)

let first_string = function first :: _ -> Some first | [] -> None

let opt_string_field name = function
  | None -> []
  | Some value -> [ (name, `String value) ]

let opt_json_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

let instruction_id idx = Printf.sprintf "instr-%04d" idx

let wire_id idx = Printf.sprintf "wire-%04d" idx

let opcode_for_operation = function
  | "assign" -> "draft.assign-expression"
  | "if" -> "draft.branch"
  | "return" -> "draft.return-expression"
  | "return-unit" -> "draft.return-unit"
  | op -> "draft.unsupported." ^ op

let operation_lookup operation_table =
  let lookup = Hashtbl.create 16 in
  operation_table
  |> List.iter (fun op ->
         match assoc_string "id" op with
         | Some id -> Hashtbl.replace lookup id op
         | None -> ());
  lookup

let ordered_operations circuit =
  let table = assoc_list "operationTable" circuit in
  let lookup = operation_lookup table in
  let ordered =
    assoc_string_list "operationOrder" circuit
    |> List.filter_map (fun id -> Hashtbl.find_opt lookup id)
  in
  if ordered = [] then table else ordered

type wire_lookup = {
  value_wires : (string, string) Hashtbl.t;
  expression_wires : (string, string) Hashtbl.t;
}

let emitter_kind_of_expression expr =
  match assoc "emitterSupport" expr with
  | Some support -> assoc_string "emitterKind" support
  | None -> None

let value_wire_json idx value =
  let id = wire_id idx in
  ( id,
    `Assoc
      ([
         ("wireId", `String id);
         ("sourceKind", `String "value");
       ]
      @ opt_string_field "valueName" (assoc_string "compactName" value)
      @ opt_string_field "sourceName" (assoc_string "sourceName" value)
      @ opt_string_field "type" (assoc_string "type" value)
      @ opt_string_field "storage" (assoc_string "storage" value)
      @ opt_string_field "role" (assoc_string "role" value)
      @ opt_json_field "constantValue" (assoc "constantValue" value)) )

let expression_wire_json idx expr =
  let id = wire_id idx in
  ( id,
    `Assoc
      ([
         ("wireId", `String id);
         ("sourceKind", `String "expression");
       ]
      @ opt_string_field "expressionId" (assoc_string "id" expr)
      @ opt_string_field "type" (assoc_string "type" expr)
      @ opt_string_field "emitterKind" (emitter_kind_of_expression expr)) )

let build_wire_data values expressions =
  let value_wires = Hashtbl.create 32 in
  let expression_wires = Hashtbl.create 32 in
  let value_count = List.length values in
  let value_rows =
    values
    |> List.mapi (fun idx value ->
           let id, row = value_wire_json (idx + 1) value in
           (match assoc_string "compactName" value with
           | Some name -> Hashtbl.replace value_wires name id
           | None -> ());
           row)
  in
  let expression_rows =
    expressions
    |> List.mapi (fun idx expr ->
           let id, row = expression_wire_json (value_count + idx + 1) expr in
           (match assoc_string "id" expr with
           | Some expr_id -> Hashtbl.replace expression_wires expr_id id
           | None -> ());
           row)
  in
  ({ value_wires; expression_wires }, value_rows @ expression_rows)

let wire_id_or_unknown lookup name =
  match Hashtbl.find_opt lookup name with
  | Some id -> id
  | None -> "wire-unknown:" ^ name

let wire_ids lookup names =
  List.map (wire_id_or_unknown lookup) names

let instruction_json value_lookup wire_lookup idx op =
  let operation_id = Option.value (assoc_string "id" op) ~default:"<unknown>" in
  let op_kind =
    Option.value (assoc_string "op" op) ~default:"unsupported-in-eligible-plan"
  in
  let expression_reads = assoc_string_list "expressionReads" op in
  let value_reads = assoc_string_list "valueReads" op in
  let value_writes = assoc_string_list "valueWrites" op in
  let expression_input_wires =
    wire_ids wire_lookup.expression_wires expression_reads
  in
  let value_input_wires = wire_ids wire_lookup.value_wires value_reads in
  let value_output_wires = wire_ids wire_lookup.value_wires value_writes in
  let base =
    [
      ("instructionId", `String (instruction_id idx));
      ("operationId", `String operation_id);
      ("opcode", `String (opcode_for_operation op_kind));
      ("operationKind", `String op_kind);
      ("expressionReadIds", string_list_json expression_reads);
      ("expressionInputWireIds", string_list_json expression_input_wires);
      ("valueReads", value_ref_list_json value_lookup value_reads);
      ("valueInputWireIds", string_list_json value_input_wires);
      ("valueWrites", value_ref_list_json value_lookup value_writes);
      ("valueOutputWireIds", string_list_json value_output_wires);
      ( "inputWireIds",
        string_list_json (expression_input_wires @ value_input_wires) );
      ("outputWireIds", string_list_json value_output_wires);
    ]
  in
  let specific =
    match op_kind with
    | "assign" ->
        opt_string_field "target" (assoc_string "target" op)
        @ opt_json_field "targetValue"
            (Option.map (value_ref_json value_lookup) (assoc_string "target" op))
        @ opt_string_field "targetType" (assoc_string "targetType" op)
        @ opt_string_field "expressionId" (first_string expression_reads)
    | "if" ->
        opt_string_field "conditionExpressionId" (first_string expression_reads)
        @ [
            ( "thenOperationIds",
              string_list_json (assoc_string_list "thenOperationIds" op) );
            ( "elseOperationIds",
              string_list_json (assoc_string_list "elseOperationIds" op) );
          ]
    | "return" ->
        opt_string_field "expressionId" (first_string expression_reads)
        @ opt_string_field "returnType" (assoc_string "returnType" op)
    | "return-unit" -> opt_string_field "returnType" (assoc_string "returnType" op)
    | _ -> []
  in
  `Assoc (base @ specific)

let expression_draft_json expr =
  let emitter_kind =
    match assoc "emitterSupport" expr with
    | Some support -> assoc_string "emitterKind" support
    | None -> None
  in
  `Assoc
    ([
       ("expressionId", Option.value (assoc "id" expr) ~default:`Null);
       ("type", Option.value (assoc "type" expr) ~default:`Null);
       ("dependencies", `List (assoc_list "dependencies" expr));
       ("childExpressionIds", `List (assoc_list "childExpressionIds" expr));
     ]
    @ opt_string_field "emitterKind" emitter_kind
    @ opt_json_field "node" (assoc "node" expr))

let circuit_draft_json circuit =
  let values = assoc_list "values" circuit in
  let expressions = assoc_list "expressions" circuit in
  let value_lookup = build_value_lookup values in
  let wire_lookup, wire_table = build_wire_data values expressions in
  let operations = ordered_operations circuit in
  let readiness = assoc "emitterReadiness" circuit in
  let draft_ready =
    match readiness with
    | Some value ->
        bool_field_or_false "allOperationsSupported" value
        && bool_field_or_false "allExpressionsSupported" value
    | None -> false
  in
  `Assoc
    [
      ("sourceName", Option.value (assoc "sourceName" circuit) ~default:`Null);
      ("compactName", Option.value (assoc "compactName" circuit) ~default:`Null);
      ("returnType", Option.value (assoc "returnType" circuit) ~default:`Null);
      ("draftReady", `Bool draft_ready);
      ("values", `List values);
      ("expressionOrder", `List (assoc_list "expressionOrder" circuit));
      ( "expressions",
        `List (List.map expression_draft_json expressions) );
      ("operationOrder", `List (assoc_list "operationOrder" circuit));
      ("wireTable", `List wire_table);
      ( "instructionOrder",
        operations
        |> List.mapi (fun idx _op -> instruction_id (idx + 1))
        |> string_list_json );
      ( "instructions",
        `List
          (operations
          |> List.mapi (fun idx op ->
                 instruction_json value_lookup wire_lookup (idx + 1) op)) );
      ("emitterReadiness", Option.value readiness ~default:`Null);
    ]

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json") ir =
  let plan = Direct_zkir_plan.to_yojson ir in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-draft");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String "draft-only");
      ("draftOnly", `Bool true);
      ("rawZkirEmitted", `Bool false);
      ("sourcePlan", `String source_plan);
      ("contract", Option.value (assoc "contract" plan) ~default:`Null);
      ("eligibleCircuits", `List (assoc_list "eligibleCircuits" plan));
      ("skippedCircuits", `List (assoc_list "skippedCircuits" plan));
      ( "circuits",
        `List (List.map circuit_draft_json (assoc_list "circuits" plan)) );
    ]

let render ir = Midnight_ir.pp_json (to_yojson ir)

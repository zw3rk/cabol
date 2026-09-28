let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let assoc name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let assoc_string name json =
  match assoc name json with Some (`String value) -> Some value | _ -> None

let assoc_bool name json =
  match assoc name json with Some (`Bool value) -> Some value | _ -> None

let assoc_int name json =
  match assoc name json with
  | Some (`Int value) -> Some value
  | Some (`Intlit value) -> int_of_string_opt value
  | _ -> None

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

let opt_int_field name = function
  | None -> []
  | Some value -> [ (name, `Int value) ]

let opt_json_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

let instruction_id idx = Printf.sprintf "instr-%04d" idx

let expression_instruction_id idx = Printf.sprintf "expr-instr-%04d" idx

let wire_id idx = Printf.sprintf "wire-%04d" idx

let opcode_for_operation = function
  | "assign" -> "draft.assign-expression"
  | "if" -> "draft.branch"
  | "return" -> "draft.return-expression"
  | "return-unit" -> "draft.return-unit"
  | "map-insert" -> "draft.map-insert"
  | "host-call" -> "draft.host-call"
  | "reject" -> "draft.reject"
  | "display" -> "draft.display"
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

let expression_lookup expressions =
  let lookup = Hashtbl.create 32 in
  expressions
  |> List.iter (fun expr ->
         match assoc_string "id" expr with
         | Some id -> Hashtbl.replace lookup id expr
         | None -> ());
  lookup

let ordered_expressions expressions expression_order =
  let lookup = expression_lookup expressions in
  let seen = Hashtbl.create 32 in
  let rows = ref [] in
  let rec visit_expr expr =
    match assoc_string "id" expr with
    | None -> ()
    | Some id ->
        if not (Hashtbl.mem seen id) then (
          Hashtbl.add seen id ();
          assoc_string_list "childExpressionIds" expr
          |> List.iter (fun child_id ->
                 match Hashtbl.find_opt lookup child_id with
                 | Some child -> visit_expr child
                 | None -> ());
          rows := expr :: !rows)
  in
  expression_order
  |> List.iter (fun id ->
         match Hashtbl.find_opt lookup id with
         | Some expr -> visit_expr expr
         | None -> ());
  expressions |> List.iter visit_expr;
  List.rev !rows

type wire_lookup = {
  value_wires : (string, string) Hashtbl.t;
  expression_wires : (string, string) Hashtbl.t;
}

let emitter_kind_of_expression expr =
  match assoc "emitterSupport" expr with
  | Some support -> assoc_string "emitterKind" support
  | None -> None

let node_of_expression expr = assoc "node" expr

let expression_kind expr =
  match node_of_expression expr with
  | Some node -> (
      match assoc_string "kind" node with
      | Some kind -> kind
      | None -> Option.value (emitter_kind_of_expression expr) ~default:"<missing>")
  | None -> Option.value (emitter_kind_of_expression expr) ~default:"<missing>"

let opcode_for_expression_kind = function
  | "reference" -> "draft.expr.reference"
  | "persistent-hash" -> "draft.expr.persistent-hash"
  | "map-lookup" -> "draft.expr.map-lookup"
  | "length-property" -> "draft.expr.length-property"
  | "includes-call" -> "draft.expr.includes-call"
  | "index-access" -> "draft.expr.index-access"
  | "function-call" -> "draft.expr.function-call"
  | "data-constr-call" -> "draft.expr.data-constr-call"
  | "unary-op" -> "draft.expr.unary-op"
  | "conditional" -> "draft.expr.conditional"
  | "slice" -> "draft.expr.slice"
  | "bytes-concat" -> "draft.expr.bytes-concat"
  | "binary-op" -> "draft.expr.binary-op"
  | "boolean-literal" -> "draft.expr.boolean-literal"
  | "bytes-literal" -> "draft.expr.bytes-literal"
  | "pad-bytes-literal" -> "draft.expr.pad-bytes-literal"
  | "uint-literal" -> "draft.expr.uint-literal"
  (* MZK-O SITE-2: fixed token; the kind is preserved in the row's
     expressionKind field and the plan reasons in emitterSupport. *)
  | _ -> "draft.expr.unlowered"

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
      @ opt_string_field "usage" (assoc_string "usage" value)
      @ opt_int_field "occursCount" (assoc_int "occursCount" value)
      @ opt_string_field "vectorElementType"
          (assoc_string "vectorElementType" value)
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

let expression_instruction_json value_lookup wire_lookup idx expr =
  let expr_id = Option.value (assoc_string "id" expr) ~default:"<unknown>" in
  let kind = expression_kind expr in
  let child_expression_ids = assoc_string_list "childExpressionIds" expr in
  let value_dependencies = assoc_string_list "dependencies" expr in
  let child_expression_input_wires =
    wire_ids wire_lookup.expression_wires child_expression_ids
  in
  let value_dependency_wires =
    wire_ids wire_lookup.value_wires value_dependencies
  in
  let direct_input_wires =
    match child_expression_input_wires with
    | [] -> value_dependency_wires
    | wires -> wires
  in
  let output_wire =
    wire_id_or_unknown wire_lookup.expression_wires expr_id
  in
  let node = node_of_expression expr in
  let first_value_dependency = first_string value_dependencies in
  let first_child_wire = first_string child_expression_input_wires in
  let second_child_wire =
    match child_expression_input_wires with
    | _first :: second :: _ -> Some second
    | _ -> None
  in
  let third_child_wire =
    match child_expression_input_wires with
    | _first :: _second :: third :: _ -> Some third
    | _ -> None
  in
  let node_string name =
    match node with Some node -> assoc_string name node | None -> None
  in
  let node_int name =
    match node with Some node -> assoc_int name node | None -> None
  in
  let node_json name =
    match node with Some node -> assoc name node | None -> None
  in
  let base =
    [
      ("instructionId", `String (expression_instruction_id idx));
      ("expressionId", `String expr_id);
      ("opcode", `String (opcode_for_expression_kind kind));
      ("expressionKind", `String kind);
      ("expressionType", Option.value (assoc "type" expr) ~default:`Null);
      ("childExpressionIds", string_list_json child_expression_ids);
      ( "childExpressionInputWireIds",
        string_list_json child_expression_input_wires );
      ("valueReads", value_ref_list_json value_lookup value_dependencies);
      ("valueDependencyWireIds", string_list_json value_dependency_wires);
      ("inputWireIds", string_list_json direct_input_wires);
      ("outputWireIds", string_list_json [ output_wire ]);
      ("outputExpressionWireId", `String output_wire);
    ]
    @ opt_json_field "emitterSupport" (assoc "emitterSupport" expr)
  in
  let specific =
    match kind with
    | "reference" ->
        opt_json_field "sourceValue"
          (Option.map (value_ref_json value_lookup) first_value_dependency)
        @ opt_string_field "sourceValueWireId"
            (Option.map
               (wire_id_or_unknown wire_lookup.value_wires)
               first_value_dependency)
    | "persistent-hash" ->
        opt_json_field "typeArguments" (node_json "typeArguments")
        @ opt_json_field "argumentExpressionIds"
            (node_json "argumentExpressionIds")
        @ [
            ( "argumentExpressionInputWireIds",
              string_list_json child_expression_input_wires );
          ]
    | "data-constr-call" ->
        opt_string_field "functionName" (node_string "functionName")
        @ opt_json_field "argumentExpressionIds"
            (node_json "argumentExpressionIds")
        @ opt_json_field "argumentTypes" (node_json "argumentTypes")
        @ [
            ( "argumentExpressionInputWireIds",
              string_list_json child_expression_input_wires );
          ]
    | "function-call" ->
        opt_string_field "functionName" (node_string "functionName")
        @ opt_json_field "argumentExpressionIds"
            (node_json "argumentExpressionIds")
        @ opt_json_field "argumentTypes" (node_json "argumentTypes")
        @ [
            ( "argumentExpressionInputWireIds",
              string_list_json child_expression_input_wires );
          ]
    | "map-lookup" ->
        opt_string_field "mapExpressionId" (node_string "mapExpressionId")
        @ opt_string_field "mapType" (node_string "mapType")
        @ opt_string_field "mapInputWireId" first_child_wire
        @ opt_string_field "keyExpressionId" (node_string "keyExpressionId")
        @ opt_string_field "keyType" (node_string "keyType")
        @ opt_string_field "keyInputWireId" second_child_wire
    | "length-property" ->
        opt_string_field "property" (node_string "property")
        @ opt_string_field "receiverExpressionId"
            (node_string "receiverExpressionId")
        @ opt_string_field "receiverType" (node_string "receiverType")
        @ opt_string_field "receiverVectorElementType"
            (node_string "receiverVectorElementType")
        @ opt_int_field "receiverVectorLength"
            (node_int "receiverVectorLength")
        @ opt_string_field "receiverInputWireId" first_child_wire
    | "includes-call" ->
        opt_string_field "method" (node_string "method")
        @ opt_string_field "receiverExpressionId"
            (node_string "receiverExpressionId")
        @ opt_string_field "receiverType" (node_string "receiverType")
        @ opt_string_field "receiverVectorElementType"
            (node_string "receiverVectorElementType")
        @ opt_int_field "receiverVectorLength"
            (node_int "receiverVectorLength")
        @ opt_string_field "receiverInputWireId" first_child_wire
        @ opt_string_field "needleExpressionId"
            (node_string "needleExpressionId")
        @ opt_string_field "needleType" (node_string "needleType")
        @ opt_string_field "needleInputWireId" second_child_wire
    | "index-access" ->
        opt_string_field "receiverExpressionId"
          (node_string "receiverExpressionId")
        @ opt_string_field "receiverType" (node_string "receiverType")
        @ opt_string_field "receiverVectorElementType"
            (node_string "receiverVectorElementType")
        @ opt_int_field "receiverVectorLength"
            (node_int "receiverVectorLength")
        @ opt_string_field "receiverInputWireId" first_child_wire
        @ opt_string_field "indexExpressionId" (node_string "indexExpressionId")
        @ opt_string_field "indexType" (node_string "indexType")
        @ opt_string_field "indexInputWireId" second_child_wire
    | "bytes-concat" ->
        opt_json_field "componentExpressionIds"
          (node_json "componentExpressionIds")
        @ opt_json_field "componentTypes" (node_json "componentTypes")
        @ [
            ( "componentExpressionInputWireIds",
              string_list_json child_expression_input_wires );
          ]
    | "slice" ->
        opt_json_field "sliceWidth" (node_json "width")
        @ opt_json_field "sliceOffset" (node_json "offset")
        @ opt_string_field "sourceExpressionId"
            (node_string "sourceExpressionId")
        @ opt_string_field "sourceType" (node_string "sourceType")
        @ opt_string_field "sourceExpressionInputWireId" first_child_wire
    | "unary-op" ->
        opt_string_field "operator" (node_string "operator")
        @ opt_string_field "operatorKind" (node_string "operatorKind")
        @ opt_string_field "operandExpressionId"
            (node_string "operandExpressionId")
        @ opt_string_field "operandType" (node_string "operandType")
        @ opt_string_field "operandInputWireId" first_child_wire
    | "conditional" ->
        opt_string_field "conditionExpressionId"
          (node_string "conditionExpressionId")
        @ opt_string_field "conditionType" (node_string "conditionType")
        @ opt_string_field "conditionInputWireId" first_child_wire
        @ opt_string_field "thenExpressionId" (node_string "thenExpressionId")
        @ opt_string_field "thenType" (node_string "thenType")
        @ opt_string_field "thenInputWireId" second_child_wire
        @ opt_string_field "elseExpressionId" (node_string "elseExpressionId")
        @ opt_string_field "elseType" (node_string "elseType")
        @ opt_string_field "elseInputWireId" third_child_wire
    | "binary-op" ->
        opt_string_field "operator" (node_string "operator")
        @ opt_string_field "operatorKind" (node_string "operatorKind")
        @ opt_string_field "leftExpressionId" (node_string "leftExpressionId")
        @ opt_string_field "leftType" (node_string "leftType")
        @ opt_string_field "leftInputWireId" first_child_wire
        @ opt_string_field "rightExpressionId" (node_string "rightExpressionId")
        @ opt_string_field "rightType" (node_string "rightType")
        @ opt_string_field "rightInputWireId" second_child_wire
    | "boolean-literal" | "bytes-literal" | "uint-literal" ->
        opt_json_field "literalValue" (node_json "value")
    | "pad-bytes-literal" ->
        opt_json_field "literalValue" (node_json "value")
        @ opt_json_field "literalWidth" (node_json "width")
    | _ -> []
  in
  `Assoc (base @ specific)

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
  let first_expression_wire = first_string expression_input_wires in
  let second_expression_wire =
    match expression_input_wires with
    | _first :: second :: _ -> Some second
    | _ -> None
  in
  let value_input_wires = wire_ids wire_lookup.value_wires value_reads in
  let value_output_wires = wire_ids wire_lookup.value_wires value_writes in
  let first_value_output_wire = first_string value_output_wires in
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
    @ opt_json_field "emitterSupport" (assoc "emitterSupport" op)
  in
  let specific =
    match op_kind with
    | "assign" ->
        opt_string_field "target" (assoc_string "target" op)
        @ opt_json_field "targetValue"
            (Option.map (value_ref_json value_lookup) (assoc_string "target" op))
        @ opt_string_field "targetType" (assoc_string "targetType" op)
        @ opt_string_field "expressionId" (first_string expression_reads)
        @ opt_string_field "sourceExpressionInputWireId" first_expression_wire
        @ opt_string_field "targetValueOutputWireId" first_value_output_wire
        @ opt_json_field "disclosure" (assoc "disclosure" op)
    | "if" ->
        opt_string_field "conditionExpressionId" (first_string expression_reads)
        @ opt_string_field "conditionExpressionInputWireId" first_expression_wire
        @ [
            ( "thenOperationIds",
              string_list_json (assoc_string_list "thenOperationIds" op) );
            ( "elseOperationIds",
              string_list_json (assoc_string_list "elseOperationIds" op) );
          ]
    | "return" ->
        opt_string_field "expressionId" (first_string expression_reads)
        @ opt_string_field "returnExpressionInputWireId" first_expression_wire
        @ opt_string_field "returnType" (assoc_string "returnType" op)
    | "return-unit" -> opt_string_field "returnType" (assoc_string "returnType" op)
    | "map-insert" ->
        opt_string_field "mapName" (assoc_string "mapName" op)
        @ opt_json_field "mapValueType" (assoc "mapValueType" op)
        @ opt_string_field "keyExpressionId" (assoc_string "keyExpressionId" op)
        @ opt_string_field "keyExpressionInputWireId" first_expression_wire
        @ opt_string_field "valueExpressionId"
            (assoc_string "valueExpressionId" op)
        @ opt_string_field "valueExpressionInputWireId" second_expression_wire
        @ opt_string_field "mapWriteOperation"
            (assoc_string "mapWriteOperation" op)
        @ opt_string_field "mapWriteSourceOperation"
            (assoc_string "mapWriteSourceOperation" op)
        @ opt_string_field "mapWriteSemantics"
            (assoc_string "mapWriteSemantics" op)
        @ opt_json_field "mapReadModifyWrite"
            (assoc "mapReadModifyWrite" op)
        @ opt_string_field "mapReadModifyOperator"
            (assoc_string "mapReadModifyOperator" op)
        @ opt_json_field "disclosure" (assoc "disclosure" op)
    | "host-call" ->
        opt_string_field "target" (assoc_string "target" op)
        @ opt_string_field "compactTarget" (assoc_string "compactTarget" op)
        @ [
            ( "argumentExpressionIds",
              string_list_json (assoc_string_list "argumentExpressionIds" op) );
            ( "argumentExpressionInputWireIds",
              string_list_json expression_input_wires );
            ("argumentTypes", string_list_json (assoc_string_list "argumentTypes" op));
          ]
        @ opt_string_field "returningValueOutputWireId" first_value_output_wire
        @ opt_json_field "returning" (assoc "returning" op)
    | "display" ->
        opt_string_field "messageExpressionId"
          (assoc_string "messageExpressionId" op)
        @ opt_string_field "messageExpressionInputWireId" first_expression_wire
    | "reject" ->
        opt_string_field "code" (assoc_string "code" op)
        @ opt_json_field "reason" (assoc "reason" op)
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
    @ opt_json_field "emitterSupport" (assoc "emitterSupport" expr)
    @ opt_json_field "node" (assoc "node" expr))

let circuit_draft_json circuit =
  let values = assoc_list "values" circuit in
  let expressions = assoc_list "expressions" circuit in
  let expression_order = assoc_string_list "expressionOrder" circuit in
  let ordered_expression_rows =
    ordered_expressions expressions expression_order
  in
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
      ( "expressionEvaluationOrder",
        ordered_expression_rows
        |> List.filter_map (assoc_string "id")
        |> string_list_json );
      ( "expressions",
        `List (List.map expression_draft_json expressions) );
      ( "expressionInstructionOrder",
        ordered_expression_rows
        |> List.mapi (fun idx _expr -> expression_instruction_id (idx + 1))
        |> string_list_json );
      ( "expressionInstructions",
        `List
          (ordered_expression_rows
          |> List.mapi (fun idx expr ->
                 expression_instruction_json value_lookup wire_lookup (idx + 1)
                   expr)) );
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

let skipped_circuit_draft_json skipped =
  let blocked_plan = assoc "blockedPlan" skipped in
  `Assoc
    ([
       ("sourceName", Option.value (assoc "sourceName" skipped) ~default:`Null);
       ("compactName", Option.value (assoc "compactName" skipped) ~default:`Null);
       ("returnType", Option.value (assoc "returnType" skipped) ~default:`Null);
       ("eligible", `Bool false);
       ("draftReady", `Bool false);
       ("reasons", `List (assoc_list "reasons" skipped));
       ("blockedDraftAvailable", `Bool (blocked_plan <> None));
     ]
    @ opt_json_field "blockedDraft" (Option.map circuit_draft_json blocked_plan))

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
      ( "skippedCircuits",
        `List
          (List.map skipped_circuit_draft_json
             (assoc_list "skippedCircuits" plan)) );
      ( "circuits",
        `List (List.map circuit_draft_json (assoc_list "circuits" plan)) );
    ]

let render ir = Midnight_ir.pp_json (to_yojson ir)

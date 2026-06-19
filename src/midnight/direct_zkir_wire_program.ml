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

let opt_string_field name = function
  | None -> []
  | Some value -> [ (name, `String value) ]

let opt_json_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

let wire_opcode_of_draft_opcode = function
  | "draft.assign-expression" -> "wire.assign"
  | "draft.branch" -> "wire.branch"
  | "draft.return-expression" -> "wire.return"
  | "draft.return-unit" -> "wire.return-unit"
  | "draft.expr.reference" -> "wire.expr.reference"
  | "draft.expr.persistent-hash" -> "wire.expr.persistent-hash"
  | "draft.expr.map-lookup" -> "wire.expr.map-lookup"
  | "draft.expr.data-constr-call" -> "wire.expr.data-constr-call"
  | "draft.expr.unary-op" -> "wire.expr.unary-op"
  | "draft.expr.conditional" -> "wire.expr.conditional"
  | "draft.expr.slice" -> "wire.expr.slice"
  | "draft.expr.bytes-concat" -> "wire.expr.bytes-concat"
  | "draft.expr.binary-op" -> "wire.expr.binary-op"
  | "draft.expr.boolean-literal" -> "wire.expr.boolean-literal"
  | "draft.expr.bytes-literal" -> "wire.expr.bytes-literal"
  | "draft.expr.pad-bytes-literal" -> "wire.expr.pad-bytes-literal"
  | "draft.expr.uint-literal" -> "wire.expr.uint-literal"
  | opcode -> "wire.unsupported:" ^ opcode

let wire_table_refs_by_role role wire_table =
  wire_table
  |> List.filter (fun wire ->
         match (assoc_string "sourceKind" wire, assoc_string "role" wire) with
         | Some "value", Some actual -> String.equal actual role
         | _ -> false)

let return_wire_ids instructions =
  instructions
  |> List.filter (fun instr ->
         match assoc_string "opcode" instr with
         | Some "draft.return-expression" | Some "draft.return-unit" -> true
         | _ -> false)
  |> List.concat_map (assoc_string_list "expressionInputWireIds")

let assignment_output_wire_ids instructions =
  instructions
  |> List.filter (fun instr ->
         match assoc_string "opcode" instr with
         | Some "draft.assign-expression" -> true
         | _ -> false)
  |> List.concat_map (assoc_string_list "valueOutputWireIds")

let wire_instruction_json phase instr =
  let draft_opcode =
    Option.value (assoc_string "opcode" instr) ~default:"<missing>"
  in
  `Assoc
    ([
       ("phase", `String phase);
       ( "sourceInstructionId",
         Option.value (assoc "instructionId" instr) ~default:`Null );
       ("wireOpcode", `String (wire_opcode_of_draft_opcode draft_opcode));
       ("draftOpcode", `String draft_opcode);
       ("inputWireIds", `List (assoc_list "inputWireIds" instr));
       ("outputWireIds", `List (assoc_list "outputWireIds" instr));
       ("sourceInstruction", instr);
     ]
    @ opt_string_field "expressionId" (assoc_string "expressionId" instr)
    @ opt_string_field "expressionKind" (assoc_string "expressionKind" instr)
    @ opt_string_field "operationId" (assoc_string "operationId" instr)
    @ opt_string_field "operationKind" (assoc_string "operationKind" instr))

let circuit_wire_program_json circuit =
  let wire_table = assoc_list "wireTable" circuit in
  let expression_instructions = assoc_list "expressionInstructions" circuit in
  let operation_instructions = assoc_list "instructions" circuit in
  let expression_program =
    List.map (wire_instruction_json "expression") expression_instructions
  in
  let operation_program =
    List.map (wire_instruction_json "operation") operation_instructions
  in
  let expression_instruction_ids =
    expression_instructions |> List.filter_map (assoc_string "instructionId")
  in
  let operation_instruction_ids =
    operation_instructions |> List.filter_map (assoc_string "instructionId")
  in
  `Assoc
    [
      ("sourceName", Option.value (assoc "sourceName" circuit) ~default:`Null);
      ("compactName", Option.value (assoc "compactName" circuit) ~default:`Null);
      ("returnType", Option.value (assoc "returnType" circuit) ~default:`Null);
      ("wireProgramReady", `Bool (bool_field_or_false "draftReady" circuit));
      ( "sourceDraftReady",
        Option.value (assoc "draftReady" circuit) ~default:`Null );
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("wireTable", `List wire_table);
      ( "publicInputWires",
        `List (wire_table_refs_by_role "public-input" wire_table) );
      ("constantWires", `List (wire_table_refs_by_role "constant" wire_table));
      ("workingWires", `List (wire_table_refs_by_role "working" wire_table));
      ("returnWireIds", string_list_json (return_wire_ids operation_instructions));
      ( "assignmentOutputWireIds",
        string_list_json (assignment_output_wire_ids operation_instructions) );
      ( "expressionInstructionOrder",
        string_list_json expression_instruction_ids );
      ("operationInstructionOrder", string_list_json operation_instruction_ids);
      ( "wireInstructionOrder",
        string_list_json (expression_instruction_ids @ operation_instruction_ids) );
      ("expressionProgram", `List expression_program);
      ("operationProgram", `List operation_program);
    ]

let skipped_ready_summary circuit =
  let readiness = assoc "emitterReadiness" circuit in
  let reasons =
    match readiness with
    | None -> []
    | Some value -> assoc_list "unsupportedReasons" value
  in
  `Assoc
    [
      ("sourceName", Option.value (assoc "sourceName" circuit) ~default:`Null);
      ("compactName", Option.value (assoc "compactName" circuit) ~default:`Null);
      ("draftReady", Option.value (assoc "draftReady" circuit) ~default:`Null);
      ("reasons", `List reasons);
    ]

let skipped_circuit_summary skipped =
  `Assoc
    [
      ("sourceName", Option.value (assoc "sourceName" skipped) ~default:`Null);
      ("compactName", Option.value (assoc "compactName" skipped) ~default:`Null);
      ("draftReady", `Bool false);
      ("reasons", `List (assoc_list "reasons" skipped));
    ]

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json") ir =
  let draft = Direct_zkir_draft.to_yojson ~source_plan ir in
  let ready_circuits, unready_circuits =
    assoc_list "circuits" draft
    |> List.partition (bool_field_or_false "draftReady")
  in
  let emitted_names =
    ready_circuits |> List.filter_map (assoc_string "compactName")
  in
  let status =
    if emitted_names = [] then "no-wire-program-circuits"
    else "wire-program-ready"
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-wire-program");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String status);
      ("artifactKind", `String "cabol-internal-wire-program");
      ("emitterScope", `String "pure-deterministic-circuit");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("sourcePlan", `String source_plan);
      ("sourceDraft", `String source_draft);
      ("contract", Option.value (assoc "contract" draft) ~default:`Null);
      ("eligibleCircuits", `List (assoc_list "eligibleCircuits" draft));
      ("wireProgramCircuits", string_list_json emitted_names);
      ( "skippedCircuits",
        `List
          (List.map skipped_ready_summary unready_circuits
          @ List.map skipped_circuit_summary
              (assoc_list "skippedCircuits" draft)) );
      ("circuits", `List (List.map circuit_wire_program_json ready_circuits));
      ( "message",
        `String
          "CABOL emitted an internal wire program for direct-ZKIR research. This is not official Midnight ZKIR and cannot replace Compact-generated .zkir/.bzkir artifacts." );
    ]

let render ?source_plan ?source_draft ir =
  to_yojson ?source_plan ?source_draft ir |> Midnight_ir.pp_json

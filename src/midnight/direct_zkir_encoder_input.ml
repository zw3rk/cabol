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

let opt_string_field name = function
  | None -> []
  | Some value -> [ (name, `String value) ]

let opt_json_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

let wire_ids rows =
  rows |> List.filter_map (fun row -> assoc_string "wireId" row)

let normalized_wire_json wire =
  `Assoc
    ([
       ( "wireId",
         Option.value (assoc "wireId" wire) ~default:`Null );
       ( "sourceKind",
         Option.value (assoc "sourceKind" wire) ~default:`Null );
     ]
    @ opt_string_field "role" (assoc_string "role" wire)
    @ opt_string_field "type" (assoc_string "type" wire)
    @ opt_string_field "valueName" (assoc_string "valueName" wire)
    @ opt_string_field "sourceName" (assoc_string "sourceName" wire)
    @ opt_string_field "expressionId" (assoc_string "expressionId" wire)
    @ opt_string_field "emitterKind" (assoc_string "emitterKind" wire)
    @ opt_json_field "constantValue" (assoc "constantValue" wire))

let normalized_instruction_json instr =
  `Assoc
    ([
       ( "instructionId",
         Option.value (assoc "sourceInstructionId" instr) ~default:`Null );
       ("phase", Option.value (assoc "phase" instr) ~default:`Null);
       ("wireOpcode", Option.value (assoc "wireOpcode" instr) ~default:`Null);
       ("draftOpcode", Option.value (assoc "draftOpcode" instr) ~default:`Null);
       ( "inputWireIds",
         Option.value (assoc "inputWireIds" instr) ~default:(`List []) );
       ( "outputWireIds",
         Option.value (assoc "outputWireIds" instr) ~default:(`List []) );
     ]
    @ opt_string_field "expressionId" (assoc_string "expressionId" instr)
    @ opt_string_field "expressionKind" (assoc_string "expressionKind" instr)
    @ opt_string_field "operationId" (assoc_string "operationId" instr)
    @ opt_string_field "operationKind" (assoc_string "operationKind" instr))

let instruction_id instr =
  match assoc "sourceInstructionId" instr with
  | Some (`String value) -> Some value
  | _ -> None

let encoder_ready = function
  | `Assoc fields -> (
      match List.assoc_opt "readyForEncoder" fields with
      | Some (`Bool value) -> value
      | _ -> false)
  | _ -> false

let encoder_circuit_json circuit =
  let wire_table = assoc_list "wireTable" circuit in
  let public_input_wires = assoc_list "publicInputWires" circuit in
  let constant_wires = assoc_list "constantWires" circuit in
  let working_wires = assoc_list "workingWires" circuit in
  let expression_program = assoc_list "expressionProgram" circuit in
  let operation_program = assoc_list "operationProgram" circuit in
  let instructions = expression_program @ operation_program in
  `Assoc
    [
      ("sourceName", Option.value (assoc "sourceName" circuit) ~default:`Null);
      ("compactName", Option.value (assoc "compactName" circuit) ~default:`Null);
      ("returnType", Option.value (assoc "returnType" circuit) ~default:`Null);
      ( "sourceWireProgramReady",
        Option.value (assoc "wireProgramReady" circuit) ~default:`Null );
      ( "readyForEncoder",
        `Bool
          (Option.value (assoc_bool "readyForEncoder" circuit) ~default:false)
      );
      ( "wireValidation",
        Option.value (assoc "wireValidation" circuit) ~default:`Null );
      ("publicInputWireIds", string_list_json (wire_ids public_input_wires));
      ("constantWireIds", string_list_json (wire_ids constant_wires));
      ("workingWireIds", string_list_json (wire_ids working_wires));
      ( "returnWireIds",
        Option.value (assoc "returnWireIds" circuit) ~default:(`List []) );
      ( "instructionOrder",
        string_list_json (List.filter_map instruction_id instructions) );
      ("wires", `List (List.map normalized_wire_json wire_table));
      ( "instructions",
        `List (List.map normalized_instruction_json instructions) );
    ]

let top_level_status circuit_rows =
  if circuit_rows = [] then "no-encoder-input-circuits"
  else if List.for_all encoder_ready circuit_rows then "encoder-input-ready"
  else "blocked-by-wire-validation"

let ready_circuit_names circuit_rows =
  circuit_rows
  |> List.filter encoder_ready
  |> List.filter_map (assoc_string "compactName")

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json") ir =
  let wire_program =
    Direct_zkir_wire_program.to_yojson ~source_plan ~source_draft ir
  in
  let circuit_rows =
    assoc_list "circuits" wire_program |> List.map encoder_circuit_json
  in
  let status = top_level_status circuit_rows in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-encoder-input");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String status);
      ("artifactKind", `String "cabol-encoder-input");
      ("emitterScope", `String "pure-deterministic-circuit");
      ( "readyForEncoder",
        `Bool (circuit_rows <> [] && List.for_all encoder_ready circuit_rows) );
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("sourcePlan", `String source_plan);
      ("sourceDraft", `String source_draft);
      ("sourceWireProgram", `String source_wire_program);
      ("contract", Option.value (assoc "contract" wire_program) ~default:`Null);
      ( "eligibleCircuits",
        Option.value (assoc "eligibleCircuits" wire_program) ~default:(`List [])
      );
      ( "encoderInputCircuits",
        string_list_json (ready_circuit_names circuit_rows) );
      ( "skippedCircuits",
        Option.value (assoc "skippedCircuits" wire_program) ~default:(`List [])
      );
      ("circuits", `List circuit_rows);
      ( "message",
        `String
          "CABOL emitted a normalized encoder-input handoff for direct-ZKIR development. This is not official Midnight ZKIR and cannot replace Compact-generated .zkir/.bzkir artifacts." );
    ]

let render ?source_plan ?source_draft ?source_wire_program ir =
  to_yojson ?source_plan ?source_draft ?source_wire_program ir
  |> Midnight_ir.pp_json

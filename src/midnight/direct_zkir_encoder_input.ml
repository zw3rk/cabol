let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let assoc name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let assoc_string name json =
  match assoc name json with Some (`String value) -> Some value | _ -> None

let assoc_int name json =
  match assoc name json with Some (`Int value) -> Some value | _ -> None

let assoc_bool name json =
  match assoc name json with Some (`Bool value) -> Some value | _ -> None

let assoc_list name json =
  match assoc name json with Some (`List values) -> values | _ -> []

let assoc_string_list name json =
  assoc_list name json
  |> List.filter_map (function `String value -> Some value | _ -> None)

let opt_string_field name = function
  | None -> []
  | Some value -> [ (name, `String value) ]

let opt_int_field name = function
  | None -> []
  | Some value -> [ (name, `Int value) ]

let opt_json_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

let source_instruction = function
  | `Assoc fields -> (
      match List.assoc_opt "sourceInstruction" fields with
      | Some (`Assoc _ as source) -> Some source
      | _ -> None)
  | _ -> None

let unique_strings values =
  let seen = Hashtbl.create 16 in
  values
  |> List.filter (fun value ->
         if Hashtbl.mem seen value then false
         else (
           Hashtbl.add seen value ();
           true))

let required_payload_fields = function
  | "wire.assign" ->
      [
        "target";
        "targetType";
        "expressionId";
        "sourceExpressionInputWireId";
        "targetValueOutputWireId";
        "disclosure";
      ]
  | "wire.branch" ->
      [
        "conditionExpressionId";
        "conditionExpressionInputWireId";
        "thenOperationIds";
        "elseOperationIds";
      ]
  | "wire.return" ->
      [ "expressionId"; "returnExpressionInputWireId"; "returnType" ]
  | "wire.return-unit" -> [ "returnType" ]
  | "wire.map-insert" ->
      [
        "mapName";
        "mapValueType";
        "keyExpressionId";
        "keyExpressionInputWireId";
        "valueExpressionId";
        "valueExpressionInputWireId";
        "mapWriteOperation";
        "mapWriteSourceOperation";
        "mapWriteSemantics";
        "mapReadModifyWrite";
        "disclosure";
      ]
  | "wire.host-call" ->
      [
        "target";
        "compactTarget";
        "argumentExpressionIds";
        "argumentExpressionInputWireIds";
        "argumentTypes";
        "returning";
      ]
  | "wire.reject" -> [ "code"; "reason" ]
  | "wire.display" -> [ "messageExpressionId"; "messageExpressionInputWireId" ]
  | "wire.expr.reference" -> [ "sourceValue"; "sourceValueWireId" ]
  | "wire.expr.persistent-hash" ->
      [
        "typeArguments";
        "argumentExpressionIds";
        "argumentExpressionInputWireIds";
      ]
  | "wire.expr.map-lookup" ->
      [
        "mapExpressionId";
        "mapType";
        "mapInputWireId";
        "keyExpressionId";
        "keyType";
        "keyInputWireId";
      ]
  | "wire.expr.length-property" ->
      [
        "property";
        "receiverExpressionId";
        "receiverType";
        "receiverInputWireId";
      ]
  | "wire.expr.includes-call" ->
      [
        "method";
        "receiverExpressionId";
        "receiverType";
        "receiverInputWireId";
        "needleExpressionId";
        "needleType";
        "needleInputWireId";
      ]
  | "wire.expr.index-access" ->
      [
        "receiverExpressionId";
        "receiverType";
        "receiverInputWireId";
        "indexExpressionId";
        "indexType";
        "indexInputWireId";
      ]
  | "wire.expr.function-call" ->
      [
        "functionName";
        "argumentExpressionIds";
        "argumentTypes";
        "argumentExpressionInputWireIds";
      ]
  | "wire.expr.data-constr-call" ->
      [
        "functionName";
        "argumentExpressionIds";
        "argumentTypes";
        "argumentExpressionInputWireIds";
      ]
  | "wire.expr.unary-op" ->
      [
        "operator";
        "operatorKind";
        "operandExpressionId";
        "operandType";
        "operandInputWireId";
      ]
  | "wire.expr.conditional" ->
      [
        "conditionExpressionId";
        "conditionType";
        "conditionInputWireId";
        "thenExpressionId";
        "thenType";
        "thenInputWireId";
        "elseExpressionId";
        "elseType";
        "elseInputWireId";
      ]
  | "wire.expr.slice" ->
      [
        "sliceWidth";
        "sliceOffset";
        "sourceExpressionId";
        "sourceType";
        "sourceExpressionInputWireId";
      ]
  | "wire.expr.bytes-concat" ->
      [
        "componentExpressionIds";
        "componentTypes";
        "componentExpressionInputWireIds";
      ]
  | "wire.expr.binary-op" ->
      [
        "operator";
        "operatorKind";
        "leftExpressionId";
        "leftType";
        "leftInputWireId";
        "rightExpressionId";
        "rightType";
        "rightInputWireId";
      ]
  | "wire.expr.boolean-literal"
  | "wire.expr.bytes-literal"
  | "wire.expr.uint-literal" ->
      [ "literalValue" ]
  | "wire.expr.pad-bytes-literal" -> [ "literalValue"; "literalWidth" ]
  | _ -> []

let payload_field_names opcode =
  required_payload_fields opcode
  @ [
      "expressionType";
      "childExpressionIds";
      "childExpressionInputWireIds";
      "valueDependencyWireIds";
      "outputExpressionWireId";
      "expressionReadIds";
      "expressionInputWireIds";
      "valueInputWireIds";
      "valueOutputWireIds";
      "targetValueOutputWireId";
      "returningValueOutputWireId";
      "mapReadModifyOperator";
      "receiverVectorElementType";
      "receiverVectorLength";
    ]
  |> unique_strings

let payload_json instr =
  match (assoc_string "wireOpcode" instr, source_instruction instr) with
  | Some opcode, Some (`Assoc source_fields) ->
      let fields =
        payload_field_names opcode
        |> List.filter_map (fun name ->
               match List.assoc_opt name source_fields with
               | Some value -> Some (name, value)
               | None -> None)
      in
      Some (`Assoc fields)
  | _ -> None

let source_instruction_ref ~source_wire_program instr =
  match assoc "sourceInstructionRef" instr with
  | Some (`Assoc _ as source_ref) -> source_ref
  | _ ->
      let source_digest, source_digest_algorithm =
        match source_instruction instr with
        | Some source ->
            ( `String
                (Digest.string (Yojson.Safe.to_string source) |> Digest.to_hex),
              `String "md5" )
        | None -> (`Null, `Null)
      in
      `Assoc
        [
          ("sourceArtifact", `String source_wire_program);
          ( "sourceInstructionId",
            Option.value (assoc "sourceInstructionId" instr) ~default:`Null );
          ("sourceInstructionDigest", source_digest);
          ("sourceInstructionDigestAlgorithm", source_digest_algorithm);
          ("draftOpcode", Option.value (assoc "draftOpcode" instr) ~default:`Null);
          ("wireOpcode", Option.value (assoc "wireOpcode" instr) ~default:`Null);
        ]

let missing_payload_rows instructions =
  instructions
  |> List.concat_map (fun instr ->
         let instruction_id =
           Option.value (assoc_string "sourceInstructionId" instr)
             ~default:"<unknown>"
         in
         let opcode = Option.value (assoc_string "wireOpcode" instr) ~default:"" in
         match source_instruction instr with
         | Some (`Assoc source_fields) ->
             required_payload_fields opcode
             |> List.filter_map (fun field ->
                    if List.mem_assoc field source_fields then None
                    else
                      Some
                        (`Assoc
                          [
                            ("instructionId", `String instruction_id);
                            ("wireOpcode", `String opcode);
                            ("field", `String field);
                          ]))
         | _ ->
             required_payload_fields opcode
             |> List.map (fun field ->
                    `Assoc
                      [
                        ("instructionId", `String instruction_id);
                        ("wireOpcode", `String opcode);
                        ("field", `String field);
                      ]))

let wire_ids rows =
  rows |> List.filter_map (fun row -> assoc_string "wireId" row)

let supported_wire_opcode = function
  | "wire.assign"
  | "wire.branch"
  | "wire.return"
  | "wire.return-unit"
  | "wire.map-insert"
  | "wire.host-call"
  | "wire.reject"
  | "wire.display"
  | "wire.expr.reference"
  | "wire.expr.persistent-hash"
  | "wire.expr.map-lookup"
  | "wire.expr.length-property"
  | "wire.expr.includes-call"
  | "wire.expr.index-access"
  | "wire.expr.function-call"
  | "wire.expr.data-constr-call"
  | "wire.expr.unary-op"
  | "wire.expr.conditional"
  | "wire.expr.slice"
  | "wire.expr.bytes-concat"
  | "wire.expr.binary-op"
  | "wire.expr.boolean-literal"
  | "wire.expr.bytes-literal"
  | "wire.expr.pad-bytes-literal"
  | "wire.expr.uint-literal" ->
      true
  | _ -> false

let known_wire_table wire_table =
  let known = Hashtbl.create 32 in
  wire_table
  |> List.iter (fun wire ->
         match assoc_string "wireId" wire with
         | Some wire_id -> Hashtbl.replace known wire_id ()
         | None -> ());
  known

let unknown_wire_rows known instructions =
  instructions
  |> List.concat_map (fun instr ->
         let instruction_id =
           Option.value (assoc_string "sourceInstructionId" instr)
             ~default:"<unknown>"
         in
         [ ("inputWireIds", assoc_string_list "inputWireIds" instr);
           ("outputWireIds", assoc_string_list "outputWireIds" instr) ]
         |> List.concat_map (fun (field_name, wire_ids) ->
                wire_ids
                |> List.filter_map (fun wire_id ->
                       if Hashtbl.mem known wire_id then None
                       else
                         Some
                           (`Assoc
                             [
                               ("instructionId", `String instruction_id);
                               ("field", `String field_name);
                               ("wireId", `String wire_id);
                             ]))))

let unsupported_opcode_rows instructions =
  instructions
  |> List.filter_map (fun instr ->
         match assoc_string "wireOpcode" instr with
         | Some opcode when supported_wire_opcode opcode -> None
         | Some opcode ->
             Some
               (`Assoc
                 [
                   ( "instructionId",
                     `String
                       (Option.value
                          (assoc_string "sourceInstructionId" instr)
                          ~default:"<unknown>") );
                   ("wireOpcode", `String opcode);
                 ])
         | None ->
             Some
               (`Assoc
                 [
                   ( "instructionId",
                     `String
                       (Option.value
                          (assoc_string "sourceInstructionId" instr)
                          ~default:"<unknown>") );
                   ("wireOpcode", `Null);
                 ]))

let encoder_input_validation_json wire_table instructions =
  let unknown_wires = unknown_wire_rows (known_wire_table wire_table) instructions in
  let unsupported_opcodes = unsupported_opcode_rows instructions in
  let missing_payloads = missing_payload_rows instructions in
  `Assoc
    [
      ( "readyForRawEncoder",
        `Bool
          (unknown_wires = [] && unsupported_opcodes = [] && missing_payloads = [])
      );
      ("knownWireReferences", `Bool (unknown_wires = []));
      ("supportedWireOpcodes", `Bool (unsupported_opcodes = []));
      ("payloadsComplete", `Bool (missing_payloads = []));
      ("wireCount", `Int (List.length wire_table));
      ("instructionCount", `Int (List.length instructions));
      ("unknownWireReferences", `List unknown_wires);
      ("unsupportedWireOpcodes", `List unsupported_opcodes);
      ("missingPayloadFields", `List missing_payloads);
    ]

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
    @ opt_string_field "usage" (assoc_string "usage" wire)
    @ opt_string_field "valueName" (assoc_string "valueName" wire)
    @ opt_string_field "sourceName" (assoc_string "sourceName" wire)
    @ opt_int_field "occursCount" (assoc_int "occursCount" wire)
    @ opt_string_field "vectorElementType"
        (assoc_string "vectorElementType" wire)
    @ opt_string_field "expressionId" (assoc_string "expressionId" wire)
    @ opt_string_field "emitterKind" (assoc_string "emitterKind" wire)
    @ opt_json_field "constantValue" (assoc "constantValue" wire))

let wire_rows_by_ids wire_table ids =
  ids
  |> List.filter_map (fun id ->
         wire_table
         |> List.find_opt (fun wire ->
                match assoc_string "wireId" wire with
                | Some wire_id -> String.equal id wire_id
                | None -> false)
         |> Option.map normalized_wire_json)

let normalized_instruction_json ~source_wire_program instr =
  `Assoc
    ([
       ( "instructionId",
         Option.value (assoc "sourceInstructionId" instr) ~default:`Null );
       ("phase", Option.value (assoc "phase" instr) ~default:`Null);
       ("wireOpcode", Option.value (assoc "wireOpcode" instr) ~default:`Null);
       ("draftOpcode", Option.value (assoc "draftOpcode" instr) ~default:`Null);
       ("sourceInstructionRef", source_instruction_ref ~source_wire_program instr);
       ( "inputWireIds",
         Option.value (assoc "inputWireIds" instr) ~default:(`List []) );
       ( "outputWireIds",
         Option.value (assoc "outputWireIds" instr) ~default:(`List []) );
     ]
    @ opt_string_field "expressionId" (assoc_string "expressionId" instr)
    @ opt_string_field "expressionKind" (assoc_string "expressionKind" instr)
    @ opt_string_field "operationId" (assoc_string "operationId" instr)
    @ opt_string_field "operationKind" (assoc_string "operationKind" instr)
    @ opt_string_field "mapWriteOperation"
        (assoc_string "mapWriteOperation" instr)
    @ opt_string_field "mapWriteSourceOperation"
        (assoc_string "mapWriteSourceOperation" instr)
    @ opt_string_field "mapWriteSemantics"
        (assoc_string "mapWriteSemantics" instr)
    @ opt_json_field "mapReadModifyWrite" (assoc "mapReadModifyWrite" instr)
    @ opt_string_field "mapReadModifyOperator"
        (assoc_string "mapReadModifyOperator" instr)
    @ opt_json_field "encoderPayload" (payload_json instr))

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

let encoder_circuit_json ?(blocked_for_raw_encoder = false)
    ~source_wire_program circuit =
  let wire_table = assoc_list "wireTable" circuit in
  let public_input_wires = assoc_list "publicInputWires" circuit in
  let ledger_read_wires = assoc_list "ledgerReadWires" circuit in
  let ledger_write_wires = assoc_list "ledgerWriteWires" circuit in
  let witness_callback_argument_wires =
    assoc_list "witnessCallbackArgumentWires" circuit
  in
  let witness_callback_return_wires =
    assoc_list "witnessCallbackReturnWires" circuit
  in
  let witness_storage_wires = assoc_list "witnessStorageWires" circuit in
  let constant_wires = assoc_list "constantWires" circuit in
  let working_wires = assoc_list "workingWires" circuit in
  let return_wire_ids = assoc_string_list "returnWireIds" circuit in
  let expression_program = assoc_list "expressionProgram" circuit in
  let operation_program = assoc_list "operationProgram" circuit in
  let instructions = expression_program @ operation_program in
  let encoder_input_validation =
    encoder_input_validation_json wire_table instructions
  in
  `Assoc
    ([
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
       ("encoderInputValidation", encoder_input_validation);
       ("publicInputWireIds", string_list_json (wire_ids public_input_wires));
       ( "publicInputWires",
         `List (List.map normalized_wire_json public_input_wires) );
       ("ledgerReadWireIds", string_list_json (wire_ids ledger_read_wires));
       ( "ledgerReadWires",
         `List (List.map normalized_wire_json ledger_read_wires) );
       ("ledgerWriteWireIds", string_list_json (wire_ids ledger_write_wires));
       ( "ledgerWriteWires",
         `List (List.map normalized_wire_json ledger_write_wires) );
       ( "witnessCallbackArgumentWireIds",
         Option.value
           (assoc "witnessCallbackArgumentWireIds" circuit)
           ~default:(`List []) );
       ( "witnessCallbackArgumentWires",
         `List (List.map normalized_wire_json witness_callback_argument_wires) );
       ( "witnessCallbackReturnWireIds",
         Option.value
           (assoc "witnessCallbackReturnWireIds" circuit)
           ~default:(`List []) );
       ( "witnessCallbackReturnWires",
         `List (List.map normalized_wire_json witness_callback_return_wires) );
       ( "witnessStorageWires",
         `List (List.map normalized_wire_json witness_storage_wires) );
       ("constantWireIds", string_list_json (wire_ids constant_wires));
       ("workingWireIds", string_list_json (wire_ids working_wires));
       ("returnWireIds", string_list_json return_wire_ids);
       ("returnWires", `List (wire_rows_by_ids wire_table return_wire_ids));
       ( "instructionOrder",
         string_list_json (List.filter_map instruction_id instructions) );
       ("wires", `List (List.map normalized_wire_json wire_table));
       ( "instructions",
         `List
           (List.map
              (normalized_instruction_json ~source_wire_program)
              instructions) );
     ]
    @
    (if blocked_for_raw_encoder then [ ("blockedForRawEncoder", `Bool true) ]
     else []))

let skipped_circuit_summary ~source_wire_program skipped =
  let blocked_wire_program =
    match assoc "blockedWireProgram" skipped with
    | Some (`Assoc _ as wire_program) -> Some wire_program
    | _ -> None
  in
  `Assoc
    ([
       ("sourceName", Option.value (assoc "sourceName" skipped) ~default:`Null);
       ("compactName", Option.value (assoc "compactName" skipped) ~default:`Null);
       ("draftReady", Option.value (assoc "draftReady" skipped) ~default:`Null);
       ("reasons", `List (assoc_list "reasons" skipped));
       ( "blockedWireProgramAvailable",
         `Bool (blocked_wire_program <> None) );
     ]
    @ opt_json_field "blockedWireProgram" blocked_wire_program
    @ [
        ( "blockedEncoderInputAvailable",
          `Bool (blocked_wire_program <> None) );
      ]
    @ opt_json_field "blockedEncoderInput"
        (Option.map
           (fun wire_program ->
             encoder_circuit_json ~blocked_for_raw_encoder:true
               ~source_wire_program wire_program)
           blocked_wire_program))

let encoder_input_validation_ready = function
  | `Assoc fields -> (
      match List.assoc_opt "encoderInputValidation" fields with
      | Some (`Assoc validation_fields) -> (
          match List.assoc_opt "readyForRawEncoder" validation_fields with
          | Some (`Bool value) -> value
          | _ -> false)
      | _ -> false)
  | _ -> false

let top_level_status circuit_rows =
  if circuit_rows = [] then "no-encoder-input-circuits"
  else if
    List.for_all
      (fun row -> encoder_ready row && encoder_input_validation_ready row)
      circuit_rows
  then "encoder-input-ready"
  else "blocked-by-encoder-input-validation"

let top_level_validation circuit_rows =
  let ready_for_raw_encoder =
    circuit_rows <> []
    && List.for_all encoder_ready circuit_rows
    && List.for_all encoder_input_validation_ready circuit_rows
  in
  `Assoc
    [
      ("readyForRawEncoder", `Bool ready_for_raw_encoder);
      ("validatedCircuitCount", `Int (List.length circuit_rows));
      ( "blockedCircuitCount",
        `Int
          (List.length
             (List.filter
                (fun row ->
                  not (encoder_ready row && encoder_input_validation_ready row))
                circuit_rows)) );
    ]

let ready_circuit_names circuit_rows =
  circuit_rows
  |> List.filter (fun row -> encoder_ready row && encoder_input_validation_ready row)
  |> List.filter_map (assoc_string "compactName")

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json") ir =
  let wire_program =
    Direct_zkir_wire_program.to_yojson ~source_plan ~source_draft
      ~source_wire_program ir
  in
  let circuit_rows =
    assoc_list "circuits" wire_program
    |> List.map (encoder_circuit_json ~source_wire_program)
  in
  let status = top_level_status circuit_rows in
  let encoder_input_validation = top_level_validation circuit_rows in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-encoder-input");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String status);
      ("artifactKind", `String "cabol-encoder-input");
      ("emitterScope", `String "deterministic-boundary-circuit");
      ( "readyForEncoder",
        `Bool (circuit_rows <> [] && List.for_all encoder_ready circuit_rows) );
      ("encoderInputValidation", encoder_input_validation);
      ( "readyForRawEncoder",
        Option.value
          (match encoder_input_validation with
          | `Assoc fields -> (
              match List.assoc_opt "readyForRawEncoder" fields with
              | Some (`Bool value) -> Some (`Bool value)
              | _ -> None)
          | _ -> None)
          ~default:(`Bool false) );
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
        `List
          (List.map
             (skipped_circuit_summary ~source_wire_program)
             (assoc_list "skippedCircuits" wire_program)) );
      ("circuits", `List circuit_rows);
      ( "message",
        `String
          "CABOL emitted a normalized encoder-input handoff for direct-ZKIR development. This is not official Midnight ZKIR and cannot replace Compact-generated .zkir/.bzkir artifacts." );
    ]

let render ?source_plan ?source_draft ?source_wire_program ir =
  to_yojson ?source_plan ?source_draft ?source_wire_program ir
  |> Midnight_ir.pp_json

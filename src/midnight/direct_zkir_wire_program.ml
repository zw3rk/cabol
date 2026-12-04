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

let starts_with ~prefix value =
  let prefix_len = String.length prefix in
  String.length value >= prefix_len
  && String.sub value 0 prefix_len = prefix

let unique_rows key rows =
  let seen = Hashtbl.create 32 in
  rows
  |> List.filter (fun row ->
         let key_value = key row in
         if Hashtbl.mem seen key_value then false
         else (
           Hashtbl.add seen key_value ();
           true))

let unique_strings values =
  let seen = Hashtbl.create 32 in
  values
  |> List.filter (fun value ->
         if Hashtbl.mem seen value then false
         else (
           Hashtbl.add seen value ();
           true))

let wire_opcode_of_draft_opcode = function
  | "draft.assign-expression" -> "wire.assign"
  | "draft.branch" -> "wire.branch"
  | "draft.return-expression" -> "wire.return"
  | "draft.return-unit" -> "wire.return-unit"
  | "draft.map-insert" -> "wire.map-insert"
  | "draft.host-call" -> "wire.host-call"
  | "draft.reject" -> "wire.reject"
  | "draft.display" -> "wire.display"
  | "draft.expr.reference" -> "wire.expr.reference"
  | "draft.expr.persistent-hash" -> "wire.expr.persistent-hash"
  | "draft.expr.map-lookup" -> "wire.expr.map-lookup"
  | "draft.expr.length-property" -> "wire.expr.length-property"
  | "draft.expr.includes-call" -> "wire.expr.includes-call"
  | "draft.expr.index-access" -> "wire.expr.index-access"
  | "draft.expr.function-call" -> "wire.expr.function-call"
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
  (* MZK-O SITE-3: fixed token; the draft opcode is preserved in the row's
     draftOpcode field and the kind in expressionKind. *)
  | _ -> "wire.unlowered"

let wire_table_refs_by_role role wire_table =
  wire_table
  |> List.filter (fun wire ->
         match (assoc_string "sourceKind" wire, assoc_string "role" wire) with
         | Some "value", Some actual -> String.equal actual role
         | _ -> false)

let wire_table_refs_by_ids ids wire_table =
  let wanted = Hashtbl.create 16 in
  ids |> List.iter (fun id -> Hashtbl.replace wanted id ());
  wire_table
  |> List.filter (fun wire ->
         match assoc_string "wireId" wire with
         | Some wire_id -> Hashtbl.mem wanted wire_id
         | None -> false)

let value_names_from_ref_field field instructions =
  instructions
  |> List.concat_map (assoc_list field)
  |> List.filter_map (function
       | `Assoc _ as value -> assoc_string "compactName" value
       | _ -> None)
  |> unique_strings

let wire_table_refs_by_value_names names wire_table =
  let rows_by_name = Hashtbl.create 16 in
  wire_table
  |> List.iter (fun wire ->
         match (assoc_string "sourceKind" wire, assoc_string "valueName" wire) with
         | Some "value", Some value_name ->
             if not (Hashtbl.mem rows_by_name value_name) then
               Hashtbl.add rows_by_name value_name wire
         | _ -> ());
  names |> List.filter_map (Hashtbl.find_opt rows_by_name)

let ledger_wire_refs_for_field field instructions wire_table =
  let names = value_names_from_ref_field field instructions in
  wire_table_refs_by_value_names names wire_table
  |> List.filter (fun wire ->
         match assoc_string "role" wire with
         | Some "ledger" -> true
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

let host_call_argument_wire_ids instructions =
  instructions
  |> List.filter (fun instr ->
         match assoc_string "opcode" instr with
         | Some "draft.host-call" -> true
         | _ -> false)
  |> List.concat_map (assoc_string_list "argumentExpressionInputWireIds")
  |> List.sort_uniq String.compare

let host_call_return_wire_ids instructions =
  instructions
  |> List.filter (fun instr ->
         match assoc_string "opcode" instr with
         | Some "draft.host-call" -> true
         | _ -> false)
  |> List.concat_map (assoc_string_list "outputWireIds")
  |> List.sort_uniq String.compare

let source_instruction_ref ~source_wire_program ~draft_opcode instr =
  let source_digest, source_digest_algorithm =
    ( `String (Digest.string (Yojson.Safe.to_string instr) |> Digest.to_hex),
      `String "md5" )
  in
  `Assoc
    [
      ("sourceArtifact", `String source_wire_program);
      ( "sourceInstructionId",
        Option.value (assoc "instructionId" instr) ~default:`Null );
      ("sourceInstructionDigest", source_digest);
      ("sourceInstructionDigestAlgorithm", source_digest_algorithm);
      ("draftOpcode", `String draft_opcode);
      ("wireOpcode", `String (wire_opcode_of_draft_opcode draft_opcode));
    ]

let wire_instruction_json ~source_wire_program phase instr =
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
       ( "sourceInstructionRef",
         source_instruction_ref ~source_wire_program ~draft_opcode instr );
       ("sourceInstruction", instr);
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
        (assoc_string "mapReadModifyOperator" instr))

let unsupported_opcode_rows instructions =
  instructions
  |> List.filter_map (fun instr ->
         match assoc_string "wireOpcode" instr with
         (* MZK-O SITE-3: exact token match; the producer emits only the
            fixed wire.unlowered token for unlowered instructions. *)
         | Some opcode when String.equal opcode "wire.unlowered" ->
             Some
               (`Assoc
                 [
                   ( "sourceInstructionId",
                     Option.value
                       (assoc "sourceInstructionId" instr)
                       ~default:`Null );
                   ("wireOpcode", `String opcode);
                   ( "draftOpcode",
                     Option.value (assoc "draftOpcode" instr) ~default:`Null );
                 ])
         | _ -> None)

let unknown_wire_rows instructions =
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
                       if starts_with ~prefix:"wire-unknown:" wire_id then
                         Some
                           (`Assoc
                             [
                               ("instructionId", `String instruction_id);
                               ("field", `String field_name);
                               ("wireId", `String wire_id);
                             ])
                       else None)))
  |> unique_rows (function
       | `Assoc fields ->
           let instruction_id =
             match List.assoc_opt "instructionId" fields with
             | Some (`String value) -> value
             | _ -> ""
           in
           let field =
             match List.assoc_opt "field" fields with
             | Some (`String value) -> value
             | _ -> ""
           in
           let wire_id =
             match List.assoc_opt "wireId" fields with
             | Some (`String value) -> value
             | _ -> ""
           in
           instruction_id ^ ":" ^ field ^ ":" ^ wire_id
       | _ -> "")

let wire_validation_failure_status ~unsupported_opcodes ~unknown_wires
    ~ready_for_encoder =
  if ready_for_encoder then "wire-validation-ready"
  else
    match (unsupported_opcodes <> [], unknown_wires <> []) with
    | true, true ->
        "blocked-by-wire-unsupported-opcodes-and-unresolved-references"
    | true, false -> "blocked-by-wire-unsupported-opcodes"
    | false, true -> "blocked-by-wire-unresolved-references"
    | false, false -> "blocked-by-wire-validation"

let wire_validation_failure_codes ~unsupported_opcodes ~unknown_wires =
  (if unsupported_opcodes = [] then []
   else [ "direct-wire-unsupported-draft-opcode" ])
  @
  if unknown_wires = [] then []
  else [ "direct-wire-unresolved-reference" ]

let wire_validation_json expression_program operation_program =
  let instructions = expression_program @ operation_program in
  let unsupported_opcodes = unsupported_opcode_rows instructions in
  let unknown_wires = unknown_wire_rows instructions in
  let ready_for_encoder = unsupported_opcodes = [] && unknown_wires = [] in
  let validation_status =
    wire_validation_failure_status ~unsupported_opcodes ~unknown_wires
      ~ready_for_encoder
  in
  let validation_failure_codes =
    wire_validation_failure_codes ~unsupported_opcodes ~unknown_wires
  in
  `Assoc
    [
      ("readyForEncoder", `Bool ready_for_encoder);
      ("validationStatus", `String validation_status);
      ("validationFailureCodes", string_list_json validation_failure_codes);
      ("supportedWireOpcodes", `Bool (unsupported_opcodes = []));
      ("resolvedWireReferences", `Bool (unknown_wires = []));
      ("instructionCount", `Int (List.length instructions));
      ("expressionInstructionCount", `Int (List.length expression_program));
      ("operationInstructionCount", `Int (List.length operation_program));
      ( "unsupportedWireOpcodeCount",
        `Int (List.length unsupported_opcodes) );
      ( "unknownWireReferenceCount",
        `Int (List.length unknown_wires) );
      ("unsupportedWireOpcodes", `List unsupported_opcodes);
      ("unknownWireReferences", `List unknown_wires);
    ]

let circuit_wire_program_json ~source_wire_program circuit =
  let wire_table = assoc_list "wireTable" circuit in
  let expression_instructions = assoc_list "expressionInstructions" circuit in
  let operation_instructions = assoc_list "instructions" circuit in
  let all_instructions = expression_instructions @ operation_instructions in
  let expression_program =
    List.map
      (wire_instruction_json ~source_wire_program "expression")
      expression_instructions
  in
  let operation_program =
    List.map
      (wire_instruction_json ~source_wire_program "operation")
      operation_instructions
  in
  let wire_validation =
    wire_validation_json expression_program operation_program
  in
  let ready_for_encoder =
    match assoc_bool "readyForEncoder" wire_validation with
    | Some value -> value
    | None -> false
  in
  let expression_instruction_ids =
    expression_instructions |> List.filter_map (assoc_string "instructionId")
  in
  let operation_instruction_ids =
    operation_instructions |> List.filter_map (assoc_string "instructionId")
  in
  let witness_callback_argument_wire_ids =
    host_call_argument_wire_ids operation_instructions
  in
  let witness_callback_return_wire_ids =
    host_call_return_wire_ids operation_instructions
  in
  `Assoc
    [
      ("sourceName", Option.value (assoc "sourceName" circuit) ~default:`Null);
      ("compactName", Option.value (assoc "compactName" circuit) ~default:`Null);
      ("returnType", Option.value (assoc "returnType" circuit) ~default:`Null);
      ("wireProgramReady", `Bool (bool_field_or_false "draftReady" circuit));
      ( "sourceDraftReady",
        Option.value (assoc "draftReady" circuit) ~default:`Null );
      ("readyForEncoder", `Bool ready_for_encoder);
      ("wireValidation", wire_validation);
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("wireTable", `List wire_table);
      ( "publicInputWires",
        `List (wire_table_refs_by_role "public-input" wire_table) );
      ( "ledgerReadWires",
        `List (ledger_wire_refs_for_field "valueReads" all_instructions wire_table)
      );
      ( "ledgerWriteWires",
        `List
          (ledger_wire_refs_for_field "valueWrites" operation_instructions
             wire_table) );
      ( "witnessCallbackArgumentWireIds",
        string_list_json witness_callback_argument_wire_ids );
      ( "witnessCallbackArgumentWires",
        `List
          (wire_table_refs_by_ids witness_callback_argument_wire_ids wire_table) );
      ( "witnessCallbackReturnWireIds",
        string_list_json witness_callback_return_wire_ids );
      ( "witnessCallbackReturnWires",
        `List (wire_table_refs_by_ids witness_callback_return_wire_ids wire_table)
      );
      ( "witnessStorageWires",
        `List (wire_table_refs_by_role "witness" wire_table) );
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

let skipped_ready_summary ~source_wire_program circuit =
  let readiness = assoc "emitterReadiness" circuit in
  let reasons =
    match readiness with
    | None -> []
    | Some value -> assoc_list "unsupportedReasons" value
  in
  let blocked_wire_program = circuit_wire_program_json ~source_wire_program circuit in
  `Assoc
    [
      ("sourceName", Option.value (assoc "sourceName" circuit) ~default:`Null);
      ("compactName", Option.value (assoc "compactName" circuit) ~default:`Null);
      ("draftReady", Option.value (assoc "draftReady" circuit) ~default:`Null);
      ("reasons", `List reasons);
      ("blockedWireProgramAvailable", `Bool true);
      ("blockedWireProgram", blocked_wire_program);
    ]

let skipped_circuit_summary ~source_wire_program skipped =
  let blocked_draft =
    match assoc "blockedDraft" skipped with
    | Some (`Assoc _ as draft) -> Some draft
    | _ -> None
  in
  `Assoc
    ([
       ("sourceName", Option.value (assoc "sourceName" skipped) ~default:`Null);
       ("compactName", Option.value (assoc "compactName" skipped) ~default:`Null);
       ("draftReady", `Bool false);
       ("reasons", `List (assoc_list "reasons" skipped));
       ("blockedWireProgramAvailable", `Bool (blocked_draft <> None));
     ]
    @ opt_json_field "blockedWireProgram"
        (Option.map (circuit_wire_program_json ~source_wire_program) blocked_draft))

let circuit_ready_for_encoder = function
  | `Assoc fields -> (
      match List.assoc_opt "readyForEncoder" fields with
      | Some (`Bool value) -> value
      | _ -> false)
  | _ -> false

let circuit_validation_list field = function
  | `Assoc fields -> (
      match List.assoc_opt "wireValidation" fields with
      | Some validation -> assoc_list field validation
      | None -> [])
  | _ -> []

let top_level_validation circuit_rows =
  let ready_for_encoder =
    circuit_rows <> [] && List.for_all circuit_ready_for_encoder circuit_rows
  in
  let unsupported_opcodes =
    circuit_rows
    |> List.concat_map (circuit_validation_list "unsupportedWireOpcodes")
  in
  let unknown_wires =
    circuit_rows
    |> List.concat_map (circuit_validation_list "unknownWireReferences")
  in
  let validation_failure_status =
    wire_validation_failure_status ~unsupported_opcodes ~unknown_wires
      ~ready_for_encoder
  in
  let validation_failure_codes =
    wire_validation_failure_codes ~unsupported_opcodes ~unknown_wires
  in
  `Assoc
    [
      ("readyForEncoder", `Bool ready_for_encoder);
      ("validationStatus", `String validation_failure_status);
      ("validationFailureCodes", string_list_json validation_failure_codes);
      ("validatedCircuitCount", `Int (List.length circuit_rows));
      ( "blockedCircuitCount",
        `Int
          (List.length
             (List.filter
                (fun row -> not (circuit_ready_for_encoder row))
                circuit_rows)) );
      ( "unsupportedWireOpcodeCount",
        `Int (List.length unsupported_opcodes) );
      ( "unknownWireReferenceCount",
        `Int (List.length unknown_wires) );
    ]

let wire_program_status ~emitted_names ~ready_for_encoder validation =
  if emitted_names = [] then "no-wire-program-circuits"
  else if not ready_for_encoder then
    Option.value
      (assoc_string "validationStatus" validation)
      ~default:"blocked-by-wire-validation"
  else "wire-program-ready"

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json") ir =
  let draft = Direct_zkir_draft.to_yojson ~source_plan ir in
  let ready_circuits, unready_circuits =
    assoc_list "circuits" draft
    |> List.partition (bool_field_or_false "draftReady")
  in
  let emitted_names =
    ready_circuits |> List.filter_map (assoc_string "compactName")
  in
  let circuit_rows =
    List.map (circuit_wire_program_json ~source_wire_program) ready_circuits
  in
  let validation = top_level_validation circuit_rows in
  let ready_for_encoder =
    match assoc_bool "readyForEncoder" validation with
    | Some value -> value
    | None -> false
  in
  let status =
    wire_program_status ~emitted_names ~ready_for_encoder validation
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-wire-program");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String status);
      ("artifactKind", `String "cabol-internal-wire-program");
      ("emitterScope", `String "deterministic-boundary-circuit");
      ("readyForEncoder", `Bool ready_for_encoder);
      ("wireValidation", validation);
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("sourcePlan", `String source_plan);
      ("sourceDraft", `String source_draft);
      ("contract", Option.value (assoc "contract" draft) ~default:`Null);
      ("eligibleCircuits", `List (assoc_list "eligibleCircuits" draft));
      ("wireProgramCircuits", string_list_json emitted_names);
      ( "skippedCircuits",
        `List
          (List.map (skipped_ready_summary ~source_wire_program) unready_circuits
          @ List.map (skipped_circuit_summary ~source_wire_program)
              (assoc_list "skippedCircuits" draft)) );
      ("circuits", `List circuit_rows);
      ( "message",
        `String
          "CABOL emitted an internal wire program for direct-ZKIR research. This is not official Midnight ZKIR and cannot replace Compact-generated .zkir/.bzkir artifacts." );
    ]

let render ?source_plan ?source_draft ?source_wire_program ir =
  to_yojson ?source_plan ?source_draft ?source_wire_program ir
  |> Midnight_ir.pp_json

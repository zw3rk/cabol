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

let raw_encoder_path compact_name =
  Printf.sprintf "direct-zkir/raw-encoder/%s.zkir.encoder.json" compact_name

let has_field name = function
  | `Assoc fields -> List.mem_assoc name fields
  | _ -> false

let assoc_object name json =
  match assoc name json with Some (`Assoc _ as value) -> Some value | _ -> None

let payload_digest_json row =
  match assoc_object "encoderPayload" row with
  | None -> (`Null, `Null)
  | Some payload ->
      ( `String (Digest.string (Yojson.Safe.to_string payload) |> Digest.to_hex),
        `String "md5" )

let validation_bool name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with
      | Some (`Bool value) -> value
      | _ -> false)
  | _ -> false

let raw_preview_program_complete row =
  match assoc "rawPreviewProgramValidation" row with
  | Some validation ->
      validation_bool "programRowsComplete" validation
      && validation_bool "programLineNumbersAligned" validation
      && validation_bool "programRowsHaveEncoderPayloads" validation
      && validation_bool "programRowsHavePayloadSummaries" validation
  | None -> false

let supported_preview_opcode = function
  | "expr.reference"
  | "expr.persistent-hash"
  | "expr.map-lookup"
  | "expr.length-property"
  | "expr.includes-call"
  | "expr.index-access"
  | "expr.function-call"
  | "expr.data-constr-call"
  | "expr.unary-op"
  | "expr.conditional"
  | "expr.slice"
  | "expr.bytes-concat"
  | "expr.binary-op"
  | "expr.boolean-literal"
  | "expr.bytes-literal"
  | "expr.uint-literal"
  | "expr.pad-bytes-literal"
  | "assign"
  | "branch"
  | "return"
  | "return-unit"
  | "map-insert"
  | "host-call"
  | "reject"
  | "display" ->
      true
  | _ -> false

(* MZK-O SITE-4: fixed token; the preview opcode is preserved in the
   row's previewOpcode field. *)
let encoder_opcode preview_opcode =
  if supported_preview_opcode preview_opcode then "encode." ^ preview_opcode
  else "encode.unlowered"

let wire_opcode_of_preview_opcode preview_opcode = "wire." ^ preview_opcode

let required_encoder_payload_fields preview_opcode =
  Direct_zkir_encoder_input.required_payload_fields
    (wire_opcode_of_preview_opcode preview_opcode)

let raw_encoder_program_row index row =
  let preview_opcode =
    Option.value (assoc_string "previewOpcode" row) ~default:"<missing>"
  in
  let payload_digest, payload_digest_algorithm =
    match (assoc "encoderPayloadDigest" row, assoc "encoderPayloadDigestAlgorithm" row) with
    | Some digest, Some algorithm -> (digest, algorithm)
    | _ -> payload_digest_json row
  in
  `Assoc
    ([
       ("sequence", `Int (index + 1));
       ("sourcePreviewLine", Option.value (assoc "line" row) ~default:`Null);
       ( "instructionId",
         Option.value (assoc "instructionId" row) ~default:`Null );
       ("wireOpcode", Option.value (assoc "wireOpcode" row) ~default:`Null);
       ("previewOpcode", `String preview_opcode);
       ("encoderOpcode", `String (encoder_opcode preview_opcode));
       ( "inputWireIds",
         Option.value (assoc "inputWireIds" row) ~default:(`List []) );
       ( "outputWireIds",
         Option.value (assoc "outputWireIds" row) ~default:(`List []) );
     ]
    @ opt_string_field "draftOpcode" (assoc_string "draftOpcode" row)
    @ opt_string_field "expressionId" (assoc_string "expressionId" row)
    @ opt_string_field "operationId" (assoc_string "operationId" row)
    @ opt_string_field "mapWriteOperation"
        (assoc_string "mapWriteOperation" row)
    @ opt_string_field "mapWriteSourceOperation"
        (assoc_string "mapWriteSourceOperation" row)
    @ opt_string_field "mapWriteSemantics"
        (assoc_string "mapWriteSemantics" row)
    @ opt_json_field "mapReadModifyWrite" (assoc "mapReadModifyWrite" row)
    @ opt_string_field "mapReadModifyOperator"
        (assoc_string "mapReadModifyOperator" row)
    @ opt_json_field "sourceInstructionRef" (assoc "sourceInstructionRef" row)
    @ opt_string_field "payloadSummary" (assoc_string "payloadSummary" row)
    @ [
        ("encoderPayloadDigest", payload_digest);
        ("encoderPayloadDigestAlgorithm", payload_digest_algorithm);
      ]
    @ opt_json_field "encoderPayload" (assoc "encoderPayload" row))

let required_encoder_fields =
  [
    "sequence";
    "sourcePreviewLine";
    "instructionId";
    "wireOpcode";
    "previewOpcode";
    "encoderOpcode";
    "inputWireIds";
    "outputWireIds";
    "sourceInstructionRef";
    "payloadSummary";
    "encoderPayloadDigest";
    "encoderPayloadDigestAlgorithm";
    "encoderPayload";
  ]

let row_instruction_id = function
  | `Assoc fields -> (
      match List.assoc_opt "instructionId" fields with
      | Some (`String value) -> value
      | _ -> "<unknown>")
  | _ -> "<unknown>"

let missing_encoder_field_rows encoder_rows =
  encoder_rows
  |> List.mapi (fun index row ->
         required_encoder_fields
         |> List.filter (fun field -> not (has_field field row))
         |> List.map (fun field ->
                `Assoc
                  [
                    ("rowIndex", `Int index);
                    ("instructionId", `String (row_instruction_id row));
                    ("field", `String field);
                  ]))
  |> List.concat

let unsupported_encoder_opcode_rows encoder_rows =
  encoder_rows
  |> List.filter_map (fun row ->
         match assoc_string "previewOpcode" row with
         | Some preview_opcode when supported_preview_opcode preview_opcode -> None
         | Some preview_opcode ->
             Some
               (`Assoc
                 [
                   ("instructionId", `String (row_instruction_id row));
                   ("previewOpcode", `String preview_opcode);
                   ( "encoderOpcode",
                     `String (encoder_opcode preview_opcode) );
                 ])
         | None ->
             Some
               (`Assoc
                 [
                   ("instructionId", `String (row_instruction_id row));
                   ("previewOpcode", `Null);
                   ("encoderOpcode", `String "encode.unlowered");
                 ]))

let missing_encoder_payload_field_rows encoder_rows =
  encoder_rows
  |> List.mapi (fun index row ->
         match assoc_string "previewOpcode" row with
         | Some preview_opcode when supported_preview_opcode preview_opcode -> (
             match assoc_object "encoderPayload" row with
             | Some payload ->
                 required_encoder_payload_fields preview_opcode
                 |> List.filter (fun field -> not (has_field field payload))
                 |> List.map (fun field ->
                        `Assoc
                          [
                            ("rowIndex", `Int index);
                            ("instructionId", `String (row_instruction_id row));
                            ("previewOpcode", `String preview_opcode);
                            ( "encoderOpcode",
                              `String (encoder_opcode preview_opcode) );
                            ("field", `String ("encoderPayload." ^ field));
                          ])
             | None ->
                 [
                   `Assoc
                     [
                       ("rowIndex", `Int index);
                       ("instructionId", `String (row_instruction_id row));
                       ("previewOpcode", `String preview_opcode);
                       ( "encoderOpcode",
                         `String (encoder_opcode preview_opcode) );
                       ("field", `String "encoderPayload");
                     ];
                 ])
         | _ -> [])
  |> List.concat

let raw_encoder_validation_json ~preview_ready ~program_complete program_rows
    encoder_rows =
  let missing_fields = missing_encoder_field_rows encoder_rows in
  let missing_payload_fields = missing_encoder_payload_field_rows encoder_rows in
  let unsupported_opcodes = unsupported_encoder_opcode_rows encoder_rows in
  let instruction_count = List.length program_rows in
  let encoder_count = List.length encoder_rows in
  let rows_complete =
    program_complete && instruction_count = encoder_count && missing_fields = []
  in
  let payloads_complete = missing_payload_fields = [] in
  let supported_opcodes = unsupported_opcodes = [] in
  `Assoc
    [
      ( "readyForRawEncoding",
        `Bool
          (preview_ready && rows_complete && payloads_complete
         && supported_opcodes) );
      ("inputRawPreviewReady", `Bool preview_ready);
      ("rawPreviewProgramComplete", `Bool program_complete);
      ("expectedInstructionCount", `Int instruction_count);
      ("rawEncoderInstructionCount", `Int encoder_count);
      ("rawEncoderRowsComplete", `Bool rows_complete);
      ("rawEncoderPayloadsComplete", `Bool payloads_complete);
      ("supportedEncoderOpcodes", `Bool supported_opcodes);
      ("missingEncoderFields", `List missing_fields);
      ("missingEncoderPayloadFields", `List missing_payload_fields);
      ("unsupportedEncoderOpcodes", `List unsupported_opcodes);
    ]

let circuit_raw_encoder_json ?(blocked_for_raw_encoder = false) contract row =
  let preview_ready = Option.value (assoc_bool "readyForRawPreview" row) ~default:false in
  let program_complete = raw_preview_program_complete row in
  let program_rows = assoc_list "rawPreviewProgram" row in
  let encoder_rows = List.mapi raw_encoder_program_row program_rows in
  let compact_name = assoc_string "compactName" row in
  let validation =
    raw_encoder_validation_json ~preview_ready ~program_complete program_rows
      encoder_rows
  in
  `Assoc
    ([
       ("sourceName", Option.value (assoc "sourceName" row) ~default:`Null);
       ("compactName", Option.value (assoc "compactName" row) ~default:`Null);
       ("returnType", Option.value (assoc "returnType" row) ~default:`Null);
       ( "readyForRawEncoder",
         `Bool (validation_bool "readyForRawEncoding" validation) );
       ( "rawEncoderPath",
         match
           ( validation_bool "readyForRawEncoding" validation
             && not blocked_for_raw_encoder,
             compact_name )
         with
         | true, Some name -> `String (raw_encoder_path name)
         | _ -> `Null );
       ("rawEncoderValidation", validation);
       ("rawEncoderInstructionCount", `Int (List.length encoder_rows));
       ("rawEncoderProgram", `List encoder_rows);
       ("contract", `String contract);
       ( "publicInputWireIds",
         Option.value (assoc "publicInputWireIds" row) ~default:(`List []) );
       ( "publicInputWires",
         Option.value (assoc "publicInputWires" row) ~default:(`List []) );
       ( "ledgerReadWireIds",
         Option.value (assoc "ledgerReadWireIds" row) ~default:(`List []) );
       ( "ledgerReadWires",
         Option.value (assoc "ledgerReadWires" row) ~default:(`List []) );
       ( "ledgerWriteWireIds",
         Option.value (assoc "ledgerWriteWireIds" row) ~default:(`List []) );
       ( "ledgerWriteWires",
         Option.value (assoc "ledgerWriteWires" row) ~default:(`List []) );
       ( "witnessCallbackArgumentWireIds",
         Option.value
           (assoc "witnessCallbackArgumentWireIds" row)
           ~default:(`List []) );
       ( "witnessCallbackArgumentWires",
         Option.value
           (assoc "witnessCallbackArgumentWires" row)
           ~default:(`List []) );
       ( "witnessCallbackReturnWireIds",
         Option.value
           (assoc "witnessCallbackReturnWireIds" row)
           ~default:(`List []) );
       ( "witnessCallbackReturnWires",
         Option.value
           (assoc "witnessCallbackReturnWires" row)
           ~default:(`List []) );
       ( "witnessStorageWires",
         Option.value (assoc "witnessStorageWires" row) ~default:(`List []) );
       ( "returnWireIds",
         Option.value (assoc "returnWireIds" row) ~default:(`List []) );
       ("returnWires", Option.value (assoc "returnWires" row) ~default:(`List []));
       ( "sourceRawPreviewPath",
         Option.value (assoc "rawPreviewPath" row) ~default:`Null );
       ( "sourceRawPreviewProgramPath",
         Option.value (assoc "rawPreviewProgramPath" row) ~default:`Null );
     ]
    @
    (if blocked_for_raw_encoder then [ ("blockedForRawEncoder", `Bool true) ]
     else [])
    @ opt_json_field "rawPreviewProgramValidation"
        (assoc "rawPreviewProgramValidation" row))

let skipped_circuit_summary contract skipped =
  let blocked_raw_preview =
    match assoc "blockedRawPreview" skipped with
    | Some (`Assoc _ as raw_preview) -> Some raw_preview
    | _ -> None
  in
  `Assoc
    ([
       ("sourceName", Option.value (assoc "sourceName" skipped) ~default:`Null);
       ("compactName", Option.value (assoc "compactName" skipped) ~default:`Null);
       ("draftReady", Option.value (assoc "draftReady" skipped) ~default:`Null);
       ("reasons", `List (assoc_list "reasons" skipped));
       ( "blockedWireProgramAvailable",
         Option.value (assoc "blockedWireProgramAvailable" skipped)
           ~default:(`Bool false) );
       ( "blockedEncoderInputAvailable",
         Option.value (assoc "blockedEncoderInputAvailable" skipped)
           ~default:(`Bool false) );
       ( "blockedRawPreviewAvailable",
         Option.value (assoc "blockedRawPreviewAvailable" skipped)
           ~default:(`Bool false) );
       ( "blockedRawEncoderAvailable",
         `Bool (blocked_raw_preview <> None) );
     ]
    @ opt_json_field "blockedWireProgram" (assoc "blockedWireProgram" skipped)
    @ opt_json_field "blockedEncoderInput" (assoc "blockedEncoderInput" skipped)
    @ opt_json_field "blockedRawPreview" blocked_raw_preview
    @ opt_json_field "blockedRawEncoder"
        (Option.map
           (fun raw_preview ->
             circuit_raw_encoder_json ~blocked_for_raw_encoder:true contract
               raw_preview)
           blocked_raw_preview))

let raw_encoder_row_ready row =
  match assoc "rawEncoderValidation" row with
  | Some validation -> validation_bool "readyForRawEncoding" validation
  | None -> false

let ready_circuit_names rows =
  rows |> List.filter raw_encoder_row_ready |> List.filter_map (assoc_string "compactName")

let status_of rows =
  let ready_count = rows |> List.filter raw_encoder_row_ready |> List.length in
  if rows = [] then "no-raw-encoder-circuits"
  else if ready_count = List.length rows then "raw-encoder-ready"
  else if ready_count = 0 then "blocked-by-raw-preview-validation"
  else "partial-raw-encoder-ready"

let validation_json rows =
  let ready_rows = List.filter raw_encoder_row_ready rows in
  `Assoc
    [
      ("readyForRawEncoder", `Bool (rows <> [] && List.length ready_rows = List.length rows));
      ("validatedCircuitCount", `Int (List.length rows));
      ("rawEncoderCircuitCount", `Int (List.length ready_rows));
      ("blockedCircuitCount", `Int (List.length rows - List.length ready_rows));
    ]

let raw_encoder_file_json (_circuit, path, _content) = `String path

let circuit_raw_encoder_program_json ~source_plan ~source_draft
    ~source_wire_program ~source_encoder_input ~source_raw_preview contract row =
  let compact_name =
    Option.value (assoc_string "compactName" row) ~default:"<anonymous>"
  in
  let raw_encoder_path = raw_encoder_path compact_name in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-raw-encoder-program");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("artifactKind", `String "cabol-experimental-raw-zkir-encoder-program");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("contract", `String contract);
      ("circuit", `String compact_name);
      ("rawEncoderPath", `String raw_encoder_path);
      ( "publicInputWireIds",
        Option.value (assoc "publicInputWireIds" row) ~default:(`List []) );
      ( "publicInputWires",
        Option.value (assoc "publicInputWires" row) ~default:(`List []) );
      ( "ledgerReadWireIds",
        Option.value (assoc "ledgerReadWireIds" row) ~default:(`List []) );
      ( "ledgerReadWires",
        Option.value (assoc "ledgerReadWires" row) ~default:(`List []) );
      ( "ledgerWriteWireIds",
        Option.value (assoc "ledgerWriteWireIds" row) ~default:(`List []) );
      ( "ledgerWriteWires",
        Option.value (assoc "ledgerWriteWires" row) ~default:(`List []) );
      ( "witnessCallbackArgumentWireIds",
        Option.value
          (assoc "witnessCallbackArgumentWireIds" row)
          ~default:(`List []) );
      ( "witnessCallbackArgumentWires",
        Option.value
          (assoc "witnessCallbackArgumentWires" row)
          ~default:(`List []) );
      ( "witnessCallbackReturnWireIds",
        Option.value
          (assoc "witnessCallbackReturnWireIds" row)
          ~default:(`List []) );
      ( "witnessCallbackReturnWires",
        Option.value
          (assoc "witnessCallbackReturnWires" row)
          ~default:(`List []) );
      ( "witnessStorageWires",
        Option.value (assoc "witnessStorageWires" row) ~default:(`List []) );
      ( "returnWireIds",
        Option.value (assoc "returnWireIds" row) ~default:(`List []) );
      ("returnWires", Option.value (assoc "returnWires" row) ~default:(`List []));
      ("sourcePlan", `String source_plan);
      ("sourceDraft", `String source_draft);
      ("sourceWireProgram", `String source_wire_program);
      ("sourceEncoderInput", `String source_encoder_input);
      ("sourceRawPreview", `String source_raw_preview);
      ( "sourceRawPreviewPath",
        Option.value (assoc "sourceRawPreviewPath" row) ~default:`Null );
      ( "sourceRawPreviewProgramPath",
        Option.value (assoc "sourceRawPreviewProgramPath" row) ~default:`Null );
      ( "instructionCount",
        Option.value (assoc "rawEncoderInstructionCount" row) ~default:`Null );
      ( "rawEncoderValidation",
        Option.value (assoc "rawEncoderValidation" row) ~default:`Null );
      ( "rawEncoderProgram",
        Option.value (assoc "rawEncoderProgram" row) ~default:(`List []) );
    ]

let raw_encoder_file_rows ~source_plan ~source_draft ~source_wire_program
    ~source_encoder_input ~source_raw_preview contract rows =
  rows
  |> List.filter_map (fun row ->
         match
           ( raw_encoder_row_ready row,
             assoc_string "compactName" row,
             assoc_string "rawEncoderPath" row )
         with
         | true, Some compact_name, Some path ->
             let content =
               circuit_raw_encoder_program_json ~source_plan ~source_draft
                 ~source_wire_program ~source_encoder_input ~source_raw_preview
                 contract row
               |> Midnight_ir.pp_json
             in
             Some (compact_name, path, content)
         | _ -> None)

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_raw_preview = "contract.direct-zkir-raw-preview.json") ir =
  let raw_preview =
    Direct_zkir_raw_preview.to_yojson ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ir
  in
  let contract =
    Option.value (assoc_string "contract" raw_preview) ~default:"<unknown>"
  in
  let rows =
    assoc_list "circuits" raw_preview |> List.map (circuit_raw_encoder_json contract)
  in
  let ready_names = ready_circuit_names rows in
  let encoder_files =
    raw_encoder_file_rows ~source_plan ~source_draft ~source_wire_program
      ~source_encoder_input ~source_raw_preview contract rows
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-raw-encoder");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (status_of rows));
      ("artifactKind", `String "cabol-experimental-raw-zkir-encoder");
      ("emitterScope", `String "deterministic-boundary-circuit");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("rawEncoderEmitted", `Bool (ready_names <> []));
      ("rawEncoderValidation", validation_json rows);
      ("rawEncoderFiles", `List (List.map raw_encoder_file_json encoder_files));
      ("sourcePlan", `String source_plan);
      ("sourceDraft", `String source_draft);
      ("sourceWireProgram", `String source_wire_program);
      ("sourceEncoderInput", `String source_encoder_input);
      ("sourceRawPreview", `String source_raw_preview);
      ("contract", Option.value (assoc "contract" raw_preview) ~default:`Null);
      ( "eligibleCircuits",
        Option.value (assoc "eligibleCircuits" raw_preview) ~default:(`List [])
      );
      ("rawEncoderCircuits", string_list_json ready_names);
      ( "skippedCircuits",
        `List
          (List.map (skipped_circuit_summary contract)
             (assoc_list "skippedCircuits" raw_preview))
      );
      ("circuits", `List rows);
      ( "message",
        `String
          (String.concat " "
             [
               "CABOL emitted an experimental raw-encoder handoff from";
               "validated preview-program rows. This is not official";
               "Midnight ZKIR and cannot replace Compact-generated";
               "ZKIR artifacts.";
             ]) );
    ]

let encoder_files ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_raw_preview = "contract.direct-zkir-raw-preview.json") ir =
  let json =
    to_yojson ~source_plan ~source_draft ~source_wire_program
      ~source_encoder_input ~source_raw_preview ir
  in
  let contract = Option.value (assoc_string "contract" json) ~default:"<unknown>" in
  raw_encoder_file_rows ~source_plan ~source_draft ~source_wire_program
    ~source_encoder_input ~source_raw_preview contract (assoc_list "circuits" json)

let render ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ?source_raw_preview ir =
  to_yojson ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ?source_raw_preview ir
  |> Midnight_ir.pp_json

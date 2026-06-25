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
  match assoc name json with Some (`Int value) -> Some value | _ -> None

let assoc_list name json =
  match assoc name json with Some (`List values) -> values | _ -> []

let assoc_string_list name json =
  assoc_list name json
  |> List.filter_map (function `String value -> Some value | _ -> None)

let opt_string_field name = function
  | None -> []
  | Some value -> [ (name, `String value) ]

let opt_json_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

let validation_bool name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with
      | Some (`Bool value) -> value
      | _ -> false)
  | _ -> false

let raw_text_candidate_path compact_name =
  Printf.sprintf "direct-zkir/raw-text/%s.zkir.candidate" compact_name

let raw_text_candidate_map_path compact_name =
  raw_text_candidate_path compact_name ^ ".map.json"

let line_count text =
  if text = "" then 0
  else
    text |> String.split_on_char '\n'
    |> List.filter (fun line -> String.trim line <> "")
    |> List.length

let byte_length text = String.length text

let digest_json text =
  if text = "" then (`Null, `Null)
  else (`String (Digest.string text |> Digest.to_hex), `String "md5")

let bracketed values = "[" ^ String.concat ", " values ^ "]"

let field_as_text name row =
  match assoc name row with
  | Some (`String value) -> value
  | Some (`Int value) -> string_of_int value
  | Some (`Bool value) -> string_of_bool value
  | Some value -> Yojson.Safe.to_string value
  | None -> "null"

let row_instruction_id = function
  | `Assoc fields -> (
      match List.assoc_opt "instructionId" fields with
      | Some (`String value) -> value
      | _ -> "<unknown>")
  | _ -> "<unknown>"

let text_candidate_row_line row =
  let sequence = Option.value (assoc_int "sequence" row) ~default:0 in
  let instruction_id =
    Option.value (assoc_string "instructionId" row) ~default:"<unknown>"
  in
  let encoder_opcode =
    Option.value (assoc_string "encoderOpcode" row) ~default:"<missing>"
  in
  let preview_opcode =
    Option.value (assoc_string "previewOpcode" row) ~default:"<missing>"
  in
  let wire_opcode =
    Option.value (assoc_string "wireOpcode" row) ~default:"<missing>"
  in
  let inputs = bracketed (assoc_string_list "inputWireIds" row) in
  let outputs = bracketed (assoc_string_list "outputWireIds" row) in
  let payload =
    Option.value (assoc_string "payloadSummary" row) ~default:"<missing>"
  in
  let payload_digest =
    Option.value (assoc_string "encoderPayloadDigest" row) ~default:"<missing>"
  in
  Printf.sprintf
    "  instr %04d %s id=%s preview=%s wire=%s source-line=%s in=%s out=%s payload-digest=%s payload=%S"
    sequence encoder_opcode instruction_id preview_opcode wire_opcode
    (field_as_text "sourcePreviewLine" row)
    inputs outputs payload_digest payload

let raw_text_candidate_text ~contract ~source_raw_encoder ~compact_name
    ~return_type encoder_rows =
  String.concat "\n"
    ([
       "; cabol-direct-zkir-raw-text-candidate v1";
       "; experimental=true";
       "; official-zkir=false";
       "; raw-zkir-emitted=false";
       "; source-raw-encoder=" ^ source_raw_encoder;
       "contract " ^ contract;
       Printf.sprintf "circuit %s returns %s {" compact_name return_type;
     ]
    @ List.map text_candidate_row_line encoder_rows
    @ [ "}" ])
  ^ "\n"

let map_row line kind fields =
  `Assoc (("line", `Int line) :: ("kind", `String kind) :: fields)

let raw_text_candidate_instruction_map_row line row =
  map_row line "instruction"
    [
      ("sequence", Option.value (assoc "sequence" row) ~default:`Null);
      ("sourcePreviewLine", Option.value (assoc "sourcePreviewLine" row) ~default:`Null);
      ("instructionId", Option.value (assoc "instructionId" row) ~default:`Null);
      ("wireOpcode", Option.value (assoc "wireOpcode" row) ~default:`Null);
      ("previewOpcode", Option.value (assoc "previewOpcode" row) ~default:`Null);
      ("encoderOpcode", Option.value (assoc "encoderOpcode" row) ~default:`Null);
      ("inputWireIds", Option.value (assoc "inputWireIds" row) ~default:(`List []));
      ("outputWireIds", Option.value (assoc "outputWireIds" row) ~default:(`List []));
      ( "sourceInstructionRef",
        Option.value (assoc "sourceInstructionRef" row) ~default:`Null );
      ("payloadSummary", Option.value (assoc "payloadSummary" row) ~default:`Null);
      ( "encoderPayloadDigest",
        Option.value (assoc "encoderPayloadDigest" row) ~default:`Null );
      ( "encoderPayloadDigestAlgorithm",
        Option.value
          (assoc "encoderPayloadDigestAlgorithm" row)
          ~default:`Null );
      ("encoderPayload", Option.value (assoc "encoderPayload" row) ~default:`Null);
    ]

let raw_text_candidate_line_mappings ~contract ~source_raw_encoder
    ~compact_name ~return_type encoder_rows =
  [
    map_row 1 "header" [];
    map_row 2 "header" [];
    map_row 3 "header" [];
    map_row 4 "header" [];
    map_row 5 "source-raw-encoder"
      [ ("sourceRawEncoder", `String source_raw_encoder) ];
    map_row 6 "contract" [ ("contract", `String contract) ];
    map_row 7 "circuit"
      [
        ("compactName", `String compact_name);
        ("returnType", `String return_type);
      ];
  ]
  @ List.mapi
      (fun index row -> raw_text_candidate_instruction_map_row (8 + index) row)
      encoder_rows
  @ [ map_row (8 + List.length encoder_rows) "circuit-close" [] ]

let supported_text_opcode = function
  | "encode.expr.reference"
  | "encode.expr.persistent-hash"
  | "encode.expr.map-lookup"
  | "encode.expr.length-property"
  | "encode.expr.includes-call"
  | "encode.expr.index-access"
  | "encode.expr.function-call"
  | "encode.expr.data-constr-call"
  | "encode.expr.unary-op"
  | "encode.expr.conditional"
  | "encode.expr.slice"
  | "encode.expr.bytes-concat"
  | "encode.expr.binary-op"
  | "encode.expr.boolean-literal"
  | "encode.expr.bytes-literal"
  | "encode.expr.uint-literal"
  | "encode.expr.pad-bytes-literal"
  | "encode.assign"
  | "encode.branch"
  | "encode.return"
  | "encode.return-unit"
  | "encode.map-insert"
  | "encode.host-call"
  | "encode.reject"
  | "encode.display" ->
      true
  | _ -> false

let required_text_fields =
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

let has_field name = function
  | `Assoc fields -> List.mem_assoc name fields
  | _ -> false

let missing_text_field_rows encoder_rows =
  encoder_rows
  |> List.mapi (fun index row ->
         required_text_fields
         |> List.filter (fun field -> not (has_field field row))
         |> List.map (fun field ->
                `Assoc
                  [
                    ("rowIndex", `Int index);
                    ("instructionId", `String (row_instruction_id row));
                    ("field", `String field);
                  ]))
  |> List.concat

let unsupported_text_opcode_rows encoder_rows =
  encoder_rows
  |> List.filter_map (fun row ->
         match assoc_string "encoderOpcode" row with
         | Some encoder_opcode when supported_text_opcode encoder_opcode -> None
         | Some encoder_opcode ->
             Some
               (`Assoc
                 [
                   ("instructionId", `String (row_instruction_id row));
                   ("encoderOpcode", `String encoder_opcode);
                 ])
         | None ->
             Some
               (`Assoc
                 [
                   ("instructionId", `String (row_instruction_id row));
                   ("encoderOpcode", `Null);
                 ]))

let raw_encoder_rows_complete row =
  match assoc "rawEncoderValidation" row with
  | Some validation ->
      validation_bool "rawEncoderRowsComplete" validation
      && validation_bool "supportedEncoderOpcodes" validation
  | None -> false

let raw_encoder_payloads_complete row =
  match assoc "rawEncoderValidation" row with
  | Some validation -> validation_bool "rawEncoderPayloadsComplete" validation
  | None -> false

let raw_encoder_missing_payload_fields row =
  match assoc "rawEncoderValidation" row with
  | Some validation -> assoc_list "missingEncoderPayloadFields" validation
  | None -> []

let raw_text_candidate_validation_json ~raw_encoder_ready
    ~raw_encoder_rows_complete ~raw_encoder_payloads_complete
    ~missing_encoder_payload_fields ~text encoder_rows =
  let missing_fields = missing_text_field_rows encoder_rows in
  let unsupported_opcodes = unsupported_text_opcode_rows encoder_rows in
  let supported_opcodes = unsupported_opcodes = [] in
  let rows_present = encoder_rows <> [] in
  let text_nonempty = text <> "" in
  let rows_complete =
    raw_encoder_rows_complete && raw_encoder_payloads_complete && rows_present
    && missing_fields = []
  in
  `Assoc
    [
      ( "readyForRawTextCandidate",
        `Bool
          (raw_encoder_ready && rows_complete && supported_opcodes
         && text_nonempty) );
      ("inputRawEncoderReady", `Bool raw_encoder_ready);
      ("rawEncoderRowsComplete", `Bool raw_encoder_rows_complete);
      ("rawEncoderPayloadsComplete", `Bool raw_encoder_payloads_complete);
      ("rawTextCandidateRowsPresent", `Bool rows_present);
      ("rawTextCandidateRowsComplete", `Bool rows_complete);
      ("supportedTextOpcodes", `Bool supported_opcodes);
      ("rawTextCandidateNonEmpty", `Bool text_nonempty);
      ("rawTextCandidateInstructionCount", `Int (List.length encoder_rows));
      ("rawTextCandidateLineCount", `Int (line_count text));
      ("rawTextCandidateByteLength", `Int (byte_length text));
      ("missingEncoderPayloadFields", `List missing_encoder_payload_fields);
      ("missingTextCandidateFields", `List missing_fields);
      ("unsupportedTextOpcodes", `List unsupported_opcodes);
    ]

let raw_encoder_row_ready row =
  match assoc "rawEncoderValidation" row with
  | Some validation -> validation_bool "readyForRawEncoding" validation
  | None -> Option.value (assoc_bool "readyForRawEncoder" row) ~default:false

let circuit_raw_text_candidate_json ?(blocked_for_raw_text_candidate = false)
    ~source_raw_encoder contract row =
  let raw_encoder_ready = raw_encoder_row_ready row in
  let raw_encoder_rows_complete = raw_encoder_rows_complete row in
  let raw_encoder_payloads_complete = raw_encoder_payloads_complete row in
  let missing_encoder_payload_fields = raw_encoder_missing_payload_fields row in
  let encoder_rows = assoc_list "rawEncoderProgram" row in
  let compact_name = assoc_string "compactName" row in
  let return_type =
    Option.value (assoc_string "returnType" row) ~default:"[]"
  in
  let text =
    match (raw_encoder_ready, compact_name) with
    | true, Some compact_name ->
        raw_text_candidate_text ~contract ~source_raw_encoder ~compact_name
          ~return_type encoder_rows
    | _ -> ""
  in
  let validation =
    raw_text_candidate_validation_json ~raw_encoder_ready
      ~raw_encoder_rows_complete ~raw_encoder_payloads_complete
      ~missing_encoder_payload_fields ~text encoder_rows
  in
  let ready = validation_bool "readyForRawTextCandidate" validation in
  let digest, digest_algorithm = digest_json text in
  `Assoc
    ([
       ("sourceName", Option.value (assoc "sourceName" row) ~default:`Null);
       ("compactName", Option.value (assoc "compactName" row) ~default:`Null);
       ("returnType", Option.value (assoc "returnType" row) ~default:`Null);
       ("readyForRawTextCandidate", `Bool ready);
       ( "rawTextCandidatePath",
         match (ready && not blocked_for_raw_text_candidate, compact_name) with
         | true, Some name -> `String (raw_text_candidate_path name)
         | _ -> `Null );
       ( "rawTextCandidateMapPath",
         match (ready && not blocked_for_raw_text_candidate, compact_name) with
         | true, Some name -> `String (raw_text_candidate_map_path name)
         | _ -> `Null );
       ("rawTextCandidateValidation", validation);
       ("rawTextCandidateLineCount", `Int (line_count text));
       ("rawTextCandidateByteLength", `Int (byte_length text));
       ("rawTextCandidateDigest", if ready then digest else `Null);
       ("digestAlgorithm", if ready then digest_algorithm else `Null);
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
       ( "sourceRawEncoderPath",
         Option.value (assoc "rawEncoderPath" row) ~default:`Null );
       ( "sourceRawEncoderProgram",
         Option.value (assoc "rawEncoderProgram" row) ~default:(`List []) );
       ( "sourceRawEncoderValidation",
         Option.value (assoc "rawEncoderValidation" row) ~default:`Null );
     ]
    @
    (if blocked_for_raw_text_candidate then
       [ ("blockedForRawTextCandidate", `Bool true) ]
     else [])
    @
    if ready then [ ("rawTextCandidateText", `String text) ]
    else [ ("rawTextCandidateText", `Null) ])

let skipped_circuit_summary contract source_raw_encoder skipped =
  let blocked_raw_encoder =
    match assoc "blockedRawEncoder" skipped with
    | Some (`Assoc _ as raw_encoder) -> Some raw_encoder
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
         Option.value (assoc "blockedRawEncoderAvailable" skipped)
           ~default:(`Bool false) );
       ( "blockedRawTextCandidateAvailable",
         `Bool (blocked_raw_encoder <> None) );
     ]
    @ opt_json_field "blockedWireProgram" (assoc "blockedWireProgram" skipped)
    @ opt_json_field "blockedEncoderInput" (assoc "blockedEncoderInput" skipped)
    @ opt_json_field "blockedRawPreview" (assoc "blockedRawPreview" skipped)
    @ opt_json_field "blockedRawEncoder" blocked_raw_encoder
    @ opt_json_field "blockedRawTextCandidate"
        (Option.map
           (fun raw_encoder ->
             circuit_raw_text_candidate_json
               ~blocked_for_raw_text_candidate:true ~source_raw_encoder
               contract raw_encoder)
           blocked_raw_encoder))

let raw_text_candidate_row_ready row =
  match assoc "rawTextCandidateValidation" row with
  | Some validation -> validation_bool "readyForRawTextCandidate" validation
  | None -> false

let ready_circuit_names rows =
  rows
  |> List.filter raw_text_candidate_row_ready
  |> List.filter_map (assoc_string "compactName")

let status_of rows =
  let ready_count = rows |> List.filter raw_text_candidate_row_ready |> List.length in
  if rows = [] then "no-raw-text-candidate-circuits"
  else if ready_count = List.length rows then "raw-text-candidate-ready"
  else if ready_count = 0 then "blocked-by-raw-encoder-validation"
  else "partial-raw-text-candidate-ready"

let validation_json rows =
  let ready_rows = List.filter raw_text_candidate_row_ready rows in
  `Assoc
    [
      ( "readyForRawTextCandidate",
        `Bool (rows <> [] && List.length ready_rows = List.length rows) );
      ("validatedCircuitCount", `Int (List.length rows));
      ("rawTextCandidateCircuitCount", `Int (List.length ready_rows));
      ("blockedCircuitCount", `Int (List.length rows - List.length ready_rows));
    ]

let raw_text_candidate_file_json (_circuit, path, _content) = `String path

let circuit_raw_text_candidate_map_json ~source_plan ~source_draft
    ~source_wire_program ~source_encoder_input ~source_raw_preview
    ~source_raw_encoder contract row =
  let compact_name =
    Option.value (assoc_string "compactName" row) ~default:"<anonymous>"
  in
  let return_type =
    Option.value (assoc_string "returnType" row) ~default:"[]"
  in
  let candidate_path = raw_text_candidate_path compact_name in
  let map_path = raw_text_candidate_map_path compact_name in
  let encoder_rows = assoc_list "sourceRawEncoderProgram" row in
  let line_mappings =
    raw_text_candidate_line_mappings ~contract ~source_raw_encoder
      ~compact_name ~return_type encoder_rows
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-raw-text-candidate-map");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ( "artifactKind",
        `String "cabol-experimental-raw-zkir-text-candidate-map" );
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("contract", `String contract);
      ("circuit", `String compact_name);
      ("rawTextCandidatePath", `String candidate_path);
      ("rawTextCandidateMapPath", `String map_path);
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
      ("sourceRawEncoder", `String source_raw_encoder);
      ("instructionCount", `Int (List.length encoder_rows));
      ("lineCount", `Int (8 + List.length encoder_rows));
      ("lineMappings", `List line_mappings);
    ]

let raw_text_candidate_file_rows rows =
  rows
  |> List.filter_map (fun row ->
         match
           ( raw_text_candidate_row_ready row,
             assoc_string "compactName" row,
             assoc_string "rawTextCandidatePath" row,
             assoc_string "rawTextCandidateText" row )
         with
         | true, Some compact_name, Some path, Some content ->
             Some (compact_name, path, content)
         | _ -> None)

let raw_text_candidate_map_file_rows ~source_plan ~source_draft
    ~source_wire_program ~source_encoder_input ~source_raw_preview
    ~source_raw_encoder contract rows =
  rows
  |> List.filter_map (fun row ->
         match
           ( raw_text_candidate_row_ready row,
             assoc_string "compactName" row,
             assoc_string "rawTextCandidateMapPath" row )
         with
         | true, Some compact_name, Some path ->
             let content =
               circuit_raw_text_candidate_map_json ~source_plan ~source_draft
                 ~source_wire_program ~source_encoder_input ~source_raw_preview
                 ~source_raw_encoder contract row
               |> Midnight_ir.pp_json
             in
             Some (compact_name, path, content)
         | _ -> None)

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_raw_preview = "contract.direct-zkir-raw-preview.json")
    ?(source_raw_encoder = "contract.direct-zkir-raw-encoder.json") ir =
  let raw_encoder =
    Direct_zkir_raw_encoder.to_yojson ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview ir
  in
  let contract =
    Option.value (assoc_string "contract" raw_encoder) ~default:"<unknown>"
  in
  let rows =
    assoc_list "circuits" raw_encoder
    |> List.map (circuit_raw_text_candidate_json ~source_raw_encoder contract)
  in
  let ready_names = ready_circuit_names rows in
  let candidate_files = raw_text_candidate_file_rows rows in
  let candidate_map_files =
    raw_text_candidate_map_file_rows ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      ~source_raw_encoder contract rows
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-raw-text-candidate");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (status_of rows));
      ("artifactKind", `String "cabol-experimental-raw-zkir-text-candidate");
      ("emitterScope", `String "deterministic-boundary-circuit");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("rawTextCandidateEmitted", `Bool (ready_names <> []));
      ("rawTextCandidateValidation", validation_json rows);
      ( "rawTextCandidateFiles",
        `List (List.map raw_text_candidate_file_json candidate_files) );
      ( "rawTextCandidateMapFiles",
        `List (List.map raw_text_candidate_file_json candidate_map_files) );
      ("sourcePlan", `String source_plan);
      ("sourceDraft", `String source_draft);
      ("sourceWireProgram", `String source_wire_program);
      ("sourceEncoderInput", `String source_encoder_input);
      ("sourceRawPreview", `String source_raw_preview);
      ("sourceRawEncoder", `String source_raw_encoder);
      ("contract", Option.value (assoc "contract" raw_encoder) ~default:`Null);
      ( "eligibleCircuits",
        Option.value (assoc "eligibleCircuits" raw_encoder) ~default:(`List [])
      );
      ("rawTextCandidateCircuits", string_list_json ready_names);
      ( "skippedCircuits",
        `List
          (List.map
             (skipped_circuit_summary contract source_raw_encoder)
             (assoc_list "skippedCircuits" raw_encoder))
      );
      ("circuits", `List rows);
      ( "message",
        `String
          (String.concat " "
             [
               "CABOL emitted an experimental raw text candidate from";
               "validated raw-encoder rows. This is not official";
               "Midnight ZKIR, does not set rawZkirEmitted, and cannot";
               "replace Compact-generated ZKIR artifacts.";
             ]) );
    ]

let candidate_files ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_raw_preview = "contract.direct-zkir-raw-preview.json")
    ?(source_raw_encoder = "contract.direct-zkir-raw-encoder.json") ir =
  let json =
    to_yojson ~source_plan ~source_draft ~source_wire_program
      ~source_encoder_input ~source_raw_preview ~source_raw_encoder ir
  in
  raw_text_candidate_file_rows (assoc_list "circuits" json)

let candidate_map_files ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_raw_preview = "contract.direct-zkir-raw-preview.json")
    ?(source_raw_encoder = "contract.direct-zkir-raw-encoder.json") ir =
  let json =
    to_yojson ~source_plan ~source_draft ~source_wire_program
      ~source_encoder_input ~source_raw_preview ~source_raw_encoder ir
  in
  let contract =
    Option.value (assoc_string "contract" json) ~default:"<unknown>"
  in
  raw_text_candidate_map_file_rows ~source_plan ~source_draft
    ~source_wire_program ~source_encoder_input ~source_raw_preview
    ~source_raw_encoder contract (assoc_list "circuits" json)

let render ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ?source_raw_preview ?source_raw_encoder ir =
  to_yojson ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ?source_raw_preview ?source_raw_encoder ir
  |> Midnight_ir.pp_json

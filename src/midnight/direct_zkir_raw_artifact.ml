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

let build_lookup rows =
  let table = Hashtbl.create (List.length rows) in
  List.iter
    (fun row ->
      match assoc_string "compactName" row with
      | Some name -> Hashtbl.replace table name row
      | None -> ())
    rows;
  table

let validation_bool name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with
      | Some (`Bool value) -> value
      | _ -> false)
  | _ -> false

let json_or_null = function Some value -> `String value | None -> `Null

let opt_json_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

let direct_raw_artifact_path compact_name =
  Printf.sprintf "direct-zkir/raw-artifact/%s.zkir.experimental" compact_name

let direct_raw_artifact_map_path compact_name =
  direct_raw_artifact_path compact_name ^ ".map.json"

let digest_json text =
  if text = "" then (`Null, `Null)
  else (`String (Digest.string text |> Digest.to_hex), `String "md5")

let line_count text =
  if text = "" then 0
  else
    text |> String.split_on_char '\n'
    |> List.filter (fun line -> String.trim line <> "")
    |> List.length

let raw_text_candidate_ready row =
  match assoc "rawTextCandidateValidation" row with
  | Some validation -> validation_bool "readyForRawTextCandidate" validation
  | None -> Option.value (assoc_bool "readyForRawTextCandidate" row) ~default:false

let candidate_map_lookup_from_files files =
  let lookup = Hashtbl.create (List.length files) in
  files
  |> List.iter (fun (_circuit, path, content) ->
         match Yojson.Safe.from_string content with
         | json ->
             let digest = Digest.string content |> Digest.to_hex in
             let line_mappings = assoc_list "lineMappings" json in
             Hashtbl.replace lookup path (digest, line_mappings)
         | exception Yojson.Json_error _ -> ());
  lookup

let candidate_map_info lookup row =
  Option.bind (assoc_string "rawTextCandidateMapPath" row) (fun path ->
      Option.map
        (fun (digest, line_mappings) -> (digest, line_mappings, "sidecar"))
        (Hashtbl.find_opt lookup path))

let derived_candidate_map_info ~source_plan ~source_draft ~source_wire_program
    ~source_encoder_input ~source_raw_preview ~source_raw_encoder contract row =
  match (raw_text_candidate_ready row, assoc_string "compactName" row) with
  | true, Some _ ->
      let map_json =
        Direct_zkir_raw_text.circuit_raw_text_candidate_map_json ~source_plan
          ~source_draft ~source_wire_program ~source_encoder_input
          ~source_raw_preview ~source_raw_encoder contract row
      in
      let content = Midnight_ir.pp_json map_json in
      let digest = Digest.string content |> Digest.to_hex in
      Some (digest, assoc_list "lineMappings" map_json, "derived-blocked-row")
  | _ -> None

let candidate_map_info_for_row ~source_plan ~source_draft ~source_wire_program
    ~source_encoder_input ~source_raw_preview ~source_raw_encoder ~contract
    ~blocked_for_direct_raw_artifact lookup row =
  match candidate_map_info lookup row with
  | Some _ as info -> info
  | None when blocked_for_direct_raw_artifact ->
      derived_candidate_map_info ~source_plan ~source_draft
        ~source_wire_program ~source_encoder_input ~source_raw_preview
        ~source_raw_encoder contract row
  | None -> None

let line_mapping_numbers line_mappings =
  line_mappings |> List.filter_map (assoc_int "line") |> List.sort compare

let expected_line_numbers count =
  List.init count (fun index -> index + 1)

let expected_line_kind ~line_count line =
  if line >= 1 && line <= 4 then Some "header"
  else if line = 5 then Some "source-raw-encoder"
  else if line = 6 then Some "contract"
  else if line = 7 then Some "circuit"
  else if line = line_count then Some "circuit-close"
  else if line > 7 && line < line_count then Some "instruction"
  else None

let has_field name = function
  | `Assoc fields -> List.mem_assoc name fields
  | _ -> false

let find_boundary boundary_lookup compact_name =
  Option.bind compact_name (fun name -> Hashtbl.find_opt boundary_lookup name)

let public_input_boundaries boundary =
  match boundary with Some row -> assoc_list "publicInputs" row | None -> []

let boundary_list name boundary =
  match boundary with Some row -> assoc_list name row | None -> []

let boundary_field name boundary =
  match boundary with
  | Some row -> Option.value (assoc name row) ~default:`Null
  | None -> `Null

let ledger_read_boundaries boundary =
  boundary_list "ledgerReadBoundaries" boundary

let ledger_write_boundaries boundary =
  boundary_list "ledgerWriteBoundaries" boundary

let witness_callbacks boundary =
  boundary_list "witnessCallbacks" boundary

let local_proof_inputs boundary =
  match boundary with
  | Some row -> Option.value (assoc "localProofInputs" row) ~default:`Null
  | None -> `Null

let local_proof_outputs boundary =
  match boundary with
  | Some row -> Option.value (assoc "localProofOutputs" row) ~default:`Null
  | None -> `Null

let boundary_has_public_inputs_field = function
  | Some row -> has_field "publicInputs" row
  | None -> false

let boundary_has_ledger_read_boundaries_field = function
  | Some row -> has_field "ledgerReadBoundaries" row
  | None -> false

let boundary_has_ledger_write_boundaries_field = function
  | Some row -> has_field "ledgerWriteBoundaries" row
  | None -> false

let boundary_has_witness_callbacks_field = function
  | Some row -> has_field "witnessCallbacks" row
  | None -> false

let boundary_has_proof_surface_fields = function
  | Some row ->
      has_field "proofRequired" row && has_field "proofSurface" row
      && has_field "proofArtifactPolicy" row
  | None -> false

let boundary_has_local_proof_inputs_field = function
  | Some row -> has_field "localProofInputs" row
  | None -> false

let boundary_has_local_proof_outputs_field = function
  | Some row -> has_field "localProofOutputs" row
  | None -> false

let return_boundary_json = function
  | None -> `Null
  | Some boundary ->
      `Assoc
        [
          ("role", `String "return");
          ("sourceName", Option.value (assoc "sourceName" boundary) ~default:`Null);
          ("compactName", Option.value (assoc "compactName" boundary) ~default:`Null);
          ("returnType", Option.value (assoc "returnType" boundary) ~default:`Null);
          ( "returnExactByteLength",
            Option.value (assoc "returnExactByteLength" boundary) ~default:`Null
          );
        ]

let boundary_has_return_metadata = function
  | Some row -> has_field "returnType" row && has_field "returnExactByteLength" row
  | None -> false

let mapping_row_label index row =
  `Assoc
    [
      ("rowIndex", `Int index);
      ("line", Option.value (assoc "line" row) ~default:`Null);
      ("kind", Option.value (assoc "kind" row) ~default:`Null);
    ]

let missing_line_mapping_field_rows line_mappings =
  line_mappings
  |> List.mapi (fun index row ->
         [ "line"; "kind" ]
         |> List.filter (fun field -> not (has_field field row))
         |> List.map (fun field ->
                `Assoc
                  [
                    ("rowIndex", `Int index);
                    ("field", `String field);
                    ("row", mapping_row_label index row);
                  ]))
  |> List.concat

let mismatched_line_mapping_kind_rows ~line_count line_mappings =
  line_mappings
  |> List.mapi (fun index row ->
         match (assoc_int "line" row, assoc_string "kind" row) with
         | Some line, Some actual -> (
             match expected_line_kind ~line_count line with
             | Some expected when String.equal expected actual -> None
             | Some expected ->
                 Some
                   (`Assoc
                     [
                       ("rowIndex", `Int index);
                       ("line", `Int line);
                       ("expectedKind", `String expected);
                       ("actualKind", `String actual);
                     ])
             | None ->
                 Some
                   (`Assoc
                     [
                       ("rowIndex", `Int index);
                       ("line", `Int line);
                       ("expectedKind", `Null);
                       ("actualKind", `String actual);
                     ]))
         | _ -> None)
  |> List.filter_map Fun.id

let required_instruction_mapping_fields =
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

let missing_instruction_mapping_field_rows line_mappings =
  line_mappings
  |> List.mapi (fun index row ->
         match assoc_string "kind" row with
         | Some "instruction" ->
             required_instruction_mapping_fields
             |> List.filter (fun field -> not (has_field field row))
             |> List.map (fun field ->
                    `Assoc
                      [
                        ("rowIndex", `Int index);
                        ( "line",
                          Option.value (assoc "line" row) ~default:`Null );
                        ("field", `String field);
                      ])
         | _ -> [])
  |> List.concat

let required_source_instruction_ref_fields =
  [
    "sourceArtifact";
    "sourceInstructionId";
    "sourceInstructionDigest";
    "sourceInstructionDigestAlgorithm";
  ]

let missing_source_instruction_ref_field_rows line_mappings =
  line_mappings
  |> List.mapi (fun index row ->
         match assoc_string "kind" row with
         | Some "instruction" -> (
             match assoc "sourceInstructionRef" row with
             | Some (`Assoc fields) ->
                 required_source_instruction_ref_fields
                 |> List.filter (fun field -> not (List.mem_assoc field fields))
                 |> List.map (fun field ->
                        `Assoc
                          [
                            ("rowIndex", `Int index);
                            ( "line",
                              Option.value (assoc "line" row) ~default:`Null );
                            ( "field",
                              `String ("sourceInstructionRef." ^ field) );
                          ])
             | _ ->
                 [
                   `Assoc
                     [
                       ("rowIndex", `Int index);
                       ( "line",
                         Option.value (assoc "line" row) ~default:`Null );
                       ("field", `String "sourceInstructionRef");
                     ];
                 ])
         | _ -> [])
  |> List.concat

let line_mappings_cover_text ~text line_mappings =
  let count = line_count text in
  count > 0
  && List.length line_mappings = count
  && line_mapping_numbers line_mappings = expected_line_numbers count

let instruction_mapping_rows rows =
  rows
  |> List.filter (fun row ->
         match assoc_string "kind" row with
         | Some "instruction" -> true
         | _ -> false)

let payload_digest_pair row =
  match
    ( assoc_string "encoderPayloadDigest" row,
      assoc_string "encoderPayloadDigestAlgorithm" row )
  with
  | Some digest, Some algorithm
    when digest <> "" && String.equal algorithm "md5" ->
      Some (digest, algorithm)
  | _ -> None

let payload_digest_sequence rows = List.filter_map payload_digest_pair rows

let payload_digest_sequence_json pairs =
  `List (List.map (fun (digest, _algorithm) -> `String digest) pairs)

let payload_digests_complete rows =
  rows <> [] && List.length (payload_digest_sequence rows) = List.length rows

let payload_digest_matches_payload row =
  match
    ( assoc "encoderPayload" row,
      assoc_string "encoderPayloadDigest" row,
      assoc_string "encoderPayloadDigestAlgorithm" row )
  with
  | Some (`Assoc _ as payload), Some digest, Some algorithm
    when digest <> "" && String.equal algorithm "md5" ->
      String.equal
        (Digest.string (Yojson.Safe.to_string payload) |> Digest.to_hex)
        digest
  | _ -> false

let payload_digest_payload_match_rows rows =
  List.filter payload_digest_matches_payload rows

let payload_digests_match_payloads rows =
  rows <> [] && List.for_all payload_digest_matches_payload rows

let source_instruction_ref_fingerprint row =
  match assoc "sourceInstructionRef" row with
  | Some (`Assoc _ as source_ref) -> (
      match
        ( assoc_string "sourceArtifact" source_ref,
          assoc_string "sourceInstructionId" source_ref,
          assoc_string "sourceInstructionDigest" source_ref,
          assoc_string "sourceInstructionDigestAlgorithm" source_ref )
      with
      | Some artifact, Some instruction_id, Some digest, Some algorithm
        when artifact <> "" && instruction_id <> "" && digest <> ""
             && String.equal algorithm "md5" ->
          Some (artifact, instruction_id, digest, algorithm)
      | _ -> None)
  | _ -> None

let source_instruction_ref_sequence rows =
  List.filter_map source_instruction_ref_fingerprint rows

let wire_program_source_instruction_fingerprint ~source_wire_program row =
  match source_instruction_ref_fingerprint row with
  | Some _ as fingerprint -> fingerprint
  | None -> (
      match (assoc_string "sourceInstructionId" row, assoc "sourceInstruction" row) with
      | Some instruction_id, Some (`Assoc _ as source_instruction)
        when instruction_id <> "" ->
          Some
            ( source_wire_program,
              instruction_id,
              Digest.string (Yojson.Safe.to_string source_instruction)
              |> Digest.to_hex,
              "md5" )
      | _ -> None)

let wire_program_source_instruction_ref_sequence ~source_wire_program rows =
  List.filter_map
    (wire_program_source_instruction_fingerprint ~source_wire_program)
    rows

let source_instruction_ref_sequence_json fingerprints =
  `List
    (List.map
       (fun (artifact, instruction_id, digest, algorithm) ->
         `Assoc
           [
             ("sourceArtifact", `String artifact);
             ("sourceInstructionId", `String instruction_id);
             ("sourceInstructionDigest", `String digest);
             ("sourceInstructionDigestAlgorithm", `String algorithm);
           ])
       fingerprints)

let raw_artifact_validation_json_with_handoff_refs
    ~require_wire_program_source_instruction_refs
    ~wire_program_source_instruction_refs
    ~require_raw_encoder_payload_digests ~raw_encoder_payload_digests
    ~boundary_metadata_present ~raw_text_candidate_ready ~candidate_digest
    ~artifact_digest ~text ~candidate_map_present ~candidate_line_mappings =
  let text_nonempty = text <> "" in
  let artifact_line_count = line_count text in
  let candidate_line_mapping_count = List.length candidate_line_mappings in
  let digest_matches_candidate =
    match (candidate_digest, artifact_digest) with
    | Some expected, Some actual -> String.equal expected actual
    | _ -> false
  in
  let line_mappings_present = candidate_line_mappings <> [] in
  let line_mappings_cover_artifact =
    line_mappings_cover_text ~text candidate_line_mappings
  in
  let missing_line_mapping_fields =
    missing_line_mapping_field_rows candidate_line_mappings
  in
  let mismatched_line_mapping_kinds =
    mismatched_line_mapping_kind_rows ~line_count:artifact_line_count
      candidate_line_mappings
  in
  let missing_instruction_mapping_fields =
    missing_instruction_mapping_field_rows candidate_line_mappings
  in
  let missing_source_instruction_ref_fields =
    missing_source_instruction_ref_field_rows candidate_line_mappings
  in
  let instruction_mapping_rows =
    instruction_mapping_rows candidate_line_mappings
  in
  let payload_digest_sequence =
    payload_digest_sequence instruction_mapping_rows
  in
  let source_instruction_ref_sequence =
    source_instruction_ref_sequence instruction_mapping_rows
  in
  let payload_digests_complete =
    payload_digests_complete instruction_mapping_rows
  in
  let payload_digest_payload_match_rows =
    payload_digest_payload_match_rows instruction_mapping_rows
  in
  let payload_digests_match_payloads =
    payload_digests_match_payloads instruction_mapping_rows
  in
  let raw_encoder_payload_digests_complete =
    (not require_raw_encoder_payload_digests)
    || raw_encoder_payload_digests <> []
  in
  let payload_digests_match_raw_encoder =
    (not require_raw_encoder_payload_digests)
    || (payload_digest_sequence <> []
       && payload_digest_sequence = raw_encoder_payload_digests)
  in
  let line_mapping_fields_complete = missing_line_mapping_fields = [] in
  let line_mapping_kinds_complete = mismatched_line_mapping_kinds = [] in
  let instruction_mappings_complete =
    missing_instruction_mapping_fields = []
  in
  let source_instruction_refs_complete =
    missing_source_instruction_ref_fields = []
    && List.length source_instruction_ref_sequence
       = List.length instruction_mapping_rows
  in
  let wire_program_source_instruction_refs_complete =
    (not require_wire_program_source_instruction_refs)
    || wire_program_source_instruction_refs <> []
  in
  let source_instruction_refs_match_wire_program =
    (not require_wire_program_source_instruction_refs)
    || (source_instruction_ref_sequence <> []
       && source_instruction_ref_sequence
          = wire_program_source_instruction_refs)
  in
  `Assoc
    [
      ( "readyForDirectRawArtifact",
        `Bool
          (raw_text_candidate_ready && text_nonempty && digest_matches_candidate
         && candidate_map_present && line_mappings_present
         && line_mappings_cover_artifact && line_mapping_fields_complete
         && line_mapping_kinds_complete && instruction_mappings_complete
         && source_instruction_refs_complete && payload_digests_complete
         && payload_digests_match_payloads
         && raw_encoder_payload_digests_complete
         && payload_digests_match_raw_encoder
         && wire_program_source_instruction_refs_complete
         && source_instruction_refs_match_wire_program
         && boundary_metadata_present) );
      ("inputRawTextCandidateReady", `Bool raw_text_candidate_ready);
      ("directRawArtifactNonEmpty", `Bool text_nonempty);
      ( "directRawArtifactBoundaryMetadataPresent",
        `Bool boundary_metadata_present );
      ("directRawArtifactLineCount", `Int artifact_line_count);
      ( "directRawArtifactMatchesCandidateDigest",
        `Bool digest_matches_candidate );
      ( "sourceCandidateDigestPresent",
        `Bool (candidate_digest <> None) );
      ("sourceRawTextCandidateMapPresent", `Bool candidate_map_present);
      ( "sourceRawTextCandidateLineMappingCount",
        `Int candidate_line_mapping_count );
      ( "sourceRawTextCandidateLineMappingsPresent",
        `Bool line_mappings_present );
      ( "sourceRawTextCandidateLineMappingsCoverArtifact",
        `Bool line_mappings_cover_artifact );
      ( "sourceRawTextCandidateLineMappingFieldsComplete",
        `Bool line_mapping_fields_complete );
      ( "sourceRawTextCandidateLineMappingKindsComplete",
        `Bool line_mapping_kinds_complete );
      ( "sourceRawTextCandidateInstructionMappingsComplete",
        `Bool instruction_mappings_complete );
      ( "sourceRawTextCandidateSourceInstructionRefsComplete",
        `Bool source_instruction_refs_complete );
      ( "wireProgramSourceInstructionRefsRequired",
        `Bool require_wire_program_source_instruction_refs );
      ( "wireProgramSourceInstructionRefsComplete",
        `Bool wire_program_source_instruction_refs_complete );
      ( "sourceRawTextCandidateSourceInstructionRefCount",
        `Int (List.length source_instruction_ref_sequence) );
      ( "wireProgramSourceInstructionRefCount",
        `Int (List.length wire_program_source_instruction_refs) );
      ( "sourceRawTextCandidateSourceInstructionRefsMatchWireProgram",
        `Bool source_instruction_refs_match_wire_program );
      ( "sourceRawTextCandidateSourceInstructionRefSequence",
        source_instruction_ref_sequence_json source_instruction_ref_sequence );
      ( "wireProgramSourceInstructionRefSequence",
        source_instruction_ref_sequence_json
          wire_program_source_instruction_refs );
      ( "directRawArtifactPayloadDigestExpectedCount",
        `Int (List.length instruction_mapping_rows) );
      ( "directRawArtifactPayloadDigestCount",
        `Int (List.length payload_digest_sequence) );
      ( "directRawArtifactPayloadDigestsComplete",
        `Bool payload_digests_complete );
      ( "directRawArtifactPayloadDigestPayloadMatchCount",
        `Int (List.length payload_digest_payload_match_rows) );
      ( "directRawArtifactPayloadDigestsMatchPayloads",
        `Bool payload_digests_match_payloads );
      ( "directRawArtifactPayloadDigestSequence",
        payload_digest_sequence_json payload_digest_sequence );
      ( "rawEncoderPayloadDigestsRequired",
        `Bool require_raw_encoder_payload_digests );
      ( "rawEncoderPayloadDigestsComplete",
        `Bool raw_encoder_payload_digests_complete );
      ( "rawEncoderPayloadDigestCount",
        `Int (List.length raw_encoder_payload_digests) );
      ( "sourceRawTextCandidatePayloadDigestsMatchRawEncoder",
        `Bool payload_digests_match_raw_encoder );
      ( "rawEncoderPayloadDigestSequence",
        payload_digest_sequence_json raw_encoder_payload_digests );
      ( "missingSourceRawTextCandidateLineMappingFields",
        `List missing_line_mapping_fields );
      ( "mismatchedSourceRawTextCandidateLineMappingKinds",
        `List mismatched_line_mapping_kinds );
      ( "missingSourceRawTextCandidateInstructionMappingFields",
        `List missing_instruction_mapping_fields );
      ( "missingSourceRawTextCandidateSourceInstructionRefFields",
        `List missing_source_instruction_ref_fields );
    ]

let raw_artifact_validation_json ~boundary_metadata_present
    ~raw_text_candidate_ready ~candidate_digest ~artifact_digest ~text
    ~candidate_map_present ~candidate_line_mappings =
  raw_artifact_validation_json_with_handoff_refs
    ~require_wire_program_source_instruction_refs:false
    ~wire_program_source_instruction_refs:[]
    ~require_raw_encoder_payload_digests:false
    ~raw_encoder_payload_digests:[] ~boundary_metadata_present
    ~raw_text_candidate_ready ~candidate_digest ~artifact_digest ~text
    ~candidate_map_present ~candidate_line_mappings

let raw_artifact_row_json ?(blocked_for_direct_raw_artifact = false)
    ~source_plan ~source_draft ~source_wire_program ~source_encoder_input
    ~source_raw_preview ~source_raw_encoder ~contract ~candidate_map_lookup
    ~source_boundary ~boundary_lookup ~wire_program_lookup row =
  let raw_text_candidate_ready = raw_text_candidate_ready row in
  let compact_name = assoc_string "compactName" row in
  let boundary = find_boundary boundary_lookup compact_name in
  let wire_program =
    Option.bind compact_name (fun name ->
        Hashtbl.find_opt wire_program_lookup name)
  in
  let wire_program_instruction_rows =
    match wire_program with
    | Some row ->
        assoc_list "expressionProgram" row @ assoc_list "operationProgram" row
    | None -> []
  in
  let wire_program_source_instruction_refs =
    wire_program_source_instruction_ref_sequence ~source_wire_program
      wire_program_instruction_rows
  in
  let public_input_boundaries = public_input_boundaries boundary in
  let ledger_read_boundaries = ledger_read_boundaries boundary in
  let ledger_write_boundaries = ledger_write_boundaries boundary in
  let witness_callbacks = witness_callbacks boundary in
  let proof_required = boundary_field "proofRequired" boundary in
  let proof_surface = boundary_field "proofSurface" boundary in
  let proof_artifact_policy = boundary_field "proofArtifactPolicy" boundary in
  let local_proof_inputs = local_proof_inputs boundary in
  let local_proof_outputs = local_proof_outputs boundary in
  let return_boundary = return_boundary_json boundary in
  let rejection_points = boundary_list "rejectionPoints" boundary in
  let display_diagnostics = boundary_list "displayDiagnostics" boundary in
  let text =
    if raw_text_candidate_ready then
      Option.value (assoc_string "rawTextCandidateText" row) ~default:""
    else ""
  in
  let artifact_digest, digest_algorithm = digest_json text in
  let artifact_digest_string =
    match artifact_digest with `String value -> Some value | _ -> None
  in
  let candidate_digest = assoc_string "rawTextCandidateDigest" row in
  let candidate_map_info =
    candidate_map_info_for_row ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      ~source_raw_encoder ~contract ~blocked_for_direct_raw_artifact
      candidate_map_lookup row
  in
  let candidate_map_digest, candidate_line_mappings, candidate_map_source =
    match candidate_map_info with
    | Some (digest, line_mappings, source) ->
        (Some digest, line_mappings, Some source)
    | None -> (None, [], None)
  in
  let payload_rows = instruction_mapping_rows candidate_line_mappings in
  let candidate_payload_digest_sequence = payload_digest_sequence payload_rows in
  let raw_encoder_payload_digests =
    assoc_list "sourceRawEncoderProgram" row |> payload_digest_sequence
  in
  let boundary_metadata_present =
    has_field "publicInputWireIds" row && has_field "returnWireIds" row
    && has_field "publicInputWires" row && has_field "returnWires" row
    && has_field "ledgerReadWireIds" row
    && has_field "ledgerReadWires" row
    && has_field "ledgerWriteWireIds" row
    && has_field "ledgerWriteWires" row
    && has_field "witnessCallbackArgumentWireIds" row
    && has_field "witnessCallbackArgumentWires" row
    && has_field "witnessCallbackReturnWireIds" row
    && has_field "witnessCallbackReturnWires" row
    && has_field "witnessStorageWires" row
    && boundary_has_public_inputs_field boundary
    && boundary_has_ledger_read_boundaries_field boundary
    && boundary_has_ledger_write_boundaries_field boundary
    && boundary_has_witness_callbacks_field boundary
    && boundary_has_proof_surface_fields boundary
    && boundary_has_local_proof_inputs_field boundary
    && boundary_has_local_proof_outputs_field boundary
    && boundary_has_return_metadata boundary
  in
  let validation =
    raw_artifact_validation_json_with_handoff_refs
      ~require_wire_program_source_instruction_refs:true
      ~wire_program_source_instruction_refs
      ~require_raw_encoder_payload_digests:true
      ~raw_encoder_payload_digests ~boundary_metadata_present
      ~raw_text_candidate_ready ~candidate_digest
      ~artifact_digest:artifact_digest_string ~text
      ~candidate_map_present:(candidate_map_info <> None)
      ~candidate_line_mappings
  in
  let ready = validation_bool "readyForDirectRawArtifact" validation in
  `Assoc
    ([
      ("sourceName", Option.value (assoc "sourceName" row) ~default:`Null);
      ("compactName", Option.value (assoc "compactName" row) ~default:`Null);
      ("returnType", Option.value (assoc "returnType" row) ~default:`Null);
      ("readyForDirectRawArtifact", `Bool ready);
      ( "directRawArtifactPath",
        match (ready && not blocked_for_direct_raw_artifact, compact_name) with
        | true, Some name -> `String (direct_raw_artifact_path name)
        | _ -> `Null );
      ( "directRawArtifactMapPath",
        match (ready && not blocked_for_direct_raw_artifact, compact_name) with
        | true, Some name -> `String (direct_raw_artifact_map_path name)
        | _ -> `Null );
      ("directRawArtifactValidation", validation);
      ("directRawArtifactLineCount", `Int (line_count text));
      ("directRawArtifactByteLength", `Int (String.length text));
      ("directRawArtifactDigest", if ready then artifact_digest else `Null);
      ("digestAlgorithm", if ready then digest_algorithm else `Null);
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
      ( "returnWireIds",
        Option.value (assoc "returnWireIds" row) ~default:(`List []) );
      ("returnWires", Option.value (assoc "returnWires" row) ~default:(`List []));
      ("sourceBoundary", `String source_boundary);
      ("publicInputBoundaries", `List public_input_boundaries);
      ("ledgerReadBoundaries", `List ledger_read_boundaries);
      ("ledgerWriteBoundaries", `List ledger_write_boundaries);
      ("witnessCallbacks", `List witness_callbacks);
      ("proofRequired", proof_required);
      ("proofSurface", proof_surface);
      ("proofArtifactPolicy", proof_artifact_policy);
      ("localProofInputs", local_proof_inputs);
      ("localProofOutputs", local_proof_outputs);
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
      ("returnBoundary", return_boundary);
      ("rejectionPoints", `List rejection_points);
      ("rejectionPointCount", `Int (List.length rejection_points));
      ("displayDiagnostics", `List display_diagnostics);
      ("displayDiagnosticCount", `Int (List.length display_diagnostics));
      ( "sourceRawTextCandidatePath",
        Option.value (assoc "rawTextCandidatePath" row) ~default:`Null );
      ( "sourceRawTextCandidateMapPath",
        Option.value (assoc "rawTextCandidateMapPath" row) ~default:`Null );
      ( "sourceRawTextCandidateDigest",
        json_or_null candidate_digest );
      ( "sourceRawTextCandidateMapDigest",
        json_or_null candidate_map_digest );
      ( "sourceRawTextCandidateMapSource",
        json_or_null candidate_map_source );
      ( "sourceRawTextCandidateLineMappings",
        `List candidate_line_mappings );
      ( "sourceRawTextCandidateLineMappingCount",
        `Int (List.length candidate_line_mappings) );
      ( "directRawArtifactPayloadDigestExpectedCount",
        `Int (List.length payload_rows) );
      ( "directRawArtifactPayloadDigestCount",
        `Int (List.length candidate_payload_digest_sequence) );
      ( "directRawArtifactPayloadDigestsComplete",
        `Bool (payload_digests_complete payload_rows) );
      ( "directRawArtifactPayloadDigestPayloadMatchCount",
        `Int (List.length (payload_digest_payload_match_rows payload_rows)) );
      ( "directRawArtifactPayloadDigestsMatchPayloads",
        `Bool (payload_digests_match_payloads payload_rows) );
      ( "directRawArtifactPayloadDigestSequence",
        payload_digest_sequence_json candidate_payload_digest_sequence );
      ( "sourceRawTextCandidateValidation",
        Option.value (assoc "rawTextCandidateValidation" row) ~default:`Null );
      ("directRawArtifactText", if ready then `String text else `Null);
     ]
    @
    if blocked_for_direct_raw_artifact then
      [ ("blockedForDirectRawArtifact", `Bool true) ]
    else [])

let skipped_circuit_summary ~source_plan ~source_draft ~source_wire_program
    ~source_encoder_input ~source_raw_preview ~source_raw_encoder
    ~source_raw_text:_source_raw_text ~source_boundary ~contract
    ~candidate_map_lookup ~boundary_lookup ~wire_program_lookup skipped =
  let blocked_raw_text_candidate =
    match assoc "blockedRawTextCandidate" skipped with
    | Some (`Assoc _ as candidate) -> Some candidate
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
         Option.value (assoc "blockedRawTextCandidateAvailable" skipped)
           ~default:(`Bool false) );
       ( "blockedDirectRawArtifactAvailable",
         `Bool (blocked_raw_text_candidate <> None) );
     ]
    @ opt_json_field "blockedWireProgram" (assoc "blockedWireProgram" skipped)
    @ opt_json_field "blockedEncoderInput" (assoc "blockedEncoderInput" skipped)
    @ opt_json_field "blockedRawPreview" (assoc "blockedRawPreview" skipped)
    @ opt_json_field "blockedRawEncoder" (assoc "blockedRawEncoder" skipped)
    @ opt_json_field "blockedRawTextCandidate" blocked_raw_text_candidate
    @ opt_json_field "blockedDirectRawArtifact"
        (Option.map
           (fun raw_text_candidate ->
             raw_artifact_row_json ~blocked_for_direct_raw_artifact:true
               ~source_plan ~source_draft ~source_wire_program
               ~source_encoder_input ~source_raw_preview ~source_raw_encoder
               ~contract ~candidate_map_lookup raw_text_candidate
               ~source_boundary ~boundary_lookup ~wire_program_lookup)
           blocked_raw_text_candidate))

let raw_artifact_row_ready row =
  match assoc "directRawArtifactValidation" row with
  | Some validation -> validation_bool "readyForDirectRawArtifact" validation
  | None -> false

let ready_circuit_names rows =
  rows
  |> List.filter raw_artifact_row_ready
  |> List.filter_map (assoc_string "compactName")

let status_of rows =
  let ready_count = rows |> List.filter raw_artifact_row_ready |> List.length in
  if rows = [] then "no-direct-raw-artifact-circuits"
  else if ready_count = List.length rows then "direct-raw-artifact-ready"
  else if ready_count = 0 then "blocked-by-direct-raw-artifact-validation"
  else "partial-direct-raw-artifact-ready"

let validation_json rows =
  let ready_rows = List.filter raw_artifact_row_ready rows in
  let int_field name row = Option.value (assoc_int name row) ~default:0 in
  let bool_field name row =
    Option.value (assoc_bool name row) ~default:false
  in
  let validation_bool_field name row =
    match assoc "directRawArtifactValidation" row with
    | Some validation -> validation_bool name validation
    | None -> false
  in
  let validation_int_field name row =
    match assoc "directRawArtifactValidation" row with
    | Some validation -> (
        match assoc_int name validation with Some value -> value | None -> 0)
    | None -> 0
  in
  let payload_expected_count =
    rows
    |> List.fold_left
         (fun total row ->
           total + int_field "directRawArtifactPayloadDigestExpectedCount" row)
         0
  in
  let payload_count =
    rows
    |> List.fold_left
         (fun total row ->
           total + int_field "directRawArtifactPayloadDigestCount" row)
         0
  in
  let payload_complete_rows =
    rows
    |> List.filter (bool_field "directRawArtifactPayloadDigestsComplete")
  in
  let payload_match_rows =
    rows
    |> List.filter
         (fun row ->
           match assoc "directRawArtifactValidation" row with
           | Some validation ->
               validation_bool
                 "sourceRawTextCandidatePayloadDigestsMatchRawEncoder"
                 validation
           | None -> false)
  in
  let payload_body_match_rows =
    rows |> List.filter (bool_field "directRawArtifactPayloadDigestsMatchPayloads")
  in
  let boundary_metadata_rows =
    rows
    |> List.filter
         (validation_bool_field "directRawArtifactBoundaryMetadataPresent")
  in
  let source_ref_complete_rows =
    rows
    |> List.filter
         (validation_bool_field
            "sourceRawTextCandidateSourceInstructionRefsComplete")
  in
  let wire_ref_complete_rows =
    rows
    |> List.filter (validation_bool_field "wireProgramSourceInstructionRefsComplete")
  in
  let source_ref_match_rows =
    rows
    |> List.filter
         (validation_bool_field
            "sourceRawTextCandidateSourceInstructionRefsMatchWireProgram")
  in
  let source_ref_count =
    rows
    |> List.fold_left
         (fun total row ->
           total
           + validation_int_field
               "sourceRawTextCandidateSourceInstructionRefCount" row)
         0
  in
  let wire_ref_count =
    rows
    |> List.fold_left
         (fun total row ->
           total + validation_int_field "wireProgramSourceInstructionRefCount" row)
         0
  in
  let payload_digests_complete =
    rows <> [] && List.length payload_complete_rows = List.length rows
  in
  let payload_digests_match_raw_encoder =
    rows <> [] && List.length payload_match_rows = List.length rows
  in
  let payload_digests_match_payloads =
    rows <> [] && List.length payload_body_match_rows = List.length rows
  in
  `Assoc
    [
      ( "readyForDirectRawArtifact",
        `Bool (rows <> [] && List.length ready_rows = List.length rows) );
      ("validatedCircuitCount", `Int (List.length rows));
      ("directRawArtifactCircuitCount", `Int (List.length ready_rows));
      ("blockedCircuitCount", `Int (List.length rows - List.length ready_rows));
      ( "directRawArtifactPayloadDigestExpectedCount",
        `Int payload_expected_count );
      ("directRawArtifactPayloadDigestCount", `Int payload_count);
      ( "directRawArtifactPayloadDigestCompleteCircuitCount",
        `Int (List.length payload_complete_rows) );
      ( "directRawArtifactPayloadDigestsComplete",
        `Bool payload_digests_complete );
      ( "directRawArtifactPayloadDigestPayloadMatchCircuitCount",
        `Int (List.length payload_body_match_rows) );
      ( "directRawArtifactPayloadDigestsMatchPayloads",
        `Bool payload_digests_match_payloads );
      ( "directRawArtifactPayloadDigestRawEncoderMatchCircuitCount",
        `Int (List.length payload_match_rows) );
      ( "directRawArtifactPayloadDigestsMatchRawEncoder",
        `Bool payload_digests_match_raw_encoder );
      ( "directRawArtifactBoundaryMetadataCompleteCircuitCount",
        `Int (List.length boundary_metadata_rows) );
      ( "directRawArtifactBoundaryMetadataPresent",
        `Bool
          (rows <> [] && List.length boundary_metadata_rows = List.length rows)
      );
      ( "directRawArtifactSourceInstructionRefCount",
        `Int source_ref_count );
      ( "directRawArtifactWireProgramSourceInstructionRefCount",
        `Int wire_ref_count );
      ( "directRawArtifactSourceInstructionRefCompleteCircuitCount",
        `Int (List.length source_ref_complete_rows) );
      ( "directRawArtifactWireProgramSourceInstructionRefCompleteCircuitCount",
        `Int (List.length wire_ref_complete_rows) );
      ( "directRawArtifactSourceInstructionRefsComplete",
        `Bool
          (rows <> []
         && List.length source_ref_complete_rows = List.length rows
         && List.length wire_ref_complete_rows = List.length rows) );
      ( "directRawArtifactSourceInstructionRefWireMatchCircuitCount",
        `Int (List.length source_ref_match_rows) );
      ( "directRawArtifactSourceInstructionRefsMatchWireProgram",
        `Bool
          (rows <> [] && List.length source_ref_match_rows = List.length rows)
      );
    ]

let raw_artifact_file_json (_circuit, path, _content) = `String path

let raw_artifact_file_rows rows =
  rows
  |> List.filter_map (fun row ->
         match
           ( raw_artifact_row_ready row,
             assoc_string "compactName" row,
             assoc_string "directRawArtifactPath" row,
             assoc_string "directRawArtifactText" row )
         with
         | true, Some compact_name, Some path, Some content ->
             Some (compact_name, path, content)
         | _ -> None)

let raw_artifact_map_json ~source_raw_text ~source_boundary contract row =
  let compact_name =
    Option.value (assoc_string "compactName" row) ~default:"<anonymous>"
  in
  let artifact_path = direct_raw_artifact_path compact_name in
  let map_path = direct_raw_artifact_map_path compact_name in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-raw-artifact-map");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ( "artifactKind",
        `String "cabol-experimental-direct-zkir-raw-artifact-map" );
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("contract", `String contract);
      ("circuit", `String compact_name);
      ("directRawArtifactPath", `String artifact_path);
      ("directRawArtifactMapPath", `String map_path);
      ("sourceBoundary", `String source_boundary);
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
      ( "returnWireIds",
        Option.value (assoc "returnWireIds" row) ~default:(`List []) );
      ("returnWires", Option.value (assoc "returnWires" row) ~default:(`List []));
      ( "publicInputBoundaries",
        Option.value (assoc "publicInputBoundaries" row) ~default:(`List []) );
      ( "ledgerReadBoundaries",
        Option.value (assoc "ledgerReadBoundaries" row) ~default:(`List []) );
      ( "ledgerWriteBoundaries",
        Option.value (assoc "ledgerWriteBoundaries" row) ~default:(`List []) );
      ( "witnessCallbacks",
        Option.value (assoc "witnessCallbacks" row) ~default:(`List []) );
      ( "proofRequired",
        Option.value (assoc "proofRequired" row) ~default:`Null );
      ( "proofSurface",
        Option.value (assoc "proofSurface" row) ~default:`Null );
      ( "proofArtifactPolicy",
        Option.value (assoc "proofArtifactPolicy" row) ~default:`Null );
      ( "localProofInputs",
        Option.value (assoc "localProofInputs" row) ~default:`Null );
      ( "localProofOutputs",
        Option.value (assoc "localProofOutputs" row) ~default:`Null );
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
      ( "returnBoundary",
        Option.value (assoc "returnBoundary" row) ~default:`Null );
      ( "rejectionPoints",
        Option.value (assoc "rejectionPoints" row) ~default:(`List []) );
      ( "rejectionPointCount",
        Option.value (assoc "rejectionPointCount" row) ~default:(`Int 0) );
      ( "displayDiagnostics",
        Option.value (assoc "displayDiagnostics" row) ~default:(`List []) );
      ( "displayDiagnosticCount",
        Option.value (assoc "displayDiagnosticCount" row) ~default:(`Int 0) );
      ("sourceRawTextCandidate", `String source_raw_text);
      ( "sourceRawTextCandidatePath",
        Option.value (assoc "sourceRawTextCandidatePath" row) ~default:`Null );
      ( "sourceRawTextCandidateMapPath",
        Option.value (assoc "sourceRawTextCandidateMapPath" row) ~default:`Null );
      ( "sourceRawTextCandidateDigest",
        Option.value (assoc "sourceRawTextCandidateDigest" row) ~default:`Null );
      ( "sourceRawTextCandidateMapDigest",
        Option.value (assoc "sourceRawTextCandidateMapDigest" row)
          ~default:`Null );
      ( "lineMappings",
        Option.value (assoc "sourceRawTextCandidateLineMappings" row)
          ~default:(`List []) );
      ( "lineMappingCount",
        Option.value (assoc "sourceRawTextCandidateLineMappingCount" row)
          ~default:(`Int 0) );
      ( "directRawArtifactPayloadDigestExpectedCount",
        Option.value
          (assoc "directRawArtifactPayloadDigestExpectedCount" row)
          ~default:(`Int 0) );
      ( "directRawArtifactPayloadDigestCount",
        Option.value (assoc "directRawArtifactPayloadDigestCount" row)
          ~default:(`Int 0) );
      ( "directRawArtifactPayloadDigestsComplete",
        Option.value
          (assoc "directRawArtifactPayloadDigestsComplete" row)
          ~default:(`Bool false) );
      ( "directRawArtifactPayloadDigestPayloadMatchCount",
        Option.value
          (assoc "directRawArtifactPayloadDigestPayloadMatchCount" row)
          ~default:(`Int 0) );
      ( "directRawArtifactPayloadDigestsMatchPayloads",
        Option.value
          (assoc "directRawArtifactPayloadDigestsMatchPayloads" row)
          ~default:(`Bool false) );
      ( "directRawArtifactPayloadDigestSequence",
        Option.value
          (assoc "directRawArtifactPayloadDigestSequence" row)
          ~default:(`List []) );
      ( "directRawArtifactDigest",
        Option.value (assoc "directRawArtifactDigest" row) ~default:`Null );
      ( "directRawArtifactLineCount",
        Option.value (assoc "directRawArtifactLineCount" row) ~default:(`Int 0)
      );
      ( "directRawArtifactByteLength",
        Option.value (assoc "directRawArtifactByteLength" row) ~default:(`Int 0)
      );
      ( "directRawArtifactValidation",
        Option.value (assoc "directRawArtifactValidation" row) ~default:`Null );
    ]

let raw_artifact_map_file_rows ~source_raw_text ~source_boundary contract rows =
  rows
  |> List.filter_map (fun row ->
         match
           ( raw_artifact_row_ready row,
             assoc_string "compactName" row,
             assoc_string "directRawArtifactMapPath" row )
         with
         | true, Some compact_name, Some path ->
             let content =
               raw_artifact_map_json ~source_raw_text ~source_boundary contract
                 row
               |> Midnight_ir.pp_json
             in
             Some (compact_name, path, content)
         | _ -> None)

let blocked_wire_program_rows wire_program =
  assoc_list "skippedCircuits" wire_program
  |> List.filter_map (fun skipped ->
         match assoc "blockedWireProgram" skipped with
         | Some (`Assoc _ as row) -> Some row
         | _ -> None)

let build_wire_program_lookup wire_program =
  assoc_list "circuits" wire_program @ blocked_wire_program_rows wire_program
  |> build_lookup

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_raw_preview = "contract.direct-zkir-raw-preview.json")
    ?(source_raw_encoder = "contract.direct-zkir-raw-encoder.json")
    ?(source_boundary = "contract.direct-zkir-boundary.json")
    ?(source_raw_text = "contract.direct-zkir-raw-text.json") ir =
  let raw_text =
    Direct_zkir_raw_text.to_yojson ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      ~source_raw_encoder ir
  in
  let wire_program =
    Direct_zkir_wire_program.to_yojson ~source_plan ~source_draft
      ~source_wire_program ir
  in
  let wire_program_lookup = build_wire_program_lookup wire_program in
  let candidate_map_lookup =
    Direct_zkir_raw_text.candidate_map_files ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      ~source_raw_encoder ir
    |> candidate_map_lookup_from_files
  in
  let contract =
    Option.value (assoc_string "contract" raw_text) ~default:"<unknown>"
  in
  let boundary_lookup =
    Direct_zkir_boundary.to_yojson ~source_plan ir
    |> assoc_list "circuits" |> build_lookup
  in
  let rows =
    assoc_list "circuits" raw_text
    |> List.map
         (raw_artifact_row_json ~source_plan ~source_draft
            ~source_wire_program ~source_encoder_input ~source_raw_preview
            ~source_raw_encoder ~contract ~candidate_map_lookup
            ~source_boundary ~boundary_lookup ~wire_program_lookup)
  in
  let ready_names = ready_circuit_names rows in
  let artifact_files = raw_artifact_file_rows rows in
  let artifact_map_files =
    raw_artifact_map_file_rows ~source_raw_text ~source_boundary contract rows
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-raw-artifact");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (status_of rows));
      ("artifactKind", `String "cabol-experimental-direct-zkir-raw-artifact");
      ("emitterScope", `String "deterministic-boundary-circuit");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("directRawArtifactEmitted", `Bool (ready_names <> []));
      ("directRawArtifactValidation", validation_json rows);
      ( "directRawArtifactFiles",
        `List (List.map raw_artifact_file_json artifact_files) );
      ( "directRawArtifactMapFiles",
        `List (List.map raw_artifact_file_json artifact_map_files) );
      ("sourcePlan", `String source_plan);
      ("sourceDraft", `String source_draft);
      ("sourceWireProgram", `String source_wire_program);
      ("sourceEncoderInput", `String source_encoder_input);
      ("sourceRawPreview", `String source_raw_preview);
      ("sourceRawEncoder", `String source_raw_encoder);
      ("sourceBoundary", `String source_boundary);
      ("sourceRawTextCandidate", `String source_raw_text);
      ("contract", Option.value (assoc "contract" raw_text) ~default:`Null);
      ( "eligibleCircuits",
        Option.value (assoc "eligibleCircuits" raw_text) ~default:(`List []) );
      ("directRawArtifactCircuits", string_list_json ready_names);
      ( "skippedCircuits",
        `List
          (List.map
             (skipped_circuit_summary ~source_plan ~source_draft
                ~source_wire_program ~source_encoder_input ~source_raw_preview
                ~source_raw_encoder ~source_raw_text ~source_boundary ~contract
                ~candidate_map_lookup ~boundary_lookup ~wire_program_lookup)
             (assoc_list "skippedCircuits" raw_text)) );
      ("circuits", `List rows);
      ( "message",
        `String
          (String.concat " "
             [
               "CABOL packaged validated raw text candidates as";
               "experimental direct raw artifacts. These files are the";
               "current direct-emitter handoff, not official Midnight ZKIR,";
               "do not set rawZkirEmitted, and cannot replace";
               "Compact-generated ZKIR artifacts.";
             ]) );
    ]

let artifact_files ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_raw_preview = "contract.direct-zkir-raw-preview.json")
    ?(source_raw_encoder = "contract.direct-zkir-raw-encoder.json")
    ?(source_boundary = "contract.direct-zkir-boundary.json")
    ?(source_raw_text = "contract.direct-zkir-raw-text.json") ir =
  let json =
    to_yojson ~source_plan ~source_draft ~source_wire_program
      ~source_encoder_input ~source_raw_preview ~source_raw_encoder
      ~source_boundary ~source_raw_text ir
  in
  raw_artifact_file_rows (assoc_list "circuits" json)

let artifact_map_files ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_raw_preview = "contract.direct-zkir-raw-preview.json")
    ?(source_raw_encoder = "contract.direct-zkir-raw-encoder.json")
    ?(source_boundary = "contract.direct-zkir-boundary.json")
    ?(source_raw_text = "contract.direct-zkir-raw-text.json") ir =
  let json =
    to_yojson ~source_plan ~source_draft ~source_wire_program
      ~source_encoder_input ~source_raw_preview ~source_raw_encoder
      ~source_boundary ~source_raw_text ir
  in
  let contract =
    Option.value (assoc_string "contract" json) ~default:"<unknown>"
  in
  raw_artifact_map_file_rows ~source_raw_text ~source_boundary contract
    (assoc_list "circuits" json)

let render ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ?source_raw_preview ?source_raw_encoder
    ?source_boundary ?source_raw_text ir =
  to_yojson ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ?source_raw_preview ?source_raw_encoder
    ?source_boundary ?source_raw_text ir
  |> Midnight_ir.pp_json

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

let bool_field_or_false name json =
  Option.value (assoc_bool name json) ~default:false

let opt_string_field name = function
  | None -> []
  | Some value -> [ (name, `String value) ]

let opt_json_field name = function
  | None -> []
  | Some value -> [ (name, value) ]

let artifact_size ~output_dir path =
  let full_path = Filename.concat output_dir path in
  try
    let stat = Unix.stat full_path in
    if stat.Unix.st_kind = Unix.S_REG then Some stat.Unix.st_size else None
  with _ -> None

let artifact_digest ~output_dir path =
  let full_path = Filename.concat output_dir path in
  try
    let stat = Unix.stat full_path in
    if stat.Unix.st_kind = Unix.S_REG then
      Some (Digest.file full_path |> Digest.to_hex)
    else None
  with _ -> None

let artifact_status_json ~output_dir path =
  let byte_length = artifact_size ~output_dir path in
  let content_digest = artifact_digest ~output_dir path in
  `Assoc
    [
      ("path", `String path);
      ("present", `Bool (byte_length <> None));
      ( "byteLength",
        match byte_length with Some size -> `Int size | None -> `Null );
      ( "nonEmpty",
        `Bool
          (match byte_length with Some size -> size > 0 | None -> false) );
      ( "contentDigest",
        match content_digest with
        | Some digest -> `String digest
        | None -> `Null );
      ( "digestAlgorithm",
        match content_digest with
        | Some _ -> `String "md5"
        | None -> `Null );
    ]

let artifact_nonempty ~output_dir path =
  match artifact_size ~output_dir path with Some size -> size > 0 | None -> false

let circuit_path circuit suffix =
  Printf.sprintf "%s/%s.%s"
    (if suffix = "prover" || suffix = "verifier" then "keys" else "zkir")
    circuit suffix

let runtime_reference_paths =
  [
    "compiler/contract-info.json";
    "contract/index.js";
    "contract/index.d.ts";
    "contract/index.js.map";
  ]

let runtime_references_available ~output_dir =
  List.for_all (artifact_nonempty ~output_dir) runtime_reference_paths

let proof_reference_json ~managed_reference_root circuit =
  let text_zkir = circuit_path circuit "zkir" in
  let binary_zkir = circuit_path circuit "bzkir" in
  let prover_key = circuit_path circuit "prover" in
  let verifier_key = circuit_path circuit "verifier" in
  let text_available =
    artifact_nonempty ~output_dir:managed_reference_root text_zkir
  in
  let binary_available =
    artifact_nonempty ~output_dir:managed_reference_root binary_zkir
  in
  let prover_available =
    artifact_nonempty ~output_dir:managed_reference_root prover_key
  in
  let verifier_available =
    artifact_nonempty ~output_dir:managed_reference_root verifier_key
  in
  `Assoc
    [
      ("referenceKind", `String "proof-zkir");
      ("requiredForProof", `Bool true);
      ("referenceRoot", `String managed_reference_root);
      ( "available",
        `Bool
          (text_available && binary_available && prover_available
         && verifier_available) );
      ("zkir", artifact_status_json ~output_dir:managed_reference_root text_zkir);
      ( "bzkir",
        artifact_status_json ~output_dir:managed_reference_root binary_zkir );
      ( "proverKey",
        artifact_status_json ~output_dir:managed_reference_root prover_key );
      ( "verifierKey",
        artifact_status_json ~output_dir:managed_reference_root verifier_key );
    ]

let runtime_reference_json ~managed_reference_root ~reference_kind =
  `Assoc
    [
      ("referenceKind", `String reference_kind);
      ("requiredForProof", `Bool false);
      ("referenceRoot", `String managed_reference_root);
      ( "available",
        `Bool (runtime_references_available ~output_dir:managed_reference_root)
      );
      ( "contractInfo",
        artifact_status_json ~output_dir:managed_reference_root
          "compiler/contract-info.json" );
      ( "indexJs",
        artifact_status_json ~output_dir:managed_reference_root
          "contract/index.js" );
      ( "indexDts",
        artifact_status_json ~output_dir:managed_reference_root
          "contract/index.d.ts" );
      ( "indexSourceMap",
        artifact_status_json ~output_dir:managed_reference_root
          "contract/index.js.map" );
    ]

let managed_reference_json ~managed_reference_root ~proof_circuits
    ~runtime_reference_kind circuit =
  let required_for_proof =
    List.exists (String.equal circuit) proof_circuits
  in
  if required_for_proof then
    proof_reference_json ~managed_reference_root circuit
  else
    runtime_reference_json ~managed_reference_root
      ~reference_kind:runtime_reference_kind

let build_lookup values =
  let lookup = Hashtbl.create 16 in
  values
  |> List.iter (fun value ->
         match assoc_string "compactName" value with
         | Some name -> Hashtbl.replace lookup name value
         | None -> ());
  lookup

let find_lookup lookup name = Hashtbl.find_opt lookup name

let build_file_digest_lookup files =
  let lookup = Hashtbl.create 16 in
  files
  |> List.iter (fun (_circuit, path, content) ->
         Hashtbl.replace lookup path (Digest.string content |> Digest.to_hex));
  lookup

let build_file_content_lookup files =
  let lookup = Hashtbl.create 16 in
  files
  |> List.iter (fun (_circuit, path, content) ->
         Hashtbl.replace lookup path content);
  lookup

let find_file_digest lookup = function
  | Some path -> Hashtbl.find_opt lookup path
  | None -> None

let find_file_content lookup path =
  match (lookup, path) with
  | Some lookup, Some path -> Hashtbl.find_opt lookup path
  | _ -> None

let in_memory_artifact_status_json path content =
  let byte_length = String.length content in
  `Assoc
    [
      ("path", `String path);
      ("present", `Bool true);
      ("source", `String "in-memory");
      ("byteLength", `Int byte_length);
      ("nonEmpty", `Bool (byte_length > 0));
      ("contentDigest", `String (Digest.string content |> Digest.to_hex));
      ("digestAlgorithm", `String "md5");
    ]

let sidecar_status_json ?sidecar_content_lookup ~output_dir path =
  match find_file_content sidecar_content_lookup (Some path) with
  | Some content -> in_memory_artifact_status_json path content
  | None -> artifact_status_json ~output_dir path

let operation_count circuit = List.length (assoc_list "operationTable" circuit)

let expression_count circuit = List.length (assoc_list "expressions" circuit)

let readiness_json circuit =
  match assoc "emitterReadiness" circuit with
  | None ->
      `Assoc
        [
          ("allOperationsSupported", `Bool false);
          ("allExpressionsSupported", `Bool false);
          ("operationCount", `Int (operation_count circuit));
          ("expressionCount", `Int (expression_count circuit));
        ]
  | Some readiness ->
      `Assoc
        [
          ( "allOperationsSupported",
            `Bool (bool_field_or_false "allOperationsSupported" readiness) );
          ( "allExpressionsSupported",
            `Bool (bool_field_or_false "allExpressionsSupported" readiness) );
          ("operationCount", `Int (operation_count circuit));
          ("expressionCount", `Int (expression_count circuit));
          ( "unsupportedReasons",
            `List (assoc_list "unsupportedReasons" readiness) );
        ]

let draft_ready draft =
  match draft with Some json -> bool_field_or_false "draftReady" json | None -> false

let wire_program_ready wire_program =
  match wire_program with
  | Some json -> bool_field_or_false "readyForEncoder" json
  | None -> false

let wire_validation_blocked_statuses =
  [
    "blocked-by-wire-unsupported-opcodes-and-unresolved-references";
    "blocked-by-wire-unsupported-opcodes";
    "blocked-by-wire-unresolved-references";
    "blocked-by-wire-validation";
  ]

let wire_program_validation_status wire_program =
  match wire_program with
  | Some json -> (
      match assoc "wireValidation" json with
      | Some validation -> (
          match assoc_string "validationStatus" validation with
          | Some status -> status
          | None ->
              if bool_field_or_false "readyForEncoder" json then
                "wire-validation-ready"
              else "blocked-by-wire-validation")
      | None ->
          if bool_field_or_false "readyForEncoder" json then
            "wire-validation-ready"
          else "blocked-by-wire-validation")
  | None -> "blocked-by-wire-validation"

let raw_preview_ready raw_preview =
  match raw_preview with
  | Some json -> bool_field_or_false "readyForRawPreview" json
  | None -> false

let raw_encoder_ready raw_encoder =
  match raw_encoder with
  | Some json -> bool_field_or_false "readyForRawEncoder" json
  | None -> false

let raw_encoder_payloads_complete raw_encoder =
  match raw_encoder with
  | Some json -> (
      match assoc "rawEncoderValidation" json with
      | Some validation ->
          bool_field_or_false "rawEncoderPayloadsComplete" validation
      | None -> false)
  | None -> false

let raw_text_candidate_ready raw_text_candidate =
  match raw_text_candidate with
  | Some json -> bool_field_or_false "readyForRawTextCandidate" json
  | None -> false

let raw_artifact_ready raw_artifact =
  match raw_artifact with
  | Some json -> bool_field_or_false "readyForDirectRawArtifact" json
  | None -> false

let raw_artifact_field name raw_artifact =
  match raw_artifact with
  | Some json -> Option.value (assoc name json) ~default:`Null
  | None -> `Null

let raw_artifact_validation_bool name raw_artifact =
  match raw_artifact with
  | Some json -> (
      match assoc "directRawArtifactValidation" json with
      | Some validation -> bool_field_or_false name validation
      | None -> false)
  | None -> false

let raw_artifact_list_count list_field raw_artifact =
  match raw_artifact with
  | Some json -> List.length (assoc_list list_field json)
  | None -> 0

let raw_artifact_nested_list_count object_field list_field raw_artifact =
  match raw_artifact with
  | Some json -> (
      match assoc object_field json with
      | Some object_json -> List.length (assoc_list list_field object_json)
      | None -> 0)
  | None -> 0

let raw_artifact_public_input_boundary_count raw_artifact =
  raw_artifact_list_count "publicInputBoundaries" raw_artifact

let raw_artifact_ledger_read_boundary_count raw_artifact =
  raw_artifact_list_count "ledgerReadBoundaries" raw_artifact

let raw_artifact_ledger_write_boundary_count raw_artifact =
  raw_artifact_list_count "ledgerWriteBoundaries" raw_artifact

let raw_artifact_witness_callback_count raw_artifact =
  raw_artifact_list_count "witnessCallbacks" raw_artifact

let raw_artifact_witness_callback_argument_wire_count raw_artifact =
  raw_artifact_list_count "witnessCallbackArgumentWires" raw_artifact

let raw_artifact_witness_callback_return_wire_count raw_artifact =
  raw_artifact_list_count "witnessCallbackReturnWires" raw_artifact

let raw_artifact_witness_storage_wire_count raw_artifact =
  raw_artifact_list_count "witnessStorageWires" raw_artifact

let raw_artifact_local_proof_entry_argument_count raw_artifact =
  raw_artifact_nested_list_count "localProofInputs" "entryArguments" raw_artifact

let raw_artifact_local_proof_ledger_snapshot_count raw_artifact =
  raw_artifact_nested_list_count "localProofInputs" "ledgerSnapshots" raw_artifact

let raw_artifact_local_proof_witness_return_count raw_artifact =
  raw_artifact_nested_list_count "localProofInputs" "witnessReturns" raw_artifact

let raw_artifact_local_proof_ledger_write_count raw_artifact =
  raw_artifact_nested_list_count "localProofOutputs" "ledgerWrites" raw_artifact

let raw_artifact_local_proof_return_value_present raw_artifact =
  match raw_artifact with
  | Some json -> (
      match assoc "localProofOutputs" json with
      | Some outputs -> (
          match assoc "returnValue" outputs with
          | Some return_value -> bool_field_or_false "present" return_value
          | None -> false)
      | None -> false)
  | None -> false

let raw_artifact_return_boundary_present raw_artifact =
  match raw_artifact with
  | Some json -> (
      match assoc "returnBoundary" json with
      | Some (`Assoc _) -> true
      | _ -> false)
  | None -> false

let raw_artifact_count ~count_field ~list_field raw_artifact =
  match raw_artifact with
  | Some json ->
      Option.value (assoc_int count_field json)
        ~default:(List.length (assoc_list list_field json))
  | None -> 0

let raw_preview_sidecar_status ?sidecar_content_lookup ~output_dir raw_preview =
  match raw_preview with
  | Some json -> Option.map (sidecar_status_json ?sidecar_content_lookup ~output_dir)
      (assoc_string "rawPreviewPath" json)
  | None -> None

let raw_preview_map_sidecar_status ?sidecar_content_lookup ~output_dir raw_preview =
  match raw_preview with
  | Some json -> Option.map (sidecar_status_json ?sidecar_content_lookup ~output_dir)
      (assoc_string "rawPreviewMapPath" json)
  | None -> None

let raw_preview_program_sidecar_status ?sidecar_content_lookup ~output_dir raw_preview =
  match raw_preview with
  | Some json -> Option.map (sidecar_status_json ?sidecar_content_lookup ~output_dir)
      (assoc_string "rawPreviewProgramPath" json)
  | None -> None

let raw_encoder_sidecar_status ?sidecar_content_lookup ~output_dir raw_encoder =
  match raw_encoder with
  | Some json -> Option.map (sidecar_status_json ?sidecar_content_lookup ~output_dir)
      (assoc_string "rawEncoderPath" json)
  | None -> None

let raw_text_candidate_sidecar_status ?sidecar_content_lookup ~output_dir raw_text_candidate =
  match raw_text_candidate with
  | Some json ->
      Option.map (sidecar_status_json ?sidecar_content_lookup ~output_dir)
        (assoc_string "rawTextCandidatePath" json)
  | None -> None

let raw_text_candidate_map_sidecar_status ?sidecar_content_lookup ~output_dir raw_text_candidate =
  match raw_text_candidate with
  | Some json ->
      Option.map (sidecar_status_json ?sidecar_content_lookup ~output_dir)
        (assoc_string "rawTextCandidateMapPath" json)
  | None -> None

let raw_artifact_sidecar_status ?sidecar_content_lookup ~output_dir raw_artifact =
  match raw_artifact with
  | Some json ->
      Option.map (sidecar_status_json ?sidecar_content_lookup ~output_dir)
        (assoc_string "directRawArtifactPath" json)
  | None -> None

let raw_artifact_map_sidecar_status ?sidecar_content_lookup ~output_dir raw_artifact =
  match raw_artifact with
  | Some json ->
      Option.map (sidecar_status_json ?sidecar_content_lookup ~output_dir)
        (assoc_string "directRawArtifactMapPath" json)
  | None -> None

let opt_assoc_string name = function
  | Some json -> assoc_string name json
  | None -> None

let json_or_null = function Some value -> `String value | None -> `Null

let bool_json_or_null = function Some value -> `Bool value | None -> `Null

let assoc_obj name json =
  match assoc name json with Some (`Assoc _ as value) -> Some value | _ -> None

let reference_kind json =
  Option.value (assoc_string "referenceKind" json) ~default:"unknown"

let boundary_has_witness_callbacks = function
  | Some boundary -> assoc_list "witnessCallbacks" boundary <> []
  | None -> false

let runtime_reference_kind_for_boundary boundary =
  if boundary_has_witness_callbacks boundary then "impure-witness-runtime"
  else "pure-runtime"

type managed_reference_provenance = {
  provenance : string;
  trust_status : string;
  release_eligible : bool;
  release_blocker : string;
}

let managed_reference_provenance ~output_dir ~managed_reference_root
    toolchain_manifest =
  let status = Option.value (assoc_string "status" toolchain_manifest) ~default:"unknown" in
  let tool = assoc_string "tool" toolchain_manifest in
  if String.equal status "test-reference" then
    {
      provenance = "controlled-test-reference";
      trust_status = "controlled-reference-release-ineligible";
      release_eligible = false;
      release_blocker = "controlled-test-reference-release-ineligible";
    }
  else if not (String.equal output_dir managed_reference_root) then
    {
      provenance = "external-reference-root-unverified";
      trust_status = "external-reference-release-ineligible";
      release_eligible = false;
      release_blocker = "external-reference-provenance-unverified";
    }
  else
    match (status, tool) with
    | "success", Some ("compact" | "compactc") ->
        {
          provenance = "compact-managed-toolchain-output";
          trust_status = "compact-managed-reference-unaudited";
          release_eligible = false;
          release_blocker = "compact-managed-reference-audit-missing";
        }
    | "success", Some "official-direct-zkir" ->
        {
          provenance = "official-direct-promoted-output";
          trust_status = "official-direct-self-reference-release-ineligible";
          release_eligible = false;
          release_blocker = "official-direct-reference-not-independent";
        }
    | _ ->
        {
          provenance = "managed-reference-unavailable-or-untrusted";
          trust_status = "managed-reference-release-ineligible";
          release_eligible = false;
          release_blocker = "managed-reference-release-provenance-missing";
        }

let managed_reference_provenance_json provenance =
  `Assoc
    [
      ("kind", `String provenance.provenance);
      ("trustStatus", `String provenance.trust_status);
      ("releaseEligible", `Bool provenance.release_eligible);
      ("releaseBlocker", `String provenance.release_blocker);
    ]

let nested_content_digest object_name json =
  match assoc_obj object_name json with
  | Some obj -> assoc_string "contentDigest" obj
  | None -> None

let comparison_result ~required_for_proof ~byte_comparison_available
    ~runtime_comparison_available ~direct_raw_artifact_matches_managed_text_zkir =
  if required_for_proof then
    if byte_comparison_available then
      match direct_raw_artifact_matches_managed_text_zkir with
      | Some true -> "byte-match"
      | Some false -> "byte-mismatch"
      | None -> "byte-comparison-unavailable"
    else "byte-comparison-unavailable"
  else if runtime_comparison_available then "runtime-reference-ready"
  else "runtime-reference-unavailable"

let comparison_machine_code_and_message ~comparison_state ~comparison_result =
  match (comparison_state, comparison_result) with
  | _, "byte-mismatch" ->
      Some
        ( "MIDNIGHT-COMPARISON-BYTE-MISMATCH",
          "Compact-managed proof ZKIR reference does not match the direct \
           raw artifact digest." )
  | "waiting-for-managed-zkir-reference", _ ->
      Some
        ( "MIDNIGHT-COMPARISON-MANAGED-ZKIR-REFERENCE-MISSING",
          "Managed proof ZKIR reference artifacts are missing for this proof \
           circuit." )
  | "waiting-for-managed-runtime-reference", _ ->
      Some
        ( "MIDNIGHT-COMPARISON-MANAGED-RUNTIME-REFERENCE-MISSING",
          "Managed runtime reference artifacts are missing for this runtime \
           comparison circuit." )
  | "blocked-by-draft-readiness", _ ->
      Some
        ( "MIDNIGHT-COMPARISON-DRAFT-NOT-READY",
          "Direct ZKIR draft readiness blocked comparison for this circuit." )
  | ( "blocked-by-wire-unsupported-opcodes-and-unresolved-references"
    | "blocked-by-wire-unsupported-opcodes"
    | "blocked-by-wire-unresolved-references"
    | "blocked-by-wire-validation" ),
    _ ->
      Some
        ( "MIDNIGHT-COMPARISON-WIRE-PROGRAM-NOT-READY",
          "Direct ZKIR wire-program validation blocked comparison for this \
           circuit." )
  | "blocked-by-raw-preview-readiness", _ ->
      Some
        ( "MIDNIGHT-COMPARISON-RAW-PREVIEW-NOT-READY",
          "Direct raw-preview readiness blocked comparison for this circuit."
        )
  | "blocked-by-raw-encoder-readiness", _ ->
      Some
        ( "MIDNIGHT-COMPARISON-RAW-ENCODER-NOT-READY",
          "Direct raw-encoder readiness blocked comparison for this circuit."
        )
  | "blocked-by-raw-text-candidate-readiness", _ ->
      Some
        ( "MIDNIGHT-COMPARISON-RAW-TEXT-CANDIDATE-NOT-READY",
          "Direct raw-text candidate readiness blocked comparison for this \
           circuit." )
  | "blocked-by-direct-raw-artifact-readiness", _ ->
      Some
        ( "MIDNIGHT-COMPARISON-RAW-ARTIFACT-NOT-READY",
          "Direct raw-artifact readiness blocked comparison for this circuit."
        )
  | "blocked-by-direct-sidecar-integrity", _ ->
      Some
        ( "MIDNIGHT-COMPARISON-DIRECT-SIDECAR-INTEGRITY",
          "Direct sidecar digest integrity blocked comparison for this \
           circuit." )
  | "blocked-by-direct-payload-digest-integrity", _ ->
      Some
        ( "MIDNIGHT-COMPARISON-DIRECT-PAYLOAD-DIGEST-INTEGRITY",
          "Direct payload digest integrity blocked comparison for this \
           circuit." )
  | "blocked-by-direct-source-instruction-ref-integrity", _ ->
      Some
        ( "MIDNIGHT-COMPARISON-DIRECT-SOURCE-REF-INTEGRITY",
          "Direct source-instruction reference integrity blocked comparison \
           for this circuit." )
  | "skipped-ineligible", _ ->
      Some
        ( "MIDNIGHT-COMPARISON-SKIPPED-INELIGIBLE",
          "This circuit is not eligible for direct ZKIR comparison." )
  | _, "byte-comparison-unavailable" ->
      Some
        ( "MIDNIGHT-COMPARISON-BYTE-UNAVAILABLE",
          "Proof byte comparison is unavailable for this circuit." )
  | _, "runtime-reference-unavailable" ->
      Some
        ( "MIDNIGHT-COMPARISON-RUNTIME-UNAVAILABLE",
          "Runtime comparison is unavailable for this circuit." )
  | _ -> None

let comparison_machine_diagnostics ?(extra_location_fields = [])
    ~compact_name ~source_name ~comparison_state ~comparison_result
    ~comparison_kind ~direct_artifact_kind ~managed_reference_kind
    ~required_for_proof ~direct_digest ~managed_digest () =
  match
    comparison_machine_code_and_message ~comparison_state ~comparison_result
  with
  | None -> []
  | Some (code, human_message) ->
      let location =
        `Assoc
          ([
             ("kind", `String "direct-zkir-comparison-circuit");
             ("artifact", `String "contract.direct-zkir-comparison.json");
             ("compactName", `String compact_name);
             ("sourceName", source_name);
             ("comparisonState", `String comparison_state);
             ("comparisonResult", `String comparison_result);
             ("comparisonKind", `String comparison_kind);
             ("directArtifactKind", `String direct_artifact_kind);
             ("managedReferenceKind", `String managed_reference_kind);
             ("requiredForProof", `Bool required_for_proof);
             ("directRawArtifactDigestForComparison", json_or_null direct_digest);
             ("managedTextZkirDigestForComparison", json_or_null managed_digest);
           ]
          @ extra_location_fields)
      in
      [
        `Assoc
          [
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("backendMode", `String "official-direct-zkir");
            ("phase", `String "comparison");
            ("layer", `String "direct-zkir-comparison");
            ("code", `String code);
            ("locationKind", `String "direct-zkir-comparison-circuit");
            ("location", location);
            ("redactionStatus", `String "public-artifact-metadata-only");
            ("humanMessage", `String human_message);
          ];
      ]

let sidecar_matches_digest ~digest_field artifact sidecar =
  match
    ( opt_assoc_string digest_field artifact,
      opt_assoc_string "contentDigest" sidecar )
  with
  | Some expected, Some actual -> String.equal expected actual
  | _ -> false

let digest_matches_sidecar expected_digest sidecar =
  match (expected_digest, opt_assoc_string "contentDigest" sidecar) with
  | Some expected, Some actual -> String.equal expected actual
  | _ -> false

let reference_available = function
  | `Assoc fields -> (
      match List.assoc_opt "available" fields with
      | Some (`Bool value) -> value
      | _ -> false)
  | _ -> false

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

let payload_digests_match_payloads rows =
  rows <> [] && List.for_all payload_digest_matches_payload rows

let payload_digest_sequences_match sequences =
  match sequences with
  | [] -> false
  | first :: rest -> first <> [] && List.for_all (( = ) first) rest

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
             && String.equal algorithm "md5"
        ->
          Some (artifact, instruction_id, digest, algorithm)
      | _ -> None)
  | _ -> None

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

let source_instruction_ref_sequence rows =
  List.filter_map source_instruction_ref_fingerprint rows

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

let source_instruction_refs_complete rows =
  rows <> []
  && List.length (source_instruction_ref_sequence rows) = List.length rows

let source_instruction_ref_sequences_match sequences =
  match sequences with
  | [] -> false
  | first :: rest -> first <> [] && List.for_all (( = ) first) rest

let comparison_state ~eligible ~draft_ready ~wire_program_ready
    ~wire_program_validation_status
    ~raw_preview_ready ~raw_encoder_ready ~raw_text_candidate_ready
    ~raw_artifact_ready ~direct_sidecars_match_digests
    ~direct_payload_digest_integrity ~direct_source_instruction_ref_integrity
    ~reference_available ~required_for_proof =
  if not eligible then "skipped-ineligible"
  else if not draft_ready then "blocked-by-draft-readiness"
  else if not wire_program_ready then wire_program_validation_status
  else if not raw_preview_ready then "blocked-by-raw-preview-readiness"
  else if not raw_encoder_ready then "blocked-by-raw-encoder-readiness"
  else if not raw_text_candidate_ready then
    "blocked-by-raw-text-candidate-readiness"
  else if not raw_artifact_ready then "blocked-by-direct-raw-artifact-readiness"
  else if not direct_sidecars_match_digests then
    "blocked-by-direct-sidecar-integrity"
  else if not direct_payload_digest_integrity then
    "blocked-by-direct-payload-digest-integrity"
  else if not direct_source_instruction_ref_integrity then
    "blocked-by-direct-source-instruction-ref-integrity"
  else if reference_available then
    if required_for_proof then "ready-for-byte-comparison"
    else "ready-for-runtime-comparison"
  else if required_for_proof then "waiting-for-managed-zkir-reference"
  else "waiting-for-managed-runtime-reference"

let eligible_circuit_json ~output_dir ~managed_reference_root
    ~managed_reference_provenance ~proof_circuits ~source_wire_program ~draft_lookup
    ~boundary_lookup ~wire_program_lookup ~encoder_input_lookup
    ~raw_preview_lookup ~raw_encoder_lookup ~raw_text_candidate_lookup
    ~raw_artifact_lookup ~raw_preview_map_digest_lookup
    ~raw_preview_program_digest_lookup ~raw_encoder_digest_lookup
    ~raw_text_candidate_map_digest_lookup ~raw_artifact_digest_lookup
    ~raw_artifact_map_digest_lookup ?sidecar_content_lookup circuit =
  let compact_name =
    Option.value (assoc_string "compactName" circuit) ~default:"<unknown>"
  in
  let draft = find_lookup draft_lookup compact_name in
  let boundary = find_lookup boundary_lookup compact_name in
  let draft_ready = draft_ready draft in
  let wire_program = find_lookup wire_program_lookup compact_name in
  let wire_program_ready = wire_program_ready wire_program in
  let wire_program_validation_status =
    wire_program_validation_status wire_program
  in
  let encoder_input = find_lookup encoder_input_lookup compact_name in
  let raw_preview = find_lookup raw_preview_lookup compact_name in
  let raw_preview_ready = raw_preview_ready raw_preview in
  let raw_encoder = find_lookup raw_encoder_lookup compact_name in
  let raw_encoder_ready = raw_encoder_ready raw_encoder in
  let raw_encoder_payloads_complete =
    raw_encoder_payloads_complete raw_encoder
  in
  let raw_text_candidate =
    find_lookup raw_text_candidate_lookup compact_name
  in
  let raw_text_candidate_ready =
    raw_text_candidate_ready raw_text_candidate
  in
  let raw_artifact = find_lookup raw_artifact_lookup compact_name in
  let raw_artifact_ready = raw_artifact_ready raw_artifact in
  let raw_artifact_boundary_metadata_present =
    raw_artifact_validation_bool "directRawArtifactBoundaryMetadataPresent"
      raw_artifact
  in
  let raw_artifact_public_input_boundary_count =
    raw_artifact_public_input_boundary_count raw_artifact
  in
  let raw_artifact_ledger_read_boundary_count =
    raw_artifact_ledger_read_boundary_count raw_artifact
  in
  let raw_artifact_ledger_write_boundary_count =
    raw_artifact_ledger_write_boundary_count raw_artifact
  in
  let raw_artifact_witness_callback_count =
    raw_artifact_witness_callback_count raw_artifact
  in
  let raw_artifact_witness_callback_argument_wire_count =
    raw_artifact_witness_callback_argument_wire_count raw_artifact
  in
  let raw_artifact_witness_callback_return_wire_count =
    raw_artifact_witness_callback_return_wire_count raw_artifact
  in
  let raw_artifact_witness_storage_wire_count =
    raw_artifact_witness_storage_wire_count raw_artifact
  in
  let raw_artifact_local_proof_entry_argument_count =
    raw_artifact_local_proof_entry_argument_count raw_artifact
  in
  let raw_artifact_local_proof_ledger_snapshot_count =
    raw_artifact_local_proof_ledger_snapshot_count raw_artifact
  in
  let raw_artifact_local_proof_witness_return_count =
    raw_artifact_local_proof_witness_return_count raw_artifact
  in
  let raw_artifact_local_proof_ledger_write_count =
    raw_artifact_local_proof_ledger_write_count raw_artifact
  in
  let raw_artifact_local_proof_return_value_present =
    raw_artifact_local_proof_return_value_present raw_artifact
  in
  let raw_artifact_return_boundary_present =
    raw_artifact_return_boundary_present raw_artifact
  in
  let raw_artifact_rejection_point_count =
    raw_artifact_count ~count_field:"rejectionPointCount"
      ~list_field:"rejectionPoints" raw_artifact
  in
  let raw_artifact_display_diagnostic_count =
    raw_artifact_count ~count_field:"displayDiagnosticCount"
      ~list_field:"displayDiagnostics" raw_artifact
  in
  let raw_preview_sidecar =
    raw_preview_sidecar_status ?sidecar_content_lookup ~output_dir raw_preview
  in
  let raw_preview_expected_digest =
    opt_assoc_string "rawPreviewDigest" raw_preview
  in
  let raw_preview_sidecar_digest =
    opt_assoc_string "contentDigest" raw_preview_sidecar
  in
  let raw_preview_sidecar_matches_digest =
    sidecar_matches_digest ~digest_field:"rawPreviewDigest" raw_preview
      raw_preview_sidecar
  in
  let raw_preview_map_sidecar =
    raw_preview_map_sidecar_status ?sidecar_content_lookup ~output_dir
      raw_preview
  in
  let raw_preview_map_expected_digest =
    find_file_digest raw_preview_map_digest_lookup
      (opt_assoc_string "rawPreviewMapPath" raw_preview)
  in
  let raw_preview_map_sidecar_digest =
    opt_assoc_string "contentDigest" raw_preview_map_sidecar
  in
  let raw_preview_map_sidecar_matches_digest =
    digest_matches_sidecar raw_preview_map_expected_digest
      raw_preview_map_sidecar
  in
  let raw_preview_program_sidecar =
    raw_preview_program_sidecar_status ?sidecar_content_lookup ~output_dir
      raw_preview
  in
  let raw_preview_program_expected_digest =
    find_file_digest raw_preview_program_digest_lookup
      (opt_assoc_string "rawPreviewProgramPath" raw_preview)
  in
  let raw_preview_program_sidecar_digest =
    opt_assoc_string "contentDigest" raw_preview_program_sidecar
  in
  let raw_preview_program_sidecar_matches_digest =
    digest_matches_sidecar raw_preview_program_expected_digest
      raw_preview_program_sidecar
  in
  let raw_encoder_sidecar =
    raw_encoder_sidecar_status ?sidecar_content_lookup ~output_dir raw_encoder
  in
  let raw_encoder_expected_digest =
    find_file_digest raw_encoder_digest_lookup
      (opt_assoc_string "rawEncoderPath" raw_encoder)
  in
  let raw_encoder_sidecar_digest =
    opt_assoc_string "contentDigest" raw_encoder_sidecar
  in
  let raw_encoder_sidecar_matches_digest =
    digest_matches_sidecar raw_encoder_expected_digest raw_encoder_sidecar
  in
  let raw_text_candidate_sidecar =
    raw_text_candidate_sidecar_status ?sidecar_content_lookup ~output_dir
      raw_text_candidate
  in
  let raw_text_candidate_expected_digest =
    opt_assoc_string "rawTextCandidateDigest" raw_text_candidate
  in
  let raw_text_candidate_sidecar_digest =
    opt_assoc_string "contentDigest" raw_text_candidate_sidecar
  in
  let raw_text_candidate_sidecar_matches_digest =
    sidecar_matches_digest ~digest_field:"rawTextCandidateDigest"
      raw_text_candidate raw_text_candidate_sidecar
  in
  let raw_text_candidate_map_sidecar =
    raw_text_candidate_map_sidecar_status ?sidecar_content_lookup ~output_dir
      raw_text_candidate
  in
  let raw_text_candidate_map_expected_digest =
    find_file_digest raw_text_candidate_map_digest_lookup
      (opt_assoc_string "rawTextCandidateMapPath" raw_text_candidate)
  in
  let raw_text_candidate_map_sidecar_digest =
    opt_assoc_string "contentDigest" raw_text_candidate_map_sidecar
  in
  let raw_text_candidate_map_sidecar_matches_digest =
    digest_matches_sidecar raw_text_candidate_map_expected_digest
      raw_text_candidate_map_sidecar
  in
  let raw_artifact_sidecar =
    raw_artifact_sidecar_status ?sidecar_content_lookup ~output_dir
      raw_artifact
  in
  let raw_artifact_expected_digest =
    find_file_digest raw_artifact_digest_lookup
      (opt_assoc_string "directRawArtifactPath" raw_artifact)
  in
  let raw_artifact_sidecar_digest =
    opt_assoc_string "contentDigest" raw_artifact_sidecar
  in
  let raw_artifact_sidecar_matches_digest =
    digest_matches_sidecar raw_artifact_expected_digest raw_artifact_sidecar
  in
  let raw_artifact_map_sidecar =
    raw_artifact_map_sidecar_status ?sidecar_content_lookup ~output_dir
      raw_artifact
  in
  let raw_artifact_map_expected_digest =
    find_file_digest raw_artifact_map_digest_lookup
      (opt_assoc_string "directRawArtifactMapPath" raw_artifact)
  in
  let raw_artifact_map_sidecar_digest =
    opt_assoc_string "contentDigest" raw_artifact_map_sidecar
  in
  let raw_artifact_map_sidecar_matches_digest =
    digest_matches_sidecar raw_artifact_map_expected_digest
      raw_artifact_map_sidecar
  in
  let direct_sidecars_match_digests =
    raw_preview_sidecar_matches_digest
    && raw_preview_map_sidecar_matches_digest
    && raw_preview_program_sidecar_matches_digest
    && raw_encoder_sidecar_matches_digest
    && raw_text_candidate_sidecar_matches_digest
    && raw_text_candidate_map_sidecar_matches_digest
    && raw_artifact_sidecar_matches_digest
    && raw_artifact_map_sidecar_matches_digest
  in
  let raw_preview_payload_rows =
    match raw_preview with
    | Some json -> assoc_list "rawPreviewProgram" json
    | None -> []
  in
  let raw_encoder_payload_rows =
    match raw_encoder with
    | Some json -> assoc_list "rawEncoderProgram" json
    | None -> []
  in
  let raw_text_candidate_payload_rows =
    match raw_text_candidate with
    | Some json -> assoc_list "sourceRawEncoderProgram" json
    | None -> []
  in
  let raw_artifact_payload_rows =
    match raw_artifact with
    | Some json ->
        assoc_list "sourceRawTextCandidateLineMappings" json
        |> instruction_mapping_rows
    | None -> []
  in
  let wire_program_instruction_rows =
    match wire_program with
    | Some json ->
        assoc_list "expressionProgram" json @ assoc_list "operationProgram" json
    | None -> []
  in
  let raw_preview_payload_digest_sequence =
    payload_digest_sequence raw_preview_payload_rows
  in
  let raw_encoder_payload_digest_sequence =
    payload_digest_sequence raw_encoder_payload_rows
  in
  let raw_text_candidate_payload_digest_sequence =
    payload_digest_sequence raw_text_candidate_payload_rows
  in
  let raw_artifact_payload_digest_sequence =
    payload_digest_sequence raw_artifact_payload_rows
  in
  let raw_preview_payload_digests_complete =
    payload_digests_complete raw_preview_payload_rows
  in
  let raw_encoder_payload_digests_complete =
    payload_digests_complete raw_encoder_payload_rows
  in
  let raw_text_candidate_payload_digests_complete =
    payload_digests_complete raw_text_candidate_payload_rows
  in
  let raw_artifact_payload_digests_complete =
    payload_digests_complete raw_artifact_payload_rows
  in
  let direct_payload_digests_complete =
    raw_preview_payload_digests_complete
    && raw_encoder_payload_digests_complete
    && raw_text_candidate_payload_digests_complete
    && raw_artifact_payload_digests_complete
  in
  let direct_payload_digests_match =
    payload_digest_sequences_match
      [
        raw_preview_payload_digest_sequence;
        raw_encoder_payload_digest_sequence;
        raw_text_candidate_payload_digest_sequence;
        raw_artifact_payload_digest_sequence;
      ]
  in
  let raw_preview_payload_digests_match_payloads =
    payload_digests_match_payloads raw_preview_payload_rows
  in
  let raw_encoder_payload_digests_match_payloads =
    payload_digests_match_payloads raw_encoder_payload_rows
  in
  let raw_text_candidate_payload_digests_match_payloads =
    payload_digests_match_payloads raw_text_candidate_payload_rows
  in
  let raw_artifact_payload_digests_match_payloads =
    payload_digests_match_payloads raw_artifact_payload_rows
  in
  let direct_payload_digests_match_payloads =
    raw_preview_payload_digests_match_payloads
    && raw_encoder_payload_digests_match_payloads
    && raw_text_candidate_payload_digests_match_payloads
    && raw_artifact_payload_digests_match_payloads
  in
  let direct_payload_digest_integrity =
    direct_payload_digests_complete && direct_payload_digests_match
    && direct_payload_digests_match_payloads
  in
  let raw_preview_source_instruction_ref_sequence =
    source_instruction_ref_sequence raw_preview_payload_rows
  in
  let raw_encoder_source_instruction_ref_sequence =
    source_instruction_ref_sequence raw_encoder_payload_rows
  in
  let raw_text_candidate_source_instruction_ref_sequence =
    source_instruction_ref_sequence raw_text_candidate_payload_rows
  in
  let raw_artifact_source_instruction_ref_sequence =
    source_instruction_ref_sequence raw_artifact_payload_rows
  in
  let raw_preview_source_instruction_refs_complete =
    source_instruction_refs_complete raw_preview_payload_rows
  in
  let raw_encoder_source_instruction_refs_complete =
    source_instruction_refs_complete raw_encoder_payload_rows
  in
  let raw_text_candidate_source_instruction_refs_complete =
    source_instruction_refs_complete raw_text_candidate_payload_rows
  in
  let raw_artifact_source_instruction_refs_complete =
    source_instruction_refs_complete raw_artifact_payload_rows
  in
  let direct_source_instruction_refs_complete =
    raw_preview_source_instruction_refs_complete
    && raw_encoder_source_instruction_refs_complete
    && raw_text_candidate_source_instruction_refs_complete
    && raw_artifact_source_instruction_refs_complete
  in
  let direct_source_instruction_refs_match =
    source_instruction_ref_sequences_match
      [
        raw_preview_source_instruction_ref_sequence;
        raw_encoder_source_instruction_ref_sequence;
        raw_text_candidate_source_instruction_ref_sequence;
        raw_artifact_source_instruction_ref_sequence;
      ]
  in
  let wire_program_source_instruction_ref_sequence =
    wire_program_source_instruction_ref_sequence ~source_wire_program
      wire_program_instruction_rows
  in
  let wire_program_source_instruction_refs_complete =
    wire_program_instruction_rows <> []
    && List.length wire_program_source_instruction_ref_sequence
       = List.length wire_program_instruction_rows
  in
  let direct_source_instruction_refs_match_wire_program =
    source_instruction_ref_sequences_match
      [
        wire_program_source_instruction_ref_sequence;
        raw_preview_source_instruction_ref_sequence;
        raw_encoder_source_instruction_ref_sequence;
        raw_text_candidate_source_instruction_ref_sequence;
        raw_artifact_source_instruction_ref_sequence;
      ]
  in
  let direct_source_instruction_ref_integrity =
    wire_program_source_instruction_refs_complete
    && direct_source_instruction_refs_complete
    && direct_source_instruction_refs_match
    && direct_source_instruction_refs_match_wire_program
  in
  let managed_reference =
    managed_reference_json ~managed_reference_root ~proof_circuits
      ~runtime_reference_kind:(runtime_reference_kind_for_boundary boundary)
      compact_name
  in
  let required_for_proof =
    List.exists (String.equal compact_name) proof_circuits
  in
  let reference_available = reference_available managed_reference in
  let direct_artifact_ready_for_comparison =
    raw_artifact_ready && raw_artifact_boundary_metadata_present
    && direct_sidecars_match_digests
    && direct_payload_digest_integrity
    && direct_source_instruction_ref_integrity
  in
  let byte_comparison_available =
    required_for_proof && direct_artifact_ready_for_comparison
    && reference_available
  in
  let runtime_comparison_available =
    (not required_for_proof)
    && direct_artifact_ready_for_comparison && reference_available
  in
  let managed_text_zkir_digest =
    if required_for_proof then
      nested_content_digest "zkir" managed_reference
    else None
  in
  let direct_raw_artifact_matches_managed_text_zkir =
    match (raw_artifact_sidecar_digest, managed_text_zkir_digest) with
    | Some direct_digest, Some managed_digest when byte_comparison_available ->
        Some (String.equal direct_digest managed_digest)
    | _ -> None
  in
  let comparison_state =
    comparison_state ~eligible:true ~draft_ready ~wire_program_ready
      ~wire_program_validation_status
      ~raw_preview_ready ~raw_encoder_ready ~raw_text_candidate_ready
      ~raw_artifact_ready ~direct_sidecars_match_digests
      ~direct_payload_digest_integrity ~direct_source_instruction_ref_integrity
      ~reference_available ~required_for_proof
  in
  let comparison_result =
    comparison_result ~required_for_proof ~byte_comparison_available
      ~runtime_comparison_available
      ~direct_raw_artifact_matches_managed_text_zkir
  in
  let release_comparison_eligible =
    required_for_proof && byte_comparison_available
    && managed_reference_provenance.release_eligible
    &&
    match direct_raw_artifact_matches_managed_text_zkir with
    | Some true -> true
    | _ -> false
  in
  let release_comparison_blockers =
    if (not required_for_proof) || release_comparison_eligible then []
    else if not byte_comparison_available then
      [ "byte-comparison-unavailable-for-release-gate" ]
    else
      [ managed_reference_provenance.release_blocker ]
  in
  let comparison_kind =
    if required_for_proof then "proof-zkir-byte-reference"
    else "pure-runtime-reference"
  in
  let direct_artifact_kind = "experimental-direct-raw-zkir" in
  let managed_reference_kind = reference_kind managed_reference in
  let source_name = Option.value (assoc "sourceName" circuit) ~default:`Null in
  let machine_diagnostics =
    comparison_machine_diagnostics ~compact_name ~source_name ~comparison_state
      ~comparison_result ~comparison_kind ~direct_artifact_kind
      ~managed_reference_kind ~required_for_proof
      ~direct_digest:raw_artifact_sidecar_digest
      ~managed_digest:managed_text_zkir_digest ()
  in
  `Assoc
    ([
       ("sourceName", source_name);
       ("compactName", `String compact_name);
       ("eligible", `Bool true);
       ("comparisonKind", `String comparison_kind);
       ("directArtifactKind", `String direct_artifact_kind);
       ("managedReferenceKind", `String managed_reference_kind);
       ( "managedReferenceProvenance",
         `String managed_reference_provenance.provenance );
       ( "managedReferenceTrustStatus",
         `String managed_reference_provenance.trust_status );
       ( "managedReferenceReleaseEligible",
         `Bool managed_reference_provenance.release_eligible );
       ( "managedReferenceProvenanceEvidence",
         managed_reference_provenance_json managed_reference_provenance );
       ("requiredForProof", `Bool required_for_proof);
       ("byteComparisonAvailable", `Bool byte_comparison_available);
       ("runtimeComparisonAvailable", `Bool runtime_comparison_available);
       ("releaseComparisonEligible", `Bool release_comparison_eligible);
       ( "releaseComparisonBlockers",
         string_list_json release_comparison_blockers );
       ( "managedTextZkirDigestForComparison",
         json_or_null managed_text_zkir_digest );
       ( "directRawArtifactDigestForComparison",
         json_or_null raw_artifact_sidecar_digest );
       ( "directRawArtifactMatchesManagedTextZkir",
         bool_json_or_null direct_raw_artifact_matches_managed_text_zkir );
       ("comparisonResult", `String comparison_result);
       ("machineDiagnostics", `List machine_diagnostics);
       ("machineDiagnosticCount", `Int (List.length machine_diagnostics));
       ("draftReady", `Bool draft_ready);
       ("wireProgramReady", `Bool wire_program_ready);
       ("rawPreviewReady", `Bool raw_preview_ready);
       ("rawPreviewExpectedDigest", json_or_null raw_preview_expected_digest);
       ("rawPreviewSidecarDigest", json_or_null raw_preview_sidecar_digest);
       ( "rawPreviewSidecarMatchesDigest",
         `Bool raw_preview_sidecar_matches_digest );
       ( "rawPreviewMapExpectedDigest",
         json_or_null raw_preview_map_expected_digest );
       ( "rawPreviewMapSidecarDigest",
         json_or_null raw_preview_map_sidecar_digest );
       ( "rawPreviewMapSidecarMatchesDigest",
         `Bool raw_preview_map_sidecar_matches_digest );
       ( "rawPreviewProgramExpectedDigest",
         json_or_null raw_preview_program_expected_digest );
       ( "rawPreviewProgramSidecarDigest",
         json_or_null raw_preview_program_sidecar_digest );
       ( "rawPreviewProgramSidecarMatchesDigest",
         `Bool raw_preview_program_sidecar_matches_digest );
       ("rawEncoderReady", `Bool raw_encoder_ready);
       ("rawEncoderExpectedDigest", json_or_null raw_encoder_expected_digest);
       ("rawEncoderSidecarDigest", json_or_null raw_encoder_sidecar_digest);
       ( "rawEncoderSidecarMatchesDigest",
         `Bool raw_encoder_sidecar_matches_digest );
       ("rawEncoderPayloadsComplete", `Bool raw_encoder_payloads_complete);
       ("rawTextCandidateReady", `Bool raw_text_candidate_ready);
       ( "rawTextCandidateExpectedDigest",
         json_or_null raw_text_candidate_expected_digest );
       ( "rawTextCandidateSidecarDigest",
         json_or_null raw_text_candidate_sidecar_digest );
       ( "rawTextCandidateSidecarMatchesDigest",
         `Bool raw_text_candidate_sidecar_matches_digest );
       ( "rawTextCandidateMapExpectedDigest",
         json_or_null raw_text_candidate_map_expected_digest );
       ( "rawTextCandidateMapSidecarDigest",
         json_or_null raw_text_candidate_map_sidecar_digest );
       ( "rawTextCandidateMapSidecarMatchesDigest",
         `Bool raw_text_candidate_map_sidecar_matches_digest );
       ("rawArtifactReady", `Bool raw_artifact_ready);
       ( "rawArtifactExpectedDigest",
         json_or_null raw_artifact_expected_digest );
       ( "rawArtifactSidecarDigest",
         json_or_null raw_artifact_sidecar_digest );
       ( "rawArtifactSidecarMatchesDigest",
         `Bool raw_artifact_sidecar_matches_digest );
       ( "rawArtifactMapExpectedDigest",
         json_or_null raw_artifact_map_expected_digest );
       ( "rawArtifactMapSidecarDigest",
         json_or_null raw_artifact_map_sidecar_digest );
       ( "rawArtifactMapSidecarMatchesDigest",
         `Bool raw_artifact_map_sidecar_matches_digest );
       ( "rawArtifactBoundaryMetadataPresent",
         `Bool raw_artifact_boundary_metadata_present );
       ( "rawArtifactProofRequired",
         raw_artifact_field "proofRequired" raw_artifact );
       ( "rawArtifactProofSurface",
         raw_artifact_field "proofSurface" raw_artifact );
       ( "rawArtifactProofArtifactPolicy",
         raw_artifact_field "proofArtifactPolicy" raw_artifact );
       ( "rawArtifactPublicInputBoundaryCount",
         `Int raw_artifact_public_input_boundary_count );
       ( "rawArtifactLedgerReadBoundaryCount",
         `Int raw_artifact_ledger_read_boundary_count );
       ( "rawArtifactLedgerWriteBoundaryCount",
         `Int raw_artifact_ledger_write_boundary_count );
       ( "rawArtifactWitnessCallbackCount",
         `Int raw_artifact_witness_callback_count );
       ( "rawArtifactWitnessCallbackArgumentWireCount",
         `Int raw_artifact_witness_callback_argument_wire_count );
       ( "rawArtifactWitnessCallbackReturnWireCount",
         `Int raw_artifact_witness_callback_return_wire_count );
       ( "rawArtifactWitnessStorageWireCount",
         `Int raw_artifact_witness_storage_wire_count );
       ( "rawArtifactLocalProofEntryArgumentCount",
         `Int raw_artifact_local_proof_entry_argument_count );
       ( "rawArtifactLocalProofLedgerSnapshotCount",
         `Int raw_artifact_local_proof_ledger_snapshot_count );
       ( "rawArtifactLocalProofWitnessReturnCount",
         `Int raw_artifact_local_proof_witness_return_count );
       ( "rawArtifactLocalProofLedgerWriteCount",
         `Int raw_artifact_local_proof_ledger_write_count );
       ( "rawArtifactLocalProofReturnValuePresent",
         `Bool raw_artifact_local_proof_return_value_present );
       ( "rawArtifactReturnBoundaryPresent",
         `Bool raw_artifact_return_boundary_present );
       ( "rawArtifactRejectionPointCount",
         `Int raw_artifact_rejection_point_count );
       ( "rawArtifactDisplayDiagnosticCount",
         `Int raw_artifact_display_diagnostic_count );
       ( "directSidecarsMatchDigests",
         `Bool direct_sidecars_match_digests );
       ( "rawPreviewPayloadDigestExpectedCount",
         `Int (List.length raw_preview_payload_rows) );
       ( "rawPreviewPayloadDigestCount",
         `Int (List.length raw_preview_payload_digest_sequence) );
       ( "rawPreviewPayloadDigestsComplete",
         `Bool raw_preview_payload_digests_complete );
       ( "rawPreviewPayloadDigestsMatchPayloads",
         `Bool raw_preview_payload_digests_match_payloads );
       ( "rawPreviewPayloadDigestSequence",
         payload_digest_sequence_json raw_preview_payload_digest_sequence );
       ( "rawEncoderPayloadDigestExpectedCount",
         `Int (List.length raw_encoder_payload_rows) );
       ( "rawEncoderPayloadDigestCount",
         `Int (List.length raw_encoder_payload_digest_sequence) );
       ( "rawEncoderPayloadDigestsComplete",
         `Bool raw_encoder_payload_digests_complete );
       ( "rawEncoderPayloadDigestsMatchPayloads",
         `Bool raw_encoder_payload_digests_match_payloads );
       ( "rawEncoderPayloadDigestSequence",
         payload_digest_sequence_json raw_encoder_payload_digest_sequence );
       ( "rawTextCandidatePayloadDigestExpectedCount",
         `Int (List.length raw_text_candidate_payload_rows) );
       ( "rawTextCandidatePayloadDigestCount",
         `Int (List.length raw_text_candidate_payload_digest_sequence) );
       ( "rawTextCandidatePayloadDigestsComplete",
         `Bool raw_text_candidate_payload_digests_complete );
       ( "rawTextCandidatePayloadDigestsMatchPayloads",
         `Bool raw_text_candidate_payload_digests_match_payloads );
       ( "rawTextCandidatePayloadDigestSequence",
         payload_digest_sequence_json
           raw_text_candidate_payload_digest_sequence );
       ( "rawArtifactPayloadDigestExpectedCount",
         `Int (List.length raw_artifact_payload_rows) );
       ( "rawArtifactPayloadDigestCount",
         `Int (List.length raw_artifact_payload_digest_sequence) );
       ( "rawArtifactPayloadDigestsComplete",
         `Bool raw_artifact_payload_digests_complete );
       ( "rawArtifactPayloadDigestsMatchPayloads",
         `Bool raw_artifact_payload_digests_match_payloads );
       ( "rawArtifactPayloadDigestSequence",
         payload_digest_sequence_json raw_artifact_payload_digest_sequence );
       ( "directPayloadDigestsComplete",
         `Bool direct_payload_digests_complete );
       ("directPayloadDigestsMatch", `Bool direct_payload_digests_match);
       ( "directPayloadDigestsMatchPayloads",
         `Bool direct_payload_digests_match_payloads );
       ("directPayloadDigestIntegrity", `Bool direct_payload_digest_integrity);
       ( "rawPreviewSourceInstructionRefExpectedCount",
         `Int (List.length raw_preview_payload_rows) );
       ( "rawPreviewSourceInstructionRefCount",
         `Int (List.length raw_preview_source_instruction_ref_sequence) );
       ( "rawPreviewSourceInstructionRefsComplete",
         `Bool raw_preview_source_instruction_refs_complete );
       ( "rawPreviewSourceInstructionRefSequence",
         source_instruction_ref_sequence_json
           raw_preview_source_instruction_ref_sequence );
       ( "rawEncoderSourceInstructionRefExpectedCount",
         `Int (List.length raw_encoder_payload_rows) );
       ( "rawEncoderSourceInstructionRefCount",
         `Int (List.length raw_encoder_source_instruction_ref_sequence) );
       ( "rawEncoderSourceInstructionRefsComplete",
         `Bool raw_encoder_source_instruction_refs_complete );
       ( "rawEncoderSourceInstructionRefSequence",
         source_instruction_ref_sequence_json
           raw_encoder_source_instruction_ref_sequence );
       ( "rawTextCandidateSourceInstructionRefExpectedCount",
         `Int (List.length raw_text_candidate_payload_rows) );
       ( "rawTextCandidateSourceInstructionRefCount",
         `Int
           (List.length raw_text_candidate_source_instruction_ref_sequence) );
       ( "rawTextCandidateSourceInstructionRefsComplete",
         `Bool raw_text_candidate_source_instruction_refs_complete );
       ( "rawTextCandidateSourceInstructionRefSequence",
         source_instruction_ref_sequence_json
           raw_text_candidate_source_instruction_ref_sequence );
       ( "rawArtifactSourceInstructionRefExpectedCount",
         `Int (List.length raw_artifact_payload_rows) );
       ( "rawArtifactSourceInstructionRefCount",
         `Int (List.length raw_artifact_source_instruction_ref_sequence) );
       ( "rawArtifactSourceInstructionRefsComplete",
         `Bool raw_artifact_source_instruction_refs_complete );
       ( "rawArtifactSourceInstructionRefSequence",
         source_instruction_ref_sequence_json
           raw_artifact_source_instruction_ref_sequence );
       ( "directSourceInstructionRefsComplete",
         `Bool direct_source_instruction_refs_complete );
       ( "directSourceInstructionRefsMatch",
         `Bool direct_source_instruction_refs_match );
       ( "wireProgramSourceInstructionRefExpectedCount",
         `Int (List.length wire_program_instruction_rows) );
       ( "wireProgramSourceInstructionRefCount",
         `Int (List.length wire_program_source_instruction_ref_sequence) );
       ( "wireProgramSourceInstructionRefsComplete",
         `Bool wire_program_source_instruction_refs_complete );
       ( "wireProgramSourceInstructionRefSequence",
         source_instruction_ref_sequence_json
           wire_program_source_instruction_ref_sequence );
       ( "directSourceInstructionRefsMatchWireProgram",
         `Bool direct_source_instruction_refs_match_wire_program );
       ( "directSourceInstructionRefIntegrity",
         `Bool direct_source_instruction_ref_integrity );
       ("comparisonState", `String comparison_state);
       ("directPlan", readiness_json circuit);
       ("managedReference", managed_reference);
     ]
    @ opt_json_field "directDraft" draft
    @ opt_json_field "directBoundary" boundary
    @ opt_json_field "directWireProgram" wire_program
    @ opt_json_field "directEncoderInput" encoder_input
    @ opt_json_field "directRawPreview" raw_preview
    @ opt_json_field "directRawEncoder" raw_encoder
    @ opt_json_field "directRawTextCandidate" raw_text_candidate
    @ opt_json_field "directRawArtifact" raw_artifact
    @ opt_json_field "directRawPreviewSidecar" raw_preview_sidecar
    @ opt_json_field "directRawPreviewMapSidecar" raw_preview_map_sidecar
    @ opt_json_field "directRawPreviewProgramSidecar" raw_preview_program_sidecar
    @ opt_json_field "directRawEncoderSidecar" raw_encoder_sidecar
    @ opt_json_field "directRawTextCandidateSidecar"
        raw_text_candidate_sidecar
    @ opt_json_field "directRawTextCandidateMapSidecar"
        raw_text_candidate_map_sidecar
    @ opt_json_field "directRawArtifactSidecar" raw_artifact_sidecar
    @ opt_json_field "directRawArtifactMapSidecar"
        raw_artifact_map_sidecar)

let skipped_circuit_json ~proof_circuits ~boundary_lookup ~draft_skipped_lookup
    ~wire_skipped_lookup ~encoder_skipped_lookup ~raw_preview_skipped_lookup
    ~raw_encoder_skipped_lookup ~raw_text_candidate_skipped_lookup
    ~raw_artifact_skipped_lookup skipped =
  let compact_name =
    Option.value (assoc_string "compactName" skipped) ~default:"<unknown>"
  in
  let required_for_proof =
    List.exists (String.equal compact_name) proof_circuits
  in
  let boundary = find_lookup boundary_lookup compact_name in
  let runtime_reference_kind = runtime_reference_kind_for_boundary boundary in
  let blocked_plan = assoc "blockedPlan" skipped in
  let skipped_draft = find_lookup draft_skipped_lookup compact_name in
  let skipped_wire = find_lookup wire_skipped_lookup compact_name in
  let skipped_encoder = find_lookup encoder_skipped_lookup compact_name in
  let skipped_raw_preview =
    find_lookup raw_preview_skipped_lookup compact_name
  in
  let skipped_raw_encoder =
    find_lookup raw_encoder_skipped_lookup compact_name
  in
  let skipped_raw_text_candidate =
    find_lookup raw_text_candidate_skipped_lookup compact_name
  in
  let skipped_raw_artifact =
    find_lookup raw_artifact_skipped_lookup compact_name
  in
  let blocked_draft =
    match skipped_draft with
    | None -> None
    | Some draft -> assoc "blockedDraft" draft
  in
  let blocked_wire_program =
    match skipped_wire with
    | None -> None
    | Some wire -> assoc "blockedWireProgram" wire
  in
  let blocked_encoder_input =
    match skipped_encoder with
    | None -> None
    | Some encoder -> assoc "blockedEncoderInput" encoder
  in
  let blocked_raw_preview =
    match skipped_raw_preview with
    | None -> None
    | Some preview -> assoc "blockedRawPreview" preview
  in
  let blocked_raw_encoder =
    match skipped_raw_encoder with
    | None -> None
    | Some encoder -> assoc "blockedRawEncoder" encoder
  in
  let blocked_raw_text_candidate =
    match skipped_raw_text_candidate with
    | None -> None
    | Some candidate -> assoc "blockedRawTextCandidate" candidate
  in
  let blocked_raw_artifact =
    match skipped_raw_artifact with
    | None -> None
    | Some artifact -> assoc "blockedDirectRawArtifact" artifact
  in
  let raw_artifact_public_input_boundary_count =
    raw_artifact_public_input_boundary_count blocked_raw_artifact
  in
  let raw_artifact_ledger_read_boundary_count =
    raw_artifact_ledger_read_boundary_count blocked_raw_artifact
  in
  let raw_artifact_ledger_write_boundary_count =
    raw_artifact_ledger_write_boundary_count blocked_raw_artifact
  in
  let raw_artifact_witness_callback_count =
    raw_artifact_witness_callback_count blocked_raw_artifact
  in
  let raw_artifact_witness_callback_argument_wire_count =
    raw_artifact_witness_callback_argument_wire_count blocked_raw_artifact
  in
  let raw_artifact_witness_callback_return_wire_count =
    raw_artifact_witness_callback_return_wire_count blocked_raw_artifact
  in
  let raw_artifact_witness_storage_wire_count =
    raw_artifact_witness_storage_wire_count blocked_raw_artifact
  in
  let raw_artifact_local_proof_entry_argument_count =
    raw_artifact_local_proof_entry_argument_count blocked_raw_artifact
  in
  let raw_artifact_local_proof_ledger_snapshot_count =
    raw_artifact_local_proof_ledger_snapshot_count blocked_raw_artifact
  in
  let raw_artifact_local_proof_witness_return_count =
    raw_artifact_local_proof_witness_return_count blocked_raw_artifact
  in
  let raw_artifact_local_proof_ledger_write_count =
    raw_artifact_local_proof_ledger_write_count blocked_raw_artifact
  in
  let raw_artifact_local_proof_return_value_present =
    raw_artifact_local_proof_return_value_present blocked_raw_artifact
  in
  let raw_artifact_return_boundary_present =
    raw_artifact_return_boundary_present blocked_raw_artifact
  in
  let source_name = Option.value (assoc "sourceName" skipped) ~default:`Null in
  let comparison_state = "skipped-ineligible" in
  let comparison_result = "skipped-ineligible" in
  let comparison_kind = "skipped-ineligible" in
  let direct_artifact_kind = "none" in
  let managed_reference_kind =
    if required_for_proof then "proof-zkir" else runtime_reference_kind
  in
  let reasons = assoc_list "reasons" skipped in
  let machine_diagnostics =
    comparison_machine_diagnostics ~compact_name ~source_name ~comparison_state
      ~comparison_result ~comparison_kind ~direct_artifact_kind
      ~managed_reference_kind ~required_for_proof ~direct_digest:None
      ~managed_digest:None ~extra_location_fields:[ ("reasons", `List reasons) ]
      ()
  in
  `Assoc
    ([
       ("sourceName", source_name);
       ("compactName", `String compact_name);
       ("eligible", `Bool false);
       ("comparisonKind", `String comparison_kind);
       ("directArtifactKind", `String direct_artifact_kind);
       ("managedReferenceKind", `String managed_reference_kind);
       ("requiredForProof", `Bool required_for_proof);
       ("byteComparisonAvailable", `Bool false);
       ("runtimeComparisonAvailable", `Bool false);
       ("managedTextZkirDigestForComparison", `Null);
       ("directRawArtifactDigestForComparison", `Null);
       ("directRawArtifactMatchesManagedTextZkir", `Null);
       ("comparisonResult", `String comparison_result);
       ("machineDiagnostics", `List machine_diagnostics);
       ("machineDiagnosticCount", `Int (List.length machine_diagnostics));
       ("draftReady", `Bool false);
       ("comparisonState", `String comparison_state);
       ("reasons", `List reasons);
       ("blockedPlanAvailable", `Bool (blocked_plan <> None));
       ("blockedDraftAvailable", `Bool (blocked_draft <> None));
       ("blockedWireProgramAvailable", `Bool (blocked_wire_program <> None));
       ("blockedEncoderInputAvailable", `Bool (blocked_encoder_input <> None));
       ("blockedRawPreviewAvailable", `Bool (blocked_raw_preview <> None));
       ("blockedRawEncoderAvailable", `Bool (blocked_raw_encoder <> None));
       ( "blockedRawTextCandidateAvailable",
         `Bool (blocked_raw_text_candidate <> None) );
       ( "blockedDirectRawArtifactAvailable",
         `Bool (blocked_raw_artifact <> None) );
       ( "rawArtifactProofRequired",
         raw_artifact_field "proofRequired" blocked_raw_artifact );
       ( "rawArtifactProofSurface",
         raw_artifact_field "proofSurface" blocked_raw_artifact );
       ( "rawArtifactProofArtifactPolicy",
         raw_artifact_field "proofArtifactPolicy" blocked_raw_artifact );
       ( "rawArtifactPublicInputBoundaryCount",
         `Int raw_artifact_public_input_boundary_count );
       ( "rawArtifactLedgerReadBoundaryCount",
         `Int raw_artifact_ledger_read_boundary_count );
       ( "rawArtifactLedgerWriteBoundaryCount",
         `Int raw_artifact_ledger_write_boundary_count );
       ( "rawArtifactWitnessCallbackCount",
         `Int raw_artifact_witness_callback_count );
       ( "rawArtifactWitnessCallbackArgumentWireCount",
         `Int raw_artifact_witness_callback_argument_wire_count );
       ( "rawArtifactWitnessCallbackReturnWireCount",
         `Int raw_artifact_witness_callback_return_wire_count );
       ( "rawArtifactWitnessStorageWireCount",
         `Int raw_artifact_witness_storage_wire_count );
       ( "rawArtifactLocalProofEntryArgumentCount",
         `Int raw_artifact_local_proof_entry_argument_count );
       ( "rawArtifactLocalProofLedgerSnapshotCount",
         `Int raw_artifact_local_proof_ledger_snapshot_count );
       ( "rawArtifactLocalProofWitnessReturnCount",
         `Int raw_artifact_local_proof_witness_return_count );
       ( "rawArtifactLocalProofLedgerWriteCount",
         `Int raw_artifact_local_proof_ledger_write_count );
       ( "rawArtifactLocalProofReturnValuePresent",
         `Bool raw_artifact_local_proof_return_value_present );
       ( "rawArtifactReturnBoundaryPresent",
         `Bool raw_artifact_return_boundary_present );
     ]
    @ opt_json_field "directPlan" (Option.map readiness_json blocked_plan)
    @ opt_json_field "directBoundary" boundary
    @ opt_json_field "directDraft" blocked_draft
    @ opt_json_field "directWireProgram" blocked_wire_program
    @ opt_json_field "directEncoderInput" blocked_encoder_input
    @ opt_json_field "directRawPreview" blocked_raw_preview
    @ opt_json_field "directRawEncoder" blocked_raw_encoder
    @ opt_json_field "directRawTextCandidate" blocked_raw_text_candidate
    @ opt_json_field "directRawArtifact" blocked_raw_artifact)

let top_status circuit_rows eligible_names =
  let states =
    circuit_rows
    |> List.filter_map (function
         | `Assoc fields -> (
             match List.assoc_opt "comparisonState" fields with
             | Some (`String state) -> Some state
         | _ -> None)
         | _ -> None)
  in
  (* DEF-E-22: the top-level status used to derive only from
     comparisonState (pipeline position), so a circuit whose byte
     comparison had already run and FAILED still left the summary at
     ready-for-byte-comparison. A recorded byte mismatch is a verdict and
     takes precedence over any pipeline position. *)
  let has_byte_mismatch =
    circuit_rows
    |> List.exists (fun row ->
           match row with
           | `Assoc fields -> (
               match List.assoc_opt "comparisonResult" fields with
               | Some (`String "byte-mismatch") -> true
               | _ -> false)
           | _ -> false)
  in
  let first_matching_state candidates =
    List.find_opt
      (fun status -> List.exists (String.equal status) states)
      candidates
  in
  if eligible_names = [] then "no-direct-eligible-circuits"
  else if has_byte_mismatch then "byte-mismatch-present"
  else if List.exists (String.equal "ready-for-byte-comparison") states then
    "ready-for-byte-comparison"
  else if List.exists (String.equal "ready-for-runtime-comparison") states then
    "ready-for-runtime-comparison"
  else if List.exists (String.equal "blocked-by-draft-readiness") states then
    "blocked-by-draft-readiness"
  else
    match first_matching_state wire_validation_blocked_statuses with
    | Some status -> status
    | None ->
        if
          List.exists (String.equal "blocked-by-raw-preview-readiness") states
        then "blocked-by-raw-preview-readiness"
        else if
          List.exists (String.equal "blocked-by-raw-encoder-readiness") states
        then "blocked-by-raw-encoder-readiness"
        else if
          List.exists
            (String.equal "blocked-by-raw-text-candidate-readiness")
            states
        then "blocked-by-raw-text-candidate-readiness"
        else if
          List.exists
            (String.equal "blocked-by-direct-raw-artifact-readiness")
            states
        then "blocked-by-direct-raw-artifact-readiness"
        else if
          List.exists (String.equal "blocked-by-direct-sidecar-integrity") states
        then "blocked-by-direct-sidecar-integrity"
        else if
          List.exists
            (String.equal "blocked-by-direct-payload-digest-integrity")
            states
        then "blocked-by-direct-payload-digest-integrity"
        else if
          List.exists
            (String.equal "blocked-by-direct-source-instruction-ref-integrity")
            states
        then "blocked-by-direct-source-instruction-ref-integrity"
        else if
          List.exists (String.equal "waiting-for-managed-zkir-reference") states
        then "waiting-for-managed-zkir-reference"
        else "waiting-for-managed-runtime-reference"

let row_bool_field name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with Some (`Bool value) -> value | _ -> false)
  | _ -> false

let row_string_field name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with Some (`String value) -> Some value | _ -> None)
  | _ -> None

let row_int_field name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with Some (`Int value) -> value | _ -> 0)
  | _ -> 0

let row_list_field name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with Some (`List values) -> values | _ -> [])
  | _ -> []

let count_rows pred rows =
  rows |> List.fold_left (fun count row -> if pred row then count + 1 else count) 0

let sum_row_int name rows =
  List.fold_left (fun sum row -> sum + row_int_field name row) 0 rows

let concat_row_lists name rows = rows |> List.concat_map (row_list_field name)

let comparison_summary_json circuit_rows =
  let result_is expected row =
    match row_string_field "comparisonResult" row with
    | Some actual -> String.equal actual expected
    | None -> false
  in
  `Assoc
    [
      ("circuitCount", `Int (List.length circuit_rows));
      ( "eligibleCircuitCount",
        `Int (count_rows (row_bool_field "eligible") circuit_rows) );
      ( "skippedCircuitCount",
        `Int
          (count_rows
             (fun row -> result_is "skipped-ineligible" row)
             circuit_rows) );
      ( "byteComparisonAvailableCount",
        `Int
          (count_rows
             (row_bool_field "byteComparisonAvailable")
             circuit_rows) );
      ( "byteComparisonMatchCount",
        `Int (count_rows (result_is "byte-match") circuit_rows) );
      ( "byteComparisonMismatchCount",
        `Int (count_rows (result_is "byte-mismatch") circuit_rows) );
      ( "releaseEligibleByteComparisonAvailableCount",
        `Int
          (count_rows
             (fun row ->
               row_bool_field "byteComparisonAvailable" row
               && row_bool_field "managedReferenceReleaseEligible" row)
             circuit_rows) );
      ( "releaseEligibleByteComparisonMatchCount",
        `Int
          (count_rows
             (row_bool_field "releaseComparisonEligible")
             circuit_rows) );
      ( "releaseIneligibleByteComparisonMatchCount",
        `Int
          (count_rows
             (fun row ->
               result_is "byte-match" row
               && not (row_bool_field "releaseComparisonEligible" row))
             circuit_rows) );
      ( "controlledReferenceByteMatchCount",
        `Int
          (count_rows
             (fun row ->
               result_is "byte-match" row
               && row_string_field "managedReferenceProvenance" row
                  = Some "controlled-test-reference")
             circuit_rows) );
      ( "compactManagedReferenceByteMatchCount",
        `Int
          (count_rows
             (fun row ->
               result_is "byte-match" row
               && row_string_field "managedReferenceProvenance" row
                  = Some "compact-managed-toolchain-output")
             circuit_rows) );
      ( "officialDirectReferenceByteMatchCount",
        `Int
          (count_rows
             (fun row ->
               result_is "byte-match" row
               && row_string_field "managedReferenceProvenance" row
                  = Some "official-direct-promoted-output")
             circuit_rows) );
      ( "runtimeComparisonAvailableCount",
        `Int
          (count_rows
             (row_bool_field "runtimeComparisonAvailable")
             circuit_rows) );
      ( "runtimeReferenceReadyCount",
        `Int
          (count_rows
             (result_is "runtime-reference-ready")
             circuit_rows) );
      ("machineDiagnosticCount", `Int (sum_row_int "machineDiagnosticCount" circuit_rows));
      ( "directPayloadDigestCompleteCount",
        `Int
          (count_rows
             (row_bool_field "directPayloadDigestsComplete")
             circuit_rows) );
      ( "directPayloadDigestMatchCount",
        `Int
          (count_rows
             (row_bool_field "directPayloadDigestsMatch")
             circuit_rows) );
      ( "rawPreviewPayloadDigestPayloadMatchCount",
        `Int
          (count_rows
             (row_bool_field "rawPreviewPayloadDigestsMatchPayloads")
             circuit_rows) );
      ( "rawEncoderPayloadDigestPayloadMatchCount",
        `Int
          (count_rows
             (row_bool_field "rawEncoderPayloadDigestsMatchPayloads")
             circuit_rows) );
      ( "rawTextCandidatePayloadDigestPayloadMatchCount",
        `Int
          (count_rows
             (row_bool_field "rawTextCandidatePayloadDigestsMatchPayloads")
             circuit_rows) );
      ( "rawArtifactPayloadDigestPayloadMatchCount",
        `Int
          (count_rows
             (row_bool_field "rawArtifactPayloadDigestsMatchPayloads")
             circuit_rows) );
      ( "directPayloadDigestPayloadMatchCount",
        `Int
          (count_rows
             (row_bool_field "directPayloadDigestsMatchPayloads")
             circuit_rows) );
      ( "directPayloadDigestIntegrityCount",
        `Int
          (count_rows
             (row_bool_field "directPayloadDigestIntegrity")
             circuit_rows) );
      ( "directSourceInstructionRefCompleteCount",
        `Int
          (count_rows
             (row_bool_field "directSourceInstructionRefsComplete")
             circuit_rows) );
      ( "directSourceInstructionRefMatchCount",
        `Int
          (count_rows
             (row_bool_field "directSourceInstructionRefsMatch")
             circuit_rows) );
      ( "wireProgramSourceInstructionRefCompleteCount",
        `Int
          (count_rows
             (row_bool_field "wireProgramSourceInstructionRefsComplete")
             circuit_rows) );
      ( "directSourceInstructionRefWireMatchCount",
        `Int
          (count_rows
             (row_bool_field "directSourceInstructionRefsMatchWireProgram")
             circuit_rows) );
      ( "directSourceInstructionRefIntegrityCount",
        `Int
          (count_rows
             (row_bool_field "directSourceInstructionRefIntegrity")
             circuit_rows) );
      ( "rawArtifactPublicInputBoundaryCount",
        `Int (sum_row_int "rawArtifactPublicInputBoundaryCount" circuit_rows) );
      ( "rawArtifactLedgerReadBoundaryCount",
        `Int (sum_row_int "rawArtifactLedgerReadBoundaryCount" circuit_rows) );
      ( "rawArtifactLedgerWriteBoundaryCount",
        `Int (sum_row_int "rawArtifactLedgerWriteBoundaryCount" circuit_rows) );
      ( "rawArtifactWitnessCallbackCount",
        `Int (sum_row_int "rawArtifactWitnessCallbackCount" circuit_rows) );
      ( "rawArtifactWitnessCallbackArgumentWireCount",
        `Int
          (sum_row_int
             "rawArtifactWitnessCallbackArgumentWireCount"
             circuit_rows) );
      ( "rawArtifactWitnessCallbackReturnWireCount",
        `Int
          (sum_row_int
             "rawArtifactWitnessCallbackReturnWireCount"
             circuit_rows) );
      ( "rawArtifactWitnessStorageWireCount",
        `Int (sum_row_int "rawArtifactWitnessStorageWireCount" circuit_rows) );
      ( "rawArtifactLocalProofEntryArgumentCount",
        `Int
          (sum_row_int
             "rawArtifactLocalProofEntryArgumentCount"
             circuit_rows) );
      ( "rawArtifactLocalProofLedgerSnapshotCount",
        `Int
          (sum_row_int
             "rawArtifactLocalProofLedgerSnapshotCount"
             circuit_rows) );
      ( "rawArtifactLocalProofWitnessReturnCount",
        `Int
          (sum_row_int
             "rawArtifactLocalProofWitnessReturnCount"
             circuit_rows) );
      ( "rawArtifactLocalProofLedgerWriteCount",
        `Int
          (sum_row_int
             "rawArtifactLocalProofLedgerWriteCount"
             circuit_rows) );
      ( "rawArtifactLocalProofReturnValuePresentCount",
        `Int
          (count_rows
             (row_bool_field "rawArtifactLocalProofReturnValuePresent")
             circuit_rows) );
      ( "rawArtifactReturnBoundaryPresentCount",
        `Int
          (count_rows
             (row_bool_field "rawArtifactReturnBoundaryPresent")
             circuit_rows) );
    ]

let to_yojson_from_artifacts ?managed_reference_root ~source_plan
    ~source_boundary ~source_draft ~output_dir ~source_wire_program
    ~source_encoder_input ~source_raw_preview ~source_raw_encoder
    ~source_raw_text_candidate ~source_raw_artifact ~toolchain_manifest
    ~proof_circuits ~plan ~boundary ~draft ~wire_program ~encoder_input
    ~raw_preview ~raw_preview_map_files
    ~raw_preview_program_files ~raw_encoder ~raw_encoder_files
    ~raw_text_candidate ~raw_text_candidate_map_files ~raw_artifact
    ~raw_artifact_files ~raw_artifact_map_files () =
  let managed_reference_root =
    Option.value managed_reference_root ~default:output_dir
  in
  let managed_reference_provenance =
    managed_reference_provenance ~output_dir ~managed_reference_root
      toolchain_manifest
  in
  let raw_preview_map_digest_lookup =
    raw_preview_map_files |> build_file_digest_lookup
  in
  let raw_preview_program_digest_lookup =
    raw_preview_program_files |> build_file_digest_lookup
  in
  let raw_encoder_digest_lookup =
    raw_encoder_files |> build_file_digest_lookup
  in
  let raw_text_candidate_map_digest_lookup =
    raw_text_candidate_map_files |> build_file_digest_lookup
  in
  let raw_artifact_digest_lookup =
    raw_artifact_files |> build_file_digest_lookup
  in
  let raw_artifact_map_digest_lookup =
    raw_artifact_map_files |> build_file_digest_lookup
  in
  let draft_lookup = build_lookup (assoc_list "circuits" draft) in
  let boundary_lookup = build_lookup (assoc_list "circuits" boundary) in
  let wire_program_lookup =
    build_lookup (assoc_list "circuits" wire_program)
  in
  let wire_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" wire_program)
  in
  let encoder_input_lookup =
    build_lookup (assoc_list "circuits" encoder_input)
  in
  let encoder_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" encoder_input)
  in
  let raw_preview_lookup =
    build_lookup (assoc_list "circuits" raw_preview)
  in
  let raw_preview_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" raw_preview)
  in
  let raw_encoder_lookup =
    build_lookup (assoc_list "circuits" raw_encoder)
  in
  let raw_encoder_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" raw_encoder)
  in
  let raw_text_candidate_lookup =
    build_lookup (assoc_list "circuits" raw_text_candidate)
  in
  let raw_text_candidate_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" raw_text_candidate)
  in
  let raw_artifact_lookup =
    build_lookup (assoc_list "circuits" raw_artifact)
  in
  let raw_artifact_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" raw_artifact)
  in
  let draft_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" draft)
  in
  let eligible_circuits = assoc_list "circuits" plan in
  let skipped_circuits = assoc_list "skippedCircuits" plan in
  let eligible_names = assoc_string_list "eligibleCircuits" plan in
  let circuit_rows =
    List.map
      (eligible_circuit_json ~output_dir ~managed_reference_root
         ~managed_reference_provenance ~proof_circuits ~source_wire_program
         ~draft_lookup ~boundary_lookup ~wire_program_lookup
         ~encoder_input_lookup ~raw_preview_lookup ~raw_encoder_lookup
         ~raw_text_candidate_lookup
         ~raw_preview_map_digest_lookup
         ~raw_preview_program_digest_lookup ~raw_encoder_digest_lookup
         ~raw_text_candidate_map_digest_lookup ~raw_artifact_lookup
         ~raw_artifact_digest_lookup ~raw_artifact_map_digest_lookup)
      eligible_circuits
    @ List.map
        (skipped_circuit_json ~proof_circuits ~boundary_lookup
           ~draft_skipped_lookup
           ~wire_skipped_lookup ~encoder_skipped_lookup
           ~raw_preview_skipped_lookup ~raw_encoder_skipped_lookup
           ~raw_text_candidate_skipped_lookup ~raw_artifact_skipped_lookup)
        skipped_circuits
  in
  let machine_diagnostics = concat_row_lists "machineDiagnostics" circuit_rows in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-comparison");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (top_status circuit_rows eligible_names));
      ("rawZkirEmitted", `Bool false);
      ("contract", Option.value (assoc "contract" plan) ~default:`Null);
      ("planArtifact", `String source_plan);
      ("boundaryArtifact", `String source_boundary);
      ("draftArtifact", `String source_draft);
      ("wireProgramArtifact", `String source_wire_program);
      ("encoderInputArtifact", `String source_encoder_input);
      ("rawPreviewArtifact", `String source_raw_preview);
      ("rawEncoderArtifact", `String source_raw_encoder);
      ("rawTextCandidateArtifact", `String source_raw_text_candidate);
      ("rawArtifactArtifact", `String source_raw_artifact);
      ( "rawPreviewFiles",
        Option.value (assoc "rawPreviewFiles" raw_preview) ~default:(`List [])
      );
      ( "rawPreviewMapFiles",
        Option.value (assoc "rawPreviewMapFiles" raw_preview)
          ~default:(`List []) );
      ( "rawPreviewProgramFiles",
        Option.value (assoc "rawPreviewProgramFiles" raw_preview)
          ~default:(`List []) );
      ( "rawEncoderFiles",
        Option.value (assoc "rawEncoderFiles" raw_encoder) ~default:(`List [])
      );
      ( "rawTextCandidateFiles",
        Option.value
          (assoc "rawTextCandidateFiles" raw_text_candidate)
          ~default:(`List []) );
      ( "rawTextCandidateMapFiles",
        Option.value
          (assoc "rawTextCandidateMapFiles" raw_text_candidate)
          ~default:(`List []) );
      ( "rawArtifactFiles",
        Option.value (assoc "directRawArtifactFiles" raw_artifact)
          ~default:(`List []) );
      ( "rawArtifactMapFiles",
        Option.value (assoc "directRawArtifactMapFiles" raw_artifact)
          ~default:(`List []) );
      ("managedBackend", `String "compact-managed-zkir");
      ("managedReferenceRoot", `String managed_reference_root);
      ( "managedReferenceProvenance",
        `String managed_reference_provenance.provenance );
      ( "managedReferenceTrustStatus",
        `String managed_reference_provenance.trust_status );
      ( "managedReferenceReleaseEligible",
        `Bool managed_reference_provenance.release_eligible );
      ( "managedReferenceProvenanceEvidence",
        managed_reference_provenance_json managed_reference_provenance );
      ("eligibleCircuits", string_list_json eligible_names);
      ("skippedCircuits", `List skipped_circuits);
      ("proofCircuits", string_list_json proof_circuits);
      ("comparisonSummary", comparison_summary_json circuit_rows);
      ("machineDiagnostics", `List machine_diagnostics);
      ("machineDiagnosticCount", `Int (List.length machine_diagnostics));
      ( "referenceArtifactPolicy",
        `String
          "Proof circuits compare against Compact-managed .zkir/.bzkir references. Pure direct-eligible circuits compare against generated Compact runtime artifacts under compiler/ and contract/; they do not require per-circuit .zkir/.bzkir proof artifacts." );
      ("toolchain", toolchain_manifest);
      ("circuits", `List circuit_rows);
    ]

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_boundary = "contract.direct-zkir-boundary.json")
    ?(source_draft = "contract.direct-zkir-draft.json") ~output_dir
    ?managed_reference_root
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_raw_preview = "contract.direct-zkir-raw-preview.json")
    ?(source_raw_encoder = "contract.direct-zkir-raw-encoder.json")
    ?(source_raw_text_candidate = "contract.direct-zkir-raw-text.json")
    ?(source_raw_artifact = "contract.direct-zkir-raw-artifact.json")
    ?(sidecar_status_mode = `Filesystem)
    ~toolchain_manifest ~proof_circuits ir =
  let managed_reference_root =
    Option.value managed_reference_root ~default:output_dir
  in
  let plan = Direct_zkir_plan.to_yojson ir in
  let boundary = Direct_zkir_boundary.to_yojson ~source_plan ir in
  let draft = Direct_zkir_draft.to_yojson ~source_plan ir in
  let wire_program =
    Direct_zkir_wire_program.to_yojson ~source_plan ~source_draft
      ~source_wire_program ir
  in
  let encoder_input =
    Direct_zkir_encoder_input.to_yojson ~source_plan ~source_draft
      ~source_wire_program ir
  in
  let raw_preview =
    Direct_zkir_raw_preview.to_yojson ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ir
  in
  let raw_preview_files =
    Direct_zkir_raw_preview.preview_files ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ir
  in
  let raw_preview_map_files =
    Direct_zkir_raw_preview.preview_map_files ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ir
  in
  let raw_preview_program_files =
    Direct_zkir_raw_preview.preview_program_files ~source_plan
      ~source_draft ~source_wire_program ~source_encoder_input ir
  in
  let raw_preview_map_digest_lookup =
    raw_preview_map_files |> build_file_digest_lookup
  in
  let raw_preview_program_digest_lookup =
    raw_preview_program_files |> build_file_digest_lookup
  in
  let raw_encoder =
    Direct_zkir_raw_encoder.to_yojson ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview ir
  in
  let raw_encoder_files =
    Direct_zkir_raw_encoder.encoder_files ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview ir
  in
  let raw_encoder_digest_lookup =
    raw_encoder_files |> build_file_digest_lookup
  in
  let raw_text_candidate =
    Direct_zkir_raw_text.to_yojson ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      ~source_raw_encoder ir
  in
  let raw_text_candidate_files =
    Direct_zkir_raw_text.candidate_files ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      ~source_raw_encoder ir
  in
  let raw_text_candidate_map_files =
    Direct_zkir_raw_text.candidate_map_files ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      ~source_raw_encoder ir
  in
  let raw_text_candidate_map_digest_lookup =
    raw_text_candidate_map_files |> build_file_digest_lookup
  in
  let raw_artifact =
    Direct_zkir_raw_artifact.to_yojson ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      ~source_raw_encoder ~source_boundary
      ~source_raw_text:source_raw_text_candidate ir
  in
  let raw_artifact_files =
    Direct_zkir_raw_artifact.artifact_files ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      ~source_raw_encoder ~source_boundary
      ~source_raw_text:source_raw_text_candidate ir
  in
  let raw_artifact_map_files =
    Direct_zkir_raw_artifact.artifact_map_files ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      ~source_raw_encoder ~source_boundary
      ~source_raw_text:source_raw_text_candidate ir
  in
  let managed_reference_provenance =
    managed_reference_provenance ~output_dir ~managed_reference_root
      toolchain_manifest
  in
  let raw_artifact_digest_lookup =
    raw_artifact_files |> build_file_digest_lookup
  in
  let raw_artifact_map_digest_lookup =
    raw_artifact_map_files |> build_file_digest_lookup
  in
  let sidecar_content_lookup =
    match sidecar_status_mode with
    | `Filesystem -> None
    | `In_memory ->
        Some
          (build_file_content_lookup
             (raw_preview_files @ raw_preview_map_files
             @ raw_preview_program_files @ raw_encoder_files
             @ raw_text_candidate_files @ raw_text_candidate_map_files
             @ raw_artifact_files @ raw_artifact_map_files))
  in
  let draft_lookup = build_lookup (assoc_list "circuits" draft) in
  let boundary_lookup = build_lookup (assoc_list "circuits" boundary) in
  let wire_program_lookup =
    build_lookup (assoc_list "circuits" wire_program)
  in
  let wire_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" wire_program)
  in
  let encoder_input_lookup =
    build_lookup (assoc_list "circuits" encoder_input)
  in
  let encoder_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" encoder_input)
  in
  let raw_preview_lookup =
    build_lookup (assoc_list "circuits" raw_preview)
  in
  let raw_preview_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" raw_preview)
  in
  let raw_encoder_lookup =
    build_lookup (assoc_list "circuits" raw_encoder)
  in
  let raw_encoder_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" raw_encoder)
  in
  let raw_text_candidate_lookup =
    build_lookup (assoc_list "circuits" raw_text_candidate)
  in
  let raw_text_candidate_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" raw_text_candidate)
  in
  let raw_artifact_lookup =
    build_lookup (assoc_list "circuits" raw_artifact)
  in
  let raw_artifact_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" raw_artifact)
  in
  let draft_skipped_lookup =
    build_lookup (assoc_list "skippedCircuits" draft)
  in
  let eligible_circuits = assoc_list "circuits" plan in
  let skipped_circuits = assoc_list "skippedCircuits" plan in
  let eligible_names = assoc_string_list "eligibleCircuits" plan in
  let circuit_rows =
    List.map
      (eligible_circuit_json ~output_dir ~managed_reference_root
         ~managed_reference_provenance ~proof_circuits ~source_wire_program
         ~draft_lookup ~boundary_lookup ~wire_program_lookup
         ~encoder_input_lookup ~raw_preview_lookup ~raw_encoder_lookup
         ~raw_text_candidate_lookup
         ~raw_preview_map_digest_lookup
         ~raw_preview_program_digest_lookup ~raw_encoder_digest_lookup
         ~raw_text_candidate_map_digest_lookup ~raw_artifact_lookup
         ~raw_artifact_digest_lookup ~raw_artifact_map_digest_lookup
         ?sidecar_content_lookup)
      eligible_circuits
    @ List.map
        (skipped_circuit_json ~proof_circuits ~boundary_lookup
           ~draft_skipped_lookup
           ~wire_skipped_lookup ~encoder_skipped_lookup
           ~raw_preview_skipped_lookup ~raw_encoder_skipped_lookup
           ~raw_text_candidate_skipped_lookup ~raw_artifact_skipped_lookup)
        skipped_circuits
  in
  let machine_diagnostics = concat_row_lists "machineDiagnostics" circuit_rows in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-comparison");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (top_status circuit_rows eligible_names));
      ("rawZkirEmitted", `Bool false);
      ("contract", Option.value (assoc "contract" plan) ~default:`Null);
      ("planArtifact", `String source_plan);
      ("boundaryArtifact", `String source_boundary);
      ("draftArtifact", `String source_draft);
      ("wireProgramArtifact", `String source_wire_program);
      ("encoderInputArtifact", `String source_encoder_input);
      ("rawPreviewArtifact", `String source_raw_preview);
      ("rawEncoderArtifact", `String source_raw_encoder);
      ("rawTextCandidateArtifact", `String source_raw_text_candidate);
      ("rawArtifactArtifact", `String source_raw_artifact);
      ( "rawPreviewFiles",
        Option.value (assoc "rawPreviewFiles" raw_preview) ~default:(`List [])
      );
      ( "rawPreviewMapFiles",
        Option.value (assoc "rawPreviewMapFiles" raw_preview)
          ~default:(`List []) );
      ( "rawPreviewProgramFiles",
        Option.value (assoc "rawPreviewProgramFiles" raw_preview)
          ~default:(`List []) );
      ( "rawEncoderFiles",
        Option.value (assoc "rawEncoderFiles" raw_encoder) ~default:(`List [])
      );
      ( "rawTextCandidateFiles",
        Option.value
          (assoc "rawTextCandidateFiles" raw_text_candidate)
          ~default:(`List []) );
      ( "rawTextCandidateMapFiles",
        Option.value
          (assoc "rawTextCandidateMapFiles" raw_text_candidate)
          ~default:(`List []) );
      ( "rawArtifactFiles",
        Option.value (assoc "directRawArtifactFiles" raw_artifact)
          ~default:(`List []) );
      ( "rawArtifactMapFiles",
        Option.value (assoc "directRawArtifactMapFiles" raw_artifact)
          ~default:(`List []) );
      ("managedBackend", `String "compact-managed-zkir");
      ("managedReferenceRoot", `String managed_reference_root);
      ( "managedReferenceProvenance",
        `String managed_reference_provenance.provenance );
      ( "managedReferenceTrustStatus",
        `String managed_reference_provenance.trust_status );
      ( "managedReferenceReleaseEligible",
        `Bool managed_reference_provenance.release_eligible );
      ( "managedReferenceProvenanceEvidence",
        managed_reference_provenance_json managed_reference_provenance );
      ("eligibleCircuits", string_list_json eligible_names);
      ("skippedCircuits", `List skipped_circuits);
      ("proofCircuits", string_list_json proof_circuits);
      ("comparisonSummary", comparison_summary_json circuit_rows);
      ("machineDiagnostics", `List machine_diagnostics);
      ("machineDiagnosticCount", `Int (List.length machine_diagnostics));
      ( "referenceArtifactPolicy",
        `String
          "Proof circuits compare against Compact-managed .zkir/.bzkir references. Pure direct-eligible circuits compare against generated Compact runtime artifacts under compiler/ and contract/; they do not require per-circuit .zkir/.bzkir proof artifacts." );
      ("toolchain", toolchain_manifest);
      ("circuits", `List circuit_rows);
    ]

let render ?source_plan ?source_boundary ?source_draft ~output_dir
    ?managed_reference_root ~toolchain_manifest ?source_wire_program
    ?source_encoder_input ?source_raw_preview ?source_raw_encoder
    ?source_raw_text_candidate ?source_raw_artifact
    ?sidecar_status_mode
    ~proof_circuits ir =
  to_yojson ?source_plan ?source_boundary ?source_draft ?source_wire_program
    ?source_encoder_input ?source_raw_preview ?source_raw_encoder
    ?source_raw_text_candidate ?source_raw_artifact ?sidecar_status_mode
    ~output_dir ?managed_reference_root ~toolchain_manifest ~proof_circuits ir
  |> Midnight_ir.pp_json

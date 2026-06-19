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

let validation_bool name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with
      | Some (`Bool value) -> value
      | _ -> false)
  | _ -> false

let json_or_null = function Some value -> `String value | None -> `Null

let direct_raw_artifact_path compact_name =
  Printf.sprintf "direct-zkir/raw-artifact/%s.zkir.experimental" compact_name

let direct_raw_artifact_map_path compact_name =
  direct_raw_artifact_path compact_name ^ ".map.json"

let digest_json text =
  if text = "" then (`Null, `Null)
  else (`String (Digest.string text |> Digest.to_hex), `String "md5")

let raw_text_candidate_ready row =
  match assoc "rawTextCandidateValidation" row with
  | Some validation -> validation_bool "readyForRawTextCandidate" validation
  | None -> Option.value (assoc_bool "readyForRawTextCandidate" row) ~default:false

let raw_artifact_validation_json ~raw_text_candidate_ready ~candidate_digest
    ~artifact_digest ~text =
  let text_nonempty = text <> "" in
  let digest_matches_candidate =
    match (candidate_digest, artifact_digest) with
    | Some expected, Some actual -> String.equal expected actual
    | _ -> false
  in
  `Assoc
    [
      ( "readyForDirectRawArtifact",
        `Bool (raw_text_candidate_ready && text_nonempty && digest_matches_candidate)
      );
      ("inputRawTextCandidateReady", `Bool raw_text_candidate_ready);
      ("directRawArtifactNonEmpty", `Bool text_nonempty);
      ( "directRawArtifactMatchesCandidateDigest",
        `Bool digest_matches_candidate );
      ( "sourceCandidateDigestPresent",
        `Bool (candidate_digest <> None) );
    ]

let raw_artifact_row_json row =
  let raw_text_candidate_ready = raw_text_candidate_ready row in
  let compact_name = assoc_string "compactName" row in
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
  let validation =
    raw_artifact_validation_json ~raw_text_candidate_ready ~candidate_digest
      ~artifact_digest:artifact_digest_string ~text
  in
  let ready = validation_bool "readyForDirectRawArtifact" validation in
  `Assoc
    [
      ("sourceName", Option.value (assoc "sourceName" row) ~default:`Null);
      ("compactName", Option.value (assoc "compactName" row) ~default:`Null);
      ("returnType", Option.value (assoc "returnType" row) ~default:`Null);
      ("readyForDirectRawArtifact", `Bool ready);
      ( "directRawArtifactPath",
        match (ready, compact_name) with
        | true, Some name -> `String (direct_raw_artifact_path name)
        | _ -> `Null );
      ( "directRawArtifactMapPath",
        match (ready, compact_name) with
        | true, Some name -> `String (direct_raw_artifact_map_path name)
        | _ -> `Null );
      ("directRawArtifactValidation", validation);
      ( "directRawArtifactLineCount",
        Option.value (assoc "rawTextCandidateLineCount" row) ~default:(`Int 0)
      );
      ("directRawArtifactByteLength", `Int (String.length text));
      ("directRawArtifactDigest", if ready then artifact_digest else `Null);
      ("digestAlgorithm", if ready then digest_algorithm else `Null);
      ( "sourceRawTextCandidatePath",
        Option.value (assoc "rawTextCandidatePath" row) ~default:`Null );
      ( "sourceRawTextCandidateMapPath",
        Option.value (assoc "rawTextCandidateMapPath" row) ~default:`Null );
      ( "sourceRawTextCandidateDigest",
        json_or_null candidate_digest );
      ( "sourceRawTextCandidateValidation",
        Option.value (assoc "rawTextCandidateValidation" row) ~default:`Null );
      ("directRawArtifactText", if ready then `String text else `Null);
    ]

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
  else if ready_count = 0 then "blocked-by-raw-text-candidate-validation"
  else "partial-direct-raw-artifact-ready"

let validation_json rows =
  let ready_rows = List.filter raw_artifact_row_ready rows in
  `Assoc
    [
      ( "readyForDirectRawArtifact",
        `Bool (rows <> [] && List.length ready_rows = List.length rows) );
      ("validatedCircuitCount", `Int (List.length rows));
      ("directRawArtifactCircuitCount", `Int (List.length ready_rows));
      ("blockedCircuitCount", `Int (List.length rows - List.length ready_rows));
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

let raw_artifact_map_json ~source_raw_text contract row =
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
      ("sourceRawTextCandidate", `String source_raw_text);
      ( "sourceRawTextCandidatePath",
        Option.value (assoc "sourceRawTextCandidatePath" row) ~default:`Null );
      ( "sourceRawTextCandidateMapPath",
        Option.value (assoc "sourceRawTextCandidateMapPath" row) ~default:`Null );
      ( "sourceRawTextCandidateDigest",
        Option.value (assoc "sourceRawTextCandidateDigest" row) ~default:`Null );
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

let raw_artifact_map_file_rows ~source_raw_text contract rows =
  rows
  |> List.filter_map (fun row ->
         match
           ( raw_artifact_row_ready row,
             assoc_string "compactName" row,
             assoc_string "directRawArtifactMapPath" row )
         with
         | true, Some compact_name, Some path ->
             let content =
               raw_artifact_map_json ~source_raw_text contract row
               |> Midnight_ir.pp_json
             in
             Some (compact_name, path, content)
         | _ -> None)

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_raw_preview = "contract.direct-zkir-raw-preview.json")
    ?(source_raw_encoder = "contract.direct-zkir-raw-encoder.json")
    ?(source_raw_text = "contract.direct-zkir-raw-text.json") ir =
  let raw_text =
    Direct_zkir_raw_text.to_yojson ~source_plan ~source_draft
      ~source_wire_program ~source_encoder_input ~source_raw_preview
      ~source_raw_encoder ir
  in
  let contract =
    Option.value (assoc_string "contract" raw_text) ~default:"<unknown>"
  in
  let rows = assoc_list "circuits" raw_text |> List.map raw_artifact_row_json in
  let ready_names = ready_circuit_names rows in
  let artifact_files = raw_artifact_file_rows rows in
  let artifact_map_files =
    raw_artifact_map_file_rows ~source_raw_text contract rows
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-raw-artifact");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (status_of rows));
      ("artifactKind", `String "cabol-experimental-direct-zkir-raw-artifact");
      ("emitterScope", `String "pure-deterministic-circuit");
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
      ("sourceRawTextCandidate", `String source_raw_text);
      ("contract", Option.value (assoc "contract" raw_text) ~default:`Null);
      ( "eligibleCircuits",
        Option.value (assoc "eligibleCircuits" raw_text) ~default:(`List []) );
      ("directRawArtifactCircuits", string_list_json ready_names);
      ( "skippedCircuits",
        Option.value (assoc "skippedCircuits" raw_text) ~default:(`List []) );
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
    ?(source_raw_text = "contract.direct-zkir-raw-text.json") ir =
  let json =
    to_yojson ~source_plan ~source_draft ~source_wire_program
      ~source_encoder_input ~source_raw_preview ~source_raw_encoder
      ~source_raw_text ir
  in
  raw_artifact_file_rows (assoc_list "circuits" json)

let artifact_map_files ?(source_plan = "contract.direct-zkir-plan.json")
    ?(source_draft = "contract.direct-zkir-draft.json")
    ?(source_wire_program = "contract.direct-zkir-wire-program.json")
    ?(source_encoder_input = "contract.direct-zkir-encoder-input.json")
    ?(source_raw_preview = "contract.direct-zkir-raw-preview.json")
    ?(source_raw_encoder = "contract.direct-zkir-raw-encoder.json")
    ?(source_raw_text = "contract.direct-zkir-raw-text.json") ir =
  let json =
    to_yojson ~source_plan ~source_draft ~source_wire_program
      ~source_encoder_input ~source_raw_preview ~source_raw_encoder
      ~source_raw_text ir
  in
  let contract =
    Option.value (assoc_string "contract" json) ~default:"<unknown>"
  in
  raw_artifact_map_file_rows ~source_raw_text contract
    (assoc_list "circuits" json)

let render ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ?source_raw_preview ?source_raw_encoder
    ?source_raw_text ir =
  to_yojson ?source_plan ?source_draft ?source_wire_program
    ?source_encoder_input ?source_raw_preview ?source_raw_encoder
    ?source_raw_text ir
  |> Midnight_ir.pp_json

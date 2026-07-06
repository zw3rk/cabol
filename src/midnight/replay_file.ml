type artifact_kind =
  | Generated_invalid_profile
  | Proof_runner_wrapper
  | Proof_runner_raw
  | Direct_comparison_wrapper
  | Direct_comparison_raw
  | Unsupported

type file_result = {
  path : string;
  artifact_kind : artifact_kind;
  format : string option;
  status : string;
  exact_replay : bool;
  machine_diagnostic_count : int option;
  errors : string list;
}

type result = {
  input_path : string;
  files : file_result list;
  supported_count : int;
  valid_count : int;
  invalid_count : int;
  skipped_count : int;
}

let artifact_kind_to_string = function
  | Generated_invalid_profile -> "generated-invalid-profile"
  | Proof_runner_wrapper -> "proof-runner-wrapper"
  | Proof_runner_raw -> "proof-runner-raw"
  | Direct_comparison_wrapper -> "direct-comparison-wrapper"
  | Direct_comparison_raw -> "direct-comparison-raw"
  | Unsupported -> "unsupported"

let field name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let rec json_path json = function
  | [] -> Some json
  | name :: rest -> (
      match field name json with
      | None -> None
      | Some child -> json_path child rest)

let string_path json path =
  match json_path json path with Some (`String value) -> Some value | _ -> None

let int_path json path =
  match json_path json path with Some (`Int value) -> Some value | _ -> None

let bool_path json path =
  match json_path json path with Some (`Bool value) -> Some value | _ -> None

let list_path json path =
  match json_path json path with Some (`List values) -> Some values | _ -> None

let value_path json path = json_path json path

let add_error errors message = message :: errors

let require_string json path expected errors =
  match string_path json path with
  | Some actual when String.equal actual expected -> errors
  | Some actual ->
      add_error errors
        (Printf.sprintf "%s expected %S, got %S" (String.concat "." path)
           expected actual)
  | None ->
      add_error errors
        (Printf.sprintf "%s expected string %S" (String.concat "." path)
           expected)

let require_int json path expected errors =
  match int_path json path with
  | Some actual when actual = expected -> errors
  | Some actual ->
      add_error errors
        (Printf.sprintf "%s expected %d, got %d" (String.concat "." path)
           expected actual)
  | None ->
      add_error errors
        (Printf.sprintf "%s expected integer %d" (String.concat "." path)
           expected)

let require_bool json path expected errors =
  match bool_path json path with
  | Some actual when actual = expected -> errors
  | Some actual ->
      add_error errors
        (Printf.sprintf "%s expected %b, got %b" (String.concat "." path)
           expected actual)
  | None ->
      add_error errors
        (Printf.sprintf "%s expected boolean %b" (String.concat "." path)
           expected)

let require_bool_present json path errors =
  match bool_path json path with
  | Some _ -> errors
  | None ->
      add_error errors
        (Printf.sprintf "%s expected boolean" (String.concat "." path))

let require_string_present json path errors =
  match string_path json path with
  | Some _ -> errors
  | None ->
      add_error errors
        (Printf.sprintf "%s expected string" (String.concat "." path))

let require_string_one_of json path expected_values errors =
  match string_path json path with
  | Some actual when List.exists (String.equal actual) expected_values ->
      errors
  | Some actual ->
      add_error errors
        (Printf.sprintf "%s expected one of [%s], got %S"
           (String.concat "." path)
           (String.concat ", " (List.map (Printf.sprintf "%S") expected_values))
           actual)
  | None ->
      add_error errors
        (Printf.sprintf "%s expected one of [%s]"
           (String.concat "." path)
           (String.concat ", " (List.map (Printf.sprintf "%S") expected_values)))

let require_list json path errors =
  match list_path json path with
  | Some values -> (values, errors)
  | None ->
      ( [],
        add_error errors
          (Printf.sprintf "%s expected array" (String.concat "." path)) )

let require_present json path errors =
  match value_path json path with
  | Some `Null | None ->
      add_error errors
        (Printf.sprintf "%s expected value" (String.concat "." path))
  | Some _ -> errors

let require_machine_diagnostic_rows ~layer ~location_kind ~artifact json errors =
  let rows, errors = require_list json [ "machineDiagnostics" ] errors in
  let errors =
    match int_path json [ "machineDiagnosticCount" ] with
    | Some count when count = List.length rows -> errors
    | Some count ->
        add_error errors
          (Printf.sprintf "machineDiagnosticCount expected %d, got %d"
             (List.length rows) count)
    | None -> add_error errors "machineDiagnosticCount expected integer"
  in
  rows
  |> List.fold_left
       (fun errors row ->
         errors
         |> require_string row [ "target" ] "MIDNIGHT-ZKIR-V1"
         |> require_string row [ "backendMode" ] "official-direct-zkir"
         |> require_string row [ "layer" ] layer
         |> require_string row [ "locationKind" ] location_kind
         |> require_string row [ "location"; "kind" ] location_kind
         |> require_string row [ "location"; "artifact" ] artifact)
       errors

let require_machine_diagnostic_skeleton_rows rows errors =
  rows
  |> List.fold_left
       (fun errors row ->
         errors
         |> require_string_present row [ "phase" ]
         |> require_string_present row [ "layer" ]
         |> require_string_present row [ "code" ]
         |> require_string_present row [ "locationKind" ]
         |> require_string_present row [ "location"; "kind" ])
       errors

let rec private_values_redacted = function
  | `Assoc fields ->
      let private_payload =
        match List.assoc_opt "privatePayload" fields with
        | Some (`Bool value) -> value
        | _ -> false
      in
      let local_ok =
        if private_payload then
          match List.assoc_opt "bytesHex" fields with
          | Some `Null | None -> true
          | Some _ -> false
        else true
      in
      local_ok
      && List.for_all (fun (_name, value) -> private_values_redacted value) fields
  | `List values | `Tuple values -> List.for_all private_values_redacted values
  | `Variant (_tag, None) -> true
  | `Variant (_tag, Some value) -> private_values_redacted value
  | `Null | `Bool _ | `Int _ | `Intlit _ | `Float _ | `String _ -> true

let validate_generated_invalid json =
  let errors =
    []
    |> require_string json [ "format" ] "cabol-generated-invalid-profile-replay"
    |> require_int json [ "version" ] 1
    |> require_bool json [ "requiresRandomGenerator" ] false
    |> require_bool json [ "redaction"; "privatePayloadsRedacted" ] true
    |> require_present json [ "expectedFailure" ]
    |> require_present json [ "payload" ]
    |> require_present json [ "artifactDigests" ]
  in
  let rows, errors = require_list json [ "machineDiagnostics" ] errors in
  let errors =
    match
      int_path json
        [ "diagnosticRoundtrip"; "observedDiagnosticCount" ]
    with
    | Some count when count = List.length rows -> errors
    | Some count ->
        add_error errors
          (Printf.sprintf
             "diagnosticRoundtrip.observedDiagnosticCount expected %d, got %d"
             (List.length rows) count)
    | None ->
        add_error errors
          "diagnosticRoundtrip.observedDiagnosticCount expected integer"
  in
  let errors = require_machine_diagnostic_skeleton_rows rows errors in
  if private_values_redacted json then errors
  else add_error errors "private payload bytesHex was not redacted"

let validate_proof_runner_raw json =
  let errors =
    []
    |> require_string json [ "format" ]
         "cabol-official-proof-runner-replay-artifact"
    |> require_int json [ "version" ] 1
    |> require_string json [ "target" ] "MIDNIGHT-ZKIR-V1"
    |> require_string json [ "backendMode" ] "official-direct-zkir"
    |> require_string json [ "schemaContract"; "digestAlgorithm" ] "sha256"
    |> require_string json [ "schemaContract"; "stability" ]
         "stable-for-property-replay-v1"
    |> require_bool json [ "propertyReplay"; "requiresRandomGenerator" ] false
    |> require_bool json [ "propertyReplay"; "privatePayloadsRedacted" ] true
    |> require_string json [ "digestBinding"; "digestAlgorithm" ] "sha256"
  in
  let errors =
    match
      ( string_path json [ "status" ],
        string_path json [ "machineStatus"; "status" ],
        string_path json [ "propertyReplay"; "assertStatus" ] )
    with
    | Some status, Some machine_status, Some replay_status
      when String.equal status machine_status
           && String.equal status replay_status ->
        errors
    | _ ->
        add_error errors
          "status, machineStatus.status, and propertyReplay.assertStatus must match"
  in
  let errors =
    match
      ( string_path json [ "machineStatus"; "phase" ],
        string_path json [ "propertyReplay"; "assertPhase" ],
        string_path json [ "machineStatus"; "code" ],
        string_path json [ "propertyReplay"; "assertCode" ],
        string_path json [ "machineStatus"; "outcome" ],
        string_path json [ "propertyReplay"; "assertOutcome" ] )
    with
    | Some phase, Some assert_phase, Some code, Some assert_code, Some outcome,
      Some assert_outcome
      when String.equal phase assert_phase
           && String.equal code assert_code
           && String.equal outcome assert_outcome ->
        errors
    | _ ->
        add_error errors
          "machineStatus phase/code/outcome must match propertyReplay assertions"
  in
  let errors =
    require_machine_diagnostic_rows ~layer:"official-proof-runner-replay"
      ~location_kind:"official-proof-runner-replay-artifact"
      ~artifact:"contract.midnight-proof-runner-replay.json" json errors
  in
  if private_values_redacted json then errors
  else add_error errors "private payload bytesHex was not redacted"

let validate_proof_runner_wrapper json =
  let errors =
    []
    |> require_string json [ "format" ]
         "cabol-generated-proof-runner-replay-file"
    |> require_int json [ "version" ] 1
    |> require_string json [ "sourceProperty" ]
         "midnight-proof-runner-replay-schema"
    |> require_string json [ "target" ] "MIDNIGHT-ZKIR-V1"
    |> require_string json [ "backendMode" ] "official-direct-zkir"
    |> require_present json [ "scenario" ]
    |> require_present json [ "artifact" ]
    |> require_present json [ "manifest" ]
    |> require_present json [ "proofIndex" ]
  in
  match value_path json [ "artifact" ] with
  | Some artifact -> errors @ validate_proof_runner_raw artifact
  | None -> errors

let validate_direct_comparison_circuit circuit errors =
  let errors =
    errors
    |> require_string_present circuit [ "compactName" ]
    |> require_string_present circuit [ "comparisonState" ]
    |> require_string_present circuit [ "comparisonResult" ]
    |> require_string_one_of circuit [ "comparisonKind" ]
         [
           "proof-zkir-byte-reference";
           "pure-runtime-reference";
           "skipped-ineligible";
         ]
    |> require_bool_present circuit [ "eligible" ]
    |> require_bool_present circuit [ "requiredForProof" ]
  in
  let rows, errors = require_list circuit [ "machineDiagnostics" ] errors in
  let errors =
    match int_path circuit [ "machineDiagnosticCount" ] with
    | Some count when count = List.length rows -> errors
    | Some count ->
        add_error errors
          (Printf.sprintf
             "circuit machineDiagnosticCount expected %d, got %d"
             (List.length rows) count)
    | None -> add_error errors "circuit machineDiagnosticCount expected integer"
  in
  let errors = require_machine_diagnostic_skeleton_rows rows errors in
  match
    ( string_path circuit [ "comparisonKind" ],
      bool_path circuit [ "requiredForProof" ],
      bool_path circuit [ "eligible" ] )
  with
  | Some "proof-zkir-byte-reference", Some true, Some true ->
      errors
      |> require_string circuit [ "managedReferenceKind" ] "proof-zkir"
      |> require_bool_present circuit [ "managedReferenceReleaseEligible" ]
      |> require_bool_present circuit [ "releaseComparisonEligible" ]
      |> require_bool_present circuit [ "byteComparisonAvailable" ]
      |> require_bool_present circuit [ "runtimeComparisonAvailable" ]
  | Some "pure-runtime-reference", Some false, Some true ->
      errors
      |> require_string_one_of circuit [ "managedReferenceKind" ]
           [ "pure-runtime"; "impure-witness-runtime" ]
      |> require_bool circuit [ "byteComparisonAvailable" ] false
      |> require_bool_present circuit [ "runtimeComparisonAvailable" ]
      |> require_bool_present circuit [ "releaseComparisonEligible" ]
  | Some "skipped-ineligible", _, Some false ->
      errors
      |> require_string circuit [ "comparisonState" ] "skipped-ineligible"
      |> require_string circuit [ "comparisonResult" ] "skipped-ineligible"
      |> require_string circuit [ "directArtifactKind" ] "none"
      |> require_bool circuit [ "byteComparisonAvailable" ] false
      |> require_bool circuit [ "runtimeComparisonAvailable" ] false
  | Some "proof-zkir-byte-reference", _, _ ->
      add_error errors
        "proof-zkir-byte-reference circuit expected eligible=true and requiredForProof=true"
  | Some "pure-runtime-reference", _, _ ->
      add_error errors
        "pure-runtime-reference circuit expected eligible=true and requiredForProof=false"
  | Some "skipped-ineligible", _, _ ->
      add_error errors "skipped-ineligible circuit expected eligible=false"
  | _ -> errors

let validate_direct_comparison_raw json =
  let errors =
    []
    |> require_string json [ "format" ] "cabol-direct-zkir-comparison"
    |> require_string json [ "target" ] "MIDNIGHT-ZKIR-V1"
    |> require_bool json [ "managedReferenceReleaseEligible" ] false
  in
  let circuits, errors = require_list json [ "circuits" ] errors in
  let errors =
    if circuits = [] then add_error errors "circuits must not be empty"
    else errors
  in
  let errors =
    circuits
    |> List.fold_left
         (fun errors circuit -> validate_direct_comparison_circuit circuit errors)
         errors
  in
  require_machine_diagnostic_rows ~layer:"direct-zkir-comparison"
    ~location_kind:"direct-zkir-comparison-circuit"
    ~artifact:"contract.direct-zkir-comparison.json" json errors

let validate_direct_comparison_wrapper json =
  let errors =
    []
    |> require_string json [ "format" ]
         "cabol-generated-direct-comparison-replay-file"
    |> require_int json [ "version" ] 1
    |> require_string json [ "sourceProperty" ]
         "midnight-direct-comparison-machine-schema"
    |> require_string json [ "target" ] "MIDNIGHT-ZKIR-V1"
    |> require_string json [ "backendMode" ] "official-direct-zkir"
    |> require_present json [ "scenario" ]
    |> require_present json [ "comparison" ]
    |> require_present json [ "manifest" ]
  in
  match value_path json [ "comparison" ] with
  | Some comparison -> errors @ validate_direct_comparison_raw comparison
  | None -> errors

let classify json =
  match string_path json [ "format" ] with
  | Some "cabol-generated-invalid-profile-replay" -> Generated_invalid_profile
  | Some "cabol-generated-proof-runner-replay-file" -> Proof_runner_wrapper
  | Some "cabol-official-proof-runner-replay-artifact" -> Proof_runner_raw
  | Some "cabol-generated-direct-comparison-replay-file" ->
      Direct_comparison_wrapper
  | Some "cabol-direct-zkir-comparison" -> Direct_comparison_raw
  | _ -> Unsupported

let validate_json json =
  match classify json with
  | Generated_invalid_profile ->
      (Generated_invalid_profile, false, validate_generated_invalid json)
  | Proof_runner_wrapper ->
      (Proof_runner_wrapper, false, validate_proof_runner_wrapper json)
  | Proof_runner_raw -> (Proof_runner_raw, false, validate_proof_runner_raw json)
  | Direct_comparison_wrapper ->
      (Direct_comparison_wrapper, false, validate_direct_comparison_wrapper json)
  | Direct_comparison_raw ->
      (Direct_comparison_raw, false, validate_direct_comparison_raw json)
  | Unsupported -> (Unsupported, false, [])

let machine_diagnostic_count json =
  match classify json with
  | Proof_runner_wrapper -> (
      match value_path json [ "artifact" ] with
      | Some artifact -> int_path artifact [ "machineDiagnosticCount" ]
      | None -> None)
  | Direct_comparison_wrapper -> (
      match value_path json [ "comparison" ] with
      | Some comparison -> int_path comparison [ "machineDiagnosticCount" ]
      | None -> None)
  | _ -> int_path json [ "machineDiagnosticCount" ]

let file_result_of_json path json =
  let artifact_kind, exact_replay, errors = validate_json json in
  let format = string_path json [ "format" ] in
  let status =
    match artifact_kind with
    | Unsupported -> "skipped-unsupported-format"
    | _ when errors = [] -> "valid"
    | _ -> "invalid"
  in
  {
    path;
    artifact_kind;
    format;
    status;
    exact_replay;
    machine_diagnostic_count = machine_diagnostic_count json;
    errors = List.rev errors;
  }

let file_result_of_path path =
  try file_result_of_json path (Yojson.Safe.from_file path) with
  | Yojson.Json_error msg ->
      {
        path;
        artifact_kind = Unsupported;
        format = None;
        status = "invalid-json";
        exact_replay = false;
        machine_diagnostic_count = None;
        errors = [ msg ];
      }
  | Sys_error msg ->
      {
        path;
        artifact_kind = Unsupported;
        format = None;
        status = "read-error";
        exact_replay = false;
        machine_diagnostic_count = None;
        errors = [ msg ];
      }

let input_files input_path =
  if not (Sys.file_exists input_path) then
    invalid_arg ("replay input not found: " ^ input_path)
  else if Sys.is_directory input_path then
    Sys.readdir input_path
    |> Array.to_list
    |> List.filter (String.ends_with ~suffix:".json")
    |> List.sort String.compare
    |> List.map (Filename.concat input_path)
  else [ input_path ]

let replay_path input_path =
  let files = input_files input_path in
  let results = List.map file_result_of_path files in
  let supported_count =
    List.fold_left
      (fun count file ->
        match file.artifact_kind with Unsupported -> count | _ -> count + 1)
      0 results
  in
  let valid_count =
    List.fold_left
      (fun count file ->
        if file.artifact_kind <> Unsupported && file.errors = [] then count + 1
        else count)
      0 results
  in
  let invalid_count =
    List.fold_left
      (fun count file ->
        if file.errors <> [] then count + 1 else count)
      0 results
  in
  let skipped_count =
    List.fold_left
      (fun count file ->
        if file.artifact_kind = Unsupported && file.errors = [] then count + 1
        else count)
      0 results
  in
  {
    input_path;
    files = results;
    supported_count;
    valid_count;
    invalid_count;
    skipped_count;
  }

let has_errors result = result.supported_count = 0 || result.invalid_count > 0

let file_result_to_yojson file =
  `Assoc
    [
      ("path", `String file.path);
      ("artifactKind", `String (artifact_kind_to_string file.artifact_kind));
      ( "format",
        match file.format with Some value -> `String value | None -> `Null );
      ("status", `String file.status);
      ("exactReplay", `Bool file.exact_replay);
      ( "machineDiagnosticCount",
        match file.machine_diagnostic_count with
        | Some count -> `Int count
        | None -> `Null );
      ("errors", `List (List.map (fun error -> `String error) file.errors));
    ]

let to_yojson result =
  `Assoc
    [
      ("format", `String "cabol-midnight-replay-summary");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("inputPath", `String result.input_path);
      ("status", `String (if has_errors result then "failed" else "ok"));
      ("supportedCount", `Int result.supported_count);
      ("validCount", `Int result.valid_count);
      ("invalidCount", `Int result.invalid_count);
      ("skippedJsonCount", `Int result.skipped_count);
      ("files", `List (List.map file_result_to_yojson result.files));
    ]

let to_string result = to_yojson result |> Yojson.Safe.to_string

let human_summary result =
  let header =
    Printf.sprintf
      "Replay summary: %s supported=%d valid=%d invalid=%d skippedJson=%d"
      (if has_errors result then "failed" else "ok")
      result.supported_count result.valid_count result.invalid_count
      result.skipped_count
  in
  let lines =
    result.files
    |> List.map (fun file ->
           let base =
             Printf.sprintf "%s: %s %s" file.path
               (artifact_kind_to_string file.artifact_kind)
               file.status
           in
           match file.errors with
           | [] -> base
           | errors -> base ^ " (" ^ String.concat "; " errors ^ ")")
  in
  String.concat "\n" (header :: lines)

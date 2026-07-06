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

let string_list_path json path =
  match list_path json path with
  | None -> None
  | Some values ->
      let rec collect acc = function
        | [] -> Some (List.rev acc)
        | `String value :: rest -> collect (value :: acc) rest
        | _ :: _ -> None
      in
      collect [] values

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

let require_bool_paths_equal json left right errors =
  match (bool_path json left, bool_path json right) with
  | Some expected, Some actual when Bool.equal expected actual -> errors
  | Some expected, Some actual ->
      add_error errors
        (Printf.sprintf "%s expected %b from %s, got %b"
           (String.concat "." right) expected (String.concat "." left) actual)
  | Some expected, None ->
      add_error errors
        (Printf.sprintf "%s expected boolean %b from %s"
           (String.concat "." right) expected (String.concat "." left))
  | None, Some _ ->
      add_error errors
        (Printf.sprintf "%s expected source boolean"
           (String.concat "." left))
  | None, None ->
      add_error errors
        (Printf.sprintf "%s and %s expected booleans"
           (String.concat "." left) (String.concat "." right))

let require_string_paths_equal json left right errors =
  match (string_path json left, string_path json right) with
  | Some expected, Some actual when String.equal expected actual -> errors
  | Some expected, Some actual ->
      add_error errors
        (Printf.sprintf "%s expected %S from %s, got %S"
           (String.concat "." right) expected (String.concat "." left) actual)
  | Some expected, None ->
      add_error errors
        (Printf.sprintf "%s expected string %S from %s"
           (String.concat "." right) expected (String.concat "." left))
  | None, Some _ ->
      add_error errors
        (Printf.sprintf "%s expected source string"
           (String.concat "." left))
  | None, None ->
      add_error errors
        (Printf.sprintf "%s and %s expected strings"
           (String.concat "." left) (String.concat "." right))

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

let collapse_source_whitespace text =
  let buffer = Buffer.create (String.length text) in
  let pending_space = ref false in
  String.iter
    (fun ch ->
      match ch with
      | ' ' | '\t' | '\r' | '\n' ->
          if Buffer.length buffer > 0 then pending_space := true
      | _ ->
          if !pending_space then (
            Buffer.add_char buffer ' ';
            pending_space := false);
          Buffer.add_char buffer (Char.uppercase_ascii ch))
    text;
  Buffer.contents buffer |> String.trim

let string_contains haystack needle =
  let haystack_len = String.length haystack in
  let needle_len = String.length needle in
  if needle_len = 0 then true
  else if needle_len > haystack_len then false
  else
    let rec loop index =
      if index + needle_len > haystack_len then false
      else if String.sub haystack index needle_len = needle then true
      else loop (index + 1)
    in
    loop 0

let source_construct_present source construct =
  let normalized_source = collapse_source_whitespace source in
  let normalized_construct = collapse_source_whitespace construct in
  normalized_construct <> ""
  && string_contains normalized_source normalized_construct

let source_span_of_parse_error error =
  `Assoc
    [
      ("kind", `String "parse-error");
      ("filename", `String error.Cabol_parser.Parse.filename);
      ("lineStart", `Int error.line);
      ("lineEnd", `Int error.line);
      ("columnStart", `Int error.column);
      ("columnEnd", `Int (error.column + 1));
      ( "diagnosticCode",
        match error.Cabol_parser.Parse.diagnostic_code with
        | Some code -> `String code
        | None -> `Null );
    ]

let source_span_of_midnight_diagnostic
    (diagnostic : Midnight_ir.diagnostic) =
  let loc = diagnostic.loc in
  `Assoc
    [
      ("kind", `String "midnight-ir-diagnostic");
      ("filename", `String loc.filename);
      ("lineStart", `Int loc.line_start);
      ("lineEnd", `Int loc.line_end);
      ("columnStart", `Int loc.col_start);
      ("columnEnd", `Int loc.col_end);
      ("diagnosticCode", `String diagnostic.code);
    ]

let source_span_of_validation_error
    (error : Cabol_validation.Validator.validation_error) =
  let loc = error.location in
  `Assoc
    [
      ("kind", `String "frontend-validation-diagnostic");
      ("filename", `String loc.filename);
      ("lineStart", `Int loc.line_start);
      ("lineEnd", `Int loc.line_end);
      ("columnStart", `Int loc.col_start);
      ("columnEnd", `Int loc.col_end);
      ("diagnosticCode", `String error.code);
    ]

let source_machine_diagnostic_json ~phase ~layer ~code ~source_span
    ~source_construct ~source_construct_present =
  `Assoc
    [
      ("phase", `String phase);
      ("layer", `String layer);
      ("code", `String code);
      ("locationKind", `String "source-span");
      ("location", source_span);
      ("sourceSpan", source_span);
      ("sourceConstruct", `String source_construct);
      ("sourceConstructPresent", `Bool source_construct_present);
    ]

let source_machine_diagnostic_json_for_parse_error ~phase ~source
    ~source_construct error =
  let code =
    match error.Cabol_parser.Parse.diagnostic_code with
    | Some code -> code
    | None -> "<missing-parser-code>"
  in
  source_machine_diagnostic_json ~phase ~layer:"parser" ~code
    ~source_span:(source_span_of_parse_error error)
    ~source_construct
    ~source_construct_present:(source_construct_present source source_construct)

let source_machine_diagnostic_json_for_midnight_diagnostic ~phase ~source
    ~source_construct (diagnostic : Midnight_ir.diagnostic) =
  source_machine_diagnostic_json ~phase ~layer:"lowerer"
    ~code:diagnostic.code
    ~source_span:(source_span_of_midnight_diagnostic diagnostic)
    ~source_construct
    ~source_construct_present:(source_construct_present source source_construct)

let source_machine_diagnostic_json_for_validation_error ~phase ~source
    ~source_construct (error : Cabol_validation.Validator.validation_error) =
  source_machine_diagnostic_json ~phase ~layer:"validation" ~code:error.code
    ~source_span:(source_span_of_validation_error error)
    ~source_construct
    ~source_construct_present:(source_construct_present source source_construct)

let source_replay_filename payload =
  match string_path payload [ "contractName" ] with
  | Some contract_name -> contract_name ^ ".invalid.generated.cabol"
  | None -> "generated-invalid-source.invalid.generated.cabol"

let missing_required_string path =
  Printf.sprintf "%s expected string for exact source replay"
    (String.concat "." path)

let missing_required_list path =
  Printf.sprintf "%s expected array for exact source replay"
    (String.concat "." path)

let generated_source_replay_diagnostics json payload =
  let missing =
    [
      ( string_path json [ "expectedFailure"; "phase" ],
        [ "expectedFailure"; "phase" ] );
      ( string_path json [ "expectedFailure"; "code" ],
        [ "expectedFailure"; "code" ] );
      ( string_path json [ "expectedFailure"; "sourceConstruct" ],
        [ "expectedFailure"; "sourceConstruct" ] );
      (string_path json [ "replayKind" ], [ "replayKind" ]);
      (string_path payload [ "source" ], [ "payload"; "source" ]);
    ]
    |> List.filter_map (function
         | Some _, _ -> None
         | None, path -> Some (missing_required_string path))
  in
  let persisted =
    match list_path json [ "machineDiagnostics" ] with
    | Some rows -> Ok rows
    | None -> Error (missing_required_list [ "machineDiagnostics" ])
  in
  match
    ( missing,
      persisted,
      string_path json [ "expectedFailure"; "phase" ],
      string_path json [ "expectedFailure"; "code" ],
      string_path json [ "expectedFailure"; "sourceConstruct" ],
      string_path json [ "replayKind" ],
      string_path payload [ "source" ] )
  with
  | [], Ok persisted, Some expected_phase, Some expected_code,
    Some source_construct, Some replay_kind, Some source ->
      let filename = source_replay_filename payload in
      let parse_result = Cabol_parser.Parse.parse_string ~filename source in
      let expected_lowerer_codes =
        match string_list_path payload [ "expectedLowererDiagnosticCodes" ] with
        | Some [] | None -> [ expected_code ]
        | Some values -> values
      in
      let regenerated =
        match (replay_kind, parse_result) with
        | "parser", Cabol_parser.Parse.Error error -> (
            match error.diagnostic_code with
            | Some actual when String.equal actual expected_code ->
                Ok
                  [
                    source_machine_diagnostic_json_for_parse_error
                      ~phase:expected_phase ~source ~source_construct error;
                  ]
            | Some actual ->
                Error
                  [
                    Printf.sprintf
                      "parser exact replay expected diagnostic %S, got %S"
                      expected_code actual;
                  ]
            | None ->
                Error
                  [
                    Printf.sprintf
                      "parser exact replay expected diagnostic %S, got <none>"
                      expected_code;
                  ])
        | "parser", Cabol_parser.Parse.Ok _ ->
            Error [ "source exact replay parsed, expected parser failure" ]
        | "lowerer", Cabol_parser.Parse.Error error ->
            Error
              [
                Printf.sprintf
                  "source exact replay failed in parser with %s, expected lowerer failure"
                  (Option.value error.diagnostic_code ~default:"<none>");
              ]
        | "lowerer", Cabol_parser.Parse.Ok parsed ->
            let ir = Midnight_ir.lower_program parsed in
            let find_diagnostic code =
              match
                List.find_opt
                  (fun (diagnostic : Midnight_ir.diagnostic) ->
                    String.equal diagnostic.code code)
                  ir.diagnostics
              with
              | Some diagnostic -> Ok diagnostic
              | None ->
                  let actual =
                    ir.diagnostics
                    |> List.map (fun (diagnostic : Midnight_ir.diagnostic) ->
                           diagnostic.code)
                    |> String.concat ", "
                  in
                  Error
                    (Printf.sprintf
                       "lowerer exact replay expected diagnostic %S, got [%s]"
                       code actual)
            in
            let rec collect acc = function
              | [] -> Ok (List.rev acc)
              | code :: rest -> (
                  match find_diagnostic code with
                  | Error msg -> Error [ msg ]
                  | Ok diagnostic ->
                      let row =
                        source_machine_diagnostic_json_for_midnight_diagnostic
                          ~phase:expected_phase ~source ~source_construct
                          diagnostic
                      in
                      collect (row :: acc) rest)
            in
            collect [] expected_lowerer_codes
        | "validation", Cabol_parser.Parse.Error error ->
            Error
              [
                Printf.sprintf
                  "source exact replay failed in parser with %s, expected validation failure"
                  (Option.value error.diagnostic_code ~default:"<none>");
              ]
        | "validation", Cabol_parser.Parse.Ok parsed -> (
            match Cabol_validation.Validator.validate_program parsed with
            | Cabol_validation.Validator.Valid ->
                Error [ "source exact replay passed validation" ]
            | Cabol_validation.Validator.Invalid errors -> (
                match
                  List.find_opt
                    (fun
                      (error : Cabol_validation.Validator.validation_error)
                    -> String.equal error.code expected_code)
                    errors
                with
                | Some error ->
                    Ok
                      [
                        source_machine_diagnostic_json_for_validation_error
                          ~phase:expected_phase ~source ~source_construct
                          error;
                      ]
                | None ->
                    let actual =
                      errors
                      |> List.map
                           (fun
                             (error :
                               Cabol_validation.Validator.validation_error)
                           -> error.code)
                      |> String.concat ", "
                    in
                    Error
                      [
                        Printf.sprintf
                          "validation exact replay expected diagnostic %S, got [%s]"
                          expected_code actual;
                      ]))
        | other, _ ->
            Error
              [
                Printf.sprintf
                  "source exact replay expected replayKind parser, validation, or lowerer, got %S"
                  other;
              ]
      in
      (match regenerated with
      | Error errors -> (false, errors)
      | Ok rows when rows = persisted -> (true, [])
      | Ok rows ->
          ( false,
            [
              Printf.sprintf
                "source exact replay machine diagnostics changed: expected %s got %s"
                (Yojson.Safe.to_string (`List persisted))
                (Yojson.Safe.to_string (`List rows));
            ] ))
  | missing, Error err, _, _, _, _, _ -> (false, missing @ [ err ])
  | missing, Ok _, _, _, _, _, _ -> (false, missing)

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
  let errors =
    if private_values_redacted json then errors
    else add_error errors "private payload bytesHex was not redacted"
  in
  let errors =
    match
      ( value_path json [ "payload" ],
        string_path json [ "artifactDigests"; "replayPayload"; "digestAlgorithm" ],
        string_path json [ "artifactDigests"; "replayPayload"; "contentDigest" ] )
    with
    | Some payload, Some "sha256", Some expected_digest ->
        let actual_digest =
          Backend.sha256_hex (Yojson.Safe.to_string payload)
        in
        if String.equal actual_digest expected_digest then errors
        else
          add_error errors
            (Printf.sprintf
               "artifactDigests.replayPayload.contentDigest mismatch: persisted %s, actual %s"
               expected_digest actual_digest)
    | Some _, Some algorithm, Some _ ->
        add_error errors
          (Printf.sprintf
             "artifactDigests.replayPayload.digestAlgorithm expected \"sha256\", got %S"
             algorithm)
    | Some _, None, _ ->
        add_error errors
          "artifactDigests.replayPayload.digestAlgorithm expected string \"sha256\""
    | Some _, _, None ->
        add_error errors
          "artifactDigests.replayPayload.contentDigest expected string"
    | None, _, _ -> errors
  in
  match (string_path json [ "payloadKind" ], value_path json [ "payload" ]) with
  | Some "source", Some payload ->
      let exact_replay, exact_errors =
        generated_source_replay_diagnostics json payload
      in
      let errors = errors @ exact_errors in
      (exact_replay && errors = [], errors)
  | Some "source", None ->
      (false, add_error errors "payload expected value for exact source replay")
  | _ -> (false, errors)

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
  let errors =
    errors
    |> require_bool_paths_equal json [ "officialZkir" ] [ "rawZkirEmitted" ]
    |> require_bool_paths_equal json [ "officialZkir" ]
         [ "machineStatus"; "officialSuccessAllowed" ]
    |> require_bool_paths_equal json [ "proofRunnerSuccessTrusted" ]
         [ "machineStatus"; "proofRunnerSuccessTrusted" ]
    |> require_string_paths_equal json [ "officialSuccessGateStatus" ]
         [ "machineStatus"; "officialSuccessGateStatus" ]
    |> require_string_paths_equal json [ "officialSuccessPromotionStatus" ]
         [ "machineStatus"; "officialSuccessPromotionStatus" ]
    |> require_bool_present json [ "machineStatus"; "proofRunnerSucceeded" ]
  in
  let errors =
    match
      ( string_list_path json [ "digestBinding"; "missingDigestFields" ],
        bool_path json [ "digestBinding"; "complete" ] )
    with
    | Some missing_fields, Some complete
      when Bool.equal complete (missing_fields = []) ->
        errors
    | Some missing_fields, Some complete ->
        add_error errors
          (Printf.sprintf
             "digestBinding.complete expected %b from digestBinding.missingDigestFields, got %b"
             (missing_fields = []) complete)
    | Some _, None ->
        add_error errors "digestBinding.complete expected boolean"
    | None, _ ->
        add_error errors
          "digestBinding.missingDigestFields expected string array"
  in
  if private_values_redacted json then errors
  else add_error errors "private payload bytesHex was not redacted"

type proof_runner_raw_expectation = {
  contract : string;
  status : string;
  phase : string;
  code : string;
  outcome : string;
  official_success : bool;
  trusted_success : bool;
  proof_runner_succeeded : bool;
  gate_status : string;
  promotion_status : string;
  replay_input_validation_status : string;
  missing_digest_fields : string list;
}

let proof_runner_expectation ?(proof_runner_succeeded = false)
    ?(missing_digest_fields = []) contract status phase code outcome
    official_success trusted_success gate_status promotion_status
    replay_input_validation_status =
  {
    contract;
    status;
    phase;
    code;
    outcome;
    official_success;
    trusted_success;
    proof_runner_succeeded;
    gate_status;
    promotion_status;
    replay_input_validation_status;
    missing_digest_fields;
  }

let proof_runner_verified contract =
  proof_runner_expectation ~proof_runner_succeeded:true contract
    "proof-runner-prove-and-verify-succeeded-verified"
    "verification"
    "proof-runner-prove-and-verify-succeeded-verified"
    "success-verified" true true "proof-runner-success-trusted"
    "promoted-official-direct-zkir" "replay-input-valid"

let proof_runner_input_failure contract phase code replay_status =
  proof_runner_expectation
    ~missing_digest_fields:[ "proofOutputDigest"; "verificationOutputDigest" ]
    contract
    "proof-runner-replay-input-validation-failed" phase code
    "blocked-before-runner-invocation" false false
    "proof-runner-not-successful" "proof-runner-not-successful"
    replay_status

let proof_runner_output_failure phase code =
  proof_runner_expectation "PURE-HASH-COMMITMENT"
    "proof-runner-output-validation-failed" phase code "runner-failed" false
    false "proof-runner-not-successful" "proof-runner-not-successful"
    "replay-input-valid"

let proof_runner_raw_expectations =
  [
    proof_runner_expectation
      ~missing_digest_fields:
        [ "replayInputDigest"; "proofOutputDigest"; "verificationOutputDigest" ]
      "PURE-HASH-COMMITMENT"
      "proof-runner-contract-ready-runtime-inputs-required" "input-adapter"
      "official-proof-runner-replay-inputs-not-supplied"
      "blocked-before-runner-invocation" false false
      "proof-runner-not-successful" "proof-runner-not-successful" "not-run";
    proof_runner_expectation ~proof_runner_succeeded:true "PURE-HASH-COMMITMENT"
      "proof-runner-prove-and-verify-succeeded-untrusted" "verification"
      "proof-runner-prove-and-verify-succeeded-untrusted"
      "success-untrusted" false false
      "blocked-unverified-proof-runner-contract"
      "blocked-unverified-proof-runner-contract" "replay-input-valid";
    proof_runner_verified "PURE-HASH-COMMITMENT";
    proof_runner_verified "PURE-BYTE-CONSTANT-OFFICIAL";
    proof_runner_verified "PURE-FIELD-CONSTANT-OFFICIAL";
    proof_runner_verified "READ-ONLY-LEDGER-DIRECT";
    proof_runner_verified "READ-ONLY-LEDGER-BYTES";
    proof_runner_verified "FIELD-IDENTITY-OFFICIAL";
    proof_runner_input_failure "READ-ONLY-LEDGER-DIRECT" "input-adapter"
      "official-proof-runner-replay-integer-out-of-range:input-adapter:ledgerSnapshots:current_value"
      "replay-input-validation-failed";
    proof_runner_input_failure "READ-ONLY-LEDGER-BYTES" "input-adapter"
      "official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:ledgerSnapshots:ledger_key"
      "replay-input-validation-failed";
    proof_runner_input_failure "FIELD-IDENTITY-OFFICIAL" "input-adapter"
      "official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:source_field"
      "replay-input-validation-failed";
    proof_runner_input_failure "FIELD-IDENTITY-OFFICIAL" "input-adapter"
      "official-proof-runner-replay-missing-integer:input-adapter:entryArguments:source_field"
      "replay-input-validation-failed";
    proof_runner_input_failure "PURE-HASH-COMMITMENT" "input-adapter"
      "official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:passing_secret"
      "replay-input-validation-failed";
    proof_runner_input_failure "PURE-HASH-COMMITMENT" "input-adapter"
      "official-proof-runner-replay-input-invalid-json" "invalid-json";
    proof_runner_input_failure "PURE-HASH-COMMITMENT" "input-adapter"
      "official-proof-runner-replay-top-level-not-object"
      "replay-input-validation-failed";
    proof_runner_input_failure "PURE-HASH-COMMITMENT" "input-adapter"
      "official-proof-runner-replay-section-missing:input-adapter:entryArguments"
      "replay-input-validation-failed";
    proof_runner_expectation "PURE-HASH-COMMITMENT"
      "proof-runner-verifier-rejected" "verifier-reject"
      "official-proof-runner-verifier-rejected" "runner-failed" false false
      "proof-runner-not-successful" "proof-runner-not-successful"
      "replay-input-valid";
    proof_runner_expectation "PURE-HASH-COMMITMENT"
      "proof-runner-contract-rejected" "contract-reject"
      "MIDNIGHT-CONTRACT-REJECT" "runner-failed" false false
      "proof-runner-not-successful" "proof-runner-not-successful"
      "replay-input-valid";
    proof_runner_output_failure "proof-output"
      "official-proof-runner-output-circuit-mismatch:proof-output:circuit";
    proof_runner_output_failure "proof-output"
      "official-proof-runner-proof-output-not-object:proof-output:proofOutput";
    proof_runner_output_failure "verification"
      "official-proof-runner-verification-circuit-mismatch";
    proof_runner_output_failure "verification"
      "official-proof-runner-verification-output-not-object";
    proof_runner_output_failure "verification"
      "official-proof-runner-verification-success-flag-conflict";
    proof_runner_output_failure "verification"
      "official-proof-runner-verification-success-flag-not-boolean";
    proof_runner_verified "DISCLOSED-LEDGER-WRITE-OFFICIAL";
    proof_runner_verified "DISCLOSED-LEDGER-BYTES-OFFICIAL";
    proof_runner_verified "DISCLOSED-LEDGER-FIELD-OFFICIAL";
    proof_runner_verified "WITNESS-HASH-DISCLOSE-OFFICIAL";
    proof_runner_input_failure "WITNESS-HASH-DISCLOSE-OFFICIAL"
      "proof-setup"
      "official-proof-runner-replay-bytes-wrong-exact-width:proof-setup:witnessReturns:get_local_witness"
      "replay-input-validation-failed";
    proof_runner_expectation ~proof_runner_succeeded:true
      "PRIVACY-BULLETIN-BOARD"
      "proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage"
      "replay-coverage"
      "proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage"
      "success-trusted-incomplete-replay-coverage" false true
      "blocked-incomplete-proof-circuit-replay-coverage"
      "blocked-incomplete-proof-circuit-replay-coverage" "replay-input-valid";
    proof_runner_verified "BOOLEAN-IDENTITY-OFFICIAL";
    proof_runner_verified "BOOLEAN-IDENTITY-OFFICIAL";
    proof_runner_input_failure "BOOLEAN-IDENTITY-OFFICIAL" "input-adapter"
      "official-proof-runner-replay-missing-boolean:input-adapter:entryArguments:flag"
      "replay-input-validation-failed";
    proof_runner_verified "PURE-BOOLEAN-VALUE-CONSTANT-OFFICIAL";
    proof_runner_expectation ~proof_runner_succeeded:true
      "PRIVACY-BULLETIN-BOARD"
      "proof-runner-prove-and-verify-succeeded-verified" "verification"
      "proof-runner-prove-and-verify-succeeded-verified"
      "success-verified" true true "proof-runner-success-trusted"
      "promoted-official-direct-zkir" "replay-bundle-inputs-valid";
    proof_runner_verified "READ-ONLY-LEDGER-GROUP-LEAF";
    proof_runner_verified "PURE-CONSTANT-ARITHMETIC-OFFICIAL";
    proof_runner_verified "PURE-UNIT-EXIT-OFFICIAL";
    proof_runner_verified "PURE-UNIT-GOBACK-OFFICIAL";
    proof_runner_verified "PURE-IDENTITY-OFFICIAL";
    proof_runner_verified "PURE-IDENTITY-UINT-OFFICIAL";
    proof_runner_verified "STRING-FIXED-BYTE-CONCAT-OFFICIAL";
    proof_runner_verified "PURE-OCTET-LENGTH-OFFICIAL";
    proof_runner_verified "PURE-SLICE-OFFICIAL";
    proof_runner_verified "PURE-FIXED-BYTE-INDEX-OFFICIAL";
    proof_runner_verified "INSPECT-REPLACING-DIRECT-HANDOFF";
    proof_runner_verified "INSPECT-REPLACING-FIRST-DIRECT-HANDOFF";
    proof_runner_verified "INSPECT-REPLACING-LEADING-DIRECT-HANDOFF";
    proof_runner_verified "INSPECT-TALLYING-DIRECT-HANDOFF";
    proof_runner_verified "RUNTIME-STRING-DIRECT-HANDOFF";
    proof_runner_verified "UNSTRING-DIRECT-HANDOFF";
    proof_runner_verified "STRING-POINTER-DIRECT-HANDOFF";
    proof_runner_verified "UNSTRING-POINTER-DIRECT-HANDOFF";
    proof_runner_input_failure "PURE-IDENTITY-OFFICIAL" "input-adapter"
      "official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:source_value"
      "replay-input-validation-failed";
    proof_runner_input_failure "PURE-IDENTITY-UINT-OFFICIAL" "input-adapter"
      "official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:source_value"
      "replay-input-validation-failed";
    proof_runner_input_failure "PURE-IDENTITY-UINT-OFFICIAL" "input-adapter"
      "official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:source_value"
      "replay-input-validation-failed";
  ]

let proof_runner_raw_expectation_matches json expected =
  string_path json [ "contract" ] = Some expected.contract
  && string_path json [ "status" ] = Some expected.status
  && string_path json [ "machineStatus"; "phase" ] = Some expected.phase
  && string_path json [ "machineStatus"; "code" ] = Some expected.code
  && string_path json [ "machineStatus"; "status" ] = Some expected.status
  && string_path json [ "machineStatus"; "outcome" ] = Some expected.outcome
  && bool_path json [ "officialZkir" ] = Some expected.official_success
  && bool_path json [ "rawZkirEmitted" ] = Some expected.official_success
  && bool_path json [ "proofRunnerSuccessTrusted" ]
     = Some expected.trusted_success
  && bool_path json [ "machineStatus"; "officialSuccessAllowed" ]
     = Some expected.official_success
  && bool_path json [ "machineStatus"; "proofRunnerSuccessTrusted" ]
     = Some expected.trusted_success
  && bool_path json [ "machineStatus"; "proofRunnerSucceeded" ]
     = Some expected.proof_runner_succeeded
  && string_path json [ "officialSuccessGateStatus" ]
     = Some expected.gate_status
  && string_path json [ "officialSuccessPromotionStatus" ]
     = Some expected.promotion_status
  && string_path json [ "machineStatus"; "officialSuccessGateStatus" ]
     = Some expected.gate_status
  && string_path json [ "machineStatus"; "officialSuccessPromotionStatus" ]
     = Some expected.promotion_status
  && string_path json [ "replayInputValidationStatus" ]
     = Some expected.replay_input_validation_status
  && bool_path json [ "digestBinding"; "complete" ]
     = Some (expected.missing_digest_fields = [])
  && string_list_path json [ "digestBinding"; "missingDigestFields" ]
     = Some expected.missing_digest_fields

let proof_runner_raw_exact_scenario_count json =
  proof_runner_raw_expectations
  |> List.fold_left
       (fun count expected ->
         if proof_runner_raw_expectation_matches json expected then count + 1
         else count)
       0

let require_json_equal label path expected actual errors =
  if actual = expected then errors
  else
    add_error errors
      (Printf.sprintf "%s changed: expected %s got %s"
         (String.concat "." (label :: path))
         (Yojson.Safe.to_string expected)
         (Yojson.Safe.to_string actual))

let require_projected_json_path_equal label prefix expected actual path errors =
  let full_path = prefix @ path in
  match (value_path expected path, value_path actual path) with
  | Some expected_value, Some actual_value ->
      require_json_equal label full_path expected_value actual_value errors
  | Some expected_value, None ->
      add_error errors
        (Printf.sprintf "%s missing; expected %s"
           (String.concat "." (label :: full_path))
           (Yojson.Safe.to_string expected_value))
  | None, Some actual_value ->
      add_error errors
        (Printf.sprintf "%s unexpected value %s"
           (String.concat "." (label :: full_path))
           (Yojson.Safe.to_string actual_value))
  | None, None -> errors

let validate_proof_runner_machine_projection ~label artifact projection errors =
  let errors =
    errors
    |> require_string projection [ "officialDirectProofRunnerMachine"; "format" ]
         "cabol-official-proof-runner-machine-summary"
    |> require_int projection [ "officialDirectProofRunnerMachine"; "version" ] 1
    |> require_string projection
         [ "officialDirectProofRunnerMachine"; "target" ]
         "MIDNIGHT-ZKIR-V1"
    |> require_string projection
         [ "officialDirectProofRunnerMachine"; "backendMode" ]
         "official-direct-zkir"
    |> require_string projection
         [ "officialDirectProofRunnerMachine"; "artifact" ]
         "contract.midnight-proof-runner-replay.json"
  in
  let compare_string artifact_path projection_path errors =
    match (string_path artifact artifact_path, string_path projection projection_path) with
    | Some expected, Some actual when String.equal expected actual -> errors
    | Some expected, Some actual ->
        add_error errors
          (Printf.sprintf "%s expected %S, got %S"
             (String.concat "." (label :: projection_path))
             expected actual)
    | Some expected, None ->
        add_error errors
          (Printf.sprintf "%s expected string %S"
             (String.concat "." (label :: projection_path))
             expected)
    | None, _ ->
        add_error errors
          (Printf.sprintf "%s expected source artifact string"
             (String.concat "." artifact_path))
  in
  let errors =
    errors
    |> compare_string [ "machineStatus"; "phase" ]
         [ "officialDirectProofRunnerMachine"; "machineStatus"; "phase" ]
    |> compare_string [ "machineStatus"; "code" ]
         [ "officialDirectProofRunnerMachine"; "machineStatus"; "code" ]
    |> compare_string [ "machineStatus"; "status" ]
         [ "officialDirectProofRunnerMachine"; "machineStatus"; "status" ]
    |> compare_string [ "machineStatus"; "outcome" ]
         [ "officialDirectProofRunnerMachine"; "machineStatus"; "outcome" ]
  in
  let errors =
    match
      ( int_path artifact [ "machineDiagnosticCount" ],
        int_path projection
          [ "officialDirectProofRunnerMachine"; "machineDiagnosticCount" ] )
    with
    | Some expected, Some actual when expected = actual -> errors
    | Some expected, Some actual ->
        add_error errors
          (Printf.sprintf
             "%s.officialDirectProofRunnerMachine.machineDiagnosticCount expected %d, got %d"
             label expected actual)
    | Some expected, None ->
        add_error errors
          (Printf.sprintf
             "%s.officialDirectProofRunnerMachine.machineDiagnosticCount expected integer %d"
             label expected)
    | None, _ ->
        add_error errors "artifact.machineDiagnosticCount expected integer"
  in
  match
    ( list_path artifact [ "machineDiagnostics" ],
      list_path projection
        [ "officialDirectProofRunnerMachine"; "machineDiagnostics" ] )
  with
  | Some expected, Some actual ->
      require_json_equal label
        [ "officialDirectProofRunnerMachine"; "machineDiagnostics" ]
        (`List expected) (`List actual) errors
  | Some _, None ->
      add_error errors
        (label
       ^ ".officialDirectProofRunnerMachine.machineDiagnostics expected array")
  | None, _ -> add_error errors "artifact.machineDiagnostics expected array"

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
  | Some artifact ->
      let errors = errors @ validate_proof_runner_raw artifact in
      let errors =
        match value_path json [ "manifest" ] with
        | Some manifest ->
            validate_proof_runner_machine_projection ~label:"manifest" artifact
              manifest errors
        | None -> errors
      in
      let errors =
        match value_path json [ "proofIndex" ] with
        | Some proof_index ->
            validate_proof_runner_machine_projection ~label:"proofIndex"
              artifact proof_index errors
        | None -> errors
      in
      let exact_replay = errors = [] in
      (exact_replay, errors)
  | None -> (false, errors)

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

let direct_comparison_projection_paths =
  [
    [ "format" ];
    [ "version" ];
    [ "target" ];
    [ "artifact" ];
    [ "status" ];
    [ "rawZkirEmitted" ];
    [ "managedReferenceProvenance" ];
    [ "managedReferenceTrustStatus" ];
    [ "managedReferenceReleaseEligible" ];
    [ "managedReferenceProvenanceEvidence" ];
    [ "eligibleCircuits" ];
    [ "proofCircuits" ];
    [ "comparisonSummary" ];
    [ "machineDiagnosticCount" ];
    [ "machineDiagnostics" ];
    [ "officialDirectComparisonGate" ];
    [ "circuitResults" ];
  ]

let validate_direct_comparison_manifest_projection ~label comparison manifest
    errors =
  let expected =
    Backend.direct_zkir_comparison_manifest_summary_json comparison
  in
  match value_path manifest [ "directZkirComparisonStatus" ] with
  | Some actual ->
      direct_comparison_projection_paths
      |> List.fold_left
           (fun errors path ->
             require_projected_json_path_equal label
               [ "directZkirComparisonStatus" ]
               expected actual path errors)
           errors
  | None ->
      add_error errors (label ^ ".directZkirComparisonStatus expected value")

let validate_direct_comparison_gate_projection ~label comparison manifest errors =
  let expected = Backend.official_direct_comparison_gate_json comparison in
  match value_path manifest [ "officialDirectComparisonGate" ] with
  | Some actual ->
      require_json_equal label [ "officialDirectComparisonGate" ] expected
        actual errors
  | None ->
      add_error errors (label ^ ".officialDirectComparisonGate expected value")

type direct_comparison_scenario_expectation = {
  comparison_state : string;
  comparison_result : string;
  provenance : string;
  trust_status : string;
  machine_code : string option;
  byte_available_count : int;
  byte_match_count : int;
  byte_mismatch_count : int;
  release_match_count : int;
  release_ineligible_match_count : int;
}

let direct_comparison_scenario_expectation = function
  | "missing-managed-proof-reference" ->
      Some
        {
          comparison_state = "waiting-for-managed-zkir-reference";
          comparison_result = "byte-comparison-unavailable";
          provenance = "managed-reference-unavailable-or-untrusted";
          trust_status = "managed-reference-release-ineligible";
          machine_code =
            Some "MIDNIGHT-COMPARISON-MANAGED-ZKIR-REFERENCE-MISSING";
          byte_available_count = 0;
          byte_match_count = 0;
          byte_mismatch_count = 0;
          release_match_count = 0;
          release_ineligible_match_count = 0;
        }
  | "managed-proof-byte-mismatch" ->
      Some
        {
          comparison_state = "ready-for-byte-comparison";
          comparison_result = "byte-mismatch";
          provenance = "compact-managed-toolchain-output";
          trust_status = "compact-managed-reference-unaudited";
          machine_code = Some "MIDNIGHT-COMPARISON-BYTE-MISMATCH";
          byte_available_count = 1;
          byte_match_count = 0;
          byte_mismatch_count = 1;
          release_match_count = 0;
          release_ineligible_match_count = 0;
        }
  | "managed-proof-byte-match" ->
      Some
        {
          comparison_state = "ready-for-byte-comparison";
          comparison_result = "byte-match";
          provenance = "compact-managed-toolchain-output";
          trust_status = "compact-managed-reference-unaudited";
          machine_code = None;
          byte_available_count = 1;
          byte_match_count = 1;
          byte_mismatch_count = 0;
          release_match_count = 0;
          release_ineligible_match_count = 1;
        }
  | _ -> None

let validate_direct_comparison_scenario_contract ~label scenario comparison
    errors =
  match direct_comparison_scenario_expectation scenario with
  | None ->
      add_error errors
        (Printf.sprintf
           "%s.scenario expected one of missing-managed-proof-reference, managed-proof-byte-mismatch, managed-proof-byte-match; got %S"
           label scenario)
  | Some expected ->
      let errors =
        errors
        |> require_string comparison [ "managedReferenceProvenance" ]
             expected.provenance
        |> require_string comparison [ "managedReferenceTrustStatus" ]
             expected.trust_status
        |> require_bool comparison [ "managedReferenceReleaseEligible" ] false
        |> require_int comparison
             [ "comparisonSummary"; "byteComparisonAvailableCount" ]
             expected.byte_available_count
        |> require_int comparison [ "comparisonSummary"; "byteComparisonMatchCount" ]
             expected.byte_match_count
        |> require_int comparison
             [ "comparisonSummary"; "byteComparisonMismatchCount" ]
             expected.byte_mismatch_count
        |> require_int comparison
             [ "comparisonSummary"; "releaseEligibleByteComparisonMatchCount" ]
             expected.release_match_count
        |> require_int comparison
             [ "comparisonSummary"; "releaseIneligibleByteComparisonMatchCount" ]
             expected.release_ineligible_match_count
      in
      let errors =
        match list_path comparison [ "circuits" ] with
        | Some [ circuit ] ->
            errors
            |> require_string circuit [ "comparisonState" ]
                 expected.comparison_state
            |> require_string circuit [ "comparisonResult" ]
                 expected.comparison_result
            |> require_string circuit [ "managedReferenceProvenance" ]
                 expected.provenance
            |> require_string circuit [ "managedReferenceTrustStatus" ]
                 expected.trust_status
        | Some circuits ->
            add_error errors
              (Printf.sprintf
                 "%s.scenario %S expected one comparison circuit, got %d"
                 label scenario (List.length circuits))
        | None ->
            add_error errors
              (Printf.sprintf "%s.scenario %S expected comparison circuits"
                 label scenario)
      in
      match expected.machine_code with
      | None ->
          let errors =
            errors |> require_int comparison [ "machineDiagnosticCount" ] 0
          in
          (match list_path comparison [ "machineDiagnostics" ] with
          | Some [] -> errors
          | Some rows ->
              add_error errors
                (Printf.sprintf
                   "%s.scenario %S expected no machineDiagnostics, got %d"
                   label scenario (List.length rows))
          | None ->
              add_error errors
                (Printf.sprintf
                   "%s.scenario %S expected machineDiagnostics array" label
                   scenario))
      | Some code -> (
          let errors =
            errors |> require_int comparison [ "machineDiagnosticCount" ] 1
          in
          match list_path comparison [ "machineDiagnostics" ] with
          | Some [ row ] ->
              errors
              |> require_string row [ "code" ] code
              |> require_string row [ "location"; "comparisonState" ]
                   expected.comparison_state
              |> require_string row [ "location"; "comparisonResult" ]
                   expected.comparison_result
          | Some rows ->
              add_error errors
                (Printf.sprintf
                   "%s.scenario %S expected one machineDiagnostic, got %d"
                   label scenario (List.length rows))
          | None ->
              add_error errors
                (Printf.sprintf
                   "%s.scenario %S expected machineDiagnostics array" label
                   scenario))

let direct_comparison_known_scenarios =
  [
    "missing-managed-proof-reference";
    "managed-proof-byte-mismatch";
    "managed-proof-byte-match";
  ]

let direct_comparison_exact_scenario_count comparison =
  direct_comparison_known_scenarios
  |> List.fold_left
       (fun count scenario ->
         let errors =
           validate_direct_comparison_scenario_contract
             ~label:"raw-direct-comparison" scenario comparison []
         in
         if errors = [] then count + 1 else count)
       0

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
  | Some comparison ->
      let errors = errors @ validate_direct_comparison_raw comparison in
      let errors =
        match value_path json [ "manifest" ] with
        | Some manifest ->
            errors
            |> validate_direct_comparison_manifest_projection ~label:"manifest"
                 comparison manifest
            |> validate_direct_comparison_gate_projection ~label:"manifest"
                 comparison manifest
        | None -> errors
      in
      let errors =
        match string_path json [ "scenario" ] with
        | Some scenario ->
            validate_direct_comparison_scenario_contract ~label:"wrapper"
              scenario comparison errors
        | None -> errors
      in
      let exact_replay = errors = [] in
      (exact_replay, errors)
  | None -> (false, errors)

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
      let exact_replay, errors = validate_generated_invalid json in
      (Generated_invalid_profile, exact_replay, errors)
  | Proof_runner_wrapper ->
      let exact_replay, errors = validate_proof_runner_wrapper json in
      (Proof_runner_wrapper, exact_replay, errors)
  | Proof_runner_raw ->
      let errors = validate_proof_runner_raw json in
      let exact_replay =
        errors = [] && proof_runner_raw_exact_scenario_count json = 1
      in
      (Proof_runner_raw, exact_replay, errors)
  | Direct_comparison_wrapper ->
      let exact_replay, errors = validate_direct_comparison_wrapper json in
      (Direct_comparison_wrapper, exact_replay, errors)
  | Direct_comparison_raw ->
      let errors = validate_direct_comparison_raw json in
      let exact_replay =
        errors = [] && direct_comparison_exact_scenario_count json = 1
      in
      (Direct_comparison_raw, exact_replay, errors)
  | Unsupported -> (Unsupported, false, [])

let machine_diagnostic_count json =
  match classify json with
  | Generated_invalid_profile ->
      int_path json [ "diagnosticRoundtrip"; "observedDiagnosticCount" ]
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

let exact_replay_count result =
  result.files
  |> List.fold_left
       (fun count file ->
         if
           file.artifact_kind <> Unsupported
           && file.errors = [] && file.exact_replay
         then count + 1
         else count)
       0

let generic_replay_count result =
  result.files
  |> List.fold_left
       (fun count file ->
         if
           file.artifact_kind <> Unsupported
           && file.errors = [] && not file.exact_replay
         then count + 1
         else count)
       0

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
  let exact_count = exact_replay_count result in
  let generic_count = generic_replay_count result in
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
      ("totalFileCount", `Int (List.length result.files));
      ("supportedFileCount", `Int result.supported_count);
      ("validFileCount", `Int result.valid_count);
      ("invalidFileCount", `Int result.invalid_count);
      ("skippedFileCount", `Int result.skipped_count);
      ("unsupportedFileCount", `Int result.skipped_count);
      ("exactReplayCount", `Int exact_count);
      ("genericReplayCount", `Int generic_count);
      ("files", `List (List.map file_result_to_yojson result.files));
    ]

let to_string result = to_yojson result |> Yojson.Safe.to_string

let human_summary result =
  let header =
    Printf.sprintf
      "Replay summary: %s supported=%d valid=%d invalid=%d skippedJson=%d exactReplay=%d genericReplay=%d"
      (if has_errors result then "failed" else "ok")
      result.supported_count result.valid_count result.invalid_count
      result.skipped_count (exact_replay_count result)
      (generic_replay_count result)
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

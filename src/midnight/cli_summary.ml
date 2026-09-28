let field name = function
  | `Assoc fields -> Option.value (List.assoc_opt name fields) ~default:`Null
  | _ -> `Null

let string_field_or ~default name json =
  match field name json with `String value -> value | _ -> default

let bool_field_or ~default name json =
  match field name json with `Bool value -> value | _ -> default

let parse_manifest result =
  try Ok (Yojson.Safe.from_string result.Backend.artifact_manifest) with
  | Yojson.Json_error msg -> Error msg

let artifact_statuses ~output_dir =
  `Assoc
    [
      ( "manifest",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.midnight-artifacts.json" );
      ( "proofArtifactIndex",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.proof-artifacts.json" );
      ( "midnightAbi",
        Backend.artifact_sha256_status_json ~output_dir
          Backend.midnight_abi_artifact_name );
      ( "officialProofRunnerReplay",
        Backend.artifact_sha256_status_json ~output_dir
          Backend.official_proof_runner_replay_artifact_name );
      ( "directZkirComparison",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-comparison.json" );
      ( "diagnostics",
        Backend.artifact_sha256_status_json ~output_dir "diagnostics.json" );
      ( "officialDirectText",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-official-text.json" );
      ( "directZkirPlan",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-plan.json" );
      ( "directZkirBoundary",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-boundary.json" );
      ( "directZkirDraft",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-draft.json" );
      ( "directZkirWireProgram",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-wire-program.json" );
      ( "directZkirEncoderInput",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-encoder-input.json" );
      ( "directZkirOfficialEmitter",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-official-emitter.json" );
      ( "directZkirOfficialEmitterMap",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-official-emitter.map.json" );
      ( "directZkirRawPreview",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-raw-preview.json" );
      ( "directZkirRawEncoder",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-raw-encoder.json" );
      ( "directZkirRawText",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-raw-text.json" );
      ( "directZkirRawArtifact",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.direct-zkir-raw-artifact.json" );
      ( "midnightIr",
        Backend.artifact_sha256_status_json ~output_dir
          "contract.midnight-ir.json" );
      ( "contractCompact",
        Backend.artifact_sha256_status_json ~output_dir "contract.compact" );
    ]

let artifact_navigation =
  `Assoc
    [
      ("manifest", `String "contract.midnight-artifacts.json");
      ("proofArtifactIndex", `String "contract.proof-artifacts.json");
      ("midnightAbi", `String Backend.midnight_abi_artifact_name);
      ( "officialProofRunnerReplay",
        `String Backend.official_proof_runner_replay_artifact_name );
      ("directZkirComparison", `String "contract.direct-zkir-comparison.json");
      ("diagnostics", `String "diagnostics.json");
      ("officialDirectText", `String "contract.direct-zkir-official-text.json");
      ("directZkirPlan", `String "contract.direct-zkir-plan.json");
      ("directZkirBoundary", `String "contract.direct-zkir-boundary.json");
      ("directZkirDraft", `String "contract.direct-zkir-draft.json");
      ("directZkirWireProgram", `String "contract.direct-zkir-wire-program.json");
      ("directZkirEncoderInput", `String "contract.direct-zkir-encoder-input.json");
      ("directZkirOfficialEmitter", `String "contract.direct-zkir-official-emitter.json");
      ("directZkirOfficialEmitterMap", `String "contract.direct-zkir-official-emitter.map.json");
      ("directZkirRawPreview", `String "contract.direct-zkir-raw-preview.json");
      ("directZkirRawEncoder", `String "contract.direct-zkir-raw-encoder.json");
      ("directZkirRawText", `String "contract.direct-zkir-raw-text.json");
      ("directZkirRawArtifact", `String "contract.direct-zkir-raw-artifact.json");
      ("midnightIr", `String "contract.midnight-ir.json");
      ("contractCompact", `String "contract.compact");
      ("officialProofArtifactDirectory", `String "direct-zkir/official/");
      ("officialTextDirectory", `String "direct-zkir/official-text/");
      ("zkirDirectory", `String "zkir/");
      ("keysDirectory", `String "keys/");
      ("rawPreviewDirectory", `String "direct-zkir/raw-preview/");
      ("rawEncoderDirectory", `String "direct-zkir/raw-encoder/");
      ("rawTextCandidateDirectory", `String "direct-zkir/raw-text/");
      ("rawArtifactDirectory", `String "direct-zkir/raw-artifact/");
      ("machineSummaryField", `String "officialDirectProofRunnerMachine");
      ( "machineSummaryArtifacts",
        `List
          [
            `String "contract.midnight-artifacts.json";
            `String "contract.proof-artifacts.json";
          ] );
      ( "machineStatusPath",
        `String "officialDirectProofRunnerMachine.machineStatus" );
      ( "machineDiagnosticsPath",
        `String "officialDirectProofRunnerMachine.machineDiagnostics" );
      ( "machineDiagnosticCountPath",
        `String "officialDirectProofRunnerMachine.machineDiagnosticCount" );
      ( "externalContractDecisionPath",
        `String "officialDirectBackendReadiness.externalContractDecision" );
      ( "selectedContractEvidencePath",
        `String
          "officialDirectBackendReadiness.externalContractDecision.selectedContractEvidence"
      );
      ( "proofRunnerEvidencePath",
        `String
          "officialDirectBackendReadiness.externalContractDecision.selectedContractEvidence[contractKind=proof-runner-replay]"
      );
    ]

let manifest_string_list name json =
  match field name json with
  | `List rows ->
      List.filter_map (function `String value -> Some value | _ -> None) rows
  | _ -> []

(* Proof circuits come from the backend-computed manifest list when the
   manifest parses (present-but-empty is truthful: no proof circuits);
   only an unparsable manifest -- or a manifest without the field --
   falls back to IR circuit names. Statuses are live reads, so
   fallback rows can only report absence, never invented presence. *)
let proof_circuit_names result parsed_manifest =
  let ir_names =
    lazy
      (let ir = result.Backend.ir in
       List.map
         (fun (circuit : Midnight_ir.circuit) ->
           circuit.Midnight_ir.compact_name)
         ir.Midnight_ir.circuits)
  in
  match parsed_manifest with
  | Ok manifest -> (
      match field "proofCircuits" manifest with
      | `Null -> Lazy.force ir_names
      | _ -> manifest_string_list "proofCircuits" manifest)
  | Error _ -> Lazy.force ir_names

let official_proof_circuit_artifacts result parsed_manifest =
  let output_dir = result.Backend.output_dir in
  Backend.proof_artifact_statuses_json ~output_dir
    (proof_circuit_names result parsed_manifest)

let summary_json (result : Backend.compile_result) =
  let output_dir = result.output_dir in
  let parsed_manifest = parse_manifest result in
  match parsed_manifest with
  | Error msg ->
      `Assoc
        [
          ("format", `String "cabol-midnight-cli-summary");
          ("version", `Int 1);
          ("target", `String "MIDNIGHT-ZKIR-V1");
          ("outputDir", `String output_dir);
          ("manifestParseStatus", `String "invalid-json");
          ("manifestParseError", `String msg);
          ("artifactStatus", artifact_statuses ~output_dir);
          ("artifactNavigation", artifact_navigation);
          ( "officialProofCircuitArtifacts",
            official_proof_circuit_artifacts result parsed_manifest );
        ]
  | Ok manifest ->
      `Assoc
        [
          ("format", `String "cabol-midnight-cli-summary");
          ("version", `Int 1);
          ( "target",
            `String
              (string_field_or ~default:"MIDNIGHT-ZKIR-V1" "target"
                 manifest) );
          ("contract", field "contract" manifest);
          ("outputDir", `String output_dir);
          ( "backendMode",
            `String
              (string_field_or
                 ~default:(Backend.backend_mode_name Backend.default_backend_mode)
                 "backendMode" manifest) );
          ("backendModeStatus", field "backendModeStatus" manifest);
          ("effectiveBackendMode", field "effectiveBackendMode" manifest);
          ( "officialZkir",
            `Bool (bool_field_or ~default:false "officialZkir" manifest) );
          ( "rawZkirEmitted",
            `Bool (bool_field_or ~default:false "rawZkirEmitted" manifest) );
          ("proofSurface", field "proofSurface" manifest);
          ("diagnostics", field "diagnostics" manifest);
          ("artifactNavigation", artifact_navigation);
          ("artifactStatus", artifact_statuses ~output_dir);
          ( "officialDirectBackendReadiness",
            field "officialDirectBackendReadiness" manifest );
          ( "officialDirectTextArtifact",
            field "officialDirectTextArtifact" manifest );
          ("officialDirectText", field "officialDirectText" manifest);
          ( "officialDirectProofArtifacts",
            field "officialDirectProofArtifacts" manifest );
          ("proofFileDiscovery", field "proofFileDiscovery" manifest);
          ( "artifactStalenessSummary",
            field "artifactStalenessSummary" manifest );
          ( "officialDirectProofRunnerReplay",
            `Assoc
              [
                ( "artifact",
                  `String Backend.official_proof_runner_replay_artifact_name
                );
                ( "artifactStatus",
                  field "officialDirectProofRunnerReplayArtifactStatus"
                    manifest );
                ( "machineSummaryField",
                  `String "officialDirectProofRunnerMachine" );
                ( "machineSummaryArtifacts",
                  `List
                    [
                      `String "contract.midnight-artifacts.json";
                      `String "contract.proof-artifacts.json";
                    ] );
                ( "machineStatusPath",
                  `String "officialDirectProofRunnerMachine.machineStatus" );
                ( "machineDiagnosticsPath",
                  `String
                    "officialDirectProofRunnerMachine.machineDiagnostics" );
                ( "machineDiagnosticCountPath",
                  `String
                    "officialDirectProofRunnerMachine.machineDiagnosticCount"
                );
              ] );
          ( "officialDirectProofRunnerMachine",
            field "officialDirectProofRunnerMachine" manifest );
          ( "directZkirComparisonStatus",
            field "directZkirComparisonStatus" manifest );
          ( "directZkirHandoffStatus",
            field "directZkirHandoffStatus" manifest );
          ( "officialTextCandidateFileStatus",
            field "directZkirOfficialTextCandidateFileStatus" manifest );
          ( "officialIrSourceCandidateFileStatus",
            field "directZkirOfficialIrSourceCandidateFileStatus" manifest );
          ( "rawTextCandidateFileStatus",
            field "directZkirRawTextCandidateFileStatus" manifest );
          ( "rawPreviewFileStatus",
            field "directZkirRawPreviewFileStatus" manifest );
          ( "rawEncoderFileStatus",
            field "directZkirRawEncoderFileStatus" manifest );
          ( "rawArtifactFileStatus",
            field "directZkirRawArtifactFileStatus" manifest );
          ( "officialProofCircuitArtifacts",
            official_proof_circuit_artifacts result parsed_manifest );
          ( "redactionPolicy",
            `Assoc
              [
                ("summaryPayload", `String "public-artifact-metadata-only");
                ( "privateWitnessPayloads",
                  `String "not-present-in-cli-summary" );
                ( "replayInputPayloads",
                  `String "redacted-in-proof-runner-artifacts" );
                ( "runnerStdoutStderr",
                  `String "redacted-in-proof-runner-artifacts" );
              ] );
        ]

let to_string result = summary_json result |> Yojson.Safe.to_string

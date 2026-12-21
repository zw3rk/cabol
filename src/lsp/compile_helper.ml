(** Run the full CABOL → UPLC pipeline against in-memory content
    and return the textual UPLC plus the source-map JSON.

    Used by the LSP's [cabol.compileToUplc] executeCommand handler
    (P2 in the LSP roadmap). Keeps the LSP-facing surface small —
    callers see a single function — and isolates the pipeline glue
    from the LSP request plumbing.

    NOT a perfect mirror of [Cabol.compile_command]: there's no
    optimization level option here. The preview stays at O1 for
    readability. It does not follow [Optimization_level.default]
    (O3), so it is not "what cabol compile emits". The LSP does not
    re-run the full validator chain (it already does that in
    [Diagnostics.analyze_document] on each change). *)

open Cabol_common

(** Result of a successful compile. [uplc] is textual UPLC ready to
    drop into a [.uplc] file; [sourcemap] is the JSON Source Map V3
    payload. *)
type ok = {
  uplc : string;
  sourcemap : string;
}

type midnight_ok = {
  backend_mode : string;
  backend_mode_policy : string;
  compact : string;
  midnight_ir : string;
  midnight_abi : string;
  midnight_preview_summary : string;
  proof_plan : string;
  direct_zkir_plan : string;
  direct_zkir_boundary : string;
  direct_zkir_draft : string;
  direct_zkir_wire_program : string;
  direct_zkir_encoder_input : string;
  direct_zkir_official_emitter : string;
  direct_zkir_official_emitter_map : string;
  direct_zkir_official_text : string;
  direct_zkir_raw_preview : string;
  direct_zkir_raw_preview_maps : (string * string) list;
  direct_zkir_raw_preview_programs : (string * string) list;
  direct_zkir_raw_encoder : string;
  direct_zkir_raw_encoder_programs : (string * string) list;
  direct_zkir_raw_text_candidate : string;
  direct_zkir_raw_text_candidate_files : (string * string) list;
  direct_zkir_raw_text_candidate_maps : (string * string) list;
  direct_zkir_raw_artifact : string;
  direct_zkir_raw_artifact_files : (string * string) list;
  direct_zkir_raw_artifact_maps : (string * string) list;
  direct_zkir_comparison : string;
  diagnostics : Cabol_midnight.Midnight_ir.diagnostic list;
  diagnostics_json : string;
}

type error =
  | Parse_error of Cabol_parser.Parse.parse_error
  | Target_error of string
  | Cps_error of string
  | Codegen_error of string
  | Frontend_error of string
  (** Legacy flattened sibling-frontend failure (retained for
      machine-JSON compatibility); new code returns
      [Frontend_diagnostics] so the structured backend diagnostics —
      spans, codes, notes, help, related spans — survive. *)
  | Frontend_diagnostics of Cabol_backend.Diagnostic.t list
  | Midnight_diagnostics_error of
      Cabol_midnight.Checked_input.diagnostic list

let cardano_required_error =
  "cabol.compileToUplc requires COMPILER-TARGET. CARDANO-UPLC-V3; use cabol.compileToMidnight for MIDNIGHT-ZKIR-V1 documents."

let midnight_required_error =
  "cabol.compileToMidnight requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1; use cabol.compileToUplc for CARDANO-UPLC-V3 documents."


(** Sanitized internal-error text (Wave P0): bare payload for
    [Failure]/[Invalid_argument], fixed phrase otherwise — never a
    raw [Printexc.to_string] constructor dump to the editor. *)
let sanitize_internal_error = function
  | Failure msg -> "internal compiler error: " ^ msg
  | Invalid_argument msg -> "internal compiler error: " ^ msg
  | Assert_failure _ -> "internal compiler error: assertion failure"
  | _ -> "internal compiler error"

let error_to_machine_json err =
  let null_machine =
    [ "file", `Null; "line", `Null; "column", `Null; "code", `Null ]
  in
  let kind, msg, machine =
    match err with
    | Parse_error pe ->
        ( "parse",
          Printf.sprintf "%s:%d:%d %s" pe.Cabol_parser.Parse.filename
            pe.Cabol_parser.Parse.line pe.Cabol_parser.Parse.column
            pe.Cabol_parser.Parse.message,
          [
            "file", `String pe.Cabol_parser.Parse.filename;
            "line", `Int pe.Cabol_parser.Parse.line;
            "column", `Int pe.Cabol_parser.Parse.column;
            "code",
              (match pe.Cabol_parser.Parse.diagnostic_code with
              | Some code -> `String code
              | None -> `Null);
          ] )
    | Target_error m -> ("target", m, null_machine)
    | Cps_error m -> ("cps", m, null_machine)
    | Codegen_error m -> ("codegen", m, null_machine)
    | Frontend_error m -> ("frontend", m, null_machine)
    | Frontend_diagnostics ds ->
        let msg =
          ds
          |> List.map Cabol_backend.Diagnostic.to_string
          |> String.concat "\n"
        in
        let machine =
          match List.find_map (fun d -> d.Cabol_backend.Diagnostic.primary) ds with
          | Some p ->
              [
                ("file", `String p.Cabol_backend.Diagnostic.filename);
                ("line", `Int p.Cabol_backend.Diagnostic.line_start);
                ("column", `Int p.Cabol_backend.Diagnostic.col_start);
                ( "code",
                  (match ds with
                  | d :: _ -> `String d.Cabol_backend.Diagnostic.code
                  | [] -> `Null) );
              ]
          | None -> null_machine
        in
        ("frontend", msg, machine)
    | Midnight_diagnostics_error ds ->
        let msg =
          ds
          |> List.map (fun (d : Cabol_midnight.Checked_input.diagnostic) ->
                 Printf.sprintf "%s:%d:%d: [%s] %s" d.span.filename
                   d.span.line_start d.span.col_start d.code d.message)
          |> String.concat "\n"
        in
        let machine =
          match ds with
          | [] -> null_machine
          | d :: _ ->
              [
                "file", `String d.span.filename;
                "line", `Int d.span.line_start;
                "column", `Int d.span.col_start;
                "code", `String d.code;
              ]
        in
        ("frontend", msg, machine)
  in
  `Assoc ([ "stage", `String kind; "message", `String msg ] @ machine)

(* M23 seam: the LSP Midnight preview documents hand-build a degenerate
   variant of the Backend's manifest vocabulary, and their byte shape is
   pinned by test/lsp/test_compile_helper.ml (field names, status strings,
   artifact paths). The Backend's own serializers (backend.ml
   proof_file_discovery_json, artifact_staleness_summary_json,
   official_direct_proof_artifacts_json) are private and
   filesystem/output-dir coupled — they scan real artifacts — so the preview
   cannot be derived from them without adding preview-mode serializers to the
   backend API (a design decision on backend.mli, out of scope for a
   mechanical pass).

   Within that seam the hand-mirroring is kept to a minimum:
   - the preview status/mode vocabulary is bound once below;
   - artifact key/path pairs are derived from the Backend's published
     navigation vocabulary (Cabol_midnight.Cli_summary.artifact_navigation)
     wherever it carries the same value, so Backend-side renames propagate.
   What remains hand-mirrored: the officialArtifacts entries that have no
   navigation counterpart (contract.midnight-abi.json#proofPlan and
   contract.direct-zkir-{plan,boundary,draft,wire-program,encoder-input,
   official-emitter,official-emitter.map,raw-preview,raw-encoder,raw-text,
   raw-artifact}.json), and the shape of the all-preview/no-filesystem blocks
   themselves (proofFileDiscovery, artifactStalenessSummary,
   officialDirectProofArtifacts, officialDirectProofRunnerMachine). *)

(* LSP-preview lifecycle status vocabulary. Single copies so the strings
   cannot drift apart within the preview documents. *)
let lsp_preview_mode = "lsp-in-memory"
let status_not_requested = "not-requested"
let status_not_written = "not-written-lsp-preview"
let status_not_scanned = "not-scanned-lsp-preview"
let status_not_invoked = "not-invoked-lsp-preview"
let status_not_run = "not-run-lsp-preview"
let status_not_generated = "not-generated-lsp-preview"
let status_not_evaluated = "not-evaluated-lsp-preview"

let midnight_preview_toolchain_manifest =
  `Assoc
    [
      ("status", `String status_not_requested);
      ( "message",
        `String
          "Compact toolchain invocation is disabled for in-memory LSP Midnight preview." );
    ]

let midnight_preview_output_dir =
  Filename.concat (Filename.get_temp_dir_name ())
    "__cabol_lsp_midnight_preview_no_artifacts__"

let json_or_null text =
  try Yojson.Safe.from_string text with _ -> `Null

let json_field name = function
  | `Assoc fields -> Option.value (List.assoc_opt name fields) ~default:`Null
  | _ -> `Null

(* M23: the Backend publishes its artifact key/path vocabulary once, in
   Cli_summary.artifact_navigation; the preview derives from it instead of
   carrying a second hand-maintained copy. *)
let navigation_json name =
  match json_field name Cabol_midnight.Cli_summary.artifact_navigation with
  | `Null -> invalid_arg ("Cli_summary.artifact_navigation is missing " ^ name)
  | value -> value

let navigation_string name =
  match navigation_json name with
  | `String value -> value
  | _ -> invalid_arg ("Cli_summary.artifact_navigation: " ^ name ^ " is not a string")

let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let json_string_list_field name json =
  match json_field name json with
  | `List values ->
      values
      |> List.filter_map (function `String value -> Some value | _ -> None)
  | _ -> []

let path_list_json files =
  files |> List.map fst |> string_list_json

let midnight_preview_artifact_status_json path =
  `Assoc
    [
      ("path", `String path);
      ("present", `Bool false);
      ("byteLength", `Null);
      ("nonEmpty", `Bool false);
      ("contentDigest", `Null);
      ("digestAlgorithm", `Null);
      ("status", `String status_not_written);
      ("filesystemArtifactsWritten", `Bool false);
      ("toolchainInvoked", `Bool false);
    ]

let midnight_preview_artifact_statuses_json =
  `Assoc
    [
      ( "manifest",
        midnight_preview_artifact_status_json
          (navigation_string "manifest") );
      ( "proofArtifactIndex",
        midnight_preview_artifact_status_json
          (navigation_string "proofArtifactIndex") );
      ( "midnightAbi",
        midnight_preview_artifact_status_json
          Cabol_midnight.Backend.midnight_abi_artifact_name );
      ( "officialProofRunnerReplay",
        midnight_preview_artifact_status_json
          Cabol_midnight.Backend.official_proof_runner_replay_artifact_name );
      ( "directZkirComparison",
        midnight_preview_artifact_status_json
          (navigation_string "directZkirComparison") );
      ( "diagnostics",
        midnight_preview_artifact_status_json
          (navigation_string "diagnostics") );
      ( "officialDirectText",
        midnight_preview_artifact_status_json
          (navigation_string "officialDirectText") );
    ]

let midnight_preview_proof_file_discovery_json ~backend_mode ~proof_circuits =
  let managed_path circuit suffix =
    Printf.sprintf "%s/%s.%s"
      (if suffix = "prover" || suffix = "verifier" then "keys" else "zkir")
      circuit suffix
  in
  let preview_status =
    `Assoc
      [
        ("status", `String status_not_written);
        ("filesystemArtifactsWritten", `Bool false);
        ("toolchainInvoked", `Bool false);
      ]
  in
  let managed_file circuit role status_field suffix =
    let path = managed_path circuit suffix in
    `Assoc
      [
        ("role", `String role);
        ("path", `String path);
        ("statusPath", `String ("proofArtifactStatus.*." ^ status_field));
        ("artifactStatus", preview_status);
      ]
  in
  let official_file circuit role status_field suffix =
    let path =
      Cabol_midnight.Backend.official_direct_artifact_path circuit suffix
    in
    `Assoc
      [
        ("role", `String role);
        ("path", `String path);
        ( "statusPath",
          `String ("officialDirectProofArtifacts.circuits.*." ^ status_field)
        );
        ("artifactStatus", preview_status);
      ]
  in
  let managed_circuit circuit =
    `Assoc
      [
        ("circuit", `String circuit);
        ("artifactRoot", `String "zkir/");
        ("keyRoot", `String "keys/");
        ( "files",
          `List
            [
              managed_file circuit "managed-text-zkir" "zkir" "zkir";
              managed_file circuit "managed-binary-zkir" "bzkir" "bzkir";
              managed_file circuit "managed-prover-key" "proverKey" "prover";
              managed_file circuit "managed-verifier-key" "verifierKey"
                "verifier";
            ] );
      ]
  in
  let official_circuit circuit =
    `Assoc
      [
        ("circuit", `String circuit);
        ("artifactRoot", `String "direct-zkir/official/");
        ( "files",
          `List
            [
              official_file circuit "official-text-zkir" "textZkir" "zkir";
              official_file circuit "official-binary-zkir" "binaryZkir" "bzkir";
              official_file circuit "official-prover-key" "proverKey" "prover";
              official_file circuit "official-verifier-key" "verifierKey"
                "verifier";
              official_file circuit "official-zkir-source-map" "sourceMap"
                "zkir.map.json";
            ] );
      ]
  in
  `Assoc
    [
      ("format", `String "cabol-lsp-midnight-proof-file-discovery-preview");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ( "backendMode",
        `String (Cabol_midnight.Backend.backend_mode_name backend_mode) );
      ("previewMode", `String lsp_preview_mode);
      ("filesystemArtifactsWritten", `Bool false);
      ("officialToolchainInvoked", `Bool false);
      ("manifest", `String (navigation_string "manifest"));
      ("proofArtifactIndex", `String (navigation_string "proofArtifactIndex"));
      ("midnightAbi", `String Cabol_midnight.Backend.midnight_abi_artifact_name);
      ( "proofRunnerReplay",
        `String Cabol_midnight.Backend.official_proof_runner_replay_artifact_name
      );
      ("proofArtifactsRequired", `Bool (proof_circuits <> []));
      ("proofCircuitCount", `Int (List.length proof_circuits));
      ("proofCircuits", string_list_json proof_circuits);
      ( "managedCompactArtifacts",
        `Assoc
          [
            ("artifactRoot", `String "zkir/");
            ("keyRoot", `String "keys/");
            ("statusPath", `String "proofArtifactStatus");
            ( "circuits",
              `List (List.map managed_circuit proof_circuits) );
          ] );
      ( "officialDirectArtifacts",
        `Assoc
          [
            ("artifactRoot", `String "direct-zkir/official/");
            ("statusPath", `String "officialDirectProofArtifacts");
            ("lifecycleStatus", `String status_not_written);
            ( "circuits",
              `List (List.map official_circuit proof_circuits) );
          ] );
      ( "officialDirectProofRunner",
        `Assoc
          [
            ( "replayArtifact",
              `String
                Cabol_midnight.Backend.official_proof_runner_replay_artifact_name
            );
            ( "machineSummaryPath",
              `String "officialDirectProofRunnerMachine" );
            ( "machineStatusPath",
              `String "officialDirectProofRunnerMachine.machineStatus" );
            ( "machineDiagnosticsPath",
              `String "officialDirectProofRunnerMachine.machineDiagnostics" );
            ( "machineDiagnosticCountPath",
              `String
                "officialDirectProofRunnerMachine.machineDiagnosticCount" );
          ] );
    ]

let midnight_preview_artifact_staleness_summary_json ~backend_mode
    ~proof_circuits =
  let not_scanned_family ~family ?status_path ?status_paths
      ?manifest_status_paths ?artifact_root ?artifact_roots
      ?(toolchain_status = None) ~stale_detection_status ~digest_binding () =
    `Assoc
      ([
         ("family", `String family);
         ("staleDetectionStatus", `String stale_detection_status);
         ("digestBinding", `String digest_binding);
         ("staleArtifactScanStatus", `String status_not_scanned);
         ("filesystemScanPerformed", `Bool false);
         ("confirmedStaleArtifactCount", `Int 0);
         ("confirmedStaleArtifacts", `List []);
         ("potentiallyStaleArtifactCount", `Int 0);
         ("potentiallyStaleArtifacts", `List []);
       ]
      @
      (match status_path with
      | Some value -> [ ("statusPath", `String value) ]
      | None -> [])
      @
      (match status_paths with
      | Some values -> [ ("statusPaths", string_list_json values) ]
      | None -> [])
      @
      (match manifest_status_paths with
      | Some values -> [ ("manifestStatusPaths", string_list_json values) ]
      | None -> [])
      @
      (match artifact_root with
      | Some value -> [ ("artifactRoot", `String value) ]
      | None -> [])
      @
      (match artifact_roots with
      | Some values -> [ ("artifactRoots", string_list_json values) ]
      | None -> [])
      @
      (match toolchain_status with
      | Some value -> [ ("toolchainStatus", `String value) ]
      | None -> []))
  in
  let compact =
    not_scanned_family ~family:"compact-managed-artifacts"
      ~status_path:"proofArtifactStatus"
      ~artifact_roots:[ "zkir/"; "keys/" ]
      ~toolchain_status:(Some status_not_invoked)
      ~stale_detection_status:status_not_scanned
      ~digest_binding:"external-tool-owned-not-cabol-digest-bound" ()
  in
  let candidate =
    not_scanned_family ~family:"candidate-direct-artifacts"
      ~manifest_status_paths:
        [
          "directZkirArtifactStatus";
          "directZkirRawPreviewFileStatus";
          "directZkirRawEncoderFileStatus";
          "directZkirOfficialTextCandidateFileStatus";
          "directZkirOfficialIrSourceCandidateFileStatus";
          "directZkirRawTextCandidateFileStatus";
          "directZkirRawArtifactFileStatus";
        ]
      ~artifact_roots:
        [
          "direct-zkir/raw-preview/";
          "direct-zkir/raw-encoder/";
          "direct-zkir/raw-text/";
          "direct-zkir/raw-artifact/";
          "direct-zkir/official-text/";
        ]
      ~stale_detection_status:status_not_scanned
      ~digest_binding:"cabol-rendered-expected-content-md5" ()
  in
  let official =
    not_scanned_family ~family:"official-direct-artifacts"
      ~status_path:"officialDirectProofArtifacts"
      ~artifact_root:"direct-zkir/official/"
      ~stale_detection_status:status_not_scanned
      ~digest_binding:"trusted-current-compile-official-artifact-list" ()
  in
  `Assoc
    [
      ("format", `String "cabol-lsp-midnight-artifact-staleness-preview");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ( "backendMode",
        `String (Cabol_midnight.Backend.backend_mode_name backend_mode) );
      ("previewMode", `String lsp_preview_mode);
      ("filesystemScanPerformed", `Bool false);
      ("filesystemArtifactsWritten", `Bool false);
      ("officialToolchainInvoked", `Bool false);
      ("proofArtifactsRequired", `Bool (proof_circuits <> []));
      ("proofCircuitCount", `Int (List.length proof_circuits));
      ("proofCircuits", string_list_json proof_circuits);
      ("familyCount", `Int 3);
      ("confirmedStaleArtifactsPresent", `Bool false);
      ("confirmedStaleArtifactCount", `Int 0);
      ("confirmedStaleArtifacts", `List []);
      ("potentiallyStaleArtifactsPresent", `Bool false);
      ("potentiallyStaleArtifactCount", `Int 0);
      ("potentiallyStaleArtifacts", `List []);
      ("staleOrPotentiallyStaleArtifactsPresent", `Bool false);
      ("families", `List [ compact; candidate; official ]);
      ("compactManagedArtifacts", compact);
      ("candidateDirectArtifacts", candidate);
      ("officialDirectArtifacts", official);
      ( "redactionPolicy",
        `String "public-artifact-metadata-only-no-private-payloads" );
    ]

let midnight_preview_official_direct_proof_artifacts_json ~backend_mode
    ~backend_readiness ~proof_circuits =
  let tool_status =
    `Assoc
      [
        ("status", `String status_not_invoked);
        ("filesystemArtifactsWritten", `Bool false);
        ("toolchainInvoked", `Bool false);
        ("versionProbeStatus", `String status_not_run);
      ]
  in
  let preview_artifact_status artifact_kind path =
    `Assoc
      [
        ("artifactKind", `String artifact_kind);
        ("generationStatus", `String status_not_generated);
        ("trustedForCurrentCompile", `Bool false);
        ("stale", `Bool false);
        ("failurePhase", `Null);
        ("path", `String path);
        ("present", `Bool false);
        ("byteLength", `Null);
        ("nonEmpty", `Bool false);
        ("contentDigest", `Null);
        ("digestAlgorithm", `Null);
        ("filesystemArtifactsWritten", `Bool false);
        ("toolchainInvoked", `Bool false);
      ]
  in
  let circuit_artifacts circuit =
    `Assoc
      [
        ("circuit", `String circuit);
        ( "textZkir",
          preview_artifact_status "official-text-zkir"
            (Cabol_midnight.Backend.official_direct_artifact_path circuit
               "zkir") );
        ( "binaryZkir",
          preview_artifact_status "official-binary-zkir"
            (Cabol_midnight.Backend.official_direct_artifact_path circuit
               "bzkir") );
        ( "proverKey",
          preview_artifact_status "official-prover-key"
            (Cabol_midnight.Backend.official_direct_artifact_path circuit
               "prover") );
        ( "verifierKey",
          preview_artifact_status "official-verifier-key"
            (Cabol_midnight.Backend.official_direct_artifact_path circuit
               "verifier") );
        ( "sourceMap",
          preview_artifact_status "official-zkir-source-map"
            (Cabol_midnight.Backend.official_direct_artifact_path circuit
               "zkir.map.json") );
      ]
  in
  `Assoc
    [
      ( "format",
        `String "cabol-lsp-midnight-official-direct-proof-artifacts-preview"
      );
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("manifestField", `String "officialDirectProofArtifacts");
      ( "backendMode",
        `String (Cabol_midnight.Backend.backend_mode_name backend_mode) );
      ( "requestedMode",
        `String (Cabol_midnight.Backend.backend_mode_name backend_mode) );
      ("previewMode", `String lsp_preview_mode);
      ("status", `String status_not_written);
      ("failurePhase", `Null);
      ( "machineStatus",
        `Assoc
          [
            ("phase", `String "artifact-lifecycle");
            ("code", `String status_not_scanned);
            ("status", `String status_not_scanned);
            ("outcome", `String "preview-only-no-filesystem-scan");
          ] );
      ("machineDiagnostics", `List []);
      ("machineDiagnosticCount", `Int 0);
      ("filesystemArtifactsWritten", `Bool false);
      ("officialToolchainInvoked", `Bool false);
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("officialDirectSuccessPromoted", `Bool false);
      ("artifactRoot", `String "direct-zkir/official/");
      ( "officialDirectGenerationDecision",
        json_field "officialDirectGenerationDecision" backend_readiness );
      ( "generationStrategy",
        `String "preview-only-no-official-proof-tool-invocation" );
      ("toolDelegationConfigured", `Bool false);
      ("toolName", `Null);
      ("toolCommand", `Null);
      ("toolAvailable", `Bool false);
      ("toolDiscoveryStatus", `String status_not_run);
      ("toolContractStatus", `String status_not_evaluated);
      ("toolVersionProbeArgument", `String "--version");
      ("toolVersionProbeStatus", `String status_not_run);
      ("toolInvocationStatus", `String status_not_invoked);
      ("toolVersion", `Null);
      ("officialProofToolContract", tool_status);
      ("officialProofRunnerStatus", `String status_not_run);
      ("officialProofRunnerReadyForReplay", `Bool false);
      ("officialProofRunnerSuccessTrusted", `Bool false);
      ("officialProofRunnerBlockers", `List []);
      ("externalProofToolLifecycleImplemented", `Bool true);
      ("externalProofToolLifecycleStatus", `String status_not_run);
      ("externalProofToolInvoked", `Bool false);
      ("externalProofToolSucceeded", `Bool false);
      ( "externalProofToolArtifactValidationStatus",
        `String status_not_run );
      ("generatedOfficialProofArtifacts", `List []);
      ("delegatedProofArtifactsTrusted", `Bool false);
      ("externalProofToolLifecycle", tool_status);
      ("staleArtifactCount", `Int 0);
      ("staleArtifacts", `List []);
      ("staleArtifactsPresent", `Bool false);
      ("staleArtifactScanStatus", `String status_not_scanned);
      ( "officialSerializerContractStatus",
        json_field "officialSerializerContractStatus" backend_readiness );
      ( "officialSerializerBlockers",
        json_field "officialSerializerBlockers" backend_readiness );
      ( "requiredArtifacts",
        string_list_json
          [ "textZkir"; "binaryZkir"; "proverKey"; "verifierKey"; "sourceMap" ]
      );
      ("circuitCount", `Int (List.length proof_circuits));
      ("circuits", `List (List.map circuit_artifacts proof_circuits));
      ("blockers", `List []);
      ( "message",
        `String
          "LSP preview only: official direct proof artifacts are planned but not written, scanned, generated, or trusted." );
      ( "redactionPolicy",
        `String "public-artifact-metadata-only-no-private-payloads" );
    ]

let midnight_preview_summary_json ~contract_name ~backend_mode ~backend_mode_policy
    ~midnight_abi ~direct_zkir_plan ~direct_zkir_official_text
    ~direct_zkir_raw_preview_maps ~direct_zkir_raw_preview_programs
    ~direct_zkir_raw_encoder_programs ~direct_zkir_raw_text_candidate_files
    ~direct_zkir_raw_text_candidate_maps ~direct_zkir_raw_artifact_files
    ~direct_zkir_raw_artifact_maps ~direct_zkir_comparison ~diagnostics_json =
  let backend_mode_policy_json = json_or_null backend_mode_policy in
  let midnight_abi_json = json_or_null midnight_abi in
  let direct_zkir_plan_json = json_or_null direct_zkir_plan in
  let direct_zkir_official_text_json = json_or_null direct_zkir_official_text in
  let direct_zkir_comparison_json = json_or_null direct_zkir_comparison in
  let diagnostics = json_or_null diagnostics_json in
  let proof_circuits =
    json_field "proofPlan" midnight_abi_json
    |> json_string_list_field "proofCircuits"
  in
  let backend_readiness_json =
    Cabol_midnight.Backend.official_direct_backend_readiness_json ~backend_mode
      direct_zkir_official_text_json
  in
  `Assoc
    [
      ("format", `String "cabol-lsp-midnight-preview-summary");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("contract", `String contract_name);
      ( "backendMode",
        `String (Cabol_midnight.Backend.backend_mode_name backend_mode) );
      ("backendModePolicy", backend_mode_policy_json);
      ("backendReadiness", backend_readiness_json);
      ("previewMode", `String lsp_preview_mode);
      ("filesystemArtifactsWritten", `Bool false);
      ("officialToolchainInvoked", `Bool false);
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ( "contractInterface",
        json_field "contractInterface" midnight_abi_json );
      ( "inputAdapterContract",
        json_field "inputAdapterContract" midnight_abi_json );
      ("proofPlan", json_field "proofPlan" midnight_abi_json);
      ( "directZkirEligibility",
        json_field "directZkirEligibility" direct_zkir_plan_json );
      ( "officialDirectText",
        Cabol_midnight.Direct_zkir_emit.official_text_summary_json
          direct_zkir_official_text_json );
      ("artifactNavigation", Cabol_midnight.Cli_summary.artifact_navigation);
      ("artifactStatus", midnight_preview_artifact_statuses_json);
      ( "officialArtifacts",
        `Assoc
          [
            ("midnightAbi", `String (navigation_string "midnightAbi"));
            ("proofPlan", `String "contract.midnight-abi.json#proofPlan");
            ("directZkirPlan", `String "contract.direct-zkir-plan.json");
            ( "directZkirBoundary",
              `String "contract.direct-zkir-boundary.json" );
            ("directZkirDraft", `String "contract.direct-zkir-draft.json");
            ( "directZkirWireProgram",
              `String "contract.direct-zkir-wire-program.json" );
            ( "directZkirEncoderInput",
              `String "contract.direct-zkir-encoder-input.json" );
            ( "officialDirectEmitter",
              `String "contract.direct-zkir-official-emitter.json" );
            ( "officialDirectEmitterMap",
              `String "contract.direct-zkir-official-emitter.map.json" );
            ( "officialDirectText",
              `String (navigation_string "officialDirectText") );
            ( "directZkirRawPreview",
              `String "contract.direct-zkir-raw-preview.json" );
            ("directZkirRawEncoder", `String "contract.direct-zkir-raw-encoder.json");
            ( "directZkirRawTextCandidate",
              `String "contract.direct-zkir-raw-text.json" );
            ("directZkirRawArtifact", `String "contract.direct-zkir-raw-artifact.json");
            ( "directZkirComparison",
              `String (navigation_string "directZkirComparison") );
            ( "proofArtifactIndex",
              `String (navigation_string "proofArtifactIndex") );
            ( "officialProofRunnerReplay",
              `String (navigation_string "officialProofRunnerReplay") );
            ("diagnostics", `String (navigation_string "diagnostics"));
            ("manifest", `String (navigation_string "manifest"));
            ( "officialProofArtifactDirectory",
              `String (navigation_string "officialProofArtifactDirectory") );
            ( "rawPreviewDirectory",
              `String (navigation_string "rawPreviewDirectory") );
            ( "rawEncoderDirectory",
              `String (navigation_string "rawEncoderDirectory") );
            ( "rawTextCandidateDirectory",
              `String (navigation_string "rawTextCandidateDirectory") );
            ( "rawArtifactDirectory",
              `String (navigation_string "rawArtifactDirectory") );
          ] );
      ( "previewSidecars",
        `Assoc
          [
            ("rawPreviewMaps", path_list_json direct_zkir_raw_preview_maps);
            ( "rawPreviewPrograms",
              path_list_json direct_zkir_raw_preview_programs );
            ("rawEncoderPrograms", path_list_json direct_zkir_raw_encoder_programs);
            ( "rawTextCandidateFiles",
              path_list_json direct_zkir_raw_text_candidate_files );
            ( "rawTextCandidateMaps",
              path_list_json direct_zkir_raw_text_candidate_maps );
            ("rawArtifactFiles", path_list_json direct_zkir_raw_artifact_files);
            ("rawArtifactMaps", path_list_json direct_zkir_raw_artifact_maps);
          ] );
      ( "previewSidecarCounts",
        `Assoc
          [
            ( "rawPreviewMapCount",
              `Int (List.length direct_zkir_raw_preview_maps) );
            ( "rawPreviewProgramCount",
              `Int (List.length direct_zkir_raw_preview_programs) );
            ( "rawEncoderProgramCount",
              `Int (List.length direct_zkir_raw_encoder_programs) );
            ( "rawTextCandidateFileCount",
              `Int (List.length direct_zkir_raw_text_candidate_files) );
            ( "rawTextCandidateMapCount",
              `Int (List.length direct_zkir_raw_text_candidate_maps) );
            ( "rawArtifactFileCount",
              `Int (List.length direct_zkir_raw_artifact_files) );
            ( "rawArtifactMapCount",
              `Int (List.length direct_zkir_raw_artifact_maps) );
          ] );
      ( "officialProofArtifacts",
        `Assoc
          [
            ("status", `String status_not_written);
            ("filesystemArtifactsWritten", `Bool false);
            ("toolchainInvoked", `Bool false);
            ("artifactDirectory", `String "direct-zkir/official/");
            ( "requiredArtifacts",
              string_list_json [ ".bzkir"; ".prover"; ".verifier" ] );
          ] );
      ( "proofFileDiscovery",
        midnight_preview_proof_file_discovery_json ~backend_mode
          ~proof_circuits );
      ( "artifactStalenessSummary",
        midnight_preview_artifact_staleness_summary_json ~backend_mode
          ~proof_circuits );
      ( "officialDirectProofArtifacts",
        midnight_preview_official_direct_proof_artifacts_json ~backend_mode
          ~backend_readiness:backend_readiness_json ~proof_circuits );
      ( "officialProofRunnerReplay",
        `Assoc
          [
            ("status", `String status_not_run);
            ("artifact", `String (navigation_string "officialProofRunnerReplay"));
            ("toolchainInvoked", `Bool false);
            ( "artifactStatus",
              `Assoc
                [
                  ("status", `String status_not_written);
                  ("filesystemArtifactsWritten", `Bool false);
                  ("toolchainInvoked", `Bool false);
                ] );
            ( "machineSummaryField",
              `String (navigation_string "machineSummaryField") );
            ( "machineSummaryArtifacts",
              navigation_json "machineSummaryArtifacts" );
            ( "machineStatusPath",
              `String (navigation_string "machineStatusPath") );
            ( "machineDiagnosticsPath",
              `String (navigation_string "machineDiagnosticsPath") );
            ( "machineDiagnosticCountPath",
              `String (navigation_string "machineDiagnosticCountPath") );
          ] );
      ( "officialDirectProofRunnerMachine",
        `Assoc
          [
            ("format", `String "cabol-official-proof-runner-machine-summary");
            ("version", `Int 1);
            ("target", `String "MIDNIGHT-ZKIR-V1");
            ("backendMode", `String "experimental-direct-handoff");
            ("artifact", `String (navigation_string "officialProofRunnerReplay"));
            ( "artifactStatus",
              `Assoc
                [
                  ("status", `String status_not_written);
                  ("filesystemArtifactsWritten", `Bool false);
                  ("toolchainInvoked", `Bool false);
                ] );
            ( "machineStatus",
              `Assoc
                [
                  ("phase", `String "proof-runner");
                  ("code", `String status_not_run);
                  ("status", `String status_not_run);
                  ("outcome", `String "blocked-before-runner-invocation");
                  ("readyForReplay", `Bool false);
                  ("proofGenerationInvoked", `Bool false);
                  ("verificationInvoked", `Bool false);
                  ("proofRunnerSucceeded", `Bool false);
                ] );
            ("machineDiagnostics", `List []);
            ("machineDiagnosticCount", `Int 0);
            ( "redactionStatus",
              `String
                "replay-input-payloads-and-runner-stdout-stderr-redacted" );
          ] );
      ( "diagnostics",
        `Assoc
          [
            ("artifact", `String (navigation_string "diagnostics"));
            ( "machineDiagnosticCount",
              json_field "machineDiagnosticCount" diagnostics );
            ("machineDiagnostics", json_field "machineDiagnostics" diagnostics);
          ] );
      ( "comparisonDiagnostics",
        `Assoc
          [
            ("artifact", `String (navigation_string "directZkirComparison"));
            ( "machineDiagnosticCount",
              json_field "machineDiagnosticCount" direct_zkir_comparison_json );
            ( "machineDiagnostics",
              json_field "machineDiagnostics" direct_zkir_comparison_json );
          ] );
      ( "redactionPolicy",
        `Assoc
          [
            ("privateValues", `String "not-returned");
            ("rawRunnerLogs", `String "not-produced-by-lsp-preview");
            ("summary", `String "public-metadata-and-in-memory-preview-only");
          ] );
    ]
  |> Cabol_midnight.Midnight_ir.pp_json

let compile_to_uplc ~filename content : (ok, error) result =
  let frontend = Frontend_adapter.frontend_of_filename filename in
  if not (Frontend_adapter.is_cabol frontend) then
    match Frontend_adapter.compile_to_uplc frontend ~filename content with
    | Ok (uplc, sourcemap) -> Ok { uplc; sourcemap }
    | Error diags -> Error (Frontend_diagnostics diags)
  else
  match Cabol_parser.Parse.parse_string ~filename content with
  | Error err -> Error (Parse_error err)
  | Ok program ->
    if program.environment.node.compiler_target <> Cabol_common.Ast.CardanoUplcV3
    then Error (Target_error cardano_required_error)
    else begin
      let policy =
        Cabol_common.Check_policy.merge
          ~cli:Cabol_common.Check_policy.empty_cli
          ~source:program.environment.node.check_directives
      in
      (try
             (* O1 + pretty map: LSP preview readability. *)
             let base = Cabol_backend.Backend_config.default () in
             let config : Cabol_backend.Backend_config.t =
               {
                 base with
                 optimization = Cabol_common.Optimization_level.O1;
                 pretty = true;
                 validate_semantics = false;
                 emit_source_map = true;
                 language_id = "cabol";
               }
             in
             let outcome = Cabol_cir.compile ~source_path:filename ~policy config program in
             (match outcome with
              | Error diags ->
                  Error
                    (Cps_error
                       (diags
                        |> List.map Cabol_backend.Diagnostic.to_string
                        |> String.concat "\n"))
              | Ok outcome -> (
                  match outcome.artifacts with
                  | None ->
                      let msg =
                        outcome.diagnostics
                        |> List.map Cabol_backend.Diagnostic.to_string
                        |> String.concat "; "
                      in
                      Error
                        (Codegen_error
                           (if msg = "" then "backend compile failed" else msg))
                  | Some artifacts -> (
                      match artifacts.source_map_v3 with
                      | Some sourcemap ->
                          Ok { uplc = artifacts.uplc_text;
                               sourcemap = Cabol_common.Check_policy.annotate_json sourcemap policy }
                      | None ->
                          Error
                            (Codegen_error
                               "backend compile succeeded without source map"))))
       with
       | Failure msg -> Error (Codegen_error msg)
       | exn -> Error (Codegen_error (sanitize_internal_error exn)))
    end

(** Render every LSP Midnight preview artifact from one prepared
    [Midnight_ir.t]. Shared by the CABOL route (which lowers the
    parsed program itself) and the sibling routes (which admit
    through [Product_service]), so all five languages return the
    identical preview schema. *)
let midnight_ok_of_ir ir =
        let backend_mode = Cabol_midnight.Backend.Experimental_direct_handoff in
        let backend_mode_policy =
          Cabol_midnight.Midnight_ir.pp_json
            (Cabol_midnight.Backend.backend_mode_policy_json backend_mode)
        in
        let compact = Cabol_midnight.Compact_gen.render ir in
        let midnight_ir =
          Cabol_midnight.Midnight_ir.pp_json
            (Cabol_midnight.Midnight_ir.to_yojson ir)
        in
        let proof_plan =
          Cabol_midnight.Midnight_ir.pp_json
            (Cabol_midnight.Backend.proof_plan_json ir)
        in
        let midnight_abi =
          Cabol_midnight.Backend.midnight_abi ~backend_mode ir
        in
        let direct_zkir_plan = Cabol_midnight.Direct_zkir_plan.render ir in
        let direct_zkir_boundary =
          Cabol_midnight.Direct_zkir_boundary.render ir
        in
        let direct_zkir_draft = Cabol_midnight.Direct_zkir_draft.render ir in
        let direct_zkir_wire_program =
          Cabol_midnight.Direct_zkir_wire_program.render ir
        in
        let direct_zkir_encoder_input =
          Cabol_midnight.Direct_zkir_encoder_input.render ir
        in
        let direct_zkir_official_emitter =
          Cabol_midnight.Direct_zkir_emit.render ir
        in
        let direct_zkir_official_emitter_map =
          Cabol_midnight.Direct_zkir_emit.render_map ir
        in
        let direct_zkir_official_text =
          Cabol_midnight.Direct_zkir_emit.render_official_text ir
        in
        let direct_zkir_raw_preview =
          Cabol_midnight.Direct_zkir_raw_preview.render ir
        in
        let direct_zkir_raw_preview_maps =
          Cabol_midnight.Direct_zkir_raw_preview.preview_map_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_preview_programs =
          Cabol_midnight.Direct_zkir_raw_preview.preview_program_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_encoder =
          Cabol_midnight.Direct_zkir_raw_encoder.render ir
        in
        let direct_zkir_raw_encoder_programs =
          Cabol_midnight.Direct_zkir_raw_encoder.encoder_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_text_candidate =
          Cabol_midnight.Direct_zkir_raw_text.render ir
        in
        let direct_zkir_raw_text_candidate_files =
          Cabol_midnight.Direct_zkir_raw_text.candidate_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_text_candidate_maps =
          Cabol_midnight.Direct_zkir_raw_text.candidate_map_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_artifact =
          Cabol_midnight.Direct_zkir_raw_artifact.render ir
        in
        let direct_zkir_raw_artifact_files =
          Cabol_midnight.Direct_zkir_raw_artifact.artifact_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_artifact_maps =
          Cabol_midnight.Direct_zkir_raw_artifact.artifact_map_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_comparison =
          Cabol_midnight.Direct_zkir_comparison.render
            ~output_dir:midnight_preview_output_dir
            ~toolchain_manifest:midnight_preview_toolchain_manifest
            ~sidecar_status_mode:`In_memory
            ~proof_circuits:(Cabol_midnight.Backend.proof_circuits ir)
            ir
        in
        let diagnostics_json =
          Cabol_midnight.Backend.diagnostics_json
            ~contract_name:ir.Cabol_midnight.Midnight_ir.contract_name
            ~backend_mode ir.diagnostics
        in
        let midnight_preview_summary =
          midnight_preview_summary_json
            ~contract_name:ir.Cabol_midnight.Midnight_ir.contract_name
            ~backend_mode ~backend_mode_policy ~midnight_abi ~direct_zkir_plan
            ~direct_zkir_official_text ~direct_zkir_raw_preview_maps
            ~direct_zkir_raw_preview_programs ~direct_zkir_raw_encoder_programs
            ~direct_zkir_raw_text_candidate_files
            ~direct_zkir_raw_text_candidate_maps ~direct_zkir_raw_artifact_files
            ~direct_zkir_raw_artifact_maps ~direct_zkir_comparison
            ~diagnostics_json
        in
  {
            backend_mode = Cabol_midnight.Backend.backend_mode_name backend_mode;
            backend_mode_policy;
            compact;
            midnight_ir;
            midnight_abi;
            midnight_preview_summary;
            proof_plan;
            direct_zkir_plan;
            direct_zkir_boundary;
            direct_zkir_draft;
            direct_zkir_wire_program;
            direct_zkir_encoder_input;
            direct_zkir_official_emitter;
            direct_zkir_official_emitter_map;
            direct_zkir_official_text;
            direct_zkir_raw_preview;
            direct_zkir_raw_preview_maps;
            direct_zkir_raw_preview_programs;
            direct_zkir_raw_encoder;
            direct_zkir_raw_encoder_programs;
            direct_zkir_raw_text_candidate;
            direct_zkir_raw_text_candidate_files;
            direct_zkir_raw_text_candidate_maps;
            direct_zkir_raw_artifact;
            direct_zkir_raw_artifact_files;
            direct_zkir_raw_artifact_maps;
            direct_zkir_comparison;
            diagnostics = ir.diagnostics;
            diagnostics_json;
          }

let compile_to_midnight_cabol ~filename content : (midnight_ok, error) result =
  match Cabol_parser.Parse.parse_string ~filename content with
  | Error err -> Error (Parse_error err)
  | Ok program ->
    if program.environment.node.compiler_target <> Cabol_common.Ast.MidnightZkirV1
    then Error (Target_error midnight_required_error)
    else
      try
        let frontend_diagnostics =
          Cabol_midnight.Backend.frontend_validation_diagnostics program
        in
        let lowered_ir = Cabol_midnight.Midnight_ir.lower_program program in
        let ir =
          { lowered_ir with
            diagnostics = frontend_diagnostics @ lowered_ir.diagnostics }
        in
        Ok (midnight_ok_of_ir ir)
      with
      | Failure msg -> Error (Codegen_error msg)
      | exn -> Error (Codegen_error (sanitize_internal_error exn))

(** Dispatch is by filename extension through [Frontend_adapter]:
    [.cabol] keeps the CABOL route byte-for-byte; the sibling
    extensions are admitted through their own Midnight checker and
    the shared [Product_service], then rendered by the same
    [midnight_ok_of_ir]. A sibling source claiming no Midnight
    target, or failing its family's checker, returns
    [Midnight_diagnostics_error] with located diagnostics. *)
let compile_to_midnight ~filename content : (midnight_ok, error) result =
  let frontend = Frontend_adapter.frontend_of_filename filename in
  if Frontend_adapter.is_cabol frontend then
    compile_to_midnight_cabol ~filename content
  else
    match Frontend_adapter.prepare_midnight frontend ~filename content with
    | Error diagnostics -> Error (Midnight_diagnostics_error diagnostics)
    | Ok prepared ->
        (try
           Ok
             (midnight_ok_of_ir
                (Cabol_midnight.Product_service.ir prepared))
         with
         | Failure msg -> Error (Codegen_error msg)
         | exn -> Error (Codegen_error (sanitize_internal_error exn)))

let _ = Ast.dummy_loc  (* keep Cabol_common open non-dead *)

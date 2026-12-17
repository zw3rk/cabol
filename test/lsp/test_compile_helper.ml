let () = ignore Lsp_test_helper.ready
(** Regression test: [Compile_helper.compile_to_uplc] returns Ok
    with non-empty UPLC + sourcemap for valid contracts, and the
    correct Error variant for known failure modes. *)

open OUnit2

let compile path =
  let content = In_channel.with_open_text path In_channel.input_all in
  Cabol_lsp.Compile_helper.compile_to_uplc ~filename:path content

let compile_midnight_source ~filename source =
  Cabol_lsp.Compile_helper.compile_to_midnight ~filename source

let contains haystack needle =
  try
    ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
    true
  with Not_found -> false

let parse_json label text =
  try Yojson.Safe.from_string text
  with Yojson.Json_error msg ->
    assert_failure (Printf.sprintf "%s should parse as JSON: %s" label msg)

let json_member label name = function
  | `Assoc fields -> (
    match List.assoc_opt name fields with
    | Some value -> value
    | None ->
      assert_failure (Printf.sprintf "%s missing JSON field %s" label name) )
  | value ->
    assert_failure
      (Printf.sprintf "%s expected object for field %s, got %s" label name
         (Yojson.Safe.to_string value))

let json_string_member label name json =
  match json_member label name json with
  | `String value -> value
  | value ->
    assert_failure
      (Printf.sprintf "%s.%s expected string, got %s" label name
         (Yojson.Safe.to_string value))

let json_bool_member label name json =
  match json_member label name json with
  | `Bool value -> value
  | value ->
    assert_failure
      (Printf.sprintf "%s.%s expected bool, got %s" label name
         (Yojson.Safe.to_string value))

let json_int_member label name json =
  match json_member label name json with
  | `Int value -> value
  | value ->
    assert_failure
      (Printf.sprintf "%s.%s expected int, got %s" label name
         (Yojson.Safe.to_string value))

let json_list_member label name json =
  match json_member label name json with
  | `List values -> values
  | value ->
    assert_failure
      (Printf.sprintf "%s.%s expected list, got %s" label name
         (Yojson.Safe.to_string value))

let assert_json_string label name expected json =
  assert_equal ~printer:(fun value -> value) expected
    (json_string_member label name json)

let assert_json_bool label name expected json =
  assert_equal ~printer:string_of_bool expected (json_bool_member label name json)

let assert_json_int label name expected json =
  assert_equal ~printer:string_of_int expected (json_int_member label name json)

let assert_json_machine_diagnostics label json =
  let rows = json_list_member label "machineDiagnostics" json in
  let count = json_int_member label "machineDiagnosticCount" json in
  assert_equal ~printer:string_of_int ~msg:(label ^ " count matches list length")
    (List.length rows) count;
  rows

let well_formed_compiles _ =
  match compile "test/contracts/arithmetic_proper.cabol" with
  | Ok { uplc; sourcemap } ->
    assert_bool "uplc non-empty" (String.length uplc > 0);
    assert_bool "sourcemap non-empty" (String.length sourcemap > 0);
    (* Pretty output should be multi-line. *)
    let lines = String.split_on_char '\n' uplc |> List.length in
    assert_bool
      (Printf.sprintf "pretty UPLC expected multi-line; got %d lines" lines)
      (lines > 1)
  | Error _ -> assert_failure "expected Ok"

let fortuna_compiles _ =
  match compile "examples/aiken/fortuna.cabol" with
  | Ok _ -> ()
  | Error _ -> assert_failure "fortuna should compile"

let inspect_all_occurs_leaf_cps_error _ =
  (* This fixture deliberately uses INSPECT TALLYING ... FOR ALL on
     a non-FIELD-INDEX'd OCCURS-leaf (INPUT-REF), which the Cardano-IR
     lowering refuses. Assert the machine surface: the retained
     Cps_error variant (lowering stage) and the errors[] JSON
     stage/null machine fields — never prose scraping. *)
  match compile "test/lsp/fixtures/inspect_all_occurs_leaf.cabol" with
  | Ok _ -> assert_failure "occurs-leaf INSPECT should fail with CPS error"
  | Error (Cabol_lsp.Compile_helper.Cps_error msg) ->
    assert_bool "cps error message is present" (String.trim msg <> "");
    let json = Cabol_lsp.Compile_helper.error_to_machine_json
        (Cabol_lsp.Compile_helper.Cps_error msg)
    in
    (match json with
    | `Assoc fields ->
      assert_equal (Some (`String "cps"))
        (List.assoc_opt "stage" fields);
      assert_equal (Some `Null) (List.assoc_opt "file" fields);
      assert_equal (Some `Null) (List.assoc_opt "line" fields);
      assert_equal (Some `Null) (List.assoc_opt "column" fields);
      assert_equal (Some `Null) (List.assoc_opt "code" fields)
    | _ -> assert_failure "errors[] leg is not a JSON object")
  | Error _ -> assert_failure "expected Cps_error variant"

let midnight_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LSP-MIDNIGHT-PREVIEW.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 COUNTER PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 1 TO COUNTER WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT LSP-MIDNIGHT-PREVIEW.
|}

let midnight_map_lookup_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LSP-MAP-LOOKUP-PREVIEW.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 RESULT PIC 9.

LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 LOOKUP-INPUTS.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT LOOKUP-BALANCE USING ACCOUNT-KEY.
    MOVE BALANCES(ACCOUNT-KEY) TO RESULT.
    GOBACK RETURNING RESULT.

END CONTRACT LSP-MAP-LOOKUP-PREVIEW.
|}

let midnight_rejected_by_uplc_preview _ =
  match
    Cabol_lsp.Compile_helper.compile_to_uplc
      ~filename:"lsp_midnight_preview.cabol" midnight_source
  with
  | Error (Cabol_lsp.Compile_helper.Target_error msg) ->
    (* Machine surface: payload is exactly the exported constant, and the
       errors[] JSON carries stage=target with null machine fields. *)
    assert_equal Cabol_lsp.Compile_helper.cardano_required_error msg;
    let json = Cabol_lsp.Compile_helper.error_to_machine_json
        (Cabol_lsp.Compile_helper.Target_error msg)
    in
    (match json with
    | `Assoc fields ->
      assert_equal (Some (`String "target"))
        (List.assoc_opt "stage" fields);
      assert_equal (Some `Null) (List.assoc_opt "file" fields);
      assert_equal (Some `Null) (List.assoc_opt "line" fields);
      assert_equal (Some `Null) (List.assoc_opt "column" fields);
      assert_equal (Some `Null) (List.assoc_opt "code" fields)
    | _ -> assert_failure "errors[] leg is not a JSON object")
  | Ok _ -> assert_failure "MIDNIGHT-ZKIR-V1 should not compile via UPLC preview"
  | Error _ -> assert_failure "expected Target_error variant"

let midnight_preview_compiles _ =
  match
    compile_midnight_source ~filename:"lsp_midnight_preview.cabol"
      midnight_source
  with
  | Ok
      {
        backend_mode;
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
        diagnostics;
        diagnostics_json;
      } ->
    assert_equal [] diagnostics;
    assert_equal "experimental-direct-handoff" backend_mode;
    assert_bool "backend mode policy non-empty"
      (String.length backend_mode_policy > 0);
    assert_bool "backend mode policy records preview mode"
      (contains backend_mode_policy
         {|"requestedMode": "experimental-direct-handoff"|});
    assert_bool "backend mode policy records selected status"
      (contains backend_mode_policy {|"status": "selected"|});
    assert_bool "backend mode policy records supported modes"
      (contains backend_mode_policy {|"supportedModes": [|});
    assert_bool "backend mode policy records official unavailable"
      (contains backend_mode_policy {|"officialDirectAvailable": false|});
    assert_bool "compact non-empty" (String.length compact > 0);
    assert_bool "midnight IR non-empty" (String.length midnight_ir > 0);
    assert_bool "midnight ABI non-empty" (String.length midnight_abi > 0);
    assert_bool "midnight preview summary non-empty"
      (String.length midnight_preview_summary > 0);
    assert_bool "proof plan non-empty" (String.length proof_plan > 0);
    assert_bool "direct ZKIR plan non-empty"
      (String.length direct_zkir_plan > 0);
    assert_bool "direct ZKIR boundary non-empty"
      (String.length direct_zkir_boundary > 0);
    assert_bool "direct ZKIR draft non-empty"
      (String.length direct_zkir_draft > 0);
    assert_bool "direct ZKIR wire program non-empty"
      (String.length direct_zkir_wire_program > 0);
    assert_bool "direct ZKIR encoder input non-empty"
      (String.length direct_zkir_encoder_input > 0);
    assert_bool "direct ZKIR official emitter non-empty"
      (String.length direct_zkir_official_emitter > 0);
    assert_bool "direct ZKIR official emitter map non-empty"
      (String.length direct_zkir_official_emitter_map > 0);
    assert_bool "direct ZKIR official text candidate non-empty"
      (String.length direct_zkir_official_text > 0);
    assert_bool "direct ZKIR raw preview non-empty"
      (String.length direct_zkir_raw_preview > 0);
    assert_bool "ledger preview returns raw-preview map sidecars"
      (direct_zkir_raw_preview_maps <> []);
    assert_bool "ledger preview returns raw-preview program sidecars"
      (direct_zkir_raw_preview_programs <> []);
    assert_bool "direct ZKIR raw encoder non-empty"
      (String.length direct_zkir_raw_encoder > 0);
    assert_bool "ledger preview returns raw-encoder sidecars"
      (direct_zkir_raw_encoder_programs <> []);
    assert_bool "direct ZKIR raw text candidate non-empty"
      (String.length direct_zkir_raw_text_candidate > 0);
    assert_bool "ledger preview returns raw text candidate sidecars"
      (direct_zkir_raw_text_candidate_files <> []);
    assert_bool "ledger preview returns raw text candidate map sidecars"
      (direct_zkir_raw_text_candidate_maps <> []);
    assert_bool "direct ZKIR raw artifact non-empty"
      (String.length direct_zkir_raw_artifact > 0);
    assert_bool "ledger preview returns raw artifact sidecars"
      (direct_zkir_raw_artifact_files <> []);
    assert_bool "ledger preview returns raw artifact map sidecars"
      (direct_zkir_raw_artifact_maps <> []);
    assert_bool "direct ZKIR comparison non-empty"
      (String.length direct_zkir_comparison > 0);
    assert_bool "diagnostics JSON non-empty" (String.length diagnostics_json > 0);
    let midnight_preview_summary_json =
      parse_json "midnightPreviewSummary" midnight_preview_summary
    in
    let direct_zkir_comparison_json =
      parse_json "directZkirComparison" direct_zkir_comparison
    in
    let diagnostics_artifact_json = parse_json "diagnosticsJson" diagnostics_json in
    assert_json_string "midnightPreviewSummary" "format"
      "cabol-lsp-midnight-preview-summary" midnight_preview_summary_json;
    assert_json_int "midnightPreviewSummary" "version" 1
      midnight_preview_summary_json;
    assert_json_string "midnightPreviewSummary" "target" "MIDNIGHT-ZKIR-V1"
      midnight_preview_summary_json;
    assert_json_string "midnightPreviewSummary" "backendMode"
      "experimental-direct-handoff" midnight_preview_summary_json;
    assert_json_string "midnightPreviewSummary" "previewMode" "lsp-in-memory"
      midnight_preview_summary_json;
    assert_json_bool "midnightPreviewSummary" "filesystemArtifactsWritten" false
      midnight_preview_summary_json;
    assert_json_bool "midnightPreviewSummary" "officialToolchainInvoked" false
      midnight_preview_summary_json;
    assert_json_bool "midnightPreviewSummary" "officialZkir" false
      midnight_preview_summary_json;
    assert_json_bool "midnightPreviewSummary" "rawZkirEmitted" false
      midnight_preview_summary_json;
    let artifact_navigation =
      json_member "midnightPreviewSummary" "artifactNavigation"
        midnight_preview_summary_json
    in
    assert_json_string "midnightPreviewSummary.artifactNavigation" "manifest"
      "contract.midnight-artifacts.json" artifact_navigation;
    assert_json_string "midnightPreviewSummary.artifactNavigation"
      "proofArtifactIndex" "contract.proof-artifacts.json"
      artifact_navigation;
    assert_json_string "midnightPreviewSummary.artifactNavigation"
      "officialDirectText" "contract.direct-zkir-official-text.json"
      artifact_navigation;
    assert_json_string "midnightPreviewSummary.artifactNavigation"
      "officialProofRunnerReplay"
      "contract.midnight-proof-runner-replay.json" artifact_navigation;
    assert_json_string "midnightPreviewSummary.artifactNavigation"
      "officialProofArtifactDirectory" "direct-zkir/official/"
      artifact_navigation;
    assert_json_string "midnightPreviewSummary.artifactNavigation"
      "machineStatusPath" "officialDirectProofRunnerMachine.machineStatus"
      artifact_navigation;
    assert_json_string "midnightPreviewSummary.artifactNavigation"
      "externalContractDecisionPath"
      "officialDirectBackendReadiness.externalContractDecision"
      artifact_navigation;
    assert_json_string "midnightPreviewSummary.artifactNavigation"
      "selectedContractEvidencePath"
      "officialDirectBackendReadiness.externalContractDecision.selectedContractEvidence"
      artifact_navigation;
    assert_json_string "midnightPreviewSummary.artifactNavigation"
      "proofRunnerEvidencePath"
      "officialDirectBackendReadiness.externalContractDecision.selectedContractEvidence[contractKind=proof-runner-replay]"
      artifact_navigation;
    let backend_readiness =
      json_member "midnightPreviewSummary" "backendReadiness"
        midnight_preview_summary_json
    in
    let external_contract_decision =
      json_member "midnightPreviewSummary.backendReadiness"
        "externalContractDecision" backend_readiness
    in
    assert_json_string
      "midnightPreviewSummary.backendReadiness.externalContractDecision"
      "selectedContractEvidenceStatus"
      "selected-public-contracts-structured-audited-execution-pending"
      external_contract_decision;
    let artifact_status =
      json_member "midnightPreviewSummary" "artifactStatus"
        midnight_preview_summary_json
    in
    let manifest_status =
      json_member "midnightPreviewSummary.artifactStatus" "manifest"
        artifact_status
    in
    assert_json_string "midnightPreviewSummary.artifactStatus.manifest" "path"
      "contract.midnight-artifacts.json" manifest_status;
    assert_json_string "midnightPreviewSummary.artifactStatus.manifest"
      "status" "not-written-lsp-preview" manifest_status;
    assert_json_bool "midnightPreviewSummary.artifactStatus.manifest"
      "present" false manifest_status;
    assert_json_bool "midnightPreviewSummary.artifactStatus.manifest"
      "filesystemArtifactsWritten" false manifest_status;
    let official_text_status =
      json_member "midnightPreviewSummary.artifactStatus" "officialDirectText"
        artifact_status
    in
    assert_json_string
      "midnightPreviewSummary.artifactStatus.officialDirectText" "path"
      "contract.direct-zkir-official-text.json" official_text_status;
    assert_json_string
      "midnightPreviewSummary.artifactStatus.officialDirectText" "status"
      "not-written-lsp-preview" official_text_status;
    assert_json_bool
      "midnightPreviewSummary.artifactStatus.officialDirectText" "present"
      false official_text_status;
    let replay_status =
      json_member "midnightPreviewSummary.artifactStatus"
        "officialProofRunnerReplay" artifact_status
    in
    assert_json_string
      "midnightPreviewSummary.artifactStatus.officialProofRunnerReplay" "path"
      "contract.midnight-proof-runner-replay.json" replay_status;
    assert_json_string
      "midnightPreviewSummary.artifactStatus.officialProofRunnerReplay"
      "status" "not-written-lsp-preview" replay_status;
    let official_artifacts =
      json_member "midnightPreviewSummary" "officialArtifacts"
        midnight_preview_summary_json
    in
    assert_json_string "midnightPreviewSummary.officialArtifacts"
      "midnightAbi" "contract.midnight-abi.json" official_artifacts;
    assert_json_string "midnightPreviewSummary.officialArtifacts"
      "proofArtifactIndex" "contract.proof-artifacts.json" official_artifacts;
    assert_json_string "midnightPreviewSummary.officialArtifacts"
      "officialProofRunnerReplay"
      "contract.midnight-proof-runner-replay.json" official_artifacts;
    let official_proof_artifacts =
      json_member "midnightPreviewSummary" "officialProofArtifacts"
        midnight_preview_summary_json
    in
    assert_json_string "midnightPreviewSummary.officialProofArtifacts" "status"
      "not-written-lsp-preview" official_proof_artifacts;
    assert_json_bool "midnightPreviewSummary.officialProofArtifacts"
      "filesystemArtifactsWritten" false official_proof_artifacts;
    assert_json_bool "midnightPreviewSummary.officialProofArtifacts"
      "toolchainInvoked" false official_proof_artifacts;
    let proof_file_discovery =
      json_member "midnightPreviewSummary" "proofFileDiscovery"
        midnight_preview_summary_json
    in
    assert_json_string "midnightPreviewSummary.proofFileDiscovery" "format"
      "cabol-lsp-midnight-proof-file-discovery-preview"
      proof_file_discovery;
    assert_json_bool "midnightPreviewSummary.proofFileDiscovery"
      "filesystemArtifactsWritten" false proof_file_discovery;
    assert_json_bool "midnightPreviewSummary.proofFileDiscovery"
      "officialToolchainInvoked" false proof_file_discovery;
    assert_json_int "midnightPreviewSummary.proofFileDiscovery"
      "proofCircuitCount" 1 proof_file_discovery;
    let expected_proof_circuit =
      match
        json_list_member "midnightPreviewSummary.proofFileDiscovery"
          "proofCircuits" proof_file_discovery
      with
      | `String circuit :: _ -> circuit
      | _ ->
          assert_failure
            "midnightPreviewSummary.proofFileDiscovery proofCircuits empty"
    in
    let discovery_official =
      json_member "midnightPreviewSummary.proofFileDiscovery"
        "officialDirectArtifacts" proof_file_discovery
    in
    assert_json_string
      "midnightPreviewSummary.proofFileDiscovery.officialDirectArtifacts"
      "lifecycleStatus" "not-written-lsp-preview" discovery_official;
    let discovery_official_circuit =
      match
        json_list_member
          "midnightPreviewSummary.proofFileDiscovery.officialDirectArtifacts"
          "circuits" discovery_official
      with
      | first :: _ -> first
      | [] ->
          assert_failure
            "midnightPreviewSummary.proofFileDiscovery official circuits empty"
    in
    assert_json_string
      "midnightPreviewSummary.proofFileDiscovery official circuit"
      "circuit" expected_proof_circuit discovery_official_circuit;
    let discovery_official_file =
      match
        json_list_member
          "midnightPreviewSummary.proofFileDiscovery official circuit"
          "files" discovery_official_circuit
      with
      | first :: _ -> first
      | [] ->
          assert_failure
            "midnightPreviewSummary.proofFileDiscovery official files empty"
    in
    assert_json_string
      "midnightPreviewSummary.proofFileDiscovery official file"
      "role" "official-text-zkir" discovery_official_file;
    assert_json_string
      "midnightPreviewSummary.proofFileDiscovery official file"
      "path"
      (Printf.sprintf "direct-zkir/official/%s.zkir" expected_proof_circuit)
      discovery_official_file;
    let discovery_managed =
      json_member "midnightPreviewSummary.proofFileDiscovery"
        "managedCompactArtifacts" proof_file_discovery
    in
    let discovery_managed_circuit =
      match
        json_list_member
          "midnightPreviewSummary.proofFileDiscovery.managedCompactArtifacts"
          "circuits" discovery_managed
      with
      | first :: _ -> first
      | [] ->
          assert_failure
            "midnightPreviewSummary.proofFileDiscovery managed circuits empty"
    in
    let discovery_managed_file =
      match
        json_list_member
          "midnightPreviewSummary.proofFileDiscovery managed circuit"
          "files" discovery_managed_circuit
      with
      | first :: _ -> first
      | [] ->
          assert_failure
            "midnightPreviewSummary.proofFileDiscovery managed files empty"
    in
    assert_json_string
      "midnightPreviewSummary.proofFileDiscovery managed file"
      "path" (Printf.sprintf "zkir/%s.zkir" expected_proof_circuit)
      discovery_managed_file;
    let official_direct_proof_artifacts =
      json_member "midnightPreviewSummary" "officialDirectProofArtifacts"
        midnight_preview_summary_json
    in
    assert_json_string
      "midnightPreviewSummary.officialDirectProofArtifacts" "format"
      "cabol-lsp-midnight-official-direct-proof-artifacts-preview"
      official_direct_proof_artifacts;
    assert_json_string
      "midnightPreviewSummary.officialDirectProofArtifacts" "manifestField"
      "officialDirectProofArtifacts" official_direct_proof_artifacts;
    assert_json_string
      "midnightPreviewSummary.officialDirectProofArtifacts" "status"
      "not-written-lsp-preview" official_direct_proof_artifacts;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofArtifacts"
      "filesystemArtifactsWritten" false official_direct_proof_artifacts;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofArtifacts"
      "officialToolchainInvoked" false official_direct_proof_artifacts;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofArtifacts"
      "officialZkir" false official_direct_proof_artifacts;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofArtifacts"
      "staleArtifactsPresent" false official_direct_proof_artifacts;
    assert_json_string
      "midnightPreviewSummary.officialDirectProofArtifacts"
      "staleArtifactScanStatus" "not-scanned-lsp-preview"
      official_direct_proof_artifacts;
    assert_json_string
      "midnightPreviewSummary.officialDirectProofArtifacts"
      "officialProofRunnerStatus" "not-run-lsp-preview"
      official_direct_proof_artifacts;
    assert_json_int
      "midnightPreviewSummary.officialDirectProofArtifacts"
      "machineDiagnosticCount" 0 official_direct_proof_artifacts;
    assert_json_int
      "midnightPreviewSummary.officialDirectProofArtifacts"
      "circuitCount" 1 official_direct_proof_artifacts;
    let official_direct_circuit =
      match
        json_list_member
          "midnightPreviewSummary.officialDirectProofArtifacts" "circuits"
          official_direct_proof_artifacts
      with
      | first :: _ -> first
      | [] ->
          assert_failure
            "midnightPreviewSummary.officialDirectProofArtifacts circuits empty"
    in
    assert_json_string
      "midnightPreviewSummary.officialDirectProofArtifacts circuit"
      "circuit" expected_proof_circuit official_direct_circuit;
    let official_direct_text =
      json_member
        "midnightPreviewSummary.officialDirectProofArtifacts circuit"
        "textZkir" official_direct_circuit
    in
    assert_json_string
      "midnightPreviewSummary.officialDirectProofArtifacts textZkir"
      "path"
      (Printf.sprintf "direct-zkir/official/%s.zkir" expected_proof_circuit)
      official_direct_text;
    assert_json_string
      "midnightPreviewSummary.officialDirectProofArtifacts textZkir"
      "generationStatus" "not-generated-lsp-preview" official_direct_text;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofArtifacts textZkir"
      "trustedForCurrentCompile" false official_direct_text;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofArtifacts textZkir"
      "present" false official_direct_text;
    let staleness_summary =
      json_member "midnightPreviewSummary" "artifactStalenessSummary"
        midnight_preview_summary_json
    in
    assert_json_string "midnightPreviewSummary.artifactStalenessSummary"
      "format" "cabol-lsp-midnight-artifact-staleness-preview"
      staleness_summary;
    assert_json_bool "midnightPreviewSummary.artifactStalenessSummary"
      "filesystemScanPerformed" false staleness_summary;
    assert_json_int "midnightPreviewSummary.artifactStalenessSummary"
      "familyCount" 3 staleness_summary;
    assert_json_int "midnightPreviewSummary.artifactStalenessSummary"
      "proofCircuitCount" 1 staleness_summary;
    assert_json_bool "midnightPreviewSummary.artifactStalenessSummary"
      "confirmedStaleArtifactsPresent" false staleness_summary;
    let staleness_candidate =
      json_member "midnightPreviewSummary.artifactStalenessSummary"
        "candidateDirectArtifacts" staleness_summary
    in
    assert_json_string
      "midnightPreviewSummary.artifactStalenessSummary.candidateDirectArtifacts"
      "family" "candidate-direct-artifacts" staleness_candidate;
    assert_json_string
      "midnightPreviewSummary.artifactStalenessSummary.candidateDirectArtifacts"
      "staleArtifactScanStatus" "not-scanned-lsp-preview"
      staleness_candidate;
    assert_bool
      "midnightPreviewSummary.artifactStalenessSummary candidate manifest paths"
      (json_list_member
         "midnightPreviewSummary.artifactStalenessSummary.candidateDirectArtifacts"
         "manifestStatusPaths" staleness_candidate
      <> []);
    let staleness_official =
      json_member "midnightPreviewSummary.artifactStalenessSummary"
        "officialDirectArtifacts" staleness_summary
    in
    assert_json_string
      "midnightPreviewSummary.artifactStalenessSummary.officialDirectArtifacts"
      "statusPath" "officialDirectProofArtifacts" staleness_official;
    let official_runner_replay =
      json_member "midnightPreviewSummary" "officialProofRunnerReplay"
        midnight_preview_summary_json
    in
    assert_json_string "midnightPreviewSummary.officialProofRunnerReplay"
      "status" "not-run-lsp-preview" official_runner_replay;
    assert_json_string "midnightPreviewSummary.officialProofRunnerReplay"
      "artifact" "contract.midnight-proof-runner-replay.json"
      official_runner_replay;
    assert_json_bool "midnightPreviewSummary.officialProofRunnerReplay"
      "toolchainInvoked" false official_runner_replay;
    let official_runner_replay_status =
      json_member "midnightPreviewSummary.officialProofRunnerReplay"
        "artifactStatus" official_runner_replay
    in
    assert_json_string
      "midnightPreviewSummary.officialProofRunnerReplay.artifactStatus"
      "status" "not-written-lsp-preview" official_runner_replay_status;
    assert_json_bool
      "midnightPreviewSummary.officialProofRunnerReplay.artifactStatus"
      "filesystemArtifactsWritten" false official_runner_replay_status;
    assert_json_bool
      "midnightPreviewSummary.officialProofRunnerReplay.artifactStatus"
      "toolchainInvoked" false official_runner_replay_status;
    assert_json_string "midnightPreviewSummary.officialProofRunnerReplay"
      "machineSummaryField" "officialDirectProofRunnerMachine"
      official_runner_replay;
    assert_json_string "midnightPreviewSummary.officialProofRunnerReplay"
      "machineStatusPath" "officialDirectProofRunnerMachine.machineStatus"
      official_runner_replay;
    assert_json_string "midnightPreviewSummary.officialProofRunnerReplay"
      "machineDiagnosticsPath"
      "officialDirectProofRunnerMachine.machineDiagnostics"
      official_runner_replay;
    assert_json_string "midnightPreviewSummary.officialProofRunnerReplay"
      "machineDiagnosticCountPath"
      "officialDirectProofRunnerMachine.machineDiagnosticCount"
      official_runner_replay;
    let machine_summary_artifacts =
      json_list_member "midnightPreviewSummary.officialProofRunnerReplay"
        "machineSummaryArtifacts" official_runner_replay
    in
    assert_equal
      ~printer:(fun values -> Yojson.Safe.to_string (`List values))
      [
        `String "contract.midnight-artifacts.json";
        `String "contract.proof-artifacts.json";
      ]
      machine_summary_artifacts;
    let proof_runner_machine =
      json_member "midnightPreviewSummary" "officialDirectProofRunnerMachine"
        midnight_preview_summary_json
    in
    assert_json_string "midnightPreviewSummary.officialDirectProofRunnerMachine"
      "format" "cabol-official-proof-runner-machine-summary"
      proof_runner_machine;
    assert_json_int "midnightPreviewSummary.officialDirectProofRunnerMachine"
      "version" 1 proof_runner_machine;
    assert_json_string "midnightPreviewSummary.officialDirectProofRunnerMachine"
      "target" "MIDNIGHT-ZKIR-V1" proof_runner_machine;
    assert_json_string "midnightPreviewSummary.officialDirectProofRunnerMachine"
      "backendMode" "experimental-direct-handoff" proof_runner_machine;
    assert_json_string "midnightPreviewSummary.officialDirectProofRunnerMachine"
      "artifact" "contract.midnight-proof-runner-replay.json"
      proof_runner_machine;
    let proof_runner_machine_artifact_status =
      json_member "midnightPreviewSummary.officialDirectProofRunnerMachine"
        "artifactStatus" proof_runner_machine
    in
    assert_json_string
      "midnightPreviewSummary.officialDirectProofRunnerMachine.artifactStatus"
      "status" "not-written-lsp-preview"
      proof_runner_machine_artifact_status;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofRunnerMachine.artifactStatus"
      "filesystemArtifactsWritten" false proof_runner_machine_artifact_status;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofRunnerMachine.artifactStatus"
      "toolchainInvoked" false proof_runner_machine_artifact_status;
    let proof_runner_machine_status =
      json_member "midnightPreviewSummary.officialDirectProofRunnerMachine"
        "machineStatus" proof_runner_machine
    in
    assert_json_string
      "midnightPreviewSummary.officialDirectProofRunnerMachine.machineStatus"
      "phase" "proof-runner" proof_runner_machine_status;
    assert_json_string
      "midnightPreviewSummary.officialDirectProofRunnerMachine.machineStatus"
      "code" "not-run-lsp-preview" proof_runner_machine_status;
    assert_json_string
      "midnightPreviewSummary.officialDirectProofRunnerMachine.machineStatus"
      "status" "not-run-lsp-preview" proof_runner_machine_status;
    assert_json_string
      "midnightPreviewSummary.officialDirectProofRunnerMachine.machineStatus"
      "outcome" "blocked-before-runner-invocation"
      proof_runner_machine_status;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofRunnerMachine.machineStatus"
      "readyForReplay" false proof_runner_machine_status;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofRunnerMachine.machineStatus"
      "proofGenerationInvoked" false proof_runner_machine_status;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofRunnerMachine.machineStatus"
      "verificationInvoked" false proof_runner_machine_status;
    assert_json_bool
      "midnightPreviewSummary.officialDirectProofRunnerMachine.machineStatus"
      "proofRunnerSucceeded" false proof_runner_machine_status;
    let proof_runner_machine_rows =
      assert_json_machine_diagnostics
        "midnightPreviewSummary.officialDirectProofRunnerMachine"
        proof_runner_machine
    in
    assert_equal ~printer:string_of_int
      ~msg:"LSP proof runner preview machine diagnostics are empty" 0
      (List.length proof_runner_machine_rows);
    assert_json_string "midnightPreviewSummary.officialDirectProofRunnerMachine"
      "redactionStatus"
      "replay-input-payloads-and-runner-stdout-stderr-redacted"
      proof_runner_machine;
    let preview_sidecar_counts =
      json_member "midnightPreviewSummary" "previewSidecarCounts"
        midnight_preview_summary_json
    in
    assert_json_int "midnightPreviewSummary.previewSidecarCounts"
      "rawPreviewMapCount" (List.length direct_zkir_raw_preview_maps)
      preview_sidecar_counts;
    assert_json_int "midnightPreviewSummary.previewSidecarCounts"
      "rawPreviewProgramCount" (List.length direct_zkir_raw_preview_programs)
      preview_sidecar_counts;
    assert_json_int "midnightPreviewSummary.previewSidecarCounts"
      "rawEncoderProgramCount" (List.length direct_zkir_raw_encoder_programs)
      preview_sidecar_counts;
    assert_json_int "midnightPreviewSummary.previewSidecarCounts"
      "rawTextCandidateFileCount"
      (List.length direct_zkir_raw_text_candidate_files)
      preview_sidecar_counts;
    assert_json_int "midnightPreviewSummary.previewSidecarCounts"
      "rawTextCandidateMapCount"
      (List.length direct_zkir_raw_text_candidate_maps)
      preview_sidecar_counts;
    assert_json_int "midnightPreviewSummary.previewSidecarCounts"
      "rawArtifactFileCount" (List.length direct_zkir_raw_artifact_files)
      preview_sidecar_counts;
    assert_json_int "midnightPreviewSummary.previewSidecarCounts"
      "rawArtifactMapCount" (List.length direct_zkir_raw_artifact_maps)
      preview_sidecar_counts;
    let summary_diagnostics =
      json_member "midnightPreviewSummary" "diagnostics"
        midnight_preview_summary_json
    in
    let diagnostics_rows =
      assert_json_machine_diagnostics "diagnosticsJson"
        diagnostics_artifact_json
    in
    let summary_diagnostic_rows =
      assert_json_machine_diagnostics "midnightPreviewSummary.diagnostics"
        summary_diagnostics
    in
    assert_equal
      ~printer:(fun rows -> Yojson.Safe.to_string (`List rows))
      ~msg:"midnightPreviewSummary projects diagnostics machine rows"
      diagnostics_rows summary_diagnostic_rows;
    assert_equal ~printer:string_of_int ~msg:"happy preview has no diagnostics"
      0 (List.length diagnostics_rows);
    let direct_comparison_rows =
      assert_json_machine_diagnostics "directZkirComparison"
        direct_zkir_comparison_json
    in
    assert_bool "direct comparison has top-level machine diagnostics"
      (direct_comparison_rows <> []);
    assert_bool "direct comparison machine rows expose comparison phase"
      (List.exists
         (function
           | `Assoc fields ->
             List.assoc_opt "phase" fields = Some (`String "comparison")
           | _ -> false)
         direct_comparison_rows);
    let summary_comparison =
      json_member "midnightPreviewSummary" "comparisonDiagnostics"
        midnight_preview_summary_json
    in
    let summary_comparison_rows =
      assert_json_machine_diagnostics
        "midnightPreviewSummary.comparisonDiagnostics" summary_comparison
    in
    assert_equal
      ~printer:(fun rows -> Yojson.Safe.to_string (`List rows))
      ~msg:"midnightPreviewSummary projects comparison machine rows"
      direct_comparison_rows summary_comparison_rows;
    let redaction_policy =
      json_member "midnightPreviewSummary" "redactionPolicy"
        midnight_preview_summary_json
    in
    assert_json_string "midnightPreviewSummary.redactionPolicy"
      "privateValues" "not-returned" redaction_policy;
    assert_bool "compact contains disclosed ledger write"
      (contains compact "counter = disclose(1);");
    assert_bool "IR names contract"
      (contains midnight_ir "LSP-MIDNIGHT-PREVIEW");
    assert_bool "midnight ABI has expected format"
      (contains midnight_abi {|"format": "cabol-midnight-abi"|});
    assert_bool "midnight ABI records preview backend mode"
      (contains midnight_abi {|"backendMode": "experimental-direct-handoff"|});
    assert_bool "midnight ABI keeps official direct disabled"
      (contains midnight_abi {|"officialZkir": false|});
    assert_bool "midnight ABI keeps raw ZKIR disabled"
      (contains midnight_abi {|"rawZkirEmitted": false|});
    assert_bool "midnight ABI includes adapter contract"
      (contains midnight_abi {|"inputAdapterContract": {|});
    assert_bool "midnight ABI adapter has expected format"
      (contains midnight_abi
         {|"format": "cabol-midnight-input-adapter-contract"|});
    assert_bool "midnight ABI includes contract interface"
      (contains midnight_abi {|"contractInterface": {|});
    assert_bool "midnight ABI includes declaration ABI"
      (contains midnight_abi {|"declarationAbi": {|});
    assert_bool "midnight ABI includes proof plan"
      (contains midnight_abi {|"proofPlan": {|});
    assert_bool "midnight ABI records input-adapter size code"
      (contains midnight_abi {|"size": "MIDNIGHT-SIZE-001"|});
    assert_bool "midnight ABI records proof-setup witness phase"
      (contains midnight_abi {|"witnessReturns": "proof-setup"|});
    assert_bool "midnight preview summary has expected format"
      (contains midnight_preview_summary
         {|"format": "cabol-lsp-midnight-preview-summary"|});
    assert_bool "midnight preview summary records preview mode"
      (contains midnight_preview_summary {|"previewMode": "lsp-in-memory"|});
    assert_bool "midnight preview summary records backend mode"
      (contains midnight_preview_summary
         {|"backendMode": "experimental-direct-handoff"|});
    assert_bool "midnight preview summary does not write filesystem artifacts"
      (contains midnight_preview_summary {|"filesystemArtifactsWritten": false|});
    assert_bool "midnight preview summary names ABI artifact"
      (contains midnight_preview_summary
         {|"midnightAbi": "contract.midnight-abi.json"|});
    assert_bool "midnight preview summary names proof index"
      (contains midnight_preview_summary
         {|"proofArtifactIndex": "contract.proof-artifacts.json"|});
    assert_bool "midnight preview summary names replay artifact"
      (contains midnight_preview_summary
         {|"officialProofRunnerReplay": "contract.midnight-proof-runner-replay.json"|});
    assert_bool "midnight preview summary marks official proof unwritten"
      (contains midnight_preview_summary
         {|"status": "not-written-lsp-preview"|});
    assert_bool "midnight preview summary marks runner replay not run"
      (contains midnight_preview_summary {|"status": "not-run-lsp-preview"|});
    assert_bool "midnight preview summary exposes diagnostics artifact"
      (contains midnight_preview_summary {|"artifact": "diagnostics.json"|});
    assert_bool "midnight preview summary exposes zero diagnostics count"
      (contains midnight_preview_summary {|"machineDiagnosticCount": 0|});
    assert_bool "midnight preview summary exposes comparison diagnostics"
      (contains midnight_preview_summary {|"comparisonDiagnostics": {|});
    assert_bool "midnight preview summary exposes comparison phase"
      (contains midnight_preview_summary {|"phase": "comparison"|});
    assert_bool "midnight preview summary exposes preview sidecar counts"
      (contains midnight_preview_summary {|"previewSidecarCounts": {|});
    assert_bool "midnight preview summary counts raw preview map"
      (contains midnight_preview_summary {|"rawPreviewMapCount": 1|});
    assert_bool "midnight preview summary lists raw preview directory"
      (contains midnight_preview_summary
         {|"rawPreviewDirectory": "direct-zkir/raw-preview/"|});
    assert_bool "midnight preview summary redaction policy is explicit"
      (contains midnight_preview_summary {|"privateValues": "not-returned"|});
    assert_bool "proof plan contains local input template"
      (contains proof_plan {|"localProofInputs": {|});
    assert_bool "proof plan contains local output template"
      (contains proof_plan {|"localProofOutputs": {|});
    assert_bool "proof plan classifies ledger write output"
      (contains proof_plan {|"outputKind": "ledger-write"|});
    assert_bool "direct plan has expected format"
      (contains direct_zkir_plan {|"format": "cabol-direct-zkir-plan"|});
    assert_bool "direct boundary has expected format"
      (contains direct_zkir_boundary
         {|"format": "cabol-direct-zkir-boundary"|});
    assert_bool "direct boundary records direct-ready status"
      (contains direct_zkir_boundary {|"status": "direct-boundary-ready"|});
    assert_bool "direct boundary records proof-required ledger circuit"
      (contains direct_zkir_boundary {|"proofRequired": true|});
    assert_bool "direct boundary records disclosure moves"
      (contains direct_zkir_boundary {|"disclosureMoves": [|});
    assert_bool "direct boundary records ledger writes"
      (contains direct_zkir_boundary {|"ledgerWrites": [|});
    assert_bool "ledger preview is direct eligible"
      (contains direct_zkir_plan {|"eligibleCircuits": [ "run" ]|});
    assert_bool "ledger preview exposes ledger write operation"
      (contains direct_zkir_plan {|"op": "assign"|});
    assert_bool "direct draft has expected format"
      (contains direct_zkir_draft {|"format": "cabol-direct-zkir-draft"|});
    assert_bool "direct draft stays draft-only"
      (contains direct_zkir_draft {|"draftOnly": true|});
    assert_bool "direct draft does not emit raw ZKIR"
      (contains direct_zkir_draft {|"rawZkirEmitted": false|});
    assert_bool "ledger preview emits direct draft circuit"
      (contains direct_zkir_draft {|"draftReady": true|});
    assert_bool "wire program has expected format"
      (contains direct_zkir_wire_program
         {|"format": "cabol-direct-zkir-wire-program"|});
    assert_bool "ledger preview has ready wire-program circuit"
      (contains direct_zkir_wire_program
         {|"status": "wire-program-ready"|});
    assert_bool "wire program does not claim official ZKIR"
      (contains direct_zkir_wire_program {|"officialZkir": false|});
    assert_bool "encoder input has expected format"
      (contains direct_zkir_encoder_input
         {|"format": "cabol-direct-zkir-encoder-input"|});
    assert_bool "ledger preview has ready encoder input"
      (contains direct_zkir_encoder_input
         {|"status": "encoder-input-ready"|});
    assert_bool "ledger preview is raw-encoder-ready"
      (contains direct_zkir_encoder_input {|"readyForRawEncoder": true|});
    assert_bool "encoder input does not claim official ZKIR"
      (contains direct_zkir_encoder_input {|"officialZkir": false|});
    assert_bool "official emitter has expected format"
      (contains direct_zkir_official_emitter
         {|"format": "cabol-direct-zkir-official-emitter"|});
    assert_bool "official emitter stays unavailable"
      (contains direct_zkir_official_emitter
         {|"officialEmitterAvailable": false|});
    assert_bool "official emitter does not emit official ZKIR"
      (contains direct_zkir_official_emitter {|"officialZkir": false|});
    assert_bool "ledger preview reaches deterministic boundary scope"
      (contains direct_zkir_official_emitter
         {|"status": "typed-model-ready-official-format-unimplemented"|});
    assert_bool "ledger preview records official validation status"
      (contains direct_zkir_official_emitter
         {|"officialEmitterValidationStatus": "typed-model-valid-official-format-unimplemented"|});
    assert_bool "ledger preview records deterministic boundary candidate"
      (contains direct_zkir_official_emitter
         {|"deterministicBoundaryCandidateCircuitCount": 1|});
    assert_bool "official emitter map has expected format"
      (contains direct_zkir_official_emitter_map
         {|"format": "cabol-direct-zkir-official-emitter-map"|});
    assert_bool "official text candidate has expected format"
      (contains direct_zkir_official_text
         {|"format": "cabol-official-direct-zkir-text-candidate"|});
    assert_bool "ledger preview reaches official text candidate"
      (contains direct_zkir_official_text
         {|"status": "official-text-candidate-ready"|});
    assert_bool "ledger preview builds official text AST"
      (contains direct_zkir_official_text
         {|"officialTextAstBuiltCount": 1|});
    assert_bool "ledger preview official text remains non-official"
      (contains direct_zkir_official_text {|"officialZkir": false|});
    assert_bool "raw preview has expected format"
      (contains direct_zkir_raw_preview
         {|"format": "cabol-direct-zkir-raw-preview"|});
    assert_bool "ledger preview has ready raw-preview circuit"
      (contains direct_zkir_raw_preview
         {|"status": "raw-preview-ready"|});
    assert_bool "ledger preview emits raw preview"
      (contains direct_zkir_raw_preview {|"rawPreviewEmitted": true|});
    assert_bool "ledger preview records sidecar files"
      (contains direct_zkir_raw_preview {|"rawPreviewFiles": [|});
    assert_bool "ledger preview has raw preview validation"
      (contains direct_zkir_raw_preview {|"rawPreviewValidation": {|});
    assert_bool "ledger preview is comparison-ready"
      (contains direct_zkir_raw_preview {|"readyForComparison": true|});
    assert_bool "raw preview does not claim official ZKIR"
      (contains direct_zkir_raw_preview {|"officialZkir": false|});
    assert_bool "raw preview does not emit raw ZKIR"
      (contains direct_zkir_raw_preview {|"rawZkirEmitted": false|});
    assert_bool "raw encoder has expected format"
      (contains direct_zkir_raw_encoder
         {|"format": "cabol-direct-zkir-raw-encoder"|});
    assert_bool "ledger preview has ready raw encoder circuit"
      (contains direct_zkir_raw_encoder
         {|"status": "raw-encoder-ready"|});
    assert_bool "ledger preview emits raw encoder sidecars"
      (contains direct_zkir_raw_encoder {|"rawEncoderFiles": [|});
    assert_bool "raw encoder does not claim official ZKIR"
      (contains direct_zkir_raw_encoder {|"officialZkir": false|});
    assert_bool "raw encoder does not emit raw ZKIR"
      (contains direct_zkir_raw_encoder {|"rawZkirEmitted": false|});
    assert_bool "raw text candidate has expected format"
      (contains direct_zkir_raw_text_candidate
         {|"format": "cabol-direct-zkir-raw-text-candidate"|});
    assert_bool "ledger preview has ready raw text candidate circuit"
      (contains direct_zkir_raw_text_candidate
         {|"status": "raw-text-candidate-ready"|});
    assert_bool "ledger preview emits raw text candidates"
      (contains direct_zkir_raw_text_candidate
         {|"rawTextCandidateEmitted": true|});
    assert_bool "ledger preview records raw text candidate files"
      (contains direct_zkir_raw_text_candidate
         {|"rawTextCandidateFiles": [|});
    assert_bool "raw text candidate does not claim official ZKIR"
      (contains direct_zkir_raw_text_candidate {|"officialZkir": false|});
    assert_bool "raw text candidate does not emit raw ZKIR"
      (contains direct_zkir_raw_text_candidate {|"rawZkirEmitted": false|});
    assert_bool "direct comparison has expected format"
      (contains direct_zkir_comparison
         {|"format": "cabol-direct-zkir-comparison"|});
    assert_bool "direct comparison waits for managed proof references"
      (contains direct_zkir_comparison
         {|"status": "waiting-for-managed-zkir-reference"|});
    assert_bool "direct comparison records managed proof reference wait"
      (contains direct_zkir_comparison
         {|"comparisonState": "waiting-for-managed-zkir-reference"|})
  | Error _ -> assert_failure "expected Midnight preview Ok"

let midnight_preview_projects_map_lookup_evidence _ =
  match
    compile_midnight_source ~filename:"lsp_map_lookup_preview.cabol"
      midnight_map_lookup_source
  with
  | Ok { midnight_preview_summary; diagnostics; _ } ->
    assert_equal [] diagnostics;
    let summary =
      parse_json "midnightPreviewSummary" midnight_preview_summary
    in
    let official_text =
      json_member "midnightPreviewSummary" "officialDirectText" summary
    in
    let map_summary =
      json_member "midnightPreviewSummary.officialDirectText"
        "mapLookupEvidenceLoweringSummary" official_text
    in
    assert_json_string
      "midnightPreviewSummary.officialDirectText.mapLookupEvidenceLoweringSummary"
      "format" "cabol-map-lookup-evidence-lowering-summary" map_summary;
    assert_json_string
      "midnightPreviewSummary.officialDirectText.mapLookupEvidenceLoweringSummary"
      "status" "present" map_summary;
    assert_json_bool
      "midnightPreviewSummary.officialDirectText.mapLookupEvidenceLoweringSummary"
      "officialZkirPromoted" false map_summary;
    assert_json_int
      "midnightPreviewSummary.officialDirectText.mapLookupEvidenceLoweringSummary"
      "rowCount" 1 map_summary;
    (* M2b bound C1 map reads/inserts in the transcript at IR level and the
       M4/C1 follow-ups kept the official candidate transcript-bound, so the
       lookup row is present with zero blocked rows and zero blockers (was:
       one blocked row with two membership blockers). *)
    assert_json_int
      "midnightPreviewSummary.officialDirectText.mapLookupEvidenceLoweringSummary"
      "blockedRowCount" 0 map_summary;
    assert_json_int
      "midnightPreviewSummary.officialDirectText.mapLookupEvidenceLoweringSummary"
      "candidateBlockerCount" 0 map_summary;
    assert_json_string
      "midnightPreviewSummary.officialDirectText.mapLookupEvidenceLoweringSummary"
      "promotionPolicy"
      "fail-closed-until-official-map-membership-semantics" map_summary;
    let circuits = json_list_member "map lookup summary" "circuits" map_summary in
    assert_bool "map lookup summary names circuit"
      (List.exists (( = ) (`String "lookup_balance")) circuits);
    let blockers =
      json_list_member "map lookup summary" "candidateBlockers" map_summary
    in
    assert_equal ~printer:string_of_int 0 (List.length blockers);
    assert_bool "map lookup summary no longer names membership proof blocker"
      (not
         (List.exists
            (( = )
               (`String "official-irsource-map-lookup-membership-proof-missing"))
            blockers));
    assert_bool "map lookup summary names no membership proof constraints blocker"
      (not
         (List.exists
            (( = )
               (`String
                 "official-irsource-map-lookup-membership-proof-constraints-not-lowered"))
            blockers));
    assert_bool "map lookup summary no longer names map-role blocker"
      (not
         (List.exists
            (( = )
               (`String
                 "official-irsource-map-lookup-map-wire-role-unsupported"))
            blockers));
    assert_bool "map lookup summary names no selected-value membership blocker"
      (not
         (List.exists
            (( = )
               (`String
                 "official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered"))
            blockers));
    let row =
      match json_list_member "map lookup summary" "rows" map_summary with
      | [ row ] -> row
      | rows ->
        assert_failure
          (Printf.sprintf "expected one map lookup summary row, got %d"
             (List.length rows))
    in
    assert_json_string "map lookup summary row" "circuit" "lookup_balance"
      row;
    assert_json_string "map lookup summary row" "wireOpcode"
      "wire.expr.map-lookup" row;
    assert_json_string "map lookup summary row" "loweringKind"
      "map-lookup-evidence" row;
    assert_json_string "map lookup summary row" "loweringStatus"
      "transcript-bound-map-read" row;
    assert_json_bool "map lookup summary row" "transcriptBound" true row;
    assert_json_string "map lookup summary row" "transcriptBindingMechanism"
      "ledger-transcript-op-program" row;
    assert_json_string "map lookup summary row" "mapReadOpProgram"
      "dup;idx(field);idx(key-as-value);popeq" row;
    assert_json_string "map lookup summary row" "mapReadPublicInputOrder"
      "key-fields-then-claimed-result-fields" row;
    assert_json_bool "map lookup summary row" "mapReadKeyDisclosed" true row;
    assert_json_bool "map lookup summary row" "mapWireLedgerBacked" true row;
    assert_json_string "map lookup summary row" "mapType"
      "Map<Bytes<32>, Uint<64>>" row;
    assert_json_string "map lookup summary row" "declaredKeyType" "Bytes<32>"
      row;
    assert_json_string "map lookup summary row" "declaredValueType" "Uint<64>"
      row;
    assert_json_string "map lookup summary row" "keyType" "Bytes<32>" row;
    assert_json_string "map lookup summary row" "valueType" "Uint<64>" row;
    assert_json_string "map lookup summary row" "proofInputPolicy"
      "transcript-op-public-inputs" row;
    assert_json_string "map lookup summary row" "duplicateKeyPolicyStatus"
      "adapter-rejects-duplicate-normalized-map-keys-before-proof-runner" row;
    let adapter_evidence =
      json_list_member "map lookup summary row" "adapterBoundEvidence" row
    in
    assert_equal
      ~printer:(fun evidence ->
        Yojson.Safe.to_string (`List evidence))
      [ `String "duplicate-key-rejection" ]
      adapter_evidence;
    let required_evidence =
      json_list_member "map lookup summary row" "requiredEvidence" row
    in
    assert_equal
      ~printer:(fun evidence ->
        Yojson.Safe.to_string (`List evidence))
      [
        `String "disclosed-key";
        `String "claimed-value-public-input";
        `String "duplicate-key-rejection";
      ]
      required_evidence;
    let row_blockers =
      json_list_member "map lookup summary row" "candidateBlockers" row
    in
    assert_equal ~printer:string_of_int 0 (List.length row_blockers);
  | Error _ -> assert_failure "expected Midnight map lookup preview Ok"

let pure_hash_midnight_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LSP-PURE-HASH-PREVIEW.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                           VALUE "cabol:zk:v".
01  DERIVED-KEY           OCTET-VECTOR LENGTH 32.

LINKAGE SECTION.
01  COMMIT-INPUTS.
    05  PASSING-SECRET    OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.

ENTRY-POINT COMMIT USING PASSING-SECRET.
    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, PASSING-SECRET)
        TO DERIVED-KEY.

    GOBACK RETURNING DERIVED-KEY.

END CONTRACT LSP-PURE-HASH-PREVIEW.
|}

let midnight_preview_includes_direct_zkir_plan _ =
  match
    compile_midnight_source ~filename:"lsp_pure_hash_preview.cabol"
      pure_hash_midnight_source
  with
  | Ok
      {
        direct_zkir_plan;
        proof_plan;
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
        diagnostics;
        _;
      } ->
    assert_equal [] diagnostics;
    assert_bool "proof plan exposes local proof inputs"
      (contains proof_plan {|"localProofInputs": {|});
    assert_bool "proof plan exposes entry argument inputs"
      (contains proof_plan {|"inputKind": "entry-argument"|});
    assert_bool "proof plan exposes return output"
      (contains proof_plan {|"outputKind": "return-value"|});
    assert_bool "direct plan has expected format"
      (contains direct_zkir_plan {|"format": "cabol-direct-zkir-plan"|});
    assert_bool "direct boundary has expected format"
      (contains direct_zkir_boundary
         {|"format": "cabol-direct-zkir-boundary"|});
    assert_bool "direct boundary records direct-ready status"
      (contains direct_zkir_boundary {|"status": "direct-boundary-ready"|});
    assert_bool "direct boundary records no proof requirement"
      (contains direct_zkir_boundary {|"proofRequired": false|});
    assert_bool "direct boundary records direct eligible circuit"
      (contains direct_zkir_boundary
         {|"directEligibleForRawTextCandidate": true|});
    assert_bool "direct boundary records public input"
      (contains direct_zkir_boundary {|"role": "public-argument"|});
    assert_bool "pure circuit is eligible"
      (contains direct_zkir_plan {|"eligibleCircuits": [ "commit" ]|});
    assert_bool "value table is exposed"
      (contains direct_zkir_plan {|"values": [|});
    assert_bool "public input role is exposed"
      (contains direct_zkir_plan {|"role": "public-input"|});
    assert_bool "constant role is exposed"
      (contains direct_zkir_plan {|"role": "constant"|});
    assert_bool "working role is exposed"
      (contains direct_zkir_plan {|"role": "working"|});
    assert_bool "expression table is exposed"
      (contains direct_zkir_plan {|"expressions": [|});
    assert_bool "assign operation has stable id"
      (contains direct_zkir_plan {|"id": "op-0001"|});
    assert_bool "assign operation exposes read edge"
      (contains direct_zkir_plan {|"reads": [ "expr-0001" ]|});
    assert_bool "assign operation exposes write edge"
      (contains direct_zkir_plan {|"writes": [ "derived_key" ]|});
    assert_bool "assign operation exposes expression read edge"
      (contains direct_zkir_plan {|"expressionReads": [ "expr-0001" ]|});
    assert_bool "assign operation exposes value read edge"
      (contains direct_zkir_plan
         {|"valueReads": [ "domain_separator", "passing_secret" ]|});
    assert_bool "assign operation exposes value write edge"
      (contains direct_zkir_plan {|"valueWrites": [ "derived_key" ]|});
    assert_bool "hash operation has stable expression id"
      (contains direct_zkir_plan {|"id": "expr-0001"|});
    assert_bool "persistent hash node is exposed"
      (contains direct_zkir_plan {|"kind": "persistent-hash"|});
    assert_bool "persistent hash type arguments are exposed"
      (contains direct_zkir_plan
         {|"typeArguments": [ "Bytes<10>", "Bytes<32>" ]|});
    assert_bool "public argument reference node is exposed"
      (contains direct_zkir_plan {|"name": "passing_secret"|});
    assert_bool "return expression has stable id"
      (contains direct_zkir_plan {|"id": "expr-0004"|});
    assert_bool "return operation has stable id"
      (contains direct_zkir_plan {|"id": "op-0002"|});
    assert_bool "return operation exposes value read edge"
      (contains direct_zkir_plan {|"valueReads": [ "derived_key" ]|});
    assert_bool "direct draft has expected format"
      (contains direct_zkir_draft {|"format": "cabol-direct-zkir-draft"|});
    assert_bool "direct draft records eligible circuit"
      (contains direct_zkir_draft {|"eligibleCircuits": [ "commit" ]|});
    assert_bool "direct draft records ready circuit"
      (contains direct_zkir_draft {|"draftReady": true|});
    assert_bool "direct draft exposes instruction order"
      (contains direct_zkir_draft
         {|"instructionOrder": [ "instr-0001", "instr-0002" ]|});
    assert_bool "direct draft exposes assign opcode"
      (contains direct_zkir_draft {|"opcode": "draft.assign-expression"|});
    assert_bool "direct draft exposes return opcode"
      (contains direct_zkir_draft {|"opcode": "draft.return-expression"|});
    assert_bool "direct draft exposes expression evaluation order"
      (contains direct_zkir_draft {|"expressionEvaluationOrder": [|});
    assert_bool "direct draft carries expression ids in the evaluation order"
      (contains direct_zkir_draft {|"expr-0001"|});
    assert_bool "direct draft exposes expression instruction order"
      (contains direct_zkir_draft {|"expressionInstructionOrder": [|});
    assert_bool "direct draft exposes reference expression opcode"
      (contains direct_zkir_draft {|"opcode": "draft.expr.reference"|});
    assert_bool "direct draft exposes hash expression opcode"
      (contains direct_zkir_draft {|"opcode": "draft.expr.persistent-hash"|});
    assert_bool "direct draft exposes hash child wires"
      (contains direct_zkir_draft {|"childExpressionInputWireIds": [|});
    assert_bool "direct draft exposes hash argument wires"
      (contains direct_zkir_draft {|"argumentExpressionInputWireIds": [|});
    assert_bool "direct draft exposes wire table"
      (contains direct_zkir_draft {|"wireTable": [|});
    assert_bool "direct draft exposes value wire"
      (contains direct_zkir_draft {|"wireId": "wire-0001"|});
    assert_bool "direct draft exposes expression wire"
      (contains direct_zkir_draft {|"sourceKind": "expression"|});
    assert_bool "direct draft exposes assign expression input wire"
      (contains direct_zkir_draft
         {|"expressionInputWireIds": [ "wire-0004" ]|});
    assert_bool "direct draft exposes assign value input wires"
      (contains direct_zkir_draft
         {|"valueInputWireIds": [ "wire-0002", "wire-0001" ]|});
    assert_bool "direct draft exposes assign output wire"
      (contains direct_zkir_draft {|"valueOutputWireIds": [ "wire-0003" ]|});
    assert_bool "direct draft exposes aggregate assign input wires"
      (contains direct_zkir_draft
         {|"inputWireIds": [ "wire-0004", "wire-0002", "wire-0001" ]|});
    assert_bool "direct draft exposes aggregate assign output wire"
      (contains direct_zkir_draft {|"outputWireIds": [ "wire-0003" ]|});
    assert_bool "direct draft resolves all wire refs"
      (not (contains direct_zkir_draft "wire-unknown:"));
    assert_bool "wire program has expected format"
      (contains direct_zkir_wire_program
         {|"format": "cabol-direct-zkir-wire-program"|});
    assert_bool "wire program records ready pure circuit"
      (contains direct_zkir_wire_program {|"status": "wire-program-ready"|});
    assert_bool "wire program records emitted circuit"
      (contains direct_zkir_wire_program
         {|"wireProgramCircuits": [ "commit" ]|});
    assert_bool "wire program is encoder-ready"
      (contains direct_zkir_wire_program {|"readyForEncoder": true|});
    assert_bool "wire program records supported opcodes"
      (contains direct_zkir_wire_program {|"supportedWireOpcodes": true|});
    assert_bool "wire program records resolved wires"
      (contains direct_zkir_wire_program {|"resolvedWireReferences": true|});
    assert_bool "wire program records no unsupported wire opcodes"
      (contains direct_zkir_wire_program {|"unsupportedWireOpcodes": []|});
    assert_bool "wire program records no unknown wires"
      (contains direct_zkir_wire_program {|"unknownWireReferences": []|});
    assert_bool "wire program records persistent hash opcode"
      (contains direct_zkir_wire_program
         {|"wireOpcode": "wire.expr.persistent-hash"|});
    assert_bool "wire program records assign opcode"
      (contains direct_zkir_wire_program {|"wireOpcode": "wire.assign"|});
    assert_bool "wire program records return opcode"
      (contains direct_zkir_wire_program {|"wireOpcode": "wire.return"|});
    assert_bool "wire program keeps official ZKIR disabled"
      (contains direct_zkir_wire_program {|"officialZkir": false|});
    assert_bool "wire program keeps raw emitter disabled"
      (contains direct_zkir_wire_program {|"rawZkirEmitted": false|});
    assert_bool "encoder input has expected format"
      (contains direct_zkir_encoder_input
         {|"format": "cabol-direct-zkir-encoder-input"|});
    assert_bool "encoder input records ready pure circuit"
      (contains direct_zkir_encoder_input {|"status": "encoder-input-ready"|});
    assert_bool "encoder input records emitted circuit"
      (contains direct_zkir_encoder_input
         {|"encoderInputCircuits": [ "commit" ]|});
    assert_bool "encoder input is encoder-ready"
      (contains direct_zkir_encoder_input {|"readyForEncoder": true|});
    assert_bool "encoder input is raw-encoder-ready"
      (contains direct_zkir_encoder_input {|"readyForRawEncoder": true|});
    assert_bool "encoder input validates known wires"
      (contains direct_zkir_encoder_input {|"knownWireReferences": true|});
    assert_bool "encoder input validates supported opcodes"
      (contains direct_zkir_encoder_input {|"supportedWireOpcodes": true|});
    assert_bool "encoder input validates payload metadata"
      (contains direct_zkir_encoder_input {|"payloadsComplete": true|});
    assert_bool "encoder input records no unknown wires"
      (contains direct_zkir_encoder_input {|"unknownWireReferences": []|});
    assert_bool "encoder input records no unsupported opcodes"
      (contains direct_zkir_encoder_input {|"unsupportedWireOpcodes": []|});
    assert_bool "encoder input records no missing payload fields"
      (contains direct_zkir_encoder_input {|"missingPayloadFields": []|});
    assert_bool "encoder input links source wire program"
      (contains direct_zkir_encoder_input
         {|"sourceWireProgram": "contract.direct-zkir-wire-program.json"|});
    assert_bool "encoder input records public input wires"
      (contains direct_zkir_encoder_input {|"publicInputWireIds": [|});
    assert_bool "encoder input records return wires"
      (contains direct_zkir_encoder_input {|"returnWireIds": [|});
    assert_bool "encoder input records persistent hash opcode"
      (contains direct_zkir_encoder_input
         {|"wireOpcode": "wire.expr.persistent-hash"|});
    assert_bool "encoder input records assign opcode"
      (contains direct_zkir_encoder_input {|"wireOpcode": "wire.assign"|});
    assert_bool "encoder input records return opcode"
      (contains direct_zkir_encoder_input {|"wireOpcode": "wire.return"|});
    assert_bool "encoder input records encoder payloads"
      (contains direct_zkir_encoder_input {|"encoderPayload": {|});
    assert_bool "encoder input records hash type arguments"
      (contains direct_zkir_encoder_input
         {|"typeArguments": [ "Bytes<10>", "Bytes<32>" ]|});
    assert_bool "encoder input records hash argument wires"
      (contains direct_zkir_encoder_input {|"argumentExpressionInputWireIds": [|});
    assert_bool "encoder input records assign target"
      (contains direct_zkir_encoder_input {|"target": "derived_key"|});
    assert_bool "encoder input records assign target type"
      (contains direct_zkir_encoder_input {|"targetType": "Bytes<32>"|});
    assert_bool "encoder input records return type"
      (contains direct_zkir_encoder_input {|"returnType": "Bytes<32>"|});
    assert_bool "encoder input strips source instruction bodies"
      (not (contains direct_zkir_encoder_input {|"sourceInstruction":|}));
    assert_bool "official emitter records pure public candidate"
      (contains direct_zkir_official_emitter
         {|"status": "typed-model-ready-official-format-unimplemented"|});
    assert_bool "official emitter records pure validation status"
      (contains direct_zkir_official_emitter
         {|"officialEmitterValidationStatus": "typed-model-valid-official-format-unimplemented"|});
    assert_bool "official emitter records pure typed payloads"
      (contains direct_zkir_official_emitter {|"typedPayloadReady": true|});
    assert_bool "official emitter records hash payload kind"
      (contains direct_zkir_official_emitter
         {|"payloadKind": "persistent-hash"|});
    assert_bool "official text candidate records pure candidate"
      (contains direct_zkir_official_text
         {|"status": "official-text-candidate-ready"|});
    assert_bool "official text candidate remains non-official"
      (contains direct_zkir_official_text {|"officialZkir": false|});
    assert_bool "official text candidate records AST count"
      (contains direct_zkir_official_text
         {|"officialTextAstBuiltCount": 1|});
    assert_bool "official text candidate records AST format"
      (contains direct_zkir_official_text
         {|"format": "cabol-official-direct-zkir-text-ast"|});
    assert_bool "official text candidate records deterministic AST"
      (contains direct_zkir_official_text
         {|"deterministicAstTraversal": true|});
    assert_bool "official text candidate contains persistent hash line"
      (contains direct_zkir_official_text {|persistent-hash|});
    assert_bool "official emitter records pure candidate circuit"
      (contains direct_zkir_official_emitter
         {|"phaseScopeCandidateCircuits": [ "commit" ]|});
    assert_bool "official emitter records deterministic boundary circuit"
      (contains direct_zkir_official_emitter
         {|"deterministicBoundaryCandidateCircuits": [ "commit" ]|});
    assert_bool "official emitter map preserves instruction refs"
      (contains direct_zkir_official_emitter_map
         {|"sourceInstructionRef": {|});
    assert_bool "raw preview has expected format"
      (contains direct_zkir_raw_preview
         {|"format": "cabol-direct-zkir-raw-preview"|});
    assert_bool "raw preview records ready pure circuit"
      (contains direct_zkir_raw_preview {|"status": "raw-preview-ready"|});
    assert_bool "raw preview records emitted circuit"
      (contains direct_zkir_raw_preview
         {|"rawPreviewCircuits": [ "commit" ]|});
    assert_bool "raw preview emits text"
      (contains direct_zkir_raw_preview {|"rawPreviewEmitted": true|});
    assert_bool "raw preview records sidecar path"
      (contains direct_zkir_raw_preview
         {|"rawPreviewPath": "direct-zkir/raw-preview/commit.zkir.preview"|});
    assert_bool "raw preview records map sidecar path"
      (contains direct_zkir_raw_preview
         {|"rawPreviewMapPath": "direct-zkir/raw-preview/commit.zkir.preview.map.json"|});
    assert_bool "raw preview records sidecar file list"
      (contains direct_zkir_raw_preview
         {|"rawPreviewFiles": [ "direct-zkir/raw-preview/commit.zkir.preview" ]|});
    assert_bool "raw preview records map sidecar file list"
      (contains direct_zkir_raw_preview {|"rawPreviewMapFiles": [|}
      && contains direct_zkir_raw_preview
           {|"direct-zkir/raw-preview/commit.zkir.preview.map.json"|});
    assert_bool "raw preview records program sidecar file list"
      (contains direct_zkir_raw_preview {|"rawPreviewProgramFiles": [|}
      && contains direct_zkir_raw_preview
           {|"direct-zkir/raw-preview/commit.zkir.preview.program.json"|});
    let raw_preview_map_path, raw_preview_map_content =
      match direct_zkir_raw_preview_maps with
      | [ row ] -> row
      | rows ->
          assert_failure
            (Printf.sprintf "expected one raw-preview map sidecar, got %d"
               (List.length rows))
    in
    assert_equal
      "direct-zkir/raw-preview/commit.zkir.preview.map.json"
      raw_preview_map_path;
    assert_bool "raw-preview map content has expected format"
      (contains raw_preview_map_content
         {|"format": "cabol-direct-zkir-raw-preview-map"|});
    assert_bool "raw-preview map content maps preview path"
      (contains raw_preview_map_content
         {|"rawPreviewPath": "direct-zkir/raw-preview/commit.zkir.preview"|});
    assert_bool "raw-preview map content records line mappings"
      (contains raw_preview_map_content {|"lineMappings": [|});
    assert_bool "raw-preview map content records instruction rows"
      (contains raw_preview_map_content {|"kind": "instruction"|});
    assert_bool "raw-preview map content records payload summaries"
      (contains raw_preview_map_content
         {|"payloadSummary": "persistent-hash<Bytes<10>, Bytes<32>|});
    let raw_preview_program_path, raw_preview_program_content =
      match direct_zkir_raw_preview_programs with
      | [ row ] -> row
      | rows ->
          assert_failure
            (Printf.sprintf "expected one raw-preview program sidecar, got %d"
               (List.length rows))
    in
    assert_equal
      "direct-zkir/raw-preview/commit.zkir.preview.program.json"
      raw_preview_program_path;
    assert_bool "raw-preview program content has expected format"
      (contains raw_preview_program_content
         {|"format": "cabol-direct-zkir-raw-preview-program"|});
    assert_bool "raw-preview program content records structured program"
      (contains raw_preview_program_content {|"rawPreviewProgram": [|});
    assert_bool "raw-preview program content records hash preview opcode"
      (contains raw_preview_program_content
         {|"previewOpcode": "expr.persistent-hash"|});
    assert_bool "raw-preview program content carries encoder payload"
      (contains raw_preview_program_content {|"encoderPayload": {|});
    assert_bool "raw-preview program content validates rows"
      (contains raw_preview_program_content
         {|"rawPreviewProgramValidation": {|});
    assert_bool "raw-preview program content rows complete"
      (contains raw_preview_program_content {|"programRowsComplete": true|});
    assert_bool "raw-preview program content line aligned"
      (contains raw_preview_program_content
         {|"programLineNumbersAligned": true|});
    let raw_encoder_path, raw_encoder_content =
      match direct_zkir_raw_encoder_programs with
      | [ row ] -> row
      | rows ->
          assert_failure
            (Printf.sprintf "expected one raw-encoder sidecar, got %d"
               (List.length rows))
    in
    assert_equal "direct-zkir/raw-encoder/commit.zkir.encoder.json"
      raw_encoder_path;
    assert_bool "raw-encoder content has expected format"
      (contains raw_encoder_content
         {|"format": "cabol-direct-zkir-raw-encoder-program"|});
    assert_bool "raw-encoder content records structured program"
      (contains raw_encoder_content {|"rawEncoderProgram": [|});
    assert_bool "raw-encoder content records hash encoder opcode"
      (contains raw_encoder_content
         {|"encoderOpcode": "encode.expr.persistent-hash"|});
    assert_bool "raw-encoder content carries encoder payload"
      (contains raw_encoder_content {|"encoderPayload": {|});
    assert_bool "raw-encoder content validates rows"
      (contains raw_encoder_content {|"rawEncoderRowsComplete": true|});
    assert_bool "raw-encoder content validates payloads"
      (contains raw_encoder_content {|"rawEncoderPayloadsComplete": true|});
    let raw_text_candidate_path, raw_text_candidate_content =
      match direct_zkir_raw_text_candidate_files with
      | [ row ] -> row
      | rows ->
          assert_failure
            (Printf.sprintf "expected one raw text candidate sidecar, got %d"
               (List.length rows))
    in
    assert_equal "direct-zkir/raw-text/commit.zkir.candidate"
      raw_text_candidate_path;
    assert_bool "raw text candidate has expected format"
      (contains direct_zkir_raw_text_candidate
         {|"format": "cabol-direct-zkir-raw-text-candidate"|});
    assert_bool "raw text candidate records ready pure circuit"
      (contains direct_zkir_raw_text_candidate
         {|"status": "raw-text-candidate-ready"|});
    assert_bool "raw text candidate emits sidecar"
      (contains direct_zkir_raw_text_candidate
         {|"rawTextCandidateEmitted": true|});
    assert_bool "raw text candidate lists sidecar path"
      (contains direct_zkir_raw_text_candidate
         {|"rawTextCandidateFiles": [ "direct-zkir/raw-text/commit.zkir.candidate" ]|});
    assert_bool "raw text candidate lists map sidecar path"
      (contains direct_zkir_raw_text_candidate {|"rawTextCandidateMapFiles": [|}
      && contains direct_zkir_raw_text_candidate
           {|"direct-zkir/raw-text/commit.zkir.candidate.map.json"|});
    let raw_text_candidate_map_path, raw_text_candidate_map_content =
      match direct_zkir_raw_text_candidate_maps with
      | [ row ] -> row
      | rows ->
          assert_failure
            (Printf.sprintf
               "expected one raw text candidate map sidecar, got %d"
               (List.length rows))
    in
    assert_equal "direct-zkir/raw-text/commit.zkir.candidate.map.json"
      raw_text_candidate_map_path;
    assert_bool "raw text candidate map has expected format"
      (contains raw_text_candidate_map_content
         {|"format": "cabol-direct-zkir-raw-text-candidate-map"|});
    assert_bool "raw text candidate map names candidate path"
      (contains raw_text_candidate_map_content
         {|"rawTextCandidatePath": "direct-zkir/raw-text/commit.zkir.candidate"|});
    assert_bool "raw text candidate map records line mappings"
      (contains raw_text_candidate_map_content {|"lineMappings": [|});
    assert_bool "raw text candidate map records instruction rows"
      (contains raw_text_candidate_map_content {|"kind": "instruction"|});
    assert_bool "raw text candidate map records source preview lines"
      (contains raw_text_candidate_map_content {|"sourcePreviewLine": |});
    assert_bool "raw text candidate map records payload summaries"
      (contains raw_text_candidate_map_content
         {|"payloadSummary": "persistent-hash<Bytes<10>, Bytes<32>|});
    assert_bool "raw text candidate validates input raw encoder"
      (contains direct_zkir_raw_text_candidate
         {|"inputRawEncoderReady": true|});
    assert_bool "raw text candidate validates rows"
      (contains direct_zkir_raw_text_candidate
         {|"rawTextCandidateRowsComplete": true|});
    assert_bool "raw text candidate validates encoder payloads"
      (contains direct_zkir_raw_text_candidate
         {|"rawEncoderPayloadsComplete": true|});
    assert_bool "raw text candidate supports text opcodes"
      (contains direct_zkir_raw_text_candidate
         {|"supportedTextOpcodes": true|});
    assert_bool "raw text candidate keeps official ZKIR disabled"
      (contains direct_zkir_raw_text_candidate {|"officialZkir": false|});
    assert_bool "raw text candidate keeps raw emitter disabled"
      (contains direct_zkir_raw_text_candidate {|"rawZkirEmitted": false|});
    assert_bool "raw text candidate carries text"
      (contains direct_zkir_raw_text_candidate
         {|"rawTextCandidateText": "; cabol-direct-zkir-raw-text-candidate v1|});
    assert_bool "raw text candidate sidecar has header"
      (contains raw_text_candidate_content
         "; cabol-direct-zkir-raw-text-candidate v1");
    assert_bool "raw text candidate sidecar marks non-official"
      (contains raw_text_candidate_content "; official-zkir=false");
    assert_bool "raw text candidate sidecar names circuit"
      (contains raw_text_candidate_content
         "circuit commit returns Bytes<32> {");
    assert_bool "raw text candidate sidecar records hash opcode"
      (contains raw_text_candidate_content "encode.expr.persistent-hash");
    assert_bool "raw text candidate sidecar records assign opcode"
      (contains raw_text_candidate_content "encode.assign");
    assert_bool "raw text candidate sidecar records return opcode"
      (contains raw_text_candidate_content "encode.return");
    let raw_artifact_path, raw_artifact_content =
      match direct_zkir_raw_artifact_files with
      | [ row ] -> row
      | rows ->
          assert_failure
            (Printf.sprintf "expected one raw artifact sidecar, got %d"
               (List.length rows))
    in
    assert_equal "direct-zkir/raw-artifact/commit.zkir.experimental"
      raw_artifact_path;
    assert_equal raw_text_candidate_content raw_artifact_content;
    let raw_artifact_map_path, raw_artifact_map_content =
      match direct_zkir_raw_artifact_maps with
      | [ row ] -> row
      | rows ->
          assert_failure
            (Printf.sprintf "expected one raw artifact map sidecar, got %d"
               (List.length rows))
    in
    assert_equal "direct-zkir/raw-artifact/commit.zkir.experimental.map.json"
      raw_artifact_map_path;
    assert_bool "raw artifact has expected format"
      (contains direct_zkir_raw_artifact
         {|"format": "cabol-direct-zkir-raw-artifact"|});
    assert_bool "raw artifact records ready pure circuit"
      (contains direct_zkir_raw_artifact
         {|"status": "direct-raw-artifact-ready"|});
    assert_bool "raw artifact emits sidecar"
      (contains direct_zkir_raw_artifact
         {|"directRawArtifactEmitted": true|});
    assert_bool "raw artifact validates source candidate"
      (contains direct_zkir_raw_artifact
         {|"inputRawTextCandidateReady": true|});
    assert_bool "raw artifact matches candidate digest"
      (contains direct_zkir_raw_artifact
         {|"directRawArtifactMatchesCandidateDigest": true|});
    assert_bool "raw artifact validates source candidate map"
      (contains direct_zkir_raw_artifact
         {|"sourceRawTextCandidateMapPresent": true|});
    assert_bool "raw artifact validates source line mappings"
      (contains direct_zkir_raw_artifact
         {|"sourceRawTextCandidateLineMappingsPresent": true|});
    assert_bool "raw artifact validates complete source line mappings"
      (contains direct_zkir_raw_artifact
         {|"sourceRawTextCandidateLineMappingsCoverArtifact": true|});
    assert_bool "raw artifact validates mapping fields"
      (contains direct_zkir_raw_artifact
         {|"sourceRawTextCandidateLineMappingFieldsComplete": true|});
    assert_bool "raw artifact validates mapping kinds"
      (contains direct_zkir_raw_artifact
         {|"sourceRawTextCandidateLineMappingKindsComplete": true|});
    assert_bool "raw artifact validates instruction mappings"
      (contains direct_zkir_raw_artifact
         {|"sourceRawTextCandidateInstructionMappingsComplete": true|});
    assert_bool "raw artifact records no missing mapping fields"
      (contains direct_zkir_raw_artifact
         {|"missingSourceRawTextCandidateLineMappingFields": []|});
    assert_bool "raw artifact records no mismatched mapping kinds"
      (contains direct_zkir_raw_artifact
         {|"mismatchedSourceRawTextCandidateLineMappingKinds": []|});
    assert_bool "raw artifact records no missing instruction mappings"
      (contains direct_zkir_raw_artifact
         {|"missingSourceRawTextCandidateInstructionMappingFields": []|});
    assert_bool "raw artifact records source line mapping count"
      (contains direct_zkir_raw_artifact
         {|"sourceRawTextCandidateLineMappingCount": 14|});
    assert_bool "raw artifact records computed line count"
      (contains direct_zkir_raw_artifact
         {|"directRawArtifactLineCount": 14|});
    assert_bool "raw artifact carries source candidate mappings"
      (contains direct_zkir_raw_artifact
         {|"sourceRawTextCandidateLineMappings": [|});
    assert_bool "raw artifact carries source candidate map digest"
      (contains direct_zkir_raw_artifact
         (Digest.string raw_text_candidate_map_content |> Digest.to_hex));
    assert_bool "raw artifact keeps official ZKIR disabled"
      (contains direct_zkir_raw_artifact {|"officialZkir": false|});
    assert_bool "raw artifact keeps raw emitter disabled"
      (contains direct_zkir_raw_artifact {|"rawZkirEmitted": false|});
    assert_bool "raw artifact map has expected format"
      (contains raw_artifact_map_content
         {|"format": "cabol-direct-zkir-raw-artifact-map"|});
    assert_bool "raw artifact map names artifact path"
      (contains raw_artifact_map_content
         {|"directRawArtifactPath": "direct-zkir/raw-artifact/commit.zkir.experimental"|});
    assert_bool "raw artifact map names source candidate path"
      (contains raw_artifact_map_content
         {|"sourceRawTextCandidatePath": "direct-zkir/raw-text/commit.zkir.candidate"|});
    assert_bool "raw artifact map carries source candidate map digest"
      (contains raw_artifact_map_content
         (Digest.string raw_text_candidate_map_content |> Digest.to_hex));
    assert_bool "raw artifact map records line mappings"
      (contains raw_artifact_map_content {|"lineMappings": [|});
    assert_bool "raw artifact map records line mapping count"
      (contains raw_artifact_map_content {|"lineMappingCount": 14|});
    assert_bool "raw artifact map records instruction rows"
      (contains raw_artifact_map_content {|"kind": "instruction"|});
    assert_bool "raw artifact map records source preview lines"
      (contains raw_artifact_map_content {|"sourcePreviewLine": |});
    assert_bool "raw artifact map records payload summaries"
      (contains raw_artifact_map_content
         {|"payloadSummary": "persistent-hash<Bytes<10>, Bytes<32>|});
    assert_bool "raw preview is comparison-ready"
      (contains direct_zkir_raw_preview {|"readyForComparison": true|});
    assert_bool "raw preview validates program completeness"
      (contains direct_zkir_raw_preview {|"rawPreviewProgramComplete": true|});
    assert_bool "raw preview records structured program count"
      (contains direct_zkir_raw_preview
         {|"rawPreviewProgramInstructionCount": 6|});
    assert_bool "raw preview records structured program"
      (contains direct_zkir_raw_preview {|"rawPreviewProgram": [|});
    assert_bool "raw preview program records hash preview opcode"
      (contains direct_zkir_raw_preview
         {|"previewOpcode": "expr.persistent-hash"|});
    assert_bool "raw preview program records assign preview opcode"
      (contains direct_zkir_raw_preview {|"previewOpcode": "assign"|});
    assert_bool "raw preview program records return preview opcode"
      (contains direct_zkir_raw_preview {|"previewOpcode": "return"|});
    assert_bool "raw preview program carries encoder payload"
      (contains direct_zkir_raw_preview {|"encoderPayload": {|});
    assert_bool "raw preview program validation is present"
      (contains direct_zkir_raw_preview {|"rawPreviewProgramValidation": {|});
    assert_bool "raw preview program rows are complete"
      (contains direct_zkir_raw_preview {|"programRowsComplete": true|});
    assert_bool "raw preview program rows are line-aligned"
      (contains direct_zkir_raw_preview
         {|"programLineNumbersAligned": true|});
    assert_bool "raw preview program rows have payloads"
      (contains direct_zkir_raw_preview
         {|"programRowsHaveEncoderPayloads": true|});
    assert_bool "raw preview program records no missing fields"
      (contains direct_zkir_raw_preview {|"missingProgramFields": []|});
    assert_bool "raw preview records non-empty text"
      (contains direct_zkir_raw_preview {|"rawPreviewNonEmpty": true|});
    assert_bool "raw preview records digest"
      (contains direct_zkir_raw_preview {|"rawPreviewDigest": "|});
    assert_bool "raw preview records digest algorithm"
      (contains direct_zkir_raw_preview {|"digestAlgorithm": "md5"|});
    assert_bool "raw preview links encoder input"
      (contains direct_zkir_raw_preview
         {|"sourceEncoderInput": "contract.direct-zkir-encoder-input.json"|});
    assert_bool "raw preview carries preview text"
      (contains direct_zkir_raw_preview
         {|"rawPreviewText": "; cabol-direct-zkir-raw-preview v1|});
    assert_bool "raw preview names circuit"
      (contains direct_zkir_raw_preview {|circuit commit returns Bytes<32> {|});
    assert_bool "raw preview records persistent hash opcode"
      (contains direct_zkir_raw_preview {|wire.expr.persistent-hash|});
    assert_bool "raw preview records hash payload summary"
      (contains direct_zkir_raw_preview
         {|persistent-hash<Bytes<10>, Bytes<32>|});
    assert_bool "raw preview records assign payload summary"
      (contains direct_zkir_raw_preview
         {|assign derived_key:Bytes<32>|});
    assert_bool "raw preview records return payload summary"
      (contains direct_zkir_raw_preview
         {|return Bytes<32>|});
    assert_bool "raw preview keeps official ZKIR disabled"
      (contains direct_zkir_raw_preview {|"officialZkir": false|});
    assert_bool "raw preview keeps raw emitter disabled"
      (contains direct_zkir_raw_preview {|"rawZkirEmitted": false|});
    assert_bool "raw encoder has expected format"
      (contains direct_zkir_raw_encoder
         {|"format": "cabol-direct-zkir-raw-encoder"|});
    assert_bool "raw encoder records ready pure circuit"
      (contains direct_zkir_raw_encoder {|"status": "raw-encoder-ready"|});
    assert_bool "raw encoder emits program"
      (contains direct_zkir_raw_encoder {|"rawEncoderEmitted": true|});
    assert_bool "raw encoder lists sidecar path"
      (contains direct_zkir_raw_encoder
         {|"rawEncoderFiles": [ "direct-zkir/raw-encoder/commit.zkir.encoder.json" ]|});
    assert_bool "raw encoder validates source preview"
      (contains direct_zkir_raw_encoder {|"inputRawPreviewReady": true|});
    assert_bool "raw encoder validates source program"
      (contains direct_zkir_raw_encoder {|"rawPreviewProgramComplete": true|});
    assert_bool "raw encoder rows are complete"
      (contains direct_zkir_raw_encoder {|"rawEncoderRowsComplete": true|});
    assert_bool "raw encoder payloads are complete"
      (contains direct_zkir_raw_encoder {|"rawEncoderPayloadsComplete": true|});
    assert_bool "raw encoder supports opcodes"
      (contains direct_zkir_raw_encoder {|"supportedEncoderOpcodes": true|});
    assert_bool "raw encoder records hash encoder opcode"
      (contains direct_zkir_raw_encoder
         {|"encoderOpcode": "encode.expr.persistent-hash"|});
    assert_bool "raw encoder records assign encoder opcode"
      (contains direct_zkir_raw_encoder {|"encoderOpcode": "encode.assign"|});
    assert_bool "raw encoder records return encoder opcode"
      (contains direct_zkir_raw_encoder {|"encoderOpcode": "encode.return"|});
    assert_bool "raw encoder keeps official ZKIR disabled"
      (contains direct_zkir_raw_encoder {|"officialZkir": false|});
    assert_bool "raw encoder keeps raw emitter disabled"
      (contains direct_zkir_raw_encoder {|"rawZkirEmitted": false|});
    assert_bool "direct comparison has expected format"
      (contains direct_zkir_comparison
         {|"format": "cabol-direct-zkir-comparison"|});
    assert_bool "direct comparison records eligible circuit"
      (contains direct_zkir_comparison {|"eligibleCircuits": [ "commit" ]|});
    assert_bool "direct comparison links wire program artifact"
      (contains direct_zkir_comparison
         {|"wireProgramArtifact": "contract.direct-zkir-wire-program.json"|});
    assert_bool "direct comparison links boundary artifact"
      (contains direct_zkir_comparison
         {|"boundaryArtifact": "contract.direct-zkir-boundary.json"|});
    assert_bool "direct comparison links encoder input artifact"
      (contains direct_zkir_comparison
         {|"encoderInputArtifact": "contract.direct-zkir-encoder-input.json"|});
    assert_bool "direct comparison links raw preview artifact"
      (contains direct_zkir_comparison
         {|"rawPreviewArtifact": "contract.direct-zkir-raw-preview.json"|});
    assert_bool "direct comparison links raw encoder artifact"
      (contains direct_zkir_comparison
         {|"rawEncoderArtifact": "contract.direct-zkir-raw-encoder.json"|});
    assert_bool "direct comparison links raw text candidate artifact"
      (contains direct_zkir_comparison
         {|"rawTextCandidateArtifact": "contract.direct-zkir-raw-text.json"|});
    assert_bool "direct comparison links raw artifact artifact"
      (contains direct_zkir_comparison
         {|"rawArtifactArtifact": "contract.direct-zkir-raw-artifact.json"|});
    assert_bool "direct comparison lists raw preview sidecar path"
      (contains direct_zkir_comparison
         {|"rawPreviewFiles": [ "direct-zkir/raw-preview/commit.zkir.preview" ]|});
    assert_bool "direct comparison lists raw preview map sidecar path"
      (contains direct_zkir_comparison {|"rawPreviewMapFiles": [|}
      && contains direct_zkir_comparison
           {|"direct-zkir/raw-preview/commit.zkir.preview.map.json"|});
    assert_bool "direct comparison lists raw preview program sidecar path"
      (contains direct_zkir_comparison {|"rawPreviewProgramFiles": [|}
      && contains direct_zkir_comparison
           {|"direct-zkir/raw-preview/commit.zkir.preview.program.json"|});
    assert_bool "direct comparison lists raw encoder sidecar path"
      (contains direct_zkir_comparison
         {|"rawEncoderFiles": [ "direct-zkir/raw-encoder/commit.zkir.encoder.json" ]|});
    assert_bool "direct comparison lists raw text candidate sidecar path"
      (contains direct_zkir_comparison
         {|"rawTextCandidateFiles": [ "direct-zkir/raw-text/commit.zkir.candidate" ]|});
    assert_bool "direct comparison lists raw text candidate map sidecar path"
      (contains direct_zkir_comparison {|"rawTextCandidateMapFiles": [|}
      && contains direct_zkir_comparison
           {|"direct-zkir/raw-text/commit.zkir.candidate.map.json"|});
    assert_bool "direct comparison lists raw artifact sidecar path"
      (contains direct_zkir_comparison {|"rawArtifactFiles": [|}
      && contains direct_zkir_comparison
           {|"direct-zkir/raw-artifact/commit.zkir.experimental"|});
    assert_bool "direct comparison lists raw artifact map sidecar path"
      (contains direct_zkir_comparison {|"rawArtifactMapFiles": [|}
      && contains direct_zkir_comparison
           {|"direct-zkir/raw-artifact/commit.zkir.experimental.map.json"|});
    assert_bool "direct comparison records wire program readiness"
      (contains direct_zkir_comparison {|"wireProgramReady": true|});
    assert_bool "direct comparison carries direct wire program"
      (contains direct_zkir_comparison {|"directWireProgram": {|});
    assert_bool "direct comparison carries direct boundary"
      (contains direct_zkir_comparison {|"directBoundary": {|});
    assert_bool "direct comparison carries encoder readiness"
      (contains direct_zkir_comparison {|"readyForEncoder": true|});
    assert_bool "direct comparison records raw preview readiness"
      (contains direct_zkir_comparison {|"rawPreviewReady": true|});
    assert_bool "direct comparison records preview sidecar digest match"
      (contains direct_zkir_comparison
         {|"rawPreviewSidecarMatchesDigest": true|});
    assert_bool
      "direct comparison records preview map sidecar digest match"
      (contains direct_zkir_comparison
         {|"rawPreviewMapSidecarMatchesDigest": true|});
    assert_bool
      "direct comparison records preview program sidecar digest match"
      (contains direct_zkir_comparison
         {|"rawPreviewProgramSidecarMatchesDigest": true|});
    assert_bool "direct comparison records raw encoder readiness"
      (contains direct_zkir_comparison {|"rawEncoderReady": true|});
    assert_bool "direct comparison records raw encoder sidecar digest match"
      (contains direct_zkir_comparison
         {|"rawEncoderSidecarMatchesDigest": true|});
    assert_bool "direct comparison records raw encoder payload readiness"
      (contains direct_zkir_comparison
         {|"rawEncoderPayloadsComplete": true|});
    assert_bool "direct comparison records raw text candidate readiness"
      (contains direct_zkir_comparison {|"rawTextCandidateReady": true|});
    assert_bool "direct comparison records raw text sidecar digest match"
      (contains direct_zkir_comparison
         {|"rawTextCandidateSidecarMatchesDigest": true|});
    assert_bool
      "direct comparison records raw text map sidecar digest match"
      (contains direct_zkir_comparison
         {|"rawTextCandidateMapSidecarMatchesDigest": true|});
    assert_bool "direct comparison records raw artifact readiness"
      (contains direct_zkir_comparison {|"rawArtifactReady": true|});
    assert_bool "direct comparison records raw artifact sidecar digest match"
      (contains direct_zkir_comparison
         {|"rawArtifactSidecarMatchesDigest": true|});
    assert_bool
      "direct comparison records raw artifact map sidecar digest match"
      (contains direct_zkir_comparison
         {|"rawArtifactMapSidecarMatchesDigest": true|});
    assert_bool "direct comparison records aggregate sidecar integrity"
      (contains direct_zkir_comparison
         {|"directSidecarsMatchDigests": true|});
    assert_bool "direct comparison carries direct raw preview"
      (contains direct_zkir_comparison {|"directRawPreview": {|});
    assert_bool "direct comparison carries direct raw encoder"
      (contains direct_zkir_comparison {|"directRawEncoder": {|});
    assert_bool "direct comparison carries direct raw text candidate"
      (contains direct_zkir_comparison {|"directRawTextCandidate": {|});
    assert_bool "direct comparison carries direct raw artifact"
      (contains direct_zkir_comparison {|"directRawArtifact": {|});
    assert_bool "direct comparison carries raw preview text"
      (contains direct_zkir_comparison
         {|"rawPreviewText": "; cabol-direct-zkir-raw-preview v1|});
    assert_bool "direct comparison carries structured raw preview program"
      (contains direct_zkir_comparison {|"rawPreviewProgram": [|});
    assert_bool "direct comparison carries program validation"
      (contains direct_zkir_comparison {|"rawPreviewProgramValidation": {|});
    assert_bool "direct comparison carries structured hash preview opcode"
      (contains direct_zkir_comparison
         {|"previewOpcode": "expr.persistent-hash"|});
    assert_bool "direct comparison carries hash payload summary"
      (contains direct_zkir_comparison
         {|persistent-hash<Bytes<10>, Bytes<32>|});
    assert_bool "direct comparison carries raw preview digest"
      (contains direct_zkir_comparison {|"rawPreviewDigest": "|});
    assert_bool "direct comparison carries raw preview digest algorithm"
      (contains direct_zkir_comparison {|"digestAlgorithm": "md5"|});
    assert_bool "direct comparison carries raw preview sidecar status"
      (contains direct_zkir_comparison {|"directRawPreviewSidecar": {|});
    assert_bool "direct comparison carries raw preview map sidecar status"
      (contains direct_zkir_comparison {|"directRawPreviewMapSidecar": {|});
    assert_bool "direct comparison carries raw preview program sidecar status"
      (contains direct_zkir_comparison
         {|"directRawPreviewProgramSidecar": {|});
    assert_bool "direct comparison carries raw encoder sidecar status"
      (contains direct_zkir_comparison {|"directRawEncoderSidecar": {|});
    assert_bool "direct comparison carries raw text candidate sidecar status"
      (contains direct_zkir_comparison
         {|"directRawTextCandidateSidecar": {|});
    assert_bool "direct comparison carries raw text candidate map sidecar status"
      (contains direct_zkir_comparison
         {|"directRawTextCandidateMapSidecar": {|});
    assert_bool "direct comparison carries raw artifact sidecar status"
      (contains direct_zkir_comparison {|"directRawArtifactSidecar": {|});
    assert_bool "direct comparison carries raw artifact map sidecar status"
      (contains direct_zkir_comparison {|"directRawArtifactMapSidecar": {|});
    assert_bool "LSP comparison records in-memory preview sidecar"
      (contains direct_zkir_comparison
         {|"path": "direct-zkir/raw-preview/commit.zkir.preview"|}
      && contains direct_zkir_comparison {|"source": "in-memory"|}
      && contains direct_zkir_comparison {|"present": true|});
    assert_bool "LSP comparison records in-memory preview map sidecar"
      (contains direct_zkir_comparison
         {|"path": "direct-zkir/raw-preview/commit.zkir.preview.map.json"|}
      && contains direct_zkir_comparison {|"source": "in-memory"|}
      && contains direct_zkir_comparison {|"present": true|});
    assert_bool "LSP comparison records in-memory preview program sidecar"
      (contains direct_zkir_comparison
         {|"path": "direct-zkir/raw-preview/commit.zkir.preview.program.json"|}
      && contains direct_zkir_comparison {|"source": "in-memory"|}
      && contains direct_zkir_comparison {|"present": true|});
    assert_bool "LSP comparison records in-memory raw encoder sidecar"
      (contains direct_zkir_comparison
         {|"path": "direct-zkir/raw-encoder/commit.zkir.encoder.json"|}
      && contains direct_zkir_comparison {|"source": "in-memory"|}
      && contains direct_zkir_comparison {|"present": true|});
    assert_bool
      "LSP comparison records in-memory raw text candidate sidecar"
      (contains direct_zkir_comparison
         {|"path": "direct-zkir/raw-text/commit.zkir.candidate"|}
      && contains direct_zkir_comparison {|"source": "in-memory"|}
      && contains direct_zkir_comparison {|"present": true|});
    assert_bool
      "LSP comparison records in-memory raw text candidate map sidecar"
      (contains direct_zkir_comparison
         {|"path": "direct-zkir/raw-text/commit.zkir.candidate.map.json"|}
      && contains direct_zkir_comparison {|"source": "in-memory"|}
      && contains direct_zkir_comparison {|"present": true|});
    assert_bool "LSP comparison records in-memory raw artifact sidecar"
      (contains direct_zkir_comparison
         {|"path": "direct-zkir/raw-artifact/commit.zkir.experimental"|}
      && contains direct_zkir_comparison {|"source": "in-memory"|}
      && contains direct_zkir_comparison {|"present": true|});
    assert_bool
      "LSP comparison records in-memory raw artifact map sidecar"
      (contains direct_zkir_comparison
         {|"path": "direct-zkir/raw-artifact/commit.zkir.experimental.map.json"|}
      && contains direct_zkir_comparison {|"source": "in-memory"|}
      && contains direct_zkir_comparison {|"present": true|});
    assert_bool "direct comparison records preview toolchain"
      (contains direct_zkir_comparison {|"status": "not-requested"|});
    assert_bool "direct comparison waits for managed runtime reference"
      (contains direct_zkir_comparison
         {|"comparisonState": "waiting-for-managed-runtime-reference"|});
    assert_bool "direct comparison top status waits for runtime reference"
      (contains direct_zkir_comparison
         {|"status": "waiting-for-managed-runtime-reference"|});
    assert_bool "direct comparison records runtime reference kind"
      (contains direct_zkir_comparison {|"referenceKind": "pure-runtime"|});
    assert_bool "direct comparison records expected runtime path"
      (contains direct_zkir_comparison {|"path": "contract/index.js"|});
    assert_bool "direct comparison keeps raw emitter disabled"
      (contains direct_zkir_comparison {|"rawZkirEmitted": false|})
  | Error _ -> assert_failure "expected pure Midnight preview Ok"

let cardano_rejected_by_midnight_preview _ =
  let source =
    In_channel.with_open_text "test/contracts/arithmetic_proper.cabol"
      In_channel.input_all
  in
  match
    compile_midnight_source ~filename:"arithmetic_proper.cabol" source
  with
  | Error (Cabol_lsp.Compile_helper.Target_error msg) ->
    assert_bool ("expected compileToUplc hint, got: " ^ msg)
      (try
         ignore (Str.search_forward (Str.regexp_string "compileToUplc") msg 0);
         true
       with Not_found -> false)
  | Ok _ -> assert_failure "CARDANO-UPLC-V3 should not compile via Midnight preview"
  | Error _ -> assert_failure "expected Target_error variant"

(** Sibling Midnight dispatch: a PasCard MIDNIGHT-ZKIR-V1 source goes
    through its own checker + Product_service and returns the same
    preview schema fields as the CABOL route; a PasCard UPLC source
    and a broken Midnight source return located
    [Midnight_diagnostics_error]s. *)
let pascard_midnight_boolean = {|program BooleanLedgerTransition;
target MidnightZkirV1;
circuit transition;
ledger accepting: Boolean := False;
params proposed: Boolean;
begin
  require(accepting <> proposed);
  MidnightV1.write(accepting, proposed);
  return unit
end.
|}

let sibling_midnight_preview _ =
  (match
     compile_midnight_source ~filename:"boolean_transition.pascard"
       pascard_midnight_boolean
   with
  | Error _ -> assert_failure "expected PasCard Midnight preview Ok"
  | Ok ok ->
      assert_equal "experimental-direct-handoff" ok.backend_mode;
      assert_bool "compact names the circuit"
        (contains ok.compact "circuit transition");
      assert_bool "midnightIr parses as JSON"
        (match parse_json "midnightIr" ok.midnight_ir with
         | `Assoc _ -> true
         | _ -> false);
      assert_bool "preview summary carries backendReadiness"
        (contains ok.midnight_preview_summary "backendReadiness");
      assert_bool "directZkirPlan non-empty"
        (String.length ok.direct_zkir_plan > 0);
      assert_bool "diagnosticsJson parses"
        (match parse_json "diagnosticsJson" ok.diagnostics_json with
         | `Assoc _ -> true
         | _ -> false));
  (* UPLC PasCard source: no Midnight claim -> structured error. *)
  let uplc_src =
    "program ProbePas;\nuses PlutusV3;\nplutus v3;\nbegin\n  accept\nend.\n"
  in
  (match compile_midnight_source ~filename:"probe.pascard" uplc_src with
  | Ok _ -> assert_failure "UPLC PasCard should not compile to Midnight"
  | Error (Cabol_lsp.Compile_helper.Midnight_diagnostics_error ds) ->
      assert_bool "diagnostics non-empty" (ds <> []);
      let json =
        Cabol_lsp.Compile_helper.error_to_machine_json
          (Cabol_lsp.Compile_helper.Midnight_diagnostics_error ds)
      in
      assert_bool "machine json code is MIDNIGHT-PRODUCT-INPUT"
        (contains (Yojson.Safe.to_string json) "MIDNIGHT-PRODUCT-INPUT")
  | Error _ -> assert_failure "expected Midnight_diagnostics_error");
  (* Broken Midnight PasCard source: located diagnostics error. *)
  (match
     compile_midnight_source ~filename:"boolean_transition.pascard"
       (pascard_midnight_boolean ^ "garbage token here\n")
   with
  | Ok _ -> assert_failure "broken PasCard Midnight should not compile"
  | Error (Cabol_lsp.Compile_helper.Midnight_diagnostics_error ds) ->
      assert_bool "broken diagnostics non-empty" (ds <> [])
  | Error _ -> assert_failure "expected Midnight_diagnostics_error")

let suite =
  "lsp_compile_helper" >::: [
    "well-formed contract compiles to non-empty UPLC+sourcemap"
    >:: well_formed_compiles;
    "fortuna compiles cleanly" >:: fortuna_compiles;
    "INSPECT FOR ALL on OCCURS-leaf surfaces a CPS error"
    >:: inspect_all_occurs_leaf_cps_error;
    "Midnight target is rejected by UPLC preview"
    >:: midnight_rejected_by_uplc_preview;
    "Midnight preview returns Compact and IR"
    >:: midnight_preview_compiles;
    "Midnight preview projects map lookup evidence"
    >:: midnight_preview_projects_map_lookup_evidence;
    "Midnight preview returns direct-ZKIR plan"
    >:: midnight_preview_includes_direct_zkir_plan;
    "Cardano target is rejected by Midnight preview"
    >:: cardano_rejected_by_midnight_preview;
    "Sibling PasCard Midnight preview returns full schema"
    >:: sibling_midnight_preview;
  ]

let () = run_test_tt_main suite

open OUnit2

let bulletin_board_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PRIVACY-BULLETIN-BOARD.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

WORKING-STORAGE SECTION.
01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                           VALUE "bboard:pk:".

LEDGER-STORAGE SECTION.
01  BOARD-PUBLIC-STATE.
    05  BOARD-STATUS        PIC 9 VALUE 0.
        88  STATUS-VACANT   VALUE 0.
        88  STATUS-OCCUPIED VALUE 1.
    05  CURRENT-MESSAGE     PIC X(64) VALUE SPACES.
    05  AUTHOR-PUBLIC-KEY   OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES.

WITNESS-STORAGE SECTION.
01  LOCAL-USER-SECRETS.
    05  SECRET-KEY          OCTET-VECTOR LENGTH 32.
    05  DERIVED-KEY         OCTET-VECTOR LENGTH 32.

LINKAGE SECTION.
01  POST-INPUTS.
    05  PASSING-MESSAGE     PIC X(64).

PROCEDURE DIVISION.

ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE.
    IF NOT STATUS-VACANT
        REJECT-TRANSACTION
            BECAUSE "BOARD IS OCCUPIED"
            CODE "BB-POST-001"
    END-IF.

    CALL "GET-LOCAL-WITNESS"
        RETURNING SECRET-KEY.

    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
        TO DERIVED-KEY.

    MOVE 1 TO BOARD-STATUS WITH DISCLOSURE.
    MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.
    MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE.

    EXIT-CIRCUIT.

ENTRY-POINT CLEAR-MESSAGE.
    IF NOT STATUS-OCCUPIED
        REJECT-TRANSACTION
            BECAUSE "BOARD IS VACANT"
            CODE "BB-CLEAR-001"
    END-IF.

    CALL "GET-LOCAL-WITNESS"
        RETURNING SECRET-KEY.

    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
        TO DERIVED-KEY.

    IF DERIVED-KEY NOT EQUAL AUTHOR-PUBLIC-KEY
        REJECT-TRANSACTION
            BECAUSE "NOT THE AUTHOR"
            CODE "BB-AUTH-001"
    END-IF.

    MOVE 0 TO BOARD-STATUS WITH DISCLOSURE.
    MOVE SPACES TO CURRENT-MESSAGE WITH DISCLOSURE.
    MOVE LOW-VALUES TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE.

    EXIT-CIRCUIT.

END CONTRACT PRIVACY-BULLETIN-BOARD.
|}

let parse_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok program -> program
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)

let parse_bulletin_board () =
  parse_source ~filename:"privacy_bulletin_board.cabol" bulletin_board_source

let midnight_golden_dir name =
  Filename.concat "test/golden/midnight" name

let project_file path =
  if Sys.file_exists path then path
  else
    let from_dune_test = Filename.concat "../../.." path in
    if Sys.file_exists from_dune_test then from_dune_test else path

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let write_text_file path content =
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content)

let make_temp_dir prefix =
  let base = Filename.get_temp_dir_name () in
  let rec loop attempts =
    let path =
      Filename.concat base
        (Printf.sprintf "%s_%d_%d_%d" prefix (Unix.getpid ()) attempts
           (Random.bits ()))
    in
    try
      Unix.mkdir path 0o755;
      path
    with
    | Unix.Unix_error (Unix.EEXIST, _, _) -> loop (attempts + 1)
  in
  loop 0

let parse_midnight_golden name source_file =
  let dir = midnight_golden_dir name in
  let source_path = Filename.concat dir source_file in
  parse_source ~filename:source_path (read_file (project_file source_path))

let parse_pure_hash_commitment () =
  parse_midnight_golden "pure_hash_commitment" "pure_hash_commitment.cabol"

let parse_input_adapter_boundary_program () =
  parse_source ~filename:"input_adapter_boundary.cabol"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INPUT-ADAPTER-BOUNDARY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LINKAGE SECTION.
01 RUN-INPUTS.
   05 AMOUNT PIC 9.
   05 SCALAR PIC 9(78) USAGE IS ZK-FIELD-ELEMENT.
   05 RAW-VALUE USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING AMOUNT SCALAR RAW-VALUE.
    EXIT-CIRCUIT.

END CONTRACT INPUT-ADAPTER-BOUNDARY.
|}

let parse_map_abi_program () =
  parse_source ~filename:"map_abi.cabol"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ABI.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY.
    MOVE 1 TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-ABI.
|}

let parse_linkage_map_lookup_program () =
  parse_source ~filename:"linkage_map_lookup.cabol"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LINKAGE-MAP-LOOKUP.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 RESULT PIC 9.

LINKAGE SECTION.
01 QUERY.
   05 BALANCES MAP-OF BYTESTRING TO INTEGER.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT LOOKUP-BALANCE USING BALANCES ACCOUNT-KEY.
    MOVE BALANCES(ACCOUNT-KEY) TO RESULT.
    GOBACK RETURNING RESULT.

END CONTRACT LINKAGE-MAP-LOOKUP.
|}

let parse_ledger_adapter_program () =
  parse_source ~filename:"ledger_adapter.cabol"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LEDGER-ADAPTER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BOARD-STATUS PIC 9 VALUE 0.
01 AUTHOR-PUBLIC-KEY OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    EXIT-CIRCUIT.

END CONTRACT LEDGER-ADAPTER.
|}

let write_executable path content =
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content);
  Unix.chmod path 0o755

let assert_contains label needle haystack =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       true
     with Not_found -> false)

let assert_contains_all label needles haystack =
  List.iter (fun needle -> assert_contains label needle haystack) needles

let assert_not_contains label needle haystack =
  assert_bool label
    (try
       ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
       false
     with Not_found -> true)

let content_digest_json content =
  Printf.sprintf {|"contentDigest": "%s"|}
    (Digest.to_hex (Digest.string content))

let assert_contains_content_digest label content haystack =
  assert_contains label (content_digest_json content) haystack

let expected_content_digest_json content =
  Printf.sprintf {|"expectedContentDigest": "%s"|}
    (Digest.to_hex (Digest.string content))

let assert_contains_expected_content_digest label content haystack =
  assert_contains label (expected_content_digest_json content) haystack

let encoder_payload_digest payload =
  Digest.string (Yojson.Safe.to_string payload) |> Digest.to_hex

let assert_has_diagnostic code diagnostics =
  assert_bool
    ("expected diagnostic " ^ code)
    (List.exists
       (fun (diag : Cabol_midnight.Midnight_ir.diagnostic) ->
         diag.code = code)
       diagnostics)

let assert_has_phased_diagnostic phase code diagnostics =
  assert_bool
    (Printf.sprintf "expected diagnostic %s in phase %s" code
       (Cabol_midnight.Input_adapter.string_of_failure_phase phase))
    (List.exists
       (fun (diag : Cabol_midnight.Input_adapter.phased_diagnostic) ->
         diag.phase = phase && diag.diagnostic.code = code)
       diagnostics)

let missing_disclosure_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MISSING-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01  BOARD-STATE.
    05 CURRENT-MESSAGE PIC X(64).

LINKAGE SECTION.
01  POST-INPUTS.
    05 PASSING-MESSAGE PIC X(64).

PROCEDURE DIVISION.
ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE.
    MOVE PASSING-MESSAGE TO CURRENT-MESSAGE.
    EXIT-CIRCUIT.

END CONTRACT MISSING-DISCLOSURE.
|}

let undeclared_entry_arg_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNDECLARED-ENTRY-ARG.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE.
    EXIT-CIRCUIT.

END CONTRACT UNDECLARED-ENTRY-ARG.
|}

let test_midnight_bulletin_board_lowers _ =
  let program = parse_bulletin_board () in
  (match Cabol_validation.Validator.validate_program program with
  | Cabol_validation.Validator.Valid -> ()
  | Cabol_validation.Validator.Invalid errors ->
      let rendered =
        errors
        |> List.map Cabol_validation.Validator.format_validation_error
        |> String.concat "\n"
      in
      assert_failure ("unexpected validation errors:\n" ^ rendered));
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal "PRIVACY-BULLETIN-BOARD" ir.contract_name;
  assert_equal 2 (List.length ir.circuits);
  assert_bool "lowering should not produce diagnostics" (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "ledger status" "export ledger board_status" compact;
  assert_contains "witness function" "witness get_local_witness(): Bytes<32>;" compact;
  assert_contains "persistent hash" "persistentHash<[Bytes<10>, Bytes<32>]>" compact;
  assert_contains "message disclosure" "current_message = disclose(passing_message);" compact;
  assert_contains "auth reject" "BB-AUTH-001" compact;
  assert_not_contains "ledger/witness circuit is not marked pure"
    "export pure circuit post_message" compact

let test_midnight_artifacts_are_written _ =
  let program = parse_bulletin_board () in
  let dir = make_temp_dir "cabol_midnight_test" in
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
      ~output_dir:dir program
  in
  assert_bool "backend result should not have errors"
    (not (Cabol_midnight.Backend.has_errors result));
  assert_bool "IR artifact exists"
    (Sys.file_exists (Filename.concat dir "contract.midnight-ir.json"));
  assert_bool "Compact artifact exists"
    (Sys.file_exists (Filename.concat dir "contract.compact"));
  assert_bool "direct ZKIR plan artifact exists"
    (Sys.file_exists (Filename.concat dir "contract.direct-zkir-plan.json"));
  assert_bool "direct ZKIR draft artifact exists"
    (Sys.file_exists (Filename.concat dir "contract.direct-zkir-draft.json"));
  assert_bool "direct ZKIR wire program artifact exists"
    (Sys.file_exists
       (Filename.concat dir "contract.direct-zkir-wire-program.json"));
  assert_bool "direct ZKIR encoder input artifact exists"
    (Sys.file_exists
       (Filename.concat dir "contract.direct-zkir-encoder-input.json"));
  assert_bool "official direct emitter model artifact exists"
    (Sys.file_exists
       (Filename.concat dir "contract.direct-zkir-official-emitter.json"));
  assert_bool "official direct emitter map artifact exists"
    (Sys.file_exists
       (Filename.concat dir "contract.direct-zkir-official-emitter.map.json"));
  assert_bool "official direct text candidate artifact exists"
    (Sys.file_exists
       (Filename.concat dir "contract.direct-zkir-official-text.json"));
  assert_bool "direct ZKIR raw preview artifact exists"
    (Sys.file_exists
       (Filename.concat dir "contract.direct-zkir-raw-preview.json"));
  assert_bool "direct ZKIR raw encoder artifact exists"
    (Sys.file_exists
       (Filename.concat dir "contract.direct-zkir-raw-encoder.json"));
  assert_bool "direct ZKIR raw text candidate artifact exists"
    (Sys.file_exists
       (Filename.concat dir "contract.direct-zkir-raw-text.json"));
  assert_bool "direct ZKIR comparison artifact exists"
    (Sys.file_exists
       (Filename.concat dir "contract.direct-zkir-comparison.json"));
  assert_bool "proof artifact index exists"
    (Sys.file_exists (Filename.concat dir "contract.proof-artifacts.json"));
  assert_bool "diagnostics artifact exists"
    (Sys.file_exists (Filename.concat dir "diagnostics.json"));
  let manifest_path = Filename.concat dir "contract.midnight-artifacts.json" in
  assert_bool "artifact manifest exists" (Sys.file_exists manifest_path);
  let manifest = read_file manifest_path in
  assert_equal result.artifact_manifest manifest;
  assert_contains "manifest target" {|"target": "MIDNIGHT-ZKIR-V1"|} manifest;
  assert_contains "manifest contract"
    {|"contract": "PRIVACY-BULLETIN-BOARD"|} manifest;
  assert_contains "manifest pins ABI version"
    {|"abiVersion": "cabol-midnight-abi-v1"|} manifest;
  assert_contains "manifest pins ABI schema version"
    {|"abiSchemaVersion": 3|} manifest;
  assert_contains "manifest pins backend mode"
    {|"backendMode": "compact-managed-zkir"|} manifest;
  assert_contains "manifest pins experimental direct backend mode"
    {|"directBackendMode": "experimental-direct-handoff"|} manifest;
  assert_contains "manifest does not claim official ZKIR"
    {|"officialZkir": false|} manifest;
  assert_contains "manifest does not claim raw ZKIR emission"
    {|"rawZkirEmitted": false|} manifest;
  assert_contains "manifest pins direct emitter availability"
    {|"directEmitterAvailable": false|} manifest;
  assert_contains "manifest pins aggregate proof surface"
    {|"proofSurface": "provable-zkir"|} manifest;
  assert_contains "manifest records top-level proof surface summary"
    {|"proofSurfaceSummary": {|} manifest;
  assert_contains "manifest backend mode"
    {|"mode": "compact-managed-zkir"|} manifest;
  assert_contains "manifest does not claim direct ZKIR"
    {|"directZkir": false|} manifest;
  assert_contains "manifest records contract interface"
    {|"contractInterface": {|} manifest;
  assert_contains "manifest records contract interface format"
    {|"format": "cabol-midnight-contract-interface"|} manifest;
  assert_contains "manifest interface records contract id"
    {|"contractId": "PRIVACY-BULLETIN-BOARD"|} manifest;
  assert_contains "manifest interface records exported visibility"
    {|"visibility": "exported"|} manifest;
  assert_contains "manifest interface records public inputs"
    {|"publicInputs": [|} manifest;
  assert_contains "manifest interface records ledger reads"
    {|"ledgerReads": [|} manifest;
  assert_contains "manifest interface records ledger writes"
    {|"ledgerWrites": [|} manifest;
  assert_contains "manifest interface records witness returns"
    {|"witnessReturns": [|} manifest;
  assert_contains "manifest interface records return convention"
    {|"returnConvention": "unit-return"|} manifest;
  assert_contains "manifest interface records contract rejection phase"
    {|"failurePhase": "contract-reject"|} manifest;
  assert_contains "manifest interface records rejection code"
    {|"code": "BB-AUTH-001"|} manifest;
  assert_contains "manifest interface records source map spans"
    {|"sourceMapSpans": [|} manifest;
  assert_contains "manifest records ABI version" {|"abi": {|} manifest;
  assert_contains "manifest ABI carries version identity"
    {|"abiVersion": "cabol-midnight-abi-v1"|} manifest;
  assert_contains "manifest records ABI schema version" {|"version": 3|}
    manifest;
  assert_contains "manifest records public argument source"
    {|"sourceName": "PASSING-MESSAGE"|} manifest;
  assert_contains "manifest records public argument Compact name"
    {|"compactName": "passing_message"|} manifest;
  assert_contains "manifest records public argument exact byte length"
    {|"exactByteLength": 64|} manifest;
  assert_contains "manifest records byte boundary kind"
    {|"boundaryKind": "bytes"|} manifest;
  assert_contains "manifest records max byte policy"
    {|"byteLengthPolicy": "max"|} manifest;
  assert_contains "manifest records exact byte policy"
    {|"byteLengthPolicy": "exact"|} manifest;
  assert_contains "manifest records uint minimum"
    {|"minimumInteger": 0|} manifest;
  assert_contains "manifest records witness callback source"
    {|"sourceName": "GET-LOCAL-WITNESS"|} manifest;
  assert_contains "manifest records witness callback Compact name"
    {|"compactName": "get_local_witness"|} manifest;
  assert_contains "manifest records witness callback return type"
    {|"returnType": "Bytes<32>"|} manifest;
  assert_contains "manifest requires proof artifacts"
    {|"proofArtifactsRequired": true|} manifest;
  assert_contains "manifest records proof plan"
    {|"proofPlan": {|} manifest;
  assert_contains "manifest records direct ZKIR eligibility"
    {|"directZkirEligibility": {|} manifest;
  assert_contains "manifest records direct eligible bulletin circuits"
    {|"eligibleCircuits": [ "post_message", "clear_message" ]|} manifest;
  assert_contains "manifest records no direct ineligible bulletin circuits"
    {|"ineligibleCircuits": []|} manifest;
  assert_contains "manifest records direct emitter unavailable"
    {|"directEmitterAvailable": false|} manifest;
  assert_contains "manifest records experimental direct handoff stage"
    {|"directHandoffStage": "experimental-raw-artifact"|} manifest;
  assert_contains "manifest records experimental direct handoff artifact"
    {|"directHandoffArtifact": "contract.direct-zkir-raw-artifact.json"|}
    manifest;
  assert_contains "manifest marks direct handoff available for bulletin"
    {|"directHandoffStageAvailable": true|} manifest;
  assert_contains "manifest records direct handoff stage availability"
    {|"stageAvailability": {|} manifest;
  assert_contains "manifest records raw artifact stage available for bulletin"
    {|"rawArtifactAvailable": true|} manifest;
  assert_contains "manifest records direct eligible circuit"
    {|"eligible": true|} manifest;
  assert_not_contains "manifest no longer treats callback return sink as blocker"
    {|"witness-callback"|} manifest;
  assert_not_contains "manifest does not treat simple disclosure as direct blocker"
    {|"disclosure-boundary"|} manifest;
  assert_contains "manifest records proof-required circuit"
    {|"proofRequired": true|} manifest;
  assert_contains "manifest classifies bulletin proof surface"
    {|"proofSurface": "provable-zkir"|} manifest;
  assert_contains "manifest records provable proof artifact policy"
    {|"proofArtifactPolicy": "prover-verifier-required"|} manifest;
  assert_contains "manifest summarizes provable circuits"
    {|"provableZkirCircuits": [ "post_message", "clear_message" ]|}
    manifest;
  assert_contains "manifest records public proof argument"
    {|"publicArgs": [ "passing_message" ]|} manifest;
  assert_contains "manifest proof plan records public argument boundaries"
    {|"publicArgBoundaries": [|} manifest;
  assert_contains "manifest records proof witness callback"
    {|"witnessCallbacks": [ "get_local_witness" ]|} manifest;
  assert_contains "manifest proof plan records witness callback boundaries"
    {|"witnessCallbackBoundaries": [|} manifest;
  assert_contains "manifest proof plan records typed return boundary"
    {|"returnBoundary": {|} manifest;
  assert_contains "manifest records local proof input template"
    {|"localProofInputs": {|} manifest;
  assert_contains "manifest classifies entry argument proof input"
    {|"inputKind": "entry-argument"|} manifest;
  assert_contains "manifest classifies ledger snapshot proof input"
    {|"inputKind": "ledger-snapshot"|} manifest;
  assert_contains "manifest classifies witness return proof input"
    {|"inputKind": "witness-return"|} manifest;
  assert_contains "manifest records input adapter proof phase"
    {|"failurePhase": "input-adapter"|} manifest;
  assert_contains "manifest records proof setup phase"
    {|"failurePhase": "proof-setup"|} manifest;
  assert_contains "manifest records local proof output template"
    {|"localProofOutputs": {|} manifest;
  assert_contains "manifest classifies ledger write proof output"
    {|"outputKind": "ledger-write"|} manifest;
  assert_contains "manifest classifies return proof output"
    {|"outputKind": "return-value"|} manifest;
  assert_contains "manifest records ledger proof writes"
    {|"ledgerWrites": [|} manifest;
  assert_contains "manifest records status ledger write"
    {|"board_status"|} manifest;
  assert_contains "manifest records message ledger write"
    {|"current_message"|} manifest;
  assert_contains "manifest records author ledger write"
    {|"author_public_key"|} manifest;
  assert_contains "manifest compact artifact"
    {|"compact": "contract.compact"|} manifest;
  assert_contains "manifest direct ZKIR plan artifact"
    {|"directZkirPlan": "contract.direct-zkir-plan.json"|} manifest;
  assert_contains "manifest direct ZKIR boundary artifact"
    {|"directZkirBoundary": "contract.direct-zkir-boundary.json"|} manifest;
  assert_contains "manifest direct ZKIR draft artifact"
    {|"directZkirDraft": "contract.direct-zkir-draft.json"|} manifest;
  assert_contains "manifest direct ZKIR wire program artifact"
    {|"directZkirWireProgram": "contract.direct-zkir-wire-program.json"|}
    manifest;
  assert_contains "manifest direct ZKIR encoder input artifact"
    {|"directZkirEncoderInput": "contract.direct-zkir-encoder-input.json"|}
    manifest;
  assert_contains "manifest official direct emitter artifact"
    {|"officialDirectEmitter": "contract.direct-zkir-official-emitter.json"|}
    manifest;
  assert_contains "manifest official direct emitter map artifact"
    {|"officialDirectEmitterMap": "contract.direct-zkir-official-emitter.map.json"|}
    manifest;
  assert_contains "manifest official direct text artifact"
    {|"officialDirectText": "contract.direct-zkir-official-text.json"|}
    manifest;
  assert_contains "manifest records official direct emitter summary"
    {|"officialDirectEmitter": {|} manifest;
  assert_contains "manifest records official direct text summary"
    {|"officialDirectText": {|} manifest;
  assert_contains "manifest official emitter summary stays unavailable"
    {|"officialEmitterAvailable": false|} manifest;
  assert_contains "manifest official emitter summary records model status"
    {|"status": "blocked-by-official-scope"|} manifest;
  assert_contains "manifest direct ZKIR raw preview artifact"
    {|"directZkirRawPreview": "contract.direct-zkir-raw-preview.json"|}
    manifest;
  assert_contains "manifest direct ZKIR raw encoder artifact"
    {|"directZkirRawEncoder": "contract.direct-zkir-raw-encoder.json"|}
    manifest;
  assert_contains "manifest direct ZKIR raw text candidate artifact"
    {|"directZkirRawTextCandidate": "contract.direct-zkir-raw-text.json"|}
    manifest;
  assert_contains "manifest direct ZKIR raw artifact"
    {|"directZkirRawArtifact": "contract.direct-zkir-raw-artifact.json"|}
    manifest;
  assert_contains "manifest direct ZKIR raw text candidate directory"
    {|"directZkirRawTextCandidateDirectory": "direct-zkir/raw-text/"|}
    manifest;
  assert_contains "manifest official text candidate directory"
    {|"directZkirOfficialTextCandidateDirectory": "direct-zkir/official-text/"|}
    manifest;
  assert_contains "manifest direct ZKIR raw artifact directory"
    {|"directZkirRawArtifactDirectory": "direct-zkir/raw-artifact/"|}
    manifest;
  assert_contains "manifest direct ZKIR raw encoder directory"
    {|"directZkirRawEncoderDirectory": "direct-zkir/raw-encoder/"|}
    manifest;
  assert_contains "manifest direct ZKIR raw preview directory"
    {|"directZkirRawPreviewDirectory": "direct-zkir/raw-preview/"|}
    manifest;
  assert_contains "manifest direct ZKIR comparison artifact"
    {|"directZkirComparison": "contract.direct-zkir-comparison.json"|}
    manifest;
  assert_contains "manifest records direct ZKIR artifact statuses"
    {|"directZkirArtifactStatus": [|} manifest;
  assert_contains "manifest records direct plan status path"
    {|"path": "contract.direct-zkir-plan.json"|} manifest;
  assert_contains "manifest records direct boundary status path"
    {|"path": "contract.direct-zkir-boundary.json"|} manifest;
  assert_contains "manifest links embedded direct boundary artifact"
    {|"directZkirBoundaryArtifact": "contract.direct-zkir-boundary.json"|}
    manifest;
  assert_contains "manifest embeds direct proof boundary"
    {|"directZkirBoundary": {|} manifest;
  assert_contains "manifest records direct draft status path"
    {|"path": "contract.direct-zkir-draft.json"|} manifest;
  assert_contains "manifest records direct wire-program status path"
    {|"path": "contract.direct-zkir-wire-program.json"|} manifest;
  assert_contains "manifest records direct encoder-input status path"
    {|"path": "contract.direct-zkir-encoder-input.json"|} manifest;
  assert_contains "manifest records official emitter status path"
    {|"path": "contract.direct-zkir-official-emitter.json"|} manifest;
  assert_contains "manifest records official emitter map status path"
    {|"path": "contract.direct-zkir-official-emitter.map.json"|} manifest;
  assert_contains "manifest records official text status path"
    {|"path": "contract.direct-zkir-official-text.json"|} manifest;
  assert_contains "manifest records direct raw-preview status path"
    {|"path": "contract.direct-zkir-raw-preview.json"|} manifest;
  assert_contains "manifest records direct raw-encoder status path"
    {|"path": "contract.direct-zkir-raw-encoder.json"|} manifest;
  assert_contains "manifest records direct raw-text status path"
    {|"path": "contract.direct-zkir-raw-text.json"|} manifest;
  assert_contains "manifest records raw-preview post sidecar status"
    {|"path": "direct-zkir/raw-preview/post_message.zkir.preview"|} manifest;
  assert_contains "manifest records raw-preview clear sidecar status"
    {|"path": "direct-zkir/raw-preview/clear_message.zkir.preview"|} manifest;
  assert_contains "manifest records raw-encoder post sidecar status"
    {|"path": "direct-zkir/raw-encoder/post_message.zkir.encoder.json"|}
    manifest;
  assert_contains "manifest records raw-text clear sidecar status"
    {|"path": "direct-zkir/raw-text/clear_message.zkir.candidate"|}
    manifest;
  assert_contains "manifest records direct comparison status path"
    {|"path": "contract.direct-zkir-comparison.json"|} manifest;
  assert_contains "manifest records direct handoff status summary"
    {|"directZkirHandoffStatus": {|} manifest;
  assert_contains "manifest direct handoff summary format"
    {|"format": "cabol-direct-zkir-handoff-manifest-summary"|} manifest;
  assert_contains "manifest direct handoff summary records stage"
    {|"stage": "experimental-raw-artifact"|} manifest;
  assert_contains "manifest direct handoff summary records artifact"
    {|"artifact": "contract.direct-zkir-raw-artifact.json"|} manifest;
  assert_contains "manifest direct handoff summary records comparison artifact"
    {|"comparisonArtifact": "contract.direct-zkir-comparison.json"|} manifest;
  assert_contains "manifest direct handoff summary does not require managed refs"
    {|"managedReferenceRequiredForHandoff": false|} manifest;
  assert_contains "manifest direct handoff summary is ready"
    {|"status": "ready-for-experimental-handoff"|} manifest;
  assert_contains "manifest direct handoff summary records ready circuits"
    {|"handoffReadyCircuitCount": 2|} manifest;
  assert_contains "manifest direct handoff summary records no blocked eligible circuits"
    {|"handoffBlockedCircuitCount": 0|} manifest;
  assert_contains "manifest direct handoff summary lists ready post circuit"
    {|"handoffReadyCircuits": [ "post_message", "clear_message" ]|} manifest;
  assert_contains "manifest direct handoff summarizes public input boundaries"
    {|"rawArtifactPublicInputBoundaryCount": 1|} manifest;
  assert_contains "manifest direct handoff summarizes ledger read boundaries"
    {|"rawArtifactLedgerReadBoundaryCount": 3|} manifest;
  assert_contains "manifest direct handoff summarizes ledger write boundaries"
    {|"rawArtifactLedgerWriteBoundaryCount": 6|} manifest;
  assert_contains "manifest direct handoff summarizes witness callbacks"
    {|"rawArtifactWitnessCallbackCount": 2|} manifest;
  assert_contains "manifest direct handoff summarizes witness return wires"
    {|"rawArtifactWitnessCallbackReturnWireCount": 2|} manifest;
  assert_contains "manifest direct handoff summarizes witness storage wires"
    {|"rawArtifactWitnessStorageWireCount": 4|} manifest;
  assert_contains "manifest direct handoff summarizes local proof arguments"
    {|"rawArtifactLocalProofEntryArgumentCount": 1|} manifest;
  assert_contains "manifest direct handoff summarizes local proof snapshots"
    {|"rawArtifactLocalProofLedgerSnapshotCount": 3|} manifest;
  assert_contains "manifest direct handoff summarizes local proof witness returns"
    {|"rawArtifactLocalProofWitnessReturnCount": 2|} manifest;
  assert_contains "manifest direct handoff summarizes local proof writes"
    {|"rawArtifactLocalProofLedgerWriteCount": 6|} manifest;
  assert_contains "manifest direct handoff summarizes no return values"
    {|"rawArtifactLocalProofReturnValuePresentCount": 0|} manifest;
  assert_contains "manifest direct handoff summary records ready circuits"
    {|"directReadyForHandoff": true|} manifest;
  assert_contains "manifest records direct comparison status summary"
    {|"directZkirComparisonStatus": {|} manifest;
  assert_contains "manifest comparison summary waits for managed reference"
    {|"status": "waiting-for-managed-zkir-reference"|} manifest;
  assert_contains "manifest comparison summary records unavailable byte comparison"
    {|"comparisonResult": "byte-comparison-unavailable"|} manifest;
  assert_contains "manifest comparison summary records no skipped circuits"
    {|"skippedCircuitCount": 0|} manifest;
  assert_contains "manifest comparison summary records return boundaries"
    {|"rawArtifactReturnBoundaryPresentCount": 2|} manifest;
  assert_contains "manifest records non-empty direct artifacts"
    {|"nonEmpty": true|} manifest;
  assert_contains "manifest records direct artifact digest algorithm"
    {|"digestAlgorithm": "md5"|} manifest;
  assert_contains "manifest proof artifact index"
    {|"proofArtifactIndex": "contract.proof-artifacts.json"|} manifest;
  assert_contains "manifest zkir directory" {|"zkirDirectory": "zkir/"|}
    manifest;
  assert_contains "manifest not-requested toolchain status"
    {|"status": "not-requested"|} manifest;
  assert_contains "manifest has no errors" {|"errors": 0|} manifest;
  let direct_plan =
    read_file (Filename.concat dir "contract.direct-zkir-plan.json")
  in
  assert_contains "direct plan is plan-only"
    {|"status": "plan-only"|} direct_plan;
  assert_contains "direct plan does not emit raw ZKIR"
    {|"rawZkirEmitted": false|} direct_plan;
  assert_contains "direct plan records eligible bulletin circuits"
    {|"eligibleCircuits": [ "post_message", "clear_message" ]|} direct_plan;
  assert_contains "direct plan marks both bulletin circuits emitter-ready"
    {|"emitterReadyCircuits": [ "post_message", "clear_message" ]|}
    direct_plan;
  assert_contains "direct plan records no emitter-blocked bulletin circuits"
    {|"emitterBlockedCircuits": []|} direct_plan;
  assert_contains "direct plan records no skipped bulletin circuits"
    {|"skippedCircuits": []|} direct_plan;
  assert_not_contains "direct plan does not block witness return sink callbacks"
    {|"witness-callback"|} direct_plan;
  assert_contains "direct plan marks circuits eligible"
    {|"eligible": true|} direct_plan;
  assert_contains "direct plan records host call"
    {|"op": "host-call"|} direct_plan;
  assert_contains "direct plan records witness target"
    {|"compactTarget": "get_local_witness"|} direct_plan;
  assert_contains "direct plan marks host call kind"
    {|"emitterKind": "host-call"|} direct_plan;
  assert_contains "direct plan marks host call as supported"
    {|"supported": true|} direct_plan;
  assert_contains "direct plan records no host-call unsupported reasons"
    {|"unsupportedReasons": []|} direct_plan;
  assert_contains "direct plan records disclosure assignments"
    {|"disclosure": true|} direct_plan;
  assert_not_contains "direct plan does not block simple disclosure assignments"
    {|"unsupportedReasons": [ "disclosure-boundary" ]|} direct_plan;
  assert_contains "direct plan records rejection operation"
    {|"op": "reject"|} direct_plan;
  assert_contains "direct plan records ready operations"
    {|"allOperationsSupported": true|} direct_plan;
  assert_contains "direct plan records ready expressions"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_contains "direct plan records typed spaces reset"
    {|"compact": "pad(64, \"\")"|} direct_plan;
  assert_contains "direct plan records typed low-values reset"
    {|"compact": "pad(32, \"\")"|} direct_plan;
  let direct_boundary =
    read_file (Filename.concat dir "contract.direct-zkir-boundary.json")
  in
  assert_contains "direct boundary format"
    {|"format": "cabol-direct-zkir-boundary"|} direct_boundary;
  assert_contains "direct boundary status"
    {|"status": "direct-boundary-ready"|} direct_boundary;
  assert_contains "direct boundary does not emit raw ZKIR"
    {|"rawZkirEmitted": false|} direct_boundary;
  assert_contains "direct boundary records proof circuit"
    {|"proofCircuits": [ "post_message", "clear_message" ]|}
    direct_boundary;
  assert_contains "direct boundary records eligible bulletin circuits"
    {|"directEligibleCircuits": [ "post_message", "clear_message" ]|}
    direct_boundary;
  assert_contains "direct boundary records raw text candidate eligibility"
    {|"directEligibleForRawTextCandidate": true|} direct_boundary;
  assert_contains "direct boundary records no direct ineligibility"
    {|"directIneligibilityReasons": []|} direct_boundary;
  assert_contains "direct boundary records witness callback"
    {|"compactName": "get_local_witness"|} direct_boundary;
  assert_contains "direct boundary records witness callback returning field"
    {|"returning": {|} direct_boundary;
  assert_contains "direct boundary records witness callback return storage"
    {|"compact": "secret_key"|} direct_boundary;
  assert_contains "direct boundary records disclosure moves"
    {|"disclosureMoves": [|} direct_boundary;
  assert_contains "direct boundary records assignment disclosure"
    {|"kind": "assignment"|} direct_boundary;
  assert_contains "direct boundary records rejection points"
    {|"rejectionPoints": [|} direct_boundary;
  assert_contains "direct boundary records ledger writes"
    {|"ledgerWrites": [|} direct_boundary;
  assert_contains "direct boundary records ledger field boundary"
    {|"role": "ledger-write"|} direct_boundary;
  let direct_draft =
    read_file (Filename.concat dir "contract.direct-zkir-draft.json")
  in
  assert_contains "direct draft is draft-only"
    {|"status": "draft-only"|} direct_draft;
  assert_contains "direct draft does not emit raw ZKIR"
    {|"rawZkirEmitted": false|} direct_draft;
  assert_contains "direct draft records no skipped bulletin circuits"
    {|"skippedCircuits": []|} direct_draft;
  assert_contains "direct draft marks bulletin circuits ready"
    {|"draftReady": true|} direct_draft;
  assert_contains "direct draft records host call opcode"
    {|"opcode": "draft.host-call"|} direct_draft;
  assert_contains "direct draft records host call target"
    {|"compactTarget": "get_local_witness"|} direct_draft;
  assert_contains "direct draft records direct reject opcode"
    {|"opcode": "draft.reject"|} direct_draft;
  assert_contains "direct draft records disclosure assignment payload"
    {|"disclosure": true|} direct_draft;
  let direct_wire_program =
    read_file (Filename.concat dir "contract.direct-zkir-wire-program.json")
  in
  assert_contains "direct wire program format"
    {|"format": "cabol-direct-zkir-wire-program"|} direct_wire_program;
  assert_contains "direct wire program is ready for bulletin circuits"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains "direct wire program records internal artifact kind"
    {|"artifactKind": "cabol-internal-wire-program"|} direct_wire_program;
  assert_contains "direct wire program does not claim official zkir"
    {|"officialZkir": false|} direct_wire_program;
  assert_contains "direct wire program does not emit raw zkir"
    {|"rawZkirEmitted": false|} direct_wire_program;
  assert_contains "direct wire program records ready circuits"
    {|"wireProgramCircuits": [ "post_message", "clear_message" ]|}
    direct_wire_program;
  assert_contains "direct wire program records no skipped circuits"
    {|"skippedCircuits": []|} direct_wire_program;
  assert_contains "direct wire program validates supported opcodes"
    {|"supportedWireOpcodes": true|} direct_wire_program;
  assert_contains "direct wire program carries typed host calls"
    {|"wireOpcode": "wire.host-call"|} direct_wire_program;
  assert_contains "direct wire program carries witness argument wire ids"
    {|"witnessCallbackArgumentWireIds": []|} direct_wire_program;
  assert_contains "direct wire program carries witness return wire ids"
    {|"witnessCallbackReturnWireIds": [|} direct_wire_program;
  assert_contains "direct wire program carries witness return wires"
    {|"witnessCallbackReturnWires": [|} direct_wire_program;
  assert_contains "direct wire program carries witness storage wires"
    {|"witnessStorageWires": [|} direct_wire_program;
  assert_contains "direct wire program identifies witness secret value"
    {|"valueName": "secret_key"|} direct_wire_program;
  assert_contains "direct wire program carries typed disclosure assigns"
    {|"wireOpcode": "wire.assign"|} direct_wire_program;
  let direct_encoder_input =
    read_file (Filename.concat dir "contract.direct-zkir-encoder-input.json")
  in
  assert_contains "direct encoder input format"
    {|"format": "cabol-direct-zkir-encoder-input"|} direct_encoder_input;
  assert_contains "direct encoder input is ready for bulletin circuits"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "direct encoder input is raw-encoder-ready"
    {|"readyForRawEncoder": true|} direct_encoder_input;
  assert_contains "direct encoder input does not claim official zkir"
    {|"officialZkir": false|} direct_encoder_input;
  assert_contains "direct encoder input records ready circuits"
    {|"encoderInputCircuits": [ "post_message", "clear_message" ]|}
    direct_encoder_input;
  assert_contains "direct encoder input records no skipped circuits"
    {|"skippedCircuits": []|} direct_encoder_input;
  assert_contains "direct encoder input has complete payloads"
    {|"payloadsComplete": true|} direct_encoder_input;
  assert_contains "direct encoder input carries typed host calls"
    {|"wireOpcode": "wire.host-call"|} direct_encoder_input;
  assert_contains "direct encoder input carries host call payload"
    {|"encoderPayload": {|} direct_encoder_input;
  assert_contains "direct encoder input carries witness callback return wires"
    {|"witnessCallbackReturnWires": [|} direct_encoder_input;
  assert_contains "direct encoder input carries witness storage wires"
    {|"witnessStorageWires": [|} direct_encoder_input;
  let direct_raw_preview =
    read_file (Filename.concat dir "contract.direct-zkir-raw-preview.json")
  in
  assert_contains "direct raw preview format"
    {|"format": "cabol-direct-zkir-raw-preview"|} direct_raw_preview;
  assert_contains "direct raw preview is ready for bulletin circuits"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "direct raw preview emits preview text for bulletin"
    {|"rawPreviewEmitted": true|} direct_raw_preview;
  assert_contains "direct raw preview validation is present"
    {|"rawPreviewValidation": {|} direct_raw_preview;
  assert_contains "direct raw preview is comparison-ready"
    {|"readyForComparison": true|} direct_raw_preview;
  assert_contains "direct raw preview records post sidecar"
    {|"rawPreviewPath": "direct-zkir/raw-preview/post_message.zkir.preview"|}
    direct_raw_preview;
  assert_contains "direct raw preview records clear sidecar"
    {|"rawPreviewPath": "direct-zkir/raw-preview/clear_message.zkir.preview"|}
    direct_raw_preview;
  assert_contains "direct raw preview does not claim official zkir"
    {|"officialZkir": false|} direct_raw_preview;
  assert_contains "direct raw preview does not emit raw zkir"
    {|"rawZkirEmitted": false|} direct_raw_preview;
  assert_contains "direct raw preview records no skipped circuits"
    {|"skippedCircuits": []|} direct_raw_preview;
  assert_contains "direct raw preview carries typed host calls"
    {|"wireOpcode": "wire.host-call"|} direct_raw_preview;
  assert_contains "direct raw preview carries witness callback return wires"
    {|"witnessCallbackReturnWires": [|} direct_raw_preview;
  assert_contains "direct raw preview carries witness storage wires"
    {|"witnessStorageWires": [|} direct_raw_preview;
  let direct_raw_encoder =
    read_file (Filename.concat dir "contract.direct-zkir-raw-encoder.json")
  in
  assert_contains "direct raw encoder format"
    {|"format": "cabol-direct-zkir-raw-encoder"|} direct_raw_encoder;
  assert_contains "direct raw encoder is ready for bulletin circuits"
    {|"status": "raw-encoder-ready"|} direct_raw_encoder;
  assert_contains "direct raw encoder emits program for bulletin"
    {|"rawEncoderEmitted": true|} direct_raw_encoder;
  assert_contains "direct raw encoder validation is present"
    {|"rawEncoderValidation": {|} direct_raw_encoder;
  assert_contains "direct raw encoder records post sidecar"
    {|"rawEncoderPath": "direct-zkir/raw-encoder/post_message.zkir.encoder.json"|}
    direct_raw_encoder;
  assert_contains "direct raw encoder records clear sidecar"
    {|"rawEncoderPath": "direct-zkir/raw-encoder/clear_message.zkir.encoder.json"|}
    direct_raw_encoder;
  assert_contains "direct raw encoder does not claim official zkir"
    {|"officialZkir": false|} direct_raw_encoder;
  assert_contains "direct raw encoder does not emit raw zkir"
    {|"rawZkirEmitted": false|} direct_raw_encoder;
  assert_contains "direct raw encoder records no skipped circuits"
    {|"skippedCircuits": []|} direct_raw_encoder;
  assert_contains "direct raw encoder carries typed host call"
    {|"encoderOpcode": "encode.host-call"|} direct_raw_encoder;
  assert_contains "direct raw encoder carries witness callback return wires"
    {|"witnessCallbackReturnWires": [|} direct_raw_encoder;
  assert_contains "direct raw encoder carries witness storage wires"
    {|"witnessStorageWires": [|} direct_raw_encoder;
  let direct_raw_text =
    read_file (Filename.concat dir "contract.direct-zkir-raw-text.json")
  in
  assert_contains "direct raw text candidate format"
    {|"format": "cabol-direct-zkir-raw-text-candidate"|} direct_raw_text;
  assert_contains "direct raw text candidate is ready for bulletin circuits"
    {|"status": "raw-text-candidate-ready"|} direct_raw_text;
  assert_contains "direct raw text candidate emits sidecars for bulletin"
    {|"rawTextCandidateEmitted": true|} direct_raw_text;
  assert_contains "direct raw text candidate validation is present"
    {|"rawTextCandidateValidation": {|} direct_raw_text;
  assert_contains "direct raw text candidate records post sidecar"
    {|"rawTextCandidatePath": "direct-zkir/raw-text/post_message.zkir.candidate"|}
    direct_raw_text;
  assert_contains "direct raw text candidate records clear sidecar"
    {|"rawTextCandidatePath": "direct-zkir/raw-text/clear_message.zkir.candidate"|}
    direct_raw_text;
  assert_contains "direct raw text candidate does not claim official zkir"
    {|"officialZkir": false|} direct_raw_text;
  assert_contains "direct raw text candidate does not emit raw zkir"
    {|"rawZkirEmitted": false|} direct_raw_text;
  assert_contains "direct raw text candidate records no skipped circuits"
    {|"skippedCircuits": []|} direct_raw_text;
  assert_contains "direct raw text candidate carries typed host call"
    {|"encoderOpcode": "encode.host-call"|} direct_raw_text;
  assert_contains "direct raw text candidate carries witness callback return wires"
    {|"witnessCallbackReturnWires": [|} direct_raw_text;
  assert_contains "direct raw text candidate carries witness storage wires"
    {|"witnessStorageWires": [|} direct_raw_text;
  let direct_raw_artifact =
    read_file (Filename.concat dir "contract.direct-zkir-raw-artifact.json")
  in
  assert_contains "direct raw artifact format"
    {|"format": "cabol-direct-zkir-raw-artifact"|} direct_raw_artifact;
  assert_contains "direct raw artifact is ready for bulletin circuits"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "direct raw artifact emits sidecars for bulletin"
    {|"directRawArtifactEmitted": true|} direct_raw_artifact;
  assert_contains "direct raw artifact records post sidecar"
    {|"directRawArtifactPath": "direct-zkir/raw-artifact/post_message.zkir.experimental"|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records clear sidecar"
    {|"directRawArtifactPath": "direct-zkir/raw-artifact/clear_message.zkir.experimental"|}
    direct_raw_artifact;
  assert_contains "direct raw artifact does not claim official zkir"
    {|"officialZkir": false|} direct_raw_artifact;
  assert_contains "direct raw artifact does not emit raw zkir"
    {|"rawZkirEmitted": false|} direct_raw_artifact;
  assert_contains "direct raw artifact records no skipped circuits"
    {|"skippedCircuits": []|} direct_raw_artifact;
  assert_contains "direct raw artifact validates boundary metadata"
    {|"directRawArtifactBoundaryMetadataPresent": true|} direct_raw_artifact;
  assert_contains "direct raw artifact carries typed host call"
    {|"encoderOpcode": "encode.host-call"|} direct_raw_artifact;
  assert_contains "direct raw artifact carries witness callback boundary"
    {|"witnessCallbacks": [|} direct_raw_artifact;
  assert_contains "direct raw artifact carries witness callback return wires"
    {|"witnessCallbackReturnWires": [|} direct_raw_artifact;
  assert_contains "direct raw artifact carries witness storage wires"
    {|"witnessStorageWires": [|} direct_raw_artifact;
  assert_bool "bulletin post circuit writes preview sidecar"
    (Sys.file_exists
       (Filename.concat dir "direct-zkir/raw-preview/post_message.zkir.preview"));
  assert_bool "bulletin clear circuit writes preview sidecar"
    (Sys.file_exists
       (Filename.concat dir "direct-zkir/raw-preview/clear_message.zkir.preview"));
  assert_bool "bulletin post circuit writes raw encoder sidecar"
    (Sys.file_exists
       (Filename.concat dir
          "direct-zkir/raw-encoder/post_message.zkir.encoder.json"));
  assert_bool "bulletin clear circuit writes raw text sidecar"
    (Sys.file_exists
       (Filename.concat dir "direct-zkir/raw-text/clear_message.zkir.candidate"));
  assert_bool "bulletin post circuit writes raw artifact sidecar"
    (Sys.file_exists
       (Filename.concat dir
          "direct-zkir/raw-artifact/post_message.zkir.experimental"));
  assert_bool "bulletin clear circuit writes raw artifact sidecar"
    (Sys.file_exists
       (Filename.concat dir
          "direct-zkir/raw-artifact/clear_message.zkir.experimental"));
  let direct_comparison =
    read_file (Filename.concat dir "contract.direct-zkir-comparison.json")
  in
  assert_contains "direct comparison format"
    {|"format": "cabol-direct-zkir-comparison"|} direct_comparison;
  assert_contains "direct comparison does not emit raw ZKIR"
    {|"rawZkirEmitted": false|} direct_comparison;
  assert_contains "direct comparison links wire program artifact"
    {|"wireProgramArtifact": "contract.direct-zkir-wire-program.json"|}
    direct_comparison;
  assert_contains "direct comparison links boundary artifact"
    {|"boundaryArtifact": "contract.direct-zkir-boundary.json"|}
    direct_comparison;
  assert_contains "direct comparison links encoder input artifact"
    {|"encoderInputArtifact": "contract.direct-zkir-encoder-input.json"|}
    direct_comparison;
  assert_contains "direct comparison links raw preview artifact"
    {|"rawPreviewArtifact": "contract.direct-zkir-raw-preview.json"|}
    direct_comparison;
  assert_contains "direct comparison links raw encoder artifact"
    {|"rawEncoderArtifact": "contract.direct-zkir-raw-encoder.json"|}
    direct_comparison;
  assert_contains "direct comparison links raw text candidate artifact"
    {|"rawTextCandidateArtifact": "contract.direct-zkir-raw-text.json"|}
    direct_comparison;
  assert_contains "direct comparison links raw artifact artifact"
    {|"rawArtifactArtifact": "contract.direct-zkir-raw-artifact.json"|}
    direct_comparison;
  assert_contains "direct comparison records raw preview files"
    {|"rawPreviewFiles": [|} direct_comparison;
  assert_contains "direct comparison records post raw preview file"
    {|"direct-zkir/raw-preview/post_message.zkir.preview"|} direct_comparison;
  assert_contains "direct comparison records clear raw preview file"
    {|"direct-zkir/raw-preview/clear_message.zkir.preview"|} direct_comparison;
  assert_contains "direct comparison records raw encoder files"
    {|"rawEncoderFiles": [|} direct_comparison;
  assert_contains "direct comparison records post raw encoder file"
    {|"direct-zkir/raw-encoder/post_message.zkir.encoder.json"|}
    direct_comparison;
  assert_contains "direct comparison records clear raw encoder file"
    {|"direct-zkir/raw-encoder/clear_message.zkir.encoder.json"|}
    direct_comparison;
  assert_contains "direct comparison records raw text candidate files"
    {|"rawTextCandidateFiles": [|} direct_comparison;
  assert_contains "direct comparison records post raw text candidate file"
    {|"direct-zkir/raw-text/post_message.zkir.candidate"|} direct_comparison;
  assert_contains "direct comparison records clear raw text candidate file"
    {|"direct-zkir/raw-text/clear_message.zkir.candidate"|} direct_comparison;
  assert_contains "direct comparison records raw text candidate map files"
    {|"rawTextCandidateMapFiles": [|} direct_comparison;
  assert_contains "direct comparison records post raw text map file"
    {|"direct-zkir/raw-text/post_message.zkir.candidate.map.json"|}
    direct_comparison;
  assert_contains "direct comparison records clear raw text map file"
    {|"direct-zkir/raw-text/clear_message.zkir.candidate.map.json"|}
    direct_comparison;
  assert_contains "direct comparison waits for managed ZKIR references"
    {|"status": "waiting-for-managed-zkir-reference"|} direct_comparison;
  assert_contains "direct comparison records eligible bulletin circuits"
    {|"eligibleCircuits": [ "post_message", "clear_message" ]|}
    direct_comparison;
  assert_contains "direct comparison waits per circuit"
    {|"comparisonState": "waiting-for-managed-zkir-reference"|}
    direct_comparison;
  assert_contains "direct comparison records proof comparison kind"
    {|"comparisonKind": "proof-zkir-byte-reference"|} direct_comparison;
  assert_contains "direct comparison records proof reference kind"
    {|"managedReferenceKind": "proof-zkir"|} direct_comparison;
  assert_contains "direct comparison records proof requirement"
    {|"requiredForProof": true|} direct_comparison;
  assert_contains "direct comparison awaits byte comparison"
    {|"byteComparisonAvailable": false|} direct_comparison;
  assert_contains "direct comparison records unavailable byte result"
    {|"comparisonResult": "byte-comparison-unavailable"|} direct_comparison;
  assert_contains "direct comparison summarizes no skipped circuits"
    {|"skippedCircuitCount": 0|} direct_comparison;
  assert_contains "direct comparison summarizes public input boundaries"
    {|"rawArtifactPublicInputBoundaryCount": 1|} direct_comparison;
  assert_contains "direct comparison summarizes ledger read boundaries"
    {|"rawArtifactLedgerReadBoundaryCount": 3|} direct_comparison;
  assert_contains "direct comparison summarizes ledger write boundaries"
    {|"rawArtifactLedgerWriteBoundaryCount": 6|} direct_comparison;
  assert_contains "direct comparison summarizes witness callbacks"
    {|"rawArtifactWitnessCallbackCount": 2|} direct_comparison;
  assert_contains "direct comparison summarizes witness return wires"
    {|"rawArtifactWitnessCallbackReturnWireCount": 2|} direct_comparison;
  assert_contains "direct comparison summarizes witness storage wires"
    {|"rawArtifactWitnessStorageWireCount": 4|} direct_comparison;
  assert_contains "direct comparison summarizes local proof arguments"
    {|"rawArtifactLocalProofEntryArgumentCount": 1|} direct_comparison;
  assert_contains "direct comparison summarizes local proof snapshots"
    {|"rawArtifactLocalProofLedgerSnapshotCount": 3|} direct_comparison;
  assert_contains "direct comparison summarizes local proof witness returns"
    {|"rawArtifactLocalProofWitnessReturnCount": 2|} direct_comparison;
  assert_contains "direct comparison summarizes local proof writes"
    {|"rawArtifactLocalProofLedgerWriteCount": 6|} direct_comparison;
  assert_contains "direct comparison summarizes no return values"
    {|"rawArtifactLocalProofReturnValuePresentCount": 0|} direct_comparison;
  assert_contains "direct comparison summarizes return boundaries"
    {|"rawArtifactReturnBoundaryPresentCount": 2|} direct_comparison;
  assert_contains "direct comparison carries circuit boundary"
    {|"directBoundary": {|} direct_comparison;
  assert_contains "direct comparison records ready wire program"
    {|"wireProgramReady": true|} direct_comparison;
  assert_contains "direct comparison carries ready wire program"
    {|"directWireProgram": {|} direct_comparison;
  assert_contains "direct comparison records ready raw preview"
    {|"rawPreviewReady": true|} direct_comparison;
  assert_contains "direct comparison carries ready encoder input"
    {|"directEncoderInput": {|} direct_comparison;
  assert_contains "direct comparison carries ready raw preview"
    {|"directRawPreview": {|} direct_comparison;
  assert_contains "direct comparison records ready raw encoder"
    {|"rawEncoderReady": true|} direct_comparison;
  assert_contains "direct comparison carries ready raw encoder"
    {|"directRawEncoder": {|} direct_comparison;
  assert_contains "direct comparison records ready raw text candidate"
    {|"rawTextCandidateReady": true|} direct_comparison;
  assert_contains "direct comparison carries ready raw text candidate"
    {|"directRawTextCandidate": {|} direct_comparison;
  assert_contains "direct comparison records ready raw artifact"
    {|"rawArtifactReady": true|} direct_comparison;
  assert_contains "direct comparison carries ready raw artifact"
    {|"directRawArtifact": {|} direct_comparison;
  assert_contains "direct comparison records supported operations"
    {|"allOperationsSupported": true|} direct_comparison;
  assert_contains "direct comparison records complete payload digests"
    {|"directPayloadDigestsComplete": true|} direct_comparison;
  assert_contains "direct comparison records payload digest integrity"
    {|"directPayloadDigestIntegrity": true|} direct_comparison;
  assert_contains "direct comparison records complete source refs"
    {|"directSourceInstructionRefsComplete": true|} direct_comparison;
  assert_contains "direct comparison records source ref integrity"
    {|"directSourceInstructionRefIntegrity": true|} direct_comparison;
  assert_contains "direct comparison records boundary metadata"
    {|"rawArtifactBoundaryMetadataPresent": true|} direct_comparison;
  assert_contains "direct comparison carries host call operation kind"
    {|"operationKind": "host-call"|} direct_comparison;
  assert_contains "direct comparison carries ready draft instructions"
    {|"opcode": "draft.host-call"|} direct_comparison;
  assert_contains "direct comparison carries ready wire instructions"
    {|"wireOpcode": "wire.host-call"|} direct_comparison;
  assert_contains "direct comparison carries ready encoder payload"
    {|"encoderPayload": {|} direct_comparison;
  assert_contains "direct comparison carries witness callback return wires"
    {|"witnessCallbackReturnWires": [|} direct_comparison;
  assert_contains "direct comparison carries witness storage wires"
    {|"witnessStorageWires": [|} direct_comparison;
  assert_contains "direct comparison records per-circuit witness callback count"
    {|"rawArtifactWitnessCallbackCount": 1|} direct_comparison;
  assert_contains "direct comparison records per-circuit witness return wire count"
    {|"rawArtifactWitnessCallbackReturnWireCount": 1|} direct_comparison;
  assert_contains "direct comparison records per-circuit witness storage wire count"
    {|"rawArtifactWitnessStorageWireCount": 2|} direct_comparison;
  assert_contains "direct comparison carries managed reference policy"
    {|"referenceArtifactPolicy":|} direct_comparison;
  assert_contains_content_digest "manifest records direct plan digest"
    direct_plan manifest;
  assert_contains_content_digest "manifest records direct draft digest"
    direct_draft manifest;
  assert_contains_content_digest "manifest records direct wire-program digest"
    direct_wire_program manifest;
  assert_contains_content_digest "manifest records direct encoder-input digest"
    direct_encoder_input manifest;
  assert_contains_content_digest "manifest records direct raw-preview digest"
    direct_raw_preview manifest;
  assert_contains_content_digest "manifest records direct raw-encoder digest"
    direct_raw_encoder manifest;
  assert_contains_content_digest "manifest records direct comparison digest"
    direct_comparison manifest;
  let proof_index =
    read_file (Filename.concat dir "contract.proof-artifacts.json")
  in
  assert_contains "proof artifact index format"
    {|"format": "cabol-midnight-proof-artifacts"|} proof_index;
  assert_contains "proof artifact index records target"
    {|"target": "MIDNIGHT-ZKIR-V1"|} proof_index;
  assert_contains "proof artifact index pins ABI version"
    {|"abiVersion": "cabol-midnight-abi-v1"|} proof_index;
  assert_contains "proof artifact index pins ABI schema version"
    {|"abiSchemaVersion": 3|} proof_index;
  assert_contains "proof artifact index pins backend mode"
    {|"backendMode": "compact-managed-zkir"|} proof_index;
  assert_contains "proof artifact index pins experimental direct backend mode"
    {|"directBackendMode": "experimental-direct-handoff"|} proof_index;
  assert_contains "proof artifact index does not claim official ZKIR"
    {|"officialZkir": false|} proof_index;
  assert_contains "proof artifact index does not claim raw ZKIR emission"
    {|"rawZkirEmitted": false|} proof_index;
  assert_contains "proof artifact index pins aggregate proof surface"
    {|"proofSurface": "provable-zkir"|} proof_index;
  assert_contains "proof artifact index records contract interface"
    {|"contractInterface": {|} proof_index;
  assert_contains "proof artifact index records interface circuits"
    {|"circuits": [|} proof_index;
  assert_contains "proof artifact index records interface rejection phase"
    {|"failurePhase": "contract-reject"|} proof_index;
  assert_contains "proof artifact index records proof circuits"
    {|"proofCircuits": [ "post_message", "clear_message" ]|} proof_index;
  assert_contains "proof artifact index records proof plan"
    {|"proofPlan": {|} proof_index;
  assert_contains "proof artifact index proof plan records public argument boundaries"
    {|"publicArgBoundaries": [|} proof_index;
  assert_contains "proof artifact index proof plan records witness callback boundaries"
    {|"witnessCallbackBoundaries": [|} proof_index;
  assert_contains "proof artifact index proof plan records typed return boundary"
    {|"returnBoundary": {|} proof_index;
  assert_contains "proof artifact index records local proof input template"
    {|"localProofInputs": {|} proof_index;
  assert_contains "proof artifact index records local proof output template"
    {|"localProofOutputs": {|} proof_index;
  assert_contains "proof artifact index classifies witness return proof input"
    {|"inputKind": "witness-return"|} proof_index;
  assert_contains "proof artifact index records proof setup phase"
    {|"failurePhase": "proof-setup"|} proof_index;
  assert_contains "proof artifact index classifies ledger write proof output"
    {|"outputKind": "ledger-write"|} proof_index;
  assert_contains "proof artifact index links direct boundary artifact"
    {|"directZkirBoundaryArtifact": "contract.direct-zkir-boundary.json"|}
    proof_index;
  assert_contains "proof artifact index embeds direct boundary"
    {|"directZkirBoundary": {|} proof_index;
  assert_contains "proof artifact index embeds boundary format"
    {|"format": "cabol-direct-zkir-boundary"|} proof_index;
  assert_contains "proof artifact index keeps direct boundary non-official"
    {|"officialZkir": false|} proof_index;
  assert_contains "proof artifact index keeps direct boundary non-emitting"
    {|"rawZkirEmitted": false|} proof_index;
  assert_contains "proof artifact index embeds boundary proof circuits"
    {|"proofCircuits": [ "post_message", "clear_message" ]|}
    proof_index;
  assert_contains "proof artifact index embeds witness callback boundary"
    {|"witnessCallbacks": [|} proof_index;
  assert_contains "proof artifact index embeds witness callback name"
    {|"compactName": "get_local_witness"|} proof_index;
  assert_contains "proof artifact index embeds witness callback return shape"
    {|"returning": {|} proof_index;
  assert_contains "proof artifact index embeds ledger write boundary"
    {|"ledgerWriteBoundaries": [|} proof_index;
  assert_contains "proof artifact index records expected zkir path"
    {|"path": "zkir/post_message.zkir"|} proof_index;
  assert_contains "proof artifact index records missing artifacts"
    {|"present": false|} proof_index;
  assert_contains "proof artifact index records not-requested toolchain"
    {|"status": "not-requested"|} proof_index

let test_midnight_backend_mode_selection_is_explicit _ =
  let program = parse_pure_hash_commitment () in
  let experimental_dir =
    make_temp_dir "cabol_midnight_experimental_backend"
  in
  let experimental =
    Cabol_midnight.Backend.compile_to_directory
      ~backend_mode:Cabol_midnight.Backend.Experimental_direct_handoff
      ~output_dir:experimental_dir program
  in
  assert_bool "experimental backend should not be a compiler error"
    (not (Cabol_midnight.Backend.has_errors experimental));
  let experimental_manifest =
    read_file
      (Filename.concat experimental_dir "contract.midnight-artifacts.json")
  in
  assert_contains "experimental manifest records selected mode"
    {|"backendMode": "experimental-direct-handoff"|} experimental_manifest;
  assert_contains "experimental manifest records selected status"
    {|"backendModeStatus": "selected"|} experimental_manifest;
  assert_contains "experimental manifest records effective mode"
    {|"effectiveBackendMode": "experimental-direct-handoff"|}
    experimental_manifest;
  assert_contains "experimental manifest records backend policy"
    {|"backendModePolicy": {|} experimental_manifest;
  assert_contains "experimental manifest records official readiness"
    {|"officialDirectBackendReadiness": {|} experimental_manifest;
  assert_contains "experimental manifest records supported modes"
    {|"supportedModes": [|} experimental_manifest;
  assert_contains "experimental manifest records supported compact mode"
    {|"compact-managed-zkir"|} experimental_manifest;
  assert_contains "experimental manifest records supported direct handoff mode"
    {|"experimental-direct-handoff"|} experimental_manifest;
  assert_contains "experimental manifest records unavailable modes"
    {|"unavailableModes": [|} experimental_manifest;
  assert_contains "experimental manifest records unavailable official mode"
    {|"official-direct-zkir"|} experimental_manifest;
  assert_contains "experimental manifest does not claim official zkir"
    {|"officialZkir": false|} experimental_manifest;
  assert_contains "experimental manifest does not claim raw zkir"
    {|"rawZkirEmitted": false|} experimental_manifest;
  assert_contains "experimental manifest records toolchain skipped by mode"
    {|"status": "not-requested-backend-mode"|} experimental_manifest;
  let experimental_proof_index =
    read_file
      (Filename.concat experimental_dir "contract.proof-artifacts.json")
  in
  assert_contains "experimental proof index records selected mode"
    {|"backendMode": "experimental-direct-handoff"|}
    experimental_proof_index;
  assert_contains "experimental proof index records backend policy"
    {|"backendModePolicy": {|} experimental_proof_index;
  let official_dir = make_temp_dir "cabol_midnight_official_backend" in
  let official =
    Cabol_midnight.Backend.compile_to_directory
      ~backend_mode:Cabol_midnight.Backend.Official_direct_zkir
      ~output_dir:official_dir program
  in
  assert_bool "official direct backend should fail closed"
    (Cabol_midnight.Backend.has_errors official);
  assert_has_diagnostic "MIDNIGHT-BACKEND-MODE-UNAVAILABLE"
    official.diagnostics;
  let official_manifest =
    read_file (Filename.concat official_dir "contract.midnight-artifacts.json")
  in
  assert_contains "official manifest records requested mode"
    {|"backendMode": "official-direct-zkir"|} official_manifest;
  assert_contains "official manifest records unavailable status"
    {|"backendModeStatus": "unavailable"|} official_manifest;
  assert_contains "official manifest records no effective mode"
    {|"effectiveBackendMode": null|} official_manifest;
  assert_contains "official manifest records official direct unavailable"
    {|"officialDirectAvailable": false|} official_manifest;
  assert_contains "official manifest records official readiness"
    {|"officialDirectBackendReadiness": {|} official_manifest;
  assert_contains "official readiness blocks after candidate gate"
    {|"status": "blocked-after-official-text-candidate"|} official_manifest;
  assert_contains "official readiness records text candidate readiness"
    {|"officialTextStatus": "official-text-candidate-ready"|}
    official_manifest;
  assert_contains "official readiness records AST count"
    {|"officialTextAstBuiltCount": 1|} official_manifest;
  assert_contains "official readiness records AST circuit"
    {|"officialTextAstCircuits": [ "commit" ]|} official_manifest;
  assert_contains "official readiness records serializer blocker"
    {|"official-zkir-serializer-unimplemented"|} official_manifest;
  assert_contains "official readiness records binary key blocker"
    {|"binary-zkir-key-lifecycle-unimplemented"|} official_manifest;
  assert_contains "official manifest does not claim official zkir"
    {|"officialZkir": false|} official_manifest;
  assert_contains "official manifest does not claim raw zkir"
    {|"rawZkirEmitted": false|} official_manifest;
  assert_contains "official manifest records toolchain skipped by mode"
    {|"status": "skipped-backend-mode"|} official_manifest;
  let official_proof_index =
    read_file (Filename.concat official_dir "contract.proof-artifacts.json")
  in
  assert_contains "official proof index records official readiness"
    {|"officialDirectBackendReadiness": {|} official_proof_index;
  assert_contains "official proof index records same readiness status"
    {|"status": "blocked-after-official-text-candidate"|}
    official_proof_index;
  let diagnostics =
    read_file (Filename.concat official_dir "diagnostics.json")
  in
  assert_contains "official diagnostics persist unavailable code"
    {|"code": "MIDNIGHT-BACKEND-MODE-UNAVAILABLE"|} diagnostics

let test_midnight_official_direct_emitter_model_for_pure_public _ =
  let program = parse_pure_hash_commitment () in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  let emitter = Cabol_midnight.Direct_zkir_emit.render ir in
  assert_contains "official emitter has expected format"
    {|"format": "cabol-direct-zkir-official-emitter"|} emitter;
  assert_contains "official emitter records boundary-aware scope"
    {|"officialScope": "deterministic-boundary-circuit-v1"|} emitter;
  assert_contains "official emitter builds typed model"
    {|"typedModelBuilt": true|} emitter;
  assert_contains "official emitter records pure hash candidate status"
    {|"status": "typed-model-ready-official-format-unimplemented"|}
    emitter;
  assert_contains "official emitter records validation status"
    {|"officialEmitterValidationStatus": "typed-model-valid-official-format-unimplemented"|}
    emitter;
  assert_contains "official emitter validation accepts typed model"
    {|"typedModelValid": true|} emitter;
  assert_contains "official emitter keeps official ZKIR disabled"
    {|"officialZkir": false|} emitter;
  assert_contains "official emitter keeps raw emission disabled"
    {|"rawZkirEmitted": false|} emitter;
  assert_contains "official emitter records emission unavailable"
    {|"officialEmitterAvailable": false|} emitter;
  assert_contains "official emitter records no emission readiness"
    {|"officialEmissionReady": false|} emitter;
  assert_contains "official emitter blocks on missing official format"
    {|"officialEmissionBlockers": [ "official-zkir-format-unimplemented" ]|}
    emitter;
  assert_contains "official emitter records candidate circuit"
    {|"phaseScopeCandidateCircuits": [ "commit" ]|} emitter;
  assert_contains "official emitter records deterministic boundary circuit"
    {|"deterministicBoundaryCandidateCircuits": [ "commit" ]|} emitter;
  assert_contains "official emitter records no scope blockers"
    {|"scopeBlockedCircuits": []|} emitter;
  assert_contains "official emitter preserves public input wire"
    {|"publicInputWireIds": [ "wire-0001" ]|} emitter;
  assert_contains "official emitter preserves persistent hash opcode"
    {|"wireOpcode": "wire.expr.persistent-hash"|} emitter;
  assert_contains "official emitter preserves assign opcode"
    {|"wireOpcode": "wire.assign"|} emitter;
  assert_contains "official emitter preserves return opcode"
    {|"wireOpcode": "wire.return"|} emitter;
  assert_contains "official emitter records typed payload validation"
    {|"typedPayloadValidation": {|} emitter;
  assert_contains "official emitter records payload surface"
    {|"officialEmitterPayload": {|} emitter;
  assert_contains "official emitter records reference payload kind"
    {|"payloadKind": "reference"|} emitter;
  assert_contains "official emitter records hash payload kind"
    {|"payloadKind": "persistent-hash"|} emitter;
  assert_contains "official emitter records assign payload kind"
    {|"payloadKind": "assign"|} emitter;
  assert_contains "official emitter records return payload kind"
    {|"payloadKind": "return"|} emitter;
  assert_contains "official emitter validates typed payloads"
    {|"typedPayloadReady": true|} emitter;
  assert_contains "official emitter records payload digests"
    {|"payloadDigestAlgorithm": "md5"|} emitter;
  assert_not_contains "pure public model does not defer ledger reads"
    "official-ledger-read-deferred" emitter;
  assert_not_contains "pure public model does not defer witness inputs"
    "official-witness" emitter;
  let dir = make_temp_dir "cabol_midnight_official_emitter" in
  let result =
    Cabol_midnight.Backend.compile_to_directory
      ~backend_mode:Cabol_midnight.Backend.Experimental_direct_handoff
      ~output_dir:dir program
  in
  assert_bool "experimental handoff remains successful"
    (not (Cabol_midnight.Backend.has_errors result));
  let emitted =
    read_file
      (Filename.concat dir "contract.direct-zkir-official-emitter.json")
  in
  assert_contains "filesystem official emitter records candidate"
    {|"phaseScopeCandidateCircuits": [ "commit" ]|} emitted;
  assert_contains "filesystem official emitter records deterministic boundary candidate"
    {|"deterministicBoundaryCandidateCircuits": [ "commit" ]|} emitted;
  let emitted_map =
    read_file
      (Filename.concat dir "contract.direct-zkir-official-emitter.map.json")
  in
  assert_contains "official emitter map has expected format"
    {|"format": "cabol-direct-zkir-official-emitter-map"|} emitted_map;
  assert_contains "official emitter map records source encoder input"
    {|"sourceEncoderInput": "contract.direct-zkir-encoder-input.json"|}
    emitted_map;
  assert_contains "official emitter map records source emitter model"
    {|"sourceEmitterModel": "contract.direct-zkir-official-emitter.json"|}
    emitted_map;
  assert_contains "official emitter map records future zkir pending"
    {|"futureZkirArtifact": null|} emitted_map;
  assert_contains "official emitter map records typed instruction rows"
    {|"kind": "typed-instruction"|} emitted_map;
  assert_contains "official emitter map preserves source instruction ref"
    {|"sourceInstructionRef": {|} emitted_map;
  assert_contains "official emitter map records future line pending"
    {|"futureZkirLine": null|} emitted_map;
  let official_text =
    read_file
      (Filename.concat dir "contract.direct-zkir-official-text.json")
  in
  assert_contains "official text candidate has expected format"
    {|"format": "cabol-official-direct-zkir-text-candidate"|} official_text;
  assert_contains "official text candidate is ready for pure public"
    {|"status": "official-text-candidate-ready"|} official_text;
  assert_contains "official text candidate remains non-official"
    {|"officialZkir": false|} official_text;
  assert_contains "official text candidate does not emit raw zkir"
    {|"rawZkirEmitted": false|} official_text;
  assert_contains "official text candidate keeps format unfinalized"
    {|"officialFormatFinalized": false|} official_text;
  assert_contains "official text candidate records AST count"
    {|"officialTextAstBuiltCount": 1|} official_text;
  assert_contains "official text candidate records AST circuit"
    {|"officialTextAstCircuits": [ "commit" ]|} official_text;
  assert_contains "official text candidate builds circuit AST"
    {|"officialTextAstBuilt": true|} official_text;
  assert_contains "official text candidate embeds AST format"
    {|"format": "cabol-official-direct-zkir-text-ast"|} official_text;
  assert_contains "official text candidate records deterministic AST traversal"
    {|"deterministicAstTraversal": true|} official_text;
  assert_contains "official text candidate records AST wire order"
    {|"astWireOrder": [|} official_text;
  assert_contains "official text candidate records AST instruction order"
    {|"astInstructionOrder": [|} official_text;
  assert_contains "official text candidate records AST digest"
    {|"officialTextAstDigestAlgorithm": "md5"|} official_text;
  assert_contains "official text candidate records emitted file"
    {|"direct-zkir/official-text/commit.zkir.candidate"|} official_text;
  assert_contains "official text candidate embeds hash instruction"
    {|persistent-hash|} official_text;
  assert_bool "official text candidate sidecar exists"
    (Sys.file_exists
       (Filename.concat dir "direct-zkir/official-text/commit.zkir.candidate"));
  assert_bool "official text candidate map sidecar exists"
    (Sys.file_exists
       (Filename.concat dir
          "direct-zkir/official-text/commit.zkir.candidate.map.json"));
  let official_text_sidecar =
    read_file
      (Filename.concat dir "direct-zkir/official-text/commit.zkir.candidate")
  in
  assert_contains "official text sidecar names candidate format"
    "cabol-official-direct-zkir-text-candidate" official_text_sidecar;
  assert_contains "official text sidecar preserves hash payload line"
    "persistent-hash" official_text_sidecar;
  let official_text_map =
    read_file
      (Filename.concat dir
         "direct-zkir/official-text/commit.zkir.candidate.map.json")
  in
  assert_contains "official text map has expected format"
    {|"format": "cabol-official-direct-zkir-text-candidate-map"|}
    official_text_map;
  assert_contains "official text map records AST source format"
    {|"sourceOfficialTextAstFormat": "cabol-official-direct-zkir-text-ast"|}
    official_text_map;
  assert_contains "official text map records AST digest"
    {|"officialTextAstDigest": "|} official_text_map;
  assert_contains "official text map records AST instruction indexes"
    {|"astInstructionIndex": 3|} official_text_map;
  assert_contains "official text map preserves source refs"
    {|"sourceInstructionRef": {|} official_text_map;
  let manifest =
    read_file (Filename.concat dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records official emitter artifact"
    {|"officialDirectEmitterArtifact": "contract.direct-zkir-official-emitter.json"|}
    manifest;
  assert_contains "manifest records official emitter map artifact"
    {|"officialDirectEmitterMapArtifact": "contract.direct-zkir-official-emitter.map.json"|}
    manifest;
  assert_contains "manifest records official text artifact"
    {|"officialDirectTextArtifact": "contract.direct-zkir-official-text.json"|}
    manifest;
  assert_contains "manifest embeds official emitter summary"
    {|"officialDirectEmitter": {|} manifest;
  assert_contains "manifest embeds official text summary"
    {|"officialDirectText": {|} manifest;
  assert_contains "manifest summary records AST count"
    {|"officialTextAstBuiltCount": 1|} manifest;
  assert_contains "manifest records official text candidate file status"
    {|"directZkirOfficialTextCandidateFileStatus": [|} manifest;
  assert_contains "manifest summary records pure candidate count"
    {|"phaseScopeCandidateCircuitCount": 1|} manifest;
  assert_contains
    "manifest summary records deterministic boundary candidate count"
    {|"deterministicBoundaryCandidateCircuitCount": 1|} manifest;
  assert_contains "manifest summary records official emitter validation"
    {|"officialEmitterValidationStatus": "typed-model-valid-official-format-unimplemented"|}
    manifest;
  assert_contains "manifest summary records format blocker"
    {|"official-zkir-format-unimplemented"|} manifest

let test_midnight_official_direct_emitter_rejects_malformed_typed_rows _ =
  let source_ref =
    `Assoc
      [
        ("sourceArtifact", `String "contract.direct-zkir-wire-program.json");
        ("circuit", `String "bad");
        ("instructionId", `String "instr-dup");
        ("sourceFingerprint", `String "synthetic");
      ]
  in
  let malformed_encoder_input =
    `Assoc
      [
        ("contract", `String "MALFORMED-OFFICIAL-EMITTER-INPUT");
        ( "circuits",
          `List
            [
              `Assoc
                [
                  ("sourceName", `String "BAD");
                  ("compactName", `String "bad");
                  ("returnType", `String "Bytes<32>");
                  ( "encoderInputValidation",
                    `Assoc [ ("readyForRawEncoder", `Bool true) ] );
                  ( "publicInputWireIds",
                    `List [ `String "wire-arg"; `String "wire-public-missing" ]
                  );
                  ("ledgerReadWireIds", `List []);
                  ("ledgerWriteWireIds", `List []);
                  ("witnessCallbackArgumentWireIds", `List []);
                  ("witnessCallbackReturnWireIds", `List []);
                  ("witnessStorageWires", `List []);
                  ( "returnWireIds",
                    `List [ `String "wire-secret"; `String "wire-return-missing" ]
                  );
                  ( "wires",
                    `List
                      [
                        `Assoc
                          [
                            ("wireId", `String "wire-arg");
                            ("sourceKind", `String "strange-source-kind");
                            ("role", `String "public-input");
                            ("type", `String "Bytes<32>");
                          ];
                        `Assoc
                          [
                            ("wireId", `String "wire-arg");
                            ("sourceKind", `String "value");
                            ("role", `String "not-a-wire-role");
                            ("type", `String "Bytes<32>");
                          ];
                        `Assoc
                          [
                            ("wireId", `String "wire-secret");
                            ("sourceKind", `String "value");
                            ("role", `String "witness");
                            ("type", `String "Bytes<32>");
                          ];
                      ] );
                  ( "instructions",
                    `List
                      [
                        `Assoc
                          [
                            ("instructionId", `String "instr-dup");
                            ("wireOpcode", `String "wire.expr.future-unknown");
                            ("inputWireIds", `List [ `String "wire-missing" ]);
                            ("outputWireIds", `List [ `String "wire-out" ]);
                          ];
                        `Assoc
                          [
                            ("instructionId", `String "instr-dup");
                            ("wireOpcode", `String "wire.return");
                            ("inputWireIds", `List [ `String "wire-secret" ]);
                            ("outputWireIds", `List [ `String "wire-out" ]);
                            ("encoderPayload", `Assoc []);
                            ("sourceInstructionRef", source_ref);
                          ];
                      ] );
                ];
              `Assoc
                [
                  ("sourceName", `String "PAYLOAD-BAD");
                  ("compactName", `String "payload_bad");
                  ("returnType", `String "Bytes<32>");
                  ( "encoderInputValidation",
                    `Assoc [ ("readyForRawEncoder", `Bool true) ] );
                  ("publicInputWireIds", `List []);
                  ("ledgerReadWireIds", `List []);
                  ("ledgerWriteWireIds", `List []);
                  ("witnessCallbackArgumentWireIds", `List []);
                  ("witnessCallbackReturnWireIds", `List []);
                  ("witnessStorageWires", `List []);
                  ("returnWireIds", `List [ `String "wire-ret" ]);
                  ( "wires",
                    `List
                      [
                        `Assoc
                          [
                            ("wireId", `String "wire-ret");
                            ("sourceKind", `String "expression");
                            ("type", `String "Bytes<32>");
                            ("expressionId", `String "expr-ret");
                          ];
                      ] );
                  ( "instructions",
                    `List
                      [
                        `Assoc
                          [
                            ("instructionId", `String "instr-return");
                            ("phase", `String "operation");
                            ("wireOpcode", `String "wire.return");
                            ("inputWireIds", `List [ `String "wire-ret" ]);
                            ("outputWireIds", `List []);
                            ("expressionId", `String "expr-ret");
                            ("encoderPayload", `Assoc []);
                            ("sourceInstructionRef", source_ref);
                          ];
                      ] );
                ];
            ] );
      ]
  in
  let emitter =
    Cabol_midnight.Direct_zkir_emit.to_yojson_from_encoder_input
      malformed_encoder_input
    |> Cabol_midnight.Midnight_ir.pp_json
  in
  assert_contains "malformed typed model has validation format"
    {|"format": "cabol-official-direct-emitter-validation"|} emitter;
  assert_contains "malformed typed model sets top-level status"
    {|"status": "blocked-by-malformed-typed-model"|} emitter;
  assert_contains "malformed typed model sets validation status"
    {|"officialEmitterValidationStatus": "blocked-by-malformed-typed-model"|}
    emitter;
  assert_contains "malformed typed model is not valid"
    {|"typedModelValid": false|} emitter;
  assert_contains "malformed typed model has no phase candidate"
    {|"phaseScopeCandidateCircuitCount": 0|} emitter;
  assert_contains "payload-only malformed circuit is scope blocked"
    {|"scopeBlockedCircuits": [ "bad", "payload_bad" ]|} emitter;
  assert_contains "malformed typed model stays non-official"
    {|"officialZkir": false|} emitter;
  assert_contains "malformed typed model does not emit raw zkir"
    {|"rawZkirEmitted": false|} emitter;
  assert_contains "duplicate wire id is a blocker"
    {|"official-duplicate-wire-id"|} emitter;
  assert_contains "duplicate instruction id is a blocker"
    {|"official-duplicate-instruction-id"|} emitter;
  assert_contains "duplicate output wire is a blocker"
    {|"official-duplicate-output-wire"|} emitter;
  assert_contains "unresolved instruction wire is a blocker"
    {|"official-wire-reference-unresolved"|} emitter;
  assert_contains "unresolved public input boundary is a blocker"
    {|"official-public-input-wire-unresolved"|} emitter;
  assert_contains "unresolved return boundary is a blocker"
    {|"official-return-wire-unresolved"|} emitter;
  assert_contains "unknown source kind is a blocker"
    {|"official-wire-source-kind-unknown"|} emitter;
  assert_contains "unknown role is a blocker"
    {|"official-wire-role-unknown"|} emitter;
  assert_contains "unknown opcode is a blocker"
    {|"official-wire-opcode-unknown"|} emitter;
  assert_contains "missing payload is a blocker"
    {|"official-encoder-payload-missing"|} emitter;
  assert_contains "missing payload field is a blocker"
    {|"official-payload-field-missing"|} emitter;
  assert_contains "missing source instruction ref is a blocker"
    {|"official-source-instruction-ref-missing"|} emitter;
  assert_contains "private return wire is a blocker"
    {|"official-private-return-wire"|} emitter

let test_midnight_official_text_candidate_supports_pure_expression_opcodes _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let bytes width =
    value_type ~picture:(Printf.sprintf "X(%d)" width)
      (Printf.sprintf "Bytes<%d>" width)
  in
  let uint = value_type ~picture:"9(18)" "Uint<64>" in
  let bool_type = value_type "Boolean" in
  let source_value =
    decl M.Linkage "SOURCE-VALUE" "source_value" (bytes 5)
  in
  let source_hash =
    decl M.Linkage "SOURCE-HASH" "source_hash" (bytes 32)
  in
  let flag = decl M.Linkage "FLAG" "flag" bool_type in
  let left_count =
    decl M.Linkage "LEFT-COUNT" "left_count" uint
  in
  let right_count =
    decl M.Linkage "RIGHT-COUNT" "right_count" uint
  in
  let account_key =
    decl M.Linkage "ACCOUNT-KEY" "account_key"
      (value_type ~picture:"X(32)" ~usage:Cabol_common.Ast.OctetVector
         "Bytes<32>")
  in
  let allowed_keys =
    decl M.Linkage "ALLOWED-KEYS" "allowed_keys"
      (value_type "Vector<Bytes<32>>")
  in
  let byte_list =
    decl M.Linkage "BYTE-LIST" "byte_list" (value_type "Vector<Bytes<1>>")
  in
  let raw_datum =
    decl M.Linkage "RAW-DATUM" "raw_datum" (value_type "Field")
  in
  let left_part =
    decl M.Working "LEFT-PART" "left_part" (bytes 2)
  in
  let choice = decl M.Working "CHOICE" "choice" (bytes 2) in
  let joined = decl M.Working "JOINED" "joined" (bytes 5) in
  let negated = decl M.Working "NEGATED-FLAG" "negated_flag" bool_type in
  let total = decl M.Working "TOTAL" "total" uint in
  let field_tag = decl M.Working "FIELD-TAG" "field_tag" uint in
  let source_length =
    decl M.Working "SOURCE-LENGTH" "source_length" uint
  in
  let has_account_key =
    decl M.Working "HAS-ACCOUNT-KEY" "has_account_key" bool_type
  in
  let selected_byte =
    decl M.Working "SELECTED-BYTE" "selected_byte" (bytes 1)
  in
  let digest = decl M.Working "DIGEST" "digest" (bytes 32) in
  let identity_digest =
    decl M.Working "IDENTITY-DIGEST" "identity_digest" (bytes 32)
  in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "OFFICIAL-TEXT-PURE-EXPRESSION-OPS";
      compact_name = "official_text_pure_expression_ops";
      synthetic_values = [];
      declarations =
        [
          source_value;
          source_hash;
          flag;
          left_count;
          right_count;
          account_key;
          allowed_keys;
          byte_list;
          raw_datum;
          left_part;
          choice;
          joined;
          negated;
          total;
          field_tag;
          source_length;
          has_account_key;
          selected_byte;
          digest;
          identity_digest;
        ];
      conditions = [];
      circuits =
        [
          { M.source_name = "PURE-EXPR-OPS";
            compact_name = "pure_expr_ops";
            public_args =
              [
                source_value;
                source_hash;
                flag;
                left_count;
                right_count;
                account_key;
                allowed_keys;
                byte_list;
                raw_datum;
              ];
            return_type = "Bytes<32>";
            body =
              [
                assign "left_part" "slice<2>(source_value, 1)";
                assign "choice"
                  "(flag ? left_part : slice<2>(source_value, 0))";
                assign "joined"
                  "Bytes[...choice, ...slice<3>(source_value, 2)]";
                assign "negated_flag" "!(flag)";
                assign "total" "left_count + right_count";
                assign "field_tag" "data_constr_tag(raw_datum)";
                assign "source_length" "source_value.length";
                assign "has_account_key"
                  "allowed_keys.includes(account_key)";
                assign "selected_byte" "byte_list[left_count]";
                assign "digest" "sha_256(source_hash)";
                assign "identity_digest" "identity<Bytes<32>>(digest)";
                M.Return
                  { value = expr "identity_digest";
                    value_type = "Bytes<32>";
                    loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let official_text = Cabol_midnight.Direct_zkir_emit.render_official_text ir in
  assert_contains "pure expression official text candidate is ready"
    {|"status": "official-text-candidate-ready"|} official_text;
  assert_contains "pure expression official text builds AST"
    {|"officialTextAstBuiltCount": 1|} official_text;
  assert_contains "pure expression official text supports opcodes"
    {|"supportedOfficialTextOpcodes": true|} official_text;
  assert_contains "pure expression official text has no unsupported opcodes"
    {|"unsupportedOfficialTextOpcodes": []|} official_text;
  assert_not_contains "pure expression official text does not defer maps"
    "official-map-lookup-deferred" official_text;
  assert_contains_all "pure expression official text carries opcodes"
    [
      {|"wireOpcode": "wire.expr.slice"|};
      {|"wireOpcode": "wire.expr.bytes-concat"|};
      {|"wireOpcode": "wire.expr.conditional"|};
      {|"wireOpcode": "wire.expr.unary-op"|};
      {|"wireOpcode": "wire.expr.binary-op"|};
      {|"wireOpcode": "wire.expr.data-constr-call"|};
      {|"wireOpcode": "wire.expr.length-property"|};
      {|"wireOpcode": "wire.expr.includes-call"|};
      {|"wireOpcode": "wire.expr.index-access"|};
      {|"wireOpcode": "wire.expr.function-call"|};
    ]
    official_text;
  let files =
    Cabol_midnight.Direct_zkir_emit.official_text_candidate_files ir
  in
  let maps =
    Cabol_midnight.Direct_zkir_emit.official_text_candidate_map_files ir
  in
  let path, content =
    match files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one official text sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/official-text/pure_expr_ops.zkir.candidate"
    path;
  assert_contains_all "pure expression sidecar carries payload kinds"
    [
      "slice";
      "bytes-concat";
      "conditional";
      "unary-op";
      "binary-op";
      "data-constr-call";
      "length-property";
      "includes-call";
      "index-access";
      "function-call";
    ]
    content;
  let _map_path, map_content =
    match maps with
    | [ (_circuit, path, content) ] ->
        assert_equal
          "direct-zkir/official-text/pure_expr_ops.zkir.candidate.map.json"
          path;
        (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one official text map sidecar, got %d"
             (List.length rows))
  in
  assert_contains "pure expression map records AST index"
    {|"astInstructionIndex": 10|} map_content;
  assert_contains "pure expression map records AST digest"
    {|"officialTextAstDigest": "|} map_content

let test_midnight_manifest_records_map_boundary_metadata _ =
  let program = parse_map_abi_program () in
  let dir = make_temp_dir "cabol_midnight_map_manifest" in
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
      ~output_dir:dir program
  in
  assert_bool "map ABI manifest compile should not have errors"
    (not (Cabol_midnight.Backend.has_errors result));
  let manifest =
    read_file (Filename.concat dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records ABI schema version" {|"version": 3|}
    manifest;
  assert_contains "manifest records map declaration"
    {|"sourceName": "BALANCES"|} manifest;
  assert_contains "manifest records map compact type"
    {|"compactType": "Map<Bytes<32>, Uint<64>>"|} manifest;
  assert_contains "manifest records map boundary object"
    {|"mapBoundary": {|} manifest;
  assert_contains "manifest records map proof write"
    {|"ledgerWrites": [ "balances" ]|} manifest;
  assert_contains "manifest records byte map key type"
    {|"mapType": "BYTESTRING"|} manifest;
  assert_contains "manifest records byte map key compact type"
    {|"compactType": "Bytes<32>"|} manifest;
  assert_contains "manifest records exact byte map policy"
    {|"byteLengthPolicy": "exact"|} manifest;
  assert_contains "manifest records integer map value type"
    {|"mapType": "INTEGER"|} manifest;
  assert_contains "manifest records integer map value compact type"
    {|"compactType": "Uint<64>"|} manifest;
  assert_contains "manifest records unsigned map value minimum"
    {|"minimumInteger": 0|} manifest

let test_midnight_direct_handoff_allows_disclosed_map_insert _ =
  let program = parse_map_abi_program () in
  let dir = make_temp_dir "cabol_midnight_map_direct_wire" in
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
      ~output_dir:dir program
  in
  assert_bool "map direct-wire compile should not have errors"
    (not (Cabol_midnight.Backend.has_errors result));
  let direct_plan =
    read_file (Filename.concat dir "contract.direct-zkir-plan.json")
  in
  assert_contains "direct plan records disclosed map eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "direct plan records disclosed map emitter-ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_not_contains "direct plan does not block map inserts by shape alone"
    {|"map-operation"|} direct_plan;
  assert_not_contains "direct plan does not block disclosed ledger map"
    {|"ledger-state"|} direct_plan;
  assert_not_contains "direct plan does not block disclosed map boundary"
    {|"disclosure-boundary"|} direct_plan;
  assert_contains "direct plan records disclosed map insert"
    {|"op": "map-insert"|} direct_plan;
  assert_contains "direct plan records disclosed map write"
    {|"valueWrites": [ "balances" ]|} direct_plan;
  assert_contains "direct plan marks disclosed map operations supported"
    {|"allOperationsSupported": true|} direct_plan;
  let direct_boundary =
    read_file (Filename.concat dir "contract.direct-zkir-boundary.json")
  in
  assert_contains "direct boundary records disclosed map eligible circuit"
    {|"directEligibleCircuits": [ "run" ]|} direct_boundary;
  assert_contains "direct boundary records disclosed map proof circuit"
    {|"proofCircuits": [ "run" ]|} direct_boundary;
  assert_contains "direct boundary records disclosed map write"
    {|"ledgerWrites": [ "balances" ]|} direct_boundary;
  assert_contains "direct boundary classifies disclosed map write"
    {|"role": "ledger-write"|} direct_boundary;
  assert_contains "direct boundary preserves disclosed map boundary kind"
    {|"boundaryKind": "map"|} direct_boundary;
  assert_contains "direct boundary preserves disclosed map type"
    {|"mapOf": { "key_type": "BYTESTRING", "value_type": "INTEGER" }|}
    direct_boundary;
  assert_contains "direct boundary records map disclosure move"
    {|"kind": "map-insert"|} direct_boundary;
  let direct_draft =
    read_file (Filename.concat dir "contract.direct-zkir-draft.json")
  in
  assert_contains "direct draft is ready for disclosed map insert"
    {|"draftReady": true|} direct_draft;
  assert_contains "direct draft records typed map-insert opcode"
    {|"opcode": "draft.map-insert"|} direct_draft;
  assert_contains "direct draft records map insert name"
    {|"mapName": "balances"|} direct_draft;
  assert_contains "direct draft records map key input wire"
    {|"keyExpressionInputWireId": "wire-|} direct_draft;
  assert_contains "direct draft records map value input wire"
    {|"valueExpressionInputWireId": "wire-|} direct_draft;
  assert_not_contains "direct draft does not use unsupported map-insert opcode"
    {|"opcode": "draft.unsupported.map-insert"|} direct_draft;
  let direct_wire_program =
    read_file (Filename.concat dir "contract.direct-zkir-wire-program.json")
  in
  assert_contains "direct wire program is ready for disclosed map insert"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains "direct wire program records typed map-insert wire opcode"
    {|"wireOpcode": "wire.map-insert"|} direct_wire_program;
  assert_contains "direct wire program carries disclosed map write wires"
    {|"ledgerWriteWires": [|} direct_wire_program;
  assert_not_contains "direct wire program does not mark map insert unsupported"
    {|"wireOpcode": "wire.unsupported:draft.map-insert"|} direct_wire_program;
  let direct_encoder_input =
    read_file (Filename.concat dir "contract.direct-zkir-encoder-input.json")
  in
  assert_contains "direct encoder input is ready for disclosed map insert"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "direct encoder input records typed map-insert opcode"
    {|"wireOpcode": "wire.map-insert"|} direct_encoder_input;
  assert_contains "direct encoder input records map-insert payload"
    {|"mapName": "balances"|} direct_encoder_input;
  assert_contains "direct encoder input carries disclosed map write wire ids"
    {|"ledgerWriteWireIds": [ "wire-|} direct_encoder_input;
  assert_contains "direct encoder input records map key input wire"
    {|"keyExpressionInputWireId": "wire-|} direct_encoder_input;
  assert_contains "direct encoder input records map value input wire"
    {|"valueExpressionInputWireId": "wire-|} direct_encoder_input;
  let direct_raw_preview =
    read_file (Filename.concat dir "contract.direct-zkir-raw-preview.json")
  in
  assert_contains "direct raw preview is ready for disclosed map insert"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "direct raw preview records typed map-insert preview"
    {|"wireOpcode": "wire.map-insert"|} direct_raw_preview;
  assert_contains "direct raw preview lists disclosed map write wires"
    "ledger-writes [wire-" direct_raw_preview;
  let direct_raw_encoder =
    read_file (Filename.concat dir "contract.direct-zkir-raw-encoder.json")
  in
  assert_contains "direct raw encoder is ready for disclosed map insert"
    {|"status": "raw-encoder-ready"|} direct_raw_encoder;
  assert_contains "direct raw encoder records typed map-insert encoder opcode"
    {|"encoderOpcode": "encode.map-insert"|} direct_raw_encoder;
  assert_contains "direct raw encoder preserves map key input wire"
    {|"keyExpressionInputWireId": "wire-|} direct_raw_encoder;
  assert_contains "direct raw encoder preserves map value input wire"
    {|"valueExpressionInputWireId": "wire-|} direct_raw_encoder;
  let direct_raw_text =
    read_file (Filename.concat dir "contract.direct-zkir-raw-text.json")
  in
  assert_contains "direct raw text is ready for disclosed map insert"
    {|"status": "raw-text-candidate-ready"|} direct_raw_text;
  assert_contains "direct raw text records typed map-insert candidate opcode"
    {|"encoderOpcode": "encode.map-insert"|} direct_raw_text;
  let official_text =
    read_file (Filename.concat dir "contract.direct-zkir-official-text.json")
  in
  assert_contains "disclosed map official text is ready"
    {|"status": "official-text-candidate-ready"|} official_text;
  assert_contains "disclosed map official text records AST"
    {|"officialTextAstBuiltCount": 1|} official_text;
  assert_contains "disclosed map official text carries ledger map wire"
    {|"role": "ledger"|} official_text;
  assert_contains "disclosed map official text carries map insert opcode"
    {|"wireOpcode": "wire.map-insert"|} official_text;
  assert_contains "disclosed map official text records disclosed map write"
    {|"disclosure": true|} official_text;
  assert_not_contains "disclosed map official text no longer defers map insert"
    "official-map-insert-deferred" official_text;
  assert_not_contains "disclosed map official text no longer defers ledger write"
    "official-ledger-write-deferred" official_text;
  let direct_raw_artifact =
    read_file (Filename.concat dir "contract.direct-zkir-raw-artifact.json")
  in
  assert_contains "direct raw artifact is ready for disclosed map insert"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "direct raw artifact records typed map-insert artifact opcode"
    {|"encoderOpcode": "encode.map-insert"|} direct_raw_artifact;
  assert_contains "direct raw artifact carries disclosed map write wire ids"
    {|"ledgerWriteWireIds": [ "wire-|} direct_raw_artifact;
  assert_contains "direct raw artifact carries disclosed map write boundary"
    {|"ledgerWriteBoundaries": [|} direct_raw_artifact;
  assert_contains "direct raw artifact preserves map key input wire"
    {|"keyExpressionInputWireId": "wire-|} direct_raw_artifact;
  assert_contains "direct raw artifact preserves map value input wire"
    {|"valueExpressionInputWireId": "wire-|} direct_raw_artifact;
  assert_contains "direct raw artifact keeps proof metadata"
    {|"directRawArtifactBoundaryMetadataPresent": true|}
    direct_raw_artifact;
  let direct_comparison =
    read_file (Filename.concat dir "contract.direct-zkir-comparison.json")
  in
  assert_contains "direct comparison carries ready map raw artifact"
    {|"directRawArtifact": {|} direct_comparison;
  assert_contains "direct comparison records typed map-insert wire opcode"
    {|"wireOpcode": "wire.map-insert"|} direct_comparison

let test_midnight_direct_raw_artifact_promotes_non_disclosure_map_insert _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl ?map_of storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let map_decl : Cabol_common.Ast.map_decl =
    { key_type = Cabol_common.Ast.MapBytestring;
      value_type = Cabol_common.Ast.MapInteger }
  in
  let balances =
    decl ~map_of:map_decl M.Working "BALANCES" "balances"
      (value_type "Map<Bytes<32>, Uint<64>>")
  in
  let account_key =
    decl M.Linkage "ACCOUNT-KEY" "account_key"
      (value_type ~picture:"X(32)" ~usage:Cabol_common.Ast.OctetVector
         "Bytes<32>")
  in
  let amount = decl M.Linkage "AMOUNT" "amount" (value_type "Uint<64>") in
  let ir =
    { M.contract_name = "DIRECT-NON-DISCLOSURE-MAP-INSERT";
      compact_name = "direct_non_disclosure_map_insert";
      synthetic_values = [];
      declarations = [ balances; account_key; amount ];
      conditions = [];
      circuits =
        [
          { M.source_name = "UPDATE-CACHE";
            compact_name = "update_cache";
            public_args = [ account_key; amount ];
            return_type = "[]";
            body =
              [
                M.MapInsert
                  { map_name = "balances";
                    key = expr "account_key";
                    value = expr "amount";
                    disclosure = false;
                    loc };
                M.ExitCircuit loc;
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "non-disclosure map-insert plan records eligible circuit"
    {|"eligibleCircuits": [ "update_cache" ]|} direct_plan;
  assert_contains "non-disclosure map-insert plan records operation"
    {|"op": "map-insert"|} direct_plan;
  assert_contains "non-disclosure map-insert plan supports operations"
    {|"allOperationsSupported": true|} direct_plan;
  assert_not_contains "non-disclosure map-insert plan has no map block"
    {|"map-operation"|} direct_plan;
  assert_not_contains "non-disclosure map-insert plan has no disclosure block"
    {|"disclosure-boundary"|} direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "non-disclosure map-insert draft is ready"
    {|"draftReady": true|} direct_draft;
  assert_contains "non-disclosure map-insert draft records opcode"
    {|"opcode": "draft.map-insert"|} direct_draft;
  assert_contains "non-disclosure map-insert draft records map"
    {|"mapName": "balances"|} direct_draft;
  assert_contains "non-disclosure map-insert draft records key wire"
    {|"keyExpressionInputWireId": "wire-|} direct_draft;
  assert_contains "non-disclosure map-insert draft records value wire"
    {|"valueExpressionInputWireId": "wire-|} direct_draft;
  let direct_wire_program =
    Cabol_midnight.Direct_zkir_wire_program.render ir
  in
  assert_contains "non-disclosure map-insert wire program is ready"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains "non-disclosure map-insert wire program records opcode"
    {|"wireOpcode": "wire.map-insert"|} direct_wire_program;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "non-disclosure map-insert encoder input is ready"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "non-disclosure map-insert encoder input validates payloads"
    {|"payloadsComplete": true|} direct_encoder_input;
  assert_contains "non-disclosure map-insert encoder input records map"
    {|"mapName": "balances"|} direct_encoder_input;
  assert_contains "non-disclosure map-insert encoder input records key wire"
    {|"keyExpressionInputWireId": "wire-|} direct_encoder_input;
  assert_contains "non-disclosure map-insert encoder input records value wire"
    {|"valueExpressionInputWireId": "wire-|} direct_encoder_input;
  let direct_raw_preview = Cabol_midnight.Direct_zkir_raw_preview.render ir in
  assert_contains "non-disclosure map-insert raw preview is ready"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "non-disclosure map-insert raw preview records opcode"
    {|"previewOpcode": "map-insert"|} direct_raw_preview;
  let direct_raw_encoder = Cabol_midnight.Direct_zkir_raw_encoder.render ir in
  assert_contains "non-disclosure map-insert raw encoder is ready"
    {|"status": "raw-encoder-ready"|} direct_raw_encoder;
  assert_contains "non-disclosure map-insert raw encoder records opcode"
    {|"encoderOpcode": "encode.map-insert"|} direct_raw_encoder;
  let direct_raw_text = Cabol_midnight.Direct_zkir_raw_text.render ir in
  assert_contains "non-disclosure map-insert raw text is ready"
    {|"status": "raw-text-candidate-ready"|} direct_raw_text;
  assert_contains "non-disclosure map-insert raw text records opcode"
    "encode.map-insert" direct_raw_text;
  let official_text = Cabol_midnight.Direct_zkir_emit.render_official_text ir in
  assert_contains "non-disclosure map-insert official text is ready"
    {|"status": "official-text-candidate-ready"|} official_text;
  assert_contains "non-disclosure map-insert official text stays non-official"
    {|"officialZkir": false|} official_text;
  assert_contains "non-disclosure map-insert official text records AST"
    {|"officialTextAstBuiltCount": 1|} official_text;
  assert_contains "non-disclosure map-insert official text supports opcodes"
    {|"supportedOfficialTextOpcodes": true|} official_text;
  assert_contains "non-disclosure map-insert official text has no unsupported opcodes"
    {|"unsupportedOfficialTextOpcodes": []|} official_text;
  assert_contains "non-disclosure map-insert official text carries map insert"
    {|"wireOpcode": "wire.map-insert"|} official_text;
  assert_contains "non-disclosure map-insert official text carries map value type"
    {|"mapValueType": "Uint<64>"|} official_text;
  assert_contains "non-disclosure map-insert official text carries disclosure flag"
    {|"disclosure": false|} official_text;
  let official_text_files =
    Cabol_midnight.Direct_zkir_emit.official_text_candidate_files ir
  in
  let official_text_path, official_text_content =
    match official_text_files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf
             "expected one map-insert official text sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/official-text/update_cache.zkir.candidate"
    official_text_path;
  assert_contains "non-disclosure map-insert official text sidecar carries opcode"
    "opcode=wire.map-insert" official_text_content;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "non-disclosure map-insert raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "non-disclosure map-insert raw artifact records opcode"
    "encode.map-insert" direct_raw_artifact;
  assert_contains "non-disclosure map-insert raw artifact preserves key wire"
    {|"keyExpressionInputWireId": "wire-|} direct_raw_artifact;
  assert_contains "non-disclosure map-insert raw artifact preserves value wire"
    {|"valueExpressionInputWireId": "wire-|} direct_raw_artifact

let test_midnight_manifest_classifies_witness_only_runtime _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. WITNESS-ONLY-RUNTIME.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DOMAIN-SEPARATOR OCTET-VECTOR LENGTH 10 VALUE "bboard:pk:".

WITNESS-STORAGE SECTION.
01 SECRET-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    CALL "GET-LOCAL-WITNESS" USING DOMAIN-SEPARATOR
        RETURNING SECRET-KEY.
    EXIT-CIRCUIT.

END CONTRACT WITNESS-ONLY-RUNTIME.
|}
  in
  let program = parse_source ~filename:"witness_only_runtime.cabol" source in
  let dir = make_temp_dir "cabol_midnight_witness_only_runtime" in
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
      ~output_dir:dir program
  in
  assert_bool "witness-only runtime manifest compile should not have errors"
    (not (Cabol_midnight.Backend.has_errors result));
  let compact = read_file (Filename.concat dir "contract.compact") in
  assert_contains "witness-only Compact circuit is exported"
    "export circuit run(): [] {" compact;
  assert_not_contains "witness-only circuit is not pure"
    "export pure circuit run" compact;
  let manifest =
    read_file (Filename.concat dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records no proof artifacts for witness-only runtime"
    {|"proofArtifactsRequired": false|} manifest;
  assert_contains "manifest records no proof circuits for witness-only runtime"
    {|"proofCircuits": []|} manifest;
  assert_contains "manifest records witness-only callback"
    {|"witnessCallbacks": [ "get_local_witness" ]|} manifest;
  assert_contains "manifest classifies witness-only proof surface"
    {|"proofSurface": "impure-witness-runtime"|} manifest;
  assert_contains "manifest records witness-only artifact policy"
    {|"proofArtifactPolicy": "runtime-only-witness-impure"|} manifest;
  assert_contains "manifest summarizes witness-only runtime circuit"
    {|"impureWitnessRuntimeCircuits": [ "run" ]|} manifest;
  assert_contains "manifest comparison summary records witness-only reference"
    {|"managedReferenceKind": "impure-witness-runtime"|} manifest;
  assert_contains "manifest records no provable circuits"
    {|"provableZkirCircuits": []|} manifest;
  assert_contains "manifest records no pure runtime circuits"
    {|"pureRuntimeCircuits": []|} manifest;
  let direct_plan =
    read_file (Filename.concat dir "contract.direct-zkir-plan.json")
  in
  assert_contains "direct plan marks witness-only callback sink eligible"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "direct plan counts witness-only callback sink eligible"
    {|"eligibleCircuitCount": 1|} direct_plan;
  assert_contains "direct plan marks witness-only callback sink emitter-ready"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "direct plan records no emitter-blocked witness-only circuits"
    {|"emitterBlockedCircuits": []|} direct_plan;
  assert_contains "direct plan records no skipped witness-only circuits"
    {|"skippedCircuits": []|} direct_plan;
  assert_contains "direct plan records no witness-only ineligibility reasons"
    {|"unsupportedReasons": []|} direct_plan;
  assert_not_contains "direct plan does not report witness-only callback blocker"
    {|"witness-callback"|} direct_plan;
  assert_contains "direct plan records witness host-call argument ids"
    {|"argumentExpressionIds": [ "expr-|} direct_plan;
  assert_contains "direct plan records witness host-call operation shape"
    {|"emitterKind": "host-call"|} direct_plan;
  assert_contains "direct plan supports witness host-call operation shape"
    {|"unsupportedReasons": []|} direct_plan;
  let direct_boundary =
    read_file (Filename.concat dir "contract.direct-zkir-boundary.json")
  in
  assert_contains "direct boundary does not require proof"
    {|"proofRequired": false|} direct_boundary;
  assert_contains "direct boundary classifies witness-only proof surface"
    {|"proofSurface": "impure-witness-runtime"|} direct_boundary;
  assert_contains "direct boundary records witness-only artifact policy"
    {|"proofArtifactPolicy": "runtime-only-witness-impure"|} direct_boundary;
  assert_contains "direct boundary marks witness-only direct eligible"
    {|"directEligibleCircuits": [ "run" ]|} direct_boundary;
  assert_contains "direct boundary marks witness-only raw text candidate eligible"
    {|"directEligibleForRawTextCandidate": true|} direct_boundary;
  assert_contains "direct boundary records no witness-only ineligibility"
    {|"directIneligibilityReasons": []|} direct_boundary;
  assert_contains "direct boundary records witness callback"
    {|"compactName": "get_local_witness"|} direct_boundary;
  let direct_draft =
    read_file (Filename.concat dir "contract.direct-zkir-draft.json")
  in
  assert_contains "direct draft records witness host-call opcode"
    {|"opcode": "draft.host-call"|} direct_draft;
  assert_contains "direct draft records witness host-call argument wires"
    {|"argumentExpressionInputWireIds": [ "wire-|} direct_draft;
  assert_contains "direct draft records witness host-call returning wire"
    {|"returningValueOutputWireId": "wire-|} direct_draft;
  let direct_wire_program =
    read_file (Filename.concat dir "contract.direct-zkir-wire-program.json")
  in
  assert_contains "direct wire program preserves witness host-call argument wires"
    {|"argumentExpressionInputWireIds": [ "wire-|} direct_wire_program;
  assert_contains "direct wire program preserves witness host-call returning wire"
    {|"returningValueOutputWireId": "wire-|} direct_wire_program;
  let direct_encoder_input =
    read_file (Filename.concat dir "contract.direct-zkir-encoder-input.json")
  in
  assert_contains "direct encoder input preserves witness host-call argument wires"
    {|"argumentExpressionInputWireIds": [ "wire-|} direct_encoder_input;
  assert_contains "direct encoder input preserves witness host-call returning wire"
    {|"returningValueOutputWireId": "wire-|} direct_encoder_input;
  let direct_raw_preview =
    read_file (Filename.concat dir "contract.direct-zkir-raw-preview.json")
  in
  assert_contains "direct raw preview summarizes witness host-call argument wires"
    "arg-wires=[wire-" direct_raw_preview;
  assert_contains "direct raw preview summarizes witness host-call returning wire"
    "returning-wire=wire-" direct_raw_preview;
  let direct_raw_encoder =
    read_file (Filename.concat dir "contract.direct-zkir-raw-encoder.json")
  in
  assert_contains "direct raw encoder preserves witness host-call argument wires"
    {|"argumentExpressionInputWireIds": [ "wire-|} direct_raw_encoder;
  assert_contains "direct raw encoder preserves witness host-call returning wire"
    {|"returningValueOutputWireId": "wire-|} direct_raw_encoder;
  let direct_raw_artifact =
    read_file (Filename.concat dir "contract.direct-zkir-raw-artifact.json")
  in
  assert_contains "direct raw artifact is ready for witness-only runtime"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "direct raw artifact emits witness-only sidecar"
    {|"directRawArtifactEmitted": true|} direct_raw_artifact;
  assert_contains "direct raw artifact classifies witness-only proof surface"
    {|"proofSurface": "impure-witness-runtime"|} direct_raw_artifact;
  assert_contains "direct raw artifact records witness-only artifact policy"
    {|"proofArtifactPolicy": "runtime-only-witness-impure"|} direct_raw_artifact;
  assert_contains "direct raw artifact records witness return proof input"
    {|"witnessReturns": [|} direct_raw_artifact;
  assert_contains "direct raw artifact records no return value"
    {|"present": false|} direct_raw_artifact;
  assert_contains "direct raw artifact preserves witness host-call argument wires"
    {|"argumentExpressionInputWireIds": [ "wire-|} direct_raw_artifact;
  assert_contains "direct raw artifact preserves witness host-call returning wire"
    {|"returningValueOutputWireId": "wire-|} direct_raw_artifact;
  let direct_comparison =
    read_file (Filename.concat dir "contract.direct-zkir-comparison.json")
  in
  assert_contains "direct comparison records witness-only eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_comparison;
  assert_contains "direct comparison waits for witness-only runtime reference"
    {|"status": "waiting-for-managed-runtime-reference"|} direct_comparison;
  assert_contains "direct comparison records unavailable runtime reference"
    {|"comparisonResult": "runtime-reference-unavailable"|} direct_comparison;
  assert_contains "direct comparison records witness-only runtime reference"
    {|"managedReferenceKind": "impure-witness-runtime"|} direct_comparison;
  assert_contains "direct comparison classifies witness-only raw artifact surface"
    {|"rawArtifactProofSurface": "impure-witness-runtime"|} direct_comparison;
  assert_contains "direct comparison records witness-only local proof witness"
    {|"rawArtifactLocalProofWitnessReturnCount": 1|} direct_comparison;
  assert_contains "direct comparison does not require proof"
    {|"requiredForProof": false|} direct_comparison

let test_midnight_manifest_records_pure_direct_zkir_eligibility _ =
  let program = parse_pure_hash_commitment () in
  let dir = make_temp_dir "cabol_midnight_pure_direct" in
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
      ~output_dir:dir program
  in
  assert_bool "pure direct eligibility manifest compile should not have errors"
    (not (Cabol_midnight.Backend.has_errors result));
  let compact = read_file (Filename.concat dir "contract.compact") in
  assert_contains "pure direct Compact circuit is marked pure"
    "export pure circuit commit(passing_secret: Bytes<32>): Bytes<32> {"
    compact;
  let manifest =
    read_file (Filename.concat dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records direct ZKIR eligibility"
    {|"directZkirEligibility": {|} manifest;
  assert_contains "manifest records boundary-aware analysis scope"
    {|"analysisScope": "deterministic-boundary-circuit"|} manifest;
  assert_contains "manifest records direct emitter unavailable"
    {|"directEmitterAvailable": false|} manifest;
  assert_contains "manifest records experimental direct handoff stage"
    {|"directHandoffStage": "experimental-raw-artifact"|} manifest;
  assert_contains "manifest records experimental direct handoff artifact"
    {|"directHandoffArtifact": "contract.direct-zkir-raw-artifact.json"|}
    manifest;
  assert_contains "manifest marks direct handoff available for pure circuit"
    {|"directHandoffStageAvailable": true|} manifest;
  assert_contains "manifest records direct handoff stage availability"
    {|"stageAvailability": {|} manifest;
  assert_contains "manifest records raw artifact stage available"
    {|"rawArtifactAvailable": true|} manifest;
  assert_contains "manifest records raw text candidate stage available"
    {|"rawTextCandidateAvailable": true|} manifest;
  assert_contains "manifest records direct comparison stage available"
    {|"comparisonAvailable": true|} manifest;
  assert_contains "manifest records eligible pure circuit"
    {|"eligibleCircuits": [ "commit" ]|} manifest;
  assert_contains "manifest records no ineligible pure circuits"
    {|"ineligibleCircuits": []|} manifest;
  assert_contains "manifest classifies pure proof surface"
    {|"proofSurface": "pure-runtime"|} manifest;
  assert_contains "manifest records pure proof artifact policy"
    {|"proofArtifactPolicy": "runtime-only-pure"|} manifest;
  assert_contains "manifest summarizes pure runtime circuit"
    {|"pureRuntimeCircuits": [ "commit" ]|} manifest;
  assert_contains "manifest direct handoff summary counts pure runtime raw artifact"
    {|"rawArtifactPureRuntimeCircuitCount": 1|} manifest;
  assert_contains "manifest direct handoff summary counts no provable raw artifacts"
    {|"rawArtifactProvableZkirCircuitCount": 0|} manifest;
  assert_contains "manifest direct handoff summary counts no impure raw artifacts"
    {|"rawArtifactImpureWitnessRuntimeCircuitCount": 0|} manifest;
  assert_contains "manifest records pure circuit eligibility"
    {|"eligible": true|} manifest;
  assert_contains "manifest records no pure ineligibility reasons"
    {|"reasons": []|} manifest;
  assert_contains "manifest records direct plan availability"
    {|"planAvailable": true|} manifest;
  assert_contains "manifest records direct plan artifact name"
    {|"planArtifact": "contract.direct-zkir-plan.json"|} manifest;
  assert_contains "manifest records direct boundary artifact name"
    {|"boundaryArtifact": "contract.direct-zkir-boundary.json"|} manifest;
  assert_contains "manifest records direct draft artifact name"
    {|"draftArtifact": "contract.direct-zkir-draft.json"|} manifest;
  assert_contains "manifest records direct wire program artifact name"
    {|"wireProgramArtifact": "contract.direct-zkir-wire-program.json"|}
    manifest;
  assert_contains "manifest records direct encoder input artifact name"
    {|"encoderInputArtifact": "contract.direct-zkir-encoder-input.json"|}
    manifest;
  assert_contains "manifest records direct raw preview artifact name"
    {|"rawPreviewArtifact": "contract.direct-zkir-raw-preview.json"|}
    manifest;
  assert_contains "manifest records direct raw encoder artifact name"
    {|"rawEncoderArtifact": "contract.direct-zkir-raw-encoder.json"|}
    manifest;
  assert_contains "manifest records direct raw text candidate artifact name"
    {|"rawTextCandidateArtifact": "contract.direct-zkir-raw-text.json"|}
    manifest;
  assert_contains "manifest records direct raw artifact artifact name"
    {|"rawArtifactArtifact": "contract.direct-zkir-raw-artifact.json"|}
    manifest;
  assert_contains "manifest records generated raw preview sidecar"
    {|"direct-zkir/raw-preview/commit.zkir.preview"|} manifest;
  assert_contains "manifest records generated raw text candidate sidecar"
    {|"direct-zkir/raw-text/commit.zkir.candidate"|} manifest;
  assert_contains "manifest records generated raw text candidate map sidecar"
    {|"direct-zkir/raw-text/commit.zkir.candidate.map.json"|} manifest;
  assert_contains "manifest records generated raw artifact sidecar"
    {|"direct-zkir/raw-artifact/commit.zkir.experimental"|} manifest;
  assert_contains "manifest records generated raw artifact map sidecar"
    {|"direct-zkir/raw-artifact/commit.zkir.experimental.map.json"|} manifest;
  assert_contains "manifest records raw preview sidecar status list"
    {|"directZkirRawPreviewFileStatus": [|} manifest;
  assert_contains "manifest records raw preview sidecar status circuit"
    {|"circuit": "commit"|} manifest;
  assert_contains "manifest records raw preview sidecar status path"
    {|"path": "direct-zkir/raw-preview/commit.zkir.preview"|} manifest;
  assert_contains "manifest records raw preview map sidecar status path"
    {|"path": "direct-zkir/raw-preview/commit.zkir.preview.map.json"|}
    manifest;
  assert_contains "manifest records raw preview program sidecar status path"
    {|"path": "direct-zkir/raw-preview/commit.zkir.preview.program.json"|}
    manifest;
  assert_contains "manifest records raw text candidate sidecar status path"
    {|"path": "direct-zkir/raw-text/commit.zkir.candidate"|} manifest;
  assert_contains "manifest records raw text candidate map sidecar status path"
    {|"path": "direct-zkir/raw-text/commit.zkir.candidate.map.json"|}
    manifest;
  assert_contains "manifest records raw artifact sidecar status list"
    {|"directZkirRawArtifactFileStatus": [|} manifest;
  assert_contains "manifest records raw artifact sidecar status path"
    {|"path": "direct-zkir/raw-artifact/commit.zkir.experimental"|}
    manifest;
  assert_contains "manifest records raw artifact map sidecar status path"
    {|"path": "direct-zkir/raw-artifact/commit.zkir.experimental.map.json"|}
    manifest;
  assert_contains "manifest raw artifact status records expected digest"
    {|"expectedContentDigest": "|} manifest;
  assert_contains "manifest raw artifact status records digest match"
    {|"matchesExpectedContentDigest": true|} manifest;
  assert_contains "manifest raw artifact status links boundary source"
    {|"sourceBoundary": "contract.direct-zkir-boundary.json"|}
    manifest;
  assert_contains "manifest raw artifact status records boundary metadata"
    {|"rawArtifactBoundaryMetadataPresent": true|} manifest;
  assert_contains "manifest raw artifact status records proof surface"
    {|"rawArtifactProofSurface": "pure-runtime"|} manifest;
  assert_contains "manifest raw artifact status records proof artifact policy"
    {|"rawArtifactProofArtifactPolicy": "runtime-only-pure"|} manifest;
  assert_contains "manifest raw artifact status records public boundary count"
    {|"rawArtifactPublicInputBoundaryCount": 1|} manifest;
  assert_contains "manifest raw artifact status records local proof argument count"
    {|"rawArtifactLocalProofEntryArgumentCount": 1|} manifest;
  assert_contains "manifest raw artifact status records no local proof snapshots"
    {|"rawArtifactLocalProofLedgerSnapshotCount": 0|} manifest;
  assert_contains "manifest raw artifact status records no local proof witness returns"
    {|"rawArtifactLocalProofWitnessReturnCount": 0|} manifest;
  assert_contains "manifest raw artifact status records no local proof writes"
    {|"rawArtifactLocalProofLedgerWriteCount": 0|} manifest;
  assert_contains "manifest raw artifact status records local proof return"
    {|"rawArtifactLocalProofReturnValuePresent": true|} manifest;
  assert_contains "manifest raw artifact status records return boundary"
    {|"rawArtifactReturnBoundaryPresent": true|} manifest;
  assert_contains "manifest raw artifact status records no rejection points"
    {|"rawArtifactRejectionPointCount": 0|} manifest;
  assert_contains "manifest raw artifact status records no display diagnostics"
    {|"rawArtifactDisplayDiagnosticCount": 0|} manifest;
  assert_contains "manifest raw artifact status records payload digest count"
    {|"rawArtifactPayloadDigestCount": 6|} manifest;
  assert_contains "manifest raw artifact status records payload digest integrity"
    {|"rawArtifactPayloadDigestsComplete": true|} manifest;
  assert_contains "manifest raw artifact status records raw encoder payload match"
    {|"rawArtifactPayloadDigestsMatchRawEncoder": true|} manifest;
  assert_contains "manifest raw artifact status records source ref count"
    {|"rawArtifactSourceInstructionRefCount": 6|} manifest;
  assert_contains "manifest raw artifact status records wire source ref count"
    {|"rawArtifactWireProgramSourceInstructionRefCount": 6|} manifest;
  assert_contains "manifest raw artifact status records source ref completeness"
    {|"rawArtifactSourceInstructionRefsComplete": true|} manifest;
  assert_contains "manifest raw artifact status records wire source ref completeness"
    {|"rawArtifactWireProgramSourceInstructionRefsComplete": true|} manifest;
  assert_contains "manifest raw artifact status records source ref wire match"
    {|"rawArtifactSourceInstructionRefsMatchWireProgram": true|} manifest;
  assert_contains "manifest records direct comparison artifact name"
    {|"comparisonArtifact": "contract.direct-zkir-comparison.json"|} manifest;
  assert_contains "manifest records direct handoff manifest summary"
    {|"directZkirHandoffStatus": {|} manifest;
  assert_contains "manifest direct handoff summary format"
    {|"format": "cabol-direct-zkir-handoff-manifest-summary"|} manifest;
  assert_contains "manifest direct handoff summary records raw artifact stage"
    {|"stage": "experimental-raw-artifact"|} manifest;
  assert_contains "manifest direct handoff summary points at raw artifact"
    {|"artifact": "contract.direct-zkir-raw-artifact.json"|} manifest;
  assert_contains "manifest direct handoff summary records experimental status"
    {|"officialZkir": false|} manifest;
  assert_contains "manifest direct handoff summary does not emit official raw zkir"
    {|"rawZkirEmitted": false|} manifest;
  assert_contains "manifest direct handoff summary does not require managed refs"
    {|"managedReferenceRequiredForHandoff": false|} manifest;
  assert_contains "manifest direct handoff summary is ready"
    {|"status": "ready-for-experimental-handoff"|} manifest;
  assert_contains "manifest direct handoff summary keeps comparison waiting separate"
    {|"comparisonStatus": "waiting-for-managed-runtime-reference"|} manifest;
  assert_contains "manifest direct handoff summary counts eligible circuit"
    {|"eligibleCircuitCount": 1|} manifest;
  assert_contains "manifest direct handoff summary counts ready circuit"
    {|"handoffReadyCircuitCount": 1|} manifest;
  assert_contains "manifest direct handoff summary has no blocked eligible circuits"
    {|"handoffBlockedCircuitCount": 0|} manifest;
  assert_contains "manifest direct handoff summary counts raw artifact readiness"
    {|"rawArtifactReadyCircuitCount": 1|} manifest;
  assert_contains "manifest direct handoff summary counts boundary metadata"
    {|"rawArtifactBoundaryMetadataReadyCircuitCount": 1|} manifest;
  assert_contains "manifest direct handoff summary records raw artifact status"
    {|"rawArtifactStatus": "direct-raw-artifact-ready"|} manifest;
  assert_contains "manifest direct handoff summary records raw artifact emitted"
    {|"directRawArtifactEmitted": true|} manifest;
  assert_contains "manifest direct handoff summary records raw artifact readiness"
    {|"directRawArtifactReadyForHandoff": true|} manifest;
  assert_contains "manifest direct handoff summary records raw artifact payload count"
    {|"directRawArtifactPayloadDigestCount": 6|} manifest;
  assert_contains
    "manifest direct handoff summary records raw artifact raw encoder payload match"
    {|"directRawArtifactPayloadDigestsMatchRawEncoder": true|}
    manifest;
  assert_contains
    "manifest direct handoff summary records raw artifact source ref count"
    {|"directRawArtifactSourceInstructionRefCount": 6|} manifest;
  assert_contains
    "manifest direct handoff summary records raw artifact wire source ref count"
    {|"directRawArtifactWireProgramSourceInstructionRefCount": 6|}
    manifest;
  assert_contains
    "manifest direct handoff summary records raw artifact source ref completeness"
    {|"directRawArtifactSourceInstructionRefsComplete": true|} manifest;
  assert_contains
    "manifest direct handoff summary records raw artifact source ref wire match"
    {|"directRawArtifactSourceInstructionRefsMatchWireProgram": true|}
    manifest;
  assert_contains "manifest direct handoff summary counts sidecar integrity"
    {|"sidecarIntegrityReadyCircuitCount": 1|} manifest;
  assert_contains "manifest direct handoff summary counts payload integrity"
    {|"payloadDigestIntegrityReadyCircuitCount": 1|} manifest;
  assert_contains "manifest direct handoff summary lists ready commit circuit"
    {|"handoffReadyCircuits": [ "commit" ]|} manifest;
  assert_contains "manifest direct handoff summary records circuit readiness"
    {|"directReadyForHandoff": true|} manifest;
  assert_contains "manifest direct handoff summary records boundary metadata"
    {|"rawArtifactBoundaryMetadataPresent": true|} manifest;
  assert_contains "manifest direct handoff summary records public boundary count"
    {|"rawArtifactPublicInputBoundaryCount": 1|} manifest;
  assert_contains "manifest direct handoff summary records local proof argument count"
    {|"rawArtifactLocalProofEntryArgumentCount": 1|} manifest;
  assert_contains "manifest direct handoff summary records no local proof snapshots"
    {|"rawArtifactLocalProofLedgerSnapshotCount": 0|} manifest;
  assert_contains
    "manifest direct handoff summary records no local proof witness returns"
    {|"rawArtifactLocalProofWitnessReturnCount": 0|} manifest;
  assert_contains "manifest direct handoff summary records no local proof writes"
    {|"rawArtifactLocalProofLedgerWriteCount": 0|} manifest;
  assert_contains "manifest direct handoff summary records local proof return"
    {|"rawArtifactLocalProofReturnValuePresent": true|} manifest;
  assert_contains "manifest direct handoff summary counts local proof return"
    {|"rawArtifactLocalProofReturnValuePresentCount": 1|} manifest;
  assert_contains "manifest direct handoff summary records return boundary"
    {|"rawArtifactReturnBoundaryPresent": true|} manifest;
  assert_contains "manifest direct handoff summary records rejection count"
    {|"rawArtifactRejectionPointCount": 0|} manifest;
  assert_contains "manifest direct handoff summary records display count"
    {|"rawArtifactDisplayDiagnosticCount": 0|} manifest;
  assert_contains "manifest direct handoff summary records source ref count"
    {|"rawArtifactSourceInstructionRefCount": 6|} manifest;
  assert_contains
    "manifest direct handoff summary records wire source ref expected count"
    {|"wireProgramSourceInstructionRefExpectedCount": 6|} manifest;
  assert_contains "manifest direct handoff summary records source ref stage match"
    {|"directSourceInstructionRefsMatch": true|} manifest;
  assert_contains "manifest records direct comparison manifest summary"
    {|"directZkirComparisonStatus": {|} manifest;
  assert_contains "manifest direct comparison summary points at artifact"
    {|"artifact": "contract.direct-zkir-comparison.json"|} manifest;
  assert_contains "manifest direct comparison waits for runtime reference"
    {|"status": "waiting-for-managed-runtime-reference"|} manifest;
  assert_contains "manifest direct comparison records unavailable runtime result"
    {|"comparisonResult": "runtime-reference-unavailable"|} manifest;
  assert_contains "manifest direct comparison summarizes no runtime readiness"
    {|"runtimeReferenceReadyCount": 0|} manifest;
  let direct_plan =
    read_file (Filename.concat dir "contract.direct-zkir-plan.json")
  in
  assert_contains "direct plan format"
    {|"format": "cabol-direct-zkir-plan"|} direct_plan;
  assert_contains "direct plan records eligible circuit"
    {|"eligibleCircuits": [ "commit" ]|} direct_plan;
  assert_contains "direct plan counts pure eligible circuit"
    {|"eligibleCircuitCount": 1|} direct_plan;
  assert_contains "direct plan records emitter-ready circuit"
    {|"emitterReadyCircuits": [ "commit" ]|} direct_plan;
  assert_contains "direct plan counts emitter-ready circuit"
    {|"emitterReadyCircuitCount": 1|} direct_plan;
  assert_contains "direct plan records no emitter-blocked circuits"
    {|"emitterBlockedCircuits": []|} direct_plan;
  assert_contains "direct plan counts no emitter-blocked circuits"
    {|"emitterBlockedCircuitCount": 0|} direct_plan;
  let direct_boundary =
    read_file (Filename.concat dir "contract.direct-zkir-boundary.json")
  in
  assert_contains "direct boundary format"
    {|"format": "cabol-direct-zkir-boundary"|} direct_boundary;
  assert_contains "direct boundary records pure status"
    {|"status": "direct-boundary-ready"|} direct_boundary;
  assert_contains "direct boundary records direct eligible circuit"
    {|"directEligibleCircuits": [ "commit" ]|} direct_boundary;
  assert_contains "direct boundary records no proof circuits"
    {|"proofCircuits": []|} direct_boundary;
  assert_contains "direct boundary records no proof requirement"
    {|"proofRequired": false|} direct_boundary;
  assert_contains "direct boundary classifies pure proof surface"
    {|"proofSurface": "pure-runtime"|} direct_boundary;
  assert_contains "direct boundary records pure artifact policy"
    {|"proofArtifactPolicy": "runtime-only-pure"|} direct_boundary;
  assert_contains "direct boundary records public argument"
    {|"role": "public-argument"|} direct_boundary;
  assert_contains "direct boundary records no disclosure moves"
    {|"disclosureMoves": []|} direct_boundary;
  assert_contains "direct plan records public input"
    {|"compactName": "passing_secret"|} direct_plan;
  assert_contains "direct plan records working constant"
    {|"compactName": "domain_separator"|} direct_plan;
  assert_contains "direct plan records value table"
    {|"values": [|} direct_plan;
  assert_contains "direct plan classifies public input values"
    {|"role": "public-input"|} direct_plan;
  assert_contains "direct plan classifies constant values"
    {|"role": "constant"|} direct_plan;
  assert_contains "direct plan records constant payload"
    {|"constantValue": "pad(10, \"cabol:zk:v\")"|} direct_plan;
  assert_contains "direct plan classifies working values"
    {|"role": "working"|} direct_plan;
  assert_contains "direct plan records hash assignment"
    {|"target": "derived_key"|} direct_plan;
  assert_contains "direct plan records stable assign operation id"
    {|"id": "op-0001"|} direct_plan;
  assert_contains "direct plan records operation order"
    {|"operationOrder": [ "op-0001", "op-0002" ]|} direct_plan;
  assert_contains "direct plan records operation table"
    {|"operationTable": [|} direct_plan;
  assert_contains "direct plan records assign read edge"
    {|"reads": [|} direct_plan;
  assert_contains "direct plan records assign write edge"
    {|"writes": [ "derived_key" ]|} direct_plan;
  assert_contains "direct plan records assign expression read edge"
    {|"expressionReads": [|} direct_plan;
  assert_contains "direct plan records assign value read edge"
    {|"valueReads": [ "domain_separator", "passing_secret" ]|} direct_plan;
  assert_contains "direct plan records assign value write edge"
    {|"valueWrites": [ "derived_key" ]|} direct_plan;
  assert_contains "direct plan records typed value flow"
    {|"valueFlow": [|} direct_plan;
  assert_contains "direct plan records typed value flow operation id"
    {|"operationId": "op-0001"|} direct_plan;
  assert_contains "direct plan records typed value flow reads"
    {|"valueFlow": [
        {
          "operationId": "op-0001",
          "reads": [|} direct_plan;
  assert_contains "direct plan records typed value flow writes"
    {|"writes": [
            {
              "sourceName": "DERIVED-KEY"|} direct_plan;
  assert_not_contains "direct plan resolves all typed value refs"
    {|"known": false|} direct_plan;
  assert_contains "direct plan records emitter readiness"
    {|"emitterReadiness": {|} direct_plan;
  assert_contains "direct plan reports operation emitter support"
    {|"allOperationsSupported": true|} direct_plan;
  assert_contains "direct plan reports expression emitter support"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_contains "direct plan reports supported operation ids"
    {|"supportedOperationIds": [ "op-0001", "op-0002" ]|} direct_plan;
  assert_contains "direct plan reports supported expression ids"
    {|"supportedExpressionIds": [|} direct_plan;
  assert_contains "direct plan reports no emitter unsupported reasons"
    {|"unsupportedReasons": []|} direct_plan;
  assert_contains "direct plan records expression table"
    {|"expressions": [|} direct_plan;
  assert_contains "direct plan records expression order"
    {|"expressionOrder": [|} direct_plan;
  assert_contains "direct plan records expression id sequence"
    {|"expr-|} direct_plan;
  assert_contains "direct plan records stable first expression id"
    {|"id": "expr-|} direct_plan;
  assert_contains "direct plan records hash expression"
    {|persistentHash<[Bytes<10>, Bytes<32>]|} direct_plan;
  assert_contains "direct plan operation records expression object"
    {|"expression": {|} direct_plan;
  assert_contains "direct plan records structured hash node"
    {|"kind": "persistent-hash"|} direct_plan;
  assert_contains "direct plan records hash emitter support"
    {|"emitterKind": "persistent-hash"|} direct_plan;
  assert_contains "direct plan records hash type arguments"
    {|"typeArguments": [ "Bytes<10>", "Bytes<32>" ]|} direct_plan;
  assert_contains "direct plan records hash argument expression ids"
    {|"argumentExpressionIds": [|} direct_plan;
  assert_contains "direct plan records generic child expression ids"
    {|"childExpressionIds": [|} direct_plan;
  assert_contains "direct plan records hash dependencies"
    {|"dependencies": [ "domain_separator", "passing_secret" ]|} direct_plan;
  assert_contains "direct plan records reference node"
    {|"kind": "reference"|} direct_plan;
  assert_contains "direct plan records public input reference"
    {|"name": "passing_secret"|} direct_plan;
  assert_contains "direct plan records public input expression id"
    {|"id": "expr-|} direct_plan;
  assert_contains "direct plan records return operation"
    {|"op": "return"|} direct_plan;
  assert_contains "direct plan records stable return operation id"
    {|"id": "op-0002"|} direct_plan;
  assert_contains "direct plan records return read edge"
    {|"reads": [|} direct_plan;
  assert_contains "direct plan records return value read edge"
    {|"valueReads": [ "derived_key" ]|} direct_plan;
  assert_contains "direct plan records stable return expression id"
    {|"value": {|} direct_plan;
  assert_contains "direct plan records return value"
    {|"compact": "derived_key"|} direct_plan;
  let direct_draft =
    read_file (Filename.concat dir "contract.direct-zkir-draft.json")
  in
  assert_contains "direct draft format"
    {|"format": "cabol-direct-zkir-draft"|} direct_draft;
  assert_contains "direct draft is draft-only"
    {|"draftOnly": true|} direct_draft;
  assert_contains "direct draft links source plan"
    {|"sourcePlan": "contract.direct-zkir-plan.json"|} direct_draft;
  assert_contains "direct draft records eligible circuit"
    {|"eligibleCircuits": [ "commit" ]|} direct_draft;
  assert_contains "direct draft records ready circuit"
    {|"draftReady": true|} direct_draft;
  assert_contains "direct draft records instruction order"
    {|"instructionOrder": [ "instr-0001", "instr-0002" ]|} direct_draft;
  assert_contains "direct draft records assign opcode"
    {|"opcode": "draft.assign-expression"|} direct_draft;
  assert_contains "direct draft records return opcode"
    {|"opcode": "draft.return-expression"|} direct_draft;
  assert_contains "direct draft records source operation id"
    {|"operationId": "op-0001"|} direct_draft;
  assert_contains "direct draft records expression id"
    {|"expressionId": "expr-|} direct_draft;
  assert_contains "direct draft records typed target value"
    {|"targetValue": {|} direct_draft;
  assert_contains "direct draft records typed read"
    {|"compactName": "domain_separator"|} direct_draft;
  assert_contains "direct draft records expression evaluation order"
    {|"expressionEvaluationOrder": [|} direct_draft;
  assert_contains "direct draft records expression ids in evaluation order"
    {|"expr-|} direct_draft;
  assert_contains "direct draft records expression instruction order"
    {|"expressionInstructionOrder": [|} direct_draft;
  assert_contains "direct draft records expression instructions"
    {|"expressionInstructions": [|} direct_draft;
  assert_contains "direct draft records reference expression opcode"
    {|"opcode": "draft.expr.reference"|} direct_draft;
  assert_contains "direct draft records persistent hash expression opcode"
    {|"opcode": "draft.expr.persistent-hash"|} direct_draft;
  assert_contains "direct draft records reference value wire"
    {|"sourceValueWireId": "wire-|} direct_draft;
  assert_contains "direct draft records hash child expression wires"
    {|"childExpressionInputWireIds": [|} direct_draft;
  assert_contains "direct draft records hash value dependency wires"
    {|"valueDependencyWireIds": [|} direct_draft;
  assert_contains "direct draft records hash argument input wires"
    {|"argumentExpressionInputWireIds": [|} direct_draft;
  assert_contains "direct draft records hash expression output wire"
    {|"outputExpressionWireId": "wire-|} direct_draft;
  assert_contains "direct draft records wire table" {|"wireTable": [|}
    direct_draft;
  assert_contains "direct draft records first value wire"
    {|"wireId": "wire-|} direct_draft;
  assert_contains "direct draft records public-input wire source"
    {|"valueName": "passing_secret"|} direct_draft;
  assert_contains "direct draft records expression wire kind"
    {|"sourceKind": "expression"|} direct_draft;
  assert_contains "direct draft records hash expression wire"
    {|"expressionId": "expr-|} direct_draft;
  assert_contains "direct draft records assign expression input wire"
    {|"expressionInputWireIds": [|} direct_draft;
  assert_contains "direct draft records assign source expression wire"
    {|"sourceExpressionInputWireId": "wire-|} direct_draft;
  assert_contains "direct draft records assign target output wire"
    {|"targetValueOutputWireId": "wire-|} direct_draft;
  assert_contains "direct draft records assign value input wires"
    {|"valueInputWireIds": [|} direct_draft;
  assert_contains "direct draft records assign output wire"
    {|"valueOutputWireIds": [|} direct_draft;
  assert_contains "direct draft records aggregate assign inputs"
    {|"inputWireIds": [|} direct_draft;
  assert_contains "direct draft records aggregate assign output"
    {|"outputWireIds": [|} direct_draft;
  assert_contains "direct draft records return expression input wire"
    {|"expressionInputWireIds": [|} direct_draft;
  assert_contains "direct draft records return expression wire"
    {|"returnExpressionInputWireId": "wire-|} direct_draft;
  assert_contains "direct draft records aggregate return inputs"
    {|"inputWireIds": [|} direct_draft;
  assert_contains "direct draft records empty return outputs"
    {|"outputWireIds": []|} direct_draft;
  assert_not_contains "direct draft resolves all wire refs" "wire-unknown:"
    direct_draft;
  let direct_wire_program =
    read_file (Filename.concat dir "contract.direct-zkir-wire-program.json")
  in
  assert_contains "direct wire program format"
    {|"format": "cabol-direct-zkir-wire-program"|} direct_wire_program;
  assert_contains "direct wire program is ready"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains "direct wire program records emitted circuit"
    {|"wireProgramCircuits": [ "commit" ]|} direct_wire_program;
  assert_contains "direct wire program is encoder-ready"
    {|"readyForEncoder": true|} direct_wire_program;
  assert_contains "direct wire program records validation"
    {|"wireValidation": {|} direct_wire_program;
  assert_contains "direct wire program records supported opcodes"
    {|"supportedWireOpcodes": true|} direct_wire_program;
  assert_contains "direct wire program records resolved wires"
    {|"resolvedWireReferences": true|} direct_wire_program;
  assert_contains "direct wire program records no unsupported wire opcodes"
    {|"unsupportedWireOpcodes": []|} direct_wire_program;
  assert_contains "direct wire program records no unknown wires"
    {|"unknownWireReferences": []|} direct_wire_program;
  assert_contains "direct wire program records public input wires"
    {|"publicInputWires": [|} direct_wire_program;
  assert_contains "direct wire program records constant wires"
    {|"constantWires": [|} direct_wire_program;
  assert_contains "direct wire program records return wire ids"
    {|"returnWireIds": [|} direct_wire_program;
  assert_contains "direct wire program records aggregate wire order"
    {|"wireInstructionOrder": [|} direct_wire_program;
  assert_contains "direct wire program records source instruction refs"
    {|"sourceInstructionRef": {|} direct_wire_program;
  assert_contains "direct wire program records hash wire opcode"
    {|"wireOpcode": "wire.expr.persistent-hash"|} direct_wire_program;
  assert_contains "direct wire program records assign wire opcode"
    {|"wireOpcode": "wire.assign"|} direct_wire_program;
  assert_contains "direct wire program records return wire opcode"
    {|"wireOpcode": "wire.return"|} direct_wire_program;
  assert_contains "direct wire program keeps official zkir disabled"
    {|"officialZkir": false|} direct_wire_program;
  assert_contains "direct wire program keeps raw zkir disabled"
    {|"rawZkirEmitted": false|} direct_wire_program;
  assert_not_contains "direct wire program resolves all wire refs"
    "wire-unknown:" direct_wire_program;
  let direct_encoder_input =
    read_file (Filename.concat dir "contract.direct-zkir-encoder-input.json")
  in
  assert_contains "direct encoder input format"
    {|"format": "cabol-direct-zkir-encoder-input"|} direct_encoder_input;
  assert_contains "direct encoder input is ready"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "direct encoder input records emitted circuit"
    {|"encoderInputCircuits": [ "commit" ]|} direct_encoder_input;
  assert_contains "direct encoder input is encoder-ready"
    {|"readyForEncoder": true|} direct_encoder_input;
  assert_contains "direct encoder input is raw-encoder-ready"
    {|"readyForRawEncoder": true|} direct_encoder_input;
  assert_contains "direct encoder input records validation"
    {|"encoderInputValidation": {|} direct_encoder_input;
  assert_contains "direct encoder input validates known wires"
    {|"knownWireReferences": true|} direct_encoder_input;
  assert_contains "direct encoder input validates supported opcodes"
    {|"supportedWireOpcodes": true|} direct_encoder_input;
  assert_contains "direct encoder input validates payload metadata"
    {|"payloadsComplete": true|} direct_encoder_input;
  assert_contains "direct encoder input records no unknown wires"
    {|"unknownWireReferences": []|} direct_encoder_input;
  assert_contains "direct encoder input records no unsupported opcodes"
    {|"unsupportedWireOpcodes": []|} direct_encoder_input;
  assert_contains "direct encoder input records no missing payload fields"
    {|"missingPayloadFields": []|} direct_encoder_input;
  assert_contains "direct encoder input links source wire program"
    {|"sourceWireProgram": "contract.direct-zkir-wire-program.json"|}
    direct_encoder_input;
  assert_contains "direct encoder input records public input wire ids"
    {|"publicInputWireIds": [|} direct_encoder_input;
  assert_contains "direct encoder input records public input wire rows"
    {|"publicInputWires": [|} direct_encoder_input;
  assert_contains "direct encoder input public input row keeps value name"
    {|"valueName": "passing_secret"|} direct_encoder_input;
  assert_contains "direct encoder input records constant wire ids"
    {|"constantWireIds": [|} direct_encoder_input;
  assert_contains "direct encoder input records return wire ids"
    {|"returnWireIds": [|} direct_encoder_input;
  assert_contains "direct encoder input records return wire rows"
    {|"returnWires": [|} direct_encoder_input;
  assert_contains "direct encoder input records normalized instructions"
    {|"instructions": [|} direct_encoder_input;
  assert_contains "direct encoder input records hash opcode"
    {|"wireOpcode": "wire.expr.persistent-hash"|} direct_encoder_input;
  assert_contains "direct encoder input records assign opcode"
    {|"wireOpcode": "wire.assign"|} direct_encoder_input;
  assert_contains "direct encoder input records return opcode"
    {|"wireOpcode": "wire.return"|} direct_encoder_input;
  assert_contains "direct encoder input records encoder payloads"
    {|"encoderPayload": {|} direct_encoder_input;
  assert_contains "direct encoder input records hash type arguments"
    {|"typeArguments": [ "Bytes<10>", "Bytes<32>" ]|}
    direct_encoder_input;
  assert_contains "direct encoder input records hash argument wires"
    {|"argumentExpressionInputWireIds": [|} direct_encoder_input;
  assert_contains "direct encoder input records reference source wire"
    {|"sourceValueWireId": "wire-|} direct_encoder_input;
  assert_contains "direct encoder input records assign target"
    {|"target": "derived_key"|} direct_encoder_input;
  assert_contains "direct encoder input records assign target type"
    {|"targetType": "Bytes<32>"|} direct_encoder_input;
  assert_contains "direct encoder input records assign source wire"
    {|"sourceExpressionInputWireId": "wire-|} direct_encoder_input;
  assert_contains "direct encoder input records assign target output wire"
    {|"targetValueOutputWireId": "wire-|} direct_encoder_input;
  assert_contains "direct encoder input records return type"
    {|"returnType": "Bytes<32>"|} direct_encoder_input;
  assert_contains "direct encoder input records return expression wire"
    {|"returnExpressionInputWireId": "wire-|} direct_encoder_input;
  assert_contains "direct encoder input records source instruction refs"
    {|"sourceInstructionRef": {|} direct_encoder_input;
  assert_contains "direct encoder input refs source wire program"
    {|"sourceArtifact": "contract.direct-zkir-wire-program.json"|}
    direct_encoder_input;
  assert_contains "direct encoder input refs source instruction digest"
    {|"sourceInstructionDigest": "|} direct_encoder_input;
  assert_contains "direct encoder input refs source instruction digest algorithm"
    {|"sourceInstructionDigestAlgorithm": "md5"|}
    direct_encoder_input;
  assert_not_contains "direct encoder input strips source instruction bodies"
    {|"sourceInstruction":|} direct_encoder_input;
  let direct_raw_preview =
    read_file (Filename.concat dir "contract.direct-zkir-raw-preview.json")
  in
  assert_contains "direct raw preview format"
    {|"format": "cabol-direct-zkir-raw-preview"|} direct_raw_preview;
  assert_contains "direct raw preview is ready"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "direct raw preview records emitted circuit"
    {|"rawPreviewCircuits": [ "commit" ]|} direct_raw_preview;
  assert_contains "direct raw preview emits text"
    {|"rawPreviewEmitted": true|} direct_raw_preview;
  assert_contains "direct raw preview records sidecar path"
    {|"rawPreviewPath": "direct-zkir/raw-preview/commit.zkir.preview"|}
    direct_raw_preview;
  assert_contains "direct raw preview records map sidecar path"
    {|"rawPreviewMapPath": "direct-zkir/raw-preview/commit.zkir.preview.map.json"|}
    direct_raw_preview;
  assert_contains "direct raw preview records program sidecar path"
    {|"rawPreviewProgramPath": "direct-zkir/raw-preview/commit.zkir.preview.program.json"|}
    direct_raw_preview;
  assert_contains "direct raw preview lists sidecar file"
    {|"rawPreviewFiles": [ "direct-zkir/raw-preview/commit.zkir.preview" ]|}
    direct_raw_preview;
  assert_contains "direct raw preview lists map sidecar file"
    {|"rawPreviewMapFiles": [|} direct_raw_preview;
  assert_contains "direct raw preview lists map sidecar path"
    {|"direct-zkir/raw-preview/commit.zkir.preview.map.json"|}
    direct_raw_preview;
  assert_contains "direct raw preview lists program sidecar file"
    {|"rawPreviewProgramFiles": [|} direct_raw_preview;
  assert_contains "direct raw preview lists program sidecar path"
    {|"direct-zkir/raw-preview/commit.zkir.preview.program.json"|}
    direct_raw_preview;
  assert_contains "direct raw preview validation is present"
    {|"rawPreviewValidation": {|} direct_raw_preview;
  assert_contains "direct raw preview is comparison-ready"
    {|"readyForComparison": true|} direct_raw_preview;
  assert_contains "direct raw preview validates program completeness"
    {|"rawPreviewProgramComplete": true|} direct_raw_preview;
  assert_contains "direct raw preview records one preview circuit"
    {|"rawPreviewCircuitCount": 1|} direct_raw_preview;
  assert_contains "direct raw preview records structured program count"
    {|"rawPreviewProgramInstructionCount": 6|} direct_raw_preview;
  assert_contains "direct raw preview records structured program"
    {|"rawPreviewProgram": [|} direct_raw_preview;
  assert_contains "direct raw preview program records hash preview opcode"
    {|"previewOpcode": "expr.persistent-hash"|} direct_raw_preview;
  assert_contains "direct raw preview program records assign preview opcode"
    {|"previewOpcode": "assign"|} direct_raw_preview;
  assert_contains "direct raw preview program records return preview opcode"
    {|"previewOpcode": "return"|} direct_raw_preview;
  assert_contains "direct raw preview program carries encoder payload"
    {|"encoderPayload": {|} direct_raw_preview;
  assert_contains "direct raw preview program carries payload digest"
    {|"encoderPayloadDigest": "|} direct_raw_preview;
  assert_contains "direct raw preview program carries digest algorithm"
    {|"encoderPayloadDigestAlgorithm": "md5"|} direct_raw_preview;
  assert_contains "direct raw preview program validation is present"
    {|"rawPreviewProgramValidation": {|} direct_raw_preview;
  assert_contains "direct raw preview program rows are complete"
    {|"programRowsComplete": true|} direct_raw_preview;
  assert_contains "direct raw preview program rows are line-aligned"
    {|"programLineNumbersAligned": true|} direct_raw_preview;
  assert_contains "direct raw preview program rows have payloads"
    {|"programRowsHaveEncoderPayloads": true|} direct_raw_preview;
  assert_contains "direct raw preview program rows have summaries"
    {|"programRowsHavePayloadSummaries": true|} direct_raw_preview;
  assert_contains "direct raw preview program records no missing fields"
    {|"missingProgramFields": []|} direct_raw_preview;
  assert_contains "direct raw preview records non-empty text"
    {|"rawPreviewNonEmpty": true|} direct_raw_preview;
  assert_contains "direct raw preview records byte length"
    {|"rawPreviewByteLength":|} direct_raw_preview;
  assert_contains "direct raw preview records digest"
    {|"rawPreviewDigest": "|} direct_raw_preview;
  assert_contains "direct raw preview records digest algorithm"
    {|"digestAlgorithm": "md5"|} direct_raw_preview;
  assert_contains "direct raw preview carries public input wire rows"
    {|"publicInputWires": [|} direct_raw_preview;
  assert_contains "direct raw preview carries return wire rows"
    {|"returnWires": [|} direct_raw_preview;
  assert_contains "direct raw preview links encoder input"
    {|"sourceEncoderInput": "contract.direct-zkir-encoder-input.json"|}
    direct_raw_preview;
  assert_contains "direct raw preview does not claim official zkir"
    {|"officialZkir": false|} direct_raw_preview;
  assert_contains "direct raw preview does not emit raw zkir"
    {|"rawZkirEmitted": false|} direct_raw_preview;
  assert_contains "direct raw preview carries preview text"
    {|"rawPreviewText": "; cabol-direct-zkir-raw-preview v1|}
    direct_raw_preview;
  assert_contains "direct raw preview names circuit"
    {|circuit commit returns Bytes<32> {|} direct_raw_preview;
  assert_contains "direct raw preview records public input wire"
    {|kind=value role=public-input type=Bytes<32> source=passing_secret|}
    direct_raw_preview;
  assert_contains "direct raw preview records hash opcode"
    {|wire.expr.persistent-hash|} direct_raw_preview;
  assert_contains "direct raw preview records hash payload summary"
    {|persistent-hash<Bytes<10>, Bytes<32>>(wire-|}
    direct_raw_preview;
  assert_contains "direct raw preview records assign payload summary"
    {|assign derived_key:Bytes<32> = expr-|}
    direct_raw_preview;
  assert_contains "direct raw preview records return payload summary"
    {|return Bytes<32> expr-|}
    direct_raw_preview;
  assert_contains "direct raw preview records assign opcode"
    {|wire.assign|} direct_raw_preview;
  assert_contains "direct raw preview records return opcode"
    {|wire.return|} direct_raw_preview;
  let raw_preview_sidecar =
    Filename.concat dir "direct-zkir/raw-preview/commit.zkir.preview"
  in
  assert_bool "direct raw preview sidecar exists"
    (Sys.file_exists raw_preview_sidecar);
  let raw_preview_sidecar_text = read_file raw_preview_sidecar in
  assert_contains "direct raw preview sidecar has header"
    "; cabol-direct-zkir-raw-preview v1" raw_preview_sidecar_text;
  assert_contains "direct raw preview sidecar names circuit"
    "circuit commit returns Bytes<32> {" raw_preview_sidecar_text;
  assert_contains "direct raw preview sidecar records hash payload summary"
    "persistent-hash<Bytes<10>, Bytes<32>>(wire-"
    raw_preview_sidecar_text;
  assert_contains "direct raw preview sidecar records assign payload summary"
    "assign derived_key:Bytes<32> = expr-"
    raw_preview_sidecar_text;
  assert_contains "direct raw preview sidecar records return payload summary"
    "return Bytes<32> expr-"
    raw_preview_sidecar_text;
  assert_contains_content_digest "manifest records raw preview sidecar digest"
    raw_preview_sidecar_text manifest;
  assert_contains_expected_content_digest
    "manifest records raw preview sidecar expected digest"
    raw_preview_sidecar_text manifest;
  let raw_preview_map_sidecar =
    Filename.concat dir "direct-zkir/raw-preview/commit.zkir.preview.map.json"
  in
  assert_bool "direct raw preview map sidecar exists"
    (Sys.file_exists raw_preview_map_sidecar);
  let raw_preview_map_text = read_file raw_preview_map_sidecar in
  assert_contains "direct raw preview map has format"
    {|"format": "cabol-direct-zkir-raw-preview-map"|} raw_preview_map_text;
  assert_contains "direct raw preview map names preview path"
    {|"rawPreviewPath": "direct-zkir/raw-preview/commit.zkir.preview"|}
    raw_preview_map_text;
  assert_contains "direct raw preview map names map path"
    {|"rawPreviewMapPath": "direct-zkir/raw-preview/commit.zkir.preview.map.json"|}
    raw_preview_map_text;
  assert_contains "direct raw preview map records mappings"
    {|"lineMappings": [|} raw_preview_map_text;
  assert_contains "direct raw preview map records wire mappings"
    {|"kind": "wire"|} raw_preview_map_text;
  assert_contains "direct raw preview map records instruction mappings"
    {|"kind": "instruction"|} raw_preview_map_text;
  assert_contains "direct raw preview map carries source instruction ref"
    {|"sourceInstructionRef": {|} raw_preview_map_text;
  assert_contains "direct raw preview map records payload summaries"
    {|"payloadSummary": "persistent-hash<Bytes<10>, Bytes<32>>(wire-|}
    raw_preview_map_text;
  assert_contains "direct raw preview map records payload digest"
    {|"encoderPayloadDigest": "|} raw_preview_map_text;
  assert_contains "direct raw preview map records digest algorithm"
    {|"encoderPayloadDigestAlgorithm": "md5"|} raw_preview_map_text;
  assert_contains_content_digest "manifest records raw preview map digest"
    raw_preview_map_text manifest;
  assert_contains_expected_content_digest
    "manifest records raw preview map expected digest" raw_preview_map_text
    manifest;
  let raw_preview_program_sidecar =
    Filename.concat dir
      "direct-zkir/raw-preview/commit.zkir.preview.program.json"
  in
  assert_bool "direct raw preview program sidecar exists"
    (Sys.file_exists raw_preview_program_sidecar);
  let raw_preview_program_text = read_file raw_preview_program_sidecar in
  assert_contains "direct raw preview program has format"
    {|"format": "cabol-direct-zkir-raw-preview-program"|}
    raw_preview_program_text;
  assert_contains "direct raw preview program records structured program"
    {|"rawPreviewProgram": [|} raw_preview_program_text;
  assert_contains "direct raw preview program records hash preview opcode"
    {|"previewOpcode": "expr.persistent-hash"|} raw_preview_program_text;
  assert_contains "direct raw preview program carries encoder payload"
    {|"encoderPayload": {|} raw_preview_program_text;
  assert_contains "direct raw preview program carries source instruction ref"
    {|"sourceInstructionRef": {|} raw_preview_program_text;
  assert_contains "direct raw preview program carries payload digest"
    {|"encoderPayloadDigest": "|} raw_preview_program_text;
  assert_contains "direct raw preview program sidecar validates rows"
    {|"rawPreviewProgramValidation": {|} raw_preview_program_text;
  assert_contains "direct raw preview program sidecar rows complete"
    {|"programRowsComplete": true|} raw_preview_program_text;
  assert_contains "direct raw preview program sidecar line aligned"
    {|"programLineNumbersAligned": true|} raw_preview_program_text;
  assert_contains_content_digest "manifest records raw preview program digest"
    raw_preview_program_text manifest;
  assert_contains_expected_content_digest
    "manifest records raw preview program expected digest"
    raw_preview_program_text manifest;
  let direct_raw_encoder =
    read_file (Filename.concat dir "contract.direct-zkir-raw-encoder.json")
  in
  assert_contains "direct raw encoder format"
    {|"format": "cabol-direct-zkir-raw-encoder"|} direct_raw_encoder;
  assert_contains "direct raw encoder is ready"
    {|"status": "raw-encoder-ready"|} direct_raw_encoder;
  assert_contains "direct raw encoder emits program"
    {|"rawEncoderEmitted": true|} direct_raw_encoder;
  assert_contains "direct raw encoder records emitted circuit"
    {|"rawEncoderCircuits": [ "commit" ]|} direct_raw_encoder;
  assert_contains "direct raw encoder records sidecar path"
    {|"rawEncoderPath": "direct-zkir/raw-encoder/commit.zkir.encoder.json"|}
    direct_raw_encoder;
  assert_contains "direct raw encoder lists sidecar file"
    {|"rawEncoderFiles": [ "direct-zkir/raw-encoder/commit.zkir.encoder.json" ]|}
    direct_raw_encoder;
  assert_contains "direct raw encoder validation is present"
    {|"rawEncoderValidation": {|} direct_raw_encoder;
  assert_contains "direct raw encoder is ready for raw encoding"
    {|"readyForRawEncoding": true|} direct_raw_encoder;
  assert_contains "direct raw encoder validates source preview"
    {|"inputRawPreviewReady": true|} direct_raw_encoder;
  assert_contains "direct raw encoder validates source program completeness"
    {|"rawPreviewProgramComplete": true|} direct_raw_encoder;
  assert_contains "direct raw encoder rows are complete"
    {|"rawEncoderRowsComplete": true|} direct_raw_encoder;
  assert_contains "direct raw encoder payloads are complete"
    {|"rawEncoderPayloadsComplete": true|} direct_raw_encoder;
  assert_contains "direct raw encoder supports opcodes"
    {|"supportedEncoderOpcodes": true|} direct_raw_encoder;
  assert_contains "direct raw encoder records no missing fields"
    {|"missingEncoderFields": []|} direct_raw_encoder;
  assert_contains "direct raw encoder records no missing payload fields"
    {|"missingEncoderPayloadFields": []|} direct_raw_encoder;
  assert_contains "direct raw encoder records no unsupported opcodes"
    {|"unsupportedEncoderOpcodes": []|} direct_raw_encoder;
  assert_contains "direct raw encoder records structured program"
    {|"rawEncoderProgram": [|} direct_raw_encoder;
  assert_contains "direct raw encoder carries public input wires"
    {|"publicInputWireIds": [|} direct_raw_encoder;
  assert_contains "direct raw encoder carries public input wire rows"
    {|"publicInputWires": [|} direct_raw_encoder;
  assert_contains "direct raw encoder carries return wires"
    {|"returnWireIds": [|} direct_raw_encoder;
  assert_contains "direct raw encoder carries return wire rows"
    {|"returnWires": [|} direct_raw_encoder;
  assert_contains "direct raw encoder records hash encoder opcode"
    {|"encoderOpcode": "encode.expr.persistent-hash"|}
    direct_raw_encoder;
  assert_contains "direct raw encoder records assign encoder opcode"
    {|"encoderOpcode": "encode.assign"|} direct_raw_encoder;
  assert_contains "direct raw encoder records return encoder opcode"
    {|"encoderOpcode": "encode.return"|} direct_raw_encoder;
  assert_contains "direct raw encoder carries encoder payload"
    {|"encoderPayload": {|} direct_raw_encoder;
  assert_contains "direct raw encoder carries assign source wire"
    {|"sourceExpressionInputWireId": "wire-|} direct_raw_encoder;
  assert_contains "direct raw encoder carries assign target output wire"
    {|"targetValueOutputWireId": "wire-|} direct_raw_encoder;
  assert_contains "direct raw encoder carries return expression wire"
    {|"returnExpressionInputWireId": "wire-|} direct_raw_encoder;
  assert_contains "direct raw encoder carries payload digest"
    {|"encoderPayloadDigest": "|} direct_raw_encoder;
  assert_contains "direct raw encoder carries digest algorithm"
    {|"encoderPayloadDigestAlgorithm": "md5"|} direct_raw_encoder;
  assert_contains "direct raw encoder does not claim official zkir"
    {|"officialZkir": false|} direct_raw_encoder;
  assert_contains "direct raw encoder does not emit raw zkir"
    {|"rawZkirEmitted": false|} direct_raw_encoder;
  let raw_encoder_sidecar =
    Filename.concat dir "direct-zkir/raw-encoder/commit.zkir.encoder.json"
  in
  assert_bool "direct raw encoder sidecar exists"
    (Sys.file_exists raw_encoder_sidecar);
  let raw_encoder_sidecar_text = read_file raw_encoder_sidecar in
  assert_contains "direct raw encoder sidecar has format"
    {|"format": "cabol-direct-zkir-raw-encoder-program"|}
    raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar records structured program"
    {|"rawEncoderProgram": [|} raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar carries public input wires"
    {|"publicInputWireIds": [|} raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar carries public input wire rows"
    {|"publicInputWires": [|} raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar carries return wires"
    {|"returnWireIds": [|} raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar carries return wire rows"
    {|"returnWires": [|} raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar records hash encoder opcode"
    {|"encoderOpcode": "encode.expr.persistent-hash"|}
    raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar carries source instruction ref"
    {|"sourceInstructionRef": {|} raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar carries assign source wire"
    {|"sourceExpressionInputWireId": "wire-|} raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar carries assign target output wire"
    {|"targetValueOutputWireId": "wire-|} raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar carries return expression wire"
    {|"returnExpressionInputWireId": "wire-|} raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar validates rows"
    {|"rawEncoderRowsComplete": true|} raw_encoder_sidecar_text;
  assert_contains "direct raw encoder sidecar validates payloads"
    {|"rawEncoderPayloadsComplete": true|} raw_encoder_sidecar_text;
  assert_contains_content_digest "manifest records raw encoder digest"
    direct_raw_encoder manifest;
  assert_contains_content_digest "manifest records raw encoder sidecar digest"
    raw_encoder_sidecar_text manifest;
  assert_contains_expected_content_digest
    "manifest records raw encoder sidecar expected digest"
    raw_encoder_sidecar_text manifest;
  let direct_raw_text =
    read_file (Filename.concat dir "contract.direct-zkir-raw-text.json")
  in
  assert_contains "direct raw text candidate format"
    {|"format": "cabol-direct-zkir-raw-text-candidate"|} direct_raw_text;
  assert_contains "direct raw text candidate is ready"
    {|"status": "raw-text-candidate-ready"|} direct_raw_text;
  assert_contains "direct raw text candidate emits sidecar"
    {|"rawTextCandidateEmitted": true|} direct_raw_text;
  assert_contains "direct raw text candidate records emitted circuit"
    {|"rawTextCandidateCircuits": [ "commit" ]|} direct_raw_text;
  assert_contains "direct raw text candidate records sidecar path"
    {|"rawTextCandidatePath": "direct-zkir/raw-text/commit.zkir.candidate"|}
    direct_raw_text;
  assert_contains "direct raw text candidate records map sidecar path"
    {|"rawTextCandidateMapPath": "direct-zkir/raw-text/commit.zkir.candidate.map.json"|}
    direct_raw_text;
  assert_contains "direct raw text candidate lists sidecar file"
    {|"rawTextCandidateFiles": [ "direct-zkir/raw-text/commit.zkir.candidate" ]|}
    direct_raw_text;
  assert_contains "direct raw text candidate lists map sidecar file"
    {|"rawTextCandidateMapFiles": [|}
    direct_raw_text;
  assert_contains "direct raw text candidate lists map sidecar path"
    {|"direct-zkir/raw-text/commit.zkir.candidate.map.json"|}
    direct_raw_text;
  assert_contains "direct raw text candidate validation is present"
    {|"rawTextCandidateValidation": {|} direct_raw_text;
  assert_contains "direct raw text candidate is ready for text"
    {|"readyForRawTextCandidate": true|} direct_raw_text;
  assert_contains "direct raw text candidate validates encoder input"
    {|"inputRawEncoderReady": true|} direct_raw_text;
  assert_contains "direct raw text candidate validates encoder rows"
    {|"rawEncoderRowsComplete": true|} direct_raw_text;
  assert_contains "direct raw text candidate validates encoder payloads"
    {|"rawEncoderPayloadsComplete": true|} direct_raw_text;
  assert_contains "direct raw text candidate rows are complete"
    {|"rawTextCandidateRowsComplete": true|} direct_raw_text;
  assert_contains "direct raw text candidate supports text opcodes"
    {|"supportedTextOpcodes": true|} direct_raw_text;
  assert_contains "direct raw text candidate records no missing encoder payload fields"
    {|"missingEncoderPayloadFields": []|} direct_raw_text;
  assert_contains "direct raw text candidate records no missing fields"
    {|"missingTextCandidateFields": []|} direct_raw_text;
  assert_contains "direct raw text candidate records no unsupported opcodes"
    {|"unsupportedTextOpcodes": []|} direct_raw_text;
  assert_contains "direct raw text candidate records non-empty text"
    {|"rawTextCandidateNonEmpty": true|} direct_raw_text;
  assert_contains "direct raw text candidate records digest"
    {|"rawTextCandidateDigest": "|} direct_raw_text;
  assert_contains "direct raw text candidate records digest algorithm"
    {|"digestAlgorithm": "md5"|} direct_raw_text;
  assert_contains "direct raw text candidate does not claim official zkir"
    {|"officialZkir": false|} direct_raw_text;
  assert_contains "direct raw text candidate does not emit raw zkir"
    {|"rawZkirEmitted": false|} direct_raw_text;
  assert_contains "direct raw text candidate carries public input wires"
    {|"publicInputWireIds": [|} direct_raw_text;
  assert_contains "direct raw text candidate carries public input wire rows"
    {|"publicInputWires": [|} direct_raw_text;
  assert_contains "direct raw text candidate carries return wires"
    {|"returnWireIds": [|} direct_raw_text;
  assert_contains "direct raw text candidate carries return wire rows"
    {|"returnWires": [|} direct_raw_text;
  assert_contains "direct raw text candidate carries text"
    {|"rawTextCandidateText": "; cabol-direct-zkir-raw-text-candidate v1|}
    direct_raw_text;
  assert_contains "direct raw text candidate text records hash opcode"
    {|encode.expr.persistent-hash|} direct_raw_text;
  assert_contains "direct raw text candidate text records assign opcode"
    {|encode.assign|} direct_raw_text;
  assert_contains "direct raw text candidate text records return opcode"
    {|encode.return|} direct_raw_text;
  let raw_text_sidecar =
    Filename.concat dir "direct-zkir/raw-text/commit.zkir.candidate"
  in
  assert_bool "direct raw text candidate sidecar exists"
    (Sys.file_exists raw_text_sidecar);
  let raw_text_sidecar_text = read_file raw_text_sidecar in
  assert_contains "direct raw text candidate sidecar has header"
    "; cabol-direct-zkir-raw-text-candidate v1" raw_text_sidecar_text;
  assert_contains "direct raw text candidate sidecar marks experimental"
    "; experimental=true" raw_text_sidecar_text;
  assert_contains "direct raw text candidate sidecar marks non-official"
    "; official-zkir=false" raw_text_sidecar_text;
  assert_contains "direct raw text candidate sidecar names source encoder"
    "; source-raw-encoder=contract.direct-zkir-raw-encoder.json"
    raw_text_sidecar_text;
  assert_contains "direct raw text candidate sidecar names circuit"
    "circuit commit returns Bytes<32> {" raw_text_sidecar_text;
  assert_contains "direct raw text candidate sidecar records hash opcode"
    "encode.expr.persistent-hash" raw_text_sidecar_text;
  assert_contains "direct raw text candidate sidecar records assign opcode"
    "encode.assign" raw_text_sidecar_text;
  assert_contains "direct raw text candidate sidecar records return opcode"
    "encode.return" raw_text_sidecar_text;
  assert_contains "direct raw text candidate sidecar records hash payload"
    "persistent-hash<Bytes<10>, Bytes<32>>(wire-"
    raw_text_sidecar_text;
  assert_contains "direct raw text candidate sidecar records assign source wire"
    "assign derived_key:Bytes<32> = expr-"
    raw_text_sidecar_text;
  assert_contains "direct raw text candidate sidecar records return expression wire"
    "return Bytes<32> expr-"
    raw_text_sidecar_text;
  assert_contains "direct raw text candidate sidecar records payload digest"
    "payload-digest=" raw_text_sidecar_text;
  assert_contains_content_digest "manifest records raw text candidate digest"
    direct_raw_text manifest;
  assert_contains_content_digest
    "manifest records raw text candidate sidecar digest"
    raw_text_sidecar_text manifest;
  assert_contains_expected_content_digest
    "manifest records raw text candidate sidecar expected digest"
    raw_text_sidecar_text manifest;
  let raw_text_map_sidecar =
    Filename.concat dir "direct-zkir/raw-text/commit.zkir.candidate.map.json"
  in
  assert_bool "direct raw text candidate map sidecar exists"
    (Sys.file_exists raw_text_map_sidecar);
  let raw_text_map_sidecar_text = read_file raw_text_map_sidecar in
  assert_contains "direct raw text candidate map has format"
    {|"format": "cabol-direct-zkir-raw-text-candidate-map"|}
    raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map names candidate path"
    {|"rawTextCandidatePath": "direct-zkir/raw-text/commit.zkir.candidate"|}
    raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map names map path"
    {|"rawTextCandidateMapPath": "direct-zkir/raw-text/commit.zkir.candidate.map.json"|}
    raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map carries public input wires"
    {|"publicInputWireIds": [|} raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map carries public input wire rows"
    {|"publicInputWires": [|} raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map carries return wires"
    {|"returnWireIds": [|} raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map carries return wire rows"
    {|"returnWires": [|} raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map records mappings"
    {|"lineMappings": [|} raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map carries source instruction ref"
    {|"sourceInstructionRef": {|} raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map records instruction mappings"
    {|"kind": "instruction"|} raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map records source preview lines"
    {|"sourcePreviewLine": |} raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map records payload summaries"
    {|"payloadSummary": "persistent-hash<Bytes<10>, Bytes<32>>(wire-|}
    raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map records payload digest"
    {|"encoderPayloadDigest": "|} raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map records digest algorithm"
    {|"encoderPayloadDigestAlgorithm": "md5"|} raw_text_map_sidecar_text;
  assert_contains "direct raw text candidate map records encoder payload"
    {|"encoderPayload": {|} raw_text_map_sidecar_text;
  assert_contains_content_digest
    "manifest records raw text candidate map sidecar digest"
    raw_text_map_sidecar_text manifest;
  assert_contains_expected_content_digest
    "manifest records raw text candidate map sidecar expected digest"
    raw_text_map_sidecar_text manifest;
  let direct_raw_artifact =
    read_file (Filename.concat dir "contract.direct-zkir-raw-artifact.json")
  in
  assert_contains "direct raw artifact format"
    {|"format": "cabol-direct-zkir-raw-artifact"|} direct_raw_artifact;
  assert_contains "direct raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "direct raw artifact emits sidecar"
    {|"directRawArtifactEmitted": true|} direct_raw_artifact;
  assert_contains "direct raw artifact validation aggregates payload expected count"
    {|"directRawArtifactPayloadDigestExpectedCount": 6|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation aggregates payload count"
    {|"directRawArtifactPayloadDigestCount": 6|} direct_raw_artifact;
  assert_contains "direct raw artifact validation counts complete circuits"
    {|"directRawArtifactPayloadDigestCompleteCircuitCount": 1|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation aggregates payload completeness"
    {|"directRawArtifactPayloadDigestsComplete": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation counts payload body matches"
    {|"directRawArtifactPayloadDigestPayloadMatchCircuitCount": 1|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation aggregates payload body matches"
    {|"directRawArtifactPayloadDigestsMatchPayloads": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation counts raw encoder payload matches"
    {|"directRawArtifactPayloadDigestRawEncoderMatchCircuitCount": 1|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation aggregates raw encoder payload matches"
    {|"directRawArtifactPayloadDigestsMatchRawEncoder": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation counts boundary metadata"
    {|"directRawArtifactBoundaryMetadataCompleteCircuitCount": 1|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation aggregates boundary metadata"
    {|"directRawArtifactBoundaryMetadataPresent": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation counts source refs"
    {|"directRawArtifactSourceInstructionRefCount": 6|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation counts wire source refs"
    {|"directRawArtifactWireProgramSourceInstructionRefCount": 6|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation counts complete source refs"
    {|"directRawArtifactSourceInstructionRefCompleteCircuitCount": 1|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation counts complete wire source refs"
    {|"directRawArtifactWireProgramSourceInstructionRefCompleteCircuitCount": 1|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation aggregates source ref completeness"
    {|"directRawArtifactSourceInstructionRefsComplete": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation counts source ref wire matches"
    {|"directRawArtifactSourceInstructionRefWireMatchCircuitCount": 1|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validation aggregates source ref wire matches"
    {|"directRawArtifactSourceInstructionRefsMatchWireProgram": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records emitted circuit"
    {|"directRawArtifactCircuits": [ "commit" ]|} direct_raw_artifact;
  assert_contains "direct raw artifact records sidecar path"
    {|"directRawArtifactPath": "direct-zkir/raw-artifact/commit.zkir.experimental"|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records map sidecar path"
    {|"directRawArtifactMapPath": "direct-zkir/raw-artifact/commit.zkir.experimental.map.json"|}
    direct_raw_artifact;
  assert_contains "direct raw artifact lists sidecar files"
    {|"directRawArtifactFiles": [|} direct_raw_artifact;
  assert_contains "direct raw artifact lists sidecar path"
    {|"direct-zkir/raw-artifact/commit.zkir.experimental"|} direct_raw_artifact;
  assert_contains "direct raw artifact lists map sidecar file"
    {|"directRawArtifactMapFiles": [|} direct_raw_artifact;
  assert_contains "direct raw artifact validates source candidate"
    {|"inputRawTextCandidateReady": true|} direct_raw_artifact;
  assert_contains "direct raw artifact validates candidate digest"
    {|"directRawArtifactMatchesCandidateDigest": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validates source candidate map"
    {|"sourceRawTextCandidateMapPresent": true|} direct_raw_artifact;
  assert_contains "direct raw artifact validates boundary metadata"
    {|"directRawArtifactBoundaryMetadataPresent": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact links boundary source"
    {|"sourceBoundary": "contract.direct-zkir-boundary.json"|}
    direct_raw_artifact;
  assert_contains "direct raw artifact carries proof surface"
    {|"proofSurface": "pure-runtime"|} direct_raw_artifact;
  assert_contains "direct raw artifact carries proof artifact policy"
    {|"proofArtifactPolicy": "runtime-only-pure"|} direct_raw_artifact;
  assert_contains "direct raw artifact carries public input wires"
    {|"publicInputWireIds": [|} direct_raw_artifact;
  assert_contains "direct raw artifact carries public input wire rows"
    {|"publicInputWires": [|} direct_raw_artifact;
  assert_contains "direct raw artifact carries return wires"
    {|"returnWireIds": [|} direct_raw_artifact;
  assert_contains "direct raw artifact carries return wire rows"
    {|"returnWires": [|} direct_raw_artifact;
  assert_contains "direct raw artifact carries public input boundaries"
    {|"publicInputBoundaries": [|} direct_raw_artifact;
  assert_contains "direct raw artifact public boundary keeps role"
    {|"role": "public-argument"|} direct_raw_artifact;
  assert_contains "direct raw artifact public boundary keeps compact name"
    {|"compactName": "passing_secret"|} direct_raw_artifact;
  assert_contains "direct raw artifact public boundary keeps type"
    {|"compactType": "Bytes<32>"|} direct_raw_artifact;
  assert_contains "direct raw artifact public boundary keeps exact length"
    {|"exactByteLength": 32|} direct_raw_artifact;
  assert_contains "direct raw artifact carries return boundary"
    {|"returnBoundary": {|} direct_raw_artifact;
  assert_contains "direct raw artifact return boundary keeps type"
    {|"returnType": "Bytes<32>"|} direct_raw_artifact;
  assert_contains "direct raw artifact return boundary keeps exact length"
    {|"returnExactByteLength": 32|} direct_raw_artifact;
  assert_contains "direct raw artifact carries local proof inputs"
    {|"localProofInputs": {|} direct_raw_artifact;
  assert_contains "direct raw artifact local proof inputs keep entry arguments"
    {|"entryArguments": [|} direct_raw_artifact;
  assert_contains "direct raw artifact local proof inputs keep adapter phase"
    {|"failurePhase": "input-adapter"|} direct_raw_artifact;
  assert_contains "direct raw artifact carries local proof outputs"
    {|"localProofOutputs": {|} direct_raw_artifact;
  assert_contains "direct raw artifact local proof outputs keep return value"
    {|"outputKind": "return-value"|} direct_raw_artifact;
  assert_contains "direct raw artifact carries assign source wire"
    {|"sourceExpressionInputWireId": "wire-|} direct_raw_artifact;
  assert_contains "direct raw artifact carries assign target output wire"
    {|"targetValueOutputWireId": "wire-|} direct_raw_artifact;
  assert_contains "direct raw artifact carries return expression wire"
    {|"returnExpressionInputWireId": "wire-|} direct_raw_artifact;
  assert_contains "direct raw artifact validates source line mappings"
    {|"sourceRawTextCandidateLineMappingsPresent": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validates complete line mappings"
    {|"sourceRawTextCandidateLineMappingsCoverArtifact": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validates mapping fields"
    {|"sourceRawTextCandidateLineMappingFieldsComplete": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validates mapping kinds"
    {|"sourceRawTextCandidateLineMappingKindsComplete": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validates instruction mappings"
    {|"sourceRawTextCandidateInstructionMappingsComplete": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validates source instruction refs"
    {|"sourceRawTextCandidateSourceInstructionRefsComplete": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact requires wire source refs"
    {|"wireProgramSourceInstructionRefsRequired": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact validates wire source refs"
    {|"wireProgramSourceInstructionRefsComplete": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact counts source refs"
    {|"sourceRawTextCandidateSourceInstructionRefCount": 6|}
    direct_raw_artifact;
  assert_contains "direct raw artifact counts wire source refs"
    {|"wireProgramSourceInstructionRefCount": 6|}
    direct_raw_artifact;
  assert_contains "direct raw artifact matches source refs to wire program"
    {|"sourceRawTextCandidateSourceInstructionRefsMatchWireProgram": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records source ref sequence"
    {|"sourceRawTextCandidateSourceInstructionRefSequence": [|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records wire source ref sequence"
    {|"wireProgramSourceInstructionRefSequence": [|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records payload digest expected count"
    {|"directRawArtifactPayloadDigestExpectedCount": 6|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records payload digest count"
    {|"directRawArtifactPayloadDigestCount": 6|} direct_raw_artifact;
  assert_contains "direct raw artifact records complete payload digests"
    {|"directRawArtifactPayloadDigestsComplete": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records payload body match count"
    {|"directRawArtifactPayloadDigestPayloadMatchCount": 6|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records payload body matches"
    {|"directRawArtifactPayloadDigestsMatchPayloads": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records payload digest sequence"
    {|"directRawArtifactPayloadDigestSequence": [|} direct_raw_artifact;
  assert_contains "direct raw artifact requires raw encoder payload digests"
    {|"rawEncoderPayloadDigestsRequired": true|} direct_raw_artifact;
  assert_contains "direct raw artifact validates raw encoder payload digests"
    {|"rawEncoderPayloadDigestsComplete": true|} direct_raw_artifact;
  assert_contains "direct raw artifact counts raw encoder payload digests"
    {|"rawEncoderPayloadDigestCount": 6|} direct_raw_artifact;
  assert_contains "direct raw artifact matches payload digests to raw encoder"
    {|"sourceRawTextCandidatePayloadDigestsMatchRawEncoder": true|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records raw encoder payload digest sequence"
    {|"rawEncoderPayloadDigestSequence": [|} direct_raw_artifact;
  assert_contains "direct raw artifact records no missing mapping fields"
    {|"missingSourceRawTextCandidateLineMappingFields": []|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records no mismatched mapping kinds"
    {|"mismatchedSourceRawTextCandidateLineMappingKinds": []|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records no missing instruction mappings"
    {|"missingSourceRawTextCandidateInstructionMappingFields": []|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records no missing source instruction refs"
    {|"missingSourceRawTextCandidateSourceInstructionRefFields": []|}
    direct_raw_artifact;
  assert_contains "direct raw artifact records source line mapping count"
    {|"sourceRawTextCandidateLineMappingCount": 14|} direct_raw_artifact;
  assert_contains "direct raw artifact records computed line count"
    {|"directRawArtifactLineCount": 14|} direct_raw_artifact;
  assert_contains "direct raw artifact carries source candidate mappings"
    {|"sourceRawTextCandidateLineMappings": [|} direct_raw_artifact;
  assert_contains "direct raw artifact carries source candidate map digest"
    {|"sourceRawTextCandidateMapDigest": "|} direct_raw_artifact;
  assert_contains "direct raw artifact records source candidate map digest"
    (Printf.sprintf {|"sourceRawTextCandidateMapDigest": "%s"|}
       (Digest.string raw_text_map_sidecar_text |> Digest.to_hex))
    direct_raw_artifact;
  assert_contains "direct raw artifact keeps official zkir disabled"
    {|"officialZkir": false|} direct_raw_artifact;
  assert_contains "direct raw artifact keeps raw emitter disabled"
    {|"rawZkirEmitted": false|} direct_raw_artifact;
  let raw_artifact_sidecar =
    Filename.concat dir "direct-zkir/raw-artifact/commit.zkir.experimental"
  in
  assert_bool "direct raw artifact sidecar exists"
    (Sys.file_exists raw_artifact_sidecar);
  let raw_artifact_sidecar_text = read_file raw_artifact_sidecar in
  assert_equal raw_text_sidecar_text raw_artifact_sidecar_text;
  assert_contains_content_digest "manifest records raw artifact digest"
    direct_raw_artifact manifest;
  assert_contains_content_digest "manifest records raw artifact sidecar digest"
    raw_artifact_sidecar_text manifest;
  assert_contains_expected_content_digest
    "manifest records raw artifact sidecar expected digest"
    raw_artifact_sidecar_text manifest;
  let raw_artifact_map_sidecar =
    Filename.concat dir
      "direct-zkir/raw-artifact/commit.zkir.experimental.map.json"
  in
  assert_bool "direct raw artifact map sidecar exists"
    (Sys.file_exists raw_artifact_map_sidecar);
  let raw_artifact_map_sidecar_text = read_file raw_artifact_map_sidecar in
  assert_contains "direct raw artifact map has format"
    {|"format": "cabol-direct-zkir-raw-artifact-map"|}
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map names artifact path"
    {|"directRawArtifactPath": "direct-zkir/raw-artifact/commit.zkir.experimental"|}
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map names source candidate path"
    {|"sourceRawTextCandidatePath": "direct-zkir/raw-text/commit.zkir.candidate"|}
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map links boundary source"
    {|"sourceBoundary": "contract.direct-zkir-boundary.json"|}
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries proof surface"
    {|"proofSurface": "pure-runtime"|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries proof artifact policy"
    {|"proofArtifactPolicy": "runtime-only-pure"|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries public input wires"
    {|"publicInputWireIds": [|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries public input wire rows"
    {|"publicInputWires": [|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries return wires"
    {|"returnWireIds": [|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries return wire rows"
    {|"returnWires": [|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries public input boundaries"
    {|"publicInputBoundaries": [|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map public boundary keeps role"
    {|"role": "public-argument"|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map public boundary keeps compact name"
    {|"compactName": "passing_secret"|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries return boundary"
    {|"returnBoundary": {|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map return boundary keeps exact length"
    {|"returnExactByteLength": 32|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries local proof inputs"
    {|"localProofInputs": {|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries local proof outputs"
    {|"localProofOutputs": {|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map local proof outputs keep return value"
    {|"outputKind": "return-value"|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records source candidate map digest"
    {|"sourceRawTextCandidateMapDigest": "|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries source candidate map digest"
    (Printf.sprintf {|"sourceRawTextCandidateMapDigest": "%s"|}
       (Digest.string raw_text_map_sidecar_text |> Digest.to_hex))
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records mappings"
    {|"lineMappings": [|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records mapping count"
    {|"lineMappingCount": 14|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records payload digest expected count"
    {|"directRawArtifactPayloadDigestExpectedCount": 6|}
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records payload digest count"
    {|"directRawArtifactPayloadDigestCount": 6|}
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records complete payload digests"
    {|"directRawArtifactPayloadDigestsComplete": true|}
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records payload body match count"
    {|"directRawArtifactPayloadDigestPayloadMatchCount": 6|}
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records payload body matches"
    {|"directRawArtifactPayloadDigestsMatchPayloads": true|}
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records payload digest sequence"
    {|"directRawArtifactPayloadDigestSequence": [|}
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records instruction mappings"
    {|"kind": "instruction"|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries source instruction ref"
    {|"sourceInstructionRef": {|} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records source preview lines"
    {|"sourcePreviewLine": |} raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map records payload summaries"
    {|"payloadSummary": "persistent-hash<Bytes<10>, Bytes<32>>(wire-|}
    raw_artifact_map_sidecar_text;
  assert_contains "direct raw artifact map carries encoder payload"
    {|"encoderPayload": {|} raw_artifact_map_sidecar_text;
  assert_contains_content_digest
    "manifest records raw artifact map sidecar digest"
    raw_artifact_map_sidecar_text manifest;
  assert_contains_expected_content_digest
    "manifest records raw artifact map sidecar expected digest"
    raw_artifact_map_sidecar_text manifest;
  let direct_comparison =
    read_file (Filename.concat dir "contract.direct-zkir-comparison.json")
  in
  assert_contains "direct comparison records eligible circuit"
    {|"eligibleCircuits": [ "commit" ]|} direct_comparison;
  assert_contains_expected_content_digest
    "manifest records direct comparison expected digest" direct_comparison
    manifest;
  assert_contains "manifest records top-level direct artifact digest match"
    {|"matchesExpectedContentDigest": true|} manifest;
  assert_contains "direct comparison waits for managed runtime reference"
    {|"status": "waiting-for-managed-runtime-reference"|} direct_comparison;
  assert_contains "direct comparison records draft readiness"
    {|"draftReady": true|} direct_comparison;
  assert_contains "direct comparison records wire program readiness"
    {|"wireProgramReady": true|} direct_comparison;
  assert_contains "direct comparison links wire program artifact"
    {|"wireProgramArtifact": "contract.direct-zkir-wire-program.json"|}
    direct_comparison;
  assert_contains "direct comparison links boundary artifact"
    {|"boundaryArtifact": "contract.direct-zkir-boundary.json"|}
    direct_comparison;
  assert_contains "direct comparison links encoder input artifact"
    {|"encoderInputArtifact": "contract.direct-zkir-encoder-input.json"|}
    direct_comparison;
  assert_contains "direct comparison links raw preview artifact"
    {|"rawPreviewArtifact": "contract.direct-zkir-raw-preview.json"|}
    direct_comparison;
  assert_contains "direct comparison links raw encoder artifact"
    {|"rawEncoderArtifact": "contract.direct-zkir-raw-encoder.json"|}
    direct_comparison;
  assert_contains "direct comparison links raw text candidate artifact"
    {|"rawTextCandidateArtifact": "contract.direct-zkir-raw-text.json"|}
    direct_comparison;
  assert_contains "direct comparison lists raw preview sidecar"
    {|"rawPreviewFiles": [ "direct-zkir/raw-preview/commit.zkir.preview" ]|}
    direct_comparison;
  assert_contains "direct comparison lists raw preview map sidecar"
    {|"rawPreviewMapFiles": [|} direct_comparison;
  assert_contains "direct comparison lists raw preview map sidecar path"
    {|"direct-zkir/raw-preview/commit.zkir.preview.map.json"|}
    direct_comparison;
  assert_contains "direct comparison lists raw preview program sidecar"
    {|"rawPreviewProgramFiles": [|} direct_comparison;
  assert_contains "direct comparison lists raw preview program sidecar path"
    {|"direct-zkir/raw-preview/commit.zkir.preview.program.json"|}
    direct_comparison;
  assert_contains "direct comparison lists raw encoder sidecar"
    {|"rawEncoderFiles": [ "direct-zkir/raw-encoder/commit.zkir.encoder.json" ]|}
    direct_comparison;
  assert_contains "direct comparison lists raw text candidate sidecar"
    {|"rawTextCandidateFiles": [ "direct-zkir/raw-text/commit.zkir.candidate" ]|}
    direct_comparison;
  assert_contains "direct comparison lists raw text candidate map sidecar"
    {|"rawTextCandidateMapFiles": [|}
    direct_comparison;
  assert_contains "direct comparison lists raw text candidate map sidecar path"
    {|"direct-zkir/raw-text/commit.zkir.candidate.map.json"|}
    direct_comparison;
  assert_contains "direct comparison lists raw artifact sidecar"
    {|"rawArtifactFiles": [|} direct_comparison;
  assert_contains "direct comparison lists raw artifact sidecar path"
    {|"direct-zkir/raw-artifact/commit.zkir.experimental"|} direct_comparison;
  assert_contains "direct comparison lists raw artifact map sidecar"
    {|"rawArtifactMapFiles": [|} direct_comparison;
  assert_contains "direct comparison lists raw artifact map sidecar path"
    {|"direct-zkir/raw-artifact/commit.zkir.experimental.map.json"|}
    direct_comparison;
  assert_contains "direct comparison carries direct wire program"
    {|"directWireProgram": {|} direct_comparison;
  assert_contains "direct comparison carries direct boundary"
    {|"directBoundary": {|} direct_comparison;
  assert_contains "direct comparison carries wire validation"
    {|"readyForEncoder": true|} direct_comparison;
  assert_contains "direct comparison records raw preview readiness"
    {|"rawPreviewReady": true|} direct_comparison;
  assert_contains "direct comparison verifies raw preview sidecar digest"
    {|"rawPreviewSidecarMatchesDigest": true|} direct_comparison;
  assert_contains "direct comparison verifies raw preview map sidecar digest"
    {|"rawPreviewMapSidecarMatchesDigest": true|} direct_comparison;
  assert_contains "direct comparison verifies raw preview program sidecar digest"
    {|"rawPreviewProgramSidecarMatchesDigest": true|} direct_comparison;
  assert_contains "direct comparison records raw encoder readiness"
    {|"rawEncoderReady": true|} direct_comparison;
  assert_contains "direct comparison verifies raw encoder sidecar digest"
    {|"rawEncoderSidecarMatchesDigest": true|} direct_comparison;
  assert_contains "direct comparison records raw encoder payload readiness"
    {|"rawEncoderPayloadsComplete": true|} direct_comparison;
  assert_contains "direct comparison records raw text candidate readiness"
    {|"rawTextCandidateReady": true|} direct_comparison;
  assert_contains "direct comparison verifies raw text candidate sidecar digest"
    {|"rawTextCandidateSidecarMatchesDigest": true|} direct_comparison;
  assert_contains "direct comparison verifies raw text candidate map sidecar digest"
    {|"rawTextCandidateMapSidecarMatchesDigest": true|} direct_comparison;
  assert_contains "direct comparison records raw artifact readiness"
    {|"rawArtifactReady": true|} direct_comparison;
  assert_contains "direct comparison records raw artifact boundary metadata"
    {|"rawArtifactBoundaryMetadataPresent": true|} direct_comparison;
  assert_contains "direct comparison records public boundary count"
    {|"rawArtifactPublicInputBoundaryCount": 1|} direct_comparison;
  assert_contains "direct comparison records local proof argument count"
    {|"rawArtifactLocalProofEntryArgumentCount": 1|} direct_comparison;
  assert_contains "direct comparison records no local proof snapshots"
    {|"rawArtifactLocalProofLedgerSnapshotCount": 0|} direct_comparison;
  assert_contains "direct comparison records no local proof witness returns"
    {|"rawArtifactLocalProofWitnessReturnCount": 0|} direct_comparison;
  assert_contains "direct comparison records no local proof writes"
    {|"rawArtifactLocalProofLedgerWriteCount": 0|} direct_comparison;
  assert_contains "direct comparison records local proof return"
    {|"rawArtifactLocalProofReturnValuePresent": true|} direct_comparison;
  assert_contains "direct comparison summarizes local proof return"
    {|"rawArtifactLocalProofReturnValuePresentCount": 1|} direct_comparison;
  assert_contains "direct comparison records raw artifact proof surface"
    {|"rawArtifactProofSurface": "pure-runtime"|} direct_comparison;
  assert_contains "direct comparison records raw artifact policy"
    {|"rawArtifactProofArtifactPolicy": "runtime-only-pure"|}
    direct_comparison;
  assert_contains "direct comparison records return boundary"
    {|"rawArtifactReturnBoundaryPresent": true|} direct_comparison;
  assert_contains "direct comparison records no rejection points"
    {|"rawArtifactRejectionPointCount": 0|} direct_comparison;
  assert_contains "direct comparison records no display diagnostics"
    {|"rawArtifactDisplayDiagnosticCount": 0|} direct_comparison;
  assert_contains "direct comparison verifies raw artifact sidecar digest"
    {|"rawArtifactSidecarMatchesDigest": true|} direct_comparison;
  assert_contains "direct comparison verifies raw artifact map sidecar digest"
    {|"rawArtifactMapSidecarMatchesDigest": true|} direct_comparison;
  assert_contains "direct comparison verifies all direct sidecar digests"
    {|"directSidecarsMatchDigests": true|} direct_comparison;
  assert_contains "direct comparison records raw preview payload digest count"
    {|"rawPreviewPayloadDigestExpectedCount": 6|} direct_comparison;
  assert_contains "direct comparison records raw preview payload digest coverage"
    {|"rawPreviewPayloadDigestCount": 6|} direct_comparison;
  assert_contains "direct comparison records raw encoder payload digest count"
    {|"rawEncoderPayloadDigestExpectedCount": 6|} direct_comparison;
  assert_contains "direct comparison records raw text payload digest count"
    {|"rawTextCandidatePayloadDigestExpectedCount": 6|} direct_comparison;
  assert_contains "direct comparison records raw artifact payload digest count"
    {|"rawArtifactPayloadDigestExpectedCount": 6|} direct_comparison;
  assert_contains "direct comparison records complete payload digests"
    {|"directPayloadDigestsComplete": true|} direct_comparison;
  assert_contains "direct comparison records matching payload digests"
    {|"directPayloadDigestsMatch": true|} direct_comparison;
  assert_contains "direct comparison records raw preview payload self-check"
    {|"rawPreviewPayloadDigestsMatchPayloads": true|}
    direct_comparison;
  assert_contains "direct comparison records raw encoder payload self-check"
    {|"rawEncoderPayloadDigestsMatchPayloads": true|}
    direct_comparison;
  assert_contains "direct comparison records raw text payload self-check"
    {|"rawTextCandidatePayloadDigestsMatchPayloads": true|}
    direct_comparison;
  assert_contains "direct comparison records raw artifact payload self-check"
    {|"rawArtifactPayloadDigestsMatchPayloads": true|}
    direct_comparison;
  assert_contains "direct comparison records payload object digest matches"
    {|"directPayloadDigestsMatchPayloads": true|} direct_comparison;
  assert_contains "direct comparison records payload digest integrity"
    {|"directPayloadDigestIntegrity": true|} direct_comparison;
  assert_contains "direct comparison summarizes payload object digest matches"
    {|"directPayloadDigestPayloadMatchCount": 1|} direct_comparison;
  assert_contains "direct comparison summarizes payload digest integrity"
    {|"directPayloadDigestIntegrityCount": 1|} direct_comparison;
  assert_contains "direct comparison records raw preview source refs"
    {|"rawPreviewSourceInstructionRefExpectedCount": 6|}
    direct_comparison;
  assert_contains "direct comparison records raw artifact source refs"
    {|"rawArtifactSourceInstructionRefExpectedCount": 6|}
    direct_comparison;
  assert_contains "direct comparison records complete source refs"
    {|"directSourceInstructionRefsComplete": true|} direct_comparison;
  assert_contains "direct comparison records matching source refs"
    {|"directSourceInstructionRefsMatch": true|} direct_comparison;
  assert_contains "direct comparison records wire program source refs"
    {|"wireProgramSourceInstructionRefExpectedCount": 6|}
    direct_comparison;
  assert_contains "direct comparison records complete wire program source refs"
    {|"wireProgramSourceInstructionRefsComplete": true|}
    direct_comparison;
  assert_contains "direct comparison matches source refs to wire program"
    {|"directSourceInstructionRefsMatchWireProgram": true|}
    direct_comparison;
  assert_contains "direct comparison records source ref integrity"
    {|"directSourceInstructionRefIntegrity": true|} direct_comparison;
  assert_contains "direct comparison summarizes wire program source refs"
    {|"wireProgramSourceInstructionRefCompleteCount": 1|}
    direct_comparison;
  assert_contains "direct comparison summarizes wire program source ref match"
    {|"directSourceInstructionRefWireMatchCount": 1|}
    direct_comparison;
  assert_contains "direct comparison summarizes source ref integrity"
    {|"directSourceInstructionRefIntegrityCount": 1|} direct_comparison;
  assert_contains "direct comparison carries direct raw preview"
    {|"directRawPreview": {|} direct_comparison;
  assert_contains "direct comparison carries direct raw encoder"
    {|"directRawEncoder": {|} direct_comparison;
  assert_contains "direct comparison carries direct raw text candidate"
    {|"directRawTextCandidate": {|} direct_comparison;
  assert_contains "direct comparison carries direct raw artifact"
    {|"directRawArtifact": {|} direct_comparison;
  assert_contains "direct comparison carries raw preview text"
    {|"rawPreviewText": "; cabol-direct-zkir-raw-preview v1|}
    direct_comparison;
  assert_contains "direct comparison carries structured raw preview program"
    {|"rawPreviewProgram": [|} direct_comparison;
  assert_contains "direct comparison carries structured hash preview opcode"
    {|"previewOpcode": "expr.persistent-hash"|} direct_comparison;
  assert_contains "direct comparison carries raw preview digest"
    {|"rawPreviewDigest": "|} direct_comparison;
  assert_contains "direct comparison carries raw preview digest algorithm"
    {|"digestAlgorithm": "md5"|} direct_comparison;
  assert_contains "direct comparison carries raw preview sidecar status"
    {|"directRawPreviewSidecar": {|} direct_comparison;
  assert_contains "direct comparison records raw preview sidecar path"
    {|"path": "direct-zkir/raw-preview/commit.zkir.preview"|}
    direct_comparison;
  assert_contains_content_digest
    "direct comparison records raw preview sidecar digest"
    raw_preview_sidecar_text direct_comparison;
  assert_contains "direct comparison carries raw preview map sidecar status"
    {|"directRawPreviewMapSidecar": {|} direct_comparison;
  assert_contains "direct comparison records raw preview map sidecar path"
    {|"path": "direct-zkir/raw-preview/commit.zkir.preview.map.json"|}
    direct_comparison;
  assert_contains_content_digest
    "direct comparison records raw preview map sidecar digest"
    raw_preview_map_text direct_comparison;
  assert_contains "direct comparison carries raw preview program sidecar status"
    {|"directRawPreviewProgramSidecar": {|} direct_comparison;
  assert_contains "direct comparison records raw preview program sidecar path"
    {|"path": "direct-zkir/raw-preview/commit.zkir.preview.program.json"|}
    direct_comparison;
  assert_contains_content_digest
    "direct comparison records raw preview program sidecar digest"
    raw_preview_program_text direct_comparison;
  assert_contains "direct comparison carries raw encoder sidecar status"
    {|"directRawEncoderSidecar": {|} direct_comparison;
  assert_contains "direct comparison records raw encoder sidecar path"
    {|"path": "direct-zkir/raw-encoder/commit.zkir.encoder.json"|}
    direct_comparison;
  assert_contains_content_digest
    "direct comparison records raw encoder sidecar digest"
    raw_encoder_sidecar_text direct_comparison;
  assert_contains "direct comparison carries raw text candidate sidecar status"
    {|"directRawTextCandidateSidecar": {|} direct_comparison;
  assert_contains "direct comparison records raw text candidate sidecar path"
    {|"path": "direct-zkir/raw-text/commit.zkir.candidate"|}
    direct_comparison;
  assert_contains_content_digest
    "direct comparison records raw text candidate sidecar digest"
    raw_text_sidecar_text direct_comparison;
  assert_contains "direct comparison carries raw text candidate map sidecar status"
    {|"directRawTextCandidateMapSidecar": {|} direct_comparison;
  assert_contains "direct comparison records raw text candidate map sidecar path"
    {|"path": "direct-zkir/raw-text/commit.zkir.candidate.map.json"|}
    direct_comparison;
  assert_contains_content_digest
    "direct comparison records raw text candidate map sidecar digest"
    raw_text_map_sidecar_text direct_comparison;
  assert_contains "direct comparison carries raw artifact sidecar status"
    {|"directRawArtifactSidecar": {|} direct_comparison;
  assert_contains "direct comparison records raw artifact sidecar path"
    {|"path": "direct-zkir/raw-artifact/commit.zkir.experimental"|}
    direct_comparison;
  assert_contains_content_digest
    "direct comparison records raw artifact sidecar digest"
    raw_artifact_sidecar_text direct_comparison;
  assert_contains "direct comparison carries raw artifact map sidecar status"
    {|"directRawArtifactMapSidecar": {|} direct_comparison;
  assert_contains "direct comparison records raw artifact map sidecar path"
    {|"path": "direct-zkir/raw-artifact/commit.zkir.experimental.map.json"|}
    direct_comparison;
  assert_contains_content_digest
    "direct comparison records raw artifact map sidecar digest"
    raw_artifact_map_sidecar_text direct_comparison;
  assert_contains "direct comparison records missing runtime state"
    {|"comparisonState": "waiting-for-managed-runtime-reference"|}
    direct_comparison;
  assert_contains "direct comparison records pure runtime reference kind"
    {|"referenceKind": "pure-runtime"|} direct_comparison;
  assert_contains "direct comparison records expected runtime path"
    {|"path": "contract/index.js"|} direct_comparison;
  assert_contains "direct comparison records missing runtime reference"
    {|"present": false|} direct_comparison;
  assert_contains "direct comparison records not-requested toolchain"
    {|"status": "not-requested"|} direct_comparison

let test_midnight_direct_handoff_allows_read_only_ledger_state _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. READ-ONLY-LEDGER-DIRECT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 CURRENT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT READ-VALUE.
    GOBACK RETURNING CURRENT-VALUE.

END CONTRACT READ-ONLY-LEDGER-DIRECT.
|}
  in
  let program =
    parse_source ~filename:"read_only_ledger_direct.cabol" source
  in
  let dir = make_temp_dir "cabol_midnight_read_only_ledger_direct" in
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
      ~output_dir:dir program
  in
  assert_bool "read-only ledger direct handoff should compile"
    (not (Cabol_midnight.Backend.has_errors result));
  let direct_plan =
    read_file (Filename.concat dir "contract.direct-zkir-plan.json")
  in
  assert_contains "read-only ledger circuit is direct eligible"
    {|"eligibleCircuits": [ "read_value" ]|} direct_plan;
  assert_contains "read-only ledger circuit is emitter ready"
    {|"emitterReadyCircuits": [ "read_value" ]|} direct_plan;
  assert_contains "read-only ledger value keeps ledger role"
    {|"role": "ledger"|} direct_plan;
  assert_contains "read-only ledger value read is explicit"
    {|"valueReads": [ "current_value" ]|} direct_plan;
  let direct_boundary =
    read_file (Filename.concat dir "contract.direct-zkir-boundary.json")
  in
  assert_contains "read-only ledger boundary still requires proof input"
    {|"proofRequired": true|} direct_boundary;
  assert_contains "read-only ledger boundary classifies proof surface"
    {|"proofSurface": "provable-zkir"|} direct_boundary;
  assert_contains "read-only ledger boundary records proof artifact policy"
    {|"proofArtifactPolicy": "prover-verifier-required"|} direct_boundary;
  assert_contains "read-only ledger proof circuit is recorded"
    {|"proofCircuits": [ "read_value" ]|} direct_boundary;
  assert_contains "read-only ledger direct boundary is eligible"
    {|"directEligibleCircuits": [ "read_value" ]|} direct_boundary;
  assert_contains "read-only ledger boundary records read"
    {|"ledgerReads": [ "current_value" ]|} direct_boundary;
  assert_contains "read-only ledger boundary records no writes"
    {|"ledgerWrites": []|} direct_boundary;
  assert_contains "read-only ledger boundary classifies read"
    {|"role": "ledger-read"|} direct_boundary;
  assert_contains "read-only ledger boundary carries local proof inputs"
    {|"localProofInputs": {|} direct_boundary;
  assert_contains "read-only ledger boundary marks ledger snapshot input"
    {|"inputKind": "ledger-snapshot"|} direct_boundary;
  assert_contains "read-only ledger boundary keeps adapter phase"
    {|"failurePhase": "input-adapter"|} direct_boundary;
  let direct_wire_program =
    read_file (Filename.concat dir "contract.direct-zkir-wire-program.json")
  in
  assert_contains "read-only ledger wire program is ready"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains "read-only ledger wire program carries ledger read wires"
    {|"ledgerReadWires": [|} direct_wire_program;
  let direct_encoder_input =
    read_file (Filename.concat dir "contract.direct-zkir-encoder-input.json")
  in
  assert_contains "read-only ledger encoder input is ready"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "read-only ledger encoder input carries ledger read wire ids"
    {|"ledgerReadWireIds": [ "wire-|} direct_encoder_input;
  let direct_raw_preview =
    read_file (Filename.concat dir "contract.direct-zkir-raw-preview.json")
  in
  assert_contains "read-only ledger raw preview is ready"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "read-only ledger preview text lists ledger read wires"
    "ledger-reads [wire-" direct_raw_preview;
  let direct_raw_artifact =
    read_file (Filename.concat dir "contract.direct-zkir-raw-artifact.json")
  in
  assert_contains "read-only ledger raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "read-only ledger raw artifact carries read wire ids"
    {|"ledgerReadWireIds": [ "wire-|} direct_raw_artifact;
  assert_contains "read-only ledger raw artifact carries read boundary"
    {|"ledgerReadBoundaries": [|} direct_raw_artifact;
  assert_contains "read-only ledger raw artifact keeps field name"
    {|"compactName": "current_value"|} direct_raw_artifact;
  assert_contains "read-only ledger raw artifact carries proof surface"
    {|"proofSurface": "provable-zkir"|} direct_raw_artifact;
  assert_contains "read-only ledger raw artifact carries proof artifact policy"
    {|"proofArtifactPolicy": "prover-verifier-required"|} direct_raw_artifact;
  assert_contains "read-only ledger raw artifact carries local proof inputs"
    {|"localProofInputs": {|} direct_raw_artifact;
  assert_contains "read-only ledger raw artifact keeps ledger snapshot input"
    {|"inputKind": "ledger-snapshot"|} direct_raw_artifact;
  assert_contains "read-only ledger raw artifact carries local proof outputs"
    {|"localProofOutputs": {|} direct_raw_artifact;
  assert_contains "read-only ledger raw artifact keeps proof metadata"
    {|"directRawArtifactBoundaryMetadataPresent": true|}
    direct_raw_artifact;
  let official_text =
    read_file (Filename.concat dir "contract.direct-zkir-official-text.json")
  in
  assert_contains "read-only ledger official text is ready"
    {|"status": "official-text-candidate-ready"|} official_text;
  assert_contains "read-only ledger official text records AST"
    {|"officialTextAstBuiltCount": 1|} official_text;
  assert_contains "read-only ledger official text keeps non-official status"
    {|"officialZkir": false|} official_text;
  assert_contains "read-only ledger official text carries ledger wire"
    {|"role": "ledger"|} official_text;
  assert_contains "read-only ledger official text carries current value source"
    {|"source": "current_value"|} official_text;
  assert_contains "read-only ledger official text carries return opcode"
    {|"wireOpcode": "wire.return"|} official_text;
  assert_not_contains "read-only ledger official text no longer defers ledger read"
    "official-ledger-read-deferred" official_text;
  assert_bool "read-only ledger official text sidecar exists"
    (Sys.file_exists
       (Filename.concat dir
          "direct-zkir/official-text/read_value.zkir.candidate"));
  let official_text_sidecar =
    read_file
      (Filename.concat dir
         "direct-zkir/official-text/read_value.zkir.candidate")
  in
  assert_contains "read-only ledger official text sidecar carries ledger wire"
    "role=ledger" official_text_sidecar;
  let direct_comparison =
    read_file (Filename.concat dir "contract.direct-zkir-comparison.json")
  in
  assert_contains "read-only ledger comparison records snapshot count"
    {|"rawArtifactLocalProofLedgerSnapshotCount": 1|} direct_comparison;
  assert_contains "read-only ledger comparison records no proof writes"
    {|"rawArtifactLocalProofLedgerWriteCount": 0|} direct_comparison;
  assert_contains "read-only ledger comparison records return value"
    {|"rawArtifactLocalProofReturnValuePresent": true|} direct_comparison

let test_midnight_direct_handoff_allows_disclosed_ledger_write _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DISCLOSED-LEDGER-WRITE-DIRECT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 CURRENT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 SET-INPUTS.
   05 PASSING-VALUE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT SET-VALUE USING PASSING-VALUE.
    MOVE PASSING-VALUE TO CURRENT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT DISCLOSED-LEDGER-WRITE-DIRECT.
|}
  in
  let program =
    parse_source ~filename:"disclosed_ledger_write_direct.cabol" source
  in
  let dir = make_temp_dir "cabol_midnight_disclosed_ledger_write_direct" in
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
      ~output_dir:dir program
  in
  assert_bool "disclosed ledger write direct handoff should compile"
    (not (Cabol_midnight.Backend.has_errors result));
  let compact = read_file (Filename.concat dir "contract.compact") in
  assert_contains "disclosed ledger write lowers through Compact"
    "current_value = disclose(passing_value);" compact;
  let manifest =
    read_file (Filename.concat dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records disclosed write direct eligibility"
    {|"eligibleCircuits": [ "set_value" ]|} manifest;
  assert_contains "manifest records boundary-aware direct scope"
    {|"analysisScope": "deterministic-boundary-circuit"|} manifest;
  assert_not_contains "manifest does not block disclosed write as disclosure"
    {|"disclosure-boundary"|} manifest;
  let direct_plan =
    read_file (Filename.concat dir "contract.direct-zkir-plan.json")
  in
  assert_contains "disclosed write circuit is direct eligible"
    {|"eligibleCircuits": [ "set_value" ]|} direct_plan;
  assert_contains "disclosed write circuit is emitter ready"
    {|"emitterReadyCircuits": [ "set_value" ]|} direct_plan;
  assert_contains "disclosed write records ledger value role"
    {|"role": "ledger"|} direct_plan;
  assert_contains "disclosed write records ledger value write"
    {|"valueWrites": [ "current_value" ]|} direct_plan;
  assert_contains "disclosed write assignment is supported"
    {|"allOperationsSupported": true|} direct_plan;
  assert_not_contains "disclosed write has no disclosure blocker"
    {|"disclosure-boundary"|} direct_plan;
  let direct_boundary =
    read_file (Filename.concat dir "contract.direct-zkir-boundary.json")
  in
  assert_contains "disclosed write boundary requires proof"
    {|"proofRequired": true|} direct_boundary;
  assert_contains "disclosed write boundary classifies proof surface"
    {|"proofSurface": "provable-zkir"|} direct_boundary;
  assert_contains "disclosed write boundary records proof artifact policy"
    {|"proofArtifactPolicy": "prover-verifier-required"|} direct_boundary;
  assert_contains "disclosed write proof circuit is recorded"
    {|"proofCircuits": [ "set_value" ]|} direct_boundary;
  assert_contains "disclosed write direct boundary is eligible"
    {|"directEligibleCircuits": [ "set_value" ]|} direct_boundary;
  assert_contains "disclosed write boundary records no reads"
    {|"ledgerReads": []|} direct_boundary;
  assert_contains "disclosed write boundary records write"
    {|"ledgerWrites": [ "current_value" ]|} direct_boundary;
  assert_contains "disclosed write boundary classifies write"
    {|"role": "ledger-write"|} direct_boundary;
  assert_contains "disclosed write boundary records disclosure move"
    {|"disclosureMoves": [|} direct_boundary;
  assert_contains "disclosed write boundary carries local proof outputs"
    {|"localProofOutputs": {|} direct_boundary;
  assert_contains "disclosed write boundary marks ledger write output"
    {|"outputKind": "ledger-write"|} direct_boundary;
  let direct_wire_program =
    read_file (Filename.concat dir "contract.direct-zkir-wire-program.json")
  in
  assert_contains "disclosed write wire program is ready"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains "disclosed write wire program carries write wires"
    {|"ledgerWriteWires": [|} direct_wire_program;
  assert_contains "disclosed write wire program has no read wires"
    {|"ledgerReadWires": []|} direct_wire_program;
  let direct_encoder_input =
    read_file (Filename.concat dir "contract.direct-zkir-encoder-input.json")
  in
  assert_contains "disclosed write encoder input is ready"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "disclosed write encoder input carries write wire ids"
    {|"ledgerWriteWireIds": [ "wire-|} direct_encoder_input;
  let direct_raw_preview =
    read_file (Filename.concat dir "contract.direct-zkir-raw-preview.json")
  in
  assert_contains "disclosed write raw preview is ready"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "disclosed write preview text lists ledger write wires"
    "ledger-writes [wire-" direct_raw_preview;
  let direct_raw_artifact =
    read_file (Filename.concat dir "contract.direct-zkir-raw-artifact.json")
  in
  assert_contains "disclosed write raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "disclosed write raw artifact carries write wire ids"
    {|"ledgerWriteWireIds": [ "wire-|} direct_raw_artifact;
  assert_contains "disclosed write raw artifact carries write boundary"
    {|"ledgerWriteBoundaries": [|} direct_raw_artifact;
  assert_contains "disclosed write raw artifact keeps field name"
    {|"compactName": "current_value"|} direct_raw_artifact;
  assert_contains "disclosed write raw artifact carries proof surface"
    {|"proofSurface": "provable-zkir"|} direct_raw_artifact;
  assert_contains "disclosed write raw artifact carries proof artifact policy"
    {|"proofArtifactPolicy": "prover-verifier-required"|} direct_raw_artifact;
  assert_contains "disclosed write raw artifact carries local proof outputs"
    {|"localProofOutputs": {|} direct_raw_artifact;
  assert_contains "disclosed write raw artifact keeps ledger write output"
    {|"outputKind": "ledger-write"|} direct_raw_artifact;
  assert_contains "disclosed write raw artifact carries local proof inputs"
    {|"localProofInputs": {|} direct_raw_artifact;
  assert_contains "disclosed write raw artifact keeps proof metadata"
    {|"directRawArtifactBoundaryMetadataPresent": true|}
    direct_raw_artifact;
  let official_text =
    read_file (Filename.concat dir "contract.direct-zkir-official-text.json")
  in
  assert_contains "disclosed write official text is ready"
    {|"status": "official-text-candidate-ready"|} official_text;
  assert_contains "disclosed write official text records AST"
    {|"officialTextAstBuiltCount": 1|} official_text;
  assert_contains "disclosed write official text keeps non-official status"
    {|"officialZkir": false|} official_text;
  assert_contains "disclosed write official text carries ledger wire"
    {|"role": "ledger"|} official_text;
  assert_contains "disclosed write official text carries current value source"
    {|"source": "current_value"|} official_text;
  assert_contains "disclosed write official text carries assign opcode"
    {|"wireOpcode": "wire.assign"|} official_text;
  assert_not_contains "disclosed write official text no longer defers ledger write"
    "official-ledger-write-deferred" official_text;
  assert_bool "disclosed write official text sidecar exists"
    (Sys.file_exists
       (Filename.concat dir
          "direct-zkir/official-text/set_value.zkir.candidate"));
  let official_text_sidecar =
    read_file
      (Filename.concat dir
         "direct-zkir/official-text/set_value.zkir.candidate")
  in
  assert_contains "disclosed write official text sidecar carries ledger wire"
    "role=ledger" official_text_sidecar;
  let direct_comparison =
    read_file (Filename.concat dir "contract.direct-zkir-comparison.json")
  in
  assert_contains "disclosed write comparison records entry argument count"
    {|"rawArtifactLocalProofEntryArgumentCount": 1|} direct_comparison;
  assert_contains "disclosed write comparison records no snapshots"
    {|"rawArtifactLocalProofLedgerSnapshotCount": 0|} direct_comparison;
  assert_contains "disclosed write comparison records ledger write count"
    {|"rawArtifactLocalProofLedgerWriteCount": 1|} direct_comparison;
  assert_contains "disclosed write comparison records no return value"
    {|"rawArtifactLocalProofReturnValuePresent": false|} direct_comparison

let test_midnight_direct_plan_structures_binary_nodes _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PURE-ARITHMETIC-DIRECT-PLAN.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01  RESULT-VALUE PIC 9.

LINKAGE SECTION.
01  INPUTS.
    05  LEFT-VALUE  PIC 9.
    05  RIGHT-VALUE PIC 9.

PROCEDURE DIVISION.

ENTRY-POINT CHOOSE USING LEFT-VALUE RIGHT-VALUE.
    IF LEFT-VALUE IS GREATER THAN RIGHT-VALUE
        MOVE LEFT-VALUE TO RESULT-VALUE
    ELSE
        COMPUTE RESULT-VALUE = LEFT-VALUE + RIGHT-VALUE
    END-IF.

    GOBACK RETURNING RESULT-VALUE.

END CONTRACT PURE-ARITHMETIC-DIRECT-PLAN.
|}
  in
  let program =
    parse_source ~filename:"pure_arithmetic_direct_plan.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "direct plan records eligible arithmetic circuit"
    {|"eligibleCircuits": [ "choose" ]|} direct_plan;
  assert_contains "direct plan exposes binary nodes"
    {|"kind": "binary-op"|} direct_plan;
  assert_contains "direct plan exposes binary emitter support"
    {|"emitterKind": "binary-op"|} direct_plan;
  assert_contains "direct plan exposes greater-than operator"
    {|"operator": ">"|} direct_plan;
  assert_contains "direct plan exposes greater-than operator kind"
    {|"operatorKind": "greater-than"|} direct_plan;
  assert_contains "direct plan exposes branch operation ids"
    {|"thenOperationIds": [ "op-0002" ]|} direct_plan;
  assert_contains "direct plan exposes else operation ids"
    {|"elseOperationIds": [ "op-0003" ]|} direct_plan;
  assert_contains "direct plan records flattened operation order"
    {|"operationOrder": [ "op-0001", "op-0002", "op-0003", "op-0004" ]|}
    direct_plan;
  assert_contains "direct plan records flat operation table"
    {|"operationTable": [|} direct_plan;
  assert_contains "direct plan records arithmetic expression order"
    {|"expressionOrder": [|} direct_plan;
  assert_contains "direct plan records arithmetic expression id sequence"
    {|"expr-0001", "expr-0002", "expr-0003", "expr-0004", "expr-0005"|}
    direct_plan;
  assert_contains "direct plan exposes addition operator"
    {|"operator": "+"|} direct_plan;
  assert_contains "direct plan exposes addition operator kind"
    {|"operatorKind": "add"|} direct_plan;
  assert_contains "direct plan exposes binary child ids"
    {|"childExpressionIds": [|} direct_plan;
  assert_contains "direct plan exposes binary left id"
    {|"leftExpressionId": "expr-0002"|} direct_plan;
  assert_contains "direct plan exposes binary left type"
    {|"leftType": "Uint<64>"|} direct_plan;
  assert_contains "direct plan exposes binary right id"
    {|"rightExpressionId": "expr-|} direct_plan;
  assert_contains "direct plan exposes binary right type"
    {|"rightType": "Uint<64>"|} direct_plan;
  assert_contains "direct plan exposes binary left expression"
    {|"left": {|} direct_plan;
  assert_contains "direct plan exposes binary right expression"
    {|"right": {|} direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "direct draft records binary expression opcode"
    {|"opcode": "draft.expr.binary-op"|} direct_draft;
  assert_contains "direct draft records binary operator field"
    {|"operatorKind": "greater-than"|} direct_draft;
  assert_contains "direct draft records binary left type"
    {|"leftType": "Uint<64>"|} direct_draft;
  assert_contains "direct draft records binary left input wire"
    {|"leftInputWireId":|} direct_draft;
  assert_contains "direct draft records binary right type"
    {|"rightType": "Uint<64>"|} direct_draft;
  assert_contains "direct draft records binary right input wire"
    {|"rightInputWireId":|} direct_draft;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "direct encoder input records binary opcode"
    {|"wireOpcode": "wire.expr.binary-op"|} direct_encoder_input;
  assert_contains "direct encoder input records binary left type"
    {|"leftType": "Uint<64>"|} direct_encoder_input;
  assert_contains "direct encoder input records binary right type"
    {|"rightType": "Uint<64>"|} direct_encoder_input;
  assert_contains "direct encoder input validates binary payloads"
    {|"payloadsComplete": true|} direct_encoder_input

let test_midnight_direct_plan_structures_unspaced_binary_nodes _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let uint = value_type ~picture:"9(18)" "Uint<64>" in
  let bool_type = value_type "Boolean" in
  let bytes32 = value_type ~picture:"X(32)" "Bytes<32>" in
  let left_value = decl M.Linkage "LEFT-VALUE" "left_value" uint in
  let right_value = decl M.Linkage "RIGHT-VALUE" "right_value" uint in
  let flag = decl M.Linkage "FLAG" "flag" bool_type in
  let source_value = decl M.Linkage "SOURCE-VALUE" "source_value" bytes32 in
  let sum = decl M.Working "SUM" "sum" uint in
  let ok = decl M.Working "OK" "ok" bool_type in
  let digest = decl M.Working "DIGEST" "digest" bytes32 in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-UNSPACED-BINARY-HANDOFF";
      compact_name = "direct_unspaced_binary_handoff";
      synthetic_values = [];
      declarations =
        [ left_value; right_value; flag; source_value; sum; ok; digest ];
      conditions = [];
      circuits =
        [
          { M.source_name = "CALC";
            compact_name = "calc";
            public_args = [ left_value; right_value; flag ];
            return_type = "Boolean";
            body =
              [
                assign "sum" "left_value+right_value";
                assign "ok" "(left_value==right_value)||(flag&&true)";
                M.Return { value = expr "ok"; value_type = "Boolean"; loc };
              ];
            loc };
          { M.source_name = "GENERIC";
            compact_name = "generic";
            public_args = [ source_value ];
            return_type = "Bytes<32>";
            body =
              [
                assign "digest" "identity<Bytes<32>>(source_value)";
                M.Return { value = expr "digest"; value_type = "Bytes<32>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "unspaced binary plan records both eligible circuits"
    {|"eligibleCircuits": [ "calc", "generic" ]|} direct_plan;
  assert_contains "unspaced binary plan marks both circuits ready"
    {|"emitterReadyCircuits": [ "calc", "generic" ]|} direct_plan;
  assert_contains "unspaced binary plan records no blocked circuits"
    {|"emitterBlockedCircuits": []|} direct_plan;
  assert_contains "unspaced binary plan records binary nodes"
    {|"kind": "binary-op"|} direct_plan;
  assert_contains "unspaced binary plan records addition"
    {|"operator": "+"|} direct_plan;
  assert_contains "unspaced binary plan records equality"
    {|"operator": "=="|} direct_plan;
  assert_contains "unspaced binary plan records boolean or"
    {|"operator": "||"|} direct_plan;
  assert_contains "unspaced binary plan records boolean and"
    {|"operator": "&&"|} direct_plan;
  assert_contains "unspaced binary plan preserves generic function call"
    {|"functionName": "identity<Bytes<32>>"|} direct_plan;
  assert_contains "unspaced binary plan treats identity as direct no-op"
    {|"resultType": "Bytes<32>"|} direct_plan;
  assert_contains "unspaced binary plan marks identity call supported"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_not_contains "unspaced binary plan does not block identity"
    {|"unsupported-function-call"|} direct_plan;
  assert_not_contains "unspaced binary plan avoids opaque fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "generic type arguments are not less-than operators"
    {|"operator": "<"|} direct_plan;
  assert_not_contains "generic type arguments are not greater-than operators"
    {|"operator": ">"|} direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "unspaced binary ready circuit reaches raw artifact"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "unspaced binary raw artifact emits both ready circuits"
    {|"directRawArtifactCircuits": [ "calc", "generic" ]|}
    direct_raw_artifact;
  assert_contains "unspaced binary raw artifact preserves addition"
    {|"operator": "+"|} direct_raw_artifact;
  assert_contains "unspaced binary raw artifact preserves boolean and"
    {|"operator": "&&"|} direct_raw_artifact;
  assert_contains "unspaced binary raw artifact preserves identity"
    {|"functionName": "identity<Bytes<32>>"|} direct_raw_artifact

let test_midnight_direct_plan_structures_pad_byte_literals _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PURE-PAD-DIRECT-PLAN.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01  SOURCE-VALUE PIC X(5) VALUE "AB-CD".
01  DELIMITER-BYTE PIC X(1) VALUE "-".
01  RESULT-BYTES PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT LITERAL-RETURN.
    STRING SOURCE-VALUE DELIMITED BY DELIMITER-BYTE
        INTO RESULT-BYTES
    END-STRING.
    GOBACK RETURNING RESULT-BYTES.

END CONTRACT PURE-PAD-DIRECT-PLAN.
|}
  in
  let program = parse_source ~filename:"pure_pad_direct_plan.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "direct plan records eligible pad literal circuit"
    {|"eligibleCircuits": [ "literal_return" ]|} direct_plan;
  assert_contains "direct plan exposes pad byte literal node"
    {|"kind": "pad-bytes-literal"|} direct_plan;
  assert_contains "direct plan exposes pad byte literal support"
    {|"emitterKind": "pad-bytes-literal"|} direct_plan;
  assert_contains "direct plan records pad literal compact text"
    {|"compact": "pad(2, \"AB\")"|} direct_plan;
  assert_contains "direct plan records pad literal width"
    {|"width": 2|} direct_plan;
  assert_contains "direct plan records pad literal value"
    {|"value": "AB"|} direct_plan;
  assert_contains "direct plan records pad literal type"
    {|"type": "Bytes<2>"|} direct_plan;
  assert_contains "direct plan reports pad literal expressions supported"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_not_contains "direct plan does not fall back for pad literal"
    "compact-expression-fallback" direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "direct draft records pad byte literal opcode"
    {|"opcode": "draft.expr.pad-bytes-literal"|} direct_draft;
  assert_contains "direct draft records pad literal value"
    {|"literalValue": "AB"|} direct_draft;
  assert_contains "direct draft records pad literal width"
    {|"literalWidth": 2|} direct_draft

let test_midnight_direct_plan_types_hash_string_literals _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let bytes width =
    value_type ~picture:(Printf.sprintf "X(%d)" width)
      (Printf.sprintf "Bytes<%d>" width)
  in
  let source_value =
    decl M.Linkage "SOURCE-VALUE" "source_value" (bytes 32)
  in
  let digest = decl M.Working "DIGEST" "digest" (bytes 32) in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-HASH-LITERAL-PLAN";
      compact_name = "direct_hash_literal_plan";
      synthetic_values = [];
      declarations = [ source_value; digest ];
      conditions = [];
      circuits =
        [
          { M.source_name = "HASH-LITERAL";
            compact_name = "hash_literal";
            public_args = [ source_value ];
            return_type = "Bytes<32>";
            body =
              [
                assign "digest"
                  "persistentHash<[Bytes<6>, Bytes<32>]>([\"domain\", source_value])";
                M.Return { value = expr "digest"; value_type = "Bytes<32>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "hash literal plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "hash_literal" ]|} direct_plan;
  assert_contains "hash literal plan marks circuit emitter-ready"
    {|"emitterReadyCircuits": [ "hash_literal" ]|} direct_plan;
  assert_contains "hash literal plan has no blocked circuits"
    {|"emitterBlockedCircuits": []|} direct_plan;
  assert_contains "hash literal plan supports expressions"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_contains "hash literal plan records structured hash"
    {|"kind": "persistent-hash"|} direct_plan;
  assert_contains "hash literal plan records hash type arguments"
    {|"typeArguments": [ "Bytes<6>", "Bytes<32>" ]|} direct_plan;
  assert_contains "hash literal plan records exact bytes literal"
    {|"kind": "bytes-literal"|} direct_plan;
  assert_contains "hash literal plan records literal payload"
    {|"value": "domain"|} direct_plan;
  assert_contains "hash literal plan records literal byte width"
    {|"type": "Bytes<6>"|} direct_plan;
  assert_not_contains "hash literal plan does not reject hash argument type"
    "unsupported-persistent-hash-argument-type" direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "hash literal draft keeps bytes literal opcode"
    {|"opcode": "draft.expr.bytes-literal"|} direct_draft;
  assert_contains "hash literal draft keeps exact expression type"
    {|"expressionType": "Bytes<6>"|} direct_draft;
  assert_contains "hash literal draft keeps literal payload"
    {|"literalValue": "domain"|} direct_draft;
  assert_contains "hash literal draft keeps hash argument wires"
    {|"argumentExpressionInputWireIds": [|} direct_draft;
  let direct_wire_program =
    Cabol_midnight.Direct_zkir_wire_program.render ir
  in
  assert_contains "hash literal wire program is encoder-ready"
    {|"readyForEncoder": true|} direct_wire_program;
  assert_contains "hash literal wire program keeps bytes literal opcode"
    {|"wireOpcode": "wire.expr.bytes-literal"|} direct_wire_program;
  assert_contains "hash literal wire program keeps literal payload"
    {|"literalValue": "domain"|} direct_wire_program;
  assert_contains "hash literal wire program keeps exact expression type"
    {|"expressionType": "Bytes<6>"|} direct_wire_program;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "hash literal encoder input is ready"
    {|"readyForRawEncoder": true|} direct_encoder_input;
  assert_contains "hash literal encoder input keeps bytes literal opcode"
    {|"wireOpcode": "wire.expr.bytes-literal"|} direct_encoder_input;
  assert_contains "hash literal encoder input keeps literal payload"
    {|"literalValue": "domain"|} direct_encoder_input;
  assert_contains "hash literal encoder input keeps exact expression type"
    {|"expressionType": "Bytes<6>"|} direct_encoder_input;
  let direct_raw_preview = Cabol_midnight.Direct_zkir_raw_preview.render ir in
  assert_contains "hash literal raw preview is ready"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "hash literal raw preview keeps bytes literal opcode"
    {|"previewOpcode": "expr.bytes-literal"|} direct_raw_preview;
  assert_contains "hash literal raw preview summarizes literal"
    {|literal \"domain\" -> wire-|} direct_raw_preview;
  assert_contains "hash literal raw preview summarizes hash"
    {|persistent-hash<Bytes<6>, Bytes<32>>(wire-|}
    direct_raw_preview;
  let direct_raw_encoder = Cabol_midnight.Direct_zkir_raw_encoder.render ir in
  assert_contains "hash literal raw encoder is ready"
    {|"status": "raw-encoder-ready"|} direct_raw_encoder;
  assert_contains "hash literal raw encoder keeps bytes literal opcode"
    {|"encoderOpcode": "encode.expr.bytes-literal"|} direct_raw_encoder;
  assert_contains "hash literal raw encoder keeps literal payload"
    {|"literalValue": "domain"|} direct_raw_encoder;
  let direct_raw_text = Cabol_midnight.Direct_zkir_raw_text.render ir in
  assert_contains "hash literal raw text is ready"
    {|"status": "raw-text-candidate-ready"|} direct_raw_text;
  assert_contains "hash literal raw text keeps bytes literal opcode"
    {|encode.expr.bytes-literal|} direct_raw_text;
  assert_contains "hash literal raw text keeps literal summary"
    {|literal \"domain\" -> wire-|} direct_raw_text;
  assert_contains "hash literal raw text keeps hash summary"
    {|persistent-hash<Bytes<6>, Bytes<32>>(wire-|}
    direct_raw_text;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "hash literal raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "hash literal raw artifact keeps bytes literal opcode"
    {|encode.expr.bytes-literal|} direct_raw_artifact;
  assert_contains "hash literal raw artifact keeps literal payload"
    {|"literalValue": "domain"|} direct_raw_artifact;
  assert_contains "hash literal raw artifact keeps exact expression type"
    {|"expressionType": "Bytes<6>"|} direct_raw_artifact;
  assert_contains "hash literal raw artifact keeps literal summary"
    {|literal \"domain\" -> wire-|} direct_raw_artifact;
  assert_contains "hash literal raw artifact keeps hash summary"
    {|persistent-hash<Bytes<6>, Bytes<32>>(wire-|}
    direct_raw_artifact;
  assert_contains "hash literal raw artifact validates payload bodies"
    {|"directRawArtifactPayloadDigestsMatchPayloads": true|}
    direct_raw_artifact

let test_midnight_direct_plan_blocks_malformed_core_intrinsics _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let assert_contains_all label needles haystack =
    List.iter
      (fun needle -> assert_contains (label ^ ": " ^ needle) needle haystack)
      needles
  in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let bytes width =
    value_type ~picture:(Printf.sprintf "X(%d)" width)
      (Printf.sprintf "Bytes<%d>" width)
  in
  let uint = value_type ~picture:"9(18)" "Uint<64>" in
  let source_value =
    decl M.Linkage "SOURCE-VALUE" "source_value" (bytes 32)
  in
  let count = decl M.Linkage "COUNT" "count" uint in
  let digest = decl M.Working "DIGEST" "digest" (bytes 32) in
  let bad_pad = decl M.Working "BAD-PAD" "bad_pad" (bytes 2) in
  let bad_neg =
    decl M.Working "BAD-NEGATIVE-PAD" "bad_negative_pad"
      (value_type ~picture:"X(-1)" "Bytes<-1>")
  in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-BAD-CORE-INTRINSICS-PLAN";
      compact_name = "direct_bad_core_intrinsics_plan";
      synthetic_values = [];
      declarations = [ source_value; count; digest; bad_pad; bad_neg ];
      conditions = [];
      circuits =
        [
          { M.source_name = "BAD-CORE-INTRINSICS";
            compact_name = "bad_core_intrinsics";
            public_args = [ source_value; count ];
            return_type = "Bytes<32>";
            body =
              [
                assign "digest"
                  "persistentHash<[Bytes<32>, Uint<64>]>([source_value, count])";
                assign "digest"
                  "persistentHash<[Bytes<32>, Bytes<32>]>([source_value])";
                assign "digest" "persistentHash<[Bytes<32>]>([count])";
                assign "bad_pad" "pad(2, \"ABC\")";
                assign "bad_negative_pad" "pad(-1, \"\")";
                M.Return { value = expr "digest"; value_type = "Bytes<32>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "bad core intrinsics plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "bad_core_intrinsics" ]|} direct_plan;
  assert_contains "bad core intrinsics plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "bad core intrinsics plan records blocked circuit"
    {|"emitterBlockedCircuits": [ "bad_core_intrinsics" ]|} direct_plan;
  assert_contains "bad core intrinsics plan keeps operations supported"
    {|"allOperationsSupported": true|} direct_plan;
  assert_contains "bad core intrinsics plan blocks expressions"
    {|"allExpressionsSupported": false|} direct_plan;
  assert_contains_all "bad core intrinsics plan preserves structured nodes"
    [
      {|"kind": "persistent-hash"|};
      {|"kind": "pad-bytes-literal"|};
      {|"typeArguments": [ "Bytes<32>", "Uint<64>" ]|};
      {|"argumentExpressionIds": [|};
      {|"width": 2|};
      {|"value": "ABC"|};
      {|"width": -1|};
    ]
    direct_plan;
  assert_contains_all "bad core intrinsics plan reports blockers"
    [
      {|"unsupported-persistent-hash-arity"|};
      {|"unsupported-persistent-hash-type-argument"|};
      {|"unsupported-persistent-hash-argument-type"|};
      {|"unsupported-pad-bytes-width"|};
      {|"unsupported-pad-bytes-payload-width"|};
    ]
    direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "bad core intrinsics encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "bad core intrinsics encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains_all "bad core intrinsics encoder input keeps reasons"
    [
      {|"unsupported-persistent-hash-arity"|};
      {|"unsupported-persistent-hash-type-argument"|};
      {|"unsupported-persistent-hash-argument-type"|};
      {|"unsupported-pad-bytes-width"|};
      {|"unsupported-pad-bytes-payload-width"|};
    ]
    direct_encoder_input

let test_midnight_direct_plan_structures_bytes_concat _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PURE-CONCAT-DIRECT-PLAN.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01  PART-A PIC X(2) VALUE "AB".
01  PART-B PIC X(3) VALUE "CDE".
01  JOINED PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT JOIN-VALUES.
    STRING PART-A DELIMITED BY SIZE
           PART-B DELIMITED BY SIZE
        INTO JOINED
    END-STRING.
    GOBACK RETURNING JOINED.

END CONTRACT PURE-CONCAT-DIRECT-PLAN.
|}
  in
  let program =
    parse_source ~filename:"pure_concat_direct_plan.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "direct plan records eligible concat circuit"
    {|"eligibleCircuits": [ "join_values" ]|} direct_plan;
  assert_contains "direct plan exposes bytes concat node"
    {|"kind": "bytes-concat"|} direct_plan;
  assert_contains "direct plan exposes bytes concat support"
    {|"emitterKind": "bytes-concat"|} direct_plan;
  assert_contains "direct plan records concat compact text"
    {|"compact": "Bytes[...pad(2, \"AB\"), ...pad(3, \"CDE\")]"|}
    direct_plan;
  assert_contains "direct plan records concat result type"
    {|"resultType": "Bytes<5>"|} direct_plan;
  assert_contains "direct plan records concat first padded component"
    {|"compact": "pad(2, \"AB\")"|} direct_plan;
  assert_contains "direct plan records concat second padded component"
    {|"compact": "pad(3, \"CDE\")"|} direct_plan;
  assert_contains "direct plan records concat component ids"
    {|"componentExpressionIds": [|} direct_plan;
  assert_contains "direct plan records concat component types"
    {|"componentTypes": [ "Bytes<2>", "Bytes<3>" ]|} direct_plan;
  assert_contains "direct plan records concat component expressions"
    {|"components": [|} direct_plan;
  assert_contains "direct plan reports concat expressions supported"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_not_contains "direct plan does not fall back for concat"
    "compact-expression-fallback" direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "direct draft records bytes concat opcode"
    {|"opcode": "draft.expr.bytes-concat"|} direct_draft;
  assert_contains "direct draft records concat component ids"
    {|"componentExpressionIds": [|} direct_draft;
  assert_contains "direct draft records concat component types"
    {|"componentTypes": [ "Bytes<2>", "Bytes<3>" ]|} direct_draft;
  assert_contains "direct draft records concat component input wires"
    {|"componentExpressionInputWireIds": [|} direct_draft;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "direct encoder input records concat component types"
    {|"componentTypes": [ "Bytes<2>", "Bytes<3>" ]|} direct_encoder_input;
  assert_contains "direct encoder input validates concat payloads"
    {|"payloadsComplete": true|} direct_encoder_input

let test_midnight_direct_plan_blocks_malformed_bytes_concat _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let bytes width =
    { M.picture = Some (Printf.sprintf "X(%d)" width);
      usage = None;
      compact_type = Printf.sprintf "Bytes<%d>" width }
  in
  let uint =
    { M.picture = Some "9(18)"; usage = None; compact_type = "Uint<64>" }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let source_decl = decl M.Linkage "SOURCE-VALUE" "source_value" (bytes 2) in
  let count_decl = decl M.Linkage "COUNT" "count" uint in
  let joined_decl = decl M.Working "JOINED" "joined" (bytes 2) in
  let expr compact = { M.source = compact; compact } in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-BAD-BYTES-CONCAT-PLAN";
      compact_name = "direct_bad_bytes_concat_plan";
      synthetic_values = [];
      declarations = [ source_decl; count_decl; joined_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "JOIN-VALUES";
            compact_name = "join_values";
            public_args = [ source_decl; count_decl ];
            return_type = "Bytes<2>";
            body =
              [
                assign "joined" "Bytes[...source_value, ...count]";
                M.Return { value = expr "joined"; value_type = "Bytes<2>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "bad bytes concat plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "join_values" ]|} direct_plan;
  assert_contains "bad bytes concat plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "bad bytes concat plan records blocked circuit"
    {|"emitterBlockedCircuits": [ "join_values" ]|} direct_plan;
  assert_contains "bad bytes concat plan keeps concat node structured"
    {|"kind": "bytes-concat"|} direct_plan;
  assert_contains "bad bytes concat plan records component types"
    {|"componentTypes": [ "Bytes<2>", "Uint<64>" ]|} direct_plan;
  assert_contains "bad bytes concat plan reports component type blocker"
    {|"unsupported-bytes-concat-component-type"|} direct_plan;
  assert_contains "bad bytes concat plan marks expressions unsupported"
    {|"allExpressionsSupported": false|} direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "bad bytes concat encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "bad bytes concat encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains "bad bytes concat encoder input keeps component type reason"
    {|"unsupported-bytes-concat-component-type"|} direct_encoder_input

let test_midnight_direct_plan_structures_empty_bytes_concat _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let empty_type =
    { M.picture = Some "X(0)"; usage = None; compact_type = "Bytes<0>" }
  in
  let empty_decl =
    { M.source_name = "EMPTY-BYTES";
      compact_name = "empty_bytes";
      group_path = [];
      storage = M.Working;
      value_type = empty_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let empty_expr = { M.source = "EMPTY BYTE VECTOR"; compact = "Bytes[]" } in
  let target_expr =
    { M.source = "EMPTY-BYTES"; compact = "empty_bytes" }
  in
  let ir =
    { M.contract_name = "DIRECT-EMPTY-BYTES-PLAN";
      compact_name = "direct_empty_bytes_plan";
      synthetic_values = [];
      declarations = [ empty_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "EMPTY-BYTES-CIRCUIT";
            compact_name = "empty_bytes_circuit";
            public_args = [];
            return_type = "Bytes<0>";
            body =
              [
                M.Assign
                  { target = target_expr;
                    source = empty_expr;
                    disclosure = false;
                    loc };
                M.Return { value = target_expr; value_type = "Bytes<0>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "direct plan records eligible empty bytes circuit"
    {|"eligibleCircuits": [ "empty_bytes_circuit" ]|} direct_plan;
  assert_contains "direct plan exposes empty bytes concat node"
    {|"kind": "bytes-concat"|} direct_plan;
  assert_contains "direct plan exposes empty bytes support"
    {|"emitterKind": "bytes-concat"|} direct_plan;
  assert_contains "direct plan records empty bytes compact text"
    {|"compact": "Bytes[]"|} direct_plan;
  assert_contains "direct plan records empty bytes result type"
    {|"resultType": "Bytes<0>"|} direct_plan;
  assert_contains "direct plan records empty component ids"
    {|"componentExpressionIds": []|} direct_plan;
  assert_contains "direct plan records empty component types"
    {|"componentTypes": []|} direct_plan;
  assert_contains "direct plan records empty components"
    {|"components": []|} direct_plan;
  assert_contains "direct plan reports empty bytes expressions supported"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_not_contains "direct plan does not fall back for empty bytes"
    "compact-expression-fallback" direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "direct draft records empty bytes concat opcode"
    {|"opcode": "draft.expr.bytes-concat"|} direct_draft;
  assert_contains "direct draft records empty component ids"
    {|"componentExpressionIds": []|} direct_draft;
  assert_contains "direct draft records empty component types"
    {|"componentTypes": []|} direct_draft;
  assert_contains "direct draft records empty component input wires"
    {|"componentExpressionInputWireIds": []|} direct_draft;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "direct encoder input records empty component types"
    {|"componentTypes": []|} direct_encoder_input;
  assert_contains "direct encoder input validates empty concat payloads"
    {|"payloadsComplete": true|} direct_encoder_input

let test_midnight_direct_plan_structures_slice _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let bytes width =
    { M.picture = Some (Printf.sprintf "X(%d)" width);
      usage = None;
      compact_type = Printf.sprintf "Bytes<%d>" width }
  in
  let source_decl =
    { M.source_name = "SOURCE-VALUE";
      compact_name = "source_value";
      group_path = [];
      storage = M.Linkage;
      value_type = bytes 5;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let target_decl =
    { M.source_name = "LEFT-PART";
      compact_name = "left_part";
      group_path = [];
      storage = M.Working;
      value_type = bytes 2;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let slice_expr =
    { M.source = "slice<2>(SOURCE-VALUE, 1)";
      compact = "slice<2>(source_value, 1)" }
  in
  let target_expr = { M.source = "LEFT-PART"; compact = "left_part" } in
  let ir =
    { M.contract_name = "DIRECT-SLICE-PLAN";
      compact_name = "direct_slice_plan";
      synthetic_values = [];
      declarations = [ source_decl; target_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "SLICE-BYTES";
            compact_name = "slice_bytes";
            public_args = [ source_decl ];
            return_type = "Bytes<2>";
            body =
              [
                M.Assign
                  { target = target_expr;
                    source = slice_expr;
                    disclosure = false;
                    loc };
                M.Return { value = target_expr; value_type = "Bytes<2>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "direct plan records eligible slice circuit"
    {|"eligibleCircuits": [ "slice_bytes" ]|} direct_plan;
  assert_contains "direct plan exposes slice node"
    {|"kind": "slice"|} direct_plan;
  assert_contains "direct plan exposes slice support"
    {|"emitterKind": "slice"|} direct_plan;
  assert_contains "direct plan records slice compact text"
    {|"compact": "slice<2>(source_value, 1)"|} direct_plan;
  assert_contains "direct plan records slice type"
    {|"type": "Bytes<2>"|} direct_plan;
  assert_contains "direct plan records slice width" {|"width": 2|}
    direct_plan;
  assert_contains "direct plan records slice offset" {|"offset": 1|}
    direct_plan;
  assert_contains "direct plan records slice source id"
    {|"sourceExpressionId": "|} direct_plan;
  assert_contains "direct plan records slice source type"
    {|"sourceType": "Bytes<5>"|} direct_plan;
  assert_contains "direct plan records slice source expression"
    {|"sourceExpression": {|} direct_plan;
  assert_contains "direct plan reports slice expressions supported"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_not_contains "direct plan does not fall back for slice"
    "compact-expression-fallback" direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "direct draft records slice opcode"
    {|"opcode": "draft.expr.slice"|} direct_draft;
  assert_contains "direct draft records slice width" {|"sliceWidth": 2|}
    direct_draft;
  assert_contains "direct draft records slice offset" {|"sliceOffset": 1|}
    direct_draft;
  assert_contains "direct draft records slice source id"
    {|"sourceExpressionId": "|} direct_draft;
  assert_contains "direct draft records slice source type"
    {|"sourceType": "Bytes<5>"|} direct_draft;
  assert_contains "direct draft records slice source input wire"
    {|"sourceExpressionInputWireId": "|} direct_draft;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "direct encoder input records slice source type"
    {|"sourceType": "Bytes<5>"|} direct_encoder_input;
  assert_contains "direct encoder input validates slice payloads"
    {|"payloadsComplete": true|} direct_encoder_input

let test_midnight_direct_plan_types_indexed_slice_receiver _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let bytes width =
    { M.picture = Some (Printf.sprintf "X(%d)" width);
      usage = None;
      compact_type = Printf.sprintf "Bytes<%d>" width }
  in
  let uint =
    { M.picture = Some "9(18)"; usage = None; compact_type = "Uint<64>" }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let source_decl = decl M.Linkage "SOURCE-VALUE" "source_value" (bytes 5) in
  let index_decl = decl M.Linkage "INPUT-IDX" "input_idx" uint in
  let target_decl = decl M.Working "SELECTED-BYTE" "selected_byte" (bytes 1) in
  let expr compact = { M.source = compact; compact } in
  let source_expr = expr "slice<3>(source_value, 1)[input_idx]" in
  let target_expr = expr "selected_byte" in
  let ir =
    { M.contract_name = "DIRECT-INDEXED-SLICE-PLAN";
      compact_name = "direct_indexed_slice_plan";
      synthetic_values = [];
      declarations = [ source_decl; index_decl; target_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "INDEX-SLICE";
            compact_name = "index_slice";
            public_args = [ source_decl; index_decl ];
            return_type = "Bytes<1>";
            body =
              [
                M.Assign
                  { target = target_expr;
                    source = source_expr;
                    disclosure = false;
                    loc };
                M.Return { value = target_expr; value_type = "Bytes<1>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "indexed slice plan records eligible circuit"
    {|"eligibleCircuits": [ "index_slice" ]|} direct_plan;
  assert_contains "indexed slice plan records ready circuit"
    {|"emitterReadyCircuits": [ "index_slice" ]|} direct_plan;
  assert_contains "indexed slice plan records index node"
    {|"kind": "index-access"|} direct_plan;
  assert_contains "indexed slice plan records slice receiver"
    {|"kind": "slice"|} direct_plan;
  assert_contains "indexed slice plan types receiver slice"
    {|"receiverType": "Bytes<3>"|} direct_plan;
  assert_contains "indexed slice plan types index expression"
    {|"indexType": "Uint<64>"|} direct_plan;
  assert_contains "indexed slice plan types selected byte"
    {|"resultType": "Bytes<1>"|} direct_plan;
  assert_not_contains "indexed slice plan has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  assert_not_contains "indexed slice plan has no index receiver blocker"
    "unsupported-index-access-receiver-type" direct_plan;
  assert_not_contains "indexed slice plan has no compact fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "indexed slice raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "indexed slice raw artifact keeps slice opcode"
    "encode.expr.slice" direct_raw_artifact;
  assert_contains "indexed slice raw artifact keeps index opcode"
    "encode.expr.index-access" direct_raw_artifact

let test_midnight_direct_plan_blocks_malformed_slice _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let bytes width =
    { M.picture = Some (Printf.sprintf "X(%d)" width);
      usage = None;
      compact_type = Printf.sprintf "Bytes<%d>" width }
  in
  let uint =
    { M.picture = Some "9(18)"; usage = None; compact_type = "Uint<64>" }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let source_decl = decl M.Linkage "SOURCE-VALUE" "source_value" (bytes 5) in
  let count_decl = decl M.Linkage "COUNT" "count" uint in
  let target_decl = decl M.Working "LEFT-PART" "left_part" (bytes 2) in
  let expr compact = { M.source = compact; compact } in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-BAD-SLICE-PLAN";
      compact_name = "direct_bad_slice_plan";
      synthetic_values = [];
      declarations = [ source_decl; count_decl; target_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "SLICE-BYTES";
            compact_name = "slice_bytes";
            public_args = [ source_decl; count_decl ];
            return_type = "Bytes<2>";
            body =
              [
                assign "left_part" "slice<2>(count, 0)";
                assign "left_part" "slice<3>(source_value, 4)";
                M.Return { value = expr "left_part"; value_type = "Bytes<2>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "bad slice plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "slice_bytes" ]|} direct_plan;
  assert_contains "bad slice plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "bad slice plan records blocked circuit"
    {|"emitterBlockedCircuits": [ "slice_bytes" ]|} direct_plan;
  assert_contains "bad slice plan keeps slice nodes structured"
    {|"kind": "slice"|} direct_plan;
  assert_contains "bad slice plan records non-byte source type"
    {|"sourceType": "Uint<64>"|} direct_plan;
  assert_contains "bad slice plan records byte source type"
    {|"sourceType": "Bytes<5>"|} direct_plan;
  assert_contains "bad slice plan records out-of-bounds width" {|"width": 3|}
    direct_plan;
  assert_contains "bad slice plan records out-of-bounds offset" {|"offset": 4|}
    direct_plan;
  assert_contains "bad slice plan reports source type blocker"
    {|"unsupported-slice-source-type"|} direct_plan;
  assert_contains "bad slice plan reports bounds blocker"
    {|"unsupported-slice-bounds"|} direct_plan;
  assert_contains "bad slice plan marks expressions unsupported"
    {|"allExpressionsSupported": false|} direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "bad slice encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "bad slice encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains "bad slice encoder input keeps source type reason"
    {|"unsupported-slice-source-type"|} direct_encoder_input;
  assert_contains "bad slice encoder input keeps bounds reason"
    {|"unsupported-slice-bounds"|} direct_encoder_input

let test_midnight_direct_plan_structures_conditional_expression _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let bytes width =
    { M.picture = Some (Printf.sprintf "X(%d)" width);
      usage = None;
      compact_type = Printf.sprintf "Bytes<%d>" width }
  in
  let bool_type =
    { M.picture = None; usage = None; compact_type = "Boolean" }
  in
  let flag_decl =
    { M.source_name = "FLAG";
      compact_name = "flag";
      group_path = [];
      storage = M.Linkage;
      value_type = bool_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let yes_decl =
    { M.source_name = "YES-VALUE";
      compact_name = "yes_value";
      group_path = [];
      storage = M.Linkage;
      value_type = bytes 2;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let no_decl =
    { M.source_name = "NO-VALUE";
      compact_name = "no_value";
      group_path = [];
      storage = M.Linkage;
      value_type = bytes 2;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let choice_decl =
    { M.source_name = "CHOICE";
      compact_name = "choice";
      group_path = [];
      storage = M.Working;
      value_type = bytes 2;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let conditional_expr =
    { M.source = "(FLAG ? YES-VALUE : NO-VALUE)";
      compact = "(flag ? yes_value : no_value)" }
  in
  let target_expr = { M.source = "CHOICE"; compact = "choice" } in
  let ir =
    { M.contract_name = "DIRECT-CONDITIONAL-PLAN";
      compact_name = "direct_conditional_plan";
      synthetic_values = [];
      declarations = [ flag_decl; yes_decl; no_decl; choice_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "CHOOSE-BYTES";
            compact_name = "choose_bytes";
            public_args = [ flag_decl; yes_decl; no_decl ];
            return_type = "Bytes<2>";
            body =
              [
                M.Assign
                  { target = target_expr;
                    source = conditional_expr;
                    disclosure = false;
                    loc };
                M.Return { value = target_expr; value_type = "Bytes<2>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "direct plan records eligible conditional circuit"
    {|"eligibleCircuits": [ "choose_bytes" ]|} direct_plan;
  assert_contains "direct plan exposes conditional node"
    {|"kind": "conditional"|} direct_plan;
  assert_contains "direct plan exposes conditional support"
    {|"emitterKind": "conditional"|} direct_plan;
  assert_contains "direct plan records conditional compact text"
    {|"compact": "(flag ? yes_value : no_value)"|} direct_plan;
  assert_contains "direct plan records conditional result type"
    {|"resultType": "Bytes<2>"|} direct_plan;
  assert_contains "direct plan records conditional condition id"
    {|"conditionExpressionId": "|} direct_plan;
  assert_contains "direct plan records conditional condition type"
    {|"conditionType": "Boolean"|} direct_plan;
  assert_contains "direct plan records conditional then id"
    {|"thenExpressionId": "|} direct_plan;
  assert_contains "direct plan records conditional then type"
    {|"thenType": "Bytes<2>"|} direct_plan;
  assert_contains "direct plan records conditional else id"
    {|"elseExpressionId": "|} direct_plan;
  assert_contains "direct plan records conditional else type"
    {|"elseType": "Bytes<2>"|} direct_plan;
  assert_contains "direct plan records conditional condition"
    {|"condition": {|} direct_plan;
  assert_contains "direct plan records conditional then branch"
    {|"thenBranch": {|} direct_plan;
  assert_contains "direct plan records conditional else branch"
    {|"elseBranch": {|} direct_plan;
  assert_contains "direct plan reports conditional expressions supported"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_not_contains "direct plan does not fall back for conditional"
    "compact-expression-fallback" direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "direct draft records conditional opcode"
    {|"opcode": "draft.expr.conditional"|} direct_draft;
  assert_contains "direct draft records conditional condition id"
    {|"conditionExpressionId": "|} direct_draft;
  assert_contains "direct draft records conditional condition type"
    {|"conditionType": "Boolean"|} direct_draft;
  assert_contains "direct draft records conditional then id"
    {|"thenExpressionId": "|} direct_draft;
  assert_contains "direct draft records conditional then type"
    {|"thenType": "Bytes<2>"|} direct_draft;
  assert_contains "direct draft records conditional else id"
    {|"elseExpressionId": "|} direct_draft;
  assert_contains "direct draft records conditional else type"
    {|"elseType": "Bytes<2>"|} direct_draft;
  assert_contains "direct draft records conditional condition wire"
    {|"conditionInputWireId": "|} direct_draft;
  assert_contains "direct draft records conditional then wire"
    {|"thenInputWireId": "|} direct_draft;
  assert_contains "direct draft records conditional else wire"
    {|"elseInputWireId": "|} direct_draft;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "direct encoder input records conditional opcode"
    {|"wireOpcode": "wire.expr.conditional"|} direct_encoder_input;
  assert_contains "direct encoder input records conditional condition type"
    {|"conditionType": "Boolean"|} direct_encoder_input;
  assert_contains "direct encoder input records conditional branch type"
    {|"thenType": "Bytes<2>"|} direct_encoder_input;
  assert_contains "direct encoder input records conditional else type"
    {|"elseType": "Bytes<2>"|} direct_encoder_input;
  assert_contains "direct encoder input validates conditional payloads"
    {|"payloadsComplete": true|} direct_encoder_input

let test_midnight_direct_plan_structures_unary_not_expression _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let bool_type =
    { M.picture = None; usage = None; compact_type = "Boolean" }
  in
  let flag_decl =
    { M.source_name = "FLAG";
      compact_name = "flag";
      group_path = [];
      storage = M.Linkage;
      value_type = bool_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let negated_decl =
    { M.source_name = "NEGATED-FLAG";
      compact_name = "negated_flag";
      group_path = [];
      storage = M.Working;
      value_type = bool_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let unary_expr = { M.source = "NOT FLAG"; compact = "!(flag)" } in
  let target_expr =
    { M.source = "NEGATED-FLAG"; compact = "negated_flag" }
  in
  let ir =
    { M.contract_name = "DIRECT-UNARY-NOT-PLAN";
      compact_name = "direct_unary_not_plan";
      synthetic_values = [];
      declarations = [ flag_decl; negated_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "NEGATE-FLAG";
            compact_name = "negate_flag";
            public_args = [ flag_decl ];
            return_type = "Boolean";
            body =
              [
                M.Assign
                  { target = target_expr;
                    source = unary_expr;
                    disclosure = false;
                    loc };
                M.Return { value = target_expr; value_type = "Boolean"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "direct plan records eligible unary-not circuit"
    {|"eligibleCircuits": [ "negate_flag" ]|} direct_plan;
  assert_contains "direct plan exposes unary-op node" {|"kind": "unary-op"|}
    direct_plan;
  assert_contains "direct plan exposes unary-op support"
    {|"emitterKind": "unary-op"|} direct_plan;
  assert_contains "direct plan records unary compact text" {|"compact": "!(flag)"|}
    direct_plan;
  assert_contains "direct plan records unary operator" {|"operator": "!"|}
    direct_plan;
  assert_contains "direct plan records unary operator kind"
    {|"operatorKind": "not"|} direct_plan;
  assert_contains "direct plan records unary result type"
    {|"resultType": "Boolean"|} direct_plan;
  assert_contains "direct plan records unary operand id"
    {|"operandExpressionId": "|} direct_plan;
  assert_contains "direct plan records unary operand type"
    {|"operandType": "Boolean"|} direct_plan;
  assert_contains "direct plan records unary operand" {|"operand": {|}
    direct_plan;
  assert_contains "direct plan reports unary expressions supported"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_not_contains "direct plan does not fall back for unary not"
    "compact-expression-fallback" direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "direct draft records unary opcode"
    {|"opcode": "draft.expr.unary-op"|} direct_draft;
  assert_contains "direct draft records unary operator"
    {|"operator": "!"|} direct_draft;
  assert_contains "direct draft records unary operator kind"
    {|"operatorKind": "not"|} direct_draft;
  assert_contains "direct draft records unary operand id"
    {|"operandExpressionId": "|} direct_draft;
  assert_contains "direct draft records unary operand type"
    {|"operandType": "Boolean"|} direct_draft;
  assert_contains "direct draft records unary operand wire"
    {|"operandInputWireId": "|} direct_draft;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "direct encoder input records unary opcode"
    {|"wireOpcode": "wire.expr.unary-op"|} direct_encoder_input;
  assert_contains "direct encoder input records unary operand type"
    {|"operandType": "Boolean"|} direct_encoder_input;
  assert_contains "direct encoder input validates unary payloads"
    {|"payloadsComplete": true|} direct_encoder_input

let test_midnight_direct_plan_structures_data_constr_call_expression _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let raw_decl =
    { M.source_name = "RAW-DATUM";
      compact_name = "raw_datum";
      group_path = [];
      storage = M.Linkage;
      value_type = value_type "Field";
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let tag_decl =
    { M.source_name = "FIELD-TAG";
      compact_name = "field_tag";
      group_path = [];
      storage = M.Working;
      value_type = value_type "Uint<64>";
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let bytes_decl =
    { M.source_name = "FIELD-BYTES";
      compact_name = "field_bytes";
      group_path = [];
      storage = M.Working;
      value_type = value_type "Bytes<32>";
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let tag_expr =
    { M.source = "CALL data-constr-tag"; compact = "data_constr_tag(raw_datum)" }
  in
  let bytes_expr =
    { M.source = "CALL data-constr-field-bytes";
      compact = "data_constr_field_bytes(raw_datum, 0)" }
  in
  let ir =
    { M.contract_name = "DIRECT-DATA-CONSTR-PLAN";
      compact_name = "direct_data_constr_plan";
      synthetic_values = [];
      declarations = [ raw_decl; tag_decl; bytes_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "INSPECT-DATA";
            compact_name = "inspect_data";
            public_args = [ raw_decl ];
            return_type = "Uint<64>";
            body =
              [
                M.Assign
                  { target = { M.source = "FIELD-TAG"; compact = "field_tag" };
                    source = tag_expr;
                    disclosure = false;
                    loc };
                M.Assign
                  { target =
                      { M.source = "FIELD-BYTES"; compact = "field_bytes" };
                    source = bytes_expr;
                    disclosure = false;
                    loc };
                M.Return
                  { value = { M.source = "FIELD-TAG"; compact = "field_tag" };
                    value_type = "Uint<64>";
                    loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "direct plan records eligible data-constr circuit"
    {|"eligibleCircuits": [ "inspect_data" ]|} direct_plan;
  assert_contains "direct plan exposes data-constr node"
    {|"kind": "data-constr-call"|} direct_plan;
  assert_contains "direct plan exposes data-constr support"
    {|"emitterKind": "data-constr-call"|} direct_plan;
  assert_contains "direct plan records tag helper"
    {|"functionName": "data_constr_tag"|} direct_plan;
  assert_contains "direct plan records bytes helper"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "direct plan records tag result type"
    {|"resultType": "Uint<64>"|} direct_plan;
  assert_contains "direct plan records bytes result type"
    {|"resultType": "Bytes<32>"|} direct_plan;
  assert_contains "direct plan records helper argument ids"
    {|"argumentExpressionIds": [|} direct_plan;
  assert_contains "direct plan records tag helper argument types"
    {|"argumentTypes": [ "Field" ]|} direct_plan;
  assert_contains "direct plan records field helper argument types"
    {|"argumentTypes": [ "Field", "Uint<64>" ]|} direct_plan;
  assert_contains "direct plan records helper arguments" {|"arguments": [|}
    direct_plan;
  assert_contains "direct plan reports data-constr expressions supported"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_not_contains "direct plan does not fall back for data-constr"
    "compact-expression-fallback" direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "direct draft records data-constr opcode"
    {|"opcode": "draft.expr.data-constr-call"|} direct_draft;
  assert_contains "direct draft records data-constr function name"
    {|"functionName": "data_constr_field_bytes"|} direct_draft;
  assert_contains "direct draft records data-constr argument ids"
    {|"argumentExpressionIds": [|} direct_draft;
  assert_contains "direct draft records data-constr argument types"
    {|"argumentTypes": [ "Field", "Uint<64>" ]|} direct_draft;
  assert_contains "direct draft records data-constr argument wires"
    {|"argumentExpressionInputWireIds": [|} direct_draft;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "direct encoder input records data-constr opcode"
    {|"wireOpcode": "wire.expr.data-constr-call"|} direct_encoder_input;
  assert_contains "direct encoder input records data-constr argument types"
    {|"argumentTypes": [ "Field", "Uint<64>" ]|} direct_encoder_input;
  assert_contains "direct encoder input validates data-constr payloads"
    {|"payloadsComplete": true|} direct_encoder_input

let test_midnight_direct_plan_infers_concat_data_constr_byte_width _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let decl storage source_name compact_name compact_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type = value_type compact_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let raw_decl = decl M.Linkage "RAW-DATUM" "raw_datum" "Field" in
  let joined_decl = decl M.Working "JOINED" "joined" "Bytes<3>" in
  let expr compact = { M.source = compact; compact } in
  let source_expr =
    expr {|Bytes[...data_constr_field_bytes(raw_datum, 0), ...pad(1, "!")]|}
  in
  let target_expr = expr "joined" in
  let ir =
    { M.contract_name = "DIRECT-DATA-CONSTR-CONCAT-PLAN";
      compact_name = "direct_data_constr_concat_plan";
      synthetic_values = [];
      declarations = [ raw_decl; joined_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "JOIN-DATA";
            compact_name = "join_data";
            public_args = [ raw_decl ];
            return_type = "Bytes<3>";
            body =
              [
                M.Assign
                  { target = target_expr;
                    source = source_expr;
                    disclosure = false;
                    loc };
                M.Return { value = target_expr; value_type = "Bytes<3>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "data-constr concat plan records eligible circuit"
    {|"eligibleCircuits": [ "join_data" ]|} direct_plan;
  assert_contains "data-constr concat plan records ready circuit"
    {|"emitterReadyCircuits": [ "join_data" ]|} direct_plan;
  assert_contains "data-constr concat plan records concat node"
    {|"kind": "bytes-concat"|} direct_plan;
  assert_contains "data-constr concat plan records data helper node"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "data-constr concat plan infers helper width"
    {|"resultType": "Bytes<2>"|} direct_plan;
  assert_contains "data-constr concat plan records component widths"
    {|"componentTypes": [ "Bytes<2>", "Bytes<1>" ]|} direct_plan;
  assert_not_contains "data-constr concat plan has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  assert_not_contains "data-constr concat plan has no concat blocker"
    "unsupported-bytes-concat-component-type" direct_plan;
  assert_not_contains "data-constr concat plan has no fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "data-constr concat raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "data-constr concat raw artifact keeps data opcode"
    "encode.expr.data-constr-call" direct_raw_artifact;
  assert_contains "data-constr concat raw artifact keeps concat opcode"
    "encode.expr.bytes-concat" direct_raw_artifact

let test_midnight_direct_plan_infers_concat_conditional_data_constr_byte_width
    _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let decl storage source_name compact_name compact_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type = value_type compact_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let raw_decl = decl M.Linkage "RAW-DATUM" "raw_datum" "Field" in
  let flag_decl = decl M.Linkage "USE-RAW" "use_raw" "Boolean" in
  let joined_decl = decl M.Working "JOINED" "joined" "Bytes<3>" in
  let expr compact = { M.source = compact; compact } in
  let source_expr =
    expr
      {|Bytes[...(use_raw ? data_constr_field_bytes(raw_datum, 0) : pad(2, "!!")), ...pad(1, "!")]|}
  in
  let target_expr = expr "joined" in
  let ir =
    { M.contract_name = "DIRECT-DATA-CONSTR-CONCAT-CONDITIONAL-PLAN";
      compact_name = "direct_data_constr_concat_conditional_plan";
      synthetic_values = [];
      declarations = [ raw_decl; flag_decl; joined_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "JOIN-CONDITIONAL-DATA";
            compact_name = "join_conditional_data";
            public_args = [ raw_decl; flag_decl ];
            return_type = "Bytes<3>";
            body =
              [
                M.Assign
                  { target = target_expr;
                    source = source_expr;
                    disclosure = false;
                    loc };
                M.Return { value = target_expr; value_type = "Bytes<3>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "conditional data-constr concat plan records eligible circuit"
    {|"eligibleCircuits": [ "join_conditional_data" ]|} direct_plan;
  assert_contains "conditional data-constr concat plan records ready circuit"
    {|"emitterReadyCircuits": [ "join_conditional_data" ]|} direct_plan;
  assert_contains "conditional data-constr concat plan records concat node"
    {|"kind": "bytes-concat"|} direct_plan;
  assert_contains "conditional data-constr concat plan records conditional node"
    {|"kind": "conditional"|} direct_plan;
  assert_contains "conditional data-constr concat plan records data helper node"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "conditional data-constr concat plan infers helper width"
    {|"resultType": "Bytes<2>"|} direct_plan;
  assert_contains "conditional data-constr concat plan records branch width"
    {|"thenType": "Bytes<2>"|} direct_plan;
  assert_contains "conditional data-constr concat plan records component widths"
    {|"componentTypes": [ "Bytes<2>", "Bytes<1>" ]|} direct_plan;
  assert_not_contains
    "conditional data-constr concat plan has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  assert_not_contains "conditional data-constr concat plan has no concat blocker"
    "unsupported-bytes-concat-component-type" direct_plan;
  assert_not_contains "conditional data-constr concat plan has no branch blocker"
    "unsupported-conditional-branch-type" direct_plan;
  assert_not_contains "conditional data-constr concat plan has no fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "conditional data-constr concat raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "conditional data-constr concat raw artifact keeps data opcode"
    "encode.expr.data-constr-call" direct_raw_artifact;
  assert_contains "conditional data-constr concat raw artifact keeps concat opcode"
    "encode.expr.bytes-concat" direct_raw_artifact;
  assert_contains
    "conditional data-constr concat raw artifact keeps conditional opcode"
    "encode.expr.conditional" direct_raw_artifact

let test_midnight_direct_plan_infers_conditional_data_constr_byte_width _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let decl storage source_name compact_name compact_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type = value_type compact_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let raw_decl = decl M.Linkage "RAW-DATUM" "raw_datum" "Field" in
  let flag_decl = decl M.Linkage "USE-RAW" "use_raw" "Boolean" in
  let selected_decl = decl M.Working "SELECTED" "selected" "Bytes<2>" in
  let expr compact = { M.source = compact; compact } in
  let source_expr =
    expr {|(use_raw ? data_constr_field_bytes(raw_datum, 0) : pad(2, "!!"))|}
  in
  let target_expr = expr "selected" in
  let ir =
    { M.contract_name = "DIRECT-DATA-CONSTR-CONDITIONAL-PLAN";
      compact_name = "direct_data_constr_conditional_plan";
      synthetic_values = [];
      declarations = [ raw_decl; flag_decl; selected_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "SELECT-DATA";
            compact_name = "select_data";
            public_args = [ raw_decl; flag_decl ];
            return_type = "Bytes<2>";
            body =
              [
                M.Assign
                  { target = target_expr;
                    source = source_expr;
                    disclosure = false;
                    loc };
                M.Return { value = target_expr; value_type = "Bytes<2>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "data-constr conditional plan records eligible circuit"
    {|"eligibleCircuits": [ "select_data" ]|} direct_plan;
  assert_contains "data-constr conditional plan records ready circuit"
    {|"emitterReadyCircuits": [ "select_data" ]|} direct_plan;
  assert_contains "data-constr conditional plan records conditional node"
    {|"kind": "conditional"|} direct_plan;
  assert_contains "data-constr conditional plan records data helper node"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "data-constr conditional plan infers helper width"
    {|"resultType": "Bytes<2>"|} direct_plan;
  assert_contains "data-constr conditional plan records then type"
    {|"thenType": "Bytes<2>"|} direct_plan;
  assert_contains "data-constr conditional plan records else type"
    {|"elseType": "Bytes<2>"|} direct_plan;
  assert_not_contains "data-constr conditional plan has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  assert_not_contains "data-constr conditional plan has no branch blocker"
    "unsupported-conditional-branch-type" direct_plan;
  assert_not_contains "data-constr conditional plan has no fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "data-constr conditional raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "data-constr conditional raw artifact keeps data opcode"
    "encode.expr.data-constr-call" direct_raw_artifact;
  assert_contains "data-constr conditional raw artifact keeps conditional opcode"
    "encode.expr.conditional" direct_raw_artifact

let test_midnight_direct_plan_infers_hash_data_constr_byte_width _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let decl storage source_name compact_name compact_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type = value_type compact_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let raw_decl = decl M.Linkage "RAW-DATUM" "raw_datum" "Field" in
  let digest_decl = decl M.Working "DIGEST" "digest" "Bytes<32>" in
  let expr compact = { M.source = compact; compact } in
  let source_expr =
    expr
      {|persistentHash<Bytes<2>>(data_constr_field_bytes(raw_datum, 0))|}
  in
  let target_expr = expr "digest" in
  let ir =
    { M.contract_name = "DIRECT-DATA-CONSTR-HASH-PLAN";
      compact_name = "direct_data_constr_hash_plan";
      synthetic_values = [];
      declarations = [ raw_decl; digest_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "HASH-DATA";
            compact_name = "hash_data";
            public_args = [ raw_decl ];
            return_type = "Bytes<32>";
            body =
              [
                M.Assign
                  { target = target_expr;
                    source = source_expr;
                    disclosure = false;
                    loc };
                M.Return { value = target_expr; value_type = "Bytes<32>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "data-constr hash plan records eligible circuit"
    {|"eligibleCircuits": [ "hash_data" ]|} direct_plan;
  assert_contains "data-constr hash plan records ready circuit"
    {|"emitterReadyCircuits": [ "hash_data" ]|} direct_plan;
  assert_contains "data-constr hash plan records persistent hash node"
    {|"kind": "persistent-hash"|} direct_plan;
  assert_contains "data-constr hash plan records hash type argument"
    {|"typeArguments": [ "Bytes<2>" ]|} direct_plan;
  assert_contains "data-constr hash plan records data helper node"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "data-constr hash plan infers helper width"
    {|"resultType": "Bytes<2>"|} direct_plan;
  assert_not_contains "data-constr hash plan has no hash argument blocker"
    "unsupported-persistent-hash-argument-type" direct_plan;
  assert_not_contains "data-constr hash plan has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  assert_not_contains "data-constr hash plan has no fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "data-constr hash raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "data-constr hash raw artifact keeps data opcode"
    "encode.expr.data-constr-call" direct_raw_artifact;
  assert_contains "data-constr hash raw artifact keeps hash opcode"
    "encode.expr.persistent-hash" direct_raw_artifact

let test_midnight_direct_plan_infers_equality_data_constr_byte_width _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let decl storage source_name compact_name compact_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type = value_type compact_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let raw_decl = decl M.Linkage "RAW-DATUM" "raw_datum" "Field" in
  let expected_decl = decl M.Linkage "EXPECTED" "expected" "Bytes<2>" in
  let expr compact = { M.source = compact; compact } in
  let condition =
    expr {|data_constr_field_bytes(raw_datum, 0) == expected|}
  in
  let ir =
    { M.contract_name = "DIRECT-DATA-CONSTR-EQUALITY-PLAN";
      compact_name = "direct_data_constr_equality_plan";
      synthetic_values = [];
      declarations = [ raw_decl; expected_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "CHECK-DATA";
            compact_name = "check_data";
            public_args = [ raw_decl; expected_decl ];
            return_type = "Uint<64>";
            body =
              [
                M.If
                  { condition;
                    then_body =
                      [
                        M.Return
                          { value = expr "1"; value_type = "Uint<64>"; loc };
                      ];
                    else_body =
                      [
                        M.Return
                          { value = expr "0"; value_type = "Uint<64>"; loc };
                      ];
                    loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "data-constr equality plan records eligible circuit"
    {|"eligibleCircuits": [ "check_data" ]|} direct_plan;
  assert_contains "data-constr equality plan records ready circuit"
    {|"emitterReadyCircuits": [ "check_data" ]|} direct_plan;
  assert_contains "data-constr equality plan records binary node"
    {|"kind": "binary-op"|} direct_plan;
  assert_contains "data-constr equality plan records equality operator"
    {|"operator": "=="|} direct_plan;
  assert_contains "data-constr equality plan records data helper node"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "data-constr equality plan infers helper width"
    {|"resultType": "Bytes<2>"|} direct_plan;
  assert_contains "data-constr equality plan records left type"
    {|"leftType": "Bytes<2>"|} direct_plan;
  assert_contains "data-constr equality plan records right type"
    {|"rightType": "Bytes<2>"|} direct_plan;
  assert_not_contains "data-constr equality plan has no equality blocker"
    "unsupported-binary-equality-operand-type" direct_plan;
  assert_not_contains "data-constr equality plan has no if blocker"
    "unsupported-if-condition-type" direct_plan;
  assert_not_contains "data-constr equality plan has no fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "data-constr equality raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "data-constr equality raw artifact keeps data opcode"
    "encode.expr.data-constr-call" direct_raw_artifact;
  assert_contains "data-constr equality raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact

let test_midnight_direct_plan_infers_nested_guard_data_constr_byte_width _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let decl storage source_name compact_name compact_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type = value_type compact_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let raw_decl = decl M.Linkage "RAW-DATUM" "raw_datum" "Field" in
  let expected_decl = decl M.Linkage "EXPECTED" "expected" "Bytes<2>" in
  let allowed_decl = decl M.Linkage "ALLOWED" "allowed" "Boolean" in
  let expr compact = { M.source = compact; compact } in
  let condition =
    expr {|(!(data_constr_field_bytes(raw_datum, 0) != expected) && allowed)|}
  in
  let ir =
    { M.contract_name = "DIRECT-DATA-CONSTR-NESTED-GUARD-PLAN";
      compact_name = "direct_data_constr_nested_guard_plan";
      synthetic_values = [];
      declarations = [ raw_decl; expected_decl; allowed_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "CHECK-DATA";
            compact_name = "check_data";
            public_args = [ raw_decl; expected_decl; allowed_decl ];
            return_type = "Uint<64>";
            body =
              [
                M.If
                  { condition;
                    then_body =
                      [
                        M.Return
                          { value = expr "1"; value_type = "Uint<64>"; loc };
                      ];
                    else_body =
                      [
                        M.Return
                          { value = expr "0"; value_type = "Uint<64>"; loc };
                      ];
                    loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "nested guard data-constr plan records eligible circuit"
    {|"eligibleCircuits": [ "check_data" ]|} direct_plan;
  assert_contains "nested guard data-constr plan records ready circuit"
    {|"emitterReadyCircuits": [ "check_data" ]|} direct_plan;
  assert_contains "nested guard data-constr plan records boolean operator"
    {|"operator": "&&"|} direct_plan;
  assert_contains "nested guard data-constr plan records unary operator"
    {|"kind": "unary-op"|} direct_plan;
  assert_contains "nested guard data-constr plan records equality operator"
    {|"operator": "!="|} direct_plan;
  assert_contains "nested guard data-constr plan records data helper node"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "nested guard data-constr plan infers helper width"
    {|"resultType": "Bytes<2>"|} direct_plan;
  assert_contains "nested guard data-constr plan records equality left type"
    {|"leftType": "Bytes<2>"|} direct_plan;
  assert_contains "nested guard data-constr plan records equality right type"
    {|"rightType": "Bytes<2>"|} direct_plan;
  assert_not_contains "nested guard data-constr plan has no equality blocker"
    "unsupported-binary-equality-operand-type" direct_plan;
  assert_not_contains "nested guard data-constr plan has no boolean blocker"
    "unsupported-binary-boolean-operand-type" direct_plan;
  assert_not_contains "nested guard data-constr plan has no unary blocker"
    "unsupported-unary-operand-type" direct_plan;
  assert_not_contains "nested guard data-constr plan has no if blocker"
    "unsupported-if-condition-type" direct_plan;
  assert_not_contains "nested guard data-constr plan has no fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "nested guard data-constr raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "nested guard data-constr raw artifact keeps data opcode"
    "encode.expr.data-constr-call" direct_raw_artifact;
  assert_contains "nested guard data-constr raw artifact keeps unary opcode"
    "encode.expr.unary-op" direct_raw_artifact;
  assert_contains "nested guard data-constr raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact

let test_midnight_direct_plan_infers_includes_data_constr_byte_width _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let decl storage source_name compact_name compact_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type = value_type compact_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let raw_decl = decl M.Linkage "RAW-DATUM" "raw_datum" "Field" in
  let allowed_decl =
    decl M.Linkage "ALLOWED-FRAGMENTS" "allowed_fragments"
      "Vector<Bytes<2>>"
  in
  let expr compact = { M.source = compact; compact } in
  let condition =
    expr {|allowed_fragments.includes(data_constr_field_bytes(raw_datum, 0))|}
  in
  let ir =
    { M.contract_name = "DIRECT-DATA-CONSTR-INCLUDES-PLAN";
      compact_name = "direct_data_constr_includes_plan";
      synthetic_values = [];
      declarations = [ raw_decl; allowed_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "CHECK-DATA";
            compact_name = "check_data";
            public_args = [ raw_decl; allowed_decl ];
            return_type = "Uint<64>";
            body =
              [
                M.If
                  { condition;
                    then_body =
                      [
                        M.Return
                          { value = expr "1"; value_type = "Uint<64>"; loc };
                      ];
                    else_body =
                      [
                        M.Return
                          { value = expr "0"; value_type = "Uint<64>"; loc };
                      ];
                    loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "data-constr includes plan records eligible circuit"
    {|"eligibleCircuits": [ "check_data" ]|} direct_plan;
  assert_contains "data-constr includes plan records ready circuit"
    {|"emitterReadyCircuits": [ "check_data" ]|} direct_plan;
  assert_contains "data-constr includes plan records includes node"
    {|"kind": "includes-call"|} direct_plan;
  assert_contains "data-constr includes plan records receiver type"
    {|"receiverType": "Vector<Bytes<2>>"|} direct_plan;
  assert_contains "data-constr includes plan records needle type"
    {|"needleType": "Bytes<2>"|} direct_plan;
  assert_contains "data-constr includes plan records data helper node"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "data-constr includes plan infers helper width"
    {|"resultType": "Bytes<2>"|} direct_plan;
  assert_not_contains "data-constr includes plan has no needle blocker"
    "unsupported-includes-needle-type" direct_plan;
  assert_not_contains "data-constr includes plan has no receiver blocker"
    "unsupported-includes-receiver-type" direct_plan;
  assert_not_contains "data-constr includes plan has no if blocker"
    "unsupported-if-condition-type" direct_plan;
  assert_not_contains "data-constr includes plan has no fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "data-constr includes raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "data-constr includes raw artifact keeps data opcode"
    "encode.expr.data-constr-call" direct_raw_artifact;
  assert_contains "data-constr includes raw artifact keeps includes opcode"
    "encode.expr.includes-call" direct_raw_artifact

let test_midnight_direct_plan_infers_map_lookup_key_data_constr_byte_width
    _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let map_decl : Cabol_common.Ast.map_decl =
    { key_type = Cabol_common.Ast.MapBytestring;
      value_type = Cabol_common.Ast.MapInteger }
  in
  let decl ?map_of storage source_name compact_name compact_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type = value_type compact_type;
      map_of;
      occurs = None;
      value = None;
      loc }
  in
  let balances_decl =
    decl ~map_of:map_decl M.Linkage "BALANCES" "balances"
      "Map<Bytes<32>, Uint<64>>"
  in
  let raw_decl = decl M.Linkage "RAW-DATUM" "raw_datum" "Field" in
  let balance_decl = decl M.Working "BALANCE" "balance" "Uint<64>" in
  let expr compact = { M.source = compact; compact } in
  let lookup_expr =
    expr
      {|balances.lookup(Bytes[...data_constr_field_bytes(raw_datum, 0), ...pad(1, "!")])|}
  in
  let ir =
    { M.contract_name = "DIRECT-DATA-CONSTR-MAP-LOOKUP-PLAN";
      compact_name = "direct_data_constr_map_lookup_plan";
      synthetic_values = [];
      declarations = [ balances_decl; raw_decl; balance_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "LOOKUP-DATA";
            compact_name = "lookup_data";
            public_args = [ balances_decl; raw_decl ];
            return_type = "Uint<64>";
            body =
              [
                M.Assign
                  { target = expr "balance";
                    source = lookup_expr;
                    disclosure = false;
                    loc };
                M.Return { value = expr "balance"; value_type = "Uint<64>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "data-constr map lookup plan records eligible circuit"
    {|"eligibleCircuits": [ "lookup_data" ]|} direct_plan;
  assert_contains "data-constr map lookup plan records ready circuit"
    {|"emitterReadyCircuits": [ "lookup_data" ]|} direct_plan;
  assert_contains "data-constr map lookup plan records lookup node"
    {|"kind": "map-lookup"|} direct_plan;
  assert_contains "data-constr map lookup plan records map type"
    {|"mapType": "Map<Bytes<32>, Uint<64>>"|} direct_plan;
  assert_contains "data-constr map lookup plan records key type"
    {|"keyType": "Bytes<32>"|} direct_plan;
  assert_contains "data-constr map lookup plan records concat key"
    {|"kind": "bytes-concat"|} direct_plan;
  assert_contains "data-constr map lookup plan records concat widths"
    {|"componentTypes": [ "Bytes<31>", "Bytes<1>" ]|} direct_plan;
  assert_contains "data-constr map lookup plan records data helper node"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "data-constr map lookup plan infers helper width"
    {|"resultType": "Bytes<31>"|} direct_plan;
  assert_not_contains "data-constr map lookup plan has no key blocker"
    "unsupported-map-lookup-key-type" direct_plan;
  assert_not_contains "data-constr map lookup plan has no concat blocker"
    "unsupported-bytes-concat-component-type" direct_plan;
  assert_not_contains "data-constr map lookup plan has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  assert_not_contains "data-constr map lookup plan has no fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "data-constr map lookup raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "data-constr map lookup raw artifact keeps data opcode"
    "encode.expr.data-constr-call" direct_raw_artifact;
  assert_contains "data-constr map lookup raw artifact keeps concat opcode"
    "encode.expr.bytes-concat" direct_raw_artifact;
  assert_contains "data-constr map lookup raw artifact keeps lookup opcode"
    "encode.expr.map-lookup" direct_raw_artifact

let test_midnight_direct_plan_blocks_untyped_data_constr_byte_width _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let decl storage source_name compact_name compact_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type = value_type compact_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let raw_decl = decl M.Linkage "RAW-DATUM" "raw_datum" "Field" in
  let expr compact = { M.source = compact; compact } in
  let length_expr =
    expr {|data_constr_field_bytes(raw_datum, 0).length|}
  in
  let ir =
    { M.contract_name = "DIRECT-UNTYPED-DATA-CONSTR-BYTES-PLAN";
      compact_name = "direct_untyped_data_constr_bytes_plan";
      synthetic_values = [];
      declarations = [ raw_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "MEASURE-DATA";
            compact_name = "measure_data";
            public_args = [ raw_decl ];
            return_type = "Uint<64>";
            body =
              [
                M.Return
                  { value = length_expr; value_type = "Uint<64>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "untyped data-constr byte plan records eligible circuit"
    {|"eligibleCircuits": [ "measure_data" ]|} direct_plan;
  assert_contains "untyped data-constr byte plan records no ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "untyped data-constr byte plan records blocked circuit"
    {|"emitterBlockedCircuits": [ "measure_data" ]|} direct_plan;
  assert_contains "untyped data-constr byte plan records length node"
    {|"kind": "length-property"|} direct_plan;
  assert_contains "untyped data-constr byte plan records data helper node"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "untyped data-constr byte plan reports width-context blocker"
    {|"unsupported-data-constr-byte-width-context"|} direct_plan;
  assert_contains "untyped data-constr byte plan marks expressions unsupported"
    {|"allExpressionsSupported": false|} direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "untyped data-constr byte encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains
    "untyped data-constr byte encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains
    "untyped data-constr byte encoder input keeps width-context blocker"
    {|"unsupported-data-constr-byte-width-context"|} direct_encoder_input

let test_midnight_direct_plan_blocks_malformed_data_constr_calls _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let decl storage source_name compact_name compact_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type = value_type compact_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let raw_decl = decl M.Linkage "RAW-DATUM" "raw_datum" "Field" in
  let offset_decl = decl M.Linkage "OFFSET" "offset" "Uint<64>" in
  let field_num_decl = decl M.Working "FIELD-NUM" "field_num" "Uint<64>" in
  let field_tag_decl = decl M.Working "FIELD-TAG" "field_tag" "Uint<64>" in
  let field_bytes_decl =
    decl M.Working "FIELD-BYTES" "field_bytes" "Bytes<32>"
  in
  let expr compact = { M.source = compact; compact } in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-BAD-DATA-CONSTR-PLAN";
      compact_name = "direct_bad_data_constr_plan";
      synthetic_values = [];
      declarations =
        [ raw_decl; offset_decl; field_num_decl; field_tag_decl; field_bytes_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "INSPECT-DATA";
            compact_name = "inspect_data";
            public_args = [ raw_decl; offset_decl ];
            return_type = "Uint<64>";
            body =
              [
                assign "field_num" "data_constr_field_int(raw_datum)";
                assign "field_tag" "data_constr_tag(offset)";
                assign "field_bytes" "data_constr_field_bytes(raw_datum, offset)";
                M.Return
                  { value = expr "field_num"; value_type = "Uint<64>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "bad data-constr plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "inspect_data" ]|} direct_plan;
  assert_contains "bad data-constr plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "bad data-constr plan records blocked circuit"
    {|"emitterBlockedCircuits": [ "inspect_data" ]|} direct_plan;
  assert_contains "bad data-constr plan keeps helper nodes structured"
    {|"kind": "data-constr-call"|} direct_plan;
  assert_contains "bad data-constr plan preserves int helper name"
    {|"functionName": "data_constr_field_int"|} direct_plan;
  assert_contains "bad data-constr plan preserves tag helper name"
    {|"functionName": "data_constr_tag"|} direct_plan;
  assert_contains "bad data-constr plan preserves bytes helper name"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "bad data-constr plan records wrong-arity argument types"
    {|"argumentTypes": [ "Field" ]|} direct_plan;
  assert_contains "bad data-constr plan records dynamic-index argument types"
    {|"argumentTypes": [ "Field", "Uint<64>" ]|} direct_plan;
  assert_contains "bad data-constr plan records wrong-subject argument types"
    {|"argumentTypes": [ "Uint<64>" ]|} direct_plan;
  assert_contains "bad data-constr plan reports arity blocker"
    {|"unsupported-data-constr-call-arity"|} direct_plan;
  assert_contains "bad data-constr plan reports argument-type blocker"
    {|"unsupported-data-constr-argument-type"|} direct_plan;
  assert_contains "bad data-constr plan reports field-index blocker"
    {|"unsupported-data-constr-field-index"|} direct_plan;
  assert_contains "bad data-constr plan marks expressions unsupported"
    {|"allExpressionsSupported": false|} direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "bad data-constr encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "bad data-constr encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains "bad data-constr encoder input keeps arity reason"
    {|"unsupported-data-constr-call-arity"|} direct_encoder_input;
  assert_contains "bad data-constr encoder input keeps argument-type reason"
    {|"unsupported-data-constr-argument-type"|} direct_encoder_input;
  assert_contains "bad data-constr encoder input keeps field-index reason"
    {|"unsupported-data-constr-field-index"|} direct_encoder_input

let test_midnight_direct_plan_structures_map_lookup_expression _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let map_decl : Cabol_common.Ast.map_decl =
    { key_type = Cabol_common.Ast.MapBytestring;
      value_type = Cabol_common.Ast.MapInteger }
  in
  let balances_decl =
    { M.source_name = "BALANCES";
      compact_name = "balances";
      group_path = [];
      storage = M.Linkage;
      value_type = value_type "Map<Bytes<32>, Uint<64>>";
      map_of = Some map_decl;
      occurs = None;
      value = None;
      loc }
  in
  let key_decl =
    { M.source_name = "ACCOUNT-KEY";
      compact_name = "account_key";
      group_path = [];
      storage = M.Linkage;
      value_type =
        { M.picture = Some "X(32)";
          usage = Some Cabol_common.Ast.OctetVector;
          compact_type = "Bytes<32>" };
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let value_decl =
    { M.source_name = "BALANCE";
      compact_name = "balance";
      group_path = [];
      storage = M.Working;
      value_type = value_type "Uint<64>";
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let lookup_expr =
    { M.source = "BALANCES(ACCOUNT-KEY)";
      compact = "balances.lookup(account_key)" }
  in
  let target_expr = { M.source = "BALANCE"; compact = "balance" } in
  let ir =
    { M.contract_name = "DIRECT-MAP-LOOKUP-PLAN";
      compact_name = "direct_map_lookup_plan";
      synthetic_values = [];
      declarations = [ balances_decl; key_decl; value_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "LOOKUP-BALANCE";
            compact_name = "lookup_balance";
            public_args = [ balances_decl; key_decl ];
            return_type = "Uint<64>";
            body =
              [
                M.Assign
                  { target = target_expr;
                    source = lookup_expr;
                    disclosure = false;
                    loc };
                M.Return { value = target_expr; value_type = "Uint<64>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "direct plan records eligible map lookup circuit"
    {|"eligibleCircuits": [ "lookup_balance" ]|} direct_plan;
  assert_contains "direct plan exposes map lookup node"
    {|"kind": "map-lookup"|} direct_plan;
  assert_contains "direct plan exposes map lookup support"
    {|"emitterKind": "map-lookup"|} direct_plan;
  assert_contains "direct plan records map lookup compact text"
    {|"compact": "balances.lookup(account_key)"|} direct_plan;
  assert_contains "direct plan records map lookup result type"
    {|"resultType": "Uint<64>"|} direct_plan;
  assert_contains "direct plan records map expression id"
    {|"mapExpressionId": "|} direct_plan;
  assert_contains "direct plan records map expression type"
    {|"mapType": "Map<Bytes<32>, Uint<64>>"|} direct_plan;
  assert_contains "direct plan records key expression id"
    {|"keyExpressionId": "|} direct_plan;
  assert_contains "direct plan records key expression type"
    {|"keyType": "Bytes<32>"|} direct_plan;
  assert_contains "direct plan records map expression" {|"map": {|}
    direct_plan;
  assert_contains "direct plan records key expression" {|"key": {|}
    direct_plan;
  assert_contains "direct plan reports map lookup expressions supported"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_not_contains "direct plan does not fall back for map lookup"
    "compact-expression-fallback" direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "direct draft records map lookup opcode"
    {|"opcode": "draft.expr.map-lookup"|} direct_draft;
  assert_contains "direct draft records map expression id"
    {|"mapExpressionId": "|} direct_draft;
  assert_contains "direct draft records map expression type"
    {|"mapType": "Map<Bytes<32>, Uint<64>>"|} direct_draft;
  assert_contains "direct draft records key expression id"
    {|"keyExpressionId": "|} direct_draft;
  assert_contains "direct draft records key expression type"
    {|"keyType": "Bytes<32>"|} direct_draft;
  assert_contains "direct draft records map input wire"
    {|"mapInputWireId": "|} direct_draft;
  assert_contains "direct draft records key input wire"
    {|"keyInputWireId": "|} direct_draft;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "direct encoder input records map expression type"
    {|"mapType": "Map<Bytes<32>, Uint<64>>"|} direct_encoder_input;
  assert_contains "direct encoder input records key expression type"
    {|"keyType": "Bytes<32>"|} direct_encoder_input;
  assert_contains "direct encoder input validates map lookup payloads"
    {|"payloadsComplete": true|} direct_encoder_input

let test_midnight_direct_plan_blocks_malformed_map_lookup_expression _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type compact_type =
    { M.picture = None; usage = None; compact_type }
  in
  let map_decl : Cabol_common.Ast.map_decl =
    { key_type = Cabol_common.Ast.MapBytestring;
      value_type = Cabol_common.Ast.MapInteger }
  in
  let decl ?map_of storage source_name compact_name compact_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type = value_type compact_type;
      map_of;
      occurs = None;
      value = None;
      loc }
  in
  let balances_decl =
    decl ~map_of:map_decl M.Linkage "BALANCES" "balances"
      "Map<Bytes<32>, Uint<64>>"
  in
  let account_key_decl =
    decl M.Linkage "ACCOUNT-KEY" "account_key" "Bytes<32>"
  in
  let count_decl = decl M.Linkage "COUNT" "count" "Uint<64>" in
  let balance_decl = decl M.Working "BALANCE" "balance" "Uint<64>" in
  let expr compact = { M.source = compact; compact } in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-BAD-MAP-LOOKUP-PLAN";
      compact_name = "direct_bad_map_lookup_plan";
      synthetic_values = [];
      declarations = [ balances_decl; account_key_decl; count_decl; balance_decl ];
      conditions = [];
      circuits =
        [
          { M.source_name = "LOOKUP-BALANCE";
            compact_name = "lookup_balance";
            public_args = [ balances_decl; account_key_decl; count_decl ];
            return_type = "Uint<64>";
            body =
              [
                assign "balance" "balances.lookup(count)";
                assign "balance" "count.lookup(account_key)";
                M.Return { value = expr "balance"; value_type = "Uint<64>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "bad map lookup plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "lookup_balance" ]|} direct_plan;
  assert_contains "bad map lookup plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "bad map lookup plan records blocked circuit"
    {|"emitterBlockedCircuits": [ "lookup_balance" ]|} direct_plan;
  assert_contains "bad map lookup plan keeps lookup nodes structured"
    {|"kind": "map-lookup"|} direct_plan;
  assert_contains "bad map lookup plan records expected map type"
    {|"mapType": "Map<Bytes<32>, Uint<64>>"|} direct_plan;
  assert_contains "bad map lookup plan records non-map receiver type"
    {|"mapType": "Uint<64>"|} direct_plan;
  assert_contains "bad map lookup plan records wrong key type"
    {|"keyType": "Uint<64>"|} direct_plan;
  assert_contains "bad map lookup plan records valid key type"
    {|"keyType": "Bytes<32>"|} direct_plan;
  assert_contains "bad map lookup plan reports key-type blocker"
    {|"unsupported-map-lookup-key-type"|} direct_plan;
  assert_contains "bad map lookup plan reports receiver blocker"
    {|"unsupported-map-lookup-receiver"|} direct_plan;
  assert_contains "bad map lookup plan marks expressions unsupported"
    {|"allExpressionsSupported": false|} direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "bad map lookup encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "bad map lookup encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains "bad map lookup encoder input keeps key-type reason"
    {|"unsupported-map-lookup-key-type"|} direct_encoder_input;
  assert_contains "bad map lookup encoder input keeps receiver reason"
    {|"unsupported-map-lookup-receiver"|} direct_encoder_input

let test_midnight_source_crypto_function_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-CRYPTO-FUNCTION-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DIGEST OCTET-VECTOR LENGTH 32.

LINKAGE SECTION.
01 HASH-INPUTS.
   05 SOURCE-VALUE OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT HASH-ONCE USING SOURCE-VALUE.
    MOVE FUNCTION SHA-256(SOURCE-VALUE) TO DIGEST.
    GOBACK RETURNING DIGEST.

END CONTRACT SOURCE-CRYPTO-FUNCTION-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_crypto_function_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source crypto function renders Compact hash call"
    "sha_256(source_value)" compact;
  assert_contains "source crypto function circuit returns bytes"
    "export pure circuit hash_once(source_value: Bytes<32>): Bytes<32>"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source crypto function direct plan records eligible circuit"
    {|"eligibleCircuits": [ "hash_once" ]|} direct_plan;
  assert_contains "source crypto function direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "hash_once" ]|} direct_plan;
  assert_contains "source crypto function direct plan structures function call"
    {|"kind": "function-call"|} direct_plan;
  assert_contains "source crypto function direct plan preserves function name"
    {|"functionName": "sha_256"|} direct_plan;
  assert_contains "source crypto function direct plan records result type"
    {|"resultType": "Bytes<32>"|} direct_plan;
  assert_contains "source crypto function direct plan records argument type"
    {|"argumentTypes": [ "Bytes<32>" ]|} direct_plan;
  assert_not_contains "source crypto function direct plan has no function blocker"
    "unsupported-function-call" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source crypto function raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source crypto function raw artifact preserves encoder opcode"
    "encode.expr.function-call" direct_raw_artifact

let test_midnight_source_blake2b_224_function_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-BLAKE2B-224-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DIGEST OCTET-VECTOR LENGTH 28.

LINKAGE SECTION.
01 HASH-INPUTS.
   05 SOURCE-VALUE OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT HASH-ONCE USING SOURCE-VALUE.
    MOVE FUNCTION BLAKE2B-224(SOURCE-VALUE) TO DIGEST.
    GOBACK RETURNING DIGEST.

END CONTRACT SOURCE-BLAKE2B-224-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_blake2b_224_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source blake2b-224 renders Compact hash call"
    "blake2b_224(source_value)" compact;
  assert_contains "source blake2b-224 circuit returns exact digest width"
    "export pure circuit hash_once(source_value: Bytes<32>): Bytes<28>"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source blake2b-224 direct plan records eligible circuit"
    {|"eligibleCircuits": [ "hash_once" ]|} direct_plan;
  assert_contains "source blake2b-224 direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "hash_once" ]|} direct_plan;
  assert_contains "source blake2b-224 direct plan structures function call"
    {|"kind": "function-call"|} direct_plan;
  assert_contains "source blake2b-224 direct plan preserves function name"
    {|"functionName": "blake2b_224"|} direct_plan;
  assert_contains "source blake2b-224 direct plan records result type"
    {|"resultType": "Bytes<28>"|} direct_plan;
  assert_contains "source blake2b-224 direct plan records argument type"
    {|"argumentTypes": [ "Bytes<32>" ]|} direct_plan;
  assert_not_contains "source blake2b-224 direct plan has no function blocker"
    "unsupported-function-call" direct_plan;
  assert_not_contains "source blake2b-224 avoids opaque Compact fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source blake2b-224 raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source blake2b-224 raw artifact preserves encoder opcode"
    "encode.expr.function-call" direct_raw_artifact;
  assert_contains "source blake2b-224 raw artifact preserves function name"
    {|"functionName": "blake2b_224"|} direct_raw_artifact;
  assert_contains "source blake2b-224 raw artifact preserves result width"
    {|"expressionType": "Bytes<28>"|} direct_raw_artifact

let test_midnight_source_hash_aliases_lower_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-HASH-ALIASES-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SHA2-DIGEST   OCTET-VECTOR LENGTH 32.
01 SHA3-DIGEST   OCTET-VECTOR LENGTH 32.
01 KECCAK-DIGEST OCTET-VECTOR LENGTH 32.

LINKAGE SECTION.
01 HASH-INPUTS.
   05 SOURCE-VALUE OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT HASH-SHA2 USING SOURCE-VALUE.
    MOVE FUNCTION SHA2-256(SOURCE-VALUE) TO SHA2-DIGEST.
    GOBACK RETURNING SHA2-DIGEST.

ENTRY-POINT HASH-SHA3 USING SOURCE-VALUE.
    MOVE FUNCTION SHA3-256(SOURCE-VALUE) TO SHA3-DIGEST.
    GOBACK RETURNING SHA3-DIGEST.

ENTRY-POINT HASH-KECCAK USING SOURCE-VALUE.
    MOVE FUNCTION KECCAK-256(SOURCE-VALUE) TO KECCAK-DIGEST.
    GOBACK RETURNING KECCAK-DIGEST.

END CONTRACT SOURCE-HASH-ALIASES-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_hash_aliases_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source sha2 alias renders Compact hash call"
    "sha2_256(source_value)" compact;
  assert_contains "source sha3 alias renders Compact hash call"
    "sha3_256(source_value)" compact;
  assert_contains "source keccak alias renders Compact hash call"
    "keccak_256(source_value)" compact;
  assert_contains "source sha2 alias circuit returns bytes"
    "export pure circuit hash_sha2(source_value: Bytes<32>): Bytes<32>"
    compact;
  assert_contains "source sha3 alias circuit returns bytes"
    "export pure circuit hash_sha3(source_value: Bytes<32>): Bytes<32>"
    compact;
  assert_contains "source keccak alias circuit returns bytes"
    "export pure circuit hash_keccak(source_value: Bytes<32>): Bytes<32>"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source hash alias direct plan records sha2 circuit"
    {|"hash_sha2"|} direct_plan;
  assert_contains "source hash alias direct plan records sha3 circuit"
    {|"hash_sha3"|} direct_plan;
  assert_contains "source hash alias direct plan records keccak circuit"
    {|"hash_keccak"|} direct_plan;
  assert_contains "source hash alias direct plan preserves sha2 function"
    {|"functionName": "sha2_256"|} direct_plan;
  assert_contains "source hash alias direct plan preserves sha3 function"
    {|"functionName": "sha3_256"|} direct_plan;
  assert_contains "source hash alias direct plan preserves keccak function"
    {|"functionName": "keccak_256"|} direct_plan;
  assert_contains "source hash alias direct plan records result type"
    {|"resultType": "Bytes<32>"|} direct_plan;
  assert_contains "source hash alias direct plan records argument type"
    {|"argumentTypes": [ "Bytes<32>" ]|} direct_plan;
  assert_not_contains "source hash alias direct plan has no function blocker"
    "unsupported-function-call" direct_plan;
  assert_not_contains "source hash alias avoids opaque Compact fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source hash alias raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source hash alias raw artifact preserves encoder opcode"
    "encode.expr.function-call" direct_raw_artifact;
  assert_contains "source hash alias raw artifact preserves sha2 function"
    {|"functionName": "sha2_256"|} direct_raw_artifact;
  assert_contains "source hash alias raw artifact preserves sha3 function"
    {|"functionName": "sha3_256"|} direct_raw_artifact;
  assert_contains "source hash alias raw artifact preserves keccak function"
    {|"functionName": "keccak_256"|} direct_raw_artifact

let test_midnight_source_verify_function_condition_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-VERIFY-FUNCTION-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LINKAGE SECTION.
01 VERIFY-INPUTS.
   05 PUBLIC-KEY      OCTET-VECTOR LENGTH 32.
   05 MESSAGE-BYTES   OCTET-VECTOR LENGTH 32.
   05 SIGNATURE-BYTES OCTET-VECTOR LENGTH 64.

PROCEDURE DIVISION.
ENTRY-POINT CHECK-SIGNATURE USING PUBLIC-KEY MESSAGE-BYTES SIGNATURE-BYTES.
    IF NOT FUNCTION VERIFY-ED25519(PUBLIC-KEY, MESSAGE-BYTES, SIGNATURE-BYTES)
        REJECT-TRANSACTION
            BECAUSE "BAD SIGNATURE"
            CODE "SIG-001"
    END-IF.
    GOBACK RETURNING MESSAGE-BYTES.

END CONTRACT SOURCE-VERIFY-FUNCTION-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_verify_function_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source verifier renders Compact verifier call"
    "verify_ed25519(public_key, message_bytes, signature_bytes)" compact;
  assert_contains "source verifier circuit returns message bytes"
    "export pure circuit check_signature(public_key: Bytes<32>, message_bytes: Bytes<32>, signature_bytes: Bytes<64>): Bytes<32>"
    compact;
  assert_contains "source verifier keeps structured reject code"
    {|assert(false, "SIG-001: BAD SIGNATURE");|} compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source verifier direct plan records eligible circuit"
    {|"eligibleCircuits": [ "check_signature" ]|} direct_plan;
  assert_contains "source verifier direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "check_signature" ]|} direct_plan;
  assert_contains "source verifier direct plan structures function call"
    {|"kind": "function-call"|} direct_plan;
  assert_contains "source verifier direct plan preserves function name"
    {|"functionName": "verify_ed25519"|} direct_plan;
  assert_contains "source verifier direct plan records Boolean result"
    {|"resultType": "Boolean"|} direct_plan;
  assert_contains "source verifier direct plan records argument types"
    {|"argumentTypes": [ "Bytes<32>", "Bytes<32>", "Bytes<64>" ]|}
    direct_plan;
  assert_contains "source verifier direct plan records unary not"
    {|"kind": "unary-op"|} direct_plan;
  assert_contains "source verifier direct plan records reject operation"
    {|"op": "reject"|} direct_plan;
  assert_not_contains "source verifier direct plan has no function blocker"
    "unsupported-function-call" direct_plan;
  assert_not_contains "source verifier direct plan has no unary blocker"
    "unsupported-unary-operand-type" direct_plan;
  assert_not_contains "source verifier direct plan has no equality blocker"
    "unsupported-binary-equality-operand-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source verifier raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source verifier raw artifact preserves function opcode"
    "encode.expr.function-call" direct_raw_artifact;
  assert_contains "source verifier raw artifact preserves function name"
    {|"functionName": "verify_ed25519"|} direct_raw_artifact;
  assert_contains "source verifier raw artifact preserves reject opcode"
    "encode.reject" direct_raw_artifact;
  assert_contains "source verifier raw artifact records rejection count"
    {|"rejectionPointCount": 1|} direct_raw_artifact;
  assert_contains "source verifier raw artifact preserves reject code"
    {|"code": "SIG-001"|} direct_raw_artifact

let test_midnight_source_secp256k1_verify_aliases_lower_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-SECP-VERIFY-ALIASES-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LINKAGE SECTION.
01 VERIFY-INPUTS.
   05 ECDSA-PUBLIC-KEY     OCTET-VECTOR LENGTH 33.
   05 SCHNORR-PUBLIC-KEY   OCTET-VECTOR LENGTH 32.
   05 MESSAGE-BYTES        OCTET-VECTOR LENGTH 32.
   05 ECDSA-SIGNATURE      OCTET-VECTOR LENGTH 64.
   05 SCHNORR-SIGNATURE    OCTET-VECTOR LENGTH 64.

PROCEDURE DIVISION.
ENTRY-POINT CHECK-ECDSA USING ECDSA-PUBLIC-KEY MESSAGE-BYTES ECDSA-SIGNATURE.
    IF NOT FUNCTION VERIFY-ECDSA-SECP256K1-SIGNATURE
        (ECDSA-PUBLIC-KEY, MESSAGE-BYTES, ECDSA-SIGNATURE)
        REJECT-TRANSACTION
            BECAUSE "BAD ECDSA SIGNATURE"
            CODE "ECDSA-001"
    END-IF.
    GOBACK RETURNING MESSAGE-BYTES.

ENTRY-POINT CHECK-SCHNORR USING SCHNORR-PUBLIC-KEY MESSAGE-BYTES SCHNORR-SIGNATURE.
    IF NOT FUNCTION VERIFY-SCHNORR-SECP256K1
        (SCHNORR-PUBLIC-KEY, MESSAGE-BYTES, SCHNORR-SIGNATURE)
        REJECT-TRANSACTION
            BECAUSE "BAD SCHNORR SIGNATURE"
            CODE "SCHNORR-001"
    END-IF.
    GOBACK RETURNING MESSAGE-BYTES.

END CONTRACT SOURCE-SECP-VERIFY-ALIASES-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_secp_verify_aliases_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source ecdsa alias renders Compact verifier call"
    "verify_ecdsa_secp256k1_signature(ecdsa_public_key, message_bytes, ecdsa_signature)"
    compact;
  assert_contains "source schnorr alias renders Compact verifier call"
    "verify_schnorr_secp256k1(schnorr_public_key, message_bytes, schnorr_signature)"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source secp verifier plan records ecdsa circuit"
    {|"check_ecdsa"|} direct_plan;
  assert_contains "source secp verifier plan records schnorr circuit"
    {|"check_schnorr"|} direct_plan;
  assert_contains "source secp verifier plan preserves ecdsa function"
    {|"functionName": "verify_ecdsa_secp256k1_signature"|} direct_plan;
  assert_contains "source secp verifier plan preserves schnorr function"
    {|"functionName": "verify_schnorr_secp256k1"|} direct_plan;
  assert_contains "source secp verifier plan records Boolean result"
    {|"resultType": "Boolean"|} direct_plan;
  assert_contains "source secp verifier plan records ecdsa argument widths"
    {|"argumentTypes": [ "Bytes<33>", "Bytes<32>", "Bytes<64>" ]|}
    direct_plan;
  assert_contains "source secp verifier plan records schnorr argument widths"
    {|"argumentTypes": [ "Bytes<32>", "Bytes<32>", "Bytes<64>" ]|}
    direct_plan;
  assert_not_contains "source secp verifier plan has no function blocker"
    "unsupported-function-call" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source secp verifier raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source secp verifier raw artifact preserves ecdsa function"
    {|"functionName": "verify_ecdsa_secp256k1_signature"|}
    direct_raw_artifact;
  assert_contains "source secp verifier raw artifact preserves schnorr function"
    {|"functionName": "verify_schnorr_secp256k1"|} direct_raw_artifact;
  assert_contains "source secp verifier raw artifact preserves ecdsa reject"
    {|"code": "ECDSA-001"|} direct_raw_artifact;
  assert_contains "source secp verifier raw artifact preserves schnorr reject"
    {|"code": "SCHNORR-001"|} direct_raw_artifact

let test_midnight_source_length_of_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-LENGTH-OF-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 OUT-LENGTH PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 PASSING-TEXT PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING PASSING-TEXT.
    COMPUTE OUT-LENGTH = LENGTH OF PASSING-TEXT.
    GOBACK RETURNING OUT-LENGTH.

END CONTRACT SOURCE-LENGTH-OF-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_length_of_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source LENGTH OF renders Compact length property"
    "const out_length__1: Uint<64> = passing_text.length;" compact;
  assert_contains "source LENGTH OF returns public integer"
    "export pure circuit run(passing_text: Bytes<5>): Uint<64>" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source LENGTH OF direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source LENGTH OF direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source LENGTH OF direct plan records length node"
    {|"kind": "length-property"|} direct_plan;
  assert_contains "source LENGTH OF direct plan records receiver type"
    {|"receiverType": "Bytes<5>"|} direct_plan;
  assert_not_contains "source LENGTH OF direct plan has no expression fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source LENGTH OF direct plan has no length blocker"
    "unsupported-length-receiver-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source LENGTH OF raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source LENGTH OF raw artifact keeps length opcode"
    "encode.expr.length-property" direct_raw_artifact

let test_midnight_source_linkage_occurs_length_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-LINKAGE-OCCURS-LENGTH-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 OUT-LENGTH PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 ALLOWED-KEYS PIC X(32) OCCURS 3 TIMES.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ALLOWED-KEYS.
    COMPUTE OUT-LENGTH = LENGTH OF ALLOWED-KEYS.
    GOBACK RETURNING OUT-LENGTH.

END CONTRACT SOURCE-LINKAGE-OCCURS-LENGTH-HANDOFF.
|}
  in
  let program =
    parse_source
      ~filename:"source_linkage_occurs_length_handoff.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source linkage OCCURS LENGTH renders vector public argument"
    "export pure circuit run(allowed_keys: Vector<Bytes<32>>): Uint<64>"
    compact;
  assert_contains "source linkage OCCURS LENGTH renders Compact length"
    "const out_length__1: Uint<64> = allowed_keys.length;" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source linkage OCCURS LENGTH records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source linkage OCCURS LENGTH records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source linkage OCCURS LENGTH records length node"
    {|"kind": "length-property"|} direct_plan;
  assert_contains "source linkage OCCURS LENGTH records receiver type"
    {|"receiverType": "Vector<Bytes<32>>"|} direct_plan;
  assert_not_contains "source linkage OCCURS LENGTH has no fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source linkage OCCURS LENGTH has no length blocker"
    "unsupported-length-receiver-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source linkage OCCURS LENGTH raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source linkage OCCURS LENGTH raw artifact keeps length"
    "encode.expr.length-property" direct_raw_artifact

let test_midnight_source_fixed_byte_index_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-FIXED-BYTE-INDEX-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SELECTED-BYTE PIC X(1).

LINKAGE SECTION.
01 RUN-INPUTS.
   05 SOURCE-BYTES PIC X(5).
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING SOURCE-BYTES INPUT-IDX.
    MOVE SOURCE-BYTES(INPUT-IDX) TO SELECTED-BYTE.
    GOBACK RETURNING SELECTED-BYTE.

END CONTRACT SOURCE-FIXED-BYTE-INDEX-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_fixed_byte_index_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source fixed byte index returns one byte"
    "export pure circuit run(source_bytes: Bytes<5>, input_idx: Uint<64>): Bytes<1>"
    compact;
  assert_contains "source fixed byte index has range guard"
    "if ((input_idx < 1 || input_idx > 5)) {" compact;
  assert_contains "source fixed byte index has guard rejection"
    {|assert(false, "BYTE-INDEX-RANGE: byte index for SOURCE-BYTES must be between 1 and 5");|}
    compact;
  assert_contains "source fixed byte index lowers to zero-based Compact read"
    "const selected_byte: Bytes<1> = source_bytes[(input_idx - 1)];"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source fixed byte index records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source fixed byte index records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source fixed byte index records branch guard"
    {|"op": "if"|} direct_plan;
  assert_contains "source fixed byte index records rejection"
    {|"op": "reject"|} direct_plan;
  assert_contains "source fixed byte index records index-access"
    {|"kind": "index-access"|} direct_plan;
  assert_contains "source fixed byte index records receiver type"
    {|"receiverType": "Bytes<5>"|} direct_plan;
  assert_contains "source fixed byte index records result type"
    {|"resultType": "Bytes<1>"|} direct_plan;
  assert_contains "source fixed byte index records return"
    {|"op": "return"|} direct_plan;
  assert_not_contains "source fixed byte index has no fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source fixed byte index has no receiver blocker"
    "unsupported-index-access-receiver-type" direct_plan;
  assert_not_contains "source fixed byte index has no index blocker"
    "unsupported-index-access-index-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source fixed byte index raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source fixed byte index raw artifact keeps branch opcode"
    "encode.branch" direct_raw_artifact;
  assert_contains "source fixed byte index raw artifact keeps reject opcode"
    "encode.reject" direct_raw_artifact;
  assert_contains "source fixed byte index raw artifact keeps index opcode"
    "encode.expr.index-access" direct_raw_artifact;
  assert_contains "source fixed byte index raw artifact keeps assign opcode"
    "encode.assign" direct_raw_artifact;
  assert_contains "source fixed byte index raw artifact keeps return opcode"
    "encode.return" direct_raw_artifact

let test_midnight_source_linkage_occurs_contains_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-LINKAGE-OCCURS-CONTAINS-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LINKAGE SECTION.
01 RUN-INPUTS.
   05 ALLOWED-KEYS PIC X(32) OCCURS 3 TIMES.
   05 ACCOUNT-KEY PIC X(32).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ALLOWED-KEYS ACCOUNT-KEY.
    IF ALLOWED-KEYS CONTAINS ACCOUNT-KEY
        GOBACK RETURNING ACCOUNT-KEY
    ELSE
        REJECT-TRANSACTION
            BECAUSE "MISSING KEY"
            CODE "KEY-001"
    END-IF.

END CONTRACT SOURCE-LINKAGE-OCCURS-CONTAINS-HANDOFF.
|}
  in
  let program =
    parse_source
      ~filename:"source_linkage_occurs_contains_handoff.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source linkage OCCURS renders vector public argument"
    "export pure circuit run(allowed_keys: Vector<Bytes<32>>, account_key: Bytes<32>): Bytes<32>"
    compact;
  assert_contains "source linkage OCCURS CONTAINS renders includes"
    "if (allowed_keys.includes(account_key)) {" compact;
  let direct_boundary = Cabol_midnight.Direct_zkir_boundary.render ir in
  assert_contains "source linkage OCCURS boundary records vector type"
    {|"compactType": "Vector<Bytes<32>>"|} direct_boundary;
  assert_contains "source linkage OCCURS boundary records vector kind"
    {|"boundaryKind": "vector"|} direct_boundary;
  assert_contains "source linkage OCCURS boundary records element type"
    {|"vectorElementType": "Bytes<32>"|} direct_boundary;
  assert_contains "source linkage OCCURS boundary records element kind"
    {|"vectorElementKind": "bytes"|} direct_boundary;
  assert_contains "source linkage OCCURS boundary records occurs count"
    {|"occursCount": 3|} direct_boundary;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source linkage OCCURS includes records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source linkage OCCURS includes records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source linkage OCCURS includes records branch"
    {|"op": "if"|} direct_plan;
  assert_contains "source linkage OCCURS includes records includes-call"
    {|"kind": "includes-call"|} direct_plan;
  assert_contains "source linkage OCCURS includes records receiver type"
    {|"receiverType": "Vector<Bytes<32>>"|} direct_plan;
  assert_contains "source linkage OCCURS includes records needle type"
    {|"needleType": "Bytes<32>"|} direct_plan;
  assert_contains "source linkage OCCURS includes records reject"
    {|"op": "reject"|} direct_plan;
  assert_contains "source linkage OCCURS includes records return"
    {|"op": "return"|} direct_plan;
  assert_not_contains "source linkage OCCURS includes has no fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source linkage OCCURS includes has no receiver blocker"
    "unsupported-includes-receiver-type" direct_plan;
  assert_not_contains "source linkage OCCURS includes has no needle blocker"
    "unsupported-includes-needle-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source linkage OCCURS includes raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source linkage OCCURS includes raw artifact keeps branch"
    "encode.branch" direct_raw_artifact;
  assert_contains "source linkage OCCURS includes raw artifact keeps includes"
    "encode.expr.includes-call" direct_raw_artifact;
  assert_contains "source linkage OCCURS includes raw artifact keeps reject"
    "encode.reject" direct_raw_artifact;
  assert_contains "source linkage OCCURS includes raw artifact keeps return"
    "encode.return" direct_raw_artifact

let test_midnight_source_linkage_occurs_index_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-LINKAGE-OCCURS-INDEX-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SELECTED-KEY PIC X(32).

LINKAGE SECTION.
01 RUN-INPUTS.
   05 ALLOWED-KEYS PIC X(32) OCCURS 3 TIMES.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ALLOWED-KEYS INPUT-IDX.
    MOVE ALLOWED-KEYS(INPUT-IDX) TO SELECTED-KEY.
    GOBACK RETURNING SELECTED-KEY.

END CONTRACT SOURCE-LINKAGE-OCCURS-INDEX-HANDOFF.
|}
  in
  let program =
    parse_source
      ~filename:"source_linkage_occurs_index_handoff.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source linkage OCCURS index renders vector public argument"
    "export pure circuit run(allowed_keys: Vector<Bytes<32>>, input_idx: Uint<64>): Bytes<32>"
    compact;
  assert_contains "source linkage OCCURS index has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "source linkage OCCURS index has guard rejection"
    {|assert(false, "OCCURS-INDEX-RANGE: OCCURS index for ALLOWED-KEYS must be between 1 and 3");|}
    compact;
  assert_contains "source linkage OCCURS index lowers to zero-based vector read"
    "const selected_key: Bytes<32> = allowed_keys[(input_idx - 1)];"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source linkage OCCURS index records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source linkage OCCURS index records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source linkage OCCURS index records branch"
    {|"op": "if"|} direct_plan;
  assert_contains "source linkage OCCURS index records rejection"
    {|"op": "reject"|} direct_plan;
  assert_contains "source linkage OCCURS index records index-access"
    {|"kind": "index-access"|} direct_plan;
  assert_contains "source linkage OCCURS index records receiver type"
    {|"receiverType": "Vector<Bytes<32>>"|} direct_plan;
  assert_contains "source linkage OCCURS index records index type"
    {|"indexType": "Uint<64>"|} direct_plan;
  assert_contains "source linkage OCCURS index records result type"
    {|"resultType": "Bytes<32>"|} direct_plan;
  assert_contains "source linkage OCCURS index records assignment"
    {|"op": "assign"|} direct_plan;
  assert_contains "source linkage OCCURS index records return"
    {|"op": "return"|} direct_plan;
  assert_not_contains "source linkage OCCURS index has no fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source linkage OCCURS index has no receiver blocker"
    "unsupported-index-access-receiver-type" direct_plan;
  assert_not_contains "source linkage OCCURS index has no index blocker"
    "unsupported-index-access-index-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source linkage OCCURS index raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source linkage OCCURS index raw artifact keeps branch"
    "encode.branch" direct_raw_artifact;
  assert_contains "source linkage OCCURS index raw artifact keeps reject"
    "encode.reject" direct_raw_artifact;
  assert_contains "source linkage OCCURS index raw artifact keeps index"
    "encode.expr.index-access" direct_raw_artifact;
  assert_contains "source linkage OCCURS index raw artifact keeps assign"
    "encode.assign" direct_raw_artifact;
  assert_contains "source linkage OCCURS index raw artifact keeps return"
    "encode.return" direct_raw_artifact

let test_midnight_source_perform_varying_static_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-PERFORM-VARYING-DIRECT-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 START-VALUE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING START-VALUE.
    MOVE START-VALUE TO TOTAL.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
        ADD I TO TOTAL
    END-PERFORM.
    GOBACK RETURNING TOTAL.

END CONTRACT SOURCE-PERFORM-VARYING-DIRECT-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_perform_varying_direct_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source PERFORM VARYING direct handoff returns public integer"
    "export pure circuit run(start_value: Uint<64>): Uint<64>" compact;
  assert_contains "source PERFORM VARYING direct handoff keeps entry assignment"
    "const total__1: Uint<64> = start_value;" compact;
  assert_contains "source PERFORM VARYING direct handoff unrolls first index"
    "const i__1: Uint<64> = 1;" compact;
  assert_contains "source PERFORM VARYING direct handoff unrolls last update"
    "const total__4: Uint<64> = (total__3 + i__3);" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source PERFORM VARYING direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source PERFORM VARYING direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source PERFORM VARYING direct plan records assignments"
    {|"op": "assign"|} direct_plan;
  assert_contains "source PERFORM VARYING direct plan records binary additions"
    {|"kind": "binary-op"|} direct_plan;
  assert_contains "source PERFORM VARYING direct plan records return"
    {|"op": "return"|} direct_plan;
  assert_not_contains "source PERFORM VARYING direct plan has no fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source PERFORM VARYING direct plan has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source PERFORM VARYING raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source PERFORM VARYING raw artifact keeps assignment opcode"
    "encode.assign" direct_raw_artifact;
  assert_contains "source PERFORM VARYING raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact;
  assert_contains "source PERFORM VARYING raw artifact keeps return opcode"
    "encode.return" direct_raw_artifact

let test_midnight_source_perform_until_static_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-PERFORM-UNTIL-DIRECT-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 TOTAL PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 START-VALUE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING START-VALUE.
    MOVE START-VALUE TO TOTAL.
    PERFORM UNTIL I > 3
        ADD I TO TOTAL
        ADD 1 TO I
    END-PERFORM.
    GOBACK RETURNING TOTAL.

END CONTRACT SOURCE-PERFORM-UNTIL-DIRECT-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_perform_until_direct_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source PERFORM UNTIL direct handoff returns public integer"
    "export pure circuit run(start_value: Uint<64>): Uint<64>" compact;
  assert_contains "source PERFORM UNTIL direct handoff keeps entry assignment"
    "const total__1: Uint<64> = start_value;" compact;
  assert_contains "source PERFORM UNTIL direct handoff unrolls first update"
    "const total__2: Uint<64> = (total__1 + i);" compact;
  assert_contains "source PERFORM UNTIL direct handoff unrolls final index"
    "const i__3: Uint<64> = (i__2 + 1);" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source PERFORM UNTIL direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source PERFORM UNTIL direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source PERFORM UNTIL direct plan records assignments"
    {|"op": "assign"|} direct_plan;
  assert_contains "source PERFORM UNTIL direct plan records binary additions"
    {|"kind": "binary-op"|} direct_plan;
  assert_contains "source PERFORM UNTIL direct plan records return"
    {|"op": "return"|} direct_plan;
  assert_not_contains "source PERFORM UNTIL direct plan has no fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source PERFORM UNTIL direct plan has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source PERFORM UNTIL raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source PERFORM UNTIL raw artifact keeps assignment opcode"
    "encode.assign" direct_raw_artifact;
  assert_contains "source PERFORM UNTIL raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact;
  assert_contains "source PERFORM UNTIL raw artifact keeps return opcode"
    "encode.return" direct_raw_artifact

let test_midnight_source_dynamic_occurs_return_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-DYNAMIC-OCCURS-RETURN-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    GOBACK RETURNING NUMS(INPUT-IDX).

END CONTRACT SOURCE-DYNAMIC-OCCURS-RETURN-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_dynamic_occurs_return_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source dynamic OCCURS return circuit type"
    "export pure circuit run(input_idx: Uint<64>): Uint<64>" compact;
  assert_contains "source dynamic OCCURS return has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "source dynamic OCCURS return has guard rejection"
    {|assert(false, "OCCURS-INDEX-RANGE: OCCURS index for NUMS must be between 1 and 3");|}
    compact;
  assert_contains "source dynamic OCCURS return uses finite conditional"
    "return (input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13));" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source dynamic OCCURS return records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source dynamic OCCURS return records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source dynamic OCCURS return records branch guard"
    {|"op": "if"|} direct_plan;
  assert_contains "source dynamic OCCURS return records rejection"
    {|"op": "reject"|} direct_plan;
  assert_contains "source dynamic OCCURS return preserves rejection code"
    {|"code": "OCCURS-INDEX-RANGE"|} direct_plan;
  assert_contains "source dynamic OCCURS return records conditional expression"
    {|"kind": "conditional"|} direct_plan;
  assert_contains "source dynamic OCCURS return records return"
    {|"op": "return"|} direct_plan;
  assert_not_contains "source dynamic OCCURS return has no fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source dynamic OCCURS return has no branch blocker"
    "unsupported-if-condition-type" direct_plan;
  assert_not_contains "source dynamic OCCURS return has no return blocker"
    "unsupported-return-value-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source dynamic OCCURS return raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source dynamic OCCURS return raw artifact keeps branch opcode"
    "encode.branch" direct_raw_artifact;
  assert_contains "source dynamic OCCURS return raw artifact keeps reject opcode"
    "encode.reject" direct_raw_artifact;
  assert_contains
    "source dynamic OCCURS return raw artifact keeps conditional opcode"
    "encode.expr.conditional" direct_raw_artifact;
  assert_contains "source dynamic OCCURS return raw artifact keeps return opcode"
    "encode.return" direct_raw_artifact

let test_midnight_source_dynamic_occurs_if_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-DYNAMIC-OCCURS-IF-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 RESULT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    IF NUMS(INPUT-IDX) = 8
        MOVE 1 TO RESULT-VALUE
    ELSE
        MOVE 0 TO RESULT-VALUE
    END-IF.
    GOBACK RETURNING RESULT-VALUE.

END CONTRACT SOURCE-DYNAMIC-OCCURS-IF-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_dynamic_occurs_if_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source dynamic OCCURS IF circuit type"
    "export pure circuit run(input_idx: Uint<64>): Uint<64>" compact;
  assert_contains "source dynamic OCCURS IF has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "source dynamic OCCURS IF has guard rejection"
    {|assert(false, "OCCURS-INDEX-RANGE: OCCURS index for NUMS must be between 1 and 3");|}
    compact;
  assert_contains "source dynamic OCCURS IF uses finite conditional condition"
    "if ((input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13)) == 8) {"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source dynamic OCCURS IF records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source dynamic OCCURS IF records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source dynamic OCCURS IF records branch operations"
    {|"op": "if"|} direct_plan;
  assert_contains "source dynamic OCCURS IF records rejection"
    {|"op": "reject"|} direct_plan;
  assert_contains "source dynamic OCCURS IF preserves rejection code"
    {|"code": "OCCURS-INDEX-RANGE"|} direct_plan;
  assert_contains "source dynamic OCCURS IF records conditional expression"
    {|"kind": "conditional"|} direct_plan;
  assert_contains "source dynamic OCCURS IF records comparison"
    {|"kind": "binary-op"|} direct_plan;
  assert_contains "source dynamic OCCURS IF records branch assignments"
    {|"op": "assign"|} direct_plan;
  assert_contains "source dynamic OCCURS IF records return"
    {|"op": "return"|} direct_plan;
  assert_not_contains "source dynamic OCCURS IF has no fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source dynamic OCCURS IF has no branch blocker"
    "unsupported-if-condition-type" direct_plan;
  assert_not_contains "source dynamic OCCURS IF has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source dynamic OCCURS IF raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source dynamic OCCURS IF raw artifact keeps branch opcode"
    "encode.branch" direct_raw_artifact;
  assert_contains "source dynamic OCCURS IF raw artifact keeps reject opcode"
    "encode.reject" direct_raw_artifact;
  assert_contains "source dynamic OCCURS IF raw artifact keeps conditional opcode"
    "encode.expr.conditional" direct_raw_artifact;
  assert_contains "source dynamic OCCURS IF raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact;
  assert_contains "source dynamic OCCURS IF raw artifact keeps assignment opcode"
    "encode.assign" direct_raw_artifact;
  assert_contains "source dynamic OCCURS IF raw artifact keeps return opcode"
    "encode.return" direct_raw_artifact

let test_midnight_source_dynamic_occurs_compute_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-DYNAMIC-OCCURS-COMPUTE-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 TOTAL PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    COMPUTE TOTAL = NUMS(INPUT-IDX) + 2.
    GOBACK RETURNING TOTAL.

END CONTRACT SOURCE-DYNAMIC-OCCURS-COMPUTE-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_dynamic_occurs_compute_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source dynamic OCCURS COMPUTE circuit type"
    "export pure circuit run(input_idx: Uint<64>): Uint<64>" compact;
  assert_contains "source dynamic OCCURS COMPUTE has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "source dynamic OCCURS COMPUTE has guard rejection"
    {|assert(false, "OCCURS-INDEX-RANGE: OCCURS index for NUMS must be between 1 and 3");|}
    compact;
  assert_contains "source dynamic OCCURS COMPUTE uses finite conditional"
    "const total__1: Uint<64> = ((input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13)) + 2);"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source dynamic OCCURS COMPUTE records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source dynamic OCCURS COMPUTE records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source dynamic OCCURS COMPUTE records guard branch"
    {|"op": "if"|} direct_plan;
  assert_contains "source dynamic OCCURS COMPUTE records rejection"
    {|"op": "reject"|} direct_plan;
  assert_contains "source dynamic OCCURS COMPUTE preserves rejection code"
    {|"code": "OCCURS-INDEX-RANGE"|} direct_plan;
  assert_contains "source dynamic OCCURS COMPUTE records conditional expression"
    {|"kind": "conditional"|} direct_plan;
  assert_contains "source dynamic OCCURS COMPUTE records binary expression"
    {|"kind": "binary-op"|} direct_plan;
  assert_contains "source dynamic OCCURS COMPUTE records assignment"
    {|"op": "assign"|} direct_plan;
  assert_contains "source dynamic OCCURS COMPUTE records return"
    {|"op": "return"|} direct_plan;
  assert_not_contains "source dynamic OCCURS COMPUTE has no fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source dynamic OCCURS COMPUTE has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  assert_not_contains "source dynamic OCCURS COMPUTE has no return blocker"
    "unsupported-return-value-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source dynamic OCCURS COMPUTE raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source dynamic OCCURS COMPUTE raw artifact keeps branch opcode"
    "encode.branch" direct_raw_artifact;
  assert_contains "source dynamic OCCURS COMPUTE raw artifact keeps reject opcode"
    "encode.reject" direct_raw_artifact;
  assert_contains
    "source dynamic OCCURS COMPUTE raw artifact keeps conditional opcode"
    "encode.expr.conditional" direct_raw_artifact;
  assert_contains "source dynamic OCCURS COMPUTE raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact;
  assert_contains "source dynamic OCCURS COMPUTE raw artifact keeps assign opcode"
    "encode.assign" direct_raw_artifact;
  assert_contains "source dynamic OCCURS COMPUTE raw artifact keeps return opcode"
    "encode.return" direct_raw_artifact

let test_midnight_source_dynamic_occurs_add_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-DYNAMIC-OCCURS-ADD-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 TOTAL PIC 9 VALUE 1.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    ADD NUMS(INPUT-IDX) TO TOTAL.
    GOBACK RETURNING TOTAL.

END CONTRACT SOURCE-DYNAMIC-OCCURS-ADD-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_dynamic_occurs_add_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source dynamic OCCURS ADD circuit type"
    "export pure circuit run(input_idx: Uint<64>): Uint<64>" compact;
  assert_contains "source dynamic OCCURS ADD has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "source dynamic OCCURS ADD has guard rejection"
    {|assert(false, "OCCURS-INDEX-RANGE: OCCURS index for NUMS must be between 1 and 3");|}
    compact;
  assert_contains "source dynamic OCCURS ADD uses finite conditional"
    "const total__1: Uint<64> = (total + (input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13)));"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source dynamic OCCURS ADD records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source dynamic OCCURS ADD records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source dynamic OCCURS ADD records guard branch"
    {|"op": "if"|} direct_plan;
  assert_contains "source dynamic OCCURS ADD records rejection"
    {|"op": "reject"|} direct_plan;
  assert_contains "source dynamic OCCURS ADD preserves rejection code"
    {|"code": "OCCURS-INDEX-RANGE"|} direct_plan;
  assert_contains "source dynamic OCCURS ADD records conditional expression"
    {|"kind": "conditional"|} direct_plan;
  assert_contains "source dynamic OCCURS ADD records binary expression"
    {|"kind": "binary-op"|} direct_plan;
  assert_contains "source dynamic OCCURS ADD records assignment"
    {|"op": "assign"|} direct_plan;
  assert_contains "source dynamic OCCURS ADD records return"
    {|"op": "return"|} direct_plan;
  assert_not_contains "source dynamic OCCURS ADD has no fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source dynamic OCCURS ADD has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  assert_not_contains "source dynamic OCCURS ADD has no return blocker"
    "unsupported-return-value-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source dynamic OCCURS ADD raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source dynamic OCCURS ADD raw artifact keeps branch opcode"
    "encode.branch" direct_raw_artifact;
  assert_contains "source dynamic OCCURS ADD raw artifact keeps reject opcode"
    "encode.reject" direct_raw_artifact;
  assert_contains "source dynamic OCCURS ADD raw artifact keeps conditional opcode"
    "encode.expr.conditional" direct_raw_artifact;
  assert_contains "source dynamic OCCURS ADD raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact;
  assert_contains "source dynamic OCCURS ADD raw artifact keeps assign opcode"
    "encode.assign" direct_raw_artifact;
  assert_contains "source dynamic OCCURS ADD raw artifact keeps return opcode"
    "encode.return" direct_raw_artifact

let test_midnight_source_dynamic_occurs_write_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-DYNAMIC-OCCURS-WRITE-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 RESULT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 7 TO NUMS(INPUT-IDX).
    MOVE NUMS(INPUT-IDX) TO RESULT-VALUE.
    GOBACK RETURNING RESULT-VALUE.

END CONTRACT SOURCE-DYNAMIC-OCCURS-WRITE-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"source_dynamic_occurs_write_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source dynamic OCCURS write circuit type"
    "export pure circuit run(input_idx: Uint<64>): Uint<64>" compact;
  assert_contains "source dynamic OCCURS write has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "source dynamic OCCURS write snapshots first slot"
    "const nums__occurs_1_snapshot_1 = (input_idx == 1 ? 7 : 0);"
    compact;
  assert_contains "source dynamic OCCURS write snapshots second slot"
    "const nums__occurs_2_snapshot_2 = (input_idx == 2 ? 7 : 0);"
    compact;
  assert_contains "source dynamic OCCURS write snapshots third slot"
    "const nums__occurs_3_snapshot_3 = (input_idx == 3 ? 7 : 0);"
    compact;
  assert_contains "source dynamic OCCURS write reads synthetic snapshots"
    "const result_value__1: Uint<64> = (input_idx == 1 ? nums__occurs_1_snapshot_1 : (input_idx == 2 ? nums__occurs_2_snapshot_2 : nums__occurs_3_snapshot_3));"
    compact;
  assert_not_contains "source dynamic OCCURS write avoids raw array access"
    "nums[" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source dynamic OCCURS write records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source dynamic OCCURS write records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source dynamic OCCURS write records snapshot values"
    {|"syntheticKind": "occurs-snapshot"|} direct_plan;
  assert_contains "source dynamic OCCURS write records first snapshot target"
    {|"target": "nums__occurs_1_snapshot_1"|} direct_plan;
  assert_contains "source dynamic OCCURS write records third snapshot target"
    {|"target": "nums__occurs_3_snapshot_3"|} direct_plan;
  assert_contains "source dynamic OCCURS write records conditional expression"
    {|"kind": "conditional"|} direct_plan;
  assert_contains "source dynamic OCCURS write records snapshot reference"
    {|"name": "nums__occurs_1_snapshot_1"|} direct_plan;
  assert_contains "source dynamic OCCURS write records assignment"
    {|"op": "assign"|} direct_plan;
  assert_contains "source dynamic OCCURS write records return"
    {|"op": "return"|} direct_plan;
  assert_not_contains "source dynamic OCCURS write has no fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source dynamic OCCURS write has no target blocker"
    "unsupported-assignment-target" direct_plan;
  assert_not_contains "source dynamic OCCURS write has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  assert_not_contains "source dynamic OCCURS write has no return blocker"
    "unsupported-return-value-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source dynamic OCCURS write raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source dynamic OCCURS write raw artifact keeps branch opcode"
    "encode.branch" direct_raw_artifact;
  assert_contains "source dynamic OCCURS write raw artifact keeps reject opcode"
    "encode.reject" direct_raw_artifact;
  assert_contains
    "source dynamic OCCURS write raw artifact keeps conditional opcode"
    "encode.expr.conditional" direct_raw_artifact;
  assert_contains "source dynamic OCCURS write raw artifact keeps assign opcode"
    "encode.assign" direct_raw_artifact;
  assert_contains "source dynamic OCCURS write raw artifact keeps return opcode"
    "encode.return" direct_raw_artifact

let test_midnight_source_crypto_function_rejects_bad_arity _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-CRYPTO-BAD-ARITY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DIGEST OCTET-VECTOR LENGTH 32.

LINKAGE SECTION.
01 HASH-INPUTS.
   05 SOURCE-VALUE OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT HASH-ONCE USING SOURCE-VALUE.
    MOVE FUNCTION SHA-256(SOURCE-VALUE, SOURCE-VALUE) TO DIGEST.
    GOBACK RETURNING DIGEST.

END CONTRACT SOURCE-CRYPTO-BAD-ARITY.
|}
  in
  let program = parse_source ~filename:"source_crypto_bad_arity.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-INTRINSIC-002" ir.diagnostics

let test_midnight_source_crypto_function_rejects_non_bytes_argument _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-CRYPTO-BAD-ARG.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 COUNT-VALUE PIC 9 VALUE 0.
01 DIGEST OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT HASH-ONCE.
    MOVE FUNCTION SHA-256(COUNT-VALUE) TO DIGEST.
    GOBACK RETURNING DIGEST.

END CONTRACT SOURCE-CRYPTO-BAD-ARG.
|}
  in
  let program = parse_source ~filename:"source_crypto_bad_arg.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-INTRINSIC-002" ir.diagnostics

let test_midnight_source_crypto_function_checks_result_width _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SOURCE-CRYPTO-BAD-WIDTH.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DIGEST OCTET-VECTOR LENGTH 32.

LINKAGE SECTION.
01 HASH-INPUTS.
   05 SOURCE-VALUE OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT HASH-ONCE USING SOURCE-VALUE.
    MOVE FUNCTION BLAKE2B-224(SOURCE-VALUE) TO DIGEST.
    GOBACK RETURNING DIGEST.

END CONTRACT SOURCE-CRYPTO-BAD-WIDTH.
|}
  in
  let program = parse_source ~filename:"source_crypto_bad_width.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TYPE-001" ir.diagnostics

let test_midnight_direct_plan_structures_known_crypto_function_call _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let bytes width =
    value_type ~picture:(Printf.sprintf "X(%d)" width)
      (Printf.sprintf "Bytes<%d>" width)
  in
  let source_value =
    decl M.Linkage "SOURCE-VALUE" "source_value" (bytes 32)
  in
  let digest = decl M.Working "DIGEST" "digest" (bytes 32) in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-FUNCTION-CALL-HANDOFF";
      compact_name = "direct_function_call_handoff";
      synthetic_values = [];
      declarations = [ source_value; digest ];
      conditions = [];
      circuits =
        [
          { M.source_name = "HASH-ONCE";
            compact_name = "hash_once";
            public_args = [ source_value ];
            return_type = "Bytes<32>";
            body =
              [
                assign "digest" "sha_256(source_value)";
                M.Return { value = expr "digest"; value_type = "Bytes<32>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "function-call plan records eligible circuit"
    {|"eligibleCircuits": [ "hash_once" ]|} direct_plan;
  assert_contains "function-call plan structures generic call"
    {|"kind": "function-call"|} direct_plan;
  assert_contains "function-call plan records function name"
    {|"functionName": "sha_256"|} direct_plan;
  assert_contains "function-call plan records known crypto result type"
    {|"resultType": "Bytes<32>"|} direct_plan;
  assert_contains "function-call plan records argument expression ids"
    {|"argumentExpressionIds": [|} direct_plan;
  assert_contains "function-call plan records argument types"
    {|"argumentTypes": [ "Bytes<32>" ]|} direct_plan;
  assert_contains "function-call plan records arguments"
    {|"arguments": [|} direct_plan;
  assert_contains "function-call plan marks emitter kind"
    {|"emitterKind": "function-call"|} direct_plan;
  assert_not_contains "function-call plan does not block known crypto"
    "unsupported-function-call" direct_plan;
  assert_contains "function-call plan is expression-ready"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_not_contains "function-call plan avoids opaque Compact fallback"
    "compact-expression-fallback" direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "function-call draft records opcode"
    {|"opcode": "draft.expr.function-call"|} direct_draft;
  assert_contains "function-call draft is ready"
    {|"draftReady": true|} direct_draft;
  assert_contains "function-call draft preserves function name"
    {|"functionName": "sha_256"|} direct_draft;
  assert_contains "function-call draft preserves known crypto result type"
    {|"expressionType": "Bytes<32>"|} direct_draft;
  assert_contains "function-call draft preserves argument ids"
    {|"argumentExpressionIds": [|} direct_draft;
  assert_contains "function-call draft preserves argument types"
    {|"argumentTypes": [ "Bytes<32>" ]|} direct_draft;
  assert_contains "function-call draft preserves argument wires"
    {|"argumentExpressionInputWireIds": [|} direct_draft;
  let direct_wire_program =
    Cabol_midnight.Direct_zkir_wire_program.render ir
  in
  assert_contains "function-call wire program is ready"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains "function-call wire program preserves opcode"
    {|"wireOpcode": "wire.expr.function-call"|} direct_wire_program;
  assert_contains "function-call wire program preserves known crypto type"
    {|"expressionType": "Bytes<32>"|} direct_wire_program;
  assert_not_contains "function-call wire program does not keep unsupported reason"
    "unsupported-function-call" direct_wire_program;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "function-call encoder input is ready"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "function-call encoder input preserves opcode"
    {|"wireOpcode": "wire.expr.function-call"|} direct_encoder_input;
  assert_contains "function-call encoder input preserves payload name"
    {|"functionName": "sha_256"|} direct_encoder_input;
  assert_contains "function-call encoder input preserves known crypto type"
    {|"expressionType": "Bytes<32>"|} direct_encoder_input;
  assert_contains "function-call encoder input preserves argument types"
    {|"argumentTypes": [ "Bytes<32>" ]|} direct_encoder_input;
  assert_contains "function-call encoder input validates payload"
    {|"payloadsComplete": true|} direct_encoder_input;
  let direct_raw_preview =
    Cabol_midnight.Direct_zkir_raw_preview.render ir
  in
  assert_contains "function-call raw preview is ready"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "function-call raw preview preserves preview opcode"
    {|"previewOpcode": "expr.function-call"|} direct_raw_preview;
  assert_contains "function-call raw preview preserves argument types"
    {|"argumentTypes": [ "Bytes<32>" ]|} direct_raw_preview;
  assert_contains "function-call raw preview summarizes call"
    "sha_256(" direct_raw_preview;
  let direct_raw_encoder =
    Cabol_midnight.Direct_zkir_raw_encoder.render ir
  in
  assert_contains "function-call raw encoder is ready"
    {|"status": "raw-encoder-ready"|} direct_raw_encoder;
  assert_contains "function-call raw encoder preserves encoder opcode"
    {|"encoderOpcode": "encode.expr.function-call"|} direct_raw_encoder;
  assert_contains "function-call raw encoder preserves argument types"
    {|"argumentTypes": [ "Bytes<32>" ]|} direct_raw_encoder;
  assert_contains "function-call raw encoder validates payload"
    {|"rawEncoderPayloadsComplete": true|} direct_raw_encoder;
  let direct_raw_text = Cabol_midnight.Direct_zkir_raw_text.render ir in
  assert_contains "function-call raw text is ready"
    {|"status": "raw-text-candidate-ready"|} direct_raw_text;
  assert_contains "function-call raw text preserves encoder opcode"
    "encode.expr.function-call" direct_raw_text;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "function-call raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "function-call raw artifact preserves encoder opcode"
    "encode.expr.function-call" direct_raw_artifact

let test_midnight_direct_plan_blocks_bad_known_function_call_arity _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let bytes width =
    value_type ~picture:(Printf.sprintf "X(%d)" width)
      (Printf.sprintf "Bytes<%d>" width)
  in
  let source_value =
    decl M.Linkage "SOURCE-VALUE" "source_value" (bytes 32)
  in
  let digest = decl M.Working "DIGEST" "digest" (bytes 32) in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-BAD-FUNCTION-ARITY-HANDOFF";
      compact_name = "direct_bad_function_arity_handoff";
      synthetic_values = [];
      declarations = [ source_value; digest ];
      conditions = [];
      circuits =
        [
          { M.source_name = "HASH-ONCE";
            compact_name = "hash_once";
            public_args = [ source_value ];
            return_type = "Bytes<32>";
            body =
              [
                assign "digest" "sha_256(source_value, source_value)";
                M.Return { value = expr "digest"; value_type = "Bytes<32>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "bad-arity function-call plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "hash_once" ]|} direct_plan;
  assert_contains "bad-arity function-call plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "bad-arity function-call plan records emitter-blocked circuit"
    {|"emitterBlockedCircuits": [ "hash_once" ]|} direct_plan;
  assert_contains "bad-arity function-call plan structures generic call"
    {|"kind": "function-call"|} direct_plan;
  assert_contains "bad-arity function-call plan preserves function name"
    {|"functionName": "sha_256"|} direct_plan;
  assert_contains "bad-arity function-call plan preserves both arguments"
    {|"argumentTypes": [ "Bytes<32>", "Bytes<32>" ]|} direct_plan;
  assert_contains "bad-arity function-call plan reports arity blocker"
    {|"unsupported-function-call-arity"|} direct_plan;
  assert_contains "bad-arity function-call plan is not expression-ready"
    {|"allExpressionsSupported": false|} direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "bad-arity function-call encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "bad-arity function-call encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains "bad-arity function-call encoder input keeps arity reason"
    {|"unsupported-function-call-arity"|} direct_encoder_input

let test_midnight_direct_plan_blocks_bad_known_function_call_argument_type _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let count =
    decl M.Linkage "COUNT" "count" (value_type ~picture:"9(18)" "Uint<64>")
  in
  let digest =
    decl M.Working "DIGEST" "digest" (value_type ~picture:"X(32)" "Bytes<32>")
  in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-BAD-FUNCTION-TYPE-HANDOFF";
      compact_name = "direct_bad_function_type_handoff";
      synthetic_values = [];
      declarations = [ count; digest ];
      conditions = [];
      circuits =
        [
          { M.source_name = "HASH-COUNT";
            compact_name = "hash_count";
            public_args = [ count ];
            return_type = "Bytes<32>";
            body =
              [
                assign "digest" "sha_256(count)";
                M.Return { value = expr "digest"; value_type = "Bytes<32>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "bad-type function-call plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "hash_count" ]|} direct_plan;
  assert_contains "bad-type function-call plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "bad-type function-call plan records emitter-blocked circuit"
    {|"emitterBlockedCircuits": [ "hash_count" ]|} direct_plan;
  assert_contains "bad-type function-call plan structures generic call"
    {|"kind": "function-call"|} direct_plan;
  assert_contains "bad-type function-call plan preserves function name"
    {|"functionName": "sha_256"|} direct_plan;
  assert_contains "bad-type function-call plan preserves argument type"
    {|"argumentTypes": [ "Uint<64>" ]|} direct_plan;
  assert_contains "bad-type function-call plan reports type blocker"
    {|"unsupported-function-call-argument-type"|} direct_plan;
  assert_contains "bad-type function-call plan is not expression-ready"
    {|"allExpressionsSupported": false|} direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "bad-type function-call encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "bad-type function-call encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains "bad-type function-call encoder input keeps type reason"
    {|"unsupported-function-call-argument-type"|} direct_encoder_input

let test_midnight_direct_plan_blocks_unknown_function_call _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let bytes width =
    value_type ~picture:(Printf.sprintf "X(%d)" width)
      (Printf.sprintf "Bytes<%d>" width)
  in
  let source_value =
    decl M.Linkage "SOURCE-VALUE" "source_value" (bytes 32)
  in
  let digest = decl M.Working "DIGEST" "digest" (bytes 32) in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-UNKNOWN-FUNCTION-CALL-HANDOFF";
      compact_name = "direct_unknown_function_call_handoff";
      synthetic_values = [];
      declarations = [ source_value; digest ];
      conditions = [];
      circuits =
        [
          { M.source_name = "HASH-ONCE";
            compact_name = "hash_once";
            public_args = [ source_value ];
            return_type = "Bytes<32>";
            body =
              [
                assign "digest" "opaque_hash(source_value)";
                M.Return { value = expr "digest"; value_type = "Bytes<32>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "unknown function-call plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "hash_once" ]|} direct_plan;
  assert_contains "unknown function-call plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "unknown function-call plan counts no emitter-ready circuits"
    {|"emitterReadyCircuitCount": 0|} direct_plan;
  assert_contains "unknown function-call plan records emitter-blocked circuit"
    {|"emitterBlockedCircuits": [ "hash_once" ]|} direct_plan;
  assert_contains "unknown function-call plan counts emitter-blocked circuit"
    {|"emitterBlockedCircuitCount": 1|} direct_plan;
  assert_contains "unknown function-call plan structures generic call"
    {|"kind": "function-call"|} direct_plan;
  assert_contains "unknown function-call plan records function name"
    {|"functionName": "opaque_hash"|} direct_plan;
  assert_contains "unknown function-call plan blocks raw emitter"
    {|"unsupported-function-call"|} direct_plan;
  assert_contains "unknown function-call plan is not expression-ready"
    {|"allExpressionsSupported": false|} direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "unknown function-call encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "unknown function-call encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains "unknown function-call encoder input preserves payload name"
    {|"functionName": "opaque_hash"|} direct_encoder_input;
  assert_contains "unknown function-call encoder input keeps unsupported reason"
    {|"unsupported-function-call"|} direct_encoder_input

let test_midnight_direct_raw_artifact_covers_non_hash_expression_opcodes _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let assert_contains_all label needles haystack =
    List.iter
      (fun needle -> assert_contains (label ^ ": " ^ needle) needle haystack)
      needles
  in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl ?map_of ?value storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of;
      occurs = None;
      value;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let bytes width =
    value_type ~picture:(Printf.sprintf "X(%d)" width)
      (Printf.sprintf "Bytes<%d>" width)
  in
  let uint = value_type ~picture:"9(18)" "Uint<64>" in
  let bool_type = value_type "Boolean" in
  let field_type = value_type "Field" in
  let map_decl : Cabol_common.Ast.map_decl =
    { key_type = Cabol_common.Ast.MapBytestring;
      value_type = Cabol_common.Ast.MapInteger }
  in
  let source_value =
    decl M.Linkage "SOURCE-VALUE" "source_value" (bytes 5)
  in
  let flag = decl M.Linkage "FLAG" "flag" bool_type in
  let left_count =
    decl M.Linkage "LEFT-COUNT" "left_count" uint
  in
  let right_count =
    decl M.Linkage "RIGHT-COUNT" "right_count" uint
  in
  let balances =
    decl ~map_of:map_decl M.Linkage "BALANCES" "balances"
      (value_type "Map<Bytes<32>, Uint<64>>")
  in
  let account_key =
    decl M.Linkage "ACCOUNT-KEY" "account_key"
      (value_type ~picture:"X(32)" ~usage:Cabol_common.Ast.OctetVector
         "Bytes<32>")
  in
  let allowed_keys =
    decl M.Linkage "ALLOWED-KEYS" "allowed_keys"
      (value_type "Vector<Bytes<32>>")
  in
  let byte_list =
    decl M.Linkage "BYTE-LIST" "byte_list" (value_type "Vector<Bytes<1>>")
  in
  let raw_datum = decl M.Linkage "RAW-DATUM" "raw_datum" field_type in
  let left_part =
    decl M.Working "LEFT-PART" "left_part" (bytes 2)
  in
  let choice = decl M.Working "CHOICE" "choice" (bytes 2) in
  let joined = decl M.Working "JOINED" "joined" (bytes 5) in
  let negated = decl M.Working "NEGATED-FLAG" "negated_flag" bool_type in
  let total = decl M.Working "TOTAL" "total" uint in
  let balance = decl M.Working "BALANCE" "balance" uint in
  let field_tag = decl M.Working "FIELD-TAG" "field_tag" uint in
  let source_length =
    decl M.Working "SOURCE-LENGTH" "source_length" uint
  in
  let has_account_key =
    decl M.Working "HAS-ACCOUNT-KEY" "has_account_key" bool_type
  in
  let selected_byte =
    decl M.Working "SELECTED-BYTE" "selected_byte" (bytes 1)
  in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-NON-HASH-RAW-ARTIFACT";
      compact_name = "direct_non_hash_raw_artifact";
      synthetic_values = [];
      declarations =
        [
          source_value;
          flag;
          left_count;
          right_count;
          balances;
          account_key;
          allowed_keys;
          byte_list;
          raw_datum;
          left_part;
          choice;
          joined;
          negated;
          total;
          balance;
          field_tag;
          source_length;
          has_account_key;
          selected_byte;
        ];
      conditions = [];
      circuits =
        [
          { M.source_name = "NON-HASH-OPS";
            compact_name = "non_hash_ops";
            public_args =
              [
                source_value;
                flag;
                left_count;
                right_count;
                balances;
                account_key;
                allowed_keys;
                byte_list;
                raw_datum;
              ];
            return_type = "Bytes<5>";
            body =
              [
                assign "left_part" "slice<2>(source_value, 1)";
                assign "choice"
                  "(flag ? left_part : slice<2>(source_value, 0))";
                assign "joined"
                  "Bytes[...choice, ...slice<3>(source_value, 2)]";
                assign "negated_flag" "!(flag)";
                assign "total" "left_count + right_count";
                assign "balance" "balances.lookup(account_key)";
                assign "field_tag" "data_constr_tag(raw_datum)";
                assign "source_length" "source_value.length";
                assign "has_account_key" "allowed_keys.includes(account_key)";
                assign "selected_byte" "byte_list[left_count]";
                M.Return { value = expr "joined"; value_type = "Bytes<5>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "non-hash direct plan is ready"
    {|"status": "plan-only"|} direct_plan;
  assert_contains "non-hash direct plan records index-access"
    {|"kind": "index-access"|} direct_plan;
  assert_contains "non-hash direct plan records index-access emitter"
    {|"emitterKind": "index-access"|} direct_plan;
  assert_contains_all "non-hash direct plan carries collection operand types"
    [
      {|"sourceType": "Bytes<5>"|};
      {|"componentTypes": [ "Bytes<2>", "Bytes<3>" ]|};
      {|"mapType": "Map<Bytes<32>, Uint<64>>"|};
      {|"keyType": "Bytes<32>"|};
      {|"receiverType": "Bytes<5>"|};
      {|"receiverType": "Vector<Bytes<32>>"|};
      {|"needleType": "Bytes<32>"|};
      {|"receiverType": "Vector<Bytes<1>>"|};
      {|"indexType": "Uint<64>"|};
    ]
    direct_plan;
  assert_not_contains "non-hash direct plan does not fall back"
    "compact-expression-fallback" direct_plan;
  let direct_wire_program =
    Cabol_midnight.Direct_zkir_wire_program.render ir
  in
  assert_contains "non-hash wire program is ready"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains_all "non-hash wire program carries opcode"
    [
      {|"wireOpcode": "wire.expr.slice"|};
      {|"wireOpcode": "wire.expr.bytes-concat"|};
      {|"wireOpcode": "wire.expr.conditional"|};
      {|"wireOpcode": "wire.expr.unary-op"|};
      {|"wireOpcode": "wire.expr.binary-op"|};
      {|"wireOpcode": "wire.expr.map-lookup"|};
      {|"wireOpcode": "wire.expr.data-constr-call"|};
      {|"wireOpcode": "wire.expr.length-property"|};
      {|"wireOpcode": "wire.expr.includes-call"|};
      {|"wireOpcode": "wire.expr.index-access"|};
    ]
    direct_wire_program;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "non-hash encoder input is ready"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "non-hash encoder input validates payloads"
    {|"payloadsComplete": true|} direct_encoder_input;
  assert_contains_all "non-hash encoder input carries collection operand types"
    [
      {|"sourceType": "Bytes<5>"|};
      {|"componentTypes": [ "Bytes<2>", "Bytes<3>" ]|};
      {|"mapType": "Map<Bytes<32>, Uint<64>>"|};
      {|"keyType": "Bytes<32>"|};
      {|"receiverType": "Bytes<5>"|};
      {|"receiverType": "Vector<Bytes<32>>"|};
      {|"needleType": "Bytes<32>"|};
      {|"receiverType": "Vector<Bytes<1>>"|};
      {|"indexType": "Uint<64>"|};
    ]
    direct_encoder_input;
  assert_contains "non-hash encoder input records no missing payloads"
    {|"missingPayloadFields": []|} direct_encoder_input;
  let direct_raw_preview = Cabol_midnight.Direct_zkir_raw_preview.render ir in
  assert_contains "non-hash raw preview is ready"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains_all "non-hash raw preview carries opcode"
    [
      {|"previewOpcode": "expr.slice"|};
      {|"previewOpcode": "expr.bytes-concat"|};
      {|"previewOpcode": "expr.conditional"|};
      {|"previewOpcode": "expr.unary-op"|};
      {|"previewOpcode": "expr.binary-op"|};
      {|"previewOpcode": "expr.map-lookup"|};
      {|"previewOpcode": "expr.data-constr-call"|};
      {|"previewOpcode": "expr.length-property"|};
      {|"previewOpcode": "expr.includes-call"|};
      {|"previewOpcode": "expr.index-access"|};
    ]
    direct_raw_preview;
  let direct_raw_encoder = Cabol_midnight.Direct_zkir_raw_encoder.render ir in
  assert_contains "non-hash raw encoder is ready"
    {|"status": "raw-encoder-ready"|} direct_raw_encoder;
  assert_contains "non-hash raw encoder validates payloads"
    {|"rawEncoderPayloadsComplete": true|} direct_raw_encoder;
  assert_contains_all "non-hash raw encoder carries opcode"
    [
      {|"encoderOpcode": "encode.expr.slice"|};
      {|"encoderOpcode": "encode.expr.bytes-concat"|};
      {|"encoderOpcode": "encode.expr.conditional"|};
      {|"encoderOpcode": "encode.expr.unary-op"|};
      {|"encoderOpcode": "encode.expr.binary-op"|};
      {|"encoderOpcode": "encode.expr.map-lookup"|};
      {|"encoderOpcode": "encode.expr.data-constr-call"|};
      {|"encoderOpcode": "encode.expr.length-property"|};
      {|"encoderOpcode": "encode.expr.includes-call"|};
      {|"encoderOpcode": "encode.expr.index-access"|};
    ]
    direct_raw_encoder;
  let direct_raw_text = Cabol_midnight.Direct_zkir_raw_text.render ir in
  assert_contains "non-hash raw text is ready"
    {|"status": "raw-text-candidate-ready"|} direct_raw_text;
  assert_contains "non-hash raw text supports opcodes"
    {|"supportedTextOpcodes": true|} direct_raw_text;
  assert_contains_all "non-hash raw text carries opcode"
    [
      "encode.expr.slice";
      "encode.expr.bytes-concat";
      "encode.expr.conditional";
      "encode.expr.unary-op";
      "encode.expr.binary-op";
      "encode.expr.map-lookup";
      "encode.expr.data-constr-call";
      "encode.expr.length-property";
      "encode.expr.includes-call";
      "encode.expr.index-access";
    ]
    direct_raw_text;
  let raw_text_files = Cabol_midnight.Direct_zkir_raw_text.candidate_files ir in
  let raw_text_maps =
    Cabol_midnight.Direct_zkir_raw_text.candidate_map_files ir
  in
  let raw_text_path, raw_text_content =
    match raw_text_files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one raw text sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/raw-text/non_hash_ops.zkir.candidate"
    raw_text_path;
  assert_contains_all "non-hash raw text sidecar carries opcode"
    [
      "encode.expr.slice";
      "encode.expr.bytes-concat";
      "encode.expr.conditional";
      "encode.expr.unary-op";
      "encode.expr.binary-op";
      "encode.expr.map-lookup";
      "encode.expr.data-constr-call";
      "encode.expr.length-property";
      "encode.expr.includes-call";
      "encode.expr.index-access";
    ]
    raw_text_content;
  let _raw_text_map_path, raw_text_map_content =
    match raw_text_maps with
    | [ (_circuit, path, content) ] ->
        assert_equal
          "direct-zkir/raw-text/non_hash_ops.zkir.candidate.map.json"
          path;
        (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one raw text map sidecar, got %d"
             (List.length rows))
  in
  assert_contains "non-hash raw text map records mappings"
    {|"lineMappings": [|} raw_text_map_content;
  assert_contains_all "non-hash raw text map carries payload summaries"
    [
      "slice width=2 offset=1";
      "bytes-concat(";
      "if ";
      "! ";
      " + ";
      "map-lookup map=";
      "data_constr_tag(";
      ".length ->";
      ".includes(";
      "[";
    ]
    raw_text_map_content;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "non-hash raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "non-hash raw artifact validates source maps"
    {|"sourceRawTextCandidateLineMappingsPresent": true|}
    direct_raw_artifact;
  assert_contains "non-hash raw artifact validates complete source maps"
    {|"sourceRawTextCandidateLineMappingsCoverArtifact": true|}
    direct_raw_artifact;
  assert_contains "non-hash raw artifact validates mapping fields"
    {|"sourceRawTextCandidateLineMappingFieldsComplete": true|}
    direct_raw_artifact;
  assert_contains "non-hash raw artifact validates mapping kinds"
    {|"sourceRawTextCandidateLineMappingKindsComplete": true|}
    direct_raw_artifact;
  assert_contains "non-hash raw artifact validates instruction mappings"
    {|"sourceRawTextCandidateInstructionMappingsComplete": true|}
    direct_raw_artifact;
  let artifact_files =
    Cabol_midnight.Direct_zkir_raw_artifact.artifact_files ir
  in
  let artifact_maps =
    Cabol_midnight.Direct_zkir_raw_artifact.artifact_map_files ir
  in
  let artifact_path, artifact_content =
    match artifact_files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one raw artifact sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/raw-artifact/non_hash_ops.zkir.experimental"
    artifact_path;
  assert_equal raw_text_content artifact_content;
  let _artifact_map_path, artifact_map_content =
    match artifact_maps with
    | [ (_circuit, path, content) ] ->
        assert_equal
          "direct-zkir/raw-artifact/non_hash_ops.zkir.experimental.map.json"
          path;
        (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one raw artifact map sidecar, got %d"
             (List.length rows))
  in
  assert_contains "non-hash raw artifact map records mappings"
    {|"lineMappings": [|} artifact_map_content;
  assert_contains "non-hash raw artifact map records mapping count"
    {|"lineMappingCount": |} artifact_map_content;
  assert_contains "non-hash raw artifact map carries source map digest"
    (Digest.string raw_text_map_content |> Digest.to_hex)
    artifact_map_content;
  assert_contains_all "non-hash raw artifact sidecar carries opcode"
    [
      "encode.expr.slice";
      "encode.expr.bytes-concat";
      "encode.expr.conditional";
      "encode.expr.unary-op";
      "encode.expr.binary-op";
      "encode.expr.map-lookup";
      "encode.expr.data-constr-call";
      "encode.expr.length-property";
      "encode.expr.includes-call";
      "encode.expr.index-access";
    ]
    artifact_content;
  assert_contains_all "non-hash raw artifact map carries payload summaries"
    [
      "slice width=2 offset=1";
      "bytes-concat(";
      "if ";
      "! ";
      " + ";
      "map-lookup map=";
      "data_constr_tag(";
      ".length ->";
      ".includes(";
      "[";
    ]
    artifact_map_content

let test_midnight_direct_plan_blocks_malformed_collection_expressions _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let assert_contains_all label needles haystack =
    List.iter
      (fun needle -> assert_contains (label ^ ": " ^ needle) needle haystack)
      needles
  in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let bytes width =
    value_type ~picture:(Printf.sprintf "X(%d)" width)
      (Printf.sprintf "Bytes<%d>" width)
  in
  let uint = value_type ~picture:"9(18)" "Uint<64>" in
  let bool_type = value_type "Boolean" in
  let field_type = value_type "Field" in
  let vector_keys = value_type "Vector<Bytes<32>>" in
  let raw_datum = decl M.Linkage "RAW-DATUM" "raw_datum" field_type in
  let account_key =
    decl M.Linkage "ACCOUNT-KEY" "account_key" (bytes 32)
  in
  let count = decl M.Linkage "COUNT" "count" uint in
  let allowed_keys =
    decl M.Linkage "ALLOWED-KEYS" "allowed_keys" vector_keys
  in
  let raw_length = decl M.Working "RAW-LENGTH" "raw_length" uint in
  let bad_receiver_includes =
    decl M.Working "BAD-RECEIVER-INCLUDES" "bad_receiver_includes" bool_type
  in
  let bad_needle_includes =
    decl M.Working "BAD-NEEDLE-INCLUDES" "bad_needle_includes" bool_type
  in
  let bad_receiver_index =
    decl M.Working "BAD-RECEIVER-INDEX" "bad_receiver_index" field_type
  in
  let bad_index_type =
    decl M.Working "BAD-INDEX-TYPE" "bad_index_type" (bytes 32)
  in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-BAD-COLLECTION-PLAN";
      compact_name = "direct_bad_collection_plan";
      synthetic_values = [];
      declarations =
        [
          raw_datum;
          account_key;
          count;
          allowed_keys;
          raw_length;
          bad_receiver_includes;
          bad_needle_includes;
          bad_receiver_index;
          bad_index_type;
        ];
      conditions = [];
      circuits =
        [
          { M.source_name = "BAD-COLLECTION-OPS";
            compact_name = "bad_collection_ops";
            public_args = [ raw_datum; account_key; count; allowed_keys ];
            return_type = "Uint<64>";
            body =
              [
                assign "raw_length" "raw_datum.length";
                assign "bad_receiver_includes"
                  "raw_datum.includes(account_key)";
                assign "bad_needle_includes"
                  "allowed_keys.includes(count)";
                assign "bad_receiver_index" "raw_datum[count]";
                assign "bad_index_type" "allowed_keys[account_key]";
                M.Return
                  { value = expr "raw_length"; value_type = "Uint<64>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "bad collection plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "bad_collection_ops" ]|} direct_plan;
  assert_contains "bad collection plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "bad collection plan records blocked circuit"
    {|"emitterBlockedCircuits": [ "bad_collection_ops" ]|} direct_plan;
  assert_contains_all "bad collection plan preserves structured nodes"
    [
      {|"kind": "length-property"|};
      {|"kind": "includes-call"|};
      {|"kind": "index-access"|};
      {|"receiverType": "Field"|};
      {|"receiverType": "Vector<Bytes<32>>"|};
      {|"needleType": "Uint<64>"|};
      {|"indexType": "Bytes<32>"|};
    ]
    direct_plan;
  assert_contains_all "bad collection plan reports blockers"
    [
      {|"unsupported-length-receiver-type"|};
      {|"unsupported-includes-receiver-type"|};
      {|"unsupported-includes-needle-type"|};
      {|"unsupported-index-access-receiver-type"|};
      {|"unsupported-index-access-index-type"|};
      {|"allExpressionsSupported": false|};
    ]
    direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "bad collection encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "bad collection encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains_all "bad collection encoder input keeps reasons"
    [
      {|"unsupported-length-receiver-type"|};
      {|"unsupported-includes-receiver-type"|};
      {|"unsupported-includes-needle-type"|};
      {|"unsupported-index-access-receiver-type"|};
      {|"unsupported-index-access-index-type"|};
    ]
    direct_encoder_input

let test_midnight_direct_plan_blocks_malformed_operations _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let assert_contains_all label needles haystack =
    List.iter
      (fun needle -> assert_contains (label ^ ": " ^ needle) needle haystack)
      needles
  in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl ?map_of storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let bytes width =
    value_type ~picture:(Printf.sprintf "X(%d)" width)
      (Printf.sprintf "Bytes<%d>" width)
  in
  let uint = value_type ~picture:"9(18)" "Uint<64>" in
  let map_decl : Cabol_common.Ast.map_decl =
    { key_type = Cabol_common.Ast.MapBytestring;
      value_type = Cabol_common.Ast.MapInteger }
  in
  let count = decl M.Linkage "COUNT" "count" uint in
  let bad_bytes = decl M.Working "BAD-BYTES" "bad_bytes" (bytes 32) in
  let balances =
    decl ~map_of:map_decl M.Working "BALANCES" "balances"
      (value_type "Map<Bytes<32>, Uint<64>>")
  in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-BAD-OPERATIONS-PLAN";
      compact_name = "direct_bad_operations_plan";
      synthetic_values = [];
      declarations = [ count; bad_bytes; balances ];
      conditions = [];
      circuits =
        [
          { M.source_name = "BAD-OPERATION-OPS";
            compact_name = "bad_operation_ops";
            public_args = [ count ];
            return_type = "Boolean";
            body =
              [
                assign "bad_bytes" "count";
                assign "missing_target" "count";
                M.If
                  { condition = expr "count";
                    then_body = [];
                    else_body = [];
                    loc };
                M.MapInsert
                  { map_name = "balances";
                    key = expr "count";
                    value = expr "bad_bytes";
                    disclosure = false;
                    loc };
                M.Return
                  { value = expr "count"; value_type = "Bytes<32>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "bad operations plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "bad_operation_ops" ]|} direct_plan;
  assert_contains "bad operations plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "bad operations plan records blocked circuit"
    {|"emitterBlockedCircuits": [ "bad_operation_ops" ]|} direct_plan;
  assert_contains "bad operations plan keeps expressions supported"
    {|"allExpressionsSupported": true|} direct_plan;
  assert_contains "bad operations plan blocks operations"
    {|"allOperationsSupported": false|} direct_plan;
  assert_contains_all "bad operations plan carries operation types"
    [
      {|"targetType": "Bytes<32>"|};
      {|"targetType": "unknown"|};
      {|"sourceType": "Uint<64>"|};
      {|"conditionType": "Uint<64>"|};
      {|"keyType": "Uint<64>"|};
      {|"valueType": "Bytes<32>"|};
      {|"returnType": "Bytes<32>"|};
      {|"inferredValueType": "Uint<64>"|};
    ]
    direct_plan;
  assert_contains_all "bad operations plan reports blockers"
    [
      {|"unsupported-assignment-type"|};
      {|"unsupported-assignment-target"|};
      {|"unsupported-if-condition-type"|};
      {|"unsupported-map-insert-key-type"|};
      {|"unsupported-map-insert-value-type"|};
      {|"unsupported-return-value-type"|};
      {|"unsupported-return-circuit-type"|};
    ]
    direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "bad operations encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "bad operations encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains_all "bad operations encoder input keeps reasons"
    [
      {|"unsupported-assignment-type"|};
      {|"unsupported-assignment-target"|};
      {|"unsupported-if-condition-type"|};
      {|"unsupported-map-insert-key-type"|};
      {|"unsupported-map-insert-value-type"|};
      {|"unsupported-return-value-type"|};
      {|"unsupported-return-circuit-type"|};
    ]
    direct_encoder_input

let test_midnight_direct_plan_blocks_malformed_operator_expressions _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let assert_contains_all label needles haystack =
    List.iter
      (fun needle -> assert_contains (label ^ ": " ^ needle) needle haystack)
      needles
  in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let bytes width =
    value_type ~picture:(Printf.sprintf "X(%d)" width)
      (Printf.sprintf "Bytes<%d>" width)
  in
  let uint = value_type ~picture:"9(18)" "Uint<64>" in
  let bool_type = value_type "Boolean" in
  let field_type = value_type "Field" in
  let count = decl M.Linkage "COUNT" "count" uint in
  let flag = decl M.Linkage "FLAG" "flag" bool_type in
  let source_value =
    decl M.Linkage "SOURCE-VALUE" "source_value" (bytes 2)
  in
  let bad_not = decl M.Working "BAD-NOT" "bad_not" bool_type in
  let bad_bool = decl M.Working "BAD-BOOL" "bad_bool" bool_type in
  let bad_total = decl M.Working "BAD-TOTAL" "bad_total" uint in
  let bad_equal = decl M.Working "BAD-EQUAL" "bad_equal" bool_type in
  let bad_choice = decl M.Working "BAD-CHOICE" "bad_choice" field_type in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-BAD-OPERATORS-PLAN";
      compact_name = "direct_bad_operators_plan";
      synthetic_values = [];
      declarations =
        [
          count;
          flag;
          source_value;
          bad_not;
          bad_bool;
          bad_total;
          bad_equal;
          bad_choice;
        ];
      conditions = [];
      circuits =
        [
          { M.source_name = "BAD-OPERATOR-OPS";
            compact_name = "bad_operator_ops";
            public_args = [ count; flag; source_value ];
            return_type = "Boolean";
            body =
              [
                assign "bad_not" "!(count)";
                assign "bad_bool" "count && flag";
                assign "bad_total" "count + flag";
                assign "bad_equal" "count == source_value";
                assign "bad_choice" "(count ? source_value : count)";
                M.Return { value = expr "bad_bool"; value_type = "Boolean"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "bad operators plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "bad_operator_ops" ]|} direct_plan;
  assert_contains "bad operators plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "bad operators plan records blocked circuit"
    {|"emitterBlockedCircuits": [ "bad_operator_ops" ]|} direct_plan;
  assert_contains "bad operators plan keeps operations supported"
    {|"allOperationsSupported": true|} direct_plan;
  assert_contains "bad operators plan blocks expressions"
    {|"allExpressionsSupported": false|} direct_plan;
  assert_contains_all "bad operators plan preserves structured nodes"
    [
      {|"kind": "unary-op"|};
      {|"kind": "binary-op"|};
      {|"kind": "conditional"|};
      {|"operandType": "Uint<64>"|};
      {|"leftType": "Uint<64>"|};
      {|"rightType": "Boolean"|};
      {|"rightType": "Bytes<2>"|};
      {|"conditionType": "Uint<64>"|};
      {|"thenType": "Bytes<2>"|};
      {|"elseType": "Uint<64>"|};
    ]
    direct_plan;
  assert_contains_all "bad operators plan reports blockers"
    [
      {|"unsupported-unary-operand-type"|};
      {|"unsupported-binary-boolean-operand-type"|};
      {|"unsupported-binary-numeric-operand-type"|};
      {|"unsupported-binary-equality-operand-type"|};
      {|"unsupported-conditional-condition-type"|};
      {|"unsupported-conditional-branch-type"|};
    ]
    direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "bad operators encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "bad operators encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains_all "bad operators encoder input keeps reasons"
    [
      {|"unsupported-unary-operand-type"|};
      {|"unsupported-binary-boolean-operand-type"|};
      {|"unsupported-binary-numeric-operand-type"|};
      {|"unsupported-binary-equality-operand-type"|};
      {|"unsupported-conditional-condition-type"|};
      {|"unsupported-conditional-branch-type"|};
    ]
    direct_encoder_input

let test_midnight_direct_plan_blocks_negative_uint_literal _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let count =
    decl M.Working "COUNT" "count" (value_type ~picture:"9(18)" "Uint<64>")
  in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir =
    { M.contract_name = "DIRECT-NEGATIVE-UINT-LITERAL";
      compact_name = "direct_negative_uint_literal";
      synthetic_values = [];
      declarations = [ count ];
      conditions = [];
      circuits =
        [
          { M.source_name = "RUN";
            compact_name = "run";
            public_args = [];
            return_type = "Uint<64>";
            body =
              [
                assign "count" "-1";
                M.Return { value = expr "count"; value_type = "Uint<64>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "negative uint plan keeps pure circuit eligible"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "negative uint plan records no emitter-ready circuits"
    {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains "negative uint plan records blocked circuit"
    {|"emitterBlockedCircuits": [ "run" ]|} direct_plan;
  assert_contains "negative uint plan structures uint literal"
    {|"kind": "uint-literal"|} direct_plan;
  assert_contains "negative uint plan preserves literal value"
    {|"value": -1|} direct_plan;
  assert_contains "negative uint plan reports literal blocker"
    {|"unsupported-uint-literal-value"|} direct_plan;
  assert_contains "negative uint plan is not expression-ready"
    {|"allExpressionsSupported": false|} direct_plan;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "negative uint encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} direct_encoder_input;
  assert_contains "negative uint encoder input records blocked handoff"
    {|"blockedEncoderInputAvailable": true|} direct_encoder_input;
  assert_contains "negative uint encoder input keeps literal reason"
    {|"unsupported-uint-literal-value"|} direct_encoder_input

let test_midnight_direct_plan_preserves_large_uint_literals _ =
  let module M = Cabol_midnight.Midnight_ir in
  let loc = Cabol_common.Ast.dummy_loc in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    { M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc }
  in
  let expr compact = { M.source = compact; compact } in
  let count =
    decl M.Working "COUNT" "count" (value_type ~picture:"9(20)" "Uint<64>")
  in
  let assign target source =
    M.Assign { target = expr target; source = expr source; disclosure = false; loc }
  in
  let ir_for literal =
    { M.contract_name = "DIRECT-LARGE-UINT-LITERAL";
      compact_name = "direct_large_uint_literal";
      synthetic_values = [];
      declarations = [ count ];
      conditions = [];
      circuits =
        [
          { M.source_name = "RUN";
            compact_name = "run";
            public_args = [];
            return_type = "Uint<64>";
            body =
              [
                assign "count" literal;
                M.Return { value = expr "count"; value_type = "Uint<64>"; loc };
              ];
            loc };
        ];
      diagnostics = [] }
  in
  let max_uint = "18446744073709551615" in
  let max_ir = ir_for max_uint in
  let max_plan = Cabol_midnight.Direct_zkir_plan.render max_ir in
  assert_contains "max uint plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} max_plan;
  assert_contains "max uint plan structures uint literal"
    {|"kind": "uint-literal"|} max_plan;
  assert_contains "max uint plan preserves exact literal"
    {|"value": 18446744073709551615|} max_plan;
  assert_not_contains "max uint plan does not fall back"
    "compact-expression-fallback" max_plan;
  assert_not_contains "max uint plan does not report literal blocker"
    "unsupported-uint-literal-value" max_plan;
  let max_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render max_ir
  in
  assert_contains "max uint raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} max_raw_artifact;
  assert_contains "max uint raw artifact preserves literal value"
    {|"literalValue": 18446744073709551615|} max_raw_artifact;
  let overflow = "18446744073709551616" in
  let overflow_ir = ir_for overflow in
  let overflow_plan = Cabol_midnight.Direct_zkir_plan.render overflow_ir in
  assert_contains "overflow uint plan records no ready circuits"
    {|"emitterReadyCircuits": []|} overflow_plan;
  assert_contains "overflow uint plan records blocked circuit"
    {|"emitterBlockedCircuits": [ "run" ]|} overflow_plan;
  assert_contains "overflow uint plan structures uint literal"
    {|"kind": "uint-literal"|} overflow_plan;
  assert_contains "overflow uint plan preserves exact literal"
    {|"value": 18446744073709551616|} overflow_plan;
  assert_contains "overflow uint plan reports literal blocker"
    {|"unsupported-uint-literal-value"|} overflow_plan;
  assert_not_contains "overflow uint plan does not fall back"
    "compact-expression-fallback" overflow_plan;
  let overflow_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render overflow_ir
  in
  assert_contains "overflow uint encoder input has no ready circuits"
    {|"status": "no-encoder-input-circuits"|} overflow_encoder_input;
  assert_contains "overflow uint encoder input keeps literal reason"
    {|"unsupported-uint-literal-value"|} overflow_encoder_input

let test_midnight_direct_raw_artifact_covers_return_unit_circuit _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PURE-UNIT-DIRECT-ARTIFACT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.

ENTRY-POINT RUN.
    EXIT-CIRCUIT.

END CONTRACT PURE-UNIT-DIRECT-ARTIFACT.
|}
  in
  let program =
    parse_source ~filename:"pure_unit_direct_artifact.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "pure unit Compact circuit is marked pure"
    "export pure circuit run(): [] {" compact;
  assert_contains "pure unit Compact circuit returns unit" "return [];" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "unit direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "unit direct plan records return-unit operation"
    {|"op": "return-unit"|} direct_plan;
  assert_contains "unit direct plan has no unsupported reasons"
    {|"unsupportedReasons": []|} direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "unit direct draft records return-unit opcode"
    {|"opcode": "draft.return-unit"|} direct_draft;
  let direct_wire_program =
    Cabol_midnight.Direct_zkir_wire_program.render ir
  in
  assert_contains "unit direct wire program is ready"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains "unit direct wire program records return-unit opcode"
    {|"wireOpcode": "wire.return-unit"|} direct_wire_program;
  assert_contains "unit direct wire program has no unknown wires"
    {|"unknownWireReferences": []|} direct_wire_program;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "unit direct encoder input is ready"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "unit direct encoder input validates payloads"
    {|"payloadsComplete": true|} direct_encoder_input;
  let direct_raw_preview = Cabol_midnight.Direct_zkir_raw_preview.render ir in
  assert_contains "unit direct raw preview is ready"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "unit direct raw preview records return-unit opcode"
    {|"previewOpcode": "return-unit"|} direct_raw_preview;
  assert_contains "unit direct raw preview summarizes return-unit"
    "return-unit []" direct_raw_preview;
  let direct_raw_encoder = Cabol_midnight.Direct_zkir_raw_encoder.render ir in
  assert_contains "unit direct raw encoder is ready"
    {|"status": "raw-encoder-ready"|} direct_raw_encoder;
  assert_contains "unit direct raw encoder records return-unit opcode"
    {|"encoderOpcode": "encode.return-unit"|} direct_raw_encoder;
  assert_contains "unit direct raw encoder validates payloads"
    {|"rawEncoderPayloadsComplete": true|} direct_raw_encoder;
  let direct_raw_text = Cabol_midnight.Direct_zkir_raw_text.render ir in
  assert_contains "unit direct raw text is ready"
    {|"status": "raw-text-candidate-ready"|} direct_raw_text;
  assert_contains "unit direct raw text records return-unit opcode"
    "encode.return-unit" direct_raw_text;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "unit direct raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "unit direct raw artifact validates source maps"
    {|"sourceRawTextCandidateLineMappingsCoverArtifact": true|}
    direct_raw_artifact;
  let artifact_files =
    Cabol_midnight.Direct_zkir_raw_artifact.artifact_files ir
  in
  let artifact_maps =
    Cabol_midnight.Direct_zkir_raw_artifact.artifact_map_files ir
  in
  let artifact_path, artifact_content =
    match artifact_files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one unit raw artifact sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/raw-artifact/run.zkir.experimental"
    artifact_path;
  assert_contains "unit raw artifact sidecar carries return-unit opcode"
    "encode.return-unit" artifact_content;
  let _artifact_map_path, artifact_map_content =
    match artifact_maps with
    | [ (_circuit, path, content) ] ->
        assert_equal
          "direct-zkir/raw-artifact/run.zkir.experimental.map.json"
          path;
        (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one unit raw artifact map sidecar, got %d"
             (List.length rows))
  in
  assert_contains "unit raw artifact map records return-unit payload"
    {|"payloadSummary": "return-unit []"|} artifact_map_content

let test_midnight_direct_raw_artifact_covers_branch_operation _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PURE-BRANCH-DIRECT-ARTIFACT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01  RESULT-VALUE PIC 9.

LINKAGE SECTION.
01  INPUTS.
    05  LEFT-VALUE  PIC 9.
    05  RIGHT-VALUE PIC 9.

PROCEDURE DIVISION.

ENTRY-POINT CHOOSE USING LEFT-VALUE RIGHT-VALUE.
    IF LEFT-VALUE IS GREATER THAN RIGHT-VALUE
        MOVE LEFT-VALUE TO RESULT-VALUE
    ELSE
        MOVE RIGHT-VALUE TO RESULT-VALUE
    END-IF.

    GOBACK RETURNING RESULT-VALUE.

END CONTRACT PURE-BRANCH-DIRECT-ARTIFACT.
|}
  in
  let program =
    parse_source ~filename:"pure_branch_direct_artifact.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "branch direct plan records eligible circuit"
    {|"eligibleCircuits": [ "choose" ]|} direct_plan;
  assert_contains "branch direct plan records branch operation"
    {|"op": "if"|} direct_plan;
  assert_contains "branch direct plan records then operation id"
    {|"thenOperationIds": [ "op-0002" ]|} direct_plan;
  assert_contains "branch direct plan records else operation id"
    {|"elseOperationIds": [ "op-0003" ]|} direct_plan;
  assert_contains "branch direct plan has no unsupported reasons"
    {|"unsupportedReasons": []|} direct_plan;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "branch direct draft records branch opcode"
    {|"opcode": "draft.branch"|} direct_draft;
  assert_contains "branch direct draft records branch condition id"
    {|"conditionExpressionId": "expr-0001"|} direct_draft;
  assert_contains "branch direct draft records branch condition wire"
    {|"conditionExpressionInputWireId": "wire-|} direct_draft;
  let direct_wire_program =
    Cabol_midnight.Direct_zkir_wire_program.render ir
  in
  assert_contains "branch direct wire program is ready"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains "branch direct wire program records branch opcode"
    {|"wireOpcode": "wire.branch"|} direct_wire_program;
  assert_contains "branch direct wire program has no unsupported opcodes"
    {|"unsupportedWireOpcodes": []|} direct_wire_program;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "branch direct encoder input is ready"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "branch direct encoder input validates payloads"
    {|"payloadsComplete": true|} direct_encoder_input;
  assert_contains "branch direct encoder input records branch payload"
    {|"thenOperationIds": [ "op-0002" ]|} direct_encoder_input;
  assert_contains "branch direct encoder input records condition wire"
    {|"conditionExpressionInputWireId": "wire-|} direct_encoder_input;
  let direct_raw_preview = Cabol_midnight.Direct_zkir_raw_preview.render ir in
  assert_contains "branch direct raw preview is ready"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "branch direct raw preview records branch opcode"
    {|"previewOpcode": "branch"|} direct_raw_preview;
  assert_contains "branch direct raw preview summarizes branch payload"
    "branch expr-0001 wire=wire-"
    direct_raw_preview;
  let direct_raw_encoder = Cabol_midnight.Direct_zkir_raw_encoder.render ir in
  assert_contains "branch direct raw encoder is ready"
    {|"status": "raw-encoder-ready"|} direct_raw_encoder;
  assert_contains "branch direct raw encoder records branch opcode"
    {|"encoderOpcode": "encode.branch"|} direct_raw_encoder;
  assert_contains "branch direct raw encoder validates payloads"
    {|"rawEncoderPayloadsComplete": true|} direct_raw_encoder;
  assert_contains "branch direct raw encoder preserves condition wire"
    {|"conditionExpressionInputWireId": "wire-|} direct_raw_encoder;
  let direct_raw_text = Cabol_midnight.Direct_zkir_raw_text.render ir in
  assert_contains "branch direct raw text is ready"
    {|"status": "raw-text-candidate-ready"|} direct_raw_text;
  assert_contains "branch direct raw text records branch opcode"
    "encode.branch" direct_raw_text;
  let official_text = Cabol_midnight.Direct_zkir_emit.render_official_text ir in
  assert_contains "branch official text candidate is ready"
    {|"status": "official-text-candidate-ready"|} official_text;
  assert_contains "branch official text keeps non-official status"
    {|"officialZkir": false|} official_text;
  assert_contains "branch official text records AST"
    {|"officialTextAstBuiltCount": 1|} official_text;
  assert_contains "branch official text supports branch opcode"
    {|"supportedOfficialTextOpcodes": true|} official_text;
  assert_contains "branch official text has no unsupported opcodes"
    {|"unsupportedOfficialTextOpcodes": []|} official_text;
  assert_contains "branch official text carries branch opcode"
    {|"wireOpcode": "wire.branch"|} official_text;
  assert_contains "branch official text carries binary condition"
    {|"wireOpcode": "wire.expr.binary-op"|} official_text;
  let official_text_files =
    Cabol_midnight.Direct_zkir_emit.official_text_candidate_files ir
  in
  let official_text_path, official_text_content =
    match official_text_files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one branch official text sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/official-text/choose.zkir.candidate"
    official_text_path;
  assert_contains "branch official text sidecar carries branch payload"
    "branch id=instr-0001 opcode=wire.branch" official_text_content;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "branch direct raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "branch direct raw artifact validates source maps"
    {|"sourceRawTextCandidateLineMappingsCoverArtifact": true|}
    direct_raw_artifact;
  assert_contains "branch direct raw artifact preserves condition wire"
    {|"conditionExpressionInputWireId": "wire-|} direct_raw_artifact;
  let artifact_files =
    Cabol_midnight.Direct_zkir_raw_artifact.artifact_files ir
  in
  let artifact_maps =
    Cabol_midnight.Direct_zkir_raw_artifact.artifact_map_files ir
  in
  let artifact_path, artifact_content =
    match artifact_files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one branch raw artifact sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/raw-artifact/choose.zkir.experimental"
    artifact_path;
  assert_contains "branch raw artifact sidecar carries branch opcode"
    "encode.branch" artifact_content;
  let _artifact_map_path, artifact_map_content =
    match artifact_maps with
    | [ (_circuit, path, content) ] ->
        assert_equal
          "direct-zkir/raw-artifact/choose.zkir.experimental.map.json"
          path;
        (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one branch raw artifact map sidecar, got %d"
             (List.length rows))
  in
  assert_contains "branch raw artifact map records branch payload"
    {|"payloadSummary": "branch expr-0001 wire=wire-|}
    artifact_map_content

let test_midnight_direct_raw_artifact_covers_reject_operation _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PURE-REJECT-DIRECT-ARTIFACT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LINKAGE SECTION.
01  INPUTS.
    05  INPUT-VALUE PIC 9.

PROCEDURE DIVISION.

ENTRY-POINT CHECK USING INPUT-VALUE.
    IF INPUT-VALUE EQUAL 0
        REJECT-TRANSACTION
            BECAUSE "ZERO INPUT"
            CODE "PURE-REJECT-001"
    END-IF.

    GOBACK RETURNING INPUT-VALUE.

END CONTRACT PURE-REJECT-DIRECT-ARTIFACT.
|}
  in
  let program =
    parse_source ~filename:"pure_reject_direct_artifact.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "pure reject Compact circuit is marked pure"
    "export pure circuit check(input_value: Uint<64>): Uint<64> {" compact;
  assert_contains "pure reject Compact circuit keeps assertion"
    "assert(false, \"PURE-REJECT-001: ZERO INPUT\");" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "reject direct plan records eligible circuit"
    {|"eligibleCircuits": [ "check" ]|} direct_plan;
  assert_contains "reject direct plan records reject operation"
    {|"op": "reject"|} direct_plan;
  assert_contains "reject direct plan records reject code"
    {|"code": "PURE-REJECT-001"|} direct_plan;
  assert_contains "reject direct plan has no unsupported reasons"
    {|"unsupportedReasons": []|} direct_plan;
  assert_contains "reject direct plan marks operations supported"
    {|"allOperationsSupported": true|} direct_plan;
  let direct_boundary =
    Cabol_midnight.Direct_zkir_boundary.render ir
  in
  assert_contains "reject direct boundary remains pure-ready"
    {|"status": "direct-boundary-ready"|} direct_boundary;
  assert_contains "reject direct boundary records rejection point"
    {|"rejectionPoints": [|} direct_boundary;
  assert_contains "reject direct boundary records eligible circuit"
    {|"directEligibleCircuits": [ "check" ]|} direct_boundary;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "reject direct draft records reject opcode"
    {|"opcode": "draft.reject"|} direct_draft;
  assert_contains "reject direct draft records reject reason"
    {|"reason": "ZERO INPUT"|} direct_draft;
  assert_not_contains "reject direct draft avoids unsupported reject"
    "draft.unsupported.reject" direct_draft;
  let direct_wire_program =
    Cabol_midnight.Direct_zkir_wire_program.render ir
  in
  assert_contains "reject direct wire program is ready"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains "reject direct wire program records reject opcode"
    {|"wireOpcode": "wire.reject"|} direct_wire_program;
  assert_contains "reject direct wire program has no unsupported opcodes"
    {|"unsupportedWireOpcodes": []|} direct_wire_program;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "reject direct encoder input is ready"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "reject direct encoder input validates payloads"
    {|"payloadsComplete": true|} direct_encoder_input;
  assert_contains "reject direct encoder input records reject code"
    {|"code": "PURE-REJECT-001"|} direct_encoder_input;
  let direct_raw_preview = Cabol_midnight.Direct_zkir_raw_preview.render ir in
  assert_contains "reject direct raw preview is ready"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "reject direct raw preview records reject opcode"
    {|"previewOpcode": "reject"|} direct_raw_preview;
  assert_contains "reject direct raw preview summarizes reject payload"
    "reject code=PURE-REJECT-001 reason=ZERO INPUT" direct_raw_preview;
  let direct_raw_encoder = Cabol_midnight.Direct_zkir_raw_encoder.render ir in
  assert_contains "reject direct raw encoder is ready"
    {|"status": "raw-encoder-ready"|} direct_raw_encoder;
  assert_contains "reject direct raw encoder records reject opcode"
    {|"encoderOpcode": "encode.reject"|} direct_raw_encoder;
  assert_contains "reject direct raw encoder validates payloads"
    {|"rawEncoderPayloadsComplete": true|} direct_raw_encoder;
  let direct_raw_text = Cabol_midnight.Direct_zkir_raw_text.render ir in
  assert_contains "reject direct raw text is ready"
    {|"status": "raw-text-candidate-ready"|} direct_raw_text;
  assert_contains "reject direct raw text records reject opcode"
    "encode.reject" direct_raw_text;
  let official_text = Cabol_midnight.Direct_zkir_emit.render_official_text ir in
  assert_contains "reject official text candidate is ready"
    {|"status": "official-text-candidate-ready"|} official_text;
  assert_contains "reject official text keeps non-official status"
    {|"officialZkir": false|} official_text;
  assert_contains "reject official text records AST"
    {|"officialTextAstBuiltCount": 1|} official_text;
  assert_contains "reject official text supports reject opcode"
    {|"supportedOfficialTextOpcodes": true|} official_text;
  assert_contains "reject official text has no unsupported opcodes"
    {|"unsupportedOfficialTextOpcodes": []|} official_text;
  assert_contains "reject official text carries reject opcode"
    {|"wireOpcode": "wire.reject"|} official_text;
  assert_contains "reject official text carries reject reason"
    {|"reason": "ZERO INPUT"|} official_text;
  let official_text_files =
    Cabol_midnight.Direct_zkir_emit.official_text_candidate_files ir
  in
  let official_text_path, official_text_content =
    match official_text_files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one reject official text sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/official-text/check.zkir.candidate"
    official_text_path;
  assert_contains "reject official text sidecar carries reject payload"
    "reject id=instr-" official_text_content;
  assert_contains "reject official text sidecar carries reject opcode"
    "opcode=wire.reject" official_text_content;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "reject direct raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "reject direct raw artifact carries rejection points"
    {|"rejectionPoints": [|} direct_raw_artifact;
  assert_contains "reject direct raw artifact counts rejection points"
    {|"rejectionPointCount": 1|} direct_raw_artifact;
  assert_contains "reject direct raw artifact keeps rejection code"
    {|"code": "PURE-REJECT-001"|} direct_raw_artifact;
  assert_contains "reject direct raw artifact validates source maps"
    {|"sourceRawTextCandidateLineMappingsCoverArtifact": true|}
    direct_raw_artifact;
  let artifact_files =
    Cabol_midnight.Direct_zkir_raw_artifact.artifact_files ir
  in
  let artifact_maps =
    Cabol_midnight.Direct_zkir_raw_artifact.artifact_map_files ir
  in
  let artifact_path, artifact_content =
    match artifact_files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one reject raw artifact sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/raw-artifact/check.zkir.experimental"
    artifact_path;
  assert_contains "reject raw artifact sidecar carries reject opcode"
    "encode.reject" artifact_content;
  let _artifact_map_path, artifact_map_content =
    match artifact_maps with
    | [ (_circuit, path, content) ] ->
        assert_equal
          "direct-zkir/raw-artifact/check.zkir.experimental.map.json"
          path;
        (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one reject raw artifact map sidecar, got %d"
             (List.length rows))
  in
  assert_contains "reject raw artifact map records reject payload"
    {|"payloadSummary": "reject code=PURE-REJECT-001 reason=ZERO INPUT"|}
    artifact_map_content;
  assert_contains "reject raw artifact map carries rejection points"
    {|"rejectionPoints": [|} artifact_map_content;
  assert_contains "reject raw artifact map counts rejection points"
    {|"rejectionPointCount": 1|} artifact_map_content;
  let comparison =
    Cabol_midnight.Direct_zkir_comparison.render
      ~output_dir:(make_temp_dir "cabol_midnight_reject_comparison")
      ~toolchain_manifest:(`Assoc [ ("status", `String "test-reference") ])
      ~proof_circuits:[] ir
  in
  assert_contains "reject direct comparison records rejection count"
    {|"rawArtifactRejectionPointCount": 1|} comparison;
  assert_contains "reject direct comparison records no display diagnostics"
    {|"rawArtifactDisplayDiagnosticCount": 0|} comparison

let test_midnight_direct_raw_artifact_covers_display_operation _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PURE-DISPLAY-DIRECT-ARTIFACT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LINKAGE SECTION.
01  INPUTS.
    05  INPUT-VALUE PIC 9.

PROCEDURE DIVISION.

ENTRY-POINT TRACE USING INPUT-VALUE.
    DISPLAY INPUT-VALUE.
    GOBACK RETURNING INPUT-VALUE.

END CONTRACT PURE-DISPLAY-DIRECT-ARTIFACT.
|}
  in
  let program =
    parse_source ~filename:"pure_display_direct_artifact.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "pure display Compact circuit is marked pure"
    "export pure circuit trace(input_value: Uint<64>): Uint<64> {" compact;
  assert_contains "pure display Compact circuit keeps display comment"
    "// DISPLAY INPUT-VALUE" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "display direct plan records eligible circuit"
    {|"eligibleCircuits": [ "trace" ]|} direct_plan;
  assert_contains "display direct plan records display operation"
    {|"op": "display"|} direct_plan;
  assert_contains "display direct plan has no unsupported reasons"
    {|"unsupportedReasons": []|} direct_plan;
  assert_contains "display direct plan marks operations supported"
    {|"allOperationsSupported": true|} direct_plan;
  let direct_boundary =
    Cabol_midnight.Direct_zkir_boundary.render ir
  in
  assert_contains "display direct boundary remains pure-ready"
    {|"status": "direct-boundary-ready"|} direct_boundary;
  assert_contains "display direct boundary records display diagnostic"
    {|"displayDiagnostics": [|} direct_boundary;
  assert_contains "display direct boundary records eligible circuit"
    {|"directEligibleCircuits": [ "trace" ]|} direct_boundary;
  let direct_draft = Cabol_midnight.Direct_zkir_draft.render ir in
  assert_contains "display direct draft records display opcode"
    {|"opcode": "draft.display"|} direct_draft;
  assert_contains "display direct draft records message expression"
    {|"messageExpressionId": "expr-0001"|} direct_draft;
  assert_contains "display direct draft records message input wire"
    {|"messageExpressionInputWireId": "wire-|} direct_draft;
  let direct_wire_program =
    Cabol_midnight.Direct_zkir_wire_program.render ir
  in
  assert_contains "display direct wire program is ready"
    {|"status": "wire-program-ready"|} direct_wire_program;
  assert_contains "display direct wire program records display opcode"
    {|"wireOpcode": "wire.display"|} direct_wire_program;
  assert_contains "display direct wire program has no unsupported opcodes"
    {|"unsupportedWireOpcodes": []|} direct_wire_program;
  let direct_encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.render ir
  in
  assert_contains "display direct encoder input is ready"
    {|"status": "encoder-input-ready"|} direct_encoder_input;
  assert_contains "display direct encoder input validates payloads"
    {|"payloadsComplete": true|} direct_encoder_input;
  assert_contains "display direct encoder input records message expression"
    {|"messageExpressionId": "expr-0001"|} direct_encoder_input;
  assert_contains "display direct encoder input records message input wire"
    {|"messageExpressionInputWireId": "wire-|} direct_encoder_input;
  let direct_raw_preview = Cabol_midnight.Direct_zkir_raw_preview.render ir in
  assert_contains "display direct raw preview is ready"
    {|"status": "raw-preview-ready"|} direct_raw_preview;
  assert_contains "display direct raw preview records display opcode"
    {|"previewOpcode": "display"|} direct_raw_preview;
  assert_contains "display direct raw preview summarizes display payload"
    "display expr-0001 wire=wire-" direct_raw_preview;
  let direct_raw_encoder = Cabol_midnight.Direct_zkir_raw_encoder.render ir in
  assert_contains "display direct raw encoder is ready"
    {|"status": "raw-encoder-ready"|} direct_raw_encoder;
  assert_contains "display direct raw encoder records display opcode"
    {|"encoderOpcode": "encode.display"|} direct_raw_encoder;
  assert_contains "display direct raw encoder validates payloads"
    {|"rawEncoderPayloadsComplete": true|} direct_raw_encoder;
  assert_contains "display direct raw encoder preserves message input wire"
    {|"messageExpressionInputWireId": "wire-|} direct_raw_encoder;
  let direct_raw_text = Cabol_midnight.Direct_zkir_raw_text.render ir in
  assert_contains "display direct raw text is ready"
    {|"status": "raw-text-candidate-ready"|} direct_raw_text;
  assert_contains "display direct raw text records display opcode"
    "encode.display" direct_raw_text;
  let official_text = Cabol_midnight.Direct_zkir_emit.render_official_text ir in
  assert_contains "display official text candidate is ready"
    {|"status": "official-text-candidate-ready"|} official_text;
  assert_contains "display official text keeps non-official status"
    {|"officialZkir": false|} official_text;
  assert_contains "display official text records AST"
    {|"officialTextAstBuiltCount": 1|} official_text;
  assert_contains "display official text supports display opcode"
    {|"supportedOfficialTextOpcodes": true|} official_text;
  assert_contains "display official text has no unsupported opcodes"
    {|"unsupportedOfficialTextOpcodes": []|} official_text;
  assert_contains "display official text carries display opcode"
    {|"wireOpcode": "wire.display"|} official_text;
  assert_contains "display official text carries message input wire"
    {|"messageExpressionInputWireId": "wire-|} official_text;
  let official_text_files =
    Cabol_midnight.Direct_zkir_emit.official_text_candidate_files ir
  in
  let official_text_path, official_text_content =
    match official_text_files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one display official text sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/official-text/trace.zkir.candidate"
    official_text_path;
  assert_contains "display official text sidecar carries display payload"
    "display id=instr-" official_text_content;
  assert_contains "display official text sidecar carries display opcode"
    "opcode=wire.display" official_text_content;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "display direct raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "display direct raw artifact carries display diagnostics"
    {|"displayDiagnostics": [|} direct_raw_artifact;
  assert_contains "display direct raw artifact counts display diagnostics"
    {|"displayDiagnosticCount": 1|} direct_raw_artifact;
  assert_contains "display direct raw artifact keeps display message"
    {|"compact": "input_value"|} direct_raw_artifact;
  assert_contains "display direct raw artifact validates source maps"
    {|"sourceRawTextCandidateLineMappingsCoverArtifact": true|}
    direct_raw_artifact;
  assert_contains "display direct raw artifact preserves message input wire"
    {|"messageExpressionInputWireId": "wire-|} direct_raw_artifact;
  let artifact_files =
    Cabol_midnight.Direct_zkir_raw_artifact.artifact_files ir
  in
  let artifact_maps =
    Cabol_midnight.Direct_zkir_raw_artifact.artifact_map_files ir
  in
  let artifact_path, artifact_content =
    match artifact_files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one display raw artifact sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/raw-artifact/trace.zkir.experimental"
    artifact_path;
  assert_contains "display raw artifact sidecar carries display opcode"
    "encode.display" artifact_content;
  let _artifact_map_path, artifact_map_content =
    match artifact_maps with
    | [ (_circuit, path, content) ] ->
        assert_equal
          "direct-zkir/raw-artifact/trace.zkir.experimental.map.json"
          path;
        (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf "expected one display raw artifact map sidecar, got %d"
             (List.length rows))
  in
  assert_contains "display raw artifact map records display payload"
    {|"payloadSummary": "display expr-0001 wire=wire-|}
    artifact_map_content;
  assert_contains "display raw artifact map carries display diagnostics"
    {|"displayDiagnostics": [|} artifact_map_content;
  assert_contains "display raw artifact map counts display diagnostics"
    {|"displayDiagnosticCount": 1|} artifact_map_content;
  let comparison =
    Cabol_midnight.Direct_zkir_comparison.render
      ~output_dir:(make_temp_dir "cabol_midnight_display_comparison")
      ~toolchain_manifest:(`Assoc [ ("status", `String "test-reference") ])
      ~proof_circuits:[] ir
  in
  assert_contains "display direct comparison records no rejection points"
    {|"rawArtifactRejectionPointCount": 0|} comparison;
  assert_contains "display direct comparison records display count"
    {|"rawArtifactDisplayDiagnosticCount": 1|} comparison

let test_midnight_direct_raw_artifact_rejects_incomplete_line_mappings _ =
  let text = "line-one\nline-two\n" in
  let digest = Digest.string text |> Digest.to_hex in
  let validation =
    Cabol_midnight.Direct_zkir_raw_artifact.raw_artifact_validation_json
      ~boundary_metadata_present:true ~raw_text_candidate_ready:true
      ~candidate_digest:(Some digest) ~artifact_digest:(Some digest) ~text
      ~candidate_map_present:true
      ~candidate_line_mappings:[ `Assoc [ ("line", `Int 1) ] ]
  in
  let rendered = Cabol_midnight.Midnight_ir.pp_json validation in
  assert_contains "incomplete line mappings block raw artifact readiness"
    {|"readyForDirectRawArtifact": false|} rendered;
  assert_contains "incomplete line mappings record artifact line count"
    {|"directRawArtifactLineCount": 2|} rendered;
  assert_contains "incomplete line mappings record mapping count"
    {|"sourceRawTextCandidateLineMappingCount": 1|} rendered;
  assert_contains "incomplete line mappings fail coverage"
    {|"sourceRawTextCandidateLineMappingsCoverArtifact": false|} rendered;
  assert_contains "incomplete line mappings report missing kind field"
    {|"field": "kind"|} rendered;
  assert_contains "incomplete line mappings mark fields incomplete"
    {|"sourceRawTextCandidateLineMappingFieldsComplete": false|} rendered

let test_midnight_direct_raw_artifact_rejects_malformed_instruction_mappings _ =
  let text =
    String.concat "\n"
      [
        "h1";
        "h2";
        "h3";
        "h4";
        "source";
        "contract";
        "circuit";
        "instruction";
        "close";
      ]
    ^ "\n"
  in
  let digest = Digest.string text |> Digest.to_hex in
  let mapping line kind = `Assoc [ ("line", `Int line); ("kind", `String kind) ] in
  let validation =
    Cabol_midnight.Direct_zkir_raw_artifact.raw_artifact_validation_json
      ~boundary_metadata_present:true ~raw_text_candidate_ready:true
      ~candidate_digest:(Some digest) ~artifact_digest:(Some digest) ~text
      ~candidate_map_present:true
      ~candidate_line_mappings:
        [
          mapping 1 "header";
          mapping 2 "header";
          mapping 3 "header";
          mapping 4 "header";
          mapping 5 "source-raw-encoder";
          mapping 6 "contract";
          mapping 7 "circuit";
          mapping 8 "instruction";
          mapping 9 "circuit-close";
        ]
  in
  let rendered = Cabol_midnight.Midnight_ir.pp_json validation in
  assert_contains "malformed instruction mappings block readiness"
    {|"readyForDirectRawArtifact": false|} rendered;
  assert_contains "malformed instruction mappings still cover lines"
    {|"sourceRawTextCandidateLineMappingsCoverArtifact": true|} rendered;
  assert_contains "malformed instruction mappings keep row fields complete"
    {|"sourceRawTextCandidateLineMappingFieldsComplete": true|} rendered;
  assert_contains "malformed instruction mappings keep row kinds complete"
    {|"sourceRawTextCandidateLineMappingKindsComplete": true|} rendered;
  assert_contains "malformed instruction mappings fail instruction validation"
    {|"sourceRawTextCandidateInstructionMappingsComplete": false|} rendered;
  assert_contains "malformed instruction mappings report missing sequence"
    {|"field": "sequence"|} rendered;
  assert_contains "malformed instruction mappings report missing payload"
    {|"field": "payloadSummary"|} rendered

let test_midnight_direct_raw_artifact_requires_boundary_metadata _ =
  let text =
    String.concat "\n"
      [
        "h1";
        "h2";
        "h3";
        "h4";
        "source";
        "contract";
        "circuit";
        "instruction";
        "close";
      ]
    ^ "\n"
  in
  let digest = Digest.string text |> Digest.to_hex in
  let mapping line kind = `Assoc [ ("line", `Int line); ("kind", `String kind) ] in
  let encoder_payload =
    `Assoc
      [
        ("opcode", `String "encode.return");
        ("inputs", `List [ `String "wire-0001" ]);
        ("outputs", `List [ `String "wire-0002" ]);
      ]
  in
  let payload_digest = encoder_payload_digest encoder_payload in
  let instruction_mapping =
    `Assoc
      [
        ("line", `Int 8);
        ("kind", `String "instruction");
        ("sequence", `Int 1);
        ("sourcePreviewLine", `Int 12);
        ("instructionId", `String "instr-0001");
        ("wireOpcode", `String "wire.return");
        ("previewOpcode", `String "return");
        ("encoderOpcode", `String "encode.return");
        ("inputWireIds", `List [ `String "wire-0001" ]);
        ("outputWireIds", `List [ `String "wire-0002" ]);
        ( "sourceInstructionRef",
          `Assoc
            [
              ( "sourceArtifact",
                `String "contract.direct-zkir-wire-program.json" );
              ("sourceInstructionId", `String "instr-0001");
              ("sourceInstructionDigest", `String "source-digest");
              ("sourceInstructionDigestAlgorithm", `String "md5");
              ("draftOpcode", `String "draft.return-expression");
              ("wireOpcode", `String "wire.return");
            ] );
        ("payloadSummary", `String "return wire-0002");
        ("encoderPayloadDigest", `String payload_digest);
        ("encoderPayloadDigestAlgorithm", `String "md5");
        ("encoderPayload", encoder_payload);
      ]
  in
  let candidate_line_mappings =
    [
      mapping 1 "header";
      mapping 2 "header";
      mapping 3 "header";
      mapping 4 "header";
      mapping 5 "source-raw-encoder";
      mapping 6 "contract";
      mapping 7 "circuit";
      instruction_mapping;
      mapping 9 "circuit-close";
    ]
  in
  let validation boundary_metadata_present =
    Cabol_midnight.Direct_zkir_raw_artifact.raw_artifact_validation_json
      ~boundary_metadata_present ~raw_text_candidate_ready:true
      ~candidate_digest:(Some digest) ~artifact_digest:(Some digest) ~text
      ~candidate_map_present:true ~candidate_line_mappings
    |> Cabol_midnight.Midnight_ir.pp_json
  in
  let ready = validation true in
  assert_contains "complete mappings are ready with boundary metadata"
    {|"readyForDirectRawArtifact": true|} ready;
  assert_contains "complete mappings record boundary metadata"
    {|"directRawArtifactBoundaryMetadataPresent": true|} ready;
  assert_contains "complete mappings record complete source instruction refs"
    {|"sourceRawTextCandidateSourceInstructionRefsComplete": true|} ready;
  let missing_boundary = validation false in
  assert_contains "missing boundary metadata blocks raw artifact readiness"
    {|"readyForDirectRawArtifact": false|} missing_boundary;
  assert_contains "missing boundary metadata is reported"
    {|"directRawArtifactBoundaryMetadataPresent": false|} missing_boundary

let test_midnight_direct_raw_artifact_rejects_source_ref_wire_mismatch _ =
  let text =
    String.concat "\n"
      [
        "h1";
        "h2";
        "h3";
        "h4";
        "source";
        "contract";
        "circuit";
        "instruction";
        "close";
      ]
    ^ "\n"
  in
  let digest = Digest.string text |> Digest.to_hex in
  let mapping line kind = `Assoc [ ("line", `Int line); ("kind", `String kind) ] in
  let source_artifact = "contract.direct-zkir-wire-program.json" in
  let encoder_payload =
    `Assoc
      [
        ("opcode", `String "encode.return");
        ("inputs", `List [ `String "wire-0001" ]);
        ("outputs", `List [ `String "wire-0002" ]);
      ]
  in
  let payload_digest = encoder_payload_digest encoder_payload in
  let instruction_mapping =
    `Assoc
      [
        ("line", `Int 8);
        ("kind", `String "instruction");
        ("sequence", `Int 1);
        ("sourcePreviewLine", `Int 12);
        ("instructionId", `String "instr-0001");
        ("wireOpcode", `String "wire.return");
        ("previewOpcode", `String "return");
        ("encoderOpcode", `String "encode.return");
        ("inputWireIds", `List [ `String "wire-0001" ]);
        ("outputWireIds", `List [ `String "wire-0002" ]);
        ( "sourceInstructionRef",
          `Assoc
            [
              ("sourceArtifact", `String source_artifact);
              ("sourceInstructionId", `String "instr-0001");
              ("sourceInstructionDigest", `String "candidate-digest");
              ("sourceInstructionDigestAlgorithm", `String "md5");
            ] );
        ("payloadSummary", `String "return wire-0002");
        ("encoderPayloadDigest", `String payload_digest);
        ("encoderPayloadDigestAlgorithm", `String "md5");
        ("encoderPayload", encoder_payload);
      ]
  in
  let candidate_line_mappings =
    [
      mapping 1 "header";
      mapping 2 "header";
      mapping 3 "header";
      mapping 4 "header";
      mapping 5 "source-raw-encoder";
      mapping 6 "contract";
      mapping 7 "circuit";
      instruction_mapping;
      mapping 9 "circuit-close";
    ]
  in
  let module Raw_artifact = Cabol_midnight.Direct_zkir_raw_artifact in
  let validation =
    Raw_artifact.raw_artifact_validation_json_with_handoff_refs
      ~require_wire_program_source_instruction_refs:true
      ~wire_program_source_instruction_refs:
        [ (source_artifact, "instr-0001", "wire-digest", "md5") ]
      ~require_raw_encoder_payload_digests:true
      ~raw_encoder_payload_digests:[ (payload_digest, "md5") ]
      ~boundary_metadata_present:true ~raw_text_candidate_ready:true
      ~candidate_digest:(Some digest) ~artifact_digest:(Some digest) ~text
      ~candidate_map_present:true ~candidate_line_mappings
    |> Cabol_midnight.Midnight_ir.pp_json
  in
  assert_contains "stale source refs block raw artifact readiness"
    {|"readyForDirectRawArtifact": false|} validation;
  assert_contains "stale source refs keep candidate refs complete"
    {|"sourceRawTextCandidateSourceInstructionRefsComplete": true|}
    validation;
  assert_contains "stale source refs keep wire refs complete"
    {|"wireProgramSourceInstructionRefsComplete": true|} validation;
  assert_contains "stale source refs count candidate refs"
    {|"sourceRawTextCandidateSourceInstructionRefCount": 1|}
    validation;
  assert_contains "stale source refs count wire refs"
    {|"wireProgramSourceInstructionRefCount": 1|} validation;
  assert_contains "stale source refs report wire mismatch"
    {|"sourceRawTextCandidateSourceInstructionRefsMatchWireProgram": false|}
    validation

let test_midnight_direct_raw_artifact_rejects_payload_digest_mismatch _ =
  let text =
    String.concat "\n"
      [
        "h1";
        "h2";
        "h3";
        "h4";
        "source";
        "contract";
        "circuit";
        "instruction";
        "close";
      ]
    ^ "\n"
  in
  let digest = Digest.string text |> Digest.to_hex in
  let mapping line kind = `Assoc [ ("line", `Int line); ("kind", `String kind) ] in
  let source_artifact = "contract.direct-zkir-wire-program.json" in
  let source_ref = (source_artifact, "instr-0001", "source-digest", "md5") in
  let encoder_payload =
    `Assoc
      [
        ("opcode", `String "encode.return");
        ("inputs", `List [ `String "wire-0001" ]);
        ("outputs", `List [ `String "wire-0002" ]);
      ]
  in
  let payload_digest = encoder_payload_digest encoder_payload in
  let instruction_mapping =
    `Assoc
      [
        ("line", `Int 8);
        ("kind", `String "instruction");
        ("sequence", `Int 1);
        ("sourcePreviewLine", `Int 12);
        ("instructionId", `String "instr-0001");
        ("wireOpcode", `String "wire.return");
        ("previewOpcode", `String "return");
        ("encoderOpcode", `String "encode.return");
        ("inputWireIds", `List [ `String "wire-0001" ]);
        ("outputWireIds", `List [ `String "wire-0002" ]);
        ( "sourceInstructionRef",
          `Assoc
            [
              ("sourceArtifact", `String source_artifact);
              ("sourceInstructionId", `String "instr-0001");
              ("sourceInstructionDigest", `String "source-digest");
              ("sourceInstructionDigestAlgorithm", `String "md5");
            ] );
        ("payloadSummary", `String "return wire-0002");
        ("encoderPayloadDigest", `String payload_digest);
        ("encoderPayloadDigestAlgorithm", `String "md5");
        ("encoderPayload", encoder_payload);
      ]
  in
  let candidate_line_mappings =
    [
      mapping 1 "header";
      mapping 2 "header";
      mapping 3 "header";
      mapping 4 "header";
      mapping 5 "source-raw-encoder";
      mapping 6 "contract";
      mapping 7 "circuit";
      instruction_mapping;
      mapping 9 "circuit-close";
    ]
  in
  let module Raw_artifact = Cabol_midnight.Direct_zkir_raw_artifact in
  let validation =
    Raw_artifact.raw_artifact_validation_json_with_handoff_refs
      ~require_wire_program_source_instruction_refs:true
      ~wire_program_source_instruction_refs:[ source_ref ]
      ~require_raw_encoder_payload_digests:true
      ~raw_encoder_payload_digests:[ ("raw-encoder-payload-digest", "md5") ]
      ~boundary_metadata_present:true ~raw_text_candidate_ready:true
      ~candidate_digest:(Some digest) ~artifact_digest:(Some digest) ~text
      ~candidate_map_present:true ~candidate_line_mappings
    |> Cabol_midnight.Midnight_ir.pp_json
  in
  assert_contains "stale payload digests block raw artifact readiness"
    {|"readyForDirectRawArtifact": false|} validation;
  assert_contains "stale payload digests keep candidate payloads complete"
    {|"directRawArtifactPayloadDigestsComplete": true|} validation;
  assert_contains "stale payload digests keep raw encoder payloads complete"
    {|"rawEncoderPayloadDigestsComplete": true|} validation;
  assert_contains "stale payload digests keep source refs matched"
    {|"sourceRawTextCandidateSourceInstructionRefsMatchWireProgram": true|}
    validation;
  assert_contains "stale payload digests count candidate payloads"
    {|"directRawArtifactPayloadDigestCount": 1|} validation;
  assert_contains "stale payload digests count raw encoder payloads"
    {|"rawEncoderPayloadDigestCount": 1|} validation;
  assert_contains "stale payload digests report raw encoder mismatch"
    {|"sourceRawTextCandidatePayloadDigestsMatchRawEncoder": false|}
    validation

let test_midnight_direct_raw_artifact_rejects_payload_body_mismatch _ =
  let text =
    String.concat "\n"
      [
        "h1";
        "h2";
        "h3";
        "h4";
        "source";
        "contract";
        "circuit";
        "instruction";
        "close";
      ]
    ^ "\n"
  in
  let digest = Digest.string text |> Digest.to_hex in
  let mapping line kind = `Assoc [ ("line", `Int line); ("kind", `String kind) ] in
  let source_artifact = "contract.direct-zkir-wire-program.json" in
  let source_ref = (source_artifact, "instr-0001", "source-digest", "md5") in
  let expected_payload =
    `Assoc
      [
        ("opcode", `String "encode.return");
        ("inputs", `List [ `String "wire-0001" ]);
        ("outputs", `List [ `String "wire-0002" ]);
      ]
  in
  let stale_payload =
    `Assoc
      [
        ("opcode", `String "encode.return");
        ("inputs", `List [ `String "wire-stale" ]);
        ("outputs", `List [ `String "wire-0002" ]);
      ]
  in
  let payload_digest = encoder_payload_digest expected_payload in
  let instruction_mapping =
    `Assoc
      [
        ("line", `Int 8);
        ("kind", `String "instruction");
        ("sequence", `Int 1);
        ("sourcePreviewLine", `Int 12);
        ("instructionId", `String "instr-0001");
        ("wireOpcode", `String "wire.return");
        ("previewOpcode", `String "return");
        ("encoderOpcode", `String "encode.return");
        ("inputWireIds", `List [ `String "wire-0001" ]);
        ("outputWireIds", `List [ `String "wire-0002" ]);
        ( "sourceInstructionRef",
          `Assoc
            [
              ("sourceArtifact", `String source_artifact);
              ("sourceInstructionId", `String "instr-0001");
              ("sourceInstructionDigest", `String "source-digest");
              ("sourceInstructionDigestAlgorithm", `String "md5");
            ] );
        ("payloadSummary", `String "return wire-0002");
        ("encoderPayloadDigest", `String payload_digest);
        ("encoderPayloadDigestAlgorithm", `String "md5");
        ("encoderPayload", stale_payload);
      ]
  in
  let candidate_line_mappings =
    [
      mapping 1 "header";
      mapping 2 "header";
      mapping 3 "header";
      mapping 4 "header";
      mapping 5 "source-raw-encoder";
      mapping 6 "contract";
      mapping 7 "circuit";
      instruction_mapping;
      mapping 9 "circuit-close";
    ]
  in
  let module Raw_artifact = Cabol_midnight.Direct_zkir_raw_artifact in
  let validation =
    Raw_artifact.raw_artifact_validation_json_with_handoff_refs
      ~require_wire_program_source_instruction_refs:true
      ~wire_program_source_instruction_refs:[ source_ref ]
      ~require_raw_encoder_payload_digests:true
      ~raw_encoder_payload_digests:[ (payload_digest, "md5") ]
      ~boundary_metadata_present:true ~raw_text_candidate_ready:true
      ~candidate_digest:(Some digest) ~artifact_digest:(Some digest) ~text
      ~candidate_map_present:true ~candidate_line_mappings
    |> Cabol_midnight.Midnight_ir.pp_json
  in
  assert_contains "stale payload body blocks raw artifact readiness"
    {|"readyForDirectRawArtifact": false|} validation;
  assert_contains "stale payload body keeps payload digests complete"
    {|"directRawArtifactPayloadDigestsComplete": true|} validation;
  assert_contains "stale payload body still matches raw encoder digest sequence"
    {|"sourceRawTextCandidatePayloadDigestsMatchRawEncoder": true|}
    validation;
  assert_contains "stale payload body reports payload mismatch"
    {|"directRawArtifactPayloadDigestsMatchPayloads": false|} validation;
  assert_contains "stale payload body counts no payload body matches"
    {|"directRawArtifactPayloadDigestPayloadMatchCount": 0|} validation;
  assert_contains "stale payload body keeps source refs matched"
    {|"sourceRawTextCandidateSourceInstructionRefsMatchWireProgram": true|}
    validation

let test_midnight_direct_comparison_requires_proof_keys_for_reference _ =
  let root = make_temp_dir "cabol_midnight_proof_reference" in
  Unix.mkdir (Filename.concat root "zkir") 0o755;
  Unix.mkdir (Filename.concat root "keys") 0o755;
  write_text_file (Filename.concat root "zkir/commit.zkir") "fake-zkir\n";
  write_text_file (Filename.concat root "zkir/commit.bzkir") "fake-bzkir\n";
  let missing_keys =
    Cabol_midnight.Direct_zkir_comparison.proof_reference_json
      ~output_dir:root "commit"
    |> Cabol_midnight.Midnight_ir.pp_json
  in
  assert_contains "proof reference records proof kind"
    {|"referenceKind": "proof-zkir"|} missing_keys;
  assert_contains "proof reference requires proof artifacts"
    {|"requiredForProof": true|} missing_keys;
  assert_contains "proof reference with missing keys is unavailable"
    {|"available": false|} missing_keys;
  assert_contains "proof reference records missing prover key"
    {|"path": "keys/commit.prover"|} missing_keys;
  assert_contains "proof reference records missing verifier key"
    {|"path": "keys/commit.verifier"|} missing_keys;
  write_text_file (Filename.concat root "keys/commit.prover") "fake-key\n";
  write_text_file (Filename.concat root "keys/commit.verifier") "fake-key\n";
  let with_keys =
    Cabol_midnight.Direct_zkir_comparison.proof_reference_json
      ~output_dir:root "commit"
    |> Cabol_midnight.Midnight_ir.pp_json
  in
  assert_contains "proof reference with zkir and keys is available"
    {|"available": true|} with_keys;
  assert_contains_content_digest "proof reference records zkir digest"
    "fake-zkir\n" with_keys;
  assert_contains_content_digest "proof reference records prover digest"
    "fake-key\n" with_keys

let test_midnight_direct_comparison_compares_direct_artifact_to_text_zkir _ =
  let program = parse_pure_hash_commitment () in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let root = make_temp_dir "cabol_midnight_direct_byte_comparison" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:out_dir program
  |> ignore;
  let direct_artifact_path =
    Filename.concat out_dir "direct-zkir/raw-artifact/commit.zkir.experimental"
  in
  let direct_artifact_text = read_file direct_artifact_path in
  Unix.mkdir (Filename.concat out_dir "zkir") 0o755;
  Unix.mkdir (Filename.concat out_dir "keys") 0o755;
  write_text_file (Filename.concat out_dir "zkir/commit.zkir")
    direct_artifact_text;
  write_text_file (Filename.concat out_dir "zkir/commit.bzkir")
    "fake-binary-zkir\n";
  write_text_file (Filename.concat out_dir "keys/commit.prover")
    "fake-prover-key\n";
  write_text_file (Filename.concat out_dir "keys/commit.verifier")
    "fake-verifier-key\n";
  let comparison =
    Cabol_midnight.Direct_zkir_comparison.render ~output_dir:out_dir
      ~toolchain_manifest:(`Assoc [ ("status", `String "test-reference") ])
      ~proof_circuits:[ "commit" ] ir
  in
  assert_contains "comparison reaches proof byte comparison state"
    {|"status": "ready-for-byte-comparison"|} comparison;
  assert_contains "comparison records per-circuit byte state"
    {|"comparisonState": "ready-for-byte-comparison"|} comparison;
  assert_contains "comparison records proof comparison kind"
    {|"comparisonKind": "proof-zkir-byte-reference"|} comparison;
  assert_contains "comparison records proof reference kind"
    {|"managedReferenceKind": "proof-zkir"|} comparison;
  assert_contains "comparison records proof requirement"
    {|"requiredForProof": true|} comparison;
  assert_contains "comparison records byte availability"
    {|"byteComparisonAvailable": true|} comparison;
  assert_contains "comparison does not call proof comparison runtime"
    {|"runtimeComparisonAvailable": false|} comparison;
  assert_contains "comparison records direct artifact kind"
    {|"directArtifactKind": "experimental-direct-raw-zkir"|} comparison;
  assert_contains "comparison records managed text digest"
    {|"managedTextZkirDigestForComparison": "|} comparison;
  assert_contains "comparison records direct artifact digest"
    {|"directRawArtifactDigestForComparison": "|} comparison;
  assert_contains "comparison reports matching text ZKIR digest"
    {|"directRawArtifactMatchesManagedTextZkir": true|} comparison;
  assert_contains "comparison records byte match result"
    {|"comparisonResult": "byte-match"|} comparison;
  assert_contains "comparison summary counts byte availability"
    {|"byteComparisonAvailableCount": 1|} comparison;
  assert_contains "comparison summary counts byte match"
    {|"byteComparisonMatchCount": 1|} comparison;
  assert_contains "comparison summary counts no byte mismatch"
    {|"byteComparisonMismatchCount": 0|} comparison;
  assert_contains_content_digest
    "comparison pins direct artifact and managed zkir digest"
    direct_artifact_text comparison;
  write_text_file (Filename.concat out_dir "zkir/commit.zkir")
    "different-managed-zkir\n";
  let mismatch =
    Cabol_midnight.Direct_zkir_comparison.render ~output_dir:out_dir
      ~toolchain_manifest:(`Assoc [ ("status", `String "test-reference") ])
      ~proof_circuits:[ "commit" ] ir
  in
  assert_contains "mismatch comparison remains byte-comparison ready"
    {|"comparisonState": "ready-for-byte-comparison"|} mismatch;
  assert_contains "mismatch comparison records byte availability"
    {|"byteComparisonAvailable": true|} mismatch;
  assert_contains "mismatch comparison reports non-matching digest"
    {|"directRawArtifactMatchesManagedTextZkir": false|} mismatch;
  assert_contains "mismatch comparison records byte mismatch result"
    {|"comparisonResult": "byte-mismatch"|} mismatch;
  assert_contains "mismatch comparison summary counts no byte match"
    {|"byteComparisonMatchCount": 0|} mismatch;
  assert_contains "mismatch comparison summary counts byte mismatch"
    {|"byteComparisonMismatchCount": 1|} mismatch

let test_midnight_direct_comparison_compares_bulletin_proof_artifacts _ =
  let program = parse_bulletin_board () in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let root = make_temp_dir "cabol_midnight_bulletin_byte_comparison" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:out_dir program
  |> ignore;
  let direct_artifact circuit =
    read_file
      (Filename.concat out_dir
         (Printf.sprintf "direct-zkir/raw-artifact/%s.zkir.experimental"
            circuit))
  in
  let post_artifact = direct_artifact "post_message" in
  let clear_artifact = direct_artifact "clear_message" in
  Unix.mkdir (Filename.concat out_dir "zkir") 0o755;
  Unix.mkdir (Filename.concat out_dir "keys") 0o755;
  List.iter
    (fun (circuit, text) ->
      write_text_file
        (Filename.concat out_dir (Printf.sprintf "zkir/%s.zkir" circuit))
        text;
      write_text_file
        (Filename.concat out_dir (Printf.sprintf "zkir/%s.bzkir" circuit))
        "fake-binary-zkir\n";
      write_text_file
        (Filename.concat out_dir (Printf.sprintf "keys/%s.prover" circuit))
        "fake-prover-key\n";
      write_text_file
        (Filename.concat out_dir (Printf.sprintf "keys/%s.verifier" circuit))
        "fake-verifier-key\n")
    [ ("post_message", post_artifact); ("clear_message", clear_artifact) ];
  let comparison =
    Cabol_midnight.Direct_zkir_comparison.render ~output_dir:out_dir
      ~toolchain_manifest:(`Assoc [ ("status", `String "test-reference") ])
      ~proof_circuits:[ "post_message"; "clear_message" ]
      ir
  in
  assert_contains "bulletin comparison reaches proof byte comparison state"
    {|"status": "ready-for-byte-comparison"|} comparison;
  assert_contains "bulletin comparison records both eligible proof circuits"
    {|"eligibleCircuits": [ "post_message", "clear_message" ]|} comparison;
  assert_contains "bulletin comparison records byte availability"
    {|"byteComparisonAvailable": true|} comparison;
  assert_contains "bulletin comparison records proof reference kind"
    {|"managedReferenceKind": "proof-zkir"|} comparison;
  assert_contains "bulletin comparison records proof requirement"
    {|"requiredForProof": true|} comparison;
  assert_contains "bulletin comparison reports byte matches"
    {|"comparisonResult": "byte-match"|} comparison;
  assert_contains "bulletin comparison counts both byte matches"
    {|"byteComparisonMatchCount": 2|} comparison;
  assert_contains "bulletin comparison counts no byte mismatches"
    {|"byteComparisonMismatchCount": 0|} comparison;
  assert_contains "bulletin comparison keeps witness callback boundary"
    {|"rawArtifactWitnessCallbackCount": 2|} comparison;
  assert_contains "bulletin comparison keeps ledger write boundary"
    {|"rawArtifactLedgerWriteBoundaryCount": 6|} comparison;
  assert_contains_content_digest
    "bulletin comparison pins post direct artifact digest"
    post_artifact comparison;
  assert_contains_content_digest
    "bulletin comparison pins clear direct artifact digest"
    clear_artifact comparison;
  write_text_file (Filename.concat out_dir "zkir/clear_message.zkir")
    "different-managed-clear-zkir\n";
  let mixed =
    Cabol_midnight.Direct_zkir_comparison.render ~output_dir:out_dir
      ~toolchain_manifest:(`Assoc [ ("status", `String "test-reference") ])
      ~proof_circuits:[ "post_message"; "clear_message" ]
      ir
  in
  assert_contains "mixed bulletin comparison stays byte-comparison ready"
    {|"status": "ready-for-byte-comparison"|} mixed;
  assert_contains "mixed bulletin comparison keeps byte comparison available"
    {|"byteComparisonAvailable": true|} mixed;
  assert_contains "mixed bulletin comparison records a byte match"
    {|"byteComparisonMatchCount": 1|} mixed;
  assert_contains "mixed bulletin comparison records a byte mismatch"
    {|"byteComparisonMismatchCount": 1|} mixed;
  assert_contains "mixed bulletin comparison reports mismatch result"
    {|"comparisonResult": "byte-mismatch"|} mixed

let assert_midnight_golden_matches name source_file =
  let dir = midnight_golden_dir name in
  let program = parse_midnight_golden name source_file in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let actual_ir =
    Cabol_midnight.Midnight_ir.pp_json
      (Cabol_midnight.Midnight_ir.to_yojson ir)
  in
  let actual_compact = Cabol_midnight.Compact_gen.render ir in
  assert_equal
    (read_file
       (project_file (Filename.concat dir "contract.midnight-ir.json.golden")))
    actual_ir;
  assert_equal
    (read_file (project_file (Filename.concat dir "contract.compact.golden")))
    actual_compact

let test_midnight_bulletin_board_matches_golden _ =
  assert_midnight_golden_matches "privacy_bulletin_board"
    "privacy_bulletin_board.cabol"

let test_midnight_pure_hash_commitment_matches_golden _ =
  assert_midnight_golden_matches "pure_hash_commitment"
    "pure_hash_commitment.cabol"

let test_midnight_configured_compact_toolchain_success_manifest _ =
  let program = parse_bulletin_board () in
  let root = make_temp_dir "cabol_midnight_toolchain_test" in
  let tool = Filename.concat root "fake-compact" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" = "compile" ] && [ "$2" = "--version" ]; then
  printf '0.31.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--language-version" ]; then
  printf '0.23.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--ledger-version" ]; then
  printf 'ledger-8.0.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--runtime-version" ]; then
  printf '0.15.0\n'
  exit 0
fi
if [ "$1" != "compile" ]; then
  exit 17
fi
out="$3"
mkdir -p "$out/compiler" "$out/contract" "$out/keys" "$out/zkir"
cat > "$out/compiler/contract-info.json" <<'JSON'
{
  "circuits": ["post_message", "clear_message"],
  "witnesses": ["get_local_witness"],
  "ledger": ["board_status", "current_message", "author_public_key"]
}
JSON
printf 'export {}\n' > "$out/contract/index.js"
printf 'export {}\n' > "$out/contract/index.d.ts"
printf '{}\n' > "$out/contract/index.js.map"
printf 'fake-zkir\n' > "$out/zkir/post_message.zkir"
printf 'fake-zkir\n' > "$out/zkir/post_message.bzkir"
printf 'fake-zkir\n' > "$out/zkir/clear_message.zkir"
printf 'fake-zkir\n' > "$out/zkir/clear_message.bzkir"
printf 'fake-key\n' > "$out/keys/post_message.prover"
printf 'fake-key\n' > "$out/keys/post_message.verifier"
printf 'fake-key\n' > "$out/keys/clear_message.prover"
printf 'fake-key\n' > "$out/keys/clear_message.verifier"
exit 0
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compact_tool:tool ~output_dir:out_dir program
  in
  assert_bool "configured Compact toolchain should not have errors"
    (not (Cabol_midnight.Backend.has_errors result));
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-COMPACT" result.diagnostics;
  assert_bool "fake ZKIR artifact exists"
    (Sys.file_exists (Filename.concat out_dir "zkir/post_message.bzkir"));
  assert_bool "fake prover key artifact exists"
    (Sys.file_exists (Filename.concat out_dir "keys/post_message.prover"));
  assert_bool "fake verifier key artifact exists"
    (Sys.file_exists (Filename.concat out_dir "keys/clear_message.verifier"));
  let manifest = read_file (Filename.concat out_dir "contract.midnight-artifacts.json") in
  assert_contains "manifest records configured success" {|"status": "success"|}
    manifest;
  assert_contains "manifest records backend mode"
    {|"mode": "compact-managed-zkir"|} manifest;
  assert_contains "manifest records proof artifacts are required"
    {|"proofArtifactsRequired": true|} manifest;
  assert_contains "manifest records proof circuits"
    {|"proofCircuits": [ "post_message", "clear_message" ]|} manifest;
  assert_contains "manifest records compact source path"
    {|"compactSource": {|} manifest;
  assert_contains "manifest records compact source file"
    {|"sourcePath": "contract.compact"|} manifest;
  assert_contains "manifest records compact language pragma"
    {|"languagePragma": "pragma language_version >= 0.23;"|} manifest;
  assert_contains "manifest records compact language requirement"
    {|"languageVersionRequirement": "0.23.0"|} manifest;
  assert_contains "manifest records proof artifact status"
    {|"proofArtifactStatus": [|} manifest;
  assert_contains "manifest records post message proof status"
    {|"circuit": "post_message"|} manifest;
  assert_contains "manifest records text zkir status path"
    {|"path": "zkir/post_message.zkir"|} manifest;
  assert_contains "manifest records binary zkir status path"
    {|"path": "zkir/post_message.bzkir"|} manifest;
  assert_contains "manifest records prover key status path"
    {|"path": "keys/post_message.prover"|} manifest;
  assert_contains "manifest records verifier key status path"
    {|"path": "keys/post_message.verifier"|} manifest;
  assert_contains "manifest records zkir byte length"
    {|"byteLength": 10|} manifest;
  assert_contains "manifest records key byte length" {|"byteLength": 9|}
    manifest;
  assert_contains "manifest records non-empty proof artifacts"
    {|"nonEmpty": true|} manifest;
  assert_contains "manifest records artifact digest algorithm"
    {|"digestAlgorithm": "md5"|} manifest;
  assert_contains_content_digest "manifest records zkir content digest"
    "fake-zkir\n" manifest;
  assert_contains_content_digest "manifest records key content digest" "fake-key\n"
    manifest;
  assert_contains "manifest records compact tool" {|"tool": "compact"|} manifest;
  assert_contains "manifest records version probes"
    {|"versionProbes": {|} manifest;
  assert_contains "manifest records compiler version probe"
    {|"compilerVersion": {|} manifest;
  assert_contains "manifest records compiler version value"
    {|"value": "0.31.0"|} manifest;
  assert_contains "manifest records language version probe"
    {|"languageVersion": {|} manifest;
  assert_contains "manifest records language version value"
    {|"value": "0.23.0"|} manifest;
  assert_contains "manifest records ledger version probe"
    {|"ledgerVersion": {|} manifest;
  assert_contains "manifest records ledger version value"
    {|"value": "ledger-8.0.0"|} manifest;
  assert_contains "manifest records runtime version probe"
    {|"runtimeVersion": {|} manifest;
  assert_contains "manifest records runtime version value"
    {|"value": "0.15.0"|} manifest;
  assert_contains "manifest records zkir directory" {|"zkirDirectory": "zkir/"|}
    manifest;
  assert_contains "manifest records zero exit code" {|"exitCode": 0|} manifest;
  assert_contains "manifest records configured command" tool manifest;
  assert_contains "manifest records generated zkir file"
    {|"zkir/post_message.bzkir"|} manifest;
  assert_contains "manifest records generated text zkir file"
    {|"zkir/post_message.zkir"|} manifest;
  assert_contains "manifest records generated second zkir file"
    {|"zkir/clear_message.bzkir"|} manifest;
  assert_contains "manifest records generated contract declaration file"
    {|"contract/index.d.ts"|} manifest;
  assert_contains "manifest records generated contract source map"
    {|"contract/index.js.map"|} manifest;
  assert_contains "manifest records generated prover key"
    {|"keys/post_message.prover"|} manifest;
  assert_contains "manifest records generated verifier key"
    {|"keys/clear_message.verifier"|} manifest;
  let proof_index =
    read_file (Filename.concat out_dir "contract.proof-artifacts.json")
  in
  assert_contains "proof index records configured success"
    {|"status": "success"|} proof_index;
  assert_contains "proof index records compact source contract"
    {|"compactSource": {|} proof_index;
  assert_contains "proof index records compact language requirement"
    {|"languageVersionRequirement": "0.23.0"|} proof_index;
  assert_contains "proof index records compiler version"
    {|"value": "0.31.0"|} proof_index;
  assert_contains "proof index records language version"
    {|"value": "0.23.0"|} proof_index;
  assert_contains "proof index records ledger version"
    {|"value": "ledger-8.0.0"|} proof_index;
  assert_contains "proof index records runtime version"
    {|"value": "0.15.0"|} proof_index;
  assert_contains "proof index records proof status"
    {|"proofArtifactStatus": [|} proof_index;
  assert_contains "proof index records text zkir path"
    {|"path": "zkir/post_message.zkir"|} proof_index;
  assert_contains "proof index records zkir byte length"
    {|"byteLength": 10|} proof_index;
  assert_contains "proof index records key byte length"
    {|"byteLength": 9|} proof_index;
  assert_contains "proof index records non-empty artifacts"
    {|"nonEmpty": true|} proof_index;
  assert_contains "proof index records artifact digest algorithm"
    {|"digestAlgorithm": "md5"|} proof_index;
  assert_contains_content_digest "proof index records zkir content digest"
    "fake-zkir\n" proof_index;
  assert_contains_content_digest "proof index records key content digest"
    "fake-key\n" proof_index

let test_midnight_pure_compact_toolchain_success_without_proof_artifacts _ =
  let program = parse_pure_hash_commitment () in
  let root = make_temp_dir "cabol_midnight_toolchain_pure" in
  let tool = Filename.concat root "fake-compact" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" = "compile" ] && [ "$2" = "--version" ]; then
  printf '0.31.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--language-version" ]; then
  printf '0.23.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--ledger-version" ]; then
  printf 'ledger-8.0.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--runtime-version" ]; then
  printf '0.15.0\n'
  exit 0
fi
if [ "$1" != "compile" ]; then
  exit 17
fi
out="$3"
mkdir -p "$out/compiler" "$out/contract"
cat > "$out/compiler/contract-info.json" <<'JSON'
{
  "circuits": ["commit"],
  "witnesses": [],
  "ledger": []
}
JSON
printf 'export {}\n' > "$out/contract/index.js"
printf 'export {}\n' > "$out/contract/index.d.ts"
printf '{}\n' > "$out/contract/index.js.map"
exit 0
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compact_tool:tool ~output_dir:out_dir program
  in
  assert_bool "pure Compact toolchain success should not require proof artifacts"
    (not (Cabol_midnight.Backend.has_errors result));
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-COMPACT" result.diagnostics;
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records pure toolchain success"
    {|"status": "success"|} manifest;
  assert_contains "manifest records pure compiler version"
    {|"value": "0.31.0"|} manifest;
  assert_contains "manifest records pure language version"
    {|"value": "0.23.0"|} manifest;
  assert_contains "manifest records pure ledger version"
    {|"value": "ledger-8.0.0"|} manifest;
  assert_contains "manifest records pure runtime version"
    {|"value": "0.15.0"|} manifest;
  assert_contains "manifest records proof artifacts are not required"
    {|"proofArtifactsRequired": false|} manifest;
  assert_contains "manifest records no proof circuits"
    {|"proofCircuits": []|} manifest;
  assert_contains "manifest records no proof artifact statuses"
    {|"proofArtifactStatus": []|} manifest;
  assert_contains "manifest records pure entry ABI"
    {|"sourceName": "COMMIT"|} manifest;
  assert_contains "manifest records pure return type"
    {|"returnType": "Bytes<32>"|} manifest;
  assert_contains "manifest records pure return byte length"
    {|"returnExactByteLength": 32|} manifest;
  assert_contains "manifest records no witness callbacks"
    {|"witnessCallbacks": []|} manifest;
  assert_contains "manifest explains no proof artifacts required"
    "no ZKIR/key artifacts were required" manifest;
  assert_contains "manifest records generated compiler file"
    {|"compiler/contract-info.json"|} manifest;
  assert_contains "manifest records generated contract file"
    {|"contract/index.js"|} manifest;
  assert_contains "manifest records generated contract declaration"
    {|"contract/index.d.ts"|} manifest;
  assert_contains "manifest records generated contract source map"
    {|"contract/index.js.map"|} manifest;
  let proof_index =
    read_file (Filename.concat out_dir "contract.proof-artifacts.json")
  in
  assert_contains "pure proof index records no proof circuits"
    {|"proofCircuits": []|} proof_index;
  assert_contains "pure proof index records no proof statuses"
    {|"proofArtifactStatus": []|} proof_index;
  assert_contains "pure proof index records toolchain success"
    {|"status": "success"|} proof_index;
  let direct_comparison =
    read_file (Filename.concat out_dir "contract.direct-zkir-comparison.json")
  in
  assert_contains "pure direct comparison records toolchain success"
    {|"status": "success"|} direct_comparison;
  assert_contains "pure direct comparison is ready for runtime comparison"
    {|"comparisonState": "ready-for-runtime-comparison"|}
    direct_comparison;
  assert_contains "pure direct comparison records runtime reference"
    {|"path": "contract/index.js"|} direct_comparison;
  assert_contains "pure direct comparison records runtime reference kind"
    {|"referenceKind": "pure-runtime"|} direct_comparison;
  assert_contains "pure direct comparison records available runtime reference"
    {|"available": true|} direct_comparison;
  assert_contains "pure direct comparison does not require proof artifacts"
    {|"requiredForProof": false|} direct_comparison;
  assert_contains "pure direct comparison records runtime digest algorithm"
    {|"digestAlgorithm": "md5"|} direct_comparison;
  assert_contains_content_digest "pure direct comparison records runtime digest"
    "export {}\n" direct_comparison;
  assert_contains_content_digest "pure direct comparison records source map digest"
    "{}\n" direct_comparison

let test_midnight_compact_toolchain_rejects_stale_language_version _ =
  let program = parse_pure_hash_commitment () in
  let root = make_temp_dir "cabol_midnight_toolchain_stale_language" in
  let tool = Filename.concat root "fake-compact" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" = "compile" ] && [ "$2" = "--version" ]; then
  printf '0.30.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--language-version" ]; then
  printf '0.22.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--ledger-version" ]; then
  printf 'ledger-8.0.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--runtime-version" ]; then
  printf '0.15.0\n'
  exit 0
fi
if [ "$1" != "compile" ]; then
  exit 17
fi
out="$3"
mkdir -p "$out/compiler" "$out/contract"
printf 'main compile was invoked\n' > "$out/tool-main-invoked"
cat > "$out/compiler/contract-info.json" <<'JSON'
{
  "circuits": ["commit"],
  "witnesses": [],
  "ledger": []
}
JSON
printf 'export {}\n' > "$out/contract/index.js"
printf 'export {}\n' > "$out/contract/index.d.ts"
printf '{}\n' > "$out/contract/index.js.map"
exit 0
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compact_tool:tool ~output_dir:out_dir program
  in
  assert_bool "stale Compact language should fail the managed handoff"
    (Cabol_midnight.Backend.has_errors result);
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-FAILED" result.diagnostics;
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records stale language failure"
    {|"status": "failed"|} manifest;
  assert_contains "manifest records stale compiler version"
    {|"value": "0.30.0"|} manifest;
  assert_contains "manifest records stale language version"
    {|"value": "0.22.0"|} manifest;
  assert_contains "manifest explains stale language version"
    "language version 0.22.0 is lower than CABOL's generated Compact language requirement >= 0.23.0"
    manifest;
  assert_not_contains "preflight failure does not record managed contract artifact"
    {|"contract/index.js"|} manifest;
  assert_bool "preflight failure should not invoke compact compile"
    (not (Sys.file_exists (Filename.concat out_dir "tool-main-invoked")))

let test_midnight_compact_toolchain_failure_records_version_probes _ =
  let program = parse_pure_hash_commitment () in
  let root = make_temp_dir "cabol_midnight_toolchain_failed_compile" in
  let tool = Filename.concat root "fake-compact" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" = "compile" ] && [ "$2" = "--version" ]; then
  printf '0.31.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--language-version" ]; then
  printf '0.23.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--ledger-version" ]; then
  printf 'ledger-8.0.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--runtime-version" ]; then
  printf '0.15.0\n'
  exit 0
fi
if [ "$1" = "compile" ]; then
  exit 23
fi
exit 17
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compact_tool:tool ~output_dir:out_dir program
  in
  assert_bool "failed compact compile should be reported as an error"
    (Cabol_midnight.Backend.has_errors result);
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-FAILED" result.diagnostics;
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records compact compile failure"
    {|"message": "compact compile failed with exit code 23."|} manifest;
  assert_contains "manifest records failed compact exit code"
    {|"exitCode": 23|} manifest;
  assert_contains "failed manifest keeps version probes"
    {|"versionProbes": {|} manifest;
  assert_contains "failed manifest records compiler version"
    {|"value": "0.31.0"|} manifest;
  assert_contains "failed manifest records language version"
    {|"value": "0.23.0"|} manifest;
  assert_contains "failed manifest records ledger version"
    {|"value": "ledger-8.0.0"|} manifest;
  assert_contains "failed manifest records runtime version"
    {|"value": "0.15.0"|} manifest

let test_midnight_compactc_toolchain_records_version_probes _ =
  let program = parse_pure_hash_commitment () in
  let root = make_temp_dir "cabol_midnight_toolchain_compactc_versions" in
  let tool = Filename.concat root "fake-compactc" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" = "--version" ]; then
  printf '0.31.0\n'
  exit 0
fi
if [ "$1" = "--language-version" ]; then
  printf '0.23.0\n'
  exit 0
fi
if [ "$1" = "--ledger-version" ]; then
  printf 'ledger-8.0.0\n'
  exit 0
fi
if [ "$1" = "--runtime-version" ]; then
  printf '0.15.0\n'
  exit 0
fi
if [ "$#" -ne 2 ]; then
  exit 17
fi
out="$2"
mkdir -p "$out/compiler" "$out/contract"
cat > "$out/compiler/contract-info.json" <<'JSON'
{
  "circuits": ["commit"],
  "witnesses": [],
  "ledger": []
}
JSON
printf 'export {}\n' > "$out/contract/index.js"
printf 'export {}\n' > "$out/contract/index.d.ts"
printf '{}\n' > "$out/contract/index.js.map"
exit 0
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compactc_tool:tool ~output_dir:out_dir program
  in
  assert_bool "compactc-style toolchain success should pass"
    (not (Cabol_midnight.Backend.has_errors result));
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-COMPACTC" result.diagnostics;
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records compactc tool"
    {|"tool": "compactc"|} manifest;
  assert_contains "manifest records compactc compiler probe command"
    "--version" manifest;
  assert_contains "manifest records compactc language probe command"
    "--language-version" manifest;
  assert_contains "manifest records compactc ledger probe command"
    "--ledger-version" manifest;
  assert_contains "manifest records compactc runtime probe command"
    "--runtime-version" manifest;
  assert_contains "manifest records compactc compiler version"
    {|"value": "0.31.0"|} manifest;
  assert_contains "manifest records compactc language version"
    {|"value": "0.23.0"|} manifest;
  assert_contains "manifest records compactc ledger version"
    {|"value": "ledger-8.0.0"|} manifest;
  assert_contains "manifest records compactc runtime version"
    {|"value": "0.15.0"|} manifest

let test_midnight_compactc_toolchain_rejects_stale_language_version _ =
  let program = parse_pure_hash_commitment () in
  let root = make_temp_dir "cabol_midnight_toolchain_compactc_stale_language" in
  let tool = Filename.concat root "fake-compactc" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" = "--version" ]; then
  printf '0.30.0\n'
  exit 0
fi
if [ "$1" = "--language-version" ]; then
  printf '0.22.0\n'
  exit 0
fi
if [ "$1" = "--ledger-version" ]; then
  printf 'ledger-8.0.0\n'
  exit 0
fi
if [ "$1" = "--runtime-version" ]; then
  printf '0.15.0\n'
  exit 0
fi
if [ "$#" -ne 2 ]; then
  exit 17
fi
out="$2"
mkdir -p "$out/compiler" "$out/contract"
printf 'main compile was invoked\n' > "$out/tool-main-invoked"
cat > "$out/compiler/contract-info.json" <<'JSON'
{
  "circuits": ["commit"],
  "witnesses": [],
  "ledger": []
}
JSON
printf 'export {}\n' > "$out/contract/index.js"
printf 'export {}\n' > "$out/contract/index.d.ts"
printf '{}\n' > "$out/contract/index.js.map"
exit 0
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compactc_tool:tool ~output_dir:out_dir program
  in
  assert_bool "stale compactc language should fail before invocation"
    (Cabol_midnight.Backend.has_errors result);
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-FAILED" result.diagnostics;
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records compactc stale language failure"
    {|"status": "failed"|} manifest;
  assert_contains "manifest records compactc tool"
    {|"tool": "compactc"|} manifest;
  assert_contains "manifest records compactc stale compiler version"
    {|"value": "0.30.0"|} manifest;
  assert_contains "manifest records compactc stale language version"
    {|"value": "0.22.0"|} manifest;
  assert_contains "manifest explains compactc stale language version"
    "language version 0.22.0 is lower than CABOL's generated Compact language requirement >= 0.23.0"
    manifest;
  assert_not_contains
    "compactc preflight failure does not record managed contract artifact"
    {|"contract/index.js"|} manifest;
  assert_bool "compactc preflight failure should not invoke tool"
    (not (Sys.file_exists (Filename.concat out_dir "tool-main-invoked")))

let test_midnight_compactc_toolchain_failure_records_version_probes _ =
  let program = parse_pure_hash_commitment () in
  let root = make_temp_dir "cabol_midnight_toolchain_failed_compactc" in
  let tool = Filename.concat root "fake-compactc" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" = "--version" ]; then
  printf '0.31.0\n'
  exit 0
fi
if [ "$1" = "--language-version" ]; then
  printf '0.23.0\n'
  exit 0
fi
if [ "$1" = "--ledger-version" ]; then
  printf 'ledger-8.0.0\n'
  exit 0
fi
if [ "$1" = "--runtime-version" ]; then
  printf '0.15.0\n'
  exit 0
fi
if [ "$#" -eq 2 ]; then
  exit 24
fi
exit 17
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compactc_tool:tool ~output_dir:out_dir program
  in
  assert_bool "failed compactc should be reported as an error"
    (Cabol_midnight.Backend.has_errors result);
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-FAILED" result.diagnostics;
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records compactc failure"
    {|"message": "compactc failed with exit code 24."|} manifest;
  assert_contains "manifest records failed compactc exit code"
    {|"exitCode": 24|} manifest;
  assert_contains "failed compactc manifest keeps version probes"
    {|"versionProbes": {|} manifest;
  assert_contains "failed compactc manifest records compiler version"
    {|"value": "0.31.0"|} manifest;
  assert_contains "failed compactc manifest records language version"
    {|"value": "0.23.0"|} manifest;
  assert_contains "failed compactc manifest records ledger version"
    {|"value": "ledger-8.0.0"|} manifest;
  assert_contains "failed compactc manifest records runtime version"
    {|"value": "0.15.0"|} manifest

let test_midnight_pure_compact_toolchain_records_runtime_reference _ =
  let program = parse_pure_hash_commitment () in
  let root =
    make_temp_dir "cabol_midnight_toolchain_pure_runtime_reference"
  in
  let tool = Filename.concat root "fake-compact" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" = "compile" ] && [ "$2" = "--version" ]; then
  printf '0.31.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--language-version" ]; then
  printf '0.23.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--ledger-version" ]; then
  printf 'ledger-8.0.0\n'
  exit 0
fi
if [ "$1" = "compile" ] && [ "$2" = "--runtime-version" ]; then
  printf '0.15.0\n'
  exit 0
fi
if [ "$1" != "compile" ]; then
  exit 17
fi
out="$3"
mkdir -p "$out/compiler" "$out/contract"
cat > "$out/compiler/contract-info.json" <<'JSON'
{
  "circuits": ["commit"],
  "witnesses": [],
  "ledger": []
}
JSON
printf 'export {}\n' > "$out/contract/index.js"
printf 'export {}\n' > "$out/contract/index.d.ts"
printf '{}\n' > "$out/contract/index.js.map"
exit 0
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compact_tool:tool ~output_dir:out_dir program
  in
  assert_bool "pure Compact toolchain with runtime references should pass"
    (not (Cabol_midnight.Backend.has_errors result));
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest still records no proof circuits"
    {|"proofCircuits": []|} manifest;
  assert_contains "manifest records generated runtime file"
    {|"contract/index.js"|} manifest;
  assert_contains "manifest records ready direct comparison status"
    {|"directZkirComparisonStatus": {|} manifest;
  assert_contains "manifest direct comparison ready for runtime reference"
    {|"status": "ready-for-runtime-comparison"|} manifest;
  assert_contains "manifest direct comparison records runtime-ready result"
    {|"comparisonResult": "runtime-reference-ready"|} manifest;
  assert_contains "manifest direct comparison preserves ledger version"
    {|"value": "ledger-8.0.0"|} manifest;
  assert_contains "manifest direct comparison preserves runtime version"
    {|"value": "0.15.0"|} manifest;
  assert_contains "manifest direct comparison summarizes runtime availability"
    {|"runtimeComparisonAvailableCount": 1|} manifest;
  assert_contains "manifest direct comparison summarizes runtime ready result"
    {|"runtimeReferenceReadyCount": 1|} manifest;
  assert_contains "manifest direct comparison summarizes payload digest integrity"
    {|"directPayloadDigestIntegrityCount": 1|} manifest;
  assert_contains "manifest direct comparison records payload digest integrity"
    {|"directPayloadDigestIntegrity": true|} manifest;
  assert_contains "manifest direct comparison records payload object digest match"
    {|"directPayloadDigestsMatchPayloads": true|} manifest;
  assert_contains "manifest direct handoff records payload object match count"
    {|"payloadDigestPayloadMatchReadyCircuitCount": 1|} manifest;
  assert_contains
    "manifest direct handoff records raw preview payload object match count"
    {|"rawPreviewPayloadDigestPayloadMatchReadyCircuitCount": 1|}
    manifest;
  assert_contains
    "manifest direct handoff records raw encoder payload object match count"
    {|"rawEncoderPayloadDigestPayloadMatchReadyCircuitCount": 1|}
    manifest;
  assert_contains
    "manifest direct handoff records raw text payload object match count"
    {|"rawTextCandidatePayloadDigestPayloadMatchReadyCircuitCount": 1|}
    manifest;
  assert_contains
    "manifest direct handoff records raw artifact payload object match count"
    {|"rawArtifactPayloadDigestPayloadMatchReadyCircuitCount": 1|}
    manifest;
  assert_contains
    "manifest direct comparison records raw preview payload object match"
    {|"rawPreviewPayloadDigestsMatchPayloads": true|} manifest;
  assert_contains
    "manifest direct comparison records raw encoder payload object match"
    {|"rawEncoderPayloadDigestsMatchPayloads": true|} manifest;
  assert_contains
    "manifest direct comparison records raw text payload object match"
    {|"rawTextCandidatePayloadDigestsMatchPayloads": true|} manifest;
  assert_contains
    "manifest direct comparison records raw artifact payload object match"
    {|"rawArtifactPayloadDigestsMatchPayloads": true|} manifest;
  assert_contains "manifest direct comparison summarizes source ref integrity"
    {|"directSourceInstructionRefIntegrityCount": 1|} manifest;
  assert_contains "manifest direct comparison records source ref integrity"
    {|"directSourceInstructionRefIntegrity": true|} manifest;
  assert_contains "manifest direct comparison records wire source ref match"
    {|"directSourceInstructionRefsMatchWireProgram": true|} manifest;
  assert_contains "manifest direct handoff records wire source ref count"
    {|"wireProgramSourceInstructionRefReadyCircuitCount": 1|} manifest;
  assert_contains "manifest direct handoff records wire source ref match count"
    {|"sourceInstructionRefWireMatchReadyCircuitCount": 1|} manifest;
  assert_contains "manifest direct handoff records source ref integrity count"
    {|"sourceInstructionRefIntegrityReadyCircuitCount": 1|} manifest;
  assert_contains
    "manifest direct handoff records raw artifact source ref aggregate count"
    {|"directRawArtifactSourceInstructionRefCount": 6|} manifest;
  assert_contains
    "manifest direct handoff records raw artifact wire source ref aggregate count"
    {|"directRawArtifactWireProgramSourceInstructionRefCount": 6|}
    manifest;
  assert_contains
    "manifest direct handoff records raw artifact source ref aggregate completeness"
    {|"directRawArtifactSourceInstructionRefsComplete": true|} manifest;
  assert_contains
    "manifest direct handoff records raw artifact source ref aggregate wire match"
    {|"directRawArtifactSourceInstructionRefsMatchWireProgram": true|}
    manifest;
  assert_contains "manifest direct comparison records raw artifact source ref count"
    {|"rawArtifactSourceInstructionRefCount": 6|} manifest;
  assert_contains
    "manifest direct comparison records raw artifact source ref completeness"
    {|"rawArtifactSourceInstructionRefsComplete": true|} manifest;
  let direct_comparison =
    read_file (Filename.concat out_dir "contract.direct-zkir-comparison.json")
  in
  assert_contains "direct comparison is ready when runtime references exist"
    {|"status": "ready-for-runtime-comparison"|} direct_comparison;
  assert_contains "direct comparison records ready circuit state"
    {|"comparisonState": "ready-for-runtime-comparison"|} direct_comparison;
  assert_contains "direct comparison records pure runtime reference kind"
    {|"referenceKind": "pure-runtime"|} direct_comparison;
  assert_contains "direct comparison records pure comparison kind"
    {|"comparisonKind": "pure-runtime-reference"|} direct_comparison;
  assert_contains "direct comparison records managed runtime kind"
    {|"managedReferenceKind": "pure-runtime"|} direct_comparison;
  assert_contains "direct comparison records available runtime reference"
    {|"available": true|} direct_comparison;
  assert_contains "direct comparison marks runtime comparison available"
    {|"runtimeComparisonAvailable": true|} direct_comparison;
  assert_contains "direct comparison does not mark byte comparison available"
    {|"byteComparisonAvailable": false|} direct_comparison;
  assert_contains "direct comparison records runtime-ready result"
    {|"comparisonResult": "runtime-reference-ready"|} direct_comparison;
  assert_contains "direct comparison carries ledger version probe"
    {|"value": "ledger-8.0.0"|} direct_comparison;
  assert_contains "direct comparison carries runtime version probe"
    {|"value": "0.15.0"|} direct_comparison;
  assert_contains "direct comparison records complete payload digests"
    {|"directPayloadDigestsComplete": true|} direct_comparison;
  assert_contains "direct comparison records matching payload digests"
    {|"directPayloadDigestsMatch": true|} direct_comparison;
  assert_contains "direct comparison records payload object digest matches"
    {|"directPayloadDigestsMatchPayloads": true|} direct_comparison;
  assert_contains "direct comparison records payload digest integrity"
    {|"directPayloadDigestIntegrity": true|} direct_comparison;
  assert_contains "direct comparison records source ref integrity"
    {|"directSourceInstructionRefIntegrity": true|} direct_comparison;
  assert_contains "direct comparison matches source refs to wire program"
    {|"directSourceInstructionRefsMatchWireProgram": true|}
    direct_comparison;
  assert_contains "direct comparison summary counts runtime readiness"
    {|"runtimeComparisonAvailableCount": 1|} direct_comparison;
  assert_contains "direct comparison summary counts runtime ready result"
    {|"runtimeReferenceReadyCount": 1|} direct_comparison;
  assert_contains "direct comparison summary counts payload digest integrity"
    {|"directPayloadDigestIntegrityCount": 1|} direct_comparison;
  assert_contains "direct comparison summary counts payload object matches"
    {|"directPayloadDigestPayloadMatchCount": 1|} direct_comparison;
  assert_contains
    "direct comparison summary counts raw preview payload object matches"
    {|"rawPreviewPayloadDigestPayloadMatchCount": 1|}
    direct_comparison;
  assert_contains
    "direct comparison summary counts raw encoder payload object matches"
    {|"rawEncoderPayloadDigestPayloadMatchCount": 1|}
    direct_comparison;
  assert_contains
    "direct comparison summary counts raw text payload object matches"
    {|"rawTextCandidatePayloadDigestPayloadMatchCount": 1|}
    direct_comparison;
  assert_contains
    "direct comparison summary counts raw artifact payload object matches"
    {|"rawArtifactPayloadDigestPayloadMatchCount": 1|}
    direct_comparison;
  assert_contains "direct comparison summary counts source ref integrity"
    {|"directSourceInstructionRefIntegrityCount": 1|} direct_comparison;
  assert_contains "direct comparison summary counts wire source ref match"
    {|"directSourceInstructionRefWireMatchCount": 1|}
    direct_comparison;
  assert_contains "direct comparison records compiler metadata path"
    {|"path": "compiler/contract-info.json"|} direct_comparison;
  assert_contains "direct comparison records contract runtime path"
    {|"path": "contract/index.js"|} direct_comparison;
  assert_contains "direct comparison records source map path"
    {|"path": "contract/index.js.map"|} direct_comparison;
  assert_contains "direct comparison records runtime reference size"
    {|"byteLength": 10|} direct_comparison;
  assert_contains "direct comparison records source map size"
    {|"byteLength": 3|} direct_comparison;
  assert_contains "direct comparison records runtime digest algorithm"
    {|"digestAlgorithm": "md5"|} direct_comparison;
  assert_contains_content_digest "direct comparison records runtime content digest"
    "export {}\n" direct_comparison;
  assert_contains_content_digest "direct comparison records source map content digest"
    "{}\n" direct_comparison;
  assert_contains "direct comparison keeps raw emitter disabled"
    {|"rawZkirEmitted": false|} direct_comparison

let test_midnight_input_adapter_rejects_overwide_entry_argument _ =
  let ir =
    parse_bulletin_board () |> Cabol_midnight.Midnight_ir.lower_program
  in
  let phased_diagnostics =
    Cabol_midnight.Input_adapter.validate_entry_arguments_with_phase ir
      ~entry_name:"POST-MESSAGE"
      [
        ( "PASSING-MESSAGE",
          Cabol_midnight.Input_adapter.Bytes (String.make 100 'A') );
      ]
  in
  assert_has_phased_diagnostic Cabol_midnight.Input_adapter.Input_adapter
    "MIDNIGHT-SIZE-001" phased_diagnostics;
  let diagnostics =
    Cabol_midnight.Input_adapter.diagnostics_of_phased phased_diagnostics
  in
  assert_has_diagnostic "MIDNIGHT-SIZE-001" diagnostics;
  let ok =
    Cabol_midnight.Input_adapter.validate_entry_arguments_with_phase ir
      ~entry_name:"POST-MESSAGE"
      [
        ( "PASSING-MESSAGE",
          Cabol_midnight.Input_adapter.Bytes (String.make 64 'A') );
      ]
  in
  assert_equal [] ok

let test_midnight_input_adapter_checks_octet_vector_exact_width _ =
  let ir =
    parse_pure_hash_commitment () |> Cabol_midnight.Midnight_ir.lower_program
  in
  let short =
    Cabol_midnight.Input_adapter.validate_entry_arguments_with_phase ir
      ~entry_name:"COMMIT"
      [
        ( "PASSING-SECRET",
          Cabol_midnight.Input_adapter.Bytes (String.make 31 'x') );
      ]
  in
  let long =
    Cabol_midnight.Input_adapter.validate_entry_arguments_with_phase ir
      ~entry_name:"COMMIT"
      [
        ( "PASSING-SECRET",
          Cabol_midnight.Input_adapter.Bytes (String.make 33 'x') );
      ]
  in
  assert_has_phased_diagnostic Cabol_midnight.Input_adapter.Input_adapter
    "MIDNIGHT-SIZE-001" short;
  assert_has_phased_diagnostic Cabol_midnight.Input_adapter.Input_adapter
    "MIDNIGHT-SIZE-001" long;
  assert_has_diagnostic "MIDNIGHT-SIZE-001"
    (Cabol_midnight.Input_adapter.diagnostics_of_phased short);
  assert_has_diagnostic "MIDNIGHT-SIZE-001"
    (Cabol_midnight.Input_adapter.diagnostics_of_phased long);
  let ok =
    Cabol_midnight.Input_adapter.validate_entry_arguments_with_phase ir
      ~entry_name:"COMMIT"
      [
        ( "PASSING-SECRET",
          Cabol_midnight.Input_adapter.Bytes (String.make 32 'x') );
      ]
  in
  assert_equal [] ok

let test_midnight_input_adapter_checks_vector_arguments _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. VECTOR-INPUT-ADAPTER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LINKAGE SECTION.
01 RUN-INPUTS.
   05 ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES.
   05 ACCOUNT-KEY PIC X(32) USAGE IS OCTET-VECTOR.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ALLOWED-KEYS ACCOUNT-KEY.
    IF ALLOWED-KEYS CONTAINS ACCOUNT-KEY
        GOBACK RETURNING ACCOUNT-KEY
    ELSE
        REJECT-TRANSACTION
            BECAUSE "MISSING KEY"
            CODE "KEY-001"
    END-IF.

END CONTRACT VECTOR-INPUT-ADAPTER.
|}
  in
  let ir =
    parse_source ~filename:"vector_input_adapter.cabol" source
    |> Cabol_midnight.Midnight_ir.lower_program
  in
  assert_equal [] ir.diagnostics;
  let bytes32 ch = Cabol_midnight.Input_adapter.Bytes (String.make 32 ch) in
  let valid =
    Cabol_midnight.Input_adapter.validate_entry_arguments_with_phase ir
      ~entry_name:"RUN"
      [
        ( "ALLOWED-KEYS",
          Cabol_midnight.Input_adapter.Vector
            [ bytes32 'a'; bytes32 'b'; bytes32 'c' ] );
        ("ACCOUNT-KEY", bytes32 'b');
      ]
  in
  assert_equal [] valid;
  let wrong_count =
    Cabol_midnight.Input_adapter.validate_entry_arguments_with_phase ir
      ~entry_name:"RUN"
      [
        ( "ALLOWED-KEYS",
          Cabol_midnight.Input_adapter.Vector [ bytes32 'a'; bytes32 'b' ] );
        ("ACCOUNT-KEY", bytes32 'b');
      ]
  in
  assert_has_phased_diagnostic Cabol_midnight.Input_adapter.Input_adapter
    "MIDNIGHT-INPUT-003" wrong_count;
  let wrong_element_width =
    Cabol_midnight.Input_adapter.validate_entry_arguments_with_phase ir
      ~entry_name:"RUN"
      [
        ( "ALLOWED-KEYS",
          Cabol_midnight.Input_adapter.Vector
            [
              bytes32 'a';
              Cabol_midnight.Input_adapter.Bytes (String.make 31 'b');
              bytes32 'c';
            ] );
        ("ACCOUNT-KEY", bytes32 'b');
      ]
  in
  assert_has_phased_diagnostic Cabol_midnight.Input_adapter.Input_adapter
    "MIDNIGHT-SIZE-001" wrong_element_width;
  let not_vector =
    Cabol_midnight.Input_adapter.validate_entry_arguments_with_phase ir
      ~entry_name:"RUN"
      [
        ("ALLOWED-KEYS", bytes32 'a');
        ("ACCOUNT-KEY", bytes32 'b');
      ]
  in
  assert_has_phased_diagnostic Cabol_midnight.Input_adapter.Input_adapter
    "MIDNIGHT-INPUT-002" not_vector

let test_midnight_input_adapter_rejects_overwide_witness_return _ =
  let ir =
    parse_bulletin_board () |> Cabol_midnight.Midnight_ir.lower_program
  in
  let phased_diagnostics =
    Cabol_midnight.Input_adapter.validate_witness_return_with_phase ir
      ~callback_name:"GET-LOCAL-WITNESS"
      (Cabol_midnight.Input_adapter.Bytes (String.make 33 's'))
  in
  assert_has_phased_diagnostic Cabol_midnight.Input_adapter.Proof_setup
    "MIDNIGHT-SIZE-001" phased_diagnostics;
  let diagnostics =
    Cabol_midnight.Input_adapter.diagnostics_of_phased phased_diagnostics
  in
  assert_has_diagnostic "MIDNIGHT-SIZE-001" diagnostics;
  let ok =
    Cabol_midnight.Input_adapter.validate_witness_return_with_phase ir
      ~callback_name:"GET-LOCAL-WITNESS"
      (Cabol_midnight.Input_adapter.Bytes (String.make 32 's'))
  in
  assert_equal [] ok

let test_midnight_input_adapter_checks_integer_and_field_types _ =
  let ir =
    parse_input_adapter_boundary_program ()
    |> Cabol_midnight.Midnight_ir.lower_program
  in
  let valid_inputs =
    [
      ("AMOUNT", Cabol_midnight.Input_adapter.Integer 7);
      ("SCALAR", Cabol_midnight.Input_adapter.Field "123");
      ("RAW-VALUE", Cabol_midnight.Input_adapter.Field "Constr 0 []");
    ]
  in
  assert_equal [] (Cabol_midnight.Input_adapter.validate_entry_arguments ir
                     ~entry_name:"RUN" valid_inputs);
  let negative_integer =
    Cabol_midnight.Input_adapter.validate_entry_arguments ir ~entry_name:"RUN"
      [
        ("AMOUNT", Cabol_midnight.Input_adapter.Integer (-1));
        ("SCALAR", Cabol_midnight.Input_adapter.Field "123");
        ("RAW-VALUE", Cabol_midnight.Input_adapter.Field "Constr 0 []");
      ]
  in
  assert_has_diagnostic "MIDNIGHT-INPUT-003" negative_integer;
  let wrong_integer_kind =
    Cabol_midnight.Input_adapter.validate_entry_arguments ir ~entry_name:"RUN"
      [
        ("AMOUNT", Cabol_midnight.Input_adapter.Field "7");
        ("SCALAR", Cabol_midnight.Input_adapter.Field "123");
        ("RAW-VALUE", Cabol_midnight.Input_adapter.Field "Constr 0 []");
      ]
  in
  assert_has_diagnostic "MIDNIGHT-INPUT-002" wrong_integer_kind;
  let wrong_scalar_kind =
    Cabol_midnight.Input_adapter.validate_entry_arguments ir ~entry_name:"RUN"
      [
        ("AMOUNT", Cabol_midnight.Input_adapter.Integer 7);
        ("SCALAR", Cabol_midnight.Input_adapter.Integer 123);
        ("RAW-VALUE", Cabol_midnight.Input_adapter.Field "Constr 0 []");
      ]
  in
  assert_has_diagnostic "MIDNIGHT-INPUT-002" wrong_scalar_kind;
  let empty_field =
    Cabol_midnight.Input_adapter.validate_entry_arguments ir ~entry_name:"RUN"
      [
        ("AMOUNT", Cabol_midnight.Input_adapter.Integer 7);
        ("SCALAR", Cabol_midnight.Input_adapter.Field " ");
        ("RAW-VALUE", Cabol_midnight.Input_adapter.Field "Constr 0 []");
      ]
  in
  assert_has_diagnostic "MIDNIGHT-INPUT-003" empty_field

let test_midnight_input_adapter_rejects_duplicate_entry_arguments _ =
  let ir =
    parse_input_adapter_boundary_program ()
    |> Cabol_midnight.Midnight_ir.lower_program
  in
  let diagnostics =
    Cabol_midnight.Input_adapter.validate_entry_arguments ir ~entry_name:"RUN"
      [
        ("AMOUNT", Cabol_midnight.Input_adapter.Integer 7);
        ("amount", Cabol_midnight.Input_adapter.Integer 8);
        ("SCALAR", Cabol_midnight.Input_adapter.Field "123");
        ("RAW-VALUE", Cabol_midnight.Input_adapter.Field "Constr 0 []");
      ]
  in
  assert_has_diagnostic "MIDNIGHT-INPUT-004" diagnostics

let test_midnight_input_adapter_checks_ledger_state_and_maps _ =
  let ir =
    parse_ledger_adapter_program () |> Cabol_midnight.Midnight_ir.lower_program
  in
  let valid_state =
    [
      ("BOARD-STATUS", Cabol_midnight.Input_adapter.Integer 1);
      ( "AUTHOR-PUBLIC-KEY",
        Cabol_midnight.Input_adapter.Bytes (String.make 32 'a') );
      ( "BALANCES",
        Cabol_midnight.Input_adapter.MapEntries
          [
            ( Cabol_midnight.Input_adapter.Bytes (String.make 32 'k'),
              Cabol_midnight.Input_adapter.Integer 10 );
          ] );
    ]
  in
  assert_equal []
    (Cabol_midnight.Input_adapter.validate_ledger_state ir valid_state);
  let missing_state =
    Cabol_midnight.Input_adapter.validate_ledger_state ir
      [
        ("BOARD-STATUS", Cabol_midnight.Input_adapter.Integer 1);
        ("BALANCES", Cabol_midnight.Input_adapter.MapEntries []);
      ]
  in
  assert_has_diagnostic "MIDNIGHT-INPUT-001" missing_state;
  let unexpected_state =
    Cabol_midnight.Input_adapter.validate_ledger_state ir
      (("EXTRA-FIELD", Cabol_midnight.Input_adapter.Integer 1) :: valid_state)
  in
  assert_has_diagnostic "MIDNIGHT-INPUT-001" unexpected_state;
  let short_map_key =
    Cabol_midnight.Input_adapter.validate_ledger_state ir
      [
        ("BOARD-STATUS", Cabol_midnight.Input_adapter.Integer 1);
        ( "AUTHOR-PUBLIC-KEY",
          Cabol_midnight.Input_adapter.Bytes (String.make 32 'a') );
        ( "BALANCES",
          Cabol_midnight.Input_adapter.MapEntries
            [
              ( Cabol_midnight.Input_adapter.Bytes (String.make 31 'k'),
                Cabol_midnight.Input_adapter.Integer 10 );
            ] );
      ]
  in
  assert_has_diagnostic "MIDNIGHT-SIZE-001" short_map_key;
  let negative_map_value =
    Cabol_midnight.Input_adapter.validate_ledger_state ir
      [
        ("BOARD-STATUS", Cabol_midnight.Input_adapter.Integer 1);
        ( "AUTHOR-PUBLIC-KEY",
          Cabol_midnight.Input_adapter.Bytes (String.make 32 'a') );
        ( "BALANCES",
          Cabol_midnight.Input_adapter.MapEntries
            [
              ( Cabol_midnight.Input_adapter.Bytes (String.make 32 'k'),
                Cabol_midnight.Input_adapter.Integer (-1) );
            ] );
      ]
  in
  assert_has_diagnostic "MIDNIGHT-INPUT-003" negative_map_value

let test_midnight_input_adapter_rejects_duplicate_map_keys _ =
  let ir =
    parse_ledger_adapter_program () |> Cabol_midnight.Midnight_ir.lower_program
  in
  let duplicate_map_key =
    Cabol_midnight.Input_adapter.validate_ledger_state_with_phase ir
      [
        ("BOARD-STATUS", Cabol_midnight.Input_adapter.Integer 1);
        ( "AUTHOR-PUBLIC-KEY",
          Cabol_midnight.Input_adapter.Bytes (String.make 32 'a') );
        ( "BALANCES",
          Cabol_midnight.Input_adapter.MapEntries
            [
              ( Cabol_midnight.Input_adapter.Bytes (String.make 32 'k'),
                Cabol_midnight.Input_adapter.Integer 10 );
              ( Cabol_midnight.Input_adapter.Bytes (String.make 32 'k'),
                Cabol_midnight.Input_adapter.Integer 11 );
            ] );
      ]
  in
  assert_has_phased_diagnostic Cabol_midnight.Input_adapter.Input_adapter
    "MIDNIGHT-INPUT-004" duplicate_map_key;
  assert_has_diagnostic "MIDNIGHT-INPUT-004"
    (Cabol_midnight.Input_adapter.diagnostics_of_phased duplicate_map_key)

let test_midnight_input_adapter_rejects_duplicate_ledger_state _ =
  let ir =
    parse_ledger_adapter_program () |> Cabol_midnight.Midnight_ir.lower_program
  in
  let diagnostics =
    Cabol_midnight.Input_adapter.validate_ledger_state ir
      [
        ("BOARD-STATUS", Cabol_midnight.Input_adapter.Integer 1);
        ("board_status", Cabol_midnight.Input_adapter.Integer 0);
        ( "AUTHOR-PUBLIC-KEY",
          Cabol_midnight.Input_adapter.Bytes (String.make 32 'a') );
        ("BALANCES", Cabol_midnight.Input_adapter.MapEntries []);
      ]
  in
  assert_has_diagnostic "MIDNIGHT-INPUT-004" diagnostics

let test_midnight_input_adapter_checks_entry_ledger_snapshots _ =
  let ir =
    parse_bulletin_board () |> Cabol_midnight.Midnight_ir.lower_program
  in
  let status value = ("BOARD-STATUS", Cabol_midnight.Input_adapter.Integer value) in
  let author width =
    ( "AUTHOR-PUBLIC-KEY",
      Cabol_midnight.Input_adapter.Bytes (String.make width 'a') )
  in
  assert_equal []
    (Cabol_midnight.Input_adapter.validate_ledger_snapshots ir
       ~entry_name:"POST-MESSAGE" [ status 0 ]);
  let unexpected_post_author =
    Cabol_midnight.Input_adapter.validate_ledger_snapshots ir
      ~entry_name:"POST-MESSAGE" [ status 0; author 32 ]
  in
  assert_has_diagnostic "MIDNIGHT-INPUT-001" unexpected_post_author;
  assert_equal []
    (Cabol_midnight.Input_adapter.validate_ledger_snapshots ir
       ~entry_name:"CLEAR-MESSAGE" [ status 1; author 32 ]);
  let missing_clear_author =
    Cabol_midnight.Input_adapter.validate_ledger_snapshots ir
      ~entry_name:"CLEAR-MESSAGE" [ status 1 ]
  in
  assert_has_diagnostic "MIDNIGHT-INPUT-001" missing_clear_author;
  let overwide_clear_author =
    Cabol_midnight.Input_adapter.validate_ledger_snapshots_with_phase ir
      ~entry_name:"CLEAR-MESSAGE" [ status 1; author 33 ]
  in
  assert_has_phased_diagnostic Cabol_midnight.Input_adapter.Input_adapter
    "MIDNIGHT-SIZE-001" overwide_clear_author

let test_midnight_pure_compact_toolchain_requires_managed_artifacts _ =
  let program = parse_pure_hash_commitment () in
  let root = make_temp_dir "cabol_midnight_toolchain_pure_missing" in
  let tool = Filename.concat root "fake-compact" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" != "compile" ]; then
  exit 17
fi
exit 0
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compact_tool:tool ~output_dir:out_dir program
  in
  assert_bool "pure Compact toolchain success still requires managed artifacts"
    (Cabol_midnight.Backend.has_errors result);
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-FAILED" result.diagnostics;
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records proof artifacts are not required"
    {|"proofArtifactsRequired": false|} manifest;
  assert_contains "manifest records no proof circuits"
    {|"proofCircuits": []|} manifest;
  assert_contains "manifest records failed artifact verification"
    {|"status": "failed"|} manifest;
  assert_contains "manifest explains missing compiler artifacts"
    "compiler/" manifest;
  assert_contains "manifest explains missing contract artifacts"
    "contract/" manifest;
  assert_not_contains "manifest does not require zkir for pure circuit"
    "zkir/*.bzkir" manifest

let test_midnight_compact_toolchain_requires_zkir_circuit_artifact _ =
  let program = parse_bulletin_board () in
  let root = make_temp_dir "cabol_midnight_toolchain_bad_zkir" in
  let tool = Filename.concat root "fake-compact" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" != "compile" ]; then
  exit 17
fi
out="$3"
mkdir -p "$out/compiler" "$out/contract" "$out/keys" "$out/zkir"
cat > "$out/compiler/contract-info.json" <<'JSON'
{
  "circuits": ["post_message", "clear_message"],
  "witnesses": ["get_local_witness"],
  "ledger": ["board_status", "current_message", "author_public_key"]
}
JSON
printf 'export {}\n' > "$out/contract/index.js"
printf 'export {}\n' > "$out/contract/index.d.ts"
printf '{}\n' > "$out/contract/index.js.map"
printf 'not a circuit\n' > "$out/zkir/README.txt"
printf 'fake-key\n' > "$out/keys/post_message.prover"
printf 'fake-key\n' > "$out/keys/post_message.verifier"
printf 'fake-key\n' > "$out/keys/clear_message.prover"
printf 'fake-key\n' > "$out/keys/clear_message.verifier"
exit 0
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compact_tool:tool ~output_dir:out_dir program
  in
  assert_bool "configured Compact toolchain should fail without a circuit IR"
    (Cabol_midnight.Backend.has_errors result);
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-FAILED" result.diagnostics;
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records failed artifact verification"
    {|"status": "failed"|} manifest;
  assert_contains "manifest records non-circuit zkir file"
    {|"zkir/README.txt"|} manifest;
  assert_contains "manifest explains missing post circuit artifact"
    "zkir/post_message.bzkir" manifest;
  assert_contains "manifest explains missing post text circuit artifact"
    "zkir/post_message.zkir" manifest;
  assert_contains "manifest status records missing post text zkir"
    {|"path": "zkir/post_message.zkir"|} manifest;
  assert_contains "manifest status marks missing artifacts absent"
    {|"present": false|} manifest;
  assert_contains "manifest status records missing artifact digest"
    {|"contentDigest": null|} manifest;
  assert_contains "manifest status records missing artifact digest algorithm"
    {|"digestAlgorithm": null|} manifest;
  assert_contains "manifest explains missing clear circuit artifact"
    "zkir/clear_message.bzkir" manifest;
  assert_contains "manifest explains missing clear text circuit artifact"
    "zkir/clear_message.zkir" manifest

let test_midnight_compact_toolchain_requires_contract_info_metadata _ =
  let program = parse_bulletin_board () in
  let root = make_temp_dir "cabol_midnight_toolchain_bad_metadata" in
  let tool = Filename.concat root "fake-compact" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" != "compile" ]; then
  exit 17
fi
out="$3"
mkdir -p "$out/compiler" "$out/contract" "$out/keys" "$out/zkir"
cat > "$out/compiler/contract-info.json" <<'JSON'
{
  "circuits": ["post_message"],
  "witnesses": ["get_local_witness"],
  "ledger": ["board_status", "current_message", "author_public_key"]
}
JSON
printf 'export {}\n' > "$out/contract/index.js"
printf 'export {}\n' > "$out/contract/index.d.ts"
printf '{}\n' > "$out/contract/index.js.map"
printf 'fake-zkir\n' > "$out/zkir/post_message.zkir"
printf 'fake-zkir\n' > "$out/zkir/post_message.bzkir"
printf 'fake-zkir\n' > "$out/zkir/clear_message.zkir"
printf 'fake-zkir\n' > "$out/zkir/clear_message.bzkir"
printf 'fake-key\n' > "$out/keys/post_message.prover"
printf 'fake-key\n' > "$out/keys/post_message.verifier"
printf 'fake-key\n' > "$out/keys/clear_message.prover"
printf 'fake-key\n' > "$out/keys/clear_message.verifier"
exit 0
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compact_tool:tool ~output_dir:out_dir program
  in
  assert_bool
    "configured Compact toolchain should fail when contract-info is stale"
    (Cabol_midnight.Backend.has_errors result);
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-FAILED" result.diagnostics;
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records failed metadata verification"
    {|"status": "failed"|} manifest;
  assert_contains "manifest explains missing circuit metadata"
    "compiler/contract-info.json:clear_message" manifest

let test_midnight_compact_toolchain_rejects_empty_required_artifacts _ =
  let program = parse_bulletin_board () in
  let root = make_temp_dir "cabol_midnight_toolchain_empty_artifacts" in
  let tool = Filename.concat root "fake-compact" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" != "compile" ]; then
  exit 17
fi
out="$3"
mkdir -p "$out/compiler" "$out/contract" "$out/keys" "$out/zkir"
cat > "$out/compiler/contract-info.json" <<'JSON'
{
  "circuits": ["post_message", "clear_message"],
  "witnesses": ["get_local_witness"],
  "ledger": ["board_status", "current_message", "author_public_key"]
}
JSON
printf 'export {}\n' > "$out/contract/index.js"
printf 'export {}\n' > "$out/contract/index.d.ts"
printf '{}\n' > "$out/contract/index.js.map"
: > "$out/zkir/post_message.zkir"
printf 'fake-zkir\n' > "$out/zkir/post_message.bzkir"
printf 'fake-zkir\n' > "$out/zkir/clear_message.zkir"
printf 'fake-zkir\n' > "$out/zkir/clear_message.bzkir"
: > "$out/keys/post_message.prover"
printf 'fake-key\n' > "$out/keys/post_message.verifier"
printf 'fake-key\n' > "$out/keys/clear_message.prover"
printf 'fake-key\n' > "$out/keys/clear_message.verifier"
exit 0
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compact_tool:tool ~output_dir:out_dir program
  in
  assert_bool
    "configured Compact toolchain should fail when required artifacts are empty"
    (Cabol_midnight.Backend.has_errors result);
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-FAILED" result.diagnostics;
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records failed empty artifact verification"
    {|"status": "failed"|} manifest;
  assert_contains "manifest explains empty text zkir"
    "zkir/post_message.zkir(non-empty)" manifest;
  assert_contains "manifest explains empty prover key"
    "keys/post_message.prover(non-empty)" manifest;
  assert_contains "manifest status records empty text zkir"
    {|"path": "zkir/post_message.zkir"|} manifest;
  assert_contains "manifest status records zero byte length"
    {|"byteLength": 0|} manifest;
  assert_contains "manifest status records empty artifact"
    {|"nonEmpty": false|} manifest;
  assert_contains "manifest status records empty artifact digest algorithm"
    {|"digestAlgorithm": "md5"|} manifest;
  assert_contains_content_digest "manifest status records empty artifact digest" ""
    manifest

let test_midnight_compact_toolchain_success_without_artifacts_is_error _ =
  let program = parse_bulletin_board () in
  let root = make_temp_dir "cabol_midnight_toolchain_missing_artifacts" in
  let tool = Filename.concat root "fake-compact" in
  let out_dir = Filename.concat root "out" in
  Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
    ~output_dir:(Filename.concat root "bootstrap") program
  |> ignore;
  write_executable tool
    {|
#!/bin/sh
if [ "$1" != "compile" ]; then
  exit 17
fi
out="$3"
mkdir -p "$out/compiler" "$out/contract" "$out/keys" "$out/zkir"
exit 0
|};
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~compact_tool:tool ~output_dir:out_dir program
  in
  assert_bool "configured Compact toolchain should fail without artifacts"
    (Cabol_midnight.Backend.has_errors result);
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-FAILED" result.diagnostics;
  assert_bool "ZKIR directory exists but has no artifact files"
    (Sys.file_exists (Filename.concat out_dir "zkir"));
  let manifest =
    read_file (Filename.concat out_dir "contract.midnight-artifacts.json")
  in
  assert_contains "manifest records artifact verification failure"
    {|"status": "failed"|} manifest;
  assert_contains "manifest records zero exit code" {|"exitCode": 0|} manifest;
  assert_contains "manifest records missing generated artifacts"
    "did not produce required Midnight artifacts" manifest;
  assert_contains "manifest records empty zkir list" {|"zkir": []|} manifest;
  assert_contains "manifest records empty keys list" {|"keys": []|} manifest

let test_midnight_low_values_initializer_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LOW-VALUES-INIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01  BOARD-STATE.
    05 AUTHOR-PUBLIC-KEY OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    EXIT-CIRCUIT.

END CONTRACT LOW-VALUES-INIT.
|}
  in
  let program = parse_source ~filename:"low_values_init.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "low-values initializer should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "low-values initializer"
    "author_public_key = pad(32, \"\");" compact

let test_midnight_goback_lowers_to_exit _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GOBACK-EXIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    GOBACK.

END CONTRACT GOBACK-EXIT.
|}
  in
  let program = parse_source ~filename:"goback_exit.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "bare GOBACK should not produce diagnostics" (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "goback returns empty circuit result" "return [];" compact

let test_midnight_goback_returning_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GOBACK-RETURNING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 RESULT-VALUE PIC 9 VALUE 1.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    GOBACK RETURNING RESULT-VALUE.

END CONTRACT GOBACK-RETURNING.
|}
  in
  let program = parse_source ~filename:"goback_returning.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "GOBACK RETURNING should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "returning circuit type"
    "export pure circuit run(): Uint<64> {" compact;
  assert_contains "returning value" "return result_value;" compact

let test_midnight_goback_returning_mixed_exit_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GOBACK-RETURNING-MIXED.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 RESULT-VALUE PIC 9 VALUE 1.
01 FLAG PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    IF FLAG = 1
        GOBACK RETURNING RESULT-VALUE
    ELSE
        EXIT-CIRCUIT
    END-IF.

END CONTRACT GOBACK-RETURNING-MIXED.
|}
  in
  let program =
    parse_source ~filename:"goback_returning_mixed.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-GOBACK-001" ir.diagnostics

let test_midnight_goback_returning_type_mismatch_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GOBACK-RETURNING-TYPE-MISMATCH.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 RESULT-VALUE PIC 9 VALUE 1.
01 RESULT-BYTES PIC X(2) VALUE "OK".
01 FLAG PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    IF FLAG = 1
        GOBACK RETURNING RESULT-VALUE
    ELSE
        GOBACK RETURNING RESULT-BYTES
    END-IF.

END CONTRACT GOBACK-RETURNING-TYPE-MISMATCH.
|}
  in
  let program =
    parse_source ~filename:"goback_returning_type_mismatch.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-GOBACK-001" ir.diagnostics

let test_midnight_goback_returning_witness_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GOBACK-RETURNING-WITNESS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WITNESS-STORAGE SECTION.
01 SECRET-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    GOBACK RETURNING SECRET-KEY.

END CONTRACT GOBACK-RETURNING-WITNESS.
|}
  in
  let program =
    parse_source ~filename:"goback_returning_witness.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PRIVACY-003" ir.diagnostics

let test_midnight_private_condition_goback_returning_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PRIVATE-CONDITION-GOBACK-RETURNING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PUBLIC-ONE PIC 9 VALUE 1.
01 PUBLIC-ZERO PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 SECRET-FLAG PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    IF SECRET-FLAG IS EQUAL TO 1
        GOBACK RETURNING PUBLIC-ONE
    ELSE
        GOBACK RETURNING PUBLIC-ZERO
    END-IF.

END CONTRACT PRIVATE-CONDITION-GOBACK-RETURNING.
|}
  in
  let program =
    parse_source ~filename:"private_condition_goback_returning.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PRIVACY-002" ir.diagnostics

let test_midnight_private_condition_reject_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PRIVATE-CONDITION-REJECT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WITNESS-STORAGE SECTION.
01 SECRET-FLAG PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    IF SECRET-FLAG IS EQUAL TO 1
        REJECT-TRANSACTION
            BECAUSE "SECRET FLAG"
            CODE "SECRET-REJECT"
    END-IF.
    EXIT-CIRCUIT.

END CONTRACT PRIVATE-CONDITION-REJECT.
|}
  in
  let program =
    parse_source ~filename:"private_condition_reject.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "private reject code" "SECRET-REJECT" compact

let test_midnight_map_lookup_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-LOOKUP.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 QUERY.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY.
    MOVE BALANCES(ACCOUNT-KEY) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-LOOKUP.
|}
  in
  let program = parse_source ~filename:"map_lookup.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "MAP-OF lookup should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "map ledger declaration"
    "export ledger balances: Map<Bytes<32>, Uint<64>>;" compact;
  assert_contains "map lookup disclosure"
    "out_value = disclose(balances.lookup(account_key));" compact

let test_midnight_map_lookup_key_type_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-LOOKUP-BAD-KEY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 QUERY.
   05 BAD-KEY PIC X(28).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING BAD-KEY.
    MOVE BALANCES(BAD-KEY) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-LOOKUP-BAD-KEY.
|}
  in
  let program = parse_source ~filename:"map_lookup_bad_key.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-MAP-001" ir.diagnostics

let test_midnight_map_lookup_occurs_key_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-LOOKUP-OCCURS-KEY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 KEYS PIC X(32) OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 QUERY.
   05 PASSING-KEY OCTET-VECTOR LENGTH 32.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING PASSING-KEY POS.
    MOVE PASSING-KEY TO KEYS(2).
    MOVE BALANCES(KEYS(POS)) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-LOOKUP-OCCURS-KEY.
|}
  in
  let program = parse_source ~filename:"map_lookup_occurs_key.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "MAP lookup OCCURS key should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "map lookup OCCURS key has range guard"
    "if ((pos < 1 || pos > 3)) {" compact;
  assert_contains "map lookup OCCURS key uses materialized value"
    "pos == 2 ? passing_key" compact;
  assert_contains "map lookup uses guarded key expression"
    "out_value = disclose(balances.lookup((pos == 1 ?" compact;
  assert_not_contains "map lookup OCCURS key avoids raw array access" "keys["
    compact

let test_midnight_linkage_map_lookup_is_pure_direct_ready _ =
  let ir =
    parse_linkage_map_lookup_program ()
    |> Cabol_midnight.Midnight_ir.lower_program
  in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "linkage map is public circuit argument"
    "export pure circuit lookup_balance(balances: Map<Bytes<32>, Uint<64>>, account_key: Bytes<32>): Uint<64>"
    compact;
  assert_contains "linkage map lookup lowers without disclosure"
    "const result: Uint<64> = balances.lookup(account_key);" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "linkage map direct plan records eligible circuit"
    {|"eligibleCircuits": [ "lookup_balance" ]|} direct_plan;
  assert_contains "linkage map direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "lookup_balance" ]|} direct_plan;
  assert_contains "linkage map direct plan structures map lookup"
    {|"kind": "map-lookup"|} direct_plan;
  assert_contains "linkage map direct plan records map type"
    {|"mapType": "Map<Bytes<32>, Uint<64>>"|} direct_plan;
  assert_contains "linkage map direct plan records key type"
    {|"keyType": "Bytes<32>"|} direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "linkage map raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "linkage map raw artifact preserves map lookup opcode"
    "encode.expr.map-lookup" direct_raw_artifact;
  assert_contains "linkage map raw artifact carries map public boundary"
    {|"sourceName": "BALANCES"|} direct_raw_artifact;
  assert_contains "linkage map raw artifact carries key public boundary"
    {|"sourceName": "ACCOUNT-KEY"|} direct_raw_artifact;
  let official_text = Cabol_midnight.Direct_zkir_emit.render_official_text ir in
  assert_contains "linkage map official text candidate is ready"
    {|"status": "official-text-candidate-ready"|} official_text;
  assert_contains "linkage map official text keeps non-official status"
    {|"officialZkir": false|} official_text;
  assert_contains "linkage map official text records AST"
    {|"officialTextAstBuiltCount": 1|} official_text;
  assert_contains "linkage map official text supports map lookup"
    {|"supportedOfficialTextOpcodes": true|} official_text;
  assert_contains "linkage map official text has no unsupported opcodes"
    {|"unsupportedOfficialTextOpcodes": []|} official_text;
  assert_not_contains "linkage map official text no longer defers map lookup"
    "official-map-lookup-deferred" official_text;
  assert_contains "linkage map official text carries map lookup opcode"
    {|"wireOpcode": "wire.expr.map-lookup"|} official_text;
  assert_contains "linkage map official text carries map type"
    {|"mapType": "Map<Bytes<32>, Uint<64>>"|} official_text;
  assert_contains "linkage map official text carries key type"
    {|"keyType": "Bytes<32>"|} official_text;
  let official_text_files =
    Cabol_midnight.Direct_zkir_emit.official_text_candidate_files ir
  in
  let official_text_path, official_text_content =
    match official_text_files with
    | [ (_circuit, path, content) ] -> (path, content)
    | rows ->
        assert_failure
          (Printf.sprintf
             "expected one linkage map official text sidecar, got %d"
             (List.length rows))
  in
  assert_equal "direct-zkir/official-text/lookup_balance.zkir.candidate"
    official_text_path;
  assert_contains "linkage map official text sidecar carries lookup opcode"
    "opcode=wire.expr.map-lookup" official_text_content

let test_midnight_linkage_map_arguments_validate_as_public_inputs _ =
  let ir =
    parse_linkage_map_lookup_program ()
    |> Cabol_midnight.Midnight_ir.lower_program
  in
  assert_equal [] ir.diagnostics;
  let valid =
    Cabol_midnight.Input_adapter.validate_entry_arguments ir
      ~entry_name:"LOOKUP-BALANCE"
      [
        ( "BALANCES",
          Cabol_midnight.Input_adapter.MapEntries
            [
              ( Cabol_midnight.Input_adapter.Bytes (String.make 32 'k'),
                Cabol_midnight.Input_adapter.Integer 10 );
            ] );
        ( "ACCOUNT-KEY",
          Cabol_midnight.Input_adapter.Bytes (String.make 32 'k') );
      ]
  in
  assert_equal [] valid;
  let short_map_key =
    Cabol_midnight.Input_adapter.validate_entry_arguments ir
      ~entry_name:"LOOKUP-BALANCE"
      [
        ( "BALANCES",
          Cabol_midnight.Input_adapter.MapEntries
            [
              ( Cabol_midnight.Input_adapter.Bytes (String.make 31 'k'),
                Cabol_midnight.Input_adapter.Integer 10 );
            ] );
        ( "ACCOUNT-KEY",
          Cabol_midnight.Input_adapter.Bytes (String.make 32 'k') );
      ]
  in
  assert_has_diagnostic "MIDNIGHT-SIZE-001" short_map_key;
  let duplicate_map_key =
    Cabol_midnight.Input_adapter.validate_entry_arguments_with_phase ir
      ~entry_name:"LOOKUP-BALANCE"
      [
        ( "BALANCES",
          Cabol_midnight.Input_adapter.MapEntries
            [
              ( Cabol_midnight.Input_adapter.Bytes (String.make 32 'k'),
                Cabol_midnight.Input_adapter.Integer 10 );
              ( Cabol_midnight.Input_adapter.Bytes (String.make 32 'k'),
                Cabol_midnight.Input_adapter.Integer 11 );
            ] );
        ( "ACCOUNT-KEY",
          Cabol_midnight.Input_adapter.Bytes (String.make 32 'k') );
      ]
  in
  assert_has_phased_diagnostic Cabol_midnight.Input_adapter.Input_adapter
    "MIDNIGHT-INPUT-004" duplicate_map_key

let test_midnight_linkage_map_assignment_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LINKAGE-MAP-ASSIGNMENT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LINKAGE SECTION.
01 QUERY.
   05 BALANCES MAP-OF BYTESTRING TO INTEGER.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT UPDATE-BALANCE USING BALANCES ACCOUNT-KEY.
    MOVE 1 TO BALANCES(ACCOUNT-KEY).
    EXIT-CIRCUIT.

END CONTRACT LINKAGE-MAP-ASSIGNMENT.
|}
  in
  let program =
    parse_source ~filename:"linkage_map_assignment.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-MAP-002" ir.diagnostics

let test_midnight_map_element_assignment_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ASSIGNMENT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 QUERY.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY.
    MOVE 1 TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-ASSIGNMENT.
|}
  in
  let program = parse_source ~filename:"map_assignment.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "MAP-OF assignment should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "map insert uses explicit disclosure"
    "balances.insert(disclose(account_key), disclose(1));" compact

let test_midnight_map_assignment_occurs_key_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ASSIGNMENT-OCCURS-KEY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 KEYS PIC X(32) OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 QUERY.
   05 PASSING-KEY OCTET-VECTOR LENGTH 32.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING PASSING-KEY POS.
    MOVE PASSING-KEY TO KEYS(2).
    MOVE 5 TO BALANCES(KEYS(POS)) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-ASSIGNMENT-OCCURS-KEY.
|}
  in
  let program =
    parse_source ~filename:"map_assignment_occurs_key.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "MAP assignment OCCURS key should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "map insert OCCURS key has range guard"
    "if ((pos < 1 || pos > 3)) {" compact;
  assert_contains "map insert OCCURS key uses materialized value"
    "pos == 2 ? passing_key" compact;
  assert_contains "map insert uses guarded key expression"
    "balances.insert(disclose((pos == 1 ?" compact;
  assert_not_contains "map insert OCCURS key avoids raw array access" "keys["
    compact

let test_midnight_map_assignment_occurs_source_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ASSIGNMENT-OCCURS-SOURCE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 QUERY.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
   05 INPUT-VALUE PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY INPUT-VALUE POS.
    MOVE INPUT-VALUE TO NUMS(2).
    MOVE NUMS(POS) TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-ASSIGNMENT-OCCURS-SOURCE.
|}
  in
  let program =
    parse_source ~filename:"map_assignment_occurs_source.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "MAP assignment OCCURS source should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "map insert OCCURS source has range guard"
    "if ((pos < 1 || pos > 3)) {" compact;
  assert_contains "map insert OCCURS source uses materialized value"
    "pos == 2 ? input_value" compact;
  assert_contains "map insert uses guarded value expression"
    "balances.insert(disclose(account_key), disclose((pos == 1 ?" compact;
  assert_not_contains "map insert OCCURS source avoids raw array access" "nums["
    compact

let test_midnight_map_assignment_requires_disclosure _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ASSIGNMENT-NO-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 QUERY.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY.
    MOVE 1 TO BALANCES(ACCOUNT-KEY).
    EXIT-CIRCUIT.

END CONTRACT MAP-ASSIGNMENT-NO-DISCLOSURE.
|}
  in
  let program =
    parse_source ~filename:"map_assignment_no_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-DISCLOSURE-001" ir.diagnostics

let test_midnight_map_assignment_value_type_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ASSIGNMENT-BAD-VALUE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 QUERY.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
   05 BAD-VALUE   OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY BAD-VALUE.
    MOVE BAD-VALUE TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-ASSIGNMENT-BAD-VALUE.
|}
  in
  let program =
    parse_source ~filename:"map_assignment_bad_value.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TYPE-002" ir.diagnostics

let test_midnight_map_arithmetic_update_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ARITHMETIC-UPDATE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 QUERY.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY.
    ADD 1 TO BALANCES(ACCOUNT-KEY).
    EXIT-CIRCUIT.

END CONTRACT MAP-ARITHMETIC-UPDATE.
|}
  in
  let program =
    parse_source ~filename:"map_arithmetic_update.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-MAP-002" ir.diagnostics

let test_midnight_map_add_with_disclosure_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ADD-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 QUERY.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY.
    ADD 1 TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-ADD-DISCLOSURE.
|}
  in
  let program = parse_source ~filename:"map_add_disclosure.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "disclosed MAP-OF ADD should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "map add read-modify-write uses disclosure"
    "balances.insert(disclose(account_key), disclose((balances.lookup(account_key) + 1)));"
    compact

let test_midnight_map_add_occurs_key_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ADD-OCCURS-KEY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 KEYS PIC X(32) OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 QUERY.
   05 PASSING-KEY OCTET-VECTOR LENGTH 32.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING PASSING-KEY POS.
    MOVE PASSING-KEY TO KEYS(2).
    ADD 1 TO BALANCES(KEYS(POS)) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-ADD-OCCURS-KEY.
|}
  in
  let program = parse_source ~filename:"map_add_occurs_key.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "MAP ADD OCCURS key should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "map add OCCURS key has range guard"
    "if ((pos < 1 || pos > 3)) {" compact;
  assert_contains "map add OCCURS key uses materialized value"
    "pos == 2 ? passing_key" compact;
  assert_contains "map add uses guarded key expression"
    "balances.lookup((pos == 1 ?" compact;
  assert_not_contains "map add OCCURS key avoids raw array access" "keys["
    compact

let test_midnight_map_add_occurs_source_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ADD-OCCURS-SOURCE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 QUERY.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
   05 INPUT-VALUE PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY INPUT-VALUE POS.
    MOVE INPUT-VALUE TO NUMS(2).
    ADD NUMS(POS) TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-ADD-OCCURS-SOURCE.
|}
  in
  let program = parse_source ~filename:"map_add_occurs_source.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "MAP ADD OCCURS source should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "map add OCCURS source has range guard"
    "if ((pos < 1 || pos > 3)) {" compact;
  assert_contains "map add OCCURS source uses materialized value"
    "pos == 2 ? input_value" compact;
  assert_contains "map add uses guarded source expression"
    "balances.lookup(account_key) + (pos == 1 ?" compact;
  assert_not_contains "map add OCCURS source avoids raw array access" "nums["
    compact

let test_midnight_map_subtract_with_disclosure_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-SUBTRACT-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 QUERY.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY.
    SUBTRACT 1 FROM BALANCES(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-SUBTRACT-DISCLOSURE.
|}
  in
  let program =
    parse_source ~filename:"map_subtract_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "disclosed MAP-OF SUBTRACT should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "map subtract read-modify-write uses disclosure"
    "balances.insert(disclose(account_key), disclose((balances.lookup(account_key) - 1)));"
    compact

let test_midnight_map_arithmetic_data_value_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ADD-DATA-VALUE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 DATA-MAP MAP-OF BYTESTRING TO DATA.

LINKAGE SECTION.
01 QUERY.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY.
    ADD 1 TO DATA-MAP(ACCOUNT-KEY) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MAP-ADD-DATA-VALUE.
|}
  in
  let program =
    parse_source ~filename:"map_add_data_value.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-MAP-002" ir.diagnostics

let test_midnight_non_ledger_map_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-WORKING-STORAGE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 LOCAL-MAP MAP-OF BYTESTRING TO INTEGER.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    EXIT-CIRCUIT.

END CONTRACT MAP-WORKING-STORAGE.
|}
  in
  let program = parse_source ~filename:"map_working_storage.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-MAP-003" ir.diagnostics

let test_midnight_map_iteration_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MAP-ITERATION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING ACCOUNT-KEY, BALANCE-VALUE IN BALANCES
        DISPLAY BALANCE-VALUE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT MAP-ITERATION.
|}
  in
  let program = parse_source ~filename:"map_iteration.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-MAP-004" ir.diagnostics

let test_midnight_non_ledger_map_iteration_uses_storage_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. WORKING-MAP-ITERATION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING ACCOUNT-KEY, BALANCE-VALUE IN BALANCES
        DISPLAY BALANCE-VALUE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT WORKING-MAP-ITERATION.
|}
  in
  let program =
    parse_source ~filename:"working_map_iteration.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-MAP-003" ir.diagnostics

let test_midnight_non_map_iteration_is_precise_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. NON-MAP-ITERATION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING ACCOUNT-KEY, BALANCE-VALUE IN BALANCES
        DISPLAY BALANCE-VALUE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT NON-MAP-ITERATION.
|}
  in
  let program = parse_source ~filename:"non_map_iteration.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-MAP-004" ir.diagnostics;
  let messages =
    ir.diagnostics
    |> List.map (fun (d : Cabol_midnight.Midnight_ir.diagnostic) -> d.message)
    |> String.concat "\n"
  in
  assert_contains "non-map iteration diagnostic names MAP-OF"
    "requires BALANCES to be declared as a ledger MAP-OF item" messages

let test_midnight_perform_paragraph_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-PARAGRAPH.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 CURRENT-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM SET-COUNT.
    EXIT-CIRCUIT.

SET-COUNT.
    MOVE 7 TO CURRENT-COUNT WITH DISCLOSURE.

END CONTRACT PERFORM-PARAGRAPH.
|}
  in
  let program = parse_source ~filename:"perform_paragraph.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "paragraph perform should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "performed paragraph discloses"
    "current_count = disclose(7);" compact

let test_midnight_perform_thru_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-THRU.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 CURRENT-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM FIRST-STEP THRU SECOND-STEP.
    EXIT-CIRCUIT.

FIRST-STEP.
    MOVE 1 TO CURRENT-COUNT WITH DISCLOSURE.

SECOND-STEP.
    MOVE 2 TO CURRENT-COUNT WITH DISCLOSURE.

END CONTRACT PERFORM-THRU.
|}
  in
  let program = parse_source ~filename:"perform_thru.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "perform thru should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first performed paragraph"
    "current_count = disclose(1);" compact;
  assert_contains "second performed paragraph"
    "current_count = disclose(2);" compact

let test_midnight_perform_missing_paragraph_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-MISSING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM MISSING-PARAGRAPH.

END CONTRACT PERFORM-MISSING.
|}
  in
  let program = parse_source ~filename:"perform_missing.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-001" ir.diagnostics

let test_midnight_perform_cycle_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-CYCLE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM LOOP-BODY.

LOOP-BODY.
    PERFORM LOOP-BODY.

END CONTRACT PERFORM-CYCLE.
|}
  in
  let program = parse_source ~filename:"perform_cycle.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-002" ir.diagnostics

let test_midnight_move_corresponding_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MOVE-CORRESPONDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-SRC.
   05 ALPHA PIC 9 VALUE 7.
   05 BETA  PIC 9 VALUE 11.
   05 GAMMA PIC 9 VALUE 13.
01 WS-DST.
   05 ALPHA PIC 9 VALUE 0.
   05 BETA  PIC 9 VALUE 0.
   05 OMEGA PIC 9 VALUE 0.
LEDGER-STORAGE SECTION.
01 CURRENT-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE CORRESPONDING WS-SRC TO WS-DST.
    MOVE ALPHA OF WS-DST TO CURRENT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MOVE-CORRESPONDING.
|}
  in
  let program = parse_source ~filename:"move_corresponding.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "move corresponding should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source field is qualified"
    "const ws_src_alpha: Uint<64> = 7;" compact;
  assert_contains "destination field is qualified"
    "const ws_dst_alpha: Uint<64> = 0;" compact;
  assert_contains "alpha corresponding move"
    "const ws_dst_alpha__1: Uint<64> = ws_src_alpha;" compact;
  assert_contains "beta corresponding move"
    "const ws_dst_beta__1: Uint<64> = ws_src_beta;" compact;
  assert_contains "disclosure uses moved alpha"
    "current_count = disclose(ws_dst_alpha__1);" compact

let test_midnight_move_corresponding_missing_group_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MOVE-CORRESPONDING-MISSING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-DST.
   05 ALPHA PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE CORRESPONDING WS-SRC TO WS-DST.

END CONTRACT MOVE-CORRESPONDING-MISSING.
|}
  in
  let program =
    parse_source ~filename:"move_corresponding_missing.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-CORRESPONDING-001" ir.diagnostics

let test_midnight_move_corresponding_to_ledger_requires_disclosure _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MOVE-CORRESPONDING-LEDGER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-SRC.
   05 ALPHA PIC 9 VALUE 7.
LEDGER-STORAGE SECTION.
01 LEDGER-DST.
   05 ALPHA PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE CORRESPONDING WS-SRC TO LEDGER-DST.

END CONTRACT MOVE-CORRESPONDING-LEDGER.
|}
  in
  let program =
    parse_source ~filename:"move_corresponding_ledger.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-DISCLOSURE-001" ir.diagnostics

let test_midnight_move_corresponding_to_ledger_with_disclosure_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MOVE-CORRESPONDING-LEDGER-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-SRC.
   05 ALPHA PIC 9 VALUE 7.
   05 BETA  PIC 9 VALUE 11.
   05 GAMMA PIC 9 VALUE 13.
LEDGER-STORAGE SECTION.
01 LEDGER-DST.
   05 ALPHA PIC 9 VALUE 0.
   05 BETA  PIC 9 VALUE 0.
   05 OMEGA PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE CORRESPONDING WS-SRC TO LEDGER-DST WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT MOVE-CORRESPONDING-LEDGER-DISCLOSURE.
|}
  in
  let program =
    parse_source
      ~filename:"move_corresponding_ledger_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "MOVE CORRESPONDING WITH DISCLOSURE to ledger should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "alpha corresponding ledger disclosure"
    "ledger_dst_alpha = disclose(ws_src_alpha);" compact;
  assert_contains "beta corresponding ledger disclosure"
    "ledger_dst_beta = disclose(ws_src_beta);" compact;
  assert_not_contains "non-matching ledger field is not written"
    "ledger_dst_omega = disclose" compact

let test_midnight_compute_then_disclose_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. COMPUTE-THEN-DISCLOSE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NEXT-COUNT PIC 9.

LEDGER-STORAGE SECTION.
01 COUNTER-STATE.
    05 CURRENT-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 COUNTER-INPUTS.
    05 DELTA PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT BUMP USING DELTA.
    COMPUTE NEXT-COUNT = CURRENT-COUNT + DELTA.
    MOVE NEXT-COUNT TO CURRENT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT COMPUTE-THEN-DISCLOSE.
|}
  in
  let program = parse_source ~filename:"compute_then_disclose.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "compute should not produce diagnostics" (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "compute assignment"
    "const next_count: Uint<64> = (current_count + delta);" compact;
  assert_contains "computed disclosure"
    "current_count = disclose(next_count);" compact

let test_midnight_repeated_local_assignment_uses_ssa_bindings _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. REPEATED-LOCAL-ASSIGNMENT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NEXT-COUNT PIC 9.

LEDGER-STORAGE SECTION.
01 COUNTER-STATE.
    05 CURRENT-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 COUNTER-INPUTS.
    05 DELTA PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT BUMP USING DELTA.
    COMPUTE NEXT-COUNT = CURRENT-COUNT + DELTA.
    COMPUTE NEXT-COUNT = NEXT-COUNT + 1.
    MOVE NEXT-COUNT TO CURRENT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT REPEATED-LOCAL-ASSIGNMENT.
|}
  in
  let program =
    parse_source ~filename:"repeated_local_assignment.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "repeated local assignment should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first local binding"
    "const next_count: Uint<64> = (current_count + delta);" compact;
  assert_contains "second local binding is SSA renamed"
    "const next_count__1: Uint<64> = (next_count + 1);" compact;
  assert_contains "disclosure uses latest binding"
    "current_count = disclose(next_count__1);" compact;
  assert_bool "renderer should not emit local reassignment"
    (not
       (try
          ignore
            (Str.search_forward (Str.regexp_string "next_count =") compact 0);
          true
       with Not_found -> false))

let test_midnight_add_subtract_then_disclose_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. ADD-SUBTRACT-THEN-DISCLOSE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NEXT-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 COUNTER-STATE.
    05 CURRENT-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 COUNTER-INPUTS.
    05 DELTA PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT BUMP USING DELTA.
    ADD DELTA TO NEXT-COUNT.
    SUBTRACT 1 FROM NEXT-COUNT.
    MOVE NEXT-COUNT TO CURRENT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT ADD-SUBTRACT-THEN-DISCLOSE.
|}
  in
  let program =
    parse_source ~filename:"add_subtract_then_disclose.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "add/subtract should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "initial local binding"
    "const next_count: Uint<64> = 0;" compact;
  assert_contains "add binding"
    "const next_count__1: Uint<64> = (next_count + delta);" compact;
  assert_contains "subtract binding"
    "const next_count__2: Uint<64> = (next_count__1 - 1);" compact;
  assert_contains "disclosure uses subtract result"
    "current_count = disclose(next_count__2);" compact

let test_midnight_arithmetic_size_error_handlers_are_diagnostic _ =
  let cases =
    [
      ( "compute_size_error.cabol",
        "COMPUTE NEXT-COUNT = CURRENT-COUNT + DELTA\n\
        \    ON SIZE ERROR\n\
        \        MOVE 0 TO NEXT-COUNT\n\
        \    END-COMPUTE." );
      ( "add_size_error.cabol",
        "ADD DELTA TO NEXT-COUNT\n\
        \    ON SIZE ERROR\n\
        \        MOVE 0 TO NEXT-COUNT\n\
        \    END-ADD." );
      ( "subtract_size_error.cabol",
        "SUBTRACT DELTA FROM NEXT-COUNT\n\
        \    NOT ON SIZE ERROR\n\
        \        MOVE NEXT-COUNT TO CURRENT-COUNT WITH DISCLOSURE\n\
        \    END-SUBTRACT." );
    ]
  in
  List.iter
    (fun (filename, arithmetic_stmt) ->
      let source =
        Printf.sprintf
          {|
IDENTIFICATION DIVISION.
CONTRACT-ID. ARITHMETIC-SIZE-HANDLER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NEXT-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 COUNTER-STATE.
    05 CURRENT-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 COUNTER-INPUTS.
    05 DELTA PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT BUMP USING DELTA.
    %s
    EXIT-CIRCUIT.

END CONTRACT ARITHMETIC-SIZE-HANDLER.
|}
          arithmetic_stmt
      in
      let program = parse_source ~filename source in
      let ir = Cabol_midnight.Midnight_ir.lower_program program in
      assert_has_diagnostic "MIDNIGHT-ARITH-001" ir.diagnostics;
      assert_bool
        (filename ^ " should not use generic lowerer unsupported")
        (not
           (List.exists
              (fun (diag : Cabol_midnight.Midnight_ir.diagnostic) ->
                diag.code = "MIDNIGHT-LOWER-UNSUPPORTED")
              ir.diagnostics)))
    cases

let test_midnight_dynamic_loop_arithmetic_size_handlers_are_diagnostic _ =
  let cases =
    [
      ( "dynamic_compute_size_error.cabol",
        "COMPUTE NEXT-COUNT = NEXT-COUNT + 1\n\
        \            ON SIZE ERROR\n\
        \                MOVE 0 TO NEXT-COUNT\n\
        \            END-COMPUTE" );
      ( "dynamic_add_size_error.cabol",
        "ADD 1 TO NEXT-COUNT\n\
        \            ON SIZE ERROR\n\
        \                MOVE 0 TO NEXT-COUNT\n\
        \            END-ADD" );
      ( "dynamic_subtract_size_error.cabol",
        "SUBTRACT 1 FROM NEXT-COUNT\n\
        \            NOT ON SIZE ERROR\n\
        \                MOVE NEXT-COUNT TO NEXT-COUNT\n\
        \            END-SUBTRACT" );
    ]
  in
  List.iter
    (fun (filename, arithmetic_stmt) ->
      let source =
        Printf.sprintf
          {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DYNAMIC-ARITHMETIC-SIZE-HANDLER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 NEXT-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 COUNTER-INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT BUMP USING LIMIT.
    PERFORM UNTIL I > LIMIT
        %s
        ADD 1 TO I
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT DYNAMIC-ARITHMETIC-SIZE-HANDLER.
|}
          arithmetic_stmt
      in
      let program = parse_source ~filename source in
      let ir = Cabol_midnight.Midnight_ir.lower_program program in
      assert_has_diagnostic "MIDNIGHT-ARITH-001" ir.diagnostics;
      assert_bool
        (filename ^ " should not use generic dynamic loop diagnostic")
        (not
           (List.exists
              (fun (diag : Cabol_midnight.Midnight_ir.diagnostic) ->
                diag.code = "MIDNIGHT-PERFORM-006")
              ir.diagnostics)))
    cases

let test_midnight_add_to_ledger_requires_disclosure _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. ADD-LEDGER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 COUNTER-STATE.
    05 CURRENT-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT BUMP.
    ADD 1 TO CURRENT-COUNT.
    EXIT-CIRCUIT.

END CONTRACT ADD-LEDGER.
|}
  in
  let program = parse_source ~filename:"add_ledger.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-DISCLOSURE-001" ir.diagnostics

let test_midnight_set_then_disclose_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SET-THEN-DISCLOSE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NEXT-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 COUNTER-STATE.
    05 CURRENT-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT BUMP.
    SET NEXT-COUNT TO 2.
    MOVE NEXT-COUNT TO CURRENT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT SET-THEN-DISCLOSE.
|}
  in
  let program = parse_source ~filename:"set_then_disclose.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "set should not produce diagnostics" (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "initial local binding"
    "const next_count: Uint<64> = 0;" compact;
  assert_contains "set binding is SSA renamed"
    "const next_count__1: Uint<64> = 2;" compact;
  assert_contains "set disclosure uses latest binding"
    "current_count = disclose(next_count__1);" compact

let test_midnight_set_condition_then_disclose_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SET-CONDITION-THEN-DISCLOSE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 LOCAL-STATUS PIC 9 VALUE 0.
   88 STATUS-READY VALUE 1.

LEDGER-STORAGE SECTION.
01 BOARD-STATE.
    05 BOARD-STATUS PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT MARK-READY.
    SET STATUS-READY TO TRUE.
    MOVE LOCAL-STATUS TO BOARD-STATUS WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT SET-CONDITION-THEN-DISCLOSE.
|}
  in
  let program =
    parse_source ~filename:"set_condition_then_disclose.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "condition-name set should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "condition-name set writes associated field"
    "const local_status__1: Uint<64> = 1;" compact;
  assert_contains "condition-name disclosure uses latest binding"
    "board_status = disclose(local_status__1);" compact

let test_midnight_set_to_ledger_requires_disclosure _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SET-LEDGER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 COUNTER-STATE.
    05 CURRENT-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT BUMP.
    SET CURRENT-COUNT TO 2.
    EXIT-CIRCUIT.

END CONTRACT SET-LEDGER.
|}
  in
  let program = parse_source ~filename:"set_ledger.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-DISCLOSURE-001" ir.diagnostics

let test_midnight_evaluate_lowers_to_nested_ifs _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. EVALUATE-LOWERS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 COUNTER-STATE.
    05 CURRENT-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
    05 MODE-IN PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING MODE-IN.
    EVALUATE MODE-IN
        WHEN 1
            MOVE 10 TO CURRENT-COUNT WITH DISCLOSURE
        WHEN 2 THRU 4
            MOVE 20 TO CURRENT-COUNT WITH DISCLOSURE
        WHEN MODE-IN IS GREATER THAN 4
            MOVE 30 TO CURRENT-COUNT WITH DISCLOSURE
        WHEN OTHER
            MOVE 40 TO CURRENT-COUNT WITH DISCLOSURE
    END-EVALUATE.
    EXIT-CIRCUIT.

END CONTRACT EVALUATE-LOWERS.
|}
  in
  let program = parse_source ~filename:"evaluate_lowers.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "evaluate should not produce diagnostics" (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "value when lowers"
    "if (mode_in == 1) {" compact;
  assert_contains "range when lowers"
    "if ((mode_in >= 2 && mode_in <= 4)) {" compact;
  assert_contains "condition when lowers"
    "if (mode_in > 4) {" compact;
  assert_contains "first branch discloses"
    "current_count = disclose(10);" compact;
  assert_contains "other branch discloses"
    "current_count = disclose(40);" compact

let test_midnight_source_evaluate_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. EVALUATE-DIRECT-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 RESULT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
    05 MODE-IN PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING MODE-IN.
    EVALUATE MODE-IN
        WHEN 1
            MOVE 10 TO RESULT-VALUE
        WHEN 2 THRU 4
            MOVE 20 TO RESULT-VALUE
        WHEN MODE-IN IS GREATER THAN 4
            MOVE 30 TO RESULT-VALUE
        WHEN OTHER
            MOVE 40 TO RESULT-VALUE
    END-EVALUATE.
    GOBACK RETURNING RESULT-VALUE.

END CONTRACT EVALUATE-DIRECT-HANDOFF.
|}
  in
  let program = parse_source ~filename:"evaluate_direct_handoff.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source EVALUATE direct handoff returns public integer"
    "export pure circuit run(mode_in: Uint<64>): Uint<64>" compact;
  assert_contains "source EVALUATE direct handoff lowers first branch"
    "if (mode_in == 1) {" compact;
  assert_contains "source EVALUATE direct handoff lowers range branch"
    "if ((mode_in >= 2 && mode_in <= 4)) {" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source EVALUATE direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source EVALUATE direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source EVALUATE direct plan records branch operations"
    {|"op": "if"|} direct_plan;
  assert_contains "source EVALUATE direct plan records comparison expressions"
    {|"kind": "binary-op"|} direct_plan;
  assert_not_contains "source EVALUATE direct plan has no expression fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source EVALUATE direct plan has no branch blocker"
    "unsupported-if-condition-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source EVALUATE raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source EVALUATE raw artifact keeps branch opcode"
    "encode.branch" direct_raw_artifact;
  assert_contains "source EVALUATE raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact

let test_midnight_evaluate_matching_lowers_to_tag_dispatch _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. EVALUATE-MATCHING-LOWERS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 FIELD-BYTES PIC X(2).
01 FIELD-NUM PIC 9.

LEDGER-STORAGE SECTION.
01 OUT-NUM PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
    05 RAW-DATUM USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING RAW-DATUM.
    EVALUATE MATCHING RAW-DATUM
        WHEN CONSTR 0 (FIELD-BYTES, FIELD-NUM)
            MOVE FIELD-NUM TO OUT-NUM WITH DISCLOSURE
        WHEN CONSTR 1 (_, FIELD-NUM)
            MOVE 9 TO OUT-NUM WITH DISCLOSURE
        WHEN OTHER
            REJECT-TRANSACTION
                BECAUSE "BAD CONSTR"
                CODE "EM-OTHER"
    END-EVALUATE.
    EXIT-CIRCUIT.

END CONTRACT EVALUATE-MATCHING-LOWERS.
|}
  in
  let program = parse_source ~filename:"evaluate_matching_lowers.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "evaluate matching should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "constr tag branch"
    "if (data_constr_tag(raw_datum) == 0) {" compact;
  assert_contains "bytes field bind"
    "const field_bytes: Bytes<2> = data_constr_field_bytes(raw_datum, 0);"
    compact;
  assert_contains "integer field bind"
    "const field_num: Uint<64> = data_constr_field_int(raw_datum, 1);"
    compact;
  assert_contains "matching branch disclosure"
    "out_num = disclose(field_num);" compact;
  assert_contains "underscore skips first field"
    "data_constr_field_int(raw_datum, 1)" compact;
  assert_contains "when other rejection"
    "assert(false, \"EM-OTHER: BAD CONSTR\");" compact

let test_midnight_source_evaluate_matching_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. EVALUATE-MATCHING-DIRECT-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 FIELD-BYTES PIC X(2).
01 RESULT-BYTES PIC X(2) VALUE "NO".

LINKAGE SECTION.
01 RUN-INPUTS.
    05 RAW-DATUM USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING RAW-DATUM.
    EVALUATE MATCHING RAW-DATUM
        WHEN CONSTR 0 (FIELD-BYTES)
            MOVE FIELD-BYTES TO RESULT-BYTES
        WHEN OTHER
            MOVE "NO" TO RESULT-BYTES
    END-EVALUATE.
    GOBACK RETURNING RESULT-BYTES.

END CONTRACT EVALUATE-MATCHING-DIRECT-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"evaluate_matching_direct_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source evaluate matching direct handoff checks tag"
    "if (data_constr_tag(raw_datum) == 0) {" compact;
  assert_contains "source evaluate matching extracts target-width bytes"
    "const field_bytes: Bytes<2> = data_constr_field_bytes(raw_datum, 0);"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source evaluate matching direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source evaluate matching direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source evaluate matching direct plan preserves data helper"
    {|"functionName": "data_constr_field_bytes"|} direct_plan;
  assert_contains "source evaluate matching direct plan keeps target byte width"
    {|"resultType": "Bytes<2>"|} direct_plan;
  assert_contains "source evaluate matching direct plan records branch"
    {|"op": "if"|} direct_plan;
  assert_not_contains "source evaluate matching direct plan has no type blocker"
    "unsupported-assignment-type" direct_plan;
  assert_not_contains "source evaluate matching direct plan avoids fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source evaluate matching raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source evaluate matching raw artifact keeps data opcode"
    "encode.expr.data-constr-call" direct_raw_artifact;
  assert_contains "source evaluate matching raw artifact keeps target byte width"
    {|"expressionType": "Bytes<2>"|} direct_raw_artifact

let test_midnight_evaluate_matching_without_other_rejects _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. EVALUATE-MATCHING-NO-OTHER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LINKAGE SECTION.
01 RUN-INPUTS.
    05 RAW-DATUM USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING RAW-DATUM.
    EVALUATE MATCHING RAW-DATUM
        WHEN CONSTR 0 ()
            DISPLAY "ZERO"
    END-EVALUATE.
    EXIT-CIRCUIT.

END CONTRACT EVALUATE-MATCHING-NO-OTHER.
|}
  in
  let program = parse_source ~filename:"evaluate_matching_no_other.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "evaluate matching without OTHER should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "no-match rejection"
    "assert(false, \"EM-NO-MATCH: EVALUATE MATCHING no arm matched\");"
    compact

let test_midnight_data_constr_calls_lower_to_compact_expressions _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DATA-CONSTR-CALLS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-DATA USAGE DATA.
01 FIELD-TAG PIC 9.
01 FIELD-BYTES PIC X(2).
01 FIELD-NUM PIC 9.

LEDGER-STORAGE SECTION.
01 OUT-NUM PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
    05 RAW-DATUM USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING RAW-DATUM.
    CALL "data-constr-tag" USING RAW-DATUM
        RETURNING FIELD-TAG.
    CALL "data-constr-field-bytes" USING RAW-DATUM 0
        RETURNING FIELD-BYTES.
    CALL "data-constr-field-data" USING RAW-DATUM 1
        RETURNING WS-DATA.
    CALL "data-constr-field-int" USING WS-DATA 0
        RETURNING FIELD-NUM.
    MOVE FIELD-NUM TO OUT-NUM WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT DATA-CONSTR-CALLS.
|}
  in
  let program = parse_source ~filename:"data_constr_calls.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "data-constr calls should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "tag call lowers to const"
    "const field_tag: Uint<64> = data_constr_tag(raw_datum);" compact;
  assert_contains "bytes field call lowers to const"
    "const field_bytes: Bytes<2> = data_constr_field_bytes(raw_datum, 0);"
    compact;
  assert_contains "data field call lowers to const"
    "const ws_data: Field = data_constr_field_data(raw_datum, 1);"
    compact;
  assert_contains "integer field call lowers to const"
    "const field_num: Uint<64> = data_constr_field_int(ws_data, 0);"
    compact;
  assert_contains "disclosure uses extracted integer"
    "out_num = disclose(field_num);" compact;
  assert_not_contains "data-constr helpers are not witness callbacks"
    "witness data_constr" compact

let test_midnight_data_constr_call_requires_returning _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DATA-CONSTR-CALL-NO-RETURNING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LINKAGE SECTION.
01 RUN-INPUTS.
    05 RAW-DATUM USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING RAW-DATUM.
    CALL "data-constr-tag" USING RAW-DATUM.
    EXIT-CIRCUIT.

END CONTRACT DATA-CONSTR-CALL-NO-RETURNING.
|}
  in
  let program = parse_source ~filename:"data_constr_call_no_returning.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-DATA-CONSTR-001" ir.diagnostics

let test_midnight_data_constr_call_requires_literal_index _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DATA-CONSTR-CALL-DYNAMIC-INDEX.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 FIELD-NUM PIC 9.
01 IDX PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
    05 RAW-DATUM USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING RAW-DATUM.
    CALL "data-constr-field-int" USING RAW-DATUM IDX
        RETURNING FIELD-NUM.
    EXIT-CIRCUIT.

END CONTRACT DATA-CONSTR-CALL-DYNAMIC-INDEX.
|}
  in
  let program = parse_source ~filename:"data_constr_call_dynamic_index.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-DATA-CONSTR-001" ir.diagnostics

let test_midnight_private_evaluate_matching_ledger_write_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PRIVATE-EVALUATE-MATCHING-LEDGER-WRITE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BOARD-STATUS PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
77 SECRET-DATA USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    EVALUATE MATCHING SECRET-DATA
        WHEN CONSTR 0 ()
            MOVE 1 TO BOARD-STATUS WITH DISCLOSURE
        WHEN OTHER
            MOVE 0 TO BOARD-STATUS WITH DISCLOSURE
    END-EVALUATE.
    EXIT-CIRCUIT.

END CONTRACT PRIVATE-EVALUATE-MATCHING-LEDGER-WRITE.
|}
  in
  let program =
    parse_source ~filename:"private_evaluate_matching_ledger.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PRIVACY-002" ir.diagnostics

let test_midnight_private_evaluate_ledger_write_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PRIVATE-EVALUATE-LEDGER-WRITE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BOARD-STATE.
    05 BOARD-STATUS PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 SECRET-FLAG PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    EVALUATE SECRET-FLAG
        WHEN 1
            MOVE 1 TO BOARD-STATUS WITH DISCLOSURE
        WHEN OTHER
            MOVE 0 TO BOARD-STATUS WITH DISCLOSURE
    END-EVALUATE.
    EXIT-CIRCUIT.

END CONTRACT PRIVATE-EVALUATE-LEDGER-WRITE.
|}
  in
  let program =
    parse_source ~filename:"private_evaluate_ledger_write.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PRIVACY-002" ir.diagnostics

let test_midnight_rejects_bytes_arithmetic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BYTES-ARITHMETIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 BYTE-BUFFER PIC X(4) VALUE "abcd".
01 NEXT-COUNT  PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    COMPUTE NEXT-COUNT = BYTE-BUFFER + 1.
    EXIT-CIRCUIT.

END CONTRACT BYTES-ARITHMETIC.
|}
  in
  let program = parse_source ~filename:"bytes_arithmetic.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TYPE-003" ir.diagnostics

let test_midnight_compute_to_ledger_requires_disclosure _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. COMPUTE-LEDGER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 COUNTER-STATE.
    05 CURRENT-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT BUMP.
    COMPUTE CURRENT-COUNT = CURRENT-COUNT + 1.
    EXIT-CIRCUIT.

END CONTRACT COMPUTE-LEDGER.
|}
  in
  let program = parse_source ~filename:"compute_ledger.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-DISCLOSURE-001" ir.diagnostics

let test_midnight_missing_disclosure_is_diagnostic _ =
  let program =
    parse_source ~filename:"missing_disclosure.cabol" missing_disclosure_source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-DISCLOSURE-001" ir.diagnostics

let test_midnight_reversed_disclose_form_is_parse_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. REVERSED-DISCLOSE-FORM.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01  BOARD-STATE.
    05 CURRENT-MESSAGE PIC X(64).

LINKAGE SECTION.
01  POST-INPUTS.
    05 PASSING-MESSAGE PIC X(64).

PROCEDURE DIVISION.
ENTRY-POINT POST USING PASSING-MESSAGE.
    DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE.
    EXIT-CIRCUIT.

END CONTRACT REVERSED-DISCLOSE-FORM.
|}
  in
  match
    Cabol_parser.Parse.parse_string ~filename:"reversed_disclose.cabol"
      source
  with
  | Ok _ -> assert_failure "reversed DISCLOSE FROM form should not parse"
  | Error err ->
      assert_contains "reversed disclose has targeted diagnostic"
        "DISCLOSE target FROM source is invalid" err.message;
      assert_contains "reversed disclose suggests DISCLOSE TO"
        "DISCLOSE source TO target" err.message;
      assert_contains "reversed disclose suggests MOVE WITH DISCLOSURE"
        "MOVE source TO target WITH DISCLOSURE" err.message

let test_midnight_ir_errors_skip_toolchain _ =
  let program =
    parse_source ~filename:"missing_disclosure.cabol" missing_disclosure_source
  in
  let dir = make_temp_dir "cabol_midnight_invalid_test" in
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~output_dir:dir program
  in
  assert_bool "backend result should have errors"
    (Cabol_midnight.Backend.has_errors result);
  assert_has_diagnostic "MIDNIGHT-DISCLOSURE-001" result.diagnostics;
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-SKIPPED" result.diagnostics;
  assert_bool "IR artifact exists for invalid source"
    (Sys.file_exists (Filename.concat dir "contract.midnight-ir.json"));
  assert_bool "diagnostics artifact exists for invalid source"
    (Sys.file_exists (Filename.concat dir "diagnostics.json"));
  let manifest_path = Filename.concat dir "contract.midnight-artifacts.json" in
  assert_bool "artifact manifest exists for invalid source"
    (Sys.file_exists manifest_path);
  let manifest = read_file manifest_path in
  assert_contains "manifest skipped toolchain status"
    {|"status": "skipped-ir-errors"|} manifest;
  assert_contains "manifest records one error" {|"errors": 1|} manifest

let test_midnight_lowering_reports_missing_entry_arg _ =
  let program =
    parse_source ~filename:"undeclared_entry_arg.cabol"
      undeclared_entry_arg_source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-ENTRY-ARG-001" ir.diagnostics

let test_midnight_entry_arg_must_be_linkage _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. ENTRY-ARG-WORKING-STORAGE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 LOCAL-ARG PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LOCAL-ARG.
    EXIT-CIRCUIT.

END CONTRACT ENTRY-ARG-WORKING-STORAGE.
|}
  in
  let program =
    parse_source ~filename:"entry_arg_working_storage.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-ENTRY-ARG-002" ir.diagnostics

let test_midnight_backend_includes_frontend_validation_errors _ =
  let program =
    parse_source ~filename:"undeclared_entry_arg.cabol"
      undeclared_entry_arg_source
  in
  let dir = make_temp_dir "cabol_midnight_frontend_invalid_test" in
  let result =
    Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
      ~output_dir:dir program
  in
  assert_bool "backend result should have errors"
    (Cabol_midnight.Backend.has_errors result);
  assert_has_diagnostic "TARGET014" result.diagnostics;
  assert_has_diagnostic "MIDNIGHT-ENTRY-ARG-001" result.diagnostics;
  assert_has_diagnostic "MIDNIGHT-TOOLCHAIN-SKIPPED" result.diagnostics;
  assert_bool "diagnostics artifact exists for frontend-invalid source"
    (Sys.file_exists (Filename.concat dir "diagnostics.json"))

let test_midnight_witness_arguments_are_typed_in_compact _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. TYPED-WITNESS-ARGS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DOMAIN-SEPARATOR OCTET-VECTOR LENGTH 10 VALUE "bboard:pk:".
01 REQUEST-COUNT    PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 DERIVED-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    CALL "DERIVE-WITNESS" USING DOMAIN-SEPARATOR REQUEST-COUNT
        RETURNING DERIVED-KEY.
    EXIT-CIRCUIT.

END CONTRACT TYPED-WITNESS-ARGS.
|}
  in
  let program = parse_source ~filename:"typed_witness_args.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "lowering should not produce diagnostics" (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "typed witness args"
    "witness derive_witness(arg0: Bytes<10>, arg1: Uint<64>): Bytes<32>;"
    compact

let test_midnight_witness_returning_ledger_requires_disclosure _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. WITNESS-RETURNING-LEDGER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 OUT-KEY OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    CALL "GET-LOCAL-WITNESS" RETURNING OUT-KEY.
    EXIT-CIRCUIT.

END CONTRACT WITNESS-RETURNING-LEDGER.
|}
  in
  let program =
    parse_source ~filename:"witness_returning_ledger.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-DISCLOSURE-001" ir.diagnostics

let test_midnight_inconsistent_witness_signature_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INCONSISTENT-WITNESS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 BYTES-ARG  OCTET-VECTOR LENGTH 4 VALUE "abcd".
01 NUMBER-ARG PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 DERIVED-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT READ-BYTES.
    CALL "READ-WITNESS" USING BYTES-ARG RETURNING DERIVED-KEY.
    EXIT-CIRCUIT.

ENTRY-POINT READ-NUMBER.
    CALL "READ-WITNESS" USING NUMBER-ARG RETURNING DERIVED-KEY.
    EXIT-CIRCUIT.

END CONTRACT INCONSISTENT-WITNESS.
|}
  in
  let program = parse_source ~filename:"inconsistent_witness.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-WITNESS-001" ir.diagnostics

let test_midnight_display_witness_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DISPLAY-WITNESS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WITNESS-STORAGE SECTION.
01  LOCAL-SECRETS.
    05 SECRET-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT LEAK-SECRET.
    DISPLAY SECRET-KEY.
    EXIT-CIRCUIT.

END CONTRACT DISPLAY-WITNESS.
|}
  in
  let program = parse_source ~filename:"display_witness.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PRIVACY-001" ir.diagnostics

let test_midnight_private_condition_ledger_write_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PRIVATE-CONDITION-LEDGER-WRITE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BOARD-STATE.
    05 BOARD-STATUS PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 SECRET-FLAG PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    IF SECRET-FLAG IS EQUAL TO 1
        MOVE 1 TO BOARD-STATUS WITH DISCLOSURE
    END-IF.
    EXIT-CIRCUIT.

END CONTRACT PRIVATE-CONDITION-LEDGER-WRITE.
|}
  in
  let program =
    parse_source ~filename:"private_condition_ledger_write.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PRIVACY-002" ir.diagnostics

let test_midnight_overwide_literal_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. OVERWIDE-LITERAL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01  BOARD-STATE.
    05 CURRENT-MESSAGE PIC X(4).

PROCEDURE DIVISION.
ENTRY-POINT POST-MESSAGE.
    MOVE "abcdef" TO CURRENT-MESSAGE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT OVERWIDE-LITERAL.
|}
  in
  let program = parse_source ~filename:"overwide_literal.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-SIZE-001" ir.diagnostics

let test_midnight_rejects_integer_to_bytes_move _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INTEGER-TO-BYTES.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01  BOARD-STATE.
    05 CURRENT-MESSAGE PIC X(4).

PROCEDURE DIVISION.
ENTRY-POINT POST-MESSAGE.
    MOVE 0 TO CURRENT-MESSAGE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT INTEGER-TO-BYTES.
|}
  in
  let program = parse_source ~filename:"integer_to_bytes.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TYPE-002" ir.diagnostics

let test_midnight_rejects_bytes_to_integer_move _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. BYTES-TO-INTEGER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01  BOARD-STATE.
    05 BOARD-STATUS PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT POST-MESSAGE.
    MOVE "abc" TO BOARD-STATUS WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT BYTES-TO-INTEGER.
|}
  in
  let program = parse_source ~filename:"bytes_to_integer.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TYPE-002" ir.diagnostics

let test_midnight_field_usage_requires_field_pic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FIELD-USAGE-BAD-PIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 BAD-BYTES PIC X(32) USAGE IS ZK-FIELD-ELEMENT.
01 BAD-WIDTH PIC 9(32) USAGE IS COMPUTATIONAL-X.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    EXIT-CIRCUIT.

END CONTRACT FIELD-USAGE-BAD-PIC.
|}
  in
  let program = parse_source ~filename:"field_usage_bad_pic.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TYPE-004" ir.diagnostics

let test_midnight_octet_vector_usage_requires_byte_pic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. OCTET-VECTOR-BAD-PIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 BAD-NUMERIC PIC 9(32) USAGE IS OCTET-VECTOR.
01 BAD-MISSING-PIC USAGE IS OCTET-VECTOR.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    EXIT-CIRCUIT.

END CONTRACT OCTET-VECTOR-BAD-PIC.
|}
  in
  let program = parse_source ~filename:"octet_vector_bad_pic.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TYPE-005" ir.diagnostics

let test_midnight_rejects_mixed_zk_storage_sugar _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. MIXED-ZK-STORAGE-SUGAR.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 BAD-BYTES OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT.
01 BAD-SCALAR ZK-FIELD-ELEMENT USAGE IS OCTET-VECTOR.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    EXIT-CIRCUIT.

END CONTRACT MIXED-ZK-STORAGE-SUGAR.
|}
  in
  let program =
    parse_source ~filename:"mixed_zk_storage_sugar.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TYPE-004" ir.diagnostics;
  assert_has_diagnostic "MIDNIGHT-TYPE-005" ir.diagnostics

let test_midnight_zk_storage_sugar_rejects_non_zk_usage _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. ZK-STORAGE-SUGAR-DISPLAY-USAGE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 BAD-BYTES OCTET-VECTOR LENGTH 32 USAGE IS DISPLAY.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    EXIT-CIRCUIT.

END CONTRACT ZK-STORAGE-SUGAR-DISPLAY-USAGE.
|}
  in
  match
    Cabol_parser.Parse.parse_string
      ~filename:"zk_storage_sugar_display_usage.cabol"
      source
  with
  | Ok _ ->
      assert_failure
        "OCTET-VECTOR shorthand must not accept non-ZK USAGE clauses"
  | Error _ -> ()

let test_midnight_octet_vector_typo_is_targeted_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. OCTET-VECTOR-TYPO.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SECRET-KEY OCTET-ECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    EXIT-CIRCUIT.

END CONTRACT OCTET-VECTOR-TYPO.
|}
  in
  match
    Cabol_parser.Parse.parse_string ~filename:"octet_vector_typo.cabol"
      source
  with
  | Ok _ -> assert_failure "OCTET-ECTOR must remain invalid"
  | Error err ->
      assert_contains "typo diagnostic names bad spelling" "OCTET-ECTOR"
        err.message;
      assert_contains "typo diagnostic suggests valid spelling" "OCTET-VECTOR"
        err.message;
      assert_contains "typo diagnostic rejects alias" "not an alias" err.message

let test_midnight_persistent_hash_requires_bytes32_target _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. HASH-WRONG-TARGET.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DOMAIN-SEPARATOR OCTET-VECTOR LENGTH 10 VALUE "bboard:pk:".
01 HASH-AS-NUMBER   PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 SECRET-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
        TO HASH-AS-NUMBER.
    EXIT-CIRCUIT.

END CONTRACT HASH-WRONG-TARGET.
|}
  in
  let program = parse_source ~filename:"hash_wrong_target.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TYPE-001" ir.diagnostics

let test_midnight_persistent_hash_requires_arguments _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. HASH-NO-ARGS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DERIVED-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE FUNCTION PERSISTENT-HASH() TO DERIVED-KEY.
    EXIT-CIRCUIT.

END CONTRACT HASH-NO-ARGS.
|}
  in
  let program = parse_source ~filename:"hash_no_args.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-INTRINSIC-001" ir.diagnostics

let test_midnight_persistent_hash_requires_arguments_in_condition _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. HASH-NO-ARGS-CONDITION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    IF FUNCTION PERSISTENT-HASH()
        EXIT-CIRCUIT
    END-IF.
    EXIT-CIRCUIT.

END CONTRACT HASH-NO-ARGS-CONDITION.
|}
  in
  let program = parse_source ~filename:"hash_no_args_condition.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-INTRINSIC-001" ir.diagnostics

let test_midnight_persistent_hash_call_literal_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. HASH-CALL-LITERAL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DOMAIN-SEPARATOR OCTET-VECTOR LENGTH 10 VALUE "bboard:pk:".
01 DERIVED-KEY      OCTET-VECTOR LENGTH 32.

WITNESS-STORAGE SECTION.
01 SECRET-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    CALL "PERSISTENT-HASH" USING DOMAIN-SEPARATOR SECRET-KEY
        RETURNING DERIVED-KEY.
    EXIT-CIRCUIT.

END CONTRACT HASH-CALL-LITERAL.
|}
  in
  let program = parse_source ~filename:"hash_call_literal.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-INTRINSIC-001" ir.diagnostics

let test_midnight_persistent_hash_call_identifier_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. HASH-CALL-IDENTIFIER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DOMAIN-SEPARATOR OCTET-VECTOR LENGTH 10 VALUE "bboard:pk:".
01 DERIVED-KEY      OCTET-VECTOR LENGTH 32.

WITNESS-STORAGE SECTION.
01 SECRET-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    CALL PERSISTENT-HASH USING DOMAIN-SEPARATOR SECRET-KEY
        RETURNING DERIVED-KEY.
    EXIT-CIRCUIT.

END CONTRACT HASH-CALL-IDENTIFIER.
|}
  in
  let program = parse_source ~filename:"hash_call_identifier.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-INTRINSIC-001" ir.diagnostics

let test_midnight_get_local_witness_using_output_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GET-LOCAL-WITNESS-USING-OUTPUT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WITNESS-STORAGE SECTION.
01 SECRET-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    CALL "GET-LOCAL-WITNESS" USING SECRET-KEY.
    EXIT-CIRCUIT.

END CONTRACT GET-LOCAL-WITNESS-USING-OUTPUT.
|}
  in
  let program =
    parse_source ~filename:"get_local_witness_using_output.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-WITNESS-002" ir.diagnostics

let test_midnight_validate_is_cardano_only_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. VALIDATE-CARDANO-ONLY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    VALIDATE SIGNATURE OF REQUIRED-SIGNER.
    EXIT-CIRCUIT.

END CONTRACT VALIDATE-CARDANO-ONLY.
|}
  in
  let program =
    parse_source ~filename:"validate_cardano_only.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TARGET-001" ir.diagnostics

let test_midnight_assert_is_cardano_only_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. ASSERT-CARDANO-ONLY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 EXPECTED-VALUE PIC 9 VALUE 1.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    ASSERT MINTED-VALUE IS EXPECTED-VALUE.
    EXIT-CIRCUIT.

END CONTRACT ASSERT-CARDANO-ONLY.
|}
  in
  let program = parse_source ~filename:"assert_cardano_only.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TARGET-001" ir.diagnostics

let test_midnight_reject_is_cardano_only_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. REJECT-CARDANO-ONLY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    REJECT BECAUSE "CARDANO REJECT".
    EXIT-CIRCUIT.

END CONTRACT REJECT-CARDANO-ONLY.
|}
  in
  let program = parse_source ~filename:"reject_cardano_only.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TARGET-001" ir.diagnostics

let test_midnight_inspect_any_asset_is_cardano_only_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INSPECT-ANY-ASSET-CARDANO-ONLY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 POLICY-ID PIC X(28) VALUE "POLICY".
01 PASSING-TEXT PIC X(5) VALUE "HELLO".
01 CHAR-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    INSPECT PASSING-TEXT TALLYING CHAR-COUNT FOR ANY ASSET OF POLICY-ID.
    EXIT-CIRCUIT.

END CONTRACT INSPECT-ANY-ASSET-CARDANO-ONLY.
|}
  in
  let program =
    parse_source ~filename:"inspect_any_asset_cardano_only.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TARGET-001" ir.diagnostics

let test_midnight_static_inspect_tallying_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STATIC-INSPECT-TALLYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 TEXT-DATA PIC X(5) VALUE "ABABA".
01 NEEDLE    PIC X    VALUE "A".
01 CHAR-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    INSPECT TEXT-DATA TALLYING CHAR-COUNT FOR ALL NEEDLE.
    MOVE CHAR-COUNT TO OUT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT STATIC-INSPECT-TALLYING.
|}
  in
  let program = parse_source ~filename:"static_inspect_tallying.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static INSPECT TALLYING should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static tally count"
    "const char_count__1: Uint<64> = 3;" compact;
  assert_contains "tally disclosure"
    "out_count = disclose(char_count__1);" compact

let test_midnight_static_inspect_replacing_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STATIC-INSPECT-REPLACING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 TEXT-DATA PIC X(5) VALUE "ABABA".

LEDGER-STORAGE SECTION.
01 OUT-TEXT PIC X(5) VALUE SPACES.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    INSPECT TEXT-DATA REPLACING ALL "A" BY "X".
    MOVE TEXT-DATA TO OUT-TEXT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT STATIC-INSPECT-REPLACING.
|}
  in
  let program = parse_source ~filename:"static_inspect_replacing.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static INSPECT REPLACING should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static replacing result"
    "const text_data__1: Bytes<5> = pad(5, \"XBXBX\");" compact;
  assert_contains "replacing disclosure"
    "out_text = disclose(text_data__1);" compact

let test_midnight_inspect_after_exact_literal_move_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INSPECT-AFTER-LITERAL-MOVE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 TEXT-DATA PIC X(5) VALUE "ABABA".

LEDGER-STORAGE SECTION.
01 OUT-TEXT PIC X(5) VALUE SPACES.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE "BBBBB" TO TEXT-DATA.
    INSPECT TEXT-DATA REPLACING ALL "B" BY "C".
    MOVE TEXT-DATA TO OUT-TEXT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT INSPECT-AFTER-LITERAL-MOVE.
|}
  in
  let program =
    parse_source ~filename:"inspect_after_literal_move.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "INSPECT after exact literal MOVE should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "literal move result is replaced"
    "const text_data__2: Bytes<5> = pad(5, \"CCCCC\");" compact;
  assert_contains "literal move replacement disclosure"
    "out_text = disclose(text_data__2);" compact

let test_midnight_inspect_after_dynamic_move_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INSPECT-AFTER-DYNAMIC-MOVE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 TEXT-DATA PIC X(5) VALUE "ABABA".

LEDGER-STORAGE SECTION.
01 OUT-TEXT PIC X(5) VALUE SPACES.

LINKAGE SECTION.
01 RUN-INPUTS.
    05 PASSING-TEXT PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING PASSING-TEXT.
    MOVE PASSING-TEXT TO TEXT-DATA.
    INSPECT TEXT-DATA REPLACING ALL "B" BY "C".
    MOVE TEXT-DATA TO OUT-TEXT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT INSPECT-AFTER-DYNAMIC-MOVE.
|}
  in
  let program =
    parse_source ~filename:"inspect_after_dynamic_move.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime INSPECT REPLACING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime replacing checks bounded slices"
    "slice<1>(text_data__1, 0) == pad(1, \"B\")" compact;
  assert_contains "runtime replacing discloses rewritten text"
    "out_text = disclose(text_data__2);" compact

let test_midnight_inspect_runtime_replacing_leading_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INSPECT-RUNTIME-REPLACING-LEADING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 TEXT-DATA PIC X(5) VALUE "AAAAA".
01 SEARCH-BYTE PIC X VALUE "A".
01 REPLACEMENT-BYTE PIC X VALUE "Z".

LEDGER-STORAGE SECTION.
01 OUT-TEXT PIC X(5) VALUE SPACES.

LINKAGE SECTION.
01 RUN-INPUTS.
    05 PASSING-TEXT PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING PASSING-TEXT.
    MOVE PASSING-TEXT TO TEXT-DATA.
    INSPECT TEXT-DATA REPLACING LEADING SEARCH-BYTE BY REPLACEMENT-BYTE.
    MOVE TEXT-DATA TO OUT-TEXT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT INSPECT-RUNTIME-REPLACING-LEADING.
|}
  in
  let program =
    parse_source ~filename:"inspect_runtime_replacing_leading.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime INSPECT REPLACING LEADING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime leading replacing checks first slice"
    "slice<1>(text_data__1, 0) == search_byte" compact;
  assert_contains "runtime leading replacing can keep suffix"
    "slice<5>(text_data__1, 0)" compact;
  assert_contains "runtime leading replacing discloses rewritten text"
    "out_text = disclose(text_data__2);" compact

let test_midnight_source_inspect_replacing_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INSPECT-REPLACING-DIRECT-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 TEXT-DATA PIC X(5) VALUE SPACES.

LINKAGE SECTION.
01 RUN-INPUTS.
    05 PASSING-TEXT PIC X(5).
    05 SEARCH-BYTE PIC X.
    05 REPLACEMENT-BYTE PIC X.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING PASSING-TEXT SEARCH-BYTE REPLACEMENT-BYTE.
    MOVE PASSING-TEXT TO TEXT-DATA.
    INSPECT TEXT-DATA REPLACING ALL SEARCH-BYTE BY REPLACEMENT-BYTE.
    GOBACK RETURNING TEXT-DATA.

END CONTRACT INSPECT-REPLACING-DIRECT-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"inspect_replacing_direct_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source inspect replacing returns fixed bytes"
    "export pure circuit run(passing_text: Bytes<5>, search_byte: Bytes<1>, replacement_byte: Bytes<1>): Bytes<5>"
    compact;
  assert_contains "source inspect replacing checks bounded slice"
    "slice<1>(text_data__1, 0) == search_byte" compact;
  assert_contains "source inspect replacing reconstructs bytes"
    "replacement_byte" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source inspect replacing direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source inspect replacing direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source inspect replacing direct plan records slice nodes"
    {|"kind": "slice"|} direct_plan;
  assert_contains "source inspect replacing direct plan records concat nodes"
    {|"kind": "bytes-concat"|} direct_plan;
  assert_contains "source inspect replacing direct plan records conditionals"
    {|"kind": "conditional"|} direct_plan;
  assert_contains "source inspect replacing direct plan records binary ops"
    {|"kind": "binary-op"|} direct_plan;
  assert_not_contains "source inspect replacing direct plan has no expression fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source inspect replacing direct plan has no slice blocker"
    "unsupported-slice" direct_plan;
  assert_not_contains "source inspect replacing direct plan has no concat blocker"
    "unsupported-bytes-concat-component-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source inspect replacing raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source inspect replacing raw artifact keeps slice opcode"
    "encode.expr.slice" direct_raw_artifact;
  assert_contains "source inspect replacing raw artifact keeps concat opcode"
    "encode.expr.bytes-concat" direct_raw_artifact;
  assert_contains "source inspect replacing raw artifact keeps conditional opcode"
    "encode.expr.conditional" direct_raw_artifact;
  assert_contains "source inspect replacing raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact

let test_midnight_inspect_ledger_bytes_tallying_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INSPECT-LEDGER-BYTES-TALLYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NEEDLE PIC X VALUE "A".
01 CHAR-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 TEXT-DATA PIC X(5) VALUE "ABABA".
01 OUT-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    INSPECT TEXT-DATA TALLYING CHAR-COUNT FOR ALL NEEDLE.
    MOVE CHAR-COUNT TO OUT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT INSPECT-LEDGER-BYTES-TALLYING.
|}
  in
  let program =
    parse_source ~filename:"inspect_ledger_bytes_tallying.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime ledger INSPECT TALLYING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime ledger tally uses bounded slice"
    "slice<1>(text_data, 0) == needle" compact;
  assert_contains "runtime ledger tally disclosure"
    "out_count = disclose(char_count__1);" compact

let test_midnight_inspect_linkage_bytes_tallying_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INSPECT-LINKAGE-BYTES-TALLYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NEEDLE PIC X VALUE "A".
01 CHAR-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
    05 PASSING-TEXT PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING PASSING-TEXT.
    INSPECT PASSING-TEXT TALLYING CHAR-COUNT FOR ALL NEEDLE.
    MOVE CHAR-COUNT TO OUT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT INSPECT-LINKAGE-BYTES-TALLYING.
|}
  in
  let program =
    parse_source ~filename:"inspect_linkage_bytes_tallying.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime linkage INSPECT TALLYING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime linkage tally uses bounded slice"
    "slice<1>(passing_text, 0) == needle" compact;
  assert_contains "runtime linkage tally disclosure"
    "out_count = disclose(char_count__1);" compact

let test_midnight_source_inspect_tallying_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INSPECT-TALLYING-DIRECT-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 CHAR-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
    05 PASSING-TEXT PIC X(5).
    05 NEEDLE PIC X.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING PASSING-TEXT NEEDLE.
    INSPECT PASSING-TEXT TALLYING CHAR-COUNT FOR ALL NEEDLE.
    GOBACK RETURNING CHAR-COUNT.

END CONTRACT INSPECT-TALLYING-DIRECT-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"inspect_tallying_direct_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source inspect tallying returns public count"
    "export pure circuit run(passing_text: Bytes<5>, needle: Bytes<1>): Uint<64>"
    compact;
  assert_contains "source inspect tallying uses bounded slice"
    "slice<1>(passing_text, 0) == needle" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source inspect tallying direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source inspect tallying direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source inspect tallying direct plan records slice nodes"
    {|"kind": "slice"|} direct_plan;
  assert_contains "source inspect tallying direct plan records conditionals"
    {|"kind": "conditional"|} direct_plan;
  assert_contains "source inspect tallying direct plan records binary ops"
    {|"kind": "binary-op"|} direct_plan;
  assert_not_contains "source inspect tallying direct plan has no expression fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source inspect tallying direct plan has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source inspect tallying raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source inspect tallying raw artifact keeps slice opcode"
    "encode.expr.slice" direct_raw_artifact;
  assert_contains "source inspect tallying raw artifact keeps conditional opcode"
    "encode.expr.conditional" direct_raw_artifact;
  assert_contains "source inspect tallying raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact

let test_midnight_inspect_occurs_integer_tallying_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INSPECT-OCCURS-INTEGER-TALLYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 5 TIMES.
01 CHAR-COUNT PIC 9 VALUE 0.
01 NEEDLE PIC 9 VALUE 7.

LEDGER-STORAGE SECTION.
01 OUT-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 7 TO NUMS(1).
    MOVE 11 TO NUMS(2).
    MOVE 7 TO NUMS(3).
    MOVE 5 TO NUMS(4).
    MOVE 7 TO NUMS(5).
    INSPECT NUMS TALLYING CHAR-COUNT FOR ALL NEEDLE.
    MOVE CHAR-COUNT TO OUT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT INSPECT-OCCURS-INTEGER-TALLYING.
|}
  in
  let program =
    parse_source ~filename:"inspect_occurs_integer_tallying.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "materialized OCCURS INSPECT TALLYING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static OCCURS tally count is folded"
    "const char_count__1: Uint<64> = 3;" compact;
  assert_contains "static OCCURS tally disclosure"
    "out_count = disclose(char_count__1);" compact;
  assert_not_contains "static OCCURS tally avoids array access" "nums["
    compact

let test_midnight_inspect_occurs_runtime_materialized_tallying_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INSPECT-OCCURS-RUNTIME-MATERIALIZED-TALLYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 CHAR-COUNT PIC 9 VALUE 0.
01 NEEDLE PIC 9 VALUE 7.

LEDGER-STORAGE SECTION.
01 OUT-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-VALUE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-VALUE.
    MOVE 7 TO NUMS(1).
    MOVE INPUT-VALUE TO NUMS(2).
    MOVE 7 TO NUMS(3).
    INSPECT NUMS TALLYING CHAR-COUNT FOR ALL NEEDLE.
    MOVE CHAR-COUNT TO OUT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT INSPECT-OCCURS-RUNTIME-MATERIALIZED-TALLYING.
|}
  in
  let program =
    parse_source
      ~filename:"inspect_occurs_runtime_materialized_tallying.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime materialized OCCURS INSPECT should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime OCCURS tally checks materialized input"
    "input_value == needle" compact;
  assert_contains "runtime OCCURS tally disclosure"
    "out_count = disclose(char_count__1);" compact;
  assert_not_contains "runtime OCCURS tally avoids array access" "nums["
    compact

let test_midnight_inspect_replacing_width_change_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. INSPECT-REPLACING-WIDTH-CHANGE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 TEXT-DATA PIC X(5) VALUE "ABABA".

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    INSPECT TEXT-DATA REPLACING ALL "A" BY "XX".
    EXIT-CIRCUIT.

END CONTRACT INSPECT-REPLACING-WIDTH-CHANGE.
|}
  in
  let program =
    parse_source ~filename:"inspect_replacing_width_change.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-INSPECT-001" ir.diagnostics

let test_midnight_string_exact_width_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-EXACT-WIDTH.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 PART-B PIC X(3) VALUE "CDE".
01 JOINED PIC X(5).

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING PART-A DELIMITED BY SIZE
           PART-B DELIMITED BY SIZE
        INTO JOINED
    END-STRING.
    MOVE JOINED TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT STRING-EXACT-WIDTH.
|}
  in
  let program = parse_source ~filename:"string_exact_width.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "exact-width STRING should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "string bytes concat"
    "const joined: Bytes<5> = Bytes[...pad(2, \"AB\"), ...pad(3, \"CDE\")];"
    compact;
  assert_contains "string result disclosure"
    "out_value = disclose(joined);" compact

let test_midnight_source_string_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-DIRECT-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 PART-B PIC X(3) VALUE "CDE".
01 JOINED PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING PART-A DELIMITED BY SIZE
           PART-B DELIMITED BY SIZE
        INTO JOINED
    END-STRING.
    GOBACK RETURNING JOINED.

END CONTRACT STRING-DIRECT-HANDOFF.
|}
  in
  let program = parse_source ~filename:"string_direct_handoff.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source STRING returns fixed bytes"
    "export pure circuit run(): Bytes<5>" compact;
  assert_contains "source STRING renders bytes concat"
    "const joined: Bytes<5> = Bytes[...pad(2, \"AB\"), ...pad(3, \"CDE\")];"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source STRING direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source STRING direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source STRING direct plan records bytes concat"
    {|"kind": "bytes-concat"|} direct_plan;
  assert_contains "source STRING direct plan records padded byte literals"
    {|"kind": "pad-bytes-literal"|} direct_plan;
  assert_not_contains "source STRING direct plan has no expression fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source STRING direct plan has no concat blocker"
    "unsupported-bytes-concat-component-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source STRING raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source STRING raw artifact keeps concat opcode"
    "encode.expr.bytes-concat" direct_raw_artifact;
  assert_contains "source STRING raw artifact keeps pad opcode"
    "encode.expr.pad-bytes-literal" direct_raw_artifact

let test_midnight_source_runtime_string_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. RUNTIME-STRING-DIRECT-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB-CD".
01 JOINED PIC X(2).

LINKAGE SECTION.
01 INPUTS.
   05 DELIM PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING DELIM.
    STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED END-STRING.
    GOBACK RETURNING JOINED.

END CONTRACT RUNTIME-STRING-DIRECT-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"runtime_string_direct_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source runtime STRING returns fixed bytes"
    "export pure circuit run(delim: Bytes<1>): Bytes<2>" compact;
  assert_contains "source runtime STRING checks required delimiter"
    "slice<1>(source_value, 2) == delim" compact;
  assert_contains "source runtime STRING rejects wrong delimiter position"
    "assert(false, \"STRING-DELIMITER-RANGE: STRING delimiter DELIM must first occur at byte 2\");"
    compact;
  assert_contains "source runtime STRING slices fixed prefix"
    "const joined: Bytes<2> = slice<2>(source_value, 0);" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains
    "source runtime STRING direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source runtime STRING direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source runtime STRING direct plan records slice nodes"
    {|"kind": "slice"|} direct_plan;
  assert_contains "source runtime STRING direct plan records binary guards"
    {|"kind": "binary-op"|} direct_plan;
  assert_contains "source runtime STRING direct plan records unary guards"
    {|"kind": "unary-op"|} direct_plan;
  assert_contains "source runtime STRING direct plan records rejection operation"
    {|"op": "reject"|} direct_plan;
  assert_not_contains
    "source runtime STRING direct plan has no expression fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source runtime STRING direct plan has no slice blocker"
    "unsupported-slice" direct_plan;
  assert_not_contains "source runtime STRING direct plan has no binary blocker"
    "unsupported-binary" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source runtime STRING raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source runtime STRING raw artifact keeps slice opcode"
    "encode.expr.slice" direct_raw_artifact;
  assert_contains "source runtime STRING raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact;
  assert_contains "source runtime STRING raw artifact keeps unary opcode"
    "encode.expr.unary-op" direct_raw_artifact;
  assert_contains "source runtime STRING raw artifact keeps reject opcode"
    "encode.reject" direct_raw_artifact;
  assert_contains "source runtime STRING raw artifact keeps return opcode"
    "encode.return" direct_raw_artifact

let test_midnight_source_runtime_string_pointer_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-POINTER-DIRECT-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB-CD".
01 JOINED PIC X(5) VALUE "WXYZQ".
01 PTR PIC 9 VALUE 1.

LINKAGE SECTION.
01 INPUTS.
   05 DELIM PIC X(1).
   05 INPUT-PTR PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING DELIM INPUT-PTR.
    MOVE INPUT-PTR TO PTR.
    STRING SOURCE-VALUE DELIMITED BY DELIM
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    GOBACK RETURNING JOINED.

END CONTRACT STRING-POINTER-DIRECT-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"string_pointer_direct_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source runtime STRING POINTER returns fixed bytes"
    "export pure circuit run(delim: Bytes<1>, input_ptr: Uint<64>): Bytes<5>"
    compact;
  assert_contains "source runtime STRING POINTER copies runtime pointer"
    "const ptr__1: Uint<64> = input_ptr;" compact;
  assert_contains "source runtime STRING POINTER checks delimiter"
    "slice<1>(source_value, 2) == delim" compact;
  assert_contains "source runtime STRING POINTER checks pointer"
    "ptr__1 == 3" compact;
  assert_contains "source runtime STRING POINTER preserves target edges"
    "Bytes[...slice<2>(joined, 0), ...slice<2>(source_value, 0), ...slice<1>(joined, 4)]"
    compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains
    "source runtime STRING POINTER direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source runtime STRING POINTER direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source runtime STRING POINTER direct plan records slices"
    {|"kind": "slice"|} direct_plan;
  assert_contains "source runtime STRING POINTER direct plan records conditionals"
    {|"kind": "conditional"|} direct_plan;
  assert_contains "source runtime STRING POINTER direct plan records assignment"
    {|"op": "assign"|} direct_plan;
  assert_contains "source runtime STRING POINTER direct plan records rejection"
    {|"op": "reject"|} direct_plan;
  assert_not_contains
    "source runtime STRING POINTER direct plan has no expression fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains
    "source runtime STRING POINTER direct plan has no unsupported blocker"
    "unsupported-" direct_plan;
  assert_bool "source runtime STRING POINTER direct plan stays compact"
    (String.length direct_plan < 1_000_000);
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source runtime STRING POINTER raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source runtime STRING POINTER raw artifact keeps slice opcode"
    "encode.expr.slice" direct_raw_artifact;
  assert_contains
    "source runtime STRING POINTER raw artifact keeps conditional opcode"
    "encode.expr.conditional" direct_raw_artifact;
  assert_contains "source runtime STRING POINTER raw artifact keeps assign opcode"
    "encode.assign" direct_raw_artifact;
  assert_contains "source runtime STRING POINTER raw artifact keeps reject opcode"
    "encode.reject" direct_raw_artifact;
  assert_contains "source runtime STRING POINTER raw artifact keeps return opcode"
    "encode.return" direct_raw_artifact

let test_midnight_string_literal_delimiter_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-LITERAL-DELIMITER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 JOINED PIC X(4).

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC X(4).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING "AB-CD" DELIMITED BY "-"
           "EF"    DELIMITED BY SIZE
        INTO JOINED
    END-STRING.
    MOVE JOINED TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT STRING-LITERAL-DELIMITER.
|}
  in
  let program = parse_source ~filename:"string_literal_delimiter.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "literal-delimited STRING should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "literal-delimited string bytes concat"
    "const joined: Bytes<4> = Bytes[...pad(2, \"AB\"), ...pad(2, \"EF\")];"
    compact;
  assert_contains "literal-delimited string result disclosure"
    "out_value = disclose(joined);" compact

let test_midnight_string_result_feeds_static_inspect_tallying _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-FEEDS-INSPECT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 PART-B PIC X(3) VALUE "ABA".
01 JOINED PIC X(5).
01 NEEDLE PIC X VALUE "A".
01 CHAR-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-COUNT PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING PART-A DELIMITED BY SIZE
           PART-B DELIMITED BY SIZE
        INTO JOINED
    END-STRING.
    INSPECT JOINED TALLYING CHAR-COUNT FOR ALL NEEDLE.
    MOVE CHAR-COUNT TO OUT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT STRING-FEEDS-INSPECT.
|}
  in
  let program =
    parse_source ~filename:"string_feeds_inspect.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "STRING output should feed static INSPECT"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "string-fed tally count"
    "const char_count__1: Uint<64> = 3;" compact;
  assert_contains "string-fed tally disclosure"
    "out_count = disclose(char_count__1);" compact

let test_midnight_string_result_feeds_static_unstring _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-FEEDS-UNSTRING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 SEP PIC X VALUE "|".
01 PART-B PIC X(2) VALUE "CD".
01 JOINED PIC X(5).
01 LEFT-PART PIC X(2).
01 RIGHT-PART PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING PART-A DELIMITED BY SIZE
           SEP DELIMITED BY SIZE
           PART-B DELIMITED BY SIZE
        INTO JOINED
    END-STRING.
    UNSTRING JOINED
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-FEEDS-UNSTRING.
|}
  in
  let program =
    parse_source ~filename:"string_feeds_unstring.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "STRING output should feed static UNSTRING"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "string-fed unstring left target"
    "const left_part: Bytes<2> = pad(2, \"AB\");" compact;
  assert_contains "string-fed unstring right target"
    "const right_part: Bytes<2> = pad(2, \"CD\");" compact

let test_midnight_string_width_mismatch_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-WIDTH-MISMATCH.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 PART-B PIC X(3) VALUE "CDE".
01 JOINED PIC X(6).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING PART-A DELIMITED BY SIZE
           PART-B DELIMITED BY SIZE
        INTO JOINED
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-WIDTH-MISMATCH.
|}
  in
  let program = parse_source ~filename:"string_width_mismatch.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-SIZE-001" ir.diagnostics

let test_midnight_string_static_delimiter_operand_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-STATIC-DELIMITER-OPERAND.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB-CD".
01 DELIM PIC X(1) VALUE "-".
01 JOINED PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-STATIC-DELIMITER-OPERAND.
|}
  in
  let program =
    parse_source ~filename:"string_static_delimiter_operand.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static delimiter operand STRING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static delimiter operand string prefix"
    "const joined: Bytes<2> = pad(2, \"AB\");" compact

let test_midnight_string_runtime_delimiter_operand_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-RUNTIME-DELIMITER-OPERAND.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB-CD".
01 JOINED PIC X(2).

LINKAGE SECTION.
01 INPUTS.
    05 DELIM PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING DELIM.
    STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-RUNTIME-DELIMITER-OPERAND.
|}
  in
  let program =
    parse_source ~filename:"string_runtime_delimiter_operand.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime delimiter operand STRING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime delimiter source constant"
    "const source_value: Bytes<5> = pad(5, \"AB-CD\");" compact;
  assert_contains "runtime delimiter required position is checked"
    "slice<1>(source_value, 2) == delim"
    compact;
  assert_contains "runtime delimiter rejects earlier first position"
    "slice<1>(source_value, 0) == delim"
    compact;
  assert_contains "runtime delimiter rejects earlier second position"
    "slice<1>(source_value, 1) == delim"
    compact;
  assert_contains "runtime delimiter rejects wrong position"
    "assert(false, \"STRING-DELIMITER-RANGE: STRING delimiter DELIM must first occur at byte 2\");"
    compact;
  assert_contains "runtime delimiter writes fixed prefix"
    "const joined: Bytes<2> = slice<2>(source_value, 0);" compact

let test_midnight_string_runtime_source_static_delimiter_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-RUNTIME-SOURCE-STATIC-DELIMITER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DELIM PIC X(1) VALUE "-".
01 JOINED PIC X(2).

LINKAGE SECTION.
01 INPUTS.
    05 SOURCE-VALUE PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING SOURCE-VALUE.
    STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-RUNTIME-SOURCE-STATIC-DELIMITER.
|}
  in
  let program =
    parse_source ~filename:"string_runtime_source_static_delimiter.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime source static delimiter STRING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static delimiter constant"
    "const delim: Bytes<1> = pad(1, \"-\");" compact;
  assert_contains "runtime source delimiter required position is checked"
    "slice<1>(source_value, 2) == delim"
    compact;
  assert_contains "runtime source delimiter rejects earlier first position"
    "slice<1>(source_value, 0) == delim"
    compact;
  assert_contains "runtime source delimiter rejects earlier second position"
    "slice<1>(source_value, 1) == delim"
    compact;
  assert_contains "runtime source delimiter writes fixed prefix"
    "const joined: Bytes<2> = slice<2>(source_value, 0);" compact

let test_midnight_string_runtime_delimiter_multi_source_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-RUNTIME-DELIMITER-MULTI-SOURCE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-A PIC X(5) VALUE "AB-CD".
01 SOURCE-B PIC X(2) VALUE "YZ".
01 JOINED PIC X(4).

LINKAGE SECTION.
01 INPUTS.
    05 DELIM-A PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING DELIM-A.
    STRING SOURCE-A DELIMITED BY DELIM-A
           SOURCE-B DELIMITED BY SIZE
        INTO JOINED
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-RUNTIME-DELIMITER-MULTI-SOURCE.
|}
  in
  let program =
    parse_source ~filename:"string_runtime_delimiter_multi_source.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "multi-source runtime delimiter STRING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "multi-source runtime delimiter required position"
    "slice<1>(source_a, 2) == delim_a"
    compact;
  assert_contains "multi-source runtime delimiter rejects earlier first position"
    "slice<1>(source_a, 0) == delim_a"
    compact;
  assert_contains "multi-source runtime delimiter rejects earlier second position"
    "slice<1>(source_a, 1) == delim_a"
    compact;
  assert_contains "multi-source runtime delimiter writes combined fixed result"
    "const joined: Bytes<4> = Bytes[...slice<2>(source_a, 0), ...pad(2, \"YZ\")];"
    compact

let test_midnight_string_runtime_delimiter_multi_source_impossible_width_is_diagnostic
    _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-RUNTIME-DELIMITER-MULTI-SOURCE-IMPOSSIBLE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-A PIC X(5) VALUE "ABCDE".
01 SOURCE-B PIC X(2) VALUE "YZ".
01 JOINED PIC X(4).

LINKAGE SECTION.
01 INPUTS.
    05 DELIM-A PIC X(4).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING DELIM-A.
    STRING SOURCE-A DELIMITED BY DELIM-A
           SOURCE-B DELIMITED BY SIZE
        INTO JOINED
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-RUNTIME-DELIMITER-MULTI-SOURCE-IMPOSSIBLE.
|}
  in
  let program =
    parse_source
      ~filename:"string_runtime_delimiter_multi_source_impossible.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-SIZE-001" ir.diagnostics

let test_midnight_string_runtime_delimiter_static_pointer_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-RUNTIME-DELIMITER-STATIC-POINTER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB-CD".
01 JOINED PIC X(5) VALUE "WXYZQ".
01 PTR PIC 9 VALUE 3.

LINKAGE SECTION.
01 INPUTS.
    05 DELIM PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING DELIM.
    STRING SOURCE-VALUE DELIMITED BY DELIM
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-RUNTIME-DELIMITER-STATIC-POINTER.
|}
  in
  let program =
    parse_source
      ~filename:"string_runtime_delimiter_static_pointer.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime delimiter with static STRING POINTER should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static pointer delimiter required position is checked"
    "slice<1>(source_value, 2) == delim"
    compact;
  assert_contains "static pointer runtime delimiter preserves target edges"
    "Bytes[...slice<2>(joined, 0), ...slice<2>(source_value, 0), ...slice<1>(joined, 4)]"
    compact;
  assert_contains "static pointer runtime delimiter can advance by selected width"
    "? 5"
    compact

let test_midnight_string_runtime_delimiter_runtime_pointer_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-RUNTIME-DELIMITER-RUNTIME-POINTER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB-CD".
01 JOINED PIC X(5) VALUE "WXYZQ".
01 PTR PIC 9 VALUE 1.

LINKAGE SECTION.
01 INPUTS.
    05 DELIM PIC X(1).
    05 INPUT-PTR PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING DELIM INPUT-PTR.
    MOVE INPUT-PTR TO PTR.
    STRING SOURCE-VALUE DELIMITED BY DELIM
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-RUNTIME-DELIMITER-RUNTIME-POINTER.
|}
  in
  let program =
    parse_source
      ~filename:"string_runtime_delimiter_runtime_pointer.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime delimiter with runtime STRING POINTER should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime pointer assignment lowers"
    "const ptr__1: Uint<64> = input_ptr;" compact;
  assert_contains "runtime pointer delimiter case checks source"
    "slice<1>(source_value, 2) == delim"
    compact;
  assert_contains "runtime pointer delimiter case checks pointer"
    "ptr__1 == 3"
    compact;
  assert_contains "runtime pointer delimiter preserves target edges"
    "Bytes[...slice<2>(joined, 0), ...slice<2>(source_value, 0), ...slice<1>(joined, 4)]"
    compact;
  assert_contains "runtime pointer range guard rejects"
    "assert(false, \"STRING-POINTER-RANGE: STRING POINTER PTR must fit the selected runtime delimiter width\");"
    compact;
  assert_contains "runtime pointer advances by selected width"
    "(ptr__1 + 2)"
    compact

let test_midnight_string_runtime_delimiter_pointer_default_target_lowers
    _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-RUNTIME-DELIMITER-POINTER-UNINIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB-CD".
01 JOINED PIC X(5).
01 PTR PIC 9 VALUE 3.

LINKAGE SECTION.
01 INPUTS.
    05 DELIM PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING DELIM.
    STRING SOURCE-VALUE DELIMITED BY DELIM
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-RUNTIME-DELIMITER-POINTER-UNINIT.
|}
  in
  let program =
    parse_source
      ~filename:"string_runtime_delimiter_pointer_uninit.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "runtime delimiter STRING POINTER should use default target bytes"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "default byte target is emitted"
    "const joined: Bytes<5> = pad(5, \"\");" compact;
  assert_contains "default target is used for preserved prefix"
    "Bytes[...slice<2>(joined, 0), ...slice<2>(source_value, 0), ...slice<1>(joined, 4)]"
    compact

let test_midnight_string_runtime_delimiter_impossible_width_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-RUNTIME-DELIMITER-IMPOSSIBLE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "ABCDE".
01 JOINED PIC X(2).

LINKAGE SECTION.
01 INPUTS.
    05 DELIM PIC X(4).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING DELIM.
    STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-RUNTIME-DELIMITER-IMPOSSIBLE.
|}
  in
  let program =
    parse_source ~filename:"string_runtime_delimiter_impossible.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-SIZE-001" ir.diagnostics

let test_midnight_string_pointer_clause_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-POINTER-CLAUSE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 JOINED PIC X(2).
01 PTR PIC 9 VALUE 1.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING PART-A DELIMITED BY SIZE
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-POINTER-CLAUSE.
|}
  in
  let program = parse_source ~filename:"string_pointer_clause.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "STRING POINTER full overwrite should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "string pointer assigns target"
    "const joined: Bytes<2> = pad(2, \"AB\");" compact;
  assert_contains "string pointer advances pointer"
    "const ptr__1: Uint<64> = 3;" compact

let test_midnight_string_pointer_partial_static_target_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-POINTER-PARTIAL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 JOINED PIC X(4) VALUE "WXYZ".
01 PTR PIC 9 VALUE 3.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING PART-A DELIMITED BY SIZE
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-POINTER-PARTIAL.
|}
  in
  let program =
    parse_source ~filename:"string_pointer_partial.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "partial STRING POINTER should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "partial string pointer keeps prefix"
    "const joined__1: Bytes<4> = Bytes[...pad(2, \"WX\"), ...pad(2, \"AB\")];"
    compact;
  assert_contains "partial string pointer advances pointer"
    "const ptr__1: Uint<64> = 5;" compact

let test_midnight_string_pointer_after_static_move_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-POINTER-AFTER-MOVE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 JOINED PIC X(4) VALUE "WXYZ".
01 PTR PIC 9 VALUE 1.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 2 TO PTR.
    STRING PART-A DELIMITED BY SIZE
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-POINTER-AFTER-MOVE.
|}
  in
  let program =
    parse_source ~filename:"string_pointer_after_move.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "STRING POINTER after static MOVE should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static moved pointer uses latest value"
    "const joined__1: Bytes<4> = Bytes[...pad(1, \"W\"), ...pad(2, \"AB\"), ...pad(1, \"Z\")];"
    compact;
  assert_contains "initial pointer move lowers"
    "const ptr__1: Uint<64> = 2;" compact;
  assert_contains "static moved pointer advances"
    "const ptr__2: Uint<64> = 4;" compact

let test_midnight_string_pointer_after_static_add_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-POINTER-AFTER-ADD.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 JOINED PIC X(4) VALUE "WXYZ".
01 PTR PIC 9 VALUE 1.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    ADD 1 TO PTR.
    STRING PART-A DELIMITED BY SIZE
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-POINTER-AFTER-ADD.
|}
  in
  let program =
    parse_source ~filename:"string_pointer_after_add.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "STRING POINTER after static ADD should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static added pointer uses latest value"
    "const joined__1: Bytes<4> = Bytes[...pad(1, \"W\"), ...pad(2, \"AB\"), ...pad(1, \"Z\")];"
    compact;
  assert_contains "static pointer add lowers"
    "const ptr__1: Uint<64> = (ptr + 1);" compact;
  assert_contains "static added pointer advances"
    "const ptr__2: Uint<64> = 4;" compact

let test_midnight_string_pointer_partial_dynamic_target_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-POINTER-DYNAMIC-TARGET.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 JOINED PIC X(4).
01 PTR PIC 9 VALUE 2.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING PART-A DELIMITED BY SIZE
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-POINTER-DYNAMIC-TARGET.
|}
  in
  let program =
    parse_source ~filename:"string_pointer_dynamic_target.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-STRING-003" ir.diagnostics

let test_midnight_string_pointer_after_runtime_move_lowers_full_width _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-POINTER-AFTER-RUNTIME-MOVE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 JOINED PIC X(2).
01 PTR PIC 9 VALUE 1.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-PTR PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-PTR.
    MOVE INPUT-PTR TO PTR.
    STRING PART-A DELIMITED BY SIZE
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-POINTER-AFTER-RUNTIME-MOVE.
|}
  in
  let program =
    parse_source ~filename:"string_pointer_after_runtime_move.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "full-width runtime STRING POINTER should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime pointer assignment lowers"
    "const ptr__1: Uint<64> = input_ptr;" compact;
  assert_contains "runtime pointer is guarded"
    "if (ptr__1 != 1) {" compact;
  assert_contains "runtime pointer guard rejects"
    "assert(false, \"STRING-POINTER-RANGE: STRING POINTER PTR must be 1 for a full-width write\");"
    compact;
  assert_contains "runtime pointer full write assigns target"
    "const joined: Bytes<2> = pad(2, \"AB\");" compact;
  assert_contains "runtime pointer advances from latest value"
    "const ptr__2: Uint<64> = (ptr__1 + 2);" compact

let test_midnight_string_pointer_after_runtime_add_lowers_full_width _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-POINTER-AFTER-RUNTIME-ADD.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 JOINED PIC X(2).
01 PTR PIC 9 VALUE 1.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-PTR PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-PTR.
    ADD INPUT-PTR TO PTR.
    STRING PART-A DELIMITED BY SIZE
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-POINTER-AFTER-RUNTIME-ADD.
|}
  in
  let program =
    parse_source ~filename:"string_pointer_after_runtime_add.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "full-width runtime STRING POINTER after ADD should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime pointer add lowers"
    "const ptr__1: Uint<64> = (ptr + input_ptr);" compact;
  assert_contains "runtime added pointer is guarded"
    "if (ptr__1 != 1) {" compact;
  assert_contains "runtime added pointer advances from latest value"
    "const ptr__2: Uint<64> = (ptr__1 + 2);" compact

let test_midnight_string_pointer_runtime_partial_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-POINTER-RUNTIME-PARTIAL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 JOINED PIC X(4) VALUE "WXYZ".
01 PTR PIC 9 VALUE 1.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-PTR PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-PTR.
    MOVE INPUT-PTR TO PTR.
    STRING PART-A DELIMITED BY SIZE
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-POINTER-RUNTIME-PARTIAL.
|}
  in
  let program =
    parse_source ~filename:"string_pointer_runtime_partial.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "partial runtime STRING POINTER should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "partial runtime pointer assignment lowers"
    "const ptr__1: Uint<64> = input_ptr;" compact;
  assert_contains "partial runtime pointer is range checked"
    "if ((ptr__1 < 1 || ptr__1 > 3)) {" compact;
  assert_contains "partial runtime pointer range rejects"
    "assert(false, \"STRING-POINTER-RANGE: STRING POINTER PTR must be between 1 and 3 for a 2-byte write\");"
    compact;
  assert_contains "partial runtime pointer middle write"
    "ptr__1 == 2 ? Bytes[...slice<1>(joined, 0), ...pad(2, \"AB\"), ...slice<1>(joined, 3)]"
    compact;
  assert_contains "partial runtime pointer final write"
    "Bytes[...slice<2>(joined, 0), ...pad(2, \"AB\")]" compact;
  assert_contains "partial runtime pointer advances"
    "const ptr__2: Uint<64> = (ptr__1 + 2);" compact

let test_midnight_string_pointer_runtime_partial_default_target_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-POINTER-RUNTIME-PARTIAL-UNINIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".
01 JOINED PIC X(4).
01 PTR PIC 9 VALUE 1.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-PTR PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-PTR.
    MOVE INPUT-PTR TO PTR.
    STRING PART-A DELIMITED BY SIZE
        INTO JOINED
        WITH POINTER PTR
    END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-POINTER-RUNTIME-PARTIAL-UNINIT.
|}
  in
  let program =
    parse_source ~filename:"string_pointer_runtime_partial_uninit.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "partial runtime STRING POINTER should use default target bytes"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "default partial target is emitted"
    "const joined: Bytes<4> = pad(4, \"\");" compact;
  assert_contains "default partial target participates in runtime rewrite"
    "ptr__1 == 2 ? Bytes[...slice<1>(joined, 0), ...pad(2, \"AB\"), ...slice<1>(joined, 3)]"
    compact

let test_midnight_string_non_bytes_source_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-NON-BYTES-SOURCE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 COUNT-VALUE PIC 9 VALUE 1.
01 JOINED PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING COUNT-VALUE DELIMITED BY SIZE INTO JOINED END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-NON-BYTES-SOURCE.
|}
  in
  let program = parse_source ~filename:"string_non_bytes_source.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TYPE-002" ir.diagnostics

let test_midnight_string_to_ledger_requires_disclosure _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-LEDGER-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 PART-A PIC X(2) VALUE "AB".

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING PART-A DELIMITED BY SIZE INTO OUT-VALUE END-STRING.
    EXIT-CIRCUIT.

END CONTRACT STRING-LEDGER-DISCLOSURE.
|}
  in
  let program = parse_source ~filename:"string_ledger_disclosure.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-DISCLOSURE-001" ir.diagnostics

let test_midnight_string_propagates_witness_taint _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STRING-WITNESS-TAINT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 JOINED OCTET-VECTOR LENGTH 2.

WITNESS-STORAGE SECTION.
01 SECRET-PART OCTET-VECTOR LENGTH 2.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    STRING SECRET-PART DELIMITED BY SIZE INTO JOINED END-STRING.
    DISPLAY JOINED.
    EXIT-CIRCUIT.

END CONTRACT STRING-WITNESS-TAINT.
|}
  in
  let program = parse_source ~filename:"string_witness_taint.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PRIVACY-001" ir.diagnostics

let test_midnight_unstring_literal_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-LITERAL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 LEFT-PART PIC X(2).
01 RIGHT-PART PIC X(2).
01 JOINED PIC X(4).

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC X(4).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    UNSTRING "AB|CD"
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
    END-UNSTRING.
    STRING LEFT-PART DELIMITED BY SIZE
           RIGHT-PART DELIMITED BY SIZE
        INTO JOINED
    END-STRING.
    MOVE JOINED TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-LITERAL.
|}
  in
  let program = parse_source ~filename:"unstring_literal.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "literal UNSTRING should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "unstring first target"
    "const left_part: Bytes<2> = pad(2, \"AB\");" compact;
  assert_contains "unstring second target"
    "const right_part: Bytes<2> = pad(2, \"CD\");" compact;
  assert_contains "unstring result disclosure"
    "out_value = disclose(joined);" compact

let test_midnight_unstring_literal_width_mismatch_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-WIDTH-MISMATCH.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 LEFT-PART PIC X(3).
01 RIGHT-PART PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    UNSTRING "AB|CD"
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-WIDTH-MISMATCH.
|}
  in
  let program = parse_source ~filename:"unstring_width_mismatch.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-SIZE-001" ir.diagnostics

let test_midnight_unstring_target_count_mismatch_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-TARGET-COUNT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 LEFT-PART PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    UNSTRING "AB|CD"
        DELIMITED BY "|"
        INTO LEFT-PART
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-TARGET-COUNT.
|}
  in
  let program = parse_source ~filename:"unstring_target_count.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-UNSTRING-002" ir.diagnostics

let test_midnight_unstring_static_operands_lower _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-STATIC-OPERANDS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB|CD".
01 DELIM PIC X(1) VALUE "|".
01 LEFT-PART PIC X(2).
01 RIGHT-PART PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    UNSTRING SOURCE-VALUE
        DELIMITED BY DELIM
        INTO LEFT-PART RIGHT-PART
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-STATIC-OPERANDS.
|}
  in
  let program = parse_source ~filename:"unstring_static_operands.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static operand UNSTRING should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static operand unstring first target"
    "const left_part: Bytes<2> = pad(2, \"AB\");" compact;
  assert_contains "static operand unstring second target"
    "const right_part: Bytes<2> = pad(2, \"CD\");" compact

let test_midnight_unstring_pointer_tallying_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-POINTER-TALLYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB|CD".
01 DELIM PIC X(1) VALUE "|".
01 SCAN-PTR PIC 9 VALUE 2.
01 FIELD-COUNT PIC 9 VALUE 0.
01 LEFT-PART PIC X(1).
01 RIGHT-PART PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    UNSTRING SOURCE-VALUE
        DELIMITED BY DELIM
        INTO LEFT-PART RIGHT-PART
        WITH POINTER SCAN-PTR
        TALLYING IN FIELD-COUNT
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-POINTER-TALLYING.
|}
  in
  let program =
    parse_source ~filename:"unstring_pointer_tallying.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static UNSTRING POINTER/TALLYING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "pointer unstring first target"
    "const left_part: Bytes<1> = pad(1, \"B\");" compact;
  assert_contains "pointer unstring second target"
    "const right_part: Bytes<2> = pad(2, \"CD\");" compact;
  assert_contains "pointer is advanced past source"
    "const scan_ptr__1: Uint<64> = 6;" compact;
  assert_contains "tallying receives field count"
    "const field_count__1: Uint<64> = 2;" compact

let test_midnight_unstring_pointer_after_static_move_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-POINTER-AFTER-MOVE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB|CD".
01 SCAN-PTR PIC 9 VALUE 1.
01 FIELD-COUNT PIC 9 VALUE 0.
01 LEFT-PART PIC X(1).
01 RIGHT-PART PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 2 TO SCAN-PTR.
    UNSTRING SOURCE-VALUE
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
        WITH POINTER SCAN-PTR
        TALLYING FIELD-COUNT
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-POINTER-AFTER-MOVE.
|}
  in
  let program =
    parse_source ~filename:"unstring_pointer_after_move.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "UNSTRING POINTER after static MOVE should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "moved unstring pointer first target"
    "const left_part: Bytes<1> = pad(1, \"B\");" compact;
  assert_contains "moved unstring pointer update"
    "const scan_ptr__2: Uint<64> = 6;" compact;
  assert_contains "moved unstring tallying update"
    "const field_count__1: Uint<64> = 2;" compact

let test_midnight_unstring_pointer_after_static_compute_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-POINTER-AFTER-COMPUTE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB|CD".
01 SCAN-PTR PIC 9 VALUE 1.
01 FIELD-COUNT PIC 9 VALUE 0.
01 LEFT-PART PIC X(1).
01 RIGHT-PART PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    COMPUTE SCAN-PTR = SCAN-PTR + 1.
    UNSTRING SOURCE-VALUE
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
        WITH POINTER SCAN-PTR
        TALLYING FIELD-COUNT
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-POINTER-AFTER-COMPUTE.
|}
  in
  let program =
    parse_source ~filename:"unstring_pointer_after_compute.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "UNSTRING POINTER after static COMPUTE should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "computed unstring pointer first target"
    "const left_part: Bytes<1> = pad(1, \"B\");" compact;
  assert_contains "computed unstring pointer assignment"
    "const scan_ptr__1: Uint<64> = 2;" compact;
  assert_contains "computed unstring pointer update"
    "const scan_ptr__2: Uint<64> = 6;" compact;
  assert_contains "computed unstring tallying update"
    "const field_count__1: Uint<64> = 2;" compact

let test_midnight_unstring_pointer_after_source_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-POINTER-AFTER-SOURCE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB|CD".
01 SCAN-PTR PIC 9 VALUE 6.
01 LEFT-PART PIC X(2).
01 RIGHT-PART PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    UNSTRING SOURCE-VALUE
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
        WITH POINTER SCAN-PTR
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-POINTER-AFTER-SOURCE.
|}
  in
  let program =
    parse_source ~filename:"unstring_pointer_after_source.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-UNSTRING-003" ir.diagnostics

let test_midnight_unstring_tallying_non_numeric_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-TALLYING-NON-NUMERIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB|CD".
01 FIELD-COUNT PIC X VALUE "0".
01 LEFT-PART PIC X(2).
01 RIGHT-PART PIC X(2).

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    UNSTRING SOURCE-VALUE
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
        TALLYING FIELD-COUNT
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-TALLYING-NON-NUMERIC.
|}
  in
  let program =
    parse_source ~filename:"unstring_tallying_non_numeric.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-UNSTRING-004" ir.diagnostics

let test_midnight_unstring_runtime_source_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-RUNTIME-SOURCE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 LEFT-PART PIC X(2).
01 RIGHT-PART PIC X(2).

LINKAGE SECTION.
01 INPUTS.
    05 SOURCE-VALUE PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING SOURCE-VALUE.
    UNSTRING SOURCE-VALUE
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-RUNTIME-SOURCE.
|}
  in
  let program = parse_source ~filename:"unstring_runtime_source.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime source UNSTRING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime unstring required delimiter"
    "slice<1>(source_value, 2) == pad(1, \"|\")" compact;
  assert_contains "runtime unstring rejects delimiter in first target"
    "slice<1>(source_value, 0) == pad(1, \"|\")" compact;
  assert_contains "runtime unstring first target"
    "const left_part: Bytes<2> = slice<2>(source_value, 0);" compact;
  assert_contains "runtime unstring second target"
    "const right_part: Bytes<2> = slice<2>(source_value, 3);" compact

let test_midnight_source_unstring_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-DIRECT-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 LEFT-PART PIC X(2).
01 RIGHT-PART PIC X(2).
01 JOINED PIC X(4).

LINKAGE SECTION.
01 RUN-INPUTS.
   05 SOURCE-VALUE PIC X(5).
   05 DELIM PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING SOURCE-VALUE DELIM.
    UNSTRING SOURCE-VALUE
        DELIMITED BY DELIM
        INTO LEFT-PART RIGHT-PART
    END-UNSTRING.
    STRING LEFT-PART DELIMITED BY SIZE
           RIGHT-PART DELIMITED BY SIZE
        INTO JOINED
    END-STRING.
    GOBACK RETURNING JOINED.

END CONTRACT UNSTRING-DIRECT-HANDOFF.
|}
  in
  let program = parse_source ~filename:"unstring_direct_handoff.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source UNSTRING returns fixed bytes"
    "export pure circuit run(source_value: Bytes<5>, delim: Bytes<1>): Bytes<4>"
    compact;
  assert_contains "source UNSTRING checks selected delimiter position"
    "slice<1>(source_value, 2) == delim" compact;
  assert_contains "source UNSTRING slices first target"
    "const left_part: Bytes<2> = slice<2>(source_value, 0);" compact;
  assert_contains "source UNSTRING rebuilds output"
    "const joined: Bytes<4> = Bytes[...left_part, ...right_part];" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source UNSTRING direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source UNSTRING direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source UNSTRING direct plan records slice nodes"
    {|"kind": "slice"|} direct_plan;
  assert_contains "source UNSTRING direct plan records bytes concat"
    {|"kind": "bytes-concat"|} direct_plan;
  assert_contains "source UNSTRING direct plan records binary guards"
    {|"kind": "binary-op"|} direct_plan;
  assert_contains "source UNSTRING direct plan records rejection operations"
    {|"op": "reject"|} direct_plan;
  assert_not_contains "source UNSTRING direct plan has no expression fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source UNSTRING direct plan has no slice blocker"
    "unsupported-slice" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source UNSTRING raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source UNSTRING raw artifact keeps slice opcode"
    "encode.expr.slice" direct_raw_artifact;
  assert_contains "source UNSTRING raw artifact keeps concat opcode"
    "encode.expr.bytes-concat" direct_raw_artifact;
  assert_contains "source UNSTRING raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact;
  assert_contains "source UNSTRING raw artifact keeps reject opcode"
    "encode.reject" direct_raw_artifact

let test_midnight_unstring_runtime_source_trailing_bytes_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-RUNTIME-SOURCE-TRAILING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 LEFT-PART PIC X(2).
01 RIGHT-PART PIC X(2).

LINKAGE SECTION.
01 INPUTS.
    05 SOURCE-VALUE PIC X(7).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING SOURCE-VALUE.
    UNSTRING SOURCE-VALUE
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-RUNTIME-SOURCE-TRAILING.
|}
  in
  let program =
    parse_source ~filename:"unstring_runtime_source_trailing.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime UNSTRING should allow trailing source bytes"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "trailing runtime unstring required delimiter"
    "slice<1>(source_value, 2) == pad(1, \"|\")" compact;
  assert_contains "trailing runtime unstring first target"
    "const left_part: Bytes<2> = slice<2>(source_value, 0);" compact;
  assert_contains "trailing runtime unstring second target"
    "const right_part: Bytes<2> = slice<2>(source_value, 3);" compact;
  assert_not_contains "trailing bytes are not copied into targets"
    "slice<2>(source_value, 5)" compact

let test_midnight_unstring_runtime_source_too_short_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-RUNTIME-SOURCE-TOO-SHORT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 LEFT-PART PIC X(2).
01 RIGHT-PART PIC X(2).

LINKAGE SECTION.
01 INPUTS.
    05 SOURCE-VALUE PIC X(4).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING SOURCE-VALUE.
    UNSTRING SOURCE-VALUE
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-RUNTIME-SOURCE-TOO-SHORT.
|}
  in
  let program =
    parse_source ~filename:"unstring_runtime_source_too_short.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-SIZE-001" ir.diagnostics

let test_midnight_unstring_runtime_delimiter_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-RUNTIME-DELIMITER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB|CD".
01 LEFT-PART PIC X(2).
01 RIGHT-PART PIC X(2).

LINKAGE SECTION.
01 INPUTS.
    05 DELIM PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING DELIM.
    UNSTRING SOURCE-VALUE
        DELIMITED BY DELIM
        INTO LEFT-PART RIGHT-PART
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-RUNTIME-DELIMITER.
|}
  in
  let program = parse_source ~filename:"unstring_runtime_delimiter.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime delimiter UNSTRING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime delimiter source constant"
    "const source_value: Bytes<5> = pad(5, \"AB|CD\");" compact;
  assert_contains "runtime delimiter required position"
    "slice<1>(source_value, 2) == delim" compact;
  assert_contains "runtime delimiter first target"
    "const left_part: Bytes<2> = slice<2>(source_value, 0);" compact;
  assert_contains "runtime delimiter second target"
    "const right_part: Bytes<2> = slice<2>(source_value, 3);" compact

let test_midnight_unstring_runtime_source_pointer_tallying_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-RUNTIME-POINTER-TALLYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SCAN-PTR PIC 9 VALUE 2.
01 FIELD-COUNT PIC 9 VALUE 0.
01 LEFT-PART PIC X(1).
01 RIGHT-PART PIC X(2).

LINKAGE SECTION.
01 INPUTS.
    05 SOURCE-VALUE PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING SOURCE-VALUE.
    UNSTRING SOURCE-VALUE
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
        WITH POINTER SCAN-PTR
        TALLYING FIELD-COUNT
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-RUNTIME-POINTER-TALLYING.
|}
  in
  let program =
    parse_source ~filename:"unstring_runtime_pointer_tallying.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime source UNSTRING pointer/tallying should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime pointer unstring required delimiter"
    "slice<1>(source_value, 2) == pad(1, \"|\")" compact;
  assert_contains "runtime pointer unstring first target"
    "const left_part: Bytes<1> = slice<1>(source_value, 1);" compact;
  assert_contains "runtime pointer unstring second target"
    "const right_part: Bytes<2> = slice<2>(source_value, 3);" compact;
  assert_contains "runtime pointer unstring pointer update"
    "const scan_ptr__1: Uint<64> = 6;" compact;
  assert_contains "runtime pointer unstring tallying"
    "const field_count__1: Uint<64> = 2;" compact

let test_midnight_unstring_runtime_source_static_pointer_trailing_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-RUNTIME-STATIC-POINTER-TRAILING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SCAN-PTR PIC 9 VALUE 2.
01 FIELD-COUNT PIC 9 VALUE 0.
01 LEFT-PART PIC X(1).
01 RIGHT-PART PIC X(2).

LINKAGE SECTION.
01 INPUTS.
    05 SOURCE-VALUE PIC X(7).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING SOURCE-VALUE.
    UNSTRING SOURCE-VALUE
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
        WITH POINTER SCAN-PTR
        TALLYING FIELD-COUNT
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-RUNTIME-STATIC-POINTER-TRAILING.
|}
  in
  let program =
    parse_source
      ~filename:"unstring_runtime_static_pointer_trailing.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static-pointer runtime UNSTRING should allow trailing bytes"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static pointer trailing delimiter"
    "slice<1>(source_value, 2) == pad(1, \"|\")" compact;
  assert_contains "static pointer trailing first target"
    "const left_part: Bytes<1> = slice<1>(source_value, 1);" compact;
  assert_contains "static pointer trailing second target"
    "const right_part: Bytes<2> = slice<2>(source_value, 3);" compact;
  assert_contains "static pointer trailing pointer update"
    "const scan_ptr__1: Uint<64> = 8;" compact;
  assert_contains "static pointer trailing tallying"
    "const field_count__1: Uint<64> = 2;" compact;
  assert_not_contains "static pointer trailing bytes are not copied"
    "const right_part: Bytes<2> = slice<2>(source_value, 5);" compact

let test_midnight_unstring_runtime_pointer_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-RUNTIME-POINTER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(5) VALUE "AB|CD".
01 SCAN-PTR PIC 9 VALUE 1.
01 FIELD-COUNT PIC 9 VALUE 0.
01 LEFT-PART PIC X(1).
01 RIGHT-PART PIC X(2).

LINKAGE SECTION.
01 INPUTS.
    05 INPUT-PTR PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-PTR.
    MOVE INPUT-PTR TO SCAN-PTR.
    UNSTRING SOURCE-VALUE
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
        WITH POINTER SCAN-PTR
        TALLYING FIELD-COUNT
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-RUNTIME-POINTER.
|}
  in
  let program =
    parse_source ~filename:"unstring_runtime_pointer.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime UNSTRING POINTER should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime unstring pointer assignment"
    "const scan_ptr__1: Uint<64> = input_ptr;" compact;
  assert_contains "runtime unstring pointer is guarded"
    "if ((scan_ptr__1 < 1 || scan_ptr__1 > 2)) {" compact;
  assert_contains "runtime unstring pointer guard rejects"
    "assert(false, \"UNSTRING-POINTER-RANGE: UNSTRING POINTER SCAN-PTR must be between 1 and 2 for this fixed-width split\");"
    compact;
  assert_contains "runtime unstring selected delimiter guard"
    "UNSTRING-DELIMITER-RANGE" compact;
  assert_contains "runtime unstring pointer first target"
    "const left_part: Bytes<1> = (scan_ptr__1 == 1 ? slice<1>(source_value, 0) : slice<1>(source_value, 1));"
    compact;
  assert_contains "runtime unstring pointer second target"
    "const right_part: Bytes<2> = (scan_ptr__1 == 1 ? slice<2>(source_value, 2) : slice<2>(source_value, 3));"
    compact;
  assert_contains "runtime unstring pointer update"
    "const scan_ptr__2: Uint<64> = 6;" compact;
  assert_contains "runtime unstring pointer tallying"
    "const field_count__1: Uint<64> = 2;" compact

let test_midnight_unstring_runtime_pointer_trailing_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. UNSTRING-RUNTIME-POINTER-TRAILING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SOURCE-VALUE PIC X(7) VALUE "AB|CDZZ".
01 SCAN-PTR PIC 9 VALUE 1.
01 FIELD-COUNT PIC 9 VALUE 0.
01 LEFT-PART PIC X(1).
01 RIGHT-PART PIC X(2).

LINKAGE SECTION.
01 INPUTS.
    05 INPUT-PTR PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-PTR.
    MOVE INPUT-PTR TO SCAN-PTR.
    UNSTRING SOURCE-VALUE
        DELIMITED BY "|"
        INTO LEFT-PART RIGHT-PART
        WITH POINTER SCAN-PTR
        TALLYING FIELD-COUNT
    END-UNSTRING.
    EXIT-CIRCUIT.

END CONTRACT UNSTRING-RUNTIME-POINTER-TRAILING.
|}
  in
  let program =
    parse_source ~filename:"unstring_runtime_pointer_trailing.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime UNSTRING POINTER should allow trailing bytes"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime trailing pointer range"
    "if ((scan_ptr__1 < 1 || scan_ptr__1 > 4)) {" compact;
  assert_contains "runtime trailing pointer delimiter guard"
    "UNSTRING-DELIMITER-RANGE" compact;
  assert_contains "runtime trailing pointer first target conditional"
    "const left_part: Bytes<1> = (scan_ptr__1 == 1 ? slice<1>(source_value, 0) : (scan_ptr__1 == 2 ? slice<1>(source_value, 1) : (scan_ptr__1 == 3 ? slice<1>(source_value, 2) : slice<1>(source_value, 3))));"
    compact;
  assert_contains "runtime trailing pointer second target conditional"
    "const right_part: Bytes<2> = (scan_ptr__1 == 1 ? slice<2>(source_value, 2) : (scan_ptr__1 == 2 ? slice<2>(source_value, 3) : (scan_ptr__1 == 3 ? slice<2>(source_value, 4) : slice<2>(source_value, 5))));"
    compact;
  assert_contains "runtime trailing pointer update"
    "const scan_ptr__2: Uint<64> = 8;" compact;
  assert_contains "runtime trailing pointer tallying"
    "const field_count__1: Uint<64> = 2;" compact

let test_midnight_search_static_occurs_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-STATIC-OCCURS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES INDEXED BY IDX.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    SEARCH NUMS VARYING IDX
        AT END
            MOVE 99 TO OUT-VALUE WITH DISCLOSURE
        WHEN IDX = 2
            MOVE 7 TO OUT-VALUE WITH DISCLOSURE
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT SEARCH-STATIC-OCCURS.
|}
  in
  let program = parse_source ~filename:"search_static_occurs.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static SEARCH should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "search first index" "const idx = 1;" compact;
  assert_contains "search first condition" "if (idx == 2) {" compact;
  assert_contains "search second index" "const idx__1 = 2;" compact;
  assert_contains "search second condition" "if (idx__1 == 2) {" compact;
  assert_contains "search match disclosure" "out_value = disclose(7);" compact;
  assert_contains "search at end disclosure" "out_value = disclose(99);" compact

let test_midnight_source_search_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-DIRECT-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES INDEXED BY IDX VALUE 7.
01 RESULT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 NEEDLE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING NEEDLE.
    SEARCH NUMS VARYING IDX
        AT END
            MOVE 99 TO RESULT-VALUE
        WHEN NUMS(IDX) = NEEDLE
            MOVE NUMS(IDX) TO RESULT-VALUE
    END-SEARCH.
    GOBACK RETURNING RESULT-VALUE.

END CONTRACT SEARCH-DIRECT-HANDOFF.
|}
  in
  let program = parse_source ~filename:"search_direct_handoff.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source SEARCH direct handoff returns public integer"
    "export pure circuit run(needle: Uint<64>): Uint<64>" compact;
  assert_contains "source SEARCH direct handoff lowers first branch"
    "if (7 == needle) {" compact;
  assert_contains "source SEARCH direct handoff lowers at-end assignment"
    "const result_value" compact;
  assert_not_contains "source SEARCH direct handoff does not render array access"
    "nums[" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source SEARCH direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source SEARCH direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source SEARCH direct plan records branch operations"
    {|"op": "if"|} direct_plan;
  assert_contains "source SEARCH direct plan records comparison expressions"
    {|"kind": "binary-op"|} direct_plan;
  assert_contains "source SEARCH direct plan records assignments"
    {|"op": "assign"|} direct_plan;
  assert_not_contains "source SEARCH direct plan has no expression fallback"
    "compact-expression-fallback" direct_plan;
  assert_not_contains "source SEARCH direct plan has no branch blocker"
    "unsupported-if-condition-type" direct_plan;
  assert_not_contains "source SEARCH direct plan has no assignment blocker"
    "unsupported-assignment-type" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source SEARCH raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source SEARCH raw artifact keeps branch opcode"
    "encode.branch" direct_raw_artifact;
  assert_contains "source SEARCH raw artifact keeps assignment opcode"
    "encode.assign" direct_raw_artifact;
  assert_contains "source SEARCH raw artifact keeps binary opcode"
    "encode.expr.binary-op" direct_raw_artifact

let test_midnight_source_search_explicit_varying_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-EXPLICIT-VARYING-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES VALUE 7.
01 RESULT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 NEEDLE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING NEEDLE.
    SEARCH NUMS VARYING POS
        AT END
            MOVE 99 TO RESULT-VALUE
        WHEN NUMS(POS) = NEEDLE
            MOVE NUMS(POS) TO RESULT-VALUE
    END-SEARCH.
    GOBACK RETURNING RESULT-VALUE.

END CONTRACT SEARCH-EXPLICIT-VARYING-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"search_explicit_varying_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "explicit VARYING direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "explicit VARYING direct plan records POS synthetic value"
    {|"sourceName": "POS"|} direct_plan;
  assert_contains "explicit VARYING direct plan records synthetic index kind"
    {|"syntheticKind": "occurs-index"|} direct_plan;
  assert_not_contains "explicit VARYING direct plan has no target blocker"
    "unsupported-assignment-target" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "explicit VARYING raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact

let test_midnight_source_search_all_default_index_lowers_to_direct_handoff _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-ALL-DEFAULT-INDEX-HANDOFF.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SORTED-ITEM PIC 9 OCCURS 3 TIMES VALUE 7.
01 RESULT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 NEEDLE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING NEEDLE.
    SEARCH ALL SORTED-ITEM
        AT END
            MOVE 99 TO RESULT-VALUE
        WHEN SORTED-ITEM(SORTED-ITEM-IDX) = NEEDLE
            MOVE SORTED-ITEM(SORTED-ITEM-IDX) TO RESULT-VALUE
    END-SEARCH.
    GOBACK RETURNING RESULT-VALUE.

END CONTRACT SEARCH-ALL-DEFAULT-INDEX-HANDOFF.
|}
  in
  let program =
    parse_source ~filename:"search_all_default_index_handoff.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal [] ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "source SEARCH ALL default index returns public integer"
    "export pure circuit run(needle: Uint<64>): Uint<64>" compact;
  assert_contains "source SEARCH ALL binds default first index"
    "const sorted_item_idx = 1;" compact;
  assert_contains "source SEARCH ALL uses static current table value"
    "if (7 == needle) {" compact;
  assert_not_contains "source SEARCH ALL does not render array access"
    "sorted_item[" compact;
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains "source SEARCH ALL direct plan records eligible circuit"
    {|"eligibleCircuits": [ "run" ]|} direct_plan;
  assert_contains "source SEARCH ALL direct plan records ready circuit"
    {|"emitterReadyCircuits": [ "run" ]|} direct_plan;
  assert_contains "source SEARCH ALL direct plan records default index value"
    {|"sourceName": "SORTED-ITEM-IDX"|} direct_plan;
  assert_contains "source SEARCH ALL direct plan records synthetic index kind"
    {|"syntheticKind": "occurs-index"|} direct_plan;
  assert_contains "source SEARCH ALL direct plan records branch operations"
    {|"op": "if"|} direct_plan;
  assert_contains "source SEARCH ALL direct plan records assignments"
    {|"op": "assign"|} direct_plan;
  assert_not_contains "source SEARCH ALL direct plan has no assignment blocker"
    "unsupported-assignment-target" direct_plan;
  assert_not_contains "source SEARCH ALL direct plan has no expression fallback"
    "compact-expression-fallback" direct_plan;
  let direct_raw_artifact =
    Cabol_midnight.Direct_zkir_raw_artifact.render ir
  in
  assert_contains "source SEARCH ALL raw artifact is ready"
    {|"status": "direct-raw-artifact-ready"|} direct_raw_artifact;
  assert_contains "source SEARCH ALL raw artifact keeps branch opcode"
    "encode.branch" direct_raw_artifact;
  assert_contains "source SEARCH ALL raw artifact keeps assignment opcode"
    "encode.assign" direct_raw_artifact

let test_midnight_search_static_table_value_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-STATIC-TABLE-VALUE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES INDEXED BY IDX VALUE 7.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    SEARCH NUMS VARYING IDX
        AT END
            MOVE 99 TO OUT-VALUE WITH DISCLOSURE
        WHEN NUMS(IDX) = 7
            MOVE NUMS(IDX) TO OUT-VALUE WITH DISCLOSURE
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT SEARCH-STATIC-TABLE-VALUE.
|}
  in
  let program =
    parse_source ~filename:"search_static_table_value.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static SEARCH table value should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "search table value condition is static" "if (7 == 7) {"
    compact;
  assert_contains "search table value disclosure is static"
    "out_value = disclose(7);" compact;
  assert_not_contains "search table value does not render array access" "nums["
    compact

let test_midnight_search_static_per_element_table_values_lower _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-STATIC-PER-ELEMENT-TABLE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 4 TIMES INDEXED BY IDX.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 7 TO NUMS(1).
    MOVE 11 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    MOVE 17 TO NUMS(4).
    SEARCH NUMS VARYING IDX
        AT END
            MOVE 99 TO OUT-VALUE WITH DISCLOSURE
        WHEN NUMS(IDX) = 13
            MOVE NUMS(IDX) TO OUT-VALUE WITH DISCLOSURE
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT SEARCH-STATIC-PER-ELEMENT-TABLE.
|}
  in
  let program =
    parse_source ~filename:"search_static_per_element_table.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "per-element static SEARCH values should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first per-element search value"
    "if (7 == 13) {" compact;
  assert_contains "matching per-element search value"
    "if (13 == 13) {" compact;
  assert_contains "per-element search disclosure is static"
    "out_value = disclose(13);" compact;
  assert_not_contains "per-element SEARCH does not render array access" "nums["
    compact

let test_midnight_static_array_element_read_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STATIC-ARRAY-ELEMENT-READ.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 2 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE NUMS(2) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT STATIC-ARRAY-ELEMENT-READ.
|}
  in
  let program =
    parse_source ~filename:"static_array_element_read.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static OCCURS element read should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static array read discloses literal"
    "out_value = disclose(8);" compact;
  assert_not_contains "static array read does not render array access" "nums["
    compact

let test_midnight_dynamic_array_element_read_lowers_when_values_static _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DYNAMIC-ARRAY-ELEMENT-READ-STATIC-VALUES.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    MOVE NUMS(INPUT-IDX) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT DYNAMIC-ARRAY-ELEMENT-READ-STATIC-VALUES.
|}
  in
  let program =
    parse_source
      ~filename:"dynamic_array_element_read_static_values.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic OCCURS read over static values should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS read has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic OCCURS read guard rejects"
    "assert(false, \"OCCURS-INDEX-RANGE: OCCURS index for NUMS must be between 1 and 3\");"
    compact;
  assert_contains "dynamic OCCURS read discloses conditional value"
    "out_value = disclose((input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13)));"
    compact;
  assert_not_contains "dynamic OCCURS read does not render array access" "nums["
    compact

let test_midnight_qualified_dynamic_array_element_read_lowers_when_values_static _
    =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. QUALIFIED-DYNAMIC-ARRAY-ELEMENT-READ-STATIC-VALUES.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 GROUP-A.
   05 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS OF GROUP-A(1).
    MOVE 8 TO NUMS OF GROUP-A(2).
    MOVE 13 TO NUMS OF GROUP-A(3).
    MOVE NUMS OF GROUP-A(INPUT-IDX) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT QUALIFIED-DYNAMIC-ARRAY-ELEMENT-READ-STATIC-VALUES.
|}
  in
  let program =
    parse_source
      ~filename:"qualified_dynamic_array_element_read_static_values.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "qualified dynamic OCCURS read over static values should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "qualified dynamic OCCURS read has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "qualified dynamic OCCURS read discloses conditional value"
    "out_value = disclose((input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13)));"
    compact;
  assert_not_contains "qualified dynamic OCCURS read does not render array access"
    "group_a_nums[" compact

let test_midnight_compute_from_dynamic_array_element_lowers_when_values_static _
    =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. COMPUTE-FROM-DYNAMIC-ARRAY-ELEMENT-STATIC-VALUES.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 TOTAL PIC 9.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    COMPUTE TOTAL = NUMS(INPUT-IDX) + 2.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT COMPUTE-FROM-DYNAMIC-ARRAY-ELEMENT-STATIC-VALUES.
|}
  in
  let program =
    parse_source
      ~filename:"compute_from_dynamic_array_element_static_values.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic OCCURS compute source should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS compute has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic OCCURS compute uses conditional value"
    "const total: Uint<64> = ((input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13)) + 2);"
    compact;
  assert_contains "dynamic OCCURS compute disclosure uses total"
    "out_value = disclose(total);" compact;
  assert_not_contains "dynamic OCCURS compute does not render array access"
    "nums[" compact

let test_midnight_arithmetic_source_from_dynamic_array_element_lowers_when_values_static
    _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. ARITHMETIC-SOURCE-FROM-DYNAMIC-ARRAY-ELEMENT-STATIC-VALUES.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 TOTAL PIC 9 VALUE 1.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    ADD NUMS(INPUT-IDX) TO TOTAL.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT ARITHMETIC-SOURCE-FROM-DYNAMIC-ARRAY-ELEMENT-STATIC-VALUES.
|}
  in
  let program =
    parse_source
      ~filename:
        "arithmetic_source_from_dynamic_array_element_static_values.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic OCCURS arithmetic source should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS arithmetic source has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic OCCURS arithmetic source uses conditional value"
    "const total__1: Uint<64> = (total + (input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13)));"
    compact;
  assert_contains "dynamic OCCURS arithmetic disclosure uses updated total"
    "out_value = disclose(total__1);" compact;
  assert_not_contains "dynamic OCCURS arithmetic source does not render array access"
    "nums[" compact

let test_midnight_if_dynamic_array_condition_lowers_when_values_static _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. IF-DYNAMIC-ARRAY-CONDITION-STATIC-VALUES.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    IF NUMS(INPUT-IDX) = 8
        MOVE 1 TO OUT-VALUE WITH DISCLOSURE
    ELSE
        MOVE 0 TO OUT-VALUE WITH DISCLOSURE
    END-IF.
    EXIT-CIRCUIT.

END CONTRACT IF-DYNAMIC-ARRAY-CONDITION-STATIC-VALUES.
|}
  in
  let program =
    parse_source
      ~filename:"if_dynamic_array_condition_static_values.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic OCCURS IF condition should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS IF has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic OCCURS IF uses conditional value"
    "if ((input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13)) == 8) {"
    compact;
  assert_not_contains "dynamic OCCURS IF does not render array access" "nums["
    compact

let test_midnight_evaluate_dynamic_array_condition_lowers_when_values_static _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. EVALUATE-DYNAMIC-ARRAY-CONDITION-STATIC-VALUES.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    EVALUATE TRUE
        WHEN NUMS(INPUT-IDX) = 13
            MOVE 1 TO OUT-VALUE WITH DISCLOSURE
        WHEN OTHER
            MOVE 0 TO OUT-VALUE WITH DISCLOSURE
    END-EVALUATE.
    EXIT-CIRCUIT.

END CONTRACT EVALUATE-DYNAMIC-ARRAY-CONDITION-STATIC-VALUES.
|}
  in
  let program =
    parse_source
      ~filename:"evaluate_dynamic_array_condition_static_values.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic OCCURS EVALUATE condition should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS EVALUATE has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic OCCURS EVALUATE uses conditional value"
    "if ((input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13)) == 13) {"
    compact;
  assert_not_contains "dynamic OCCURS EVALUATE does not render array access"
    "nums[" compact

let test_midnight_function_arg_dynamic_array_lowers_when_values_static _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. FUNCTION-ARG-DYNAMIC-ARRAY-STATIC-VALUES.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DOMAIN-SEPARATOR PIC X(6) VALUE "domain".
01 KEYS PIC X(32) OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-HASH PIC X(32) VALUE LOW-VALUES.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" TO KEYS(1).
    MOVE "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb" TO KEYS(2).
    MOVE "cccccccccccccccccccccccccccccccc" TO KEYS(3).
    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, KEYS(INPUT-IDX))
        TO OUT-HASH WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT FUNCTION-ARG-DYNAMIC-ARRAY-STATIC-VALUES.
|}
  in
  let program =
    parse_source
      ~filename:"function_arg_dynamic_array_static_values.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic OCCURS intrinsic argument should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS intrinsic argument has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic OCCURS intrinsic argument uses conditional bytes"
    "persistentHash<[Bytes<6>, Bytes<32>]>([domain_separator, (input_idx == 1 ? pad(32, \"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\") :"
    compact;
  assert_contains "dynamic OCCURS intrinsic result is disclosed"
    "out_hash = disclose(persistentHash<[Bytes<6>, Bytes<32>]>" compact;
  assert_not_contains "dynamic OCCURS intrinsic argument avoids array access"
    "keys[" compact

let test_midnight_witness_call_dynamic_array_arg_lowers_when_values_static _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. WITNESS-CALL-DYNAMIC-ARRAY-ARG-STATIC-VALUES.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 KEYS PIC X(32) OCCURS 3 TIMES.

WITNESS-STORAGE SECTION.
01 DERIVED-KEY PIC X(32).

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" TO KEYS(1).
    MOVE "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb" TO KEYS(2).
    MOVE "cccccccccccccccccccccccccccccccc" TO KEYS(3).
    CALL "READ-WITNESS" USING KEYS(INPUT-IDX)
        RETURNING DERIVED-KEY.
    EXIT-CIRCUIT.

END CONTRACT WITNESS-CALL-DYNAMIC-ARRAY-ARG-STATIC-VALUES.
|}
  in
  let program =
    parse_source
      ~filename:"witness_call_dynamic_array_arg_static_values.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic OCCURS witness argument should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS witness argument is typed"
    "witness read_witness(arg0: Bytes<32>): Bytes<32>;" compact;
  assert_contains "dynamic OCCURS witness argument has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic OCCURS witness argument uses conditional bytes"
    "read_witness((input_idx == 1 ? pad(32, \"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\") :"
    compact;
  assert_not_contains "dynamic OCCURS witness argument avoids array access"
    "keys[" compact

let test_midnight_display_dynamic_array_lowers_when_values_static _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DISPLAY-DYNAMIC-ARRAY-STATIC-VALUES.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    DISPLAY NUMS(INPUT-IDX).
    EXIT-CIRCUIT.

END CONTRACT DISPLAY-DYNAMIC-ARRAY-STATIC-VALUES.
|}
  in
  let program =
    parse_source ~filename:"display_dynamic_array_static_values.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic OCCURS DISPLAY operand should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS display has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic OCCURS display is still rendered"
    "// DISPLAY NUMS(INPUT-IDX)" compact;
  assert_not_contains "dynamic OCCURS display avoids array access" "nums["
    compact

let test_midnight_goback_returning_dynamic_array_lowers_when_values_static _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. GOBACK-RETURNING-DYNAMIC-ARRAY-STATIC-VALUES.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    GOBACK RETURNING NUMS(INPUT-IDX).

END CONTRACT GOBACK-RETURNING-DYNAMIC-ARRAY-STATIC-VALUES.
|}
  in
  let program =
    parse_source
      ~filename:"goback_returning_dynamic_array_static_values.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic OCCURS GOBACK RETURNING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS returning circuit type"
    "export pure circuit run(input_idx: Uint<64>): Uint<64> {" compact;
  assert_contains "dynamic OCCURS returning has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic OCCURS returning uses conditional value"
    "return (input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13));" compact;
  assert_not_contains "dynamic OCCURS returning avoids array access" "nums["
    compact

let test_midnight_static_array_element_arithmetic_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STATIC-ARRAY-ELEMENT-ARITHMETIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 2 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 5 TO NUMS(1).
    ADD 2 TO NUMS(1).
    SUBTRACT 1 FROM NUMS(1).
    MOVE NUMS(1) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT STATIC-ARRAY-ELEMENT-ARITHMETIC.
|}
  in
  let program =
    parse_source ~filename:"static_array_element_arithmetic.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static OCCURS element arithmetic should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static array arithmetic discloses updated literal"
    "out_value = disclose(6);" compact;
  assert_not_contains "static array arithmetic does not render array access"
    "nums[" compact

let test_midnight_compute_from_static_array_element_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. COMPUTE-FROM-STATIC-ARRAY-ELEMENT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 2 TIMES.
01 TOTAL PIC 9.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 5 TO NUMS(1).
    COMPUTE TOTAL = NUMS(1) + 2.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT COMPUTE-FROM-STATIC-ARRAY-ELEMENT.
|}
  in
  let program =
    parse_source ~filename:"compute_from_static_array_element.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static OCCURS compute source should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "compute uses static array value"
    "const total: Uint<64> = 7;" compact;
  assert_contains "computed value is disclosed" "out_value = disclose(total);"
    compact;
  assert_not_contains "static OCCURS compute does not render array access"
    "nums[" compact

let test_midnight_arithmetic_source_from_static_array_element_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. ARITHMETIC-SOURCE-FROM-STATIC-ARRAY-ELEMENT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 2 TIMES.
01 TOTAL PIC 9 VALUE 1.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 5 TO NUMS(1).
    ADD NUMS(1) TO TOTAL.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT ARITHMETIC-SOURCE-FROM-STATIC-ARRAY-ELEMENT.
|}
  in
  let program =
    parse_source ~filename:"arithmetic_source_from_static_array_element.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static OCCURS arithmetic source should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "arithmetic source uses static array value"
    "const total__1: Uint<64> = (total + 5);" compact;
  assert_contains "arithmetic source disclosure uses updated total"
    "out_value = disclose(total__1);" compact;
  assert_not_contains "static OCCURS arithmetic source does not render array access"
    "nums[" compact

let test_midnight_qualified_static_array_element_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. QUALIFIED-STATIC-ARRAY-ELEMENT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 GROUP-A.
   05 NUMS PIC 9 OCCURS 2 TIMES.
01 GROUP-B.
   05 NUMS PIC 9 OCCURS 2 TIMES.
01 TOTAL PIC 9.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 5 TO NUMS OF GROUP-A(1).
    MOVE 8 TO NUMS OF GROUP-B(1).
    ADD 2 TO NUMS OF GROUP-B(1).
    COMPUTE TOTAL = NUMS OF GROUP-B(1) + NUMS OF GROUP-A(1).
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT QUALIFIED-STATIC-ARRAY-ELEMENT.
|}
  in
  let program =
    parse_source ~filename:"qualified_static_array_element.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "qualified static OCCURS access should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "qualified static values are disambiguated"
    "const total: Uint<64> = 15;" compact;
  assert_contains "qualified static disclosure uses computed value"
    "out_value = disclose(total);" compact;
  assert_not_contains "qualified static OCCURS does not render array access"
    "nums[" compact;
  assert_not_contains "qualified static OCCURS does not render group array access"
    "group_b_nums[" compact

let test_midnight_if_static_array_condition_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. IF-STATIC-ARRAY-CONDITION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 2 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 5 TO NUMS(1).
    IF NUMS(1) = 5
        MOVE 1 TO OUT-VALUE WITH DISCLOSURE
    ELSE
        MOVE 0 TO OUT-VALUE WITH DISCLOSURE
    END-IF.
    EXIT-CIRCUIT.

END CONTRACT IF-STATIC-ARRAY-CONDITION.
|}
  in
  let program =
    parse_source ~filename:"if_static_array_condition.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static OCCURS IF condition should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "if condition uses static array value" "if (5 == 5) {"
    compact;
  assert_not_contains "static OCCURS IF does not render array access" "nums["
    compact

let test_midnight_search_static_array_arithmetic_values_lower _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-STATIC-ARRAY-ARITHMETIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES INDEXED BY IDX.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 5 TO NUMS(1).
    MOVE 10 TO NUMS(2).
    MOVE 20 TO NUMS(3).
    ADD 3 TO NUMS(2).
    SEARCH NUMS VARYING IDX
        WHEN NUMS(IDX) = 13
            MOVE NUMS(IDX) TO OUT-VALUE WITH DISCLOSURE
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT SEARCH-STATIC-ARRAY-ARITHMETIC.
|}
  in
  let program =
    parse_source ~filename:"search_static_array_arithmetic.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static OCCURS arithmetic should feed SEARCH values"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "search sees updated static value" "if (13 == 13) {"
    compact;
  assert_contains "search discloses updated static value"
    "out_value = disclose(13);" compact;
  assert_not_contains "search arithmetic does not render array access" "nums["
    compact

let test_midnight_search_all_uses_indexed_by_name _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-ALL-STATIC-OCCURS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 SORTED-ITEM PIC 9 OCCURS 3 TIMES INDEXED BY S-IDX.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    SEARCH ALL SORTED-ITEM
        AT END
            MOVE 99 TO OUT-VALUE WITH DISCLOSURE
        WHEN S-IDX = 3
            MOVE 3 TO OUT-VALUE WITH DISCLOSURE
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT SEARCH-ALL-STATIC-OCCURS.
|}
  in
  let program = parse_source ~filename:"search_all_static_occurs.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static SEARCH ALL should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "search all indexed-by first index"
    "const s_idx = 1;" compact;
  assert_contains "search all indexed-by third index"
    "const s_idx__2 = 3;" compact;
  assert_contains "search all third condition" "if (s_idx__2 == 3) {" compact;
  assert_contains "search all match disclosure" "out_value = disclose(3);"
    compact

let test_midnight_search_missing_occurs_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-MISSING-OCCURS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 IDX PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    SEARCH NOT-A-TABLE VARYING IDX
        WHEN IDX = 1
            DISPLAY "FOUND"
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT SEARCH-MISSING-OCCURS.
|}
  in
  let program = parse_source ~filename:"search_missing_occurs.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-SEARCH-001" ir.diagnostics

let test_midnight_search_table_value_default_initializer_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-TABLE-VALUE-DEFAULT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES INDEXED BY IDX.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    SEARCH NUMS VARYING IDX
        WHEN NUMS(IDX) = 0
            MOVE 1 TO OUT-VALUE WITH DISCLOSURE
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT SEARCH-TABLE-VALUE-DEFAULT.
|}
  in
  let program =
    parse_source ~filename:"search_table_value_default.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "default OCCURS values should feed SEARCH table values"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "default search table value condition" "if (0 == 0) {"
    compact;
  assert_contains "default search table value disclosure"
    "out_value = disclose(1);" compact;
  assert_not_contains "default search table value avoids array access" "nums["
    compact

let test_midnight_search_table_value_runtime_materialized_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-TABLE-VALUE-RUNTIME-MATERIALIZED.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES INDEXED BY IDX.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-VALUE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-VALUE.
    MOVE INPUT-VALUE TO NUMS(2).
    SEARCH NUMS VARYING IDX
        WHEN NUMS(IDX) = INPUT-VALUE
            MOVE NUMS(IDX) TO OUT-VALUE WITH DISCLOSURE
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT SEARCH-TABLE-VALUE-RUNTIME-MATERIALIZED.
|}
  in
  let program =
    parse_source ~filename:"search_table_value_runtime_materialized.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime materialized OCCURS values should feed SEARCH"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime materialized search first default"
    "if (0 == input_value) {" compact;
  assert_contains "runtime materialized search matching value"
    "if (input_value == input_value) {" compact;
  assert_contains "runtime materialized search discloses input"
    "out_value = disclose(input_value);" compact;
  assert_not_contains "runtime materialized search avoids array access" "nums["
    compact

let test_midnight_search_table_value_ledger_materialized_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-TABLE-VALUE-LEDGER-MATERIALIZED.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES INDEXED BY IDX.

LEDGER-STORAGE SECTION.
01 CURRENT-VALUE PIC 9 VALUE 0.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE CURRENT-VALUE TO NUMS(2).
    SEARCH NUMS VARYING IDX
        WHEN NUMS(IDX) = CURRENT-VALUE
            MOVE NUMS(IDX) TO OUT-VALUE WITH DISCLOSURE
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT SEARCH-TABLE-VALUE-LEDGER-MATERIALIZED.
|}
  in
  let program =
    parse_source ~filename:"search_table_value_ledger_materialized.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "ledger runtime OCCURS values should feed SEARCH"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "ledger materialized search matching value"
    "if (current_value == current_value) {" compact;
  assert_contains "ledger materialized search discloses ledger value"
    "out_value = disclose(current_value);" compact;
  assert_not_contains "ledger materialized search avoids array access" "nums["
    compact

let test_midnight_search_dynamic_table_value_lowers_when_materialized _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-DYNAMIC-TABLE-VALUE-MATERIALIZED.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES INDEXED BY IDX.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    SEARCH NUMS VARYING IDX
        WHEN NUMS(INPUT-IDX) = IDX
            MOVE NUMS(INPUT-IDX) TO OUT-VALUE WITH DISCLOSURE
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT SEARCH-DYNAMIC-TABLE-VALUE-MATERIALIZED.
|}
  in
  let program =
    parse_source
      ~filename:"search_dynamic_table_value_materialized.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic SEARCH table values should lower when materialized"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic SEARCH table value has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic SEARCH table value condition uses finite value"
    "if ((input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13)) == idx) {"
    compact;
  assert_contains "dynamic SEARCH table value disclosure uses finite value"
    "out_value = disclose((input_idx == 1 ? 5 : (input_idx == 2 ? 8 : 13)));"
    compact;
  assert_not_contains "dynamic SEARCH table value avoids array access" "nums["
    compact

let test_midnight_search_dynamic_field_table_materialization_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. SEARCH-DYNAMIC-FIELD-TABLE-MATERIALIZED.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 FIELD-VALUES PIC 9(78) USAGE IS ZK-FIELD-ELEMENT OCCURS 3 TIMES INDEXED BY IDX.

LEDGER-STORAGE SECTION.
01 OUT-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 7 TO FIELD-VALUES(2).
    SEARCH FIELD-VALUES VARYING IDX
        WHEN IDX = 1
            MOVE FIELD-VALUES(INPUT-IDX) TO OUT-FIELD WITH DISCLOSURE
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT SEARCH-DYNAMIC-FIELD-TABLE-MATERIALIZED.
|}
  in
  let program =
    parse_source ~filename:"search_dynamic_field_table_materialized.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "field-element OCCURS values should feed SEARCH"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic field SEARCH read has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic field SEARCH read uses materialized values"
    "out_field = disclose((input_idx == 1 ? 0 : (input_idx == 2 ? 7 : 0)));"
    compact;
  assert_not_contains "dynamic field SEARCH read avoids array access"
    "field_values[" compact

let test_midnight_occurs_transitive_runtime_materialization_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. OCCURS-TRANSITIVE-RUNTIME-MATERIALIZATION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES INDEXED BY IDX.
01 MIRROR PIC 9 OCCURS 3 TIMES INDEXED BY JDX.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-VALUE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-VALUE.
    MOVE INPUT-VALUE TO NUMS(2).
    MOVE NUMS(2) TO MIRROR(3).
    SEARCH MIRROR VARYING JDX
        WHEN MIRROR(JDX) = INPUT-VALUE
            MOVE MIRROR(JDX) TO OUT-VALUE WITH DISCLOSURE
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT OCCURS-TRANSITIVE-RUNTIME-MATERIALIZATION.
|}
  in
  let program =
    parse_source
      ~filename:"occurs_transitive_runtime_materialization.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "transitive runtime materialized OCCURS values should feed SEARCH"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "transitive runtime materialized search matching value"
    "if (input_value == input_value) {" compact;
  assert_contains "transitive runtime materialized search discloses input"
    "out_value = disclose(input_value);" compact;
  assert_not_contains "transitive runtime materialized search avoids nums access"
    "nums[" compact;
  assert_not_contains "transitive runtime materialized search avoids mirror access"
    "mirror[" compact

let test_midnight_occurs_function_arg_runtime_materialization_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. OCCURS-FUNCTION-ARG-RUNTIME-MATERIALIZATION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 DOMAIN-SEPARATOR PIC X(6) VALUE "domain".
01 KEYS PIC X(32) OCCURS 3 TIMES.
01 HASHES PIC X(32) OCCURS 1 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-HASH PIC X(32) VALUE LOW-VALUES.

LINKAGE SECTION.
01 INPUTS.
   05 PASSING-KEY PIC X(32).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING PASSING-KEY.
    MOVE PASSING-KEY TO KEYS(2).
    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, KEYS(2))
        TO HASHES(1).
    MOVE HASHES(1) TO OUT-HASH WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT OCCURS-FUNCTION-ARG-RUNTIME-MATERIALIZATION.
|}
  in
  let program =
    parse_source
      ~filename:"occurs_function_arg_runtime_materialization.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "function args over materialized OCCURS reads should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "function arg runtime materialization hashes passing key"
    "out_hash = disclose(persistentHash<[Bytes<6>, Bytes<32>]>([\"domain\", passing_key]));"
    compact;
  assert_not_contains "function arg runtime materialization avoids keys access"
    "keys[" compact;
  assert_not_contains "function arg runtime materialization avoids hashes access"
    "hashes[" compact

let test_midnight_occurs_mutable_local_materialization_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. OCCURS-MUTABLE-LOCAL-MATERIALIZATION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES INDEXED BY IDX.
01 LOCAL-VALUE PIC 9.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-VALUE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-VALUE.
    MOVE INPUT-VALUE TO LOCAL-VALUE.
    MOVE LOCAL-VALUE TO NUMS(2).
    SEARCH NUMS VARYING IDX
        WHEN NUMS(IDX) = LOCAL-VALUE
            DISPLAY "FOUND"
    END-SEARCH.
    EXIT-CIRCUIT.

END CONTRACT OCCURS-MUTABLE-LOCAL-MATERIALIZATION.
|}
  in
  let program =
    parse_source
      ~filename:"occurs_mutable_local_materialization.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "mutable local OCCURS snapshot should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "mutable local OCCURS snapshot captures current local"
    "const nums__occurs_2_snapshot_1 = local_value;" compact;
  assert_contains "mutable local OCCURS search reads snapshot"
    "if (nums__occurs_2_snapshot_1 == local_value) {" compact;
  assert_not_contains "mutable local OCCURS search avoids array access" "nums["
    compact

let test_midnight_occurs_mutable_local_snapshot_survives_reassignment_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. OCCURS-MUTABLE-LOCAL-SNAPSHOT-REASSIGNMENT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 LOCAL-VALUE PIC 9.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-VALUE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-VALUE.
    MOVE INPUT-VALUE TO LOCAL-VALUE.
    MOVE LOCAL-VALUE TO NUMS(2).
    MOVE 5 TO LOCAL-VALUE.
    MOVE NUMS(2) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT OCCURS-MUTABLE-LOCAL-SNAPSHOT-REASSIGNMENT.
|}
  in
  let program =
    parse_source
      ~filename:"occurs_mutable_local_snapshot_reassignment.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "mutable local OCCURS snapshot reassignment should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "snapshot captures local before reassignment"
    "const nums__occurs_2_snapshot_1 = local_value;" compact;
  assert_contains "local is reassigned after snapshot"
    "const local_value__1: Uint<64> = 5;" compact;
  assert_contains "disclosure uses snapshot, not latest local"
    "out_value = disclose(nums__occurs_2_snapshot_1);" compact;
  assert_not_contains "snapshot reassignment avoids array access" "nums["
    compact

let test_midnight_dynamic_array_element_assignment_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DYNAMIC-ARRAY-ELEMENT-ASSIGNMENT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE 7 TO NUMS(INPUT-IDX).
    MOVE NUMS(INPUT-IDX) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT DYNAMIC-ARRAY-ELEMENT-ASSIGNMENT.
|}
  in
  let program =
    parse_source ~filename:"dynamic_array_element_assignment.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic OCCURS assignment should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS assignment has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic OCCURS assignment updates first slot"
    "const nums__occurs_1_snapshot_1 = (input_idx == 1 ? 7 : 0);"
    compact;
  assert_contains "dynamic OCCURS assignment updates second slot"
    "const nums__occurs_2_snapshot_2 = (input_idx == 2 ? 7 : 0);"
    compact;
  assert_contains "dynamic OCCURS assignment updates third slot"
    "const nums__occurs_3_snapshot_3 = (input_idx == 3 ? 7 : 0);"
    compact;
  assert_contains "dynamic OCCURS assignment read discloses snapshots"
    "out_value = disclose((input_idx == 1 ? nums__occurs_1_snapshot_1 : (input_idx == 2 ? nums__occurs_2_snapshot_2 : nums__occurs_3_snapshot_3)));"
    compact;
  assert_not_contains "dynamic OCCURS assignment avoids array access" "nums["
    compact

let test_midnight_dynamic_array_element_read_default_initializer_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DYNAMIC-ARRAY-ELEMENT-READ.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE NUMS(INPUT-IDX) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT DYNAMIC-ARRAY-ELEMENT-READ.
|}
  in
  let program =
    parse_source ~filename:"dynamic_array_element_read.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "default OCCURS values should feed dynamic reads"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "default dynamic OCCURS read has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "default dynamic OCCURS read discloses zero"
    "out_value = disclose((input_idx == 1 ? 0 : (input_idx == 2 ? 0 : 0)));"
    compact;
  assert_not_contains "default dynamic OCCURS read avoids array access" "nums["
    compact

let test_midnight_static_array_element_read_runtime_materialized_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. STATIC-ARRAY-ELEMENT-READ-RUNTIME-MATERIALIZED.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-VALUE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-VALUE.
    MOVE INPUT-VALUE TO NUMS(2).
    MOVE NUMS(2) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT STATIC-ARRAY-ELEMENT-READ-RUNTIME-MATERIALIZED.
|}
  in
  let program =
    parse_source
      ~filename:"static_array_element_read_runtime_materialized.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime materialized literal-index read should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime materialized literal-index read discloses input"
    "out_value = disclose(input_value);" compact;
  assert_not_contains "runtime materialized literal-index read avoids array access"
    "nums[" compact

let test_midnight_dynamic_array_element_read_runtime_materialized_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DYNAMIC-ARRAY-ELEMENT-READ-RUNTIME-MATERIALIZED.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-VALUE PIC 9.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-VALUE INPUT-IDX.
    MOVE INPUT-VALUE TO NUMS(2).
    MOVE NUMS(INPUT-IDX) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT DYNAMIC-ARRAY-ELEMENT-READ-RUNTIME-MATERIALIZED.
|}
  in
  let program =
    parse_source
      ~filename:"dynamic_array_element_read_runtime_materialized.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "runtime materialized dynamic read should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime materialized dynamic read has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "runtime materialized dynamic read uses input"
    "out_value = disclose((input_idx == 1 ? 0 : (input_idx == 2 ? input_value : 0)));"
    compact;
  assert_not_contains "runtime materialized dynamic read avoids array access"
    "nums[" compact

let test_midnight_qualified_dynamic_array_element_default_initializer_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. QUALIFIED-DYNAMIC-ARRAY-ELEMENT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 GROUP-A.
   05 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    MOVE NUMS OF GROUP-A(INPUT-IDX) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT QUALIFIED-DYNAMIC-ARRAY-ELEMENT.
|}
  in
  let program =
    parse_source ~filename:"qualified_dynamic_array_element.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "qualified default OCCURS values should feed dynamic reads"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "qualified default dynamic OCCURS read has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "qualified default dynamic OCCURS read discloses zero"
    "out_value = disclose((input_idx == 1 ? 0 : (input_idx == 2 ? 0 : 0)));"
    compact;
  assert_not_contains "qualified default dynamic OCCURS avoids array access"
    "group_a_nums[" compact

let test_midnight_dynamic_array_element_arithmetic_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DYNAMIC-ARRAY-ELEMENT-ARITHMETIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-VALUE PIC 9.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-VALUE INPUT-IDX.
    ADD INPUT-VALUE TO NUMS(INPUT-IDX).
    MOVE NUMS(INPUT-IDX) TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT DYNAMIC-ARRAY-ELEMENT-ARITHMETIC.
|}
  in
  let program =
    parse_source ~filename:"dynamic_array_element_arithmetic.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic OCCURS arithmetic should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS arithmetic has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "dynamic OCCURS arithmetic updates first slot"
    "const nums__occurs_1_snapshot_1 = (input_idx == 1 ? (0 + input_value) : 0);"
    compact;
  assert_contains "dynamic OCCURS arithmetic updates second slot"
    "const nums__occurs_2_snapshot_2 = (input_idx == 2 ? (0 + input_value) : 0);"
    compact;
  assert_contains "dynamic OCCURS arithmetic updates third slot"
    "const nums__occurs_3_snapshot_3 = (input_idx == 3 ? (0 + input_value) : 0);"
    compact;
  assert_contains "dynamic OCCURS arithmetic read discloses snapshots"
    "out_value = disclose((input_idx == 1 ? nums__occurs_1_snapshot_1 : (input_idx == 2 ? nums__occurs_2_snapshot_2 : nums__occurs_3_snapshot_3)));"
    compact;
  assert_not_contains "dynamic OCCURS arithmetic avoids array access" "nums["
    compact

let test_midnight_compute_from_dynamic_array_element_default_initializer_lowers _
    =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. COMPUTE-FROM-DYNAMIC-ARRAY-ELEMENT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 TOTAL PIC 9.

LINKAGE SECTION.
01 INPUTS.
   05 INPUT-IDX PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING INPUT-IDX.
    COMPUTE TOTAL = NUMS(INPUT-IDX) + 2.
    EXIT-CIRCUIT.

END CONTRACT COMPUTE-FROM-DYNAMIC-ARRAY-ELEMENT.
|}
  in
  let program =
    parse_source ~filename:"compute_from_dynamic_array_element.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "default OCCURS values should feed dynamic compute"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "default dynamic OCCURS compute has range guard"
    "if ((input_idx < 1 || input_idx > 3)) {" compact;
  assert_contains "default dynamic OCCURS compute uses zero"
    "const total: Uint<64> = ((input_idx == 1 ? 0 : (input_idx == 2 ? 0 : 0)) + 2);"
    compact;
  assert_not_contains "default dynamic OCCURS compute avoids array access"
    "nums[" compact

let test_midnight_perform_varying_static_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-STATIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
        ADD I TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-STATIC.
|}
  in
  let program = parse_source ~filename:"perform_varying_static.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static PERFORM VARYING should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first loop index" "const i__1: Uint<64> = 1;" compact;
  assert_contains "first total update"
    "const total__1: Uint<64> = (total + i__1);" compact;
  assert_contains "second loop index" "const i__2: Uint<64> = 2;" compact;
  assert_contains "second total update"
    "const total__2: Uint<64> = (total__1 + i__2);" compact;
  assert_contains "third loop index" "const i__3: Uint<64> = 3;" compact;
  assert_contains "third total update"
    "const total__3: Uint<64> = (total__2 + i__3);" compact;
  assert_contains "loop result disclosure"
    "out_value = disclose(total__3);" compact

let test_midnight_perform_varying_uses_prior_static_assignments _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-PRIOR-STATIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 START-VALUE PIC 9 VALUE 0.
01 STEP-VALUE PIC 9 VALUE 0.
01 LIMIT-VALUE PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 1 TO START-VALUE.
    COMPUTE STEP-VALUE = START-VALUE + 1.
    MOVE 5 TO LIMIT-VALUE.
    PERFORM VARYING I FROM START-VALUE BY STEP-VALUE
        UNTIL I > LIMIT-VALUE
        ADD I TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-PRIOR-STATIC.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_prior_static.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static PERFORM VARYING should use prior local assignments"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "prior static start value" "const i__1: Uint<64> = 1;"
    compact;
  assert_contains "prior static step value" "const i__2: Uint<64> = 3;"
    compact;
  assert_contains "prior static limit includes third iteration"
    "const i__3: Uint<64> = 5;" compact;
  assert_contains "loop result disclosure"
    "out_value = disclose(total__3);" compact

let test_midnight_perform_varying_static_set_condition_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-STATIC-SET-CONDITION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 LOCAL-STATUS PIC 9 VALUE 0.
   88 STATUS-READY VALUE 1.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 1
        SET STATUS-READY TO TRUE
    END-PERFORM.
    MOVE LOCAL-STATUS TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-STATIC-SET-CONDITION.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_static_set_condition.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static PERFORM VARYING should lower condition-name SET"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "static condition-name SET writes associated field"
    "const local_status__1: Uint<64> = 1;" compact;
  assert_contains "static condition-name SET disclosure uses latest binding"
    "out_value = disclose(local_status__1);" compact;
  assert_not_contains "static condition-name SET should not use dynamic unroll"
    "PERFORM-UNROLL-LIMIT" compact

let test_midnight_perform_varying_dynamic_until_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-UNTIL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        ADD I TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-UNTIL.
|}
  in
  let program = parse_source ~filename:"perform_varying_dynamic_until.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING should lower with runtime guards"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic varying initializes first index"
    "const i__1: Uint<64> = (true ? 1 : i);" compact;
  assert_contains "dynamic varying first active guard"
    "const __perform_active_1 = (true && !(i__1 > limit));" compact;
  assert_contains "dynamic varying conditionally updates total"
    "const total__1: Uint<64> = (__perform_active_1 ? (total + i__1) : total);"
    compact;
  assert_contains "dynamic varying carries active state"
    "const i__2: Uint<64> = (__perform_active_1 ? 2 : i__1);" compact;
  assert_contains "dynamic varying emits unroll guard"
    "PERFORM-UNROLL-LIMIT: PERFORM VARYING did not reach its UNTIL condition within 512 unrolled iterations"
    compact;
  assert_contains "dynamic varying result disclosure uses guarded final total"
    "out_value = disclose(total__512);" compact

let test_midnight_perform_varying_dynamic_runtime_bounds_lower _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-BOUNDS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 START-VALUE PIC 9.
   05 STEP-VALUE PIC 9.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING START-VALUE STEP-VALUE LIMIT.
    PERFORM VARYING I FROM START-VALUE BY STEP-VALUE UNTIL I > LIMIT
        ADD I TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-BOUNDS.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_bounds.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING runtime bounds should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime varying snapshots start value"
    "const __perform_from_1 = start_value;" compact;
  assert_contains "runtime varying snapshots step value"
    "const __perform_step_2 = step_value;" compact;
  assert_contains "runtime varying rejects zero step locally"
    "PERFORM-ZERO-STEP: PERFORM VARYING BY value must not be zero"
    compact;
  assert_contains "runtime varying first index uses start snapshot"
    "const i__1: Uint<64> = (true ? __perform_from_1 : i);" compact;
  assert_contains "runtime varying first active guard uses runtime limit"
    "const __perform_active_3 = (true && !(i__1 > limit));" compact;
  assert_contains "runtime varying conditionally updates body"
    "const total__1: Uint<64> = (__perform_active_3 ? (total + i__1) : total);"
    compact;
  assert_contains "runtime varying carries dynamic index"
    "const __perform_index_4 = (__perform_active_3 ? (__perform_from_1 + __perform_step_2) : __perform_from_1);"
    compact;
  assert_contains "runtime varying result disclosure uses guarded total"
    "out_value = disclose(total__512);" compact

let test_midnight_perform_varying_private_runtime_bound_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-PRIVATE-BOUND.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 SECRET-START PIC 9.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM SECRET-START BY 1 UNTIL I > LIMIT
        CONTINUE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-PRIVATE-BOUND.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_private_bound.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-004" ir.diagnostics

let test_midnight_perform_varying_dynamic_disclosure_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        MOVE I TO OUT-VALUE WITH DISCLOSURE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-DISCLOSURE.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING disclosure move should lower with a public guard"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic varying disclosure guard"
    "if (__perform_active_1) {" compact;
  assert_contains "dynamic varying guarded disclosure"
    "out_value = disclose(i__1);" compact;
  assert_contains "dynamic varying disclosure preserves unroll guard"
    "PERFORM-UNROLL-LIMIT: PERFORM VARYING did not reach its UNTIL condition within 512 unrolled iterations"
    compact

let test_midnight_perform_varying_dynamic_map_disclosure_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-MAP-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 INPUTS.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        MOVE I TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-MAP-DISCLOSURE.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_map_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING map disclosure move should lower with a public guard"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic varying map disclosure guard"
    "if (__perform_active_1) {" compact;
  assert_contains "dynamic varying guarded map insert"
    "balances.insert(disclose(account_key), disclose(i__1));" compact;
  assert_not_contains "dynamic varying map disclosure should not assign lookup"
    "balances.lookup(account_key) =" compact

let test_midnight_perform_varying_dynamic_map_add_disclosure_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-MAP-ADD-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 INPUTS.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        ADD I TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-MAP-ADD-DISCLOSURE.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_map_add_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING map ADD WITH DISCLOSURE should lower with a public guard"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic varying guarded map add insert"
    "balances.insert(disclose(account_key), disclose((balances.lookup(account_key) + i__1)));"
    compact;
  assert_not_contains "dynamic varying map add should not assign lookup"
    "balances.lookup(account_key) =" compact

let test_midnight_perform_varying_dynamic_map_add_occurs_key_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-MAP-ADD-OCCURS-KEY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 KEYS PIC X(32) OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 INPUTS.
   05 PASSING-KEY OCTET-VECTOR LENGTH 32.
   05 POS PIC 9.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING PASSING-KEY POS LIMIT.
    MOVE PASSING-KEY TO KEYS(2).
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        ADD I TO BALANCES(KEYS(POS)) WITH DISCLOSURE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-MAP-ADD-OCCURS-KEY.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_map_add_occurs_key.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING map ADD OCCURS key should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic map ADD OCCURS key guard is active-aware"
    "__perform_active_1 && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic map ADD OCCURS key uses materialized value"
    "pos == 2 ? passing_key" compact;
  assert_contains "dynamic map ADD uses guarded key lookup"
    "balances.lookup((pos == 1 ?" compact;
  assert_not_contains "dynamic map ADD OCCURS key avoids raw array access"
    "keys[" compact

let test_midnight_perform_varying_dynamic_set_condition_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-SET-CONDITION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 LOCAL-STATUS PIC 9 VALUE 0.
   88 STATUS-READY VALUE 1.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        SET STATUS-READY TO TRUE
    END-PERFORM.
    MOVE LOCAL-STATUS TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-SET-CONDITION.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_set_condition.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING SET condition-name should lower matching field"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic condition-name SET is active-guarded"
    "const local_status__1: Uint<64> = (__perform_active_1 ? 1 : local_status);"
    compact;
  assert_contains "condition-name SET disclosure uses latest binding"
    "out_value = disclose(local_status__512);" compact

let test_midnight_perform_varying_dynamic_set_condition_false_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-SET-CONDITION-FALSE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 LOCAL-STATUS PIC 9 VALUE 0.
   88 STATUS-READY VALUE 1.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        SET STATUS-READY TO FALSE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-SET-CONDITION-FALSE.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_set_condition_false.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TYPE-002" ir.diagnostics;
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_not_contains "ill-typed false SET should not emit guarded assignment"
    "const local_status__1" compact

let test_midnight_perform_varying_dynamic_set_occurs_read_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-SET-OCCURS-READ.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 SELECTED PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        SET SELECTED TO NUMS(POS)
    END-PERFORM.
    MOVE SELECTED TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-SET-OCCURS-READ.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_set_occurs_read.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING SET OCCURS read should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic SET OCCURS range guard is active-aware"
    "__perform_active_1 && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic SET OCCURS read uses finite conditional"
    "pos == 2 ? 8" compact;
  assert_contains "dynamic SET OCCURS assignment is active-guarded"
    "const selected__1: Uint<64> = (__perform_active_1 ?" compact;
  assert_contains "dynamic SET OCCURS disclosure uses final binding"
    "out_value = disclose(selected__512);" compact;
  assert_not_contains "dynamic SET OCCURS avoids raw array access" "nums["
    compact

let test_midnight_perform_varying_dynamic_display_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-DISPLAY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        DISPLAY I
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-DISPLAY.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_display.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING DISPLAY should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic DISPLAY is active-guarded"
    "if (__perform_active_1) {" compact;
  assert_contains "dynamic DISPLAY renders source comment"
    "// DISPLAY I" compact

let test_midnight_perform_varying_dynamic_move_occurs_read_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-MOVE-OCCURS-READ.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 SELECTED PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        MOVE NUMS(POS) TO SELECTED
    END-PERFORM.
    MOVE SELECTED TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-MOVE-OCCURS-READ.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_move_occurs_read.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING MOVE OCCURS read should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic loop OCCURS read range guard is active-aware"
    "__perform_active_1 && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic loop OCCURS read uses finite conditional"
    "pos == 2 ? 8" compact;
  assert_contains "dynamic loop OCCURS read assignment is active-guarded"
    "const selected__1: Uint<64> = (__perform_active_1 ?" compact;
  assert_contains "dynamic loop OCCURS read disclosure uses final binding"
    "out_value = disclose(selected__512);" compact;
  assert_not_contains "dynamic loop OCCURS read avoids raw array access"
    "nums[" compact

let test_midnight_perform_varying_dynamic_display_occurs_read_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-DISPLAY-OCCURS-READ.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NUMS PIC 9 OCCURS 3 TIMES.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    MOVE 1 TO NUMS(1).
    MOVE 2 TO NUMS(2).
    MOVE 3 TO NUMS(3).
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        DISPLAY NUMS(POS)
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-DISPLAY-OCCURS-READ.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_display_occurs_read.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING DISPLAY OCCURS read should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic DISPLAY OCCURS range guard is active-aware"
    "__perform_active_1 && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic DISPLAY OCCURS remains active-guarded"
    "if (__perform_active_1) {" compact;
  assert_contains "dynamic DISPLAY OCCURS renders source comment"
    "// DISPLAY NUMS(POS)" compact;
  assert_not_contains "dynamic DISPLAY OCCURS avoids raw array access"
    "nums[" compact

let test_midnight_perform_varying_dynamic_add_occurs_read_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-ADD-OCCURS-READ.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    MOVE 4 TO NUMS(1).
    MOVE 6 TO NUMS(2).
    MOVE 9 TO NUMS(3).
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        ADD NUMS(POS) TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-ADD-OCCURS-READ.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_add_occurs_read.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING ADD OCCURS read should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic ADD OCCURS range guard is active-aware"
    "__perform_active_1 && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic ADD OCCURS read uses finite conditional"
    "pos == 2 ? 6" compact;
  assert_contains "dynamic ADD OCCURS assignment is active-guarded"
    "const total__1: Uint<64> = (__perform_active_1 ?" compact;
  assert_not_contains "dynamic ADD OCCURS avoids raw array access"
    "nums[" compact

let test_midnight_perform_varying_dynamic_compute_occurs_read_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-COMPUTE-OCCURS-READ.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    MOVE 2 TO NUMS(1).
    MOVE 3 TO NUMS(2).
    MOVE 5 TO NUMS(3).
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        COMPUTE TOTAL = NUMS(POS) + I
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-COMPUTE-OCCURS-READ.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_compute_occurs_read.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING COMPUTE OCCURS read should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic COMPUTE OCCURS range guard is active-aware"
    "__perform_active_1 && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic COMPUTE OCCURS read uses finite conditional"
    "pos == 2 ? 3" compact;
  assert_contains "dynamic COMPUTE OCCURS expression includes loop index"
    "+ i" compact;
  assert_not_contains "dynamic COMPUTE OCCURS avoids raw array access"
    "nums[" compact

let test_midnight_perform_varying_dynamic_disclosure_occurs_read_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-DISCLOSURE-OCCURS-READ.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    MOVE 5 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        MOVE NUMS(POS) TO OUT-VALUE WITH DISCLOSURE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-DISCLOSURE-OCCURS-READ.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_disclosure_occurs_read.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING disclosure OCCURS read should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic disclosure OCCURS range guard is active-aware"
    "__perform_active_1 && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic disclosure OCCURS read uses finite conditional"
    "pos == 2 ? 8" compact;
  assert_contains "dynamic disclosure OCCURS writes disclosed finite value"
    "out_value = disclose((pos == 1 ? 5" compact;
  assert_not_contains "dynamic disclosure OCCURS avoids raw array access"
    "nums[" compact

let test_midnight_perform_varying_dynamic_add_disclosure_occurs_read_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-ADD-DISCLOSURE-OCCURS-READ.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NUMS PIC 9 OCCURS 3 TIMES.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    MOVE 4 TO NUMS(1).
    MOVE 6 TO NUMS(2).
    MOVE 9 TO NUMS(3).
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        ADD NUMS(POS) TO OUT-VALUE WITH DISCLOSURE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-ADD-DISCLOSURE-OCCURS-READ.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_add_disclosure_occurs_read.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING ADD disclosure OCCURS read should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic ADD disclosure OCCURS range guard is active-aware"
    "__perform_active_1 && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic ADD disclosure OCCURS read uses finite conditional"
    "pos == 2 ? 6" compact;
  assert_contains "dynamic ADD disclosure OCCURS writes disclosed sum"
    "out_value = disclose((out_value + (pos == 1 ? 4" compact;
  assert_not_contains "dynamic ADD disclosure OCCURS avoids raw array access"
    "nums[" compact

let test_midnight_perform_varying_dynamic_if_occurs_condition_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-IF-OCCURS-CONDITION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 FLAG PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    MOVE 2 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        IF NUMS(POS) > 5
            MOVE 1 TO FLAG
        ELSE
            MOVE 2 TO FLAG
        END-IF
    END-PERFORM.
    MOVE FLAG TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-IF-OCCURS-CONDITION.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_if_occurs_condition.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING IF OCCURS condition should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic IF OCCURS condition range guard is active-aware"
    "__perform_active_1 && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic IF OCCURS condition uses finite conditional"
    "pos == 2 ? 8" compact;
  assert_contains "dynamic IF OCCURS condition is snapshotted"
    "const __dynamic_if_condition_2 = (__perform_active_1 ?" compact;
  assert_contains "dynamic IF OCCURS branch assignment is active-guarded"
    "const flag__1: Uint<64> = ((__perform_active_1 && (__dynamic_if_condition_2)) ? 1 : flag);"
    compact;
  assert_not_contains "dynamic IF OCCURS condition avoids raw array access"
    "nums[" compact

let test_midnight_perform_varying_dynamic_evaluate_occurs_condition_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-EVALUATE-OCCURS-CONDITION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 FLAG PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    MOVE 2 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        EVALUATE TRUE
            WHEN NUMS(POS) > 5
                MOVE 1 TO FLAG
            WHEN OTHER
                MOVE 2 TO FLAG
        END-EVALUATE
    END-PERFORM.
    MOVE FLAG TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-EVALUATE-OCCURS-CONDITION.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_evaluate_occurs_condition.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING EVALUATE OCCURS condition should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic EVALUATE OCCURS condition range guard is active-aware"
    "__perform_active_1 && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic EVALUATE OCCURS condition uses finite conditional"
    "pos == 2 ? 8" compact;
  assert_contains "dynamic EVALUATE OCCURS condition is snapshotted"
    "const __dynamic_evaluate_condition_2 = (__perform_active_1 ?" compact;
  assert_contains "dynamic EVALUATE OCCURS branch assignment is active-guarded"
    "const flag__1: Uint<64> = ((__perform_active_1 && (__dynamic_evaluate_condition_2)) ? 1 : flag);"
    compact;
  assert_not_contains
    "dynamic EVALUATE OCCURS condition avoids raw array access" "nums["
    compact

let test_midnight_perform_varying_dynamic_until_occurs_condition_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-UNTIL-OCCURS-CONDITION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    MOVE 2 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    PERFORM VARYING I FROM 1 BY 1 UNTIL NUMS(POS) > LIMIT
        ADD I TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-UNTIL-OCCURS-CONDITION.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_until_occurs_condition.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING UNTIL OCCURS condition should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains
    "dynamic VARYING UNTIL OCCURS condition range guard is active-aware"
    "true && (pos < 1 || pos > 3)" compact;
  assert_contains
    "dynamic VARYING UNTIL OCCURS condition uses finite conditional"
    "pos == 2 ? 8" compact;
  assert_contains
    "dynamic VARYING UNTIL OCCURS condition feeds active guard"
    "const __perform_active_1 = (true && !((pos == 1 ? 2 : (pos == 2 ? 8 : 13)) > limit));"
    compact;
  assert_not_contains
    "dynamic VARYING UNTIL OCCURS condition avoids raw array access" "nums["
    compact

let test_midnight_perform_varying_dynamic_display_witness_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-DISPLAY-WITNESS.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 SECRET-VALUE PIC 9.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        DISPLAY SECRET-VALUE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-DISPLAY-WITNESS.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_display_witness.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PRIVACY-001" ir.diagnostics;
  assert_bool "witness DISPLAY should not report unsupported dynamic body"
    (not
       (List.exists
          (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
            d.code = "MIDNIGHT-PERFORM-004")
          ir.diagnostics))

let test_midnight_perform_varying_dynamic_data_constr_call_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-DATA-CONSTR-CALL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 FIELD-TAG PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 RAW-DATUM USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT RAW-DATUM.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        CALL "data-constr-tag" USING RAW-DATUM
            RETURNING FIELD-TAG
    END-PERFORM.
    MOVE FIELD-TAG TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-DATA-CONSTR-CALL.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_data_constr_call.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING data-constr CALL should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic data-constr CALL is active-guarded"
    "const field_tag__1: Uint<64> = (__perform_active_1 ? data_constr_tag(raw_datum) : field_tag);"
    compact;
  assert_contains "dynamic data-constr CALL disclosure uses final binding"
    "out_value = disclose(field_tag__512);" compact

let test_midnight_perform_varying_dynamic_data_constr_call_occurs_read_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-DATA-CONSTR-CALL-OCCURS-READ.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 DATUMS USAGE DATA OCCURS 3 TIMES.
01 FIELD-TAG PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        CALL "data-constr-tag" USING DATUMS(POS)
            RETURNING FIELD-TAG
    END-PERFORM.
    MOVE FIELD-TAG TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-DATA-CONSTR-CALL-OCCURS-READ.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_data_constr_call_occurs_read.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING data-constr CALL OCCURS read should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic data-constr CALL OCCURS range guard is active-aware"
    "__perform_active_1 && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic data-constr CALL OCCURS read uses finite conditional"
    "pos == 2 ? 0" compact;
  assert_contains "dynamic data-constr CALL OCCURS argument is guarded"
    "data_constr_tag((pos == 1 ? 0" compact;
  assert_not_contains "dynamic data-constr CALL OCCURS avoids raw array access"
    "datums[" compact

let test_midnight_perform_varying_dynamic_data_constr_call_bad_index_is_diagnostic
    _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-DATA-CONSTR-CALL-BAD-INDEX.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 IDX PIC 9 VALUE 0.
01 FIELD-NUM PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 RAW-DATUM USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT RAW-DATUM.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        CALL "data-constr-field-int" USING RAW-DATUM IDX
            RETURNING FIELD-NUM
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-DATA-CONSTR-CALL-BAD-INDEX.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_data_constr_call_bad_index.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-DATA-CONSTR-001" ir.diagnostics;
  assert_bool "bad data-constr CALL should not report unsupported dynamic body"
    (not
       (List.exists
          (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
            d.code = "MIDNIGHT-PERFORM-004")
          ir.diagnostics))

let test_midnight_perform_varying_dynamic_string_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-STRING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 PART-A PIC X(2) VALUE "AB".
01 PART-B PIC X(3) VALUE "CDE".
01 JOINED PIC X(5) VALUE "-----".

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC X(5).

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        STRING PART-A DELIMITED BY SIZE
               PART-B DELIMITED BY SIZE
            INTO JOINED
        END-STRING
    END-PERFORM.
    MOVE JOINED TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-STRING.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_string.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING STRING should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic STRING is active-guarded"
    "const joined__1: Bytes<5> = (__perform_active_1 ? Bytes[...part_a, ...part_b] : joined);"
    compact;
  assert_contains "dynamic STRING disclosure uses final binding"
    "out_value = disclose(joined__512);" compact

let test_midnight_perform_varying_dynamic_string_runtime_delimiter_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-STRING-RUNTIME-DELIMITER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 SOURCE-VALUE PIC X(5) VALUE "AB-CD".
01 JOINED PIC X(2) VALUE "--".

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 DELIM PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT DELIM.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED END-STRING
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-STRING-RUNTIME-DELIMITER.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_string_runtime_delimiter.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING runtime delimiter STRING should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic runtime delimiter guard is active-aware"
    "__perform_active_1 && !("
    compact;
  assert_contains "dynamic runtime delimiter required position is checked"
    "slice<1>(source_value, 2) == delim"
    compact;
  assert_contains "dynamic runtime delimiter rejects wrong position"
    "assert(false, \"STRING-DELIMITER-RANGE: STRING delimiter DELIM must first occur at byte 2\");"
    compact;
  assert_contains "dynamic runtime delimiter assignment is active-guarded"
    "const joined__1: Bytes<2> = (__perform_active_1 ? slice<2>(source_value, 0) : joined);"
    compact

let test_midnight_perform_varying_dynamic_string_runtime_delimiter_impossible_width_is_diagnostic
    _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-STRING-RUNTIME-DELIMITER-IMPOSSIBLE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 SOURCE-VALUE PIC X(5) VALUE "ABCDE".
01 JOINED PIC X(2) VALUE "--".

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 DELIM PIC X(4).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT DELIM.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED END-STRING
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-STRING-RUNTIME-DELIMITER-IMPOSSIBLE.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_string_runtime_delimiter_impossible.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-SIZE-001" ir.diagnostics

let test_midnight_perform_varying_dynamic_string_pointer_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-STRING-POINTER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 PART-A PIC X(2) VALUE "AB".
01 JOINED PIC X(5) VALUE "-----".
01 PTR PIC 9 VALUE 1.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        STRING PART-A DELIMITED BY SIZE
            INTO JOINED
            WITH POINTER PTR
        END-STRING
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-STRING-POINTER.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_string_pointer.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING STRING POINTER should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic string pointer first write is active-guarded"
    "const joined__1: Bytes<5> = (__perform_active_1 ? Bytes[...part_a, ...slice<3>(joined, 2)] : joined);"
    compact;
  assert_contains "dynamic string pointer first update is active-guarded"
    "const ptr__1: Uint<64> = (__perform_active_1 ? 3 : ptr);" compact;
  assert_contains "dynamic string pointer later write uses current pointer"
    "ptr__1 == 3 ? Bytes[...slice<2>(joined__1, 0), ...part_a, ...slice<1>(joined__1, 4)]"
    compact;
  assert_contains "dynamic string pointer runtime guard is active-aware"
    "__perform_active_2 && !("
    compact;
  assert_contains "dynamic string pointer runtime guard rejects"
    "assert(false, \"STRING-POINTER-RANGE: STRING POINTER PTR must fit the selected STRING width\");"
    compact

let test_midnight_perform_varying_dynamic_string_runtime_delimiter_pointer_lowers
    _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-STRING-RUNTIME-DELIMITER-POINTER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 SOURCE-VALUE PIC X(5) VALUE "AB-CD".
01 JOINED PIC X(5) VALUE "WXYZQ".
01 PTR PIC 9 VALUE 3.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 DELIM PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT DELIM.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        STRING SOURCE-VALUE DELIMITED BY DELIM
            INTO JOINED
            WITH POINTER PTR
        END-STRING
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-STRING-RUNTIME-DELIMITER-POINTER.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_string_runtime_delimiter_pointer.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING runtime delimiter STRING POINTER should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic runtime delimiter pointer guard is active-aware"
    "__perform_active_1 && !("
    compact;
  assert_contains "dynamic runtime delimiter pointer checks selected delimiter"
    "slice<1>(source_value, 2) == delim"
    compact;
  assert_contains "dynamic runtime delimiter pointer preserves target edges"
    "Bytes[...slice<2>(joined, 0), ...slice<2>(source_value, 0), ...slice<1>(joined, 4)]"
    compact;
  assert_contains "dynamic runtime delimiter pointer advances by selected width"
    "? 5"
    compact

let test_midnight_perform_varying_dynamic_string_default_target_lowers
    _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-STRING-UNINITIALIZED-TARGET.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 PART-A PIC X(2) VALUE "AB".
01 PART-B PIC X(3) VALUE "CDE".
01 JOINED PIC X(5).

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        STRING PART-A DELIMITED BY SIZE
               PART-B DELIMITED BY SIZE
            INTO JOINED
        END-STRING
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-STRING-UNINITIALIZED-TARGET.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_string_uninitialized_target.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING STRING should use default target bytes"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic string default target is emitted"
    "const joined: Bytes<5> = pad(5, \"\");" compact;
  assert_contains "dynamic string default target is inactive fallback"
    "const joined__1: Bytes<5> = (__perform_active_1 ? Bytes[...part_a, ...part_b] : joined);"
    compact

let test_midnight_perform_varying_dynamic_unstring_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-UNSTRING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 SOURCE-VALUE PIC X(7) VALUE "AB|CD!!".
01 LEFT-PART PIC X(2) VALUE "--".
01 RIGHT-PART PIC X(2) VALUE "--".
01 FIELD-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-LEFT PIC X(2).
01 OUT-RIGHT PIC X(2).
01 OUT-COUNT PIC 9.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 DELIM PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT DELIM.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        UNSTRING SOURCE-VALUE
            DELIMITED BY DELIM
            INTO LEFT-PART RIGHT-PART
            TALLYING FIELD-COUNT
        END-UNSTRING
    END-PERFORM.
    MOVE LEFT-PART TO OUT-LEFT WITH DISCLOSURE.
    MOVE RIGHT-PART TO OUT-RIGHT WITH DISCLOSURE.
    MOVE FIELD-COUNT TO OUT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-UNSTRING.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_unstring.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING UNSTRING should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNSTRING delimiter guard is active-aware"
    "__perform_active_1 &&" compact;
  assert_contains "dynamic UNSTRING required position is checked"
    "slice<1>(source_value, 2) == delim" compact;
  assert_contains "dynamic UNSTRING first target is active-guarded"
    "const left_part__1: Bytes<2> = (__perform_active_1 ? slice<2>(source_value, 0) : left_part);"
    compact;
  assert_contains "dynamic UNSTRING second target is active-guarded"
    "const right_part__1: Bytes<2> = (__perform_active_1 ? slice<2>(source_value, 3) : right_part);"
    compact;
  assert_contains "dynamic UNSTRING tallying is active-guarded"
    "const field_count__1: Uint<64> = (__perform_active_1 ? 2 : field_count);"
    compact;
  assert_contains "dynamic UNSTRING disclosure uses final left binding"
    "out_left = disclose(left_part__512);" compact;
  assert_contains "dynamic UNSTRING disclosure uses final count binding"
    "out_count = disclose(field_count__512);" compact

let test_midnight_perform_varying_dynamic_unstring_pointer_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-UNSTRING-POINTER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 SOURCE-VALUE PIC X(7) VALUE "AB|CD!!".
01 LEFT-PART PIC X(2) VALUE "--".
01 RIGHT-PART PIC X(2) VALUE "--".
01 SCAN-PTR PIC 9 VALUE 1.
01 FIELD-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        UNSTRING SOURCE-VALUE
            DELIMITED BY "|"
            INTO LEFT-PART RIGHT-PART
            WITH POINTER SCAN-PTR
            TALLYING FIELD-COUNT
        END-UNSTRING
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-UNSTRING-POINTER.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_unstring_pointer.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING UNSTRING POINTER should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNSTRING pointer target is active-guarded"
    "const left_part__1: Bytes<2> = (__perform_active_1 ? slice<2>(source_value, 0) : left_part);"
    compact;
  assert_contains "dynamic UNSTRING pointer update is active-guarded"
    "const scan_ptr__1: Uint<64> = (__perform_active_1 ? 8 : scan_ptr);"
    compact;
  assert_contains "dynamic UNSTRING runtime pointer guard is active-aware"
    "__perform_active_2 && (scan_ptr__1 < 1 || scan_ptr__1 > 3)"
    compact;
  assert_contains "dynamic UNSTRING runtime pointer selects shifted target"
    "scan_ptr__1 == 2 ? slice<2>(source_value, 1)" compact;
  assert_contains "dynamic UNSTRING pointer guard rejects"
    "UNSTRING-POINTER-RANGE" compact;
  assert_contains "dynamic UNSTRING pointer tallying is active-guarded"
    "const field_count__1: Uint<64> = (__perform_active_1 ? 2 : field_count);"
    compact

let test_midnight_perform_varying_dynamic_inspect_tallying_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-INSPECT-TALLYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NEEDLE PIC X VALUE "A".
01 CHAR-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 PASSING-TEXT PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT PASSING-TEXT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        INSPECT PASSING-TEXT TALLYING CHAR-COUNT FOR ALL NEEDLE
    END-PERFORM.
    MOVE CHAR-COUNT TO OUT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-INSPECT-TALLYING.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_inspect_tallying.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING INSPECT TALLYING should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic INSPECT TALLYING is active-guarded"
    "const char_count__1: Uint<64> = (__perform_active_1 ?" compact;
  assert_contains "dynamic INSPECT TALLYING uses bounded slice"
    "slice<1>(passing_text, 0) == needle" compact;
  assert_contains "dynamic INSPECT TALLYING disclosure uses final binding"
    "out_count = disclose(char_count__512);" compact

let test_midnight_perform_varying_dynamic_inspect_occurs_tallying_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-INSPECT-OCCURS-TALLYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 NEEDLE PIC 9 VALUE 7.
01 CHAR-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 INPUT-VALUE PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT INPUT-VALUE.
    MOVE 7 TO NUMS(1).
    MOVE INPUT-VALUE TO NUMS(2).
    MOVE 7 TO NUMS(3).
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        INSPECT NUMS TALLYING CHAR-COUNT FOR ALL NEEDLE
    END-PERFORM.
    MOVE CHAR-COUNT TO OUT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-INSPECT-OCCURS-TALLYING.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_inspect_occurs_tallying.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING OCCURS INSPECT should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic OCCURS INSPECT is active-guarded"
    "const char_count__1: Uint<64> = (__perform_active_1 ?" compact;
  assert_contains "dynamic OCCURS INSPECT uses materialized input"
    "input_value == needle" compact;
  assert_contains "dynamic OCCURS INSPECT disclosure uses final binding"
    "out_count = disclose(char_count__512);" compact;
  assert_not_contains "dynamic OCCURS INSPECT avoids array access" "nums["
    compact

let test_midnight_perform_varying_dynamic_inspect_any_asset_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-INSPECT-ANY-ASSET.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 POLICY-ID PIC X(28) VALUE "POLICY".
01 CHAR-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 PASSING-TEXT PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT PASSING-TEXT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        INSPECT PASSING-TEXT TALLYING CHAR-COUNT FOR ANY ASSET OF POLICY-ID
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-INSPECT-ANY-ASSET.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_inspect_any_asset.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-TARGET-001" ir.diagnostics;
  let messages =
    ir.diagnostics
    |> List.map (fun (d : Cabol_midnight.Midnight_ir.diagnostic) -> d.message)
    |> String.concat "\n"
  in
  assert_contains "dynamic INSPECT ANY ASSET target diagnostic is specific"
    "INSPECT ... FOR ANY ASSET OF POLICY-ID reads Cardano txInfo.mint"
    messages

let test_midnight_perform_varying_dynamic_inspect_default_counter_lowers
    _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-INSPECT-UNINITIALIZED-COUNTER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 NEEDLE PIC X VALUE "A".
01 CHAR-COUNT PIC 9.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 PASSING-TEXT PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT PASSING-TEXT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        INSPECT PASSING-TEXT TALLYING CHAR-COUNT FOR ALL NEEDLE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-INSPECT-UNINITIALIZED-COUNTER.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_inspect_uninitialized_counter.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING INSPECT counter should default to zero"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "default counter is emitted"
    "const char_count: Uint<64> = 0;" compact;
  assert_contains "default counter is inactive fallback"
    "const char_count__1: Uint<64> = (__perform_active_1 ?" compact

let test_midnight_perform_varying_dynamic_inspect_replacing_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-INSPECT-REPLACING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TEXT-DATA PIC X(5) VALUE "ABABA".
01 SEARCH-BYTE PIC X VALUE "B".
01 REPLACEMENT-BYTE PIC X VALUE "C".

LEDGER-STORAGE SECTION.
01 OUT-TEXT PIC X(5) VALUE SPACES.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        INSPECT TEXT-DATA REPLACING ALL SEARCH-BYTE BY REPLACEMENT-BYTE
    END-PERFORM.
    MOVE TEXT-DATA TO OUT-TEXT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-INSPECT-REPLACING.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_inspect_replacing.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING INSPECT REPLACING should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic INSPECT REPLACING is active-guarded"
    "const text_data__1: Bytes<5> = (__perform_active_1 ?" compact;
  assert_contains "dynamic INSPECT REPLACING checks bounded slice"
    "slice<1>(text_data, 0) == search_byte" compact;
  assert_contains "dynamic INSPECT REPLACING disclosure uses final binding"
    "out_text = disclose(text_data__512);" compact

let test_midnight_perform_varying_dynamic_inspect_replacing_default_target_lowers
    _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-INSPECT-REPLACING-UNINITIALIZED.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TEXT-DATA PIC X(5).
01 SEARCH-BYTE PIC X VALUE "B".
01 REPLACEMENT-BYTE PIC X VALUE "C".

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        INSPECT TEXT-DATA REPLACING ALL SEARCH-BYTE BY REPLACEMENT-BYTE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-INSPECT-REPLACING-UNINITIALIZED.
|}
  in
  let program =
    parse_source
      ~filename:
        "perform_varying_dynamic_inspect_replacing_uninitialized.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING INSPECT REPLACING should use default target bytes"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "default replacing target is emitted"
    "const text_data: Bytes<5> = pad(5, \"\");" compact;
  assert_contains "default replacing target is inactive fallback"
    "const text_data__1: Bytes<5> = (__perform_active_1 ?" compact

let test_midnight_perform_varying_dynamic_move_corresponding_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-MOVE-CORRESPONDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 WS-SRC.
   05 ALPHA PIC 9 VALUE 7.
   05 BETA  PIC 9 VALUE 11.
   05 GAMMA PIC 9 VALUE 13.
01 WS-DST.
   05 ALPHA PIC 9 VALUE 0.
   05 BETA  PIC 9 VALUE 0.
   05 OMEGA PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        MOVE CORRESPONDING WS-SRC TO WS-DST
    END-PERFORM.
    MOVE ALPHA OF WS-DST TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-MOVE-CORRESPONDING.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_move_corresponding.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING MOVE CORRESPONDING should lower matching local fields"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic corresponding alpha is active-guarded"
    "const ws_dst_alpha__1: Uint<64> = (__perform_active_1 ? ws_src_alpha : ws_dst_alpha);"
    compact;
  assert_contains "dynamic corresponding beta is active-guarded"
    "const ws_dst_beta__1: Uint<64> = (__perform_active_1 ? ws_src_beta : ws_dst_beta);"
    compact;
  assert_not_contains "non-matching field is not copied"
    "ws_dst_omega__1" compact

let test_midnight_perform_varying_dynamic_if_body_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-IF-BODY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 BONUS-FLAG PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT BONUS-FLAG.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        ADD I TO TOTAL
        IF BONUS-FLAG = 1
            ADD 10 TO TOTAL
        ELSE
            ADD 2 TO TOTAL
        END-IF
        ADD 1 TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-IF-BODY.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_if_body.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING should lower runtime IF body"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic IF condition is snapshotted"
    "const __dynamic_if_condition_2 = (__perform_active_1 ? (bonus_flag == 1) : false);"
    compact;
  assert_contains "dynamic IF then branch is guarded"
    "const total__2: Uint<64> = ((__perform_active_1 && (__dynamic_if_condition_2)) ? (total__1 + 10) : total__1);"
    compact;
  assert_contains "dynamic IF else branch is guarded"
    "const total__3: Uint<64> = ((__perform_active_1 && !(__dynamic_if_condition_2)) ? (total__2 + 2) : total__2);"
    compact;
  assert_contains "dynamic IF merges active state"
    "const __perform_active_3 = (__dynamic_if_condition_2 ? (__perform_active_1 && (__dynamic_if_condition_2)) : (__perform_active_1 && !(__dynamic_if_condition_2)));"
    compact;
  assert_contains "dynamic IF merges before following statement"
    "const total__4: Uint<64> = (__perform_active_3 ? (total__3 + 1) : total__3);"
    compact

let test_midnight_perform_varying_private_if_disclosure_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-PRIVATE-IF-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 SECRET-FLAG PIC 9.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        IF SECRET-FLAG = 1
            MOVE I TO OUT-VALUE WITH DISCLOSURE
        END-IF
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-PRIVATE-IF-DISCLOSURE.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_private_if_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PRIVACY-002" ir.diagnostics

let test_midnight_perform_varying_dynamic_disclosure_to_local_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-DISCLOSURE-LOCAL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 LOCAL-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        MOVE I TO LOCAL-VALUE WITH DISCLOSURE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-DISCLOSURE-LOCAL.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_dynamic_disclosure_local.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-004" ir.diagnostics

let test_midnight_perform_varying_dynamic_static_exit_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-STATIC-EXIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        ADD I TO TOTAL
        IF I = 2
            EXIT PERFORM
        END-IF
        ADD 10 TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-STATIC-EXIT.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_static_exit.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM VARYING with static EXIT PERFORM should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first dynamic exit varying suffix lowers"
    "const total__2: Uint<64> = (__perform_active_1 ? (total__1 + 10) : total__1);"
    compact;
  assert_contains "second dynamic exit varying add lowers"
    "const total__3: Uint<64> = (__perform_active_2 ? (total__2 + i__2) : total__2);"
    compact;
  assert_contains "dynamic varying static exit disclosure uses exiting total"
    "out_value = disclose(total__3);" compact;
  assert_not_contains "dynamic varying static exit stops before third index"
    "const i__3" compact;
  assert_not_contains "dynamic varying static exit has no overflow guard"
    "PERFORM-UNROLL-LIMIT" compact

let test_midnight_perform_varying_dynamic_runtime_exit_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-RUNTIME-EXIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 SHOULD-EXIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT SHOULD-EXIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        ADD I TO TOTAL
        IF SHOULD-EXIT = 1
            EXIT PERFORM
        END-IF
        ADD 10 TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-RUNTIME-EXIT.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_runtime_exit.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING runtime EXIT should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime EXIT condition is snapshotted"
    "const __dynamic_if_condition_2 = (__perform_active_1 ? (should_exit == 1) : false);"
    compact;
  assert_contains "runtime EXIT merges active state"
    "const __perform_active_3 = (__dynamic_if_condition_2 ? false : (__perform_active_1 && !(__dynamic_if_condition_2)));"
    compact;
  assert_contains "runtime EXIT guards following body statements"
    "const total__2: Uint<64> = (__perform_active_3 ? (total__1 + 10) : total__1);"
    compact;
  assert_contains "runtime EXIT guards later iterations"
    "const i__2: Uint<64> = (__perform_active_3 ? 2 : i__1);" compact;
  assert_contains "runtime EXIT final disclosure uses guarded accumulator"
    "out_value = disclose(total__1024);" compact

let test_midnight_perform_varying_dynamic_runtime_evaluate_exit_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-RUNTIME-EVALUATE-EXIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 SHOULD-EXIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT SHOULD-EXIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        ADD I TO TOTAL
        EVALUATE SHOULD-EXIT
            WHEN 1
                EXIT PERFORM
            WHEN OTHER
                ADD 10 TO TOTAL
        END-EVALUATE
        ADD 100 TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-RUNTIME-EVALUATE-EXIT.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_runtime_evaluate_exit.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING runtime EVALUATE EXIT should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "runtime EVALUATE EXIT condition is snapshotted"
    "const __dynamic_evaluate_condition_2 = (__perform_active_1 ? (should_exit == 1) : false);"
    compact;
  assert_contains "runtime EVALUATE other branch is guarded"
    "const total__2: Uint<64> = ((__perform_active_1 && !(__dynamic_evaluate_condition_2)) ? (total__1 + 10) : total__1);"
    compact;
  assert_contains "runtime EVALUATE EXIT merges active state"
    "const __perform_active_3 = (__dynamic_evaluate_condition_2 ? false : (__perform_active_1 && !(__dynamic_evaluate_condition_2)));"
    compact;
  assert_contains "runtime EVALUATE EXIT guards following body statements"
    "const total__3: Uint<64> = (__perform_active_3 ? (total__2 + 100) : total__2);"
    compact;
  assert_contains "runtime EVALUATE EXIT guards later iterations"
    "const i__2: Uint<64> = (__perform_active_3 ? 2 : i__1);" compact

let test_midnight_perform_varying_private_runtime_evaluate_exit_is_diagnostic
    _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-PRIVATE-RUNTIME-EVALUATE-EXIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 SECRET-FLAG PIC 9.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        EVALUATE SECRET-FLAG
            WHEN 1
                EXIT PERFORM
            WHEN OTHER
                CONTINUE
        END-EVALUATE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-PRIVATE-RUNTIME-EVALUATE-EXIT.
|}
  in
  let program =
    parse_source
      ~filename:"perform_varying_private_runtime_evaluate_exit.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-008" ir.diagnostics

let test_midnight_perform_varying_dynamic_matching_exit_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-MATCHING-EXIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.
01 FIELD-NUM PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 RAW-DATUM USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT RAW-DATUM.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        EVALUATE MATCHING RAW-DATUM
            WHEN CONSTR 0 (FIELD-NUM)
                ADD FIELD-NUM TO TOTAL
            WHEN CONSTR 1 ()
                EXIT PERFORM
            WHEN OTHER
                ADD 10 TO TOTAL
        END-EVALUATE
        ADD 100 TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-MATCHING-EXIT.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_matching_exit.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING EVALUATE MATCHING EXIT should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "matching first arm condition is snapshotted"
    "const __dynamic_matching_condition_2 = (__perform_active_1 ? (data_constr_tag(raw_datum) == 0) : false);"
    compact;
  assert_contains "matching bind is guarded"
    "const field_num__1: Uint<64> = ((__perform_active_1 && (__dynamic_matching_condition_2)) ? data_constr_field_int(raw_datum, 0) : field_num);"
    compact;
  assert_contains "matching branch body sees bound value"
    "const total__1: Uint<64> = ((__perform_active_1 && (__dynamic_matching_condition_2)) ? (total + field_num__1) : total);"
    compact;
  assert_contains "matching exit arm condition is snapshotted"
    "const __dynamic_matching_condition_3 = ((__perform_active_1 && !(__dynamic_matching_condition_2)) ? (data_constr_tag(raw_datum) == 1) : false);"
    compact;
  assert_contains "matching exit merge deactivates later statements"
    "const __perform_active_4 = (__dynamic_matching_condition_3 ? false : ((__perform_active_1 && !(__dynamic_matching_condition_2)) && !(__dynamic_matching_condition_3)));"
    compact;
  assert_contains "matching exit guards following body statements"
    "const total__3: Uint<64> = (__perform_active_5 ? (total__2 + 100) : total__2);"
    compact

let test_midnight_perform_varying_private_matching_exit_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-PRIVATE-MATCHING-EXIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 SECRET-DATA USAGE DATA.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        EVALUATE MATCHING SECRET-DATA
            WHEN CONSTR 0 ()
                EXIT PERFORM
            WHEN OTHER
                CONTINUE
        END-EVALUATE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-PRIVATE-MATCHING-EXIT.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_private_matching_exit.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-008" ir.diagnostics

let test_midnight_perform_varying_dynamic_reject_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-DYNAMIC-REJECT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 STOP-AT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT STOP-AT.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > LIMIT
        IF I = STOP-AT
            REJECT-TRANSACTION
                BECAUSE "STOPPED"
                CODE "LOOP-STOP"
        END-IF
        ADD I TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-DYNAMIC-REJECT.
|}
  in
  let program =
    parse_source ~filename:"perform_varying_dynamic_reject.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM VARYING reject should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic reject condition is snapshotted"
    "const __dynamic_if_condition_2 = (__perform_active_1 ? (i__1 == stop_at) : false);"
    compact;
  assert_contains "dynamic reject is active-guarded"
    "if ((__perform_active_1 && (__dynamic_if_condition_2))) {" compact;
  assert_contains "dynamic reject renders code and reason"
    "assert(false, \"LOOP-STOP: STOPPED\");" compact;
  assert_contains "dynamic reject preserves later guarded state"
    "const total__1: Uint<64> = (__perform_active_3 ? (total + i__1) : total);"
    compact

let test_midnight_perform_varying_zero_step_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-ZERO-STEP.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING I FROM 1 BY 0 UNTIL I > 3
        CONTINUE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-ZERO-STEP.
|}
  in
  let program = parse_source ~filename:"perform_varying_zero_step.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-004" ir.diagnostics

let test_midnight_perform_varying_unroll_limit_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-VARYING-UNROLL-LIMIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I < 0
        CONTINUE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-VARYING-UNROLL-LIMIT.
|}
  in
  let program = parse_source ~filename:"perform_varying_unroll_limit.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-005" ir.diagnostics

let test_midnight_perform_until_static_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-STATIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM UNTIL I > 3
        ADD I TO TOTAL
        ADD 1 TO I
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-STATIC.
|}
  in
  let program = parse_source ~filename:"perform_until_static.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static PERFORM UNTIL should not produce diagnostics"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first total update"
    "const total__1: Uint<64> = (total + i);" compact;
  assert_contains "first index update" "const i__1: Uint<64> = (i + 1);" compact;
  assert_contains "second total update"
    "const total__2: Uint<64> = (total__1 + i__1);" compact;
  assert_contains "second index update"
    "const i__2: Uint<64> = (i__1 + 1);" compact;
  assert_contains "third total update"
    "const total__3: Uint<64> = (total__2 + i__2);" compact;
  assert_contains "third index update"
    "const i__3: Uint<64> = (i__2 + 1);" compact;
  assert_contains "perform until result disclosure"
    "out_value = disclose(total__3);" compact

let test_midnight_perform_until_static_evaluate_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-STATIC-EVALUATE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM UNTIL I > 3
        EVALUATE TRUE
            WHEN I = 2
                ADD 10 TO TOTAL
            WHEN OTHER
                ADD I TO TOTAL
        END-EVALUATE
        ADD 1 TO I
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-STATIC-EVALUATE.
|}
  in
  let program =
    parse_source ~filename:"perform_until_static_evaluate.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static PERFORM UNTIL with EVALUATE should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first evaluate branch uses index"
    "const total__1: Uint<64> = (total + i);" compact;
  assert_contains "first index update" "const i__1: Uint<64> = (i + 1);"
    compact;
  assert_contains "second evaluate branch uses WHEN condition"
    "const total__2: Uint<64> = (total__1 + 10);" compact;
  assert_contains "second index update"
    "const i__2: Uint<64> = (i__1 + 1);" compact;
  assert_contains "third evaluate branch uses updated index"
    "const total__3: Uint<64> = (total__2 + i__2);" compact;
  assert_contains "third index update"
    "const i__3: Uint<64> = (i__2 + 1);" compact;
  assert_contains "perform until evaluate result disclosure"
    "out_value = disclose(total__3);" compact;
  assert_not_contains "static EVALUATE should not lower a runtime branch"
    "if (" compact

let test_midnight_perform_until_static_disclosure_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-STATIC-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM UNTIL I > 3
        MOVE I TO OUT-VALUE WITH DISCLOSURE
        ADD 1 TO I
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-STATIC-DISCLOSURE.
|}
  in
  let program =
    parse_source ~filename:"perform_until_static_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "static PERFORM UNTIL with disclosure move should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first disclosure uses initial index"
    "out_value = disclose(i);" compact;
  assert_contains "first index update" "const i__1: Uint<64> = (i + 1);"
    compact;
  assert_contains "second disclosure uses updated index"
    "out_value = disclose(i__1);" compact;
  assert_contains "second index update"
    "const i__2: Uint<64> = (i__1 + 1);" compact;
  assert_contains "third disclosure uses updated index"
    "out_value = disclose(i__2);" compact;
  assert_contains "third index update"
    "const i__3: Uint<64> = (i__2 + 1);" compact

let test_midnight_perform_until_uses_prior_static_assignments _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-PRIOR-STATIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 LIMIT-VALUE PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    MOVE 1 TO I.
    MOVE 3 TO LIMIT-VALUE.
    PERFORM UNTIL I > LIMIT-VALUE
        ADD I TO TOTAL
        ADD 1 TO I
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-PRIOR-STATIC.
|}
  in
  let program =
    parse_source ~filename:"perform_until_prior_static.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "static PERFORM UNTIL should use prior local assignments"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "prior static initial index" "const i__1: Uint<64> = 1;"
    compact;
  assert_contains "first until total update"
    "const total__1: Uint<64> = (total + i__1);" compact;
  assert_contains "third until total update"
    "const total__3: Uint<64> = (total__2 + i__3);" compact;
  assert_contains "until loop result disclosure"
    "out_value = disclose(total__3);" compact

let test_midnight_perform_until_static_condition_name_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-STATIC-CONDITION-NAME.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 LOCAL-STATUS PIC 9 VALUE 0.
   88 STATUS-READY VALUE 1.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM UNTIL STATUS-READY
        SET STATUS-READY TO TRUE
    END-PERFORM.
    MOVE LOCAL-STATUS TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-STATIC-CONDITION-NAME.
|}
  in
  let program =
    parse_source ~filename:"perform_until_static_condition_name.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "static PERFORM UNTIL should evaluate condition-name termination"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "condition-name SET terminates static UNTIL"
    "const local_status__1: Uint<64> = 1;" compact;
  assert_contains "condition-name UNTIL disclosure uses final binding"
    "out_value = disclose(local_status__1);" compact;
  assert_not_contains "condition-name UNTIL should not use dynamic unroll"
    "PERFORM-UNTIL-UNROLL-LIMIT" compact

let test_midnight_perform_until_dynamic_condition_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-CONDITION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM UNTIL I > LIMIT
        ADD I TO TOTAL
        ADD 1 TO I
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-CONDITION.
|}
  in
  let program = parse_source ~filename:"perform_until_dynamic_condition.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL should lower with runtime guards"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic until first active guard"
    "const __perform_active_1 = (true && !(i > limit));" compact;
  assert_contains "dynamic until conditionally updates total"
    "const total__1: Uint<64> = (__perform_active_1 ? (total + i) : total);"
    compact;
  assert_contains "dynamic until conditionally updates index"
    "const i__1: Uint<64> = (__perform_active_1 ? (i + 1) : i);"
    compact;
  assert_contains "dynamic until carries active state"
    "const __perform_active_2 = (__perform_active_1 && !(i__1 > limit));"
    compact;
  assert_contains "dynamic until emits unroll guard"
    "PERFORM-UNTIL-UNROLL-LIMIT: PERFORM UNTIL did not reach its UNTIL condition within 512 unrolled iterations"
    compact;
  assert_contains "dynamic until result disclosure uses guarded final total"
    "out_value = disclose(total__512);" compact

let test_midnight_perform_until_dynamic_occurs_condition_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-OCCURS-CONDITION.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 NUMS PIC 9 OCCURS 3 TIMES.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 POS PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT POS.
    MOVE 2 TO NUMS(1).
    MOVE 8 TO NUMS(2).
    MOVE 13 TO NUMS(3).
    PERFORM UNTIL NUMS(POS) > LIMIT
        ADD 1 TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-OCCURS-CONDITION.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_occurs_condition.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL OCCURS condition should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains
    "dynamic UNTIL OCCURS condition range guard is active-aware"
    "true && (pos < 1 || pos > 3)" compact;
  assert_contains "dynamic UNTIL OCCURS condition uses finite conditional"
    "pos == 2 ? 8" compact;
  assert_contains "dynamic UNTIL OCCURS condition feeds active guard"
    "const __perform_active_1 = (true && !((pos == 1 ? 2 : (pos == 2 ? 8 : 13)) > limit));"
    compact;
  assert_not_contains "dynamic UNTIL OCCURS condition avoids raw array access"
    "nums[" compact

let test_midnight_perform_until_dynamic_if_body_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-IF-BODY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 STEP-TWO PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT STEP-TWO.
    PERFORM UNTIL I > LIMIT
        IF STEP-TWO = 1
            ADD 2 TO I
        ELSE
            ADD 1 TO I
        END-IF
    END-PERFORM.
    MOVE I TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-IF-BODY.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_if_body.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL should lower runtime IF body"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL IF condition is snapshotted"
    "const __dynamic_if_condition_2 = (__perform_active_1 ? (step_two == 1) : false);"
    compact;
  assert_contains "dynamic UNTIL IF then branch is guarded"
    "const i__1: Uint<64> = ((__perform_active_1 && (__dynamic_if_condition_2)) ? (i + 2) : i);"
    compact;
  assert_contains "dynamic UNTIL IF else branch is guarded"
    "const i__2: Uint<64> = ((__perform_active_1 && !(__dynamic_if_condition_2)) ? (i__1 + 1) : i__1);"
    compact;
  assert_contains "dynamic UNTIL IF merges active state"
    "const __perform_active_3 = (__dynamic_if_condition_2 ? (__perform_active_1 && (__dynamic_if_condition_2)) : (__perform_active_1 && !(__dynamic_if_condition_2)));"
    compact;
  assert_contains "dynamic UNTIL carries merged value"
    "const __perform_active_4 = (__perform_active_3 && !(i__2 > limit));"
    compact

let test_midnight_perform_until_dynamic_disclosure_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM UNTIL I > LIMIT
        MOVE I TO OUT-VALUE WITH DISCLOSURE
        ADD 1 TO I
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-DISCLOSURE.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM UNTIL disclosure move should lower with a public guard"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic until active guard"
    "const __perform_active_1 = (true && !(i > limit));" compact;
  assert_contains "dynamic until disclosure guard"
    "if (__perform_active_1) {" compact;
  assert_contains "dynamic until guarded disclosure"
    "out_value = disclose(i);" compact;
  assert_contains "dynamic until keeps guarded index update"
    "const i__1: Uint<64> = (__perform_active_1 ? (i + 1) : i);"
    compact;
  assert_contains "dynamic until disclosure preserves unroll guard"
    "PERFORM-UNTIL-UNROLL-LIMIT: PERFORM UNTIL did not reach its UNTIL condition within 512 unrolled iterations"
    compact

let test_midnight_perform_until_dynamic_map_disclosure_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-MAP-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.

LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 INPUTS.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING ACCOUNT-KEY LIMIT.
    PERFORM UNTIL I > LIMIT
        ADD 1 TO I
        MOVE I TO BALANCES(ACCOUNT-KEY) WITH DISCLOSURE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-MAP-DISCLOSURE.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_map_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM UNTIL map disclosure move should lower with a public guard"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic until map disclosure guard"
    "if (__perform_active_1) {" compact;
  assert_contains "dynamic until guarded map insert"
    "balances.insert(disclose(account_key), disclose(i__1));" compact;
  assert_not_contains "dynamic until map disclosure should not assign lookup"
    "balances.lookup(account_key) =" compact

let test_midnight_perform_until_dynamic_subtract_disclosure_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-SUBTRACT-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 100.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM UNTIL I > LIMIT
        SUBTRACT I FROM OUT-VALUE WITH DISCLOSURE
        ADD 1 TO I
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-SUBTRACT-DISCLOSURE.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_subtract_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM UNTIL SUBTRACT WITH DISCLOSURE should lower with a public guard"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic until subtract disclosure guard"
    "if (__perform_active_1) {" compact;
  assert_contains "dynamic until guarded subtract disclosure"
    "out_value = disclose((out_value - i));" compact

let test_midnight_perform_until_dynamic_move_corresponding_disclosure_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-MOVE-CORRESPONDING-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 WS-SRC.
   05 ALPHA PIC 9 VALUE 7.
   05 BETA  PIC 9 VALUE 11.
   05 GAMMA PIC 9 VALUE 13.

LEDGER-STORAGE SECTION.
01 LEDGER-DST.
   05 ALPHA PIC 9 VALUE 0.
   05 BETA  PIC 9 VALUE 0.
   05 OMEGA PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM UNTIL I > LIMIT
        MOVE CORRESPONDING WS-SRC TO LEDGER-DST WITH DISCLOSURE
        ADD 1 TO I
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-MOVE-CORRESPONDING-DISCLOSURE.
|}
  in
  let program =
    parse_source
      ~filename:"perform_until_dynamic_move_corresponding_disclosure.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "dynamic PERFORM UNTIL MOVE CORRESPONDING WITH DISCLOSURE should lower matching ledger fields"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic corresponding disclosure guard"
    "if (__perform_active_1) {" compact;
  assert_contains "dynamic corresponding alpha disclosure"
    "ledger_dst_alpha = disclose(ws_src_alpha);" compact;
  assert_contains "dynamic corresponding beta disclosure"
    "ledger_dst_beta = disclose(ws_src_beta);" compact;
  assert_not_contains "non-matching ledger field is not disclosed"
    "ledger_dst_omega = disclose" compact

let test_midnight_perform_until_dynamic_static_exit_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-STATIC-EXIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM UNTIL I > LIMIT
        ADD I TO TOTAL
        IF I = 2
            EXIT PERFORM
        END-IF
        ADD 1 TO I
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-STATIC-EXIT.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_static_exit.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL with static EXIT PERFORM should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first dynamic until increment lowers"
    "const i__1: Uint<64> = (__perform_active_1 ? (i + 1) : i);"
    compact;
  assert_contains "second dynamic until add exits"
    "const total__2: Uint<64> = (__perform_active_2 ? (total__1 + i__1) : total__1);"
    compact;
  assert_contains "dynamic until static exit disclosure uses exiting total"
    "out_value = disclose(total__2);" compact;
  assert_not_contains "dynamic until static exit stops before second increment"
    "const i__2" compact;
  assert_not_contains "dynamic until static exit has no overflow guard"
    "PERFORM-UNTIL-UNROLL-LIMIT" compact

let test_midnight_perform_until_dynamic_runtime_exit_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-RUNTIME-EXIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 SHOULD-EXIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT SHOULD-EXIT.
    PERFORM UNTIL I > LIMIT
        ADD 1 TO I
        IF SHOULD-EXIT = 1
            EXIT PERFORM
        END-IF
        ADD 10 TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-RUNTIME-EXIT.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_runtime_exit.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL runtime EXIT should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL runtime EXIT condition is snapshotted"
    "const __dynamic_if_condition_2 = (__perform_active_1 ? (should_exit == 1) : false);"
    compact;
  assert_contains "dynamic UNTIL runtime EXIT merges active state"
    "const __perform_active_3 = (__dynamic_if_condition_2 ? false : (__perform_active_1 && !(__dynamic_if_condition_2)));"
    compact;
  assert_contains "dynamic UNTIL runtime EXIT guards following body statements"
    "const total__1: Uint<64> = (__perform_active_3 ? (total + 10) : total);"
    compact;
  assert_contains "dynamic UNTIL runtime EXIT guards later condition"
    "const __perform_active_4 = (__perform_active_3 && !(i__1 > limit));"
    compact;
  assert_contains "dynamic UNTIL runtime EXIT final disclosure"
    "out_value = disclose(total__512);" compact

let test_midnight_perform_until_dynamic_runtime_evaluate_exit_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-RUNTIME-EVALUATE-EXIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 SHOULD-EXIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT SHOULD-EXIT.
    PERFORM UNTIL I > LIMIT
        ADD 1 TO I
        EVALUATE SHOULD-EXIT
            WHEN 1
                EXIT PERFORM
            WHEN OTHER
                ADD 10 TO TOTAL
        END-EVALUATE
        ADD 100 TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-RUNTIME-EVALUATE-EXIT.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_runtime_evaluate_exit.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL runtime EVALUATE EXIT should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL runtime EVALUATE EXIT condition is snapshotted"
    "const __dynamic_evaluate_condition_2 = (__perform_active_1 ? (should_exit == 1) : false);"
    compact;
  assert_contains "dynamic UNTIL runtime EVALUATE other branch is guarded"
    "const total__1: Uint<64> = ((__perform_active_1 && !(__dynamic_evaluate_condition_2)) ? (total + 10) : total);"
    compact;
  assert_contains "dynamic UNTIL runtime EVALUATE EXIT merges active state"
    "const __perform_active_3 = (__dynamic_evaluate_condition_2 ? false : (__perform_active_1 && !(__dynamic_evaluate_condition_2)));"
    compact;
  assert_contains "dynamic UNTIL runtime EVALUATE guards following body statements"
    "const total__2: Uint<64> = (__perform_active_3 ? (total__1 + 100) : total__1);"
    compact;
  assert_contains "dynamic UNTIL runtime EVALUATE guards later condition"
    "const __perform_active_4 = (__perform_active_3 && !(i__1 > limit));"
    compact

let test_midnight_perform_until_dynamic_matching_exit_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-MATCHING-EXIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.
01 FIELD-NUM PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 RAW-DATUM USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT RAW-DATUM.
    PERFORM UNTIL I > LIMIT
        ADD 1 TO I
        EVALUATE MATCHING RAW-DATUM
            WHEN CONSTR 0 (FIELD-NUM)
                ADD FIELD-NUM TO TOTAL
            WHEN CONSTR 1 ()
                EXIT PERFORM
            WHEN OTHER
                ADD 10 TO TOTAL
        END-EVALUATE
        ADD 100 TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-MATCHING-EXIT.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_matching_exit.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL EVALUATE MATCHING EXIT should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL matching condition is snapshotted"
    "const __dynamic_matching_condition_2 = (__perform_active_1 ? (data_constr_tag(raw_datum) == 0) : false);"
    compact;
  assert_contains "dynamic UNTIL matching bind is guarded"
    "const field_num__1: Uint<64> = ((__perform_active_1 && (__dynamic_matching_condition_2)) ? data_constr_field_int(raw_datum, 0) : field_num);"
    compact;
  assert_contains "dynamic UNTIL matching branch body sees bound value"
    "const total__1: Uint<64> = ((__perform_active_1 && (__dynamic_matching_condition_2)) ? (total + field_num__1) : total);"
    compact;
  assert_contains "dynamic UNTIL matching exit arm deactivates"
    "const __perform_active_4 = (__dynamic_matching_condition_3 ? false : ((__perform_active_1 && !(__dynamic_matching_condition_2)) && !(__dynamic_matching_condition_3)));"
    compact;
  assert_contains "dynamic UNTIL matching guards later condition"
    "const __perform_active_6 = (__perform_active_5 && !(i__1 > limit));"
    compact

let test_midnight_perform_until_dynamic_reject_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-REJECT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 STOP-AT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT STOP-AT.
    PERFORM UNTIL I > LIMIT
        ADD 1 TO I
        IF I = STOP-AT
            REJECT-TRANSACTION
                BECAUSE "STOPPED"
                CODE "UNTIL-STOP"
        END-IF
        ADD I TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-REJECT.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_reject.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL reject should lower" (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL reject condition is snapshotted"
    "const __dynamic_if_condition_2 = (__perform_active_1 ? (i__1 == stop_at) : false);"
    compact;
  assert_contains "dynamic UNTIL reject is active-guarded"
    "if ((__perform_active_1 && (__dynamic_if_condition_2))) {" compact;
  assert_contains "dynamic UNTIL reject renders code and reason"
    "assert(false, \"UNTIL-STOP: STOPPED\");" compact;
  assert_contains "dynamic UNTIL reject preserves later guarded state"
    "const total__1: Uint<64> = (__perform_active_3 ? (total + i__1) : total);"
    compact

let test_midnight_perform_until_dynamic_display_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-DISPLAY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM UNTIL I > LIMIT
        DISPLAY I
        ADD 1 TO I
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-DISPLAY.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_display.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL DISPLAY should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL DISPLAY is active-guarded"
    "if (__perform_active_1) {" compact;
  assert_contains "dynamic UNTIL DISPLAY renders source comment"
    "// DISPLAY I" compact

let test_midnight_perform_until_dynamic_data_constr_call_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-DATA-CONSTR-CALL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 FIELD-TAG PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 RAW-DATUM USAGE DATA.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT RAW-DATUM.
    PERFORM UNTIL I > LIMIT
        CALL "data-constr-tag" USING RAW-DATUM
            RETURNING FIELD-TAG
        ADD 1 TO I
    END-PERFORM.
    MOVE FIELD-TAG TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-DATA-CONSTR-CALL.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_data_constr_call.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL data-constr CALL should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL data-constr CALL is active-guarded"
    "const field_tag__1: Uint<64> = (__perform_active_1 ? data_constr_tag(raw_datum) : field_tag);"
    compact;
  assert_contains "dynamic UNTIL data-constr CALL disclosure uses final binding"
    "out_value = disclose(field_tag__512);" compact

let test_midnight_perform_until_dynamic_string_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-STRING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 PART-A PIC X(2) VALUE "AB".
01 PART-B PIC X(3) VALUE "CDE".
01 JOINED PIC X(5) VALUE "-----".

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC X(5).

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM UNTIL I > LIMIT
        STRING PART-A DELIMITED BY SIZE
               PART-B DELIMITED BY SIZE
            INTO JOINED
        END-STRING
        ADD 1 TO I
    END-PERFORM.
    MOVE JOINED TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-STRING.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_string.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL STRING should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL STRING is active-guarded"
    "const joined__1: Bytes<5> = (__perform_active_1 ? Bytes[...part_a, ...part_b] : joined);"
    compact;
  assert_contains "dynamic UNTIL STRING disclosure uses final binding"
    "out_value = disclose(joined__512);" compact

let test_midnight_perform_until_dynamic_string_runtime_delimiter_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-STRING-RUNTIME-DELIMITER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 SOURCE-VALUE PIC X(5) VALUE "AB-CD".
01 JOINED PIC X(2) VALUE "--".

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC X(2).

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 DELIM PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT DELIM.
    PERFORM UNTIL I > LIMIT
        STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED END-STRING
        ADD 1 TO I
    END-PERFORM.
    MOVE JOINED TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-STRING-RUNTIME-DELIMITER.
|}
  in
  let program =
    parse_source
      ~filename:"perform_until_dynamic_string_runtime_delimiter.cabol"
      source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL runtime delimiter STRING should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL runtime delimiter guard is active-aware"
    "__perform_active_1 && !("
    compact;
  assert_contains "dynamic UNTIL runtime delimiter required position is checked"
    "slice<1>(source_value, 2) == delim"
    compact;
  assert_contains "dynamic UNTIL runtime delimiter assignment is active-guarded"
    "const joined__1: Bytes<2> = (__perform_active_1 ? slice<2>(source_value, 0) : joined);"
    compact;
  assert_contains "dynamic UNTIL runtime delimiter disclosure uses final binding"
    "out_value = disclose(joined__512);" compact

let test_midnight_perform_until_dynamic_string_pointer_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-STRING-POINTER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 PART-A PIC X(2) VALUE "AB".
01 JOINED PIC X(5) VALUE "-----".
01 PTR PIC 9 VALUE 1.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC X(5).

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM UNTIL I > LIMIT
        STRING PART-A DELIMITED BY SIZE
            INTO JOINED
            WITH POINTER PTR
        END-STRING
        ADD 1 TO I
    END-PERFORM.
    MOVE JOINED TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-STRING-POINTER.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_string_pointer.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL STRING POINTER should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL string pointer first write is active-guarded"
    "const joined__1: Bytes<5> = (__perform_active_1 ? Bytes[...part_a, ...slice<3>(joined, 2)] : joined);"
    compact;
  assert_contains "dynamic UNTIL string pointer first update is active-guarded"
    "const ptr__1: Uint<64> = (__perform_active_1 ? 3 : ptr);" compact;
  assert_contains "dynamic UNTIL string pointer disclosure uses final binding"
    "out_value = disclose(joined__512);" compact

let test_midnight_perform_until_dynamic_unstring_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-UNSTRING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 SOURCE-VALUE PIC X(7) VALUE "AB|CD!!".
01 LEFT-PART PIC X(2) VALUE "--".
01 RIGHT-PART PIC X(2) VALUE "--".
01 FIELD-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-LEFT PIC X(2).
01 OUT-RIGHT PIC X(2).
01 OUT-COUNT PIC 9.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 DELIM PIC X(1).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT DELIM.
    PERFORM UNTIL I > LIMIT
        UNSTRING SOURCE-VALUE
            DELIMITED BY DELIM
            INTO LEFT-PART RIGHT-PART
            TALLYING FIELD-COUNT
        END-UNSTRING
        ADD 1 TO I
    END-PERFORM.
    MOVE LEFT-PART TO OUT-LEFT WITH DISCLOSURE.
    MOVE RIGHT-PART TO OUT-RIGHT WITH DISCLOSURE.
    MOVE FIELD-COUNT TO OUT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-UNSTRING.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_unstring.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL UNSTRING should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL UNSTRING delimiter guard is active-aware"
    "__perform_active_1 &&" compact;
  assert_contains "dynamic UNTIL UNSTRING required position is checked"
    "slice<1>(source_value, 2) == delim" compact;
  assert_contains "dynamic UNTIL UNSTRING first target is active-guarded"
    "const left_part__1: Bytes<2> = (__perform_active_1 ? slice<2>(source_value, 0) : left_part);"
    compact;
  assert_contains "dynamic UNTIL UNSTRING tallying is active-guarded"
    "const field_count__1: Uint<64> = (__perform_active_1 ? 2 : field_count);"
    compact;
  assert_contains "dynamic UNTIL UNSTRING disclosure uses final binding"
    "out_left = disclose(left_part__512);" compact

let test_midnight_perform_until_dynamic_unstring_pointer_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-UNSTRING-POINTER.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 SOURCE-VALUE PIC X(7) VALUE "AB|CD!!".
01 LEFT-PART PIC X(2) VALUE "--".
01 RIGHT-PART PIC X(2) VALUE "--".
01 SCAN-PTR PIC 9 VALUE 1.

LEDGER-STORAGE SECTION.
01 OUT-PTR PIC 9.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM UNTIL I > LIMIT
        UNSTRING SOURCE-VALUE
            DELIMITED BY "|"
            INTO LEFT-PART RIGHT-PART
            WITH POINTER SCAN-PTR
        END-UNSTRING
        ADD 1 TO I
    END-PERFORM.
    MOVE SCAN-PTR TO OUT-PTR WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-UNSTRING-POINTER.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_unstring_pointer.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL UNSTRING POINTER should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL UNSTRING pointer update is active-guarded"
    "const scan_ptr__1: Uint<64> = (__perform_active_1 ? 8 : scan_ptr);"
    compact;
  assert_contains "dynamic UNTIL UNSTRING runtime pointer guard is active-aware"
    "__perform_active_2 && (scan_ptr__1 < 1 || scan_ptr__1 > 3)"
    compact;
  assert_contains "dynamic UNTIL UNSTRING pointer disclosure uses final binding"
    "out_ptr = disclose(scan_ptr__512);" compact

let test_midnight_perform_until_dynamic_inspect_tallying_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-INSPECT-TALLYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 NEEDLE PIC X VALUE "A".
01 CHAR-COUNT PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-COUNT PIC 9 VALUE 0.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.
   05 PASSING-TEXT PIC X(5).

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT PASSING-TEXT.
    PERFORM UNTIL I > LIMIT
        INSPECT PASSING-TEXT TALLYING CHAR-COUNT FOR ALL NEEDLE
        ADD 1 TO I
    END-PERFORM.
    MOVE CHAR-COUNT TO OUT-COUNT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-INSPECT-TALLYING.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_inspect_tallying.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL INSPECT TALLYING should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL INSPECT TALLYING is active-guarded"
    "const char_count__1: Uint<64> = (__perform_active_1 ?" compact;
  assert_contains "dynamic UNTIL INSPECT TALLYING uses bounded slice"
    "slice<1>(passing_text, 0) == needle" compact;
  assert_contains "dynamic UNTIL INSPECT TALLYING disclosure uses final binding"
    "out_count = disclose(char_count__512);" compact

let test_midnight_perform_until_dynamic_inspect_replacing_lowers _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-DYNAMIC-INSPECT-REPLACING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 TEXT-DATA PIC X(5) VALUE "AAABB".
01 SEARCH-BYTE PIC X VALUE "A".
01 REPLACEMENT-BYTE PIC X VALUE "Z".

LEDGER-STORAGE SECTION.
01 OUT-TEXT PIC X(5) VALUE SPACES.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM UNTIL I > LIMIT
        INSPECT TEXT-DATA REPLACING LEADING SEARCH-BYTE BY REPLACEMENT-BYTE
        ADD 1 TO I
    END-PERFORM.
    MOVE TEXT-DATA TO OUT-TEXT WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-DYNAMIC-INSPECT-REPLACING.
|}
  in
  let program =
    parse_source ~filename:"perform_until_dynamic_inspect_replacing.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "dynamic PERFORM UNTIL INSPECT REPLACING should lower"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "dynamic UNTIL INSPECT REPLACING is active-guarded"
    "const text_data__1: Bytes<5> = (__perform_active_1 ?" compact;
  assert_contains "dynamic UNTIL INSPECT REPLACING checks bounded slice"
    "slice<1>(text_data, 0) == search_byte" compact;
  assert_contains "dynamic UNTIL INSPECT REPLACING disclosure uses final binding"
    "out_text = disclose(text_data__512);" compact

let test_midnight_perform_until_unsupported_body_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-UNSUPPORTED-BODY.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM UNTIL I > 3
        CALL "READ-WITNESS"
        ADD 1 TO I
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-UNSUPPORTED-BODY.
|}
  in
  let program = parse_source ~filename:"perform_until_unsupported_body.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-006" ir.diagnostics

let test_midnight_perform_until_unroll_limit_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PERFORM-UNTIL-UNROLL-LIMIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM UNTIL I < 0
        CONTINUE
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT PERFORM-UNTIL-UNROLL-LIMIT.
|}
  in
  let program = parse_source ~filename:"perform_until_unroll_limit.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-007" ir.diagnostics

let test_midnight_exit_perform_in_varying_stops_unroll _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. EXIT-PERFORM-VARYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
        ADD I TO TOTAL
        EXIT PERFORM
        ADD 100 TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT EXIT-PERFORM-VARYING.
|}
  in
  let program = parse_source ~filename:"exit_perform_varying.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "EXIT PERFORM in static PERFORM VARYING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first loop index" "const i__1: Uint<64> = 1;" compact;
  assert_contains "first total update"
    "const total__1: Uint<64> = (total + i__1);" compact;
  assert_contains "exit perform stops after first iteration"
    "out_value = disclose(total__1);" compact;
  assert_bool "statements after EXIT PERFORM should not lower"
    (not
       (try
          ignore
            (Str.search_forward (Str.regexp_string "100") compact 0);
          true
        with Not_found -> false))

let test_midnight_exit_perform_in_until_stops_unroll _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. EXIT-PERFORM-UNTIL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM UNTIL I > 3
        ADD I TO TOTAL
        EXIT PERFORM
        ADD 1 TO I
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT EXIT-PERFORM-UNTIL.
|}
  in
  let program = parse_source ~filename:"exit_perform_until.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "EXIT PERFORM in static PERFORM UNTIL should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first total update"
    "const total__1: Uint<64> = (total + i);" compact;
  assert_contains "exit perform stops until loop"
    "out_value = disclose(total__1);" compact;
  assert_bool "statements after EXIT PERFORM should not lower"
    (not
       (try
          ignore
            (Str.search_forward (Str.regexp_string "const i__1") compact 0);
          true
       with Not_found -> false))

let test_midnight_circuit_exit_in_static_loop_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CIRCUIT-EXIT-STATIC-LOOP.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 3
        ACCEPT
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT CIRCUIT-EXIT-STATIC-LOOP.
|}
  in
  let program =
    parse_source ~filename:"circuit_exit_static_loop.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-010" ir.diagnostics

let test_midnight_circuit_exit_in_dynamic_loop_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. CIRCUIT-EXIT-DYNAMIC-LOOP.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.

LINKAGE SECTION.
01 INPUTS.
   05 LIMIT PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING LIMIT.
    PERFORM UNTIL I > LIMIT
        EXIT-CIRCUIT
        ADD 1 TO I
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT CIRCUIT-EXIT-DYNAMIC-LOOP.
|}
  in
  let program =
    parse_source ~filename:"circuit_exit_dynamic_loop.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-010" ir.diagnostics

let test_midnight_nested_exit_perform_in_varying_static_if_stops_unroll _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. NESTED-EXIT-PERFORM-VARYING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 4
        ADD I TO TOTAL
        IF I = 2
            EXIT PERFORM
        END-IF
        ADD 10 TO TOTAL
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT NESTED-EXIT-PERFORM-VARYING.
|}
  in
  let program =
    parse_source ~filename:"nested_exit_perform_varying.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "nested EXIT PERFORM in static PERFORM VARYING should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first loop index" "const i__1: Uint<64> = 1;" compact;
  assert_contains "first add uses varying value"
    "const total__1: Uint<64> = (total + i__1);" compact;
  assert_contains "first non-exiting suffix lowers"
    "const total__2: Uint<64> = (total__1 + 10);" compact;
  assert_contains "second loop index" "const i__2: Uint<64> = 2;" compact;
  assert_contains "second iteration exits after guarded add"
    "const total__3: Uint<64> = (total__2 + i__2);" compact;
  assert_contains "disclosure uses exiting iteration total"
    "out_value = disclose(total__3);" compact;
  assert_not_contains "no third iteration after nested exit"
    "const i__3" compact

let test_midnight_nested_exit_perform_in_varying_static_evaluate_stops_unroll
    _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. NESTED-EXIT-PERFORM-EVALUATE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 4
        ADD I TO TOTAL
        EVALUATE I
            WHEN 2
                EXIT PERFORM
            WHEN OTHER
                ADD 10 TO TOTAL
        END-EVALUATE
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT NESTED-EXIT-PERFORM-EVALUATE.
|}
  in
  let program =
    parse_source ~filename:"nested_exit_perform_evaluate.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "nested EXIT PERFORM in static EVALUATE should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first loop index" "const i__1: Uint<64> = 1;" compact;
  assert_contains "first add uses varying value"
    "const total__1: Uint<64> = (total + i__1);" compact;
  assert_contains "first non-exiting EVALUATE branch lowers"
    "const total__2: Uint<64> = (total__1 + 10);" compact;
  assert_contains "second loop index" "const i__2: Uint<64> = 2;" compact;
  assert_contains "second iteration exits after guarded add"
    "const total__3: Uint<64> = (total__2 + i__2);" compact;
  assert_contains "disclosure uses exiting iteration total"
    "out_value = disclose(total__3);" compact;
  assert_not_contains "no third iteration after EVALUATE exit"
    "const i__3" compact

let test_midnight_nested_exit_perform_after_static_disclosure_stops_unroll _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. NESTED-EXIT-AFTER-DISCLOSURE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 4
        MOVE I TO OUT-VALUE WITH DISCLOSURE
        IF I = 2
            EXIT PERFORM
        END-IF
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT NESTED-EXIT-AFTER-DISCLOSURE.
|}
  in
  let program =
    parse_source ~filename:"nested_exit_after_disclosure.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool
    "static disclosure before nested EXIT PERFORM should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first loop index" "const i__1: Uint<64> = 1;" compact;
  assert_contains "first disclosure uses first index"
    "out_value = disclose(i__1);" compact;
  assert_contains "second loop index" "const i__2: Uint<64> = 2;" compact;
  assert_contains "second disclosure uses second index before exit"
    "out_value = disclose(i__2);" compact;
  assert_not_contains "no third iteration after nested exit"
    "const i__3" compact

let test_midnight_nested_exit_perform_in_until_static_if_stops_unroll _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. NESTED-EXIT-PERFORM-UNTIL.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 1.
01 TOTAL PIC 9 VALUE 0.

LEDGER-STORAGE SECTION.
01 OUT-VALUE PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM UNTIL I > 5
        ADD I TO TOTAL
        IF TOTAL > 2
            EXIT PERFORM
        END-IF
        ADD 1 TO I
    END-PERFORM.
    MOVE TOTAL TO OUT-VALUE WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT NESTED-EXIT-PERFORM-UNTIL.
|}
  in
  let program =
    parse_source ~filename:"nested_exit_perform_until.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_bool "nested EXIT PERFORM in static PERFORM UNTIL should not diagnose"
    (ir.diagnostics = []);
  let compact = Cabol_midnight.Compact_gen.render ir in
  assert_contains "first total update"
    "const total__1: Uint<64> = (total + i);" compact;
  assert_contains "first increment still lowers"
    "const i__1: Uint<64> = (i + 1);" compact;
  assert_contains "second total update exits"
    "const total__2: Uint<64> = (total__1 + i__1);" compact;
  assert_contains "disclosure uses exiting total"
    "out_value = disclose(total__2);" compact;
  assert_not_contains "no increment after nested exit"
    "const i__2" compact

let test_midnight_nested_exit_perform_dynamic_if_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. NESTED-EXIT-PERFORM-DYNAMIC.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 I PIC 9 VALUE 0.
01 TOTAL PIC 9 VALUE 0.

WITNESS-STORAGE SECTION.
01 SECRET-FLAG PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    PERFORM VARYING I FROM 1 BY 1 UNTIL I > 4
        IF SECRET-FLAG = 1
            EXIT PERFORM
        END-IF
        ADD I TO TOTAL
    END-PERFORM.
    EXIT-CIRCUIT.

END CONTRACT NESTED-EXIT-PERFORM-DYNAMIC.
|}
  in
  let program =
    parse_source ~filename:"nested_exit_perform_dynamic.cabol" source
  in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-008" ir.diagnostics

let test_midnight_exit_perform_outside_loop_is_diagnostic _ =
  let source =
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. EXIT-PERFORM-OUTSIDE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    EXIT PERFORM.
    EXIT-CIRCUIT.

END CONTRACT EXIT-PERFORM-OUTSIDE.
|}
  in
  let program = parse_source ~filename:"exit_perform_outside.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_has_diagnostic "MIDNIGHT-PERFORM-009" ir.diagnostics

let suite =
  "Midnight backend"
  >::: [
         "bulletin board lowers" >:: test_midnight_bulletin_board_lowers;
         "artifacts are written" >:: test_midnight_artifacts_are_written;
         "backend mode selection is explicit"
         >:: test_midnight_backend_mode_selection_is_explicit;
         "official direct emitter model handles pure public circuit"
         >:: test_midnight_official_direct_emitter_model_for_pure_public;
         "official direct emitter rejects malformed typed rows"
         >:: test_midnight_official_direct_emitter_rejects_malformed_typed_rows;
         "official text candidate supports pure expression opcodes"
         >::
         test_midnight_official_text_candidate_supports_pure_expression_opcodes;
         "manifest records map boundary metadata"
         >:: test_midnight_manifest_records_map_boundary_metadata;
         "direct handoff allows disclosed map insert"
         >:: test_midnight_direct_handoff_allows_disclosed_map_insert;
         "direct raw artifact promotes non-disclosure map insert"
         >:: test_midnight_direct_raw_artifact_promotes_non_disclosure_map_insert;
         "manifest classifies witness-only runtime"
         >:: test_midnight_manifest_classifies_witness_only_runtime;
         "manifest records pure direct zkir eligibility"
         >:: test_midnight_manifest_records_pure_direct_zkir_eligibility;
         "direct handoff allows read-only ledger state"
         >:: test_midnight_direct_handoff_allows_read_only_ledger_state;
         "direct handoff allows disclosed ledger write"
         >:: test_midnight_direct_handoff_allows_disclosed_ledger_write;
         "direct zkir plan structures binary nodes"
         >:: test_midnight_direct_plan_structures_binary_nodes;
         "direct zkir plan structures unspaced binary nodes"
         >:: test_midnight_direct_plan_structures_unspaced_binary_nodes;
         "direct zkir plan structures pad byte literals"
         >:: test_midnight_direct_plan_structures_pad_byte_literals;
         "direct zkir plan types hash string literals"
         >:: test_midnight_direct_plan_types_hash_string_literals;
         "direct zkir plan blocks malformed core intrinsics"
         >:: test_midnight_direct_plan_blocks_malformed_core_intrinsics;
         "direct zkir plan structures bytes concat"
         >:: test_midnight_direct_plan_structures_bytes_concat;
         "direct zkir plan blocks malformed bytes concat"
         >:: test_midnight_direct_plan_blocks_malformed_bytes_concat;
         "direct zkir plan structures empty bytes concat"
         >:: test_midnight_direct_plan_structures_empty_bytes_concat;
         "direct zkir plan structures slice"
         >:: test_midnight_direct_plan_structures_slice;
         "direct zkir plan types indexed slice receiver"
         >:: test_midnight_direct_plan_types_indexed_slice_receiver;
         "direct zkir plan blocks malformed slice"
         >:: test_midnight_direct_plan_blocks_malformed_slice;
         "direct zkir plan structures conditional expression"
         >:: test_midnight_direct_plan_structures_conditional_expression;
         "direct zkir plan structures unary not expression"
         >:: test_midnight_direct_plan_structures_unary_not_expression;
         "direct zkir plan structures data-constr call expression"
         >:: test_midnight_direct_plan_structures_data_constr_call_expression;
         "direct zkir plan infers concat data-constr byte width"
         >:: test_midnight_direct_plan_infers_concat_data_constr_byte_width;
         "direct zkir plan infers concat conditional data-constr byte width"
         >:: test_midnight_direct_plan_infers_concat_conditional_data_constr_byte_width;
         "direct zkir plan infers conditional data-constr byte width"
         >:: test_midnight_direct_plan_infers_conditional_data_constr_byte_width;
         "direct zkir plan infers hash data-constr byte width"
         >:: test_midnight_direct_plan_infers_hash_data_constr_byte_width;
         "direct zkir plan infers equality data-constr byte width"
         >:: test_midnight_direct_plan_infers_equality_data_constr_byte_width;
         "direct zkir plan infers nested guard data-constr byte width"
         >:: test_midnight_direct_plan_infers_nested_guard_data_constr_byte_width;
         "direct zkir plan infers includes data-constr byte width"
         >:: test_midnight_direct_plan_infers_includes_data_constr_byte_width;
         "direct zkir plan infers map lookup data-constr key byte width"
         >:: test_midnight_direct_plan_infers_map_lookup_key_data_constr_byte_width;
         "direct zkir plan blocks untyped data-constr byte width"
         >:: test_midnight_direct_plan_blocks_untyped_data_constr_byte_width;
         "direct zkir plan blocks malformed data-constr calls"
         >:: test_midnight_direct_plan_blocks_malformed_data_constr_calls;
         "direct zkir plan structures map lookup expression"
         >:: test_midnight_direct_plan_structures_map_lookup_expression;
         "direct zkir plan blocks malformed map lookup expression"
         >:: test_midnight_direct_plan_blocks_malformed_map_lookup_expression;
         "source crypto function lowers to direct handoff"
         >:: test_midnight_source_crypto_function_lowers_to_direct_handoff;
         "source blake2b-224 function lowers to direct handoff"
         >:: test_midnight_source_blake2b_224_function_lowers_to_direct_handoff;
         "source hash aliases lower to direct handoff"
         >:: test_midnight_source_hash_aliases_lower_to_direct_handoff;
         "source verifier function condition lowers to direct handoff"
         >:: test_midnight_source_verify_function_condition_lowers_to_direct_handoff;
         "source secp256k1 verifier aliases lower to direct handoff"
         >::
         test_midnight_source_secp256k1_verify_aliases_lower_to_direct_handoff;
         "source length of lowers to direct handoff"
         >:: test_midnight_source_length_of_lowers_to_direct_handoff;
         "source linkage occurs length lowers to direct handoff"
         >:: test_midnight_source_linkage_occurs_length_lowers_to_direct_handoff;
         "source fixed byte index lowers to direct handoff"
         >:: test_midnight_source_fixed_byte_index_lowers_to_direct_handoff;
         "source linkage occurs contains lowers to direct handoff"
         >:: test_midnight_source_linkage_occurs_contains_lowers_to_direct_handoff;
         "source linkage occurs index lowers to direct handoff"
         >:: test_midnight_source_linkage_occurs_index_lowers_to_direct_handoff;
         "source static perform varying lowers to direct handoff"
         >:: test_midnight_source_perform_varying_static_lowers_to_direct_handoff;
         "source static perform until lowers to direct handoff"
         >:: test_midnight_source_perform_until_static_lowers_to_direct_handoff;
         "source dynamic occurs return lowers to direct handoff"
         >:: test_midnight_source_dynamic_occurs_return_lowers_to_direct_handoff;
         "source dynamic occurs if lowers to direct handoff"
         >:: test_midnight_source_dynamic_occurs_if_lowers_to_direct_handoff;
         "source dynamic occurs compute lowers to direct handoff"
         >:: test_midnight_source_dynamic_occurs_compute_lowers_to_direct_handoff;
         "source dynamic occurs add lowers to direct handoff"
         >:: test_midnight_source_dynamic_occurs_add_lowers_to_direct_handoff;
         "source dynamic occurs write lowers to direct handoff"
         >:: test_midnight_source_dynamic_occurs_write_lowers_to_direct_handoff;
         "source crypto function rejects bad arity"
         >:: test_midnight_source_crypto_function_rejects_bad_arity;
         "source crypto function rejects non-bytes argument"
         >:: test_midnight_source_crypto_function_rejects_non_bytes_argument;
         "source crypto function checks result width"
         >:: test_midnight_source_crypto_function_checks_result_width;
         "direct zkir plan structures known crypto function call"
         >:: test_midnight_direct_plan_structures_known_crypto_function_call;
         "direct zkir plan blocks bad known function call arity"
         >:: test_midnight_direct_plan_blocks_bad_known_function_call_arity;
         "direct zkir plan blocks bad known function call argument type"
         >:: test_midnight_direct_plan_blocks_bad_known_function_call_argument_type;
         "direct zkir plan blocks unknown function call"
         >:: test_midnight_direct_plan_blocks_unknown_function_call;
         "direct zkir raw artifact covers non-hash expression opcodes"
         >:: test_midnight_direct_raw_artifact_covers_non_hash_expression_opcodes;
         "direct zkir plan blocks malformed collection expressions"
         >:: test_midnight_direct_plan_blocks_malformed_collection_expressions;
         "direct zkir plan blocks malformed operations"
         >:: test_midnight_direct_plan_blocks_malformed_operations;
         "direct zkir plan blocks malformed operator expressions"
         >:: test_midnight_direct_plan_blocks_malformed_operator_expressions;
         "direct zkir plan blocks negative uint literal"
         >:: test_midnight_direct_plan_blocks_negative_uint_literal;
         "direct zkir plan preserves large uint literals"
         >:: test_midnight_direct_plan_preserves_large_uint_literals;
         "direct zkir raw artifact covers return-unit circuit"
         >:: test_midnight_direct_raw_artifact_covers_return_unit_circuit;
         "direct zkir raw artifact covers branch operation"
         >:: test_midnight_direct_raw_artifact_covers_branch_operation;
         "direct zkir raw artifact covers reject operation"
         >:: test_midnight_direct_raw_artifact_covers_reject_operation;
         "direct zkir raw artifact covers display operation"
         >:: test_midnight_direct_raw_artifact_covers_display_operation;
         "direct zkir raw artifact rejects incomplete line mappings"
         >:: test_midnight_direct_raw_artifact_rejects_incomplete_line_mappings;
         "direct zkir raw artifact rejects malformed instruction mappings"
         >:: test_midnight_direct_raw_artifact_rejects_malformed_instruction_mappings;
         "direct zkir raw artifact requires boundary metadata"
         >:: test_midnight_direct_raw_artifact_requires_boundary_metadata;
         "direct zkir raw artifact rejects source ref wire mismatch"
         >:: test_midnight_direct_raw_artifact_rejects_source_ref_wire_mismatch;
         "direct zkir raw artifact rejects payload digest mismatch"
         >:: test_midnight_direct_raw_artifact_rejects_payload_digest_mismatch;
         "direct zkir raw artifact rejects payload body mismatch"
         >:: test_midnight_direct_raw_artifact_rejects_payload_body_mismatch;
         "direct zkir comparison requires proof keys for reference"
         >:: test_midnight_direct_comparison_requires_proof_keys_for_reference;
         "direct zkir comparison compares direct artifact to text zkir"
         >:: test_midnight_direct_comparison_compares_direct_artifact_to_text_zkir;
         "direct zkir comparison compares bulletin proof artifacts"
         >::
         test_midnight_direct_comparison_compares_bulletin_proof_artifacts;
         "bulletin board matches golden"
         >:: test_midnight_bulletin_board_matches_golden;
         "pure hash commitment matches golden"
         >:: test_midnight_pure_hash_commitment_matches_golden;
         "configured compact toolchain success manifest"
         >:: test_midnight_configured_compact_toolchain_success_manifest;
         "pure compact toolchain success without proof artifacts"
         >:: test_midnight_pure_compact_toolchain_success_without_proof_artifacts;
         "compact toolchain rejects stale language version"
         >:: test_midnight_compact_toolchain_rejects_stale_language_version;
         "compact toolchain failure records version probes"
         >:: test_midnight_compact_toolchain_failure_records_version_probes;
         "compactc toolchain records version probes"
         >:: test_midnight_compactc_toolchain_records_version_probes;
         "compactc toolchain rejects stale language version"
         >:: test_midnight_compactc_toolchain_rejects_stale_language_version;
         "compactc toolchain failure records version probes"
         >:: test_midnight_compactc_toolchain_failure_records_version_probes;
         "pure compact toolchain records runtime reference"
         >:: test_midnight_pure_compact_toolchain_records_runtime_reference;
         "input adapter rejects overwide entry argument"
         >:: test_midnight_input_adapter_rejects_overwide_entry_argument;
         "input adapter checks octet-vector exact width"
         >:: test_midnight_input_adapter_checks_octet_vector_exact_width;
         "input adapter checks vector arguments"
         >:: test_midnight_input_adapter_checks_vector_arguments;
         "input adapter rejects overwide witness return"
         >:: test_midnight_input_adapter_rejects_overwide_witness_return;
         "input adapter checks integer and field types"
         >:: test_midnight_input_adapter_checks_integer_and_field_types;
         "input adapter rejects duplicate entry arguments"
         >:: test_midnight_input_adapter_rejects_duplicate_entry_arguments;
         "input adapter checks ledger state and maps"
         >:: test_midnight_input_adapter_checks_ledger_state_and_maps;
         "input adapter rejects duplicate map keys"
         >:: test_midnight_input_adapter_rejects_duplicate_map_keys;
         "input adapter rejects duplicate ledger state"
         >:: test_midnight_input_adapter_rejects_duplicate_ledger_state;
         "input adapter checks entry ledger snapshots"
         >:: test_midnight_input_adapter_checks_entry_ledger_snapshots;
         "pure compact toolchain requires managed artifacts"
         >:: test_midnight_pure_compact_toolchain_requires_managed_artifacts;
         "compact toolchain requires zkir circuit artifact"
         >:: test_midnight_compact_toolchain_requires_zkir_circuit_artifact;
         "compact toolchain requires contract-info metadata"
         >:: test_midnight_compact_toolchain_requires_contract_info_metadata;
         "compact toolchain rejects empty required artifacts"
         >:: test_midnight_compact_toolchain_rejects_empty_required_artifacts;
         "compact toolchain success without artifacts is error"
         >:: test_midnight_compact_toolchain_success_without_artifacts_is_error;
         "reversed disclose form is parse diagnostic"
         >:: test_midnight_reversed_disclose_form_is_parse_diagnostic;
         "missing disclosure is diagnostic"
         >:: test_midnight_missing_disclosure_is_diagnostic;
         "IR errors skip toolchain" >:: test_midnight_ir_errors_skip_toolchain;
         "lowering reports missing entry arg"
         >:: test_midnight_lowering_reports_missing_entry_arg;
         "entry arg must be linkage"
         >:: test_midnight_entry_arg_must_be_linkage;
         "backend includes frontend validation errors"
         >:: test_midnight_backend_includes_frontend_validation_errors;
         "low-values initializer lowers"
         >:: test_midnight_low_values_initializer_lowers;
         "goback lowers to exit" >:: test_midnight_goback_lowers_to_exit;
         "goback returning lowers" >:: test_midnight_goback_returning_lowers;
         "goback returning mixed exit is diagnostic"
         >:: test_midnight_goback_returning_mixed_exit_is_diagnostic;
         "goback returning type mismatch is diagnostic"
         >:: test_midnight_goback_returning_type_mismatch_is_diagnostic;
         "goback returning witness is diagnostic"
         >:: test_midnight_goback_returning_witness_is_diagnostic;
         "private condition goback returning is diagnostic"
         >:: test_midnight_private_condition_goback_returning_is_diagnostic;
         "map lookup lowers" >:: test_midnight_map_lookup_lowers;
         "map lookup key type is diagnostic"
         >:: test_midnight_map_lookup_key_type_is_diagnostic;
         "map lookup occurs key lowers"
         >:: test_midnight_map_lookup_occurs_key_lowers;
         "linkage map lookup is pure direct ready"
         >:: test_midnight_linkage_map_lookup_is_pure_direct_ready;
         "linkage map arguments validate as public inputs"
         >:: test_midnight_linkage_map_arguments_validate_as_public_inputs;
         "linkage map assignment is diagnostic"
         >:: test_midnight_linkage_map_assignment_is_diagnostic;
         "map element assignment lowers"
         >:: test_midnight_map_element_assignment_lowers;
         "map assignment occurs key lowers"
         >:: test_midnight_map_assignment_occurs_key_lowers;
         "map assignment occurs source lowers"
         >:: test_midnight_map_assignment_occurs_source_lowers;
         "map assignment requires disclosure"
         >:: test_midnight_map_assignment_requires_disclosure;
         "map assignment value type is diagnostic"
         >:: test_midnight_map_assignment_value_type_is_diagnostic;
         "map arithmetic update is diagnostic"
         >:: test_midnight_map_arithmetic_update_is_diagnostic;
         "map add with disclosure lowers"
         >:: test_midnight_map_add_with_disclosure_lowers;
         "map add occurs key lowers"
         >:: test_midnight_map_add_occurs_key_lowers;
         "map add occurs source lowers"
         >:: test_midnight_map_add_occurs_source_lowers;
         "map subtract with disclosure lowers"
         >:: test_midnight_map_subtract_with_disclosure_lowers;
         "map arithmetic DATA value is diagnostic"
         >:: test_midnight_map_arithmetic_data_value_is_diagnostic;
         "non-ledger map is diagnostic"
         >:: test_midnight_non_ledger_map_is_diagnostic;
         "map iteration is diagnostic"
         >:: test_midnight_map_iteration_is_diagnostic;
         "non-ledger map iteration uses storage diagnostic"
         >:: test_midnight_non_ledger_map_iteration_uses_storage_diagnostic;
         "non-map iteration is precise diagnostic"
         >:: test_midnight_non_map_iteration_is_precise_diagnostic;
         "perform paragraph lowers"
         >:: test_midnight_perform_paragraph_lowers;
         "perform thru lowers" >:: test_midnight_perform_thru_lowers;
         "perform missing paragraph is diagnostic"
         >:: test_midnight_perform_missing_paragraph_is_diagnostic;
         "perform cycle is diagnostic"
         >:: test_midnight_perform_cycle_is_diagnostic;
         "move corresponding lowers"
         >:: test_midnight_move_corresponding_lowers;
         "move corresponding missing group is diagnostic"
         >:: test_midnight_move_corresponding_missing_group_is_diagnostic;
         "move corresponding to ledger requires disclosure"
         >:: test_midnight_move_corresponding_to_ledger_requires_disclosure;
         "move corresponding to ledger with disclosure lowers"
         >:: test_midnight_move_corresponding_to_ledger_with_disclosure_lowers;
         "compute then disclose lowers"
         >:: test_midnight_compute_then_disclose_lowers;
         "repeated local assignment uses SSA bindings"
         >:: test_midnight_repeated_local_assignment_uses_ssa_bindings;
         "add subtract then disclose lowers"
         >:: test_midnight_add_subtract_then_disclose_lowers;
         "arithmetic size error handlers are diagnostic"
         >:: test_midnight_arithmetic_size_error_handlers_are_diagnostic;
         "dynamic loop arithmetic size error handlers are diagnostic"
         >:: test_midnight_dynamic_loop_arithmetic_size_handlers_are_diagnostic;
         "add to ledger requires disclosure"
         >:: test_midnight_add_to_ledger_requires_disclosure;
         "set then disclose lowers"
         >:: test_midnight_set_then_disclose_lowers;
         "set condition then disclose lowers"
         >:: test_midnight_set_condition_then_disclose_lowers;
         "set to ledger requires disclosure"
         >:: test_midnight_set_to_ledger_requires_disclosure;
         "evaluate lowers to nested ifs"
         >:: test_midnight_evaluate_lowers_to_nested_ifs;
         "source evaluate lowers to direct handoff"
         >:: test_midnight_source_evaluate_lowers_to_direct_handoff;
         "evaluate matching lowers to tag dispatch"
         >:: test_midnight_evaluate_matching_lowers_to_tag_dispatch;
         "source evaluate matching lowers to direct handoff"
         >:: test_midnight_source_evaluate_matching_lowers_to_direct_handoff;
         "evaluate matching without other rejects"
         >:: test_midnight_evaluate_matching_without_other_rejects;
         "data-constr calls lower to compact expressions"
         >:: test_midnight_data_constr_calls_lower_to_compact_expressions;
         "data-constr call requires returning"
         >:: test_midnight_data_constr_call_requires_returning;
         "data-constr call requires literal index"
         >:: test_midnight_data_constr_call_requires_literal_index;
         "private evaluate matching ledger write is diagnostic"
         >:: test_midnight_private_evaluate_matching_ledger_write_is_diagnostic;
         "private evaluate ledger write is diagnostic"
         >:: test_midnight_private_evaluate_ledger_write_is_diagnostic;
         "bytes arithmetic is diagnostic"
         >:: test_midnight_rejects_bytes_arithmetic;
         "compute to ledger requires disclosure"
         >:: test_midnight_compute_to_ledger_requires_disclosure;
         "witness arguments are typed in compact"
         >:: test_midnight_witness_arguments_are_typed_in_compact;
         "witness returning ledger requires disclosure"
         >:: test_midnight_witness_returning_ledger_requires_disclosure;
         "inconsistent witness signature is diagnostic"
         >:: test_midnight_inconsistent_witness_signature_is_diagnostic;
         "display witness is diagnostic"
         >:: test_midnight_display_witness_is_diagnostic;
         "private condition ledger write is diagnostic"
         >:: test_midnight_private_condition_ledger_write_is_diagnostic;
         "private condition reject lowers"
         >:: test_midnight_private_condition_reject_lowers;
         "overwide literal is diagnostic"
         >:: test_midnight_overwide_literal_is_diagnostic;
         "integer to bytes move is diagnostic"
         >:: test_midnight_rejects_integer_to_bytes_move;
         "bytes to integer move is diagnostic"
         >:: test_midnight_rejects_bytes_to_integer_move;
         "field usage requires field pic"
         >:: test_midnight_field_usage_requires_field_pic;
         "octet vector usage requires byte pic"
         >:: test_midnight_octet_vector_usage_requires_byte_pic;
         "mixed zk storage sugar is diagnostic"
         >:: test_midnight_rejects_mixed_zk_storage_sugar;
         "zk storage sugar rejects non-zk usage"
         >:: test_midnight_zk_storage_sugar_rejects_non_zk_usage;
         "octet vector typo is targeted diagnostic"
         >:: test_midnight_octet_vector_typo_is_targeted_diagnostic;
         "persistent hash requires bytes32 target"
         >:: test_midnight_persistent_hash_requires_bytes32_target;
         "persistent hash requires arguments"
         >:: test_midnight_persistent_hash_requires_arguments;
         "persistent hash requires arguments in condition"
         >:: test_midnight_persistent_hash_requires_arguments_in_condition;
         "persistent hash call literal is diagnostic"
         >:: test_midnight_persistent_hash_call_literal_is_diagnostic;
         "persistent hash call identifier is diagnostic"
         >:: test_midnight_persistent_hash_call_identifier_is_diagnostic;
         "get local witness using output is diagnostic"
         >:: test_midnight_get_local_witness_using_output_is_diagnostic;
         "validate is Cardano-only diagnostic"
         >:: test_midnight_validate_is_cardano_only_diagnostic;
         "assert is Cardano-only diagnostic"
         >:: test_midnight_assert_is_cardano_only_diagnostic;
         "reject is Cardano-only diagnostic"
         >:: test_midnight_reject_is_cardano_only_diagnostic;
         "inspect any asset is Cardano-only diagnostic"
         >:: test_midnight_inspect_any_asset_is_cardano_only_diagnostic;
         "static inspect tallying lowers"
         >:: test_midnight_static_inspect_tallying_lowers;
         "static inspect replacing lowers"
         >:: test_midnight_static_inspect_replacing_lowers;
         "inspect after exact literal move lowers"
         >:: test_midnight_inspect_after_exact_literal_move_lowers;
         "inspect after dynamic move lowers"
         >:: test_midnight_inspect_after_dynamic_move_lowers;
         "inspect runtime replacing leading lowers"
         >:: test_midnight_inspect_runtime_replacing_leading_lowers;
         "source inspect replacing lowers to direct handoff"
         >:: test_midnight_source_inspect_replacing_lowers_to_direct_handoff;
         "inspect ledger bytes tallying lowers"
         >:: test_midnight_inspect_ledger_bytes_tallying_lowers;
         "inspect linkage bytes tallying lowers"
         >:: test_midnight_inspect_linkage_bytes_tallying_lowers;
         "source inspect tallying lowers to direct handoff"
         >:: test_midnight_source_inspect_tallying_lowers_to_direct_handoff;
         "inspect occurs integer tallying lowers"
         >:: test_midnight_inspect_occurs_integer_tallying_lowers;
         "inspect occurs runtime materialized tallying lowers"
         >:: test_midnight_inspect_occurs_runtime_materialized_tallying_lowers;
         "inspect replacing width change is diagnostic"
         >:: test_midnight_inspect_replacing_width_change_is_diagnostic;
         "string exact width lowers" >:: test_midnight_string_exact_width_lowers;
         "source string lowers to direct handoff"
         >:: test_midnight_source_string_lowers_to_direct_handoff;
         "source runtime string lowers to direct handoff"
         >:: test_midnight_source_runtime_string_lowers_to_direct_handoff;
         "source runtime string pointer lowers to direct handoff"
         >:: test_midnight_source_runtime_string_pointer_lowers_to_direct_handoff;
         "string literal delimiter lowers"
         >:: test_midnight_string_literal_delimiter_lowers;
         "string result feeds static inspect tallying"
         >:: test_midnight_string_result_feeds_static_inspect_tallying;
         "string result feeds static unstring"
         >:: test_midnight_string_result_feeds_static_unstring;
         "string width mismatch is diagnostic"
         >:: test_midnight_string_width_mismatch_is_diagnostic;
         "string static delimiter operand lowers"
         >:: test_midnight_string_static_delimiter_operand_lowers;
         "string runtime delimiter operand lowers"
         >:: test_midnight_string_runtime_delimiter_operand_lowers;
         "string runtime source static delimiter lowers"
         >:: test_midnight_string_runtime_source_static_delimiter_lowers;
         "string runtime delimiter multi-source lowers"
         >:: test_midnight_string_runtime_delimiter_multi_source_lowers;
         "string runtime delimiter multi-source impossible width is diagnostic"
         >:: test_midnight_string_runtime_delimiter_multi_source_impossible_width_is_diagnostic;
         "string runtime delimiter static pointer lowers"
         >:: test_midnight_string_runtime_delimiter_static_pointer_lowers;
         "string runtime delimiter runtime pointer lowers"
         >:: test_midnight_string_runtime_delimiter_runtime_pointer_lowers;
         "string runtime delimiter pointer default target lowers"
         >:: test_midnight_string_runtime_delimiter_pointer_default_target_lowers;
         "string runtime delimiter impossible width is diagnostic"
         >:: test_midnight_string_runtime_delimiter_impossible_width_is_diagnostic;
         "string pointer clause lowers"
         >:: test_midnight_string_pointer_clause_lowers;
         "string pointer partial static target lowers"
         >:: test_midnight_string_pointer_partial_static_target_lowers;
         "string pointer after static move lowers"
         >:: test_midnight_string_pointer_after_static_move_lowers;
         "string pointer after static add lowers"
         >:: test_midnight_string_pointer_after_static_add_lowers;
         "string pointer partial dynamic target is diagnostic"
         >:: test_midnight_string_pointer_partial_dynamic_target_is_diagnostic;
         "string pointer after runtime move lowers full width"
         >:: test_midnight_string_pointer_after_runtime_move_lowers_full_width;
         "string pointer after runtime add lowers full width"
         >:: test_midnight_string_pointer_after_runtime_add_lowers_full_width;
         "string pointer runtime partial lowers"
         >:: test_midnight_string_pointer_runtime_partial_lowers;
         "string pointer runtime partial default target lowers"
         >:: test_midnight_string_pointer_runtime_partial_default_target_lowers;
         "string non-bytes source is diagnostic"
         >:: test_midnight_string_non_bytes_source_is_diagnostic;
         "string to ledger requires disclosure"
         >:: test_midnight_string_to_ledger_requires_disclosure;
         "string propagates witness taint"
         >:: test_midnight_string_propagates_witness_taint;
         "unstring literal lowers" >:: test_midnight_unstring_literal_lowers;
         "unstring literal width mismatch is diagnostic"
         >:: test_midnight_unstring_literal_width_mismatch_is_diagnostic;
         "unstring target count mismatch is diagnostic"
         >:: test_midnight_unstring_target_count_mismatch_is_diagnostic;
         "unstring static operands lower"
         >:: test_midnight_unstring_static_operands_lower;
         "unstring pointer tallying lowers"
         >:: test_midnight_unstring_pointer_tallying_lowers;
         "unstring pointer after static move lowers"
         >:: test_midnight_unstring_pointer_after_static_move_lowers;
         "unstring pointer after static compute lowers"
         >:: test_midnight_unstring_pointer_after_static_compute_lowers;
         "unstring pointer after source is diagnostic"
         >:: test_midnight_unstring_pointer_after_source_is_diagnostic;
         "unstring tallying non numeric is diagnostic"
         >:: test_midnight_unstring_tallying_non_numeric_is_diagnostic;
         "unstring runtime source lowers"
         >:: test_midnight_unstring_runtime_source_lowers;
         "source unstring lowers to direct handoff"
         >:: test_midnight_source_unstring_lowers_to_direct_handoff;
         "unstring runtime source trailing bytes lowers"
         >:: test_midnight_unstring_runtime_source_trailing_bytes_lowers;
         "unstring runtime source too short is diagnostic"
         >:: test_midnight_unstring_runtime_source_too_short_is_diagnostic;
         "unstring runtime delimiter lowers"
         >:: test_midnight_unstring_runtime_delimiter_lowers;
         "unstring runtime source pointer tallying lowers"
         >:: test_midnight_unstring_runtime_source_pointer_tallying_lowers;
         "unstring runtime source static pointer trailing bytes lowers"
         >:: test_midnight_unstring_runtime_source_static_pointer_trailing_lowers;
         "unstring runtime pointer lowers"
         >:: test_midnight_unstring_runtime_pointer_lowers;
         "unstring runtime pointer trailing bytes lowers"
         >:: test_midnight_unstring_runtime_pointer_trailing_lowers;
         "search static occurs lowers"
         >:: test_midnight_search_static_occurs_lowers;
         "source search lowers to direct handoff"
         >:: test_midnight_source_search_lowers_to_direct_handoff;
         "source search explicit varying lowers to direct handoff"
         >::
         test_midnight_source_search_explicit_varying_lowers_to_direct_handoff;
         "source search all default index lowers to direct handoff"
         >::
         test_midnight_source_search_all_default_index_lowers_to_direct_handoff;
         "search static table value lowers"
         >:: test_midnight_search_static_table_value_lowers;
         "search static per-element table values lower"
         >:: test_midnight_search_static_per_element_table_values_lower;
         "static array element read lowers"
         >:: test_midnight_static_array_element_read_lowers;
         "dynamic array element read lowers when values static"
         >:: test_midnight_dynamic_array_element_read_lowers_when_values_static;
         "qualified dynamic array element read lowers when values static"
         >:: test_midnight_qualified_dynamic_array_element_read_lowers_when_values_static;
         "compute from dynamic array element lowers when values static"
         >:: test_midnight_compute_from_dynamic_array_element_lowers_when_values_static;
         "arithmetic source from dynamic array element lowers when values static"
         >:: test_midnight_arithmetic_source_from_dynamic_array_element_lowers_when_values_static;
         "if dynamic array condition lowers when values static"
         >:: test_midnight_if_dynamic_array_condition_lowers_when_values_static;
         "evaluate dynamic array condition lowers when values static"
         >:: test_midnight_evaluate_dynamic_array_condition_lowers_when_values_static;
         "function arg dynamic array lowers when values static"
         >:: test_midnight_function_arg_dynamic_array_lowers_when_values_static;
         "witness call dynamic array arg lowers when values static"
         >:: test_midnight_witness_call_dynamic_array_arg_lowers_when_values_static;
         "display dynamic array lowers when values static"
         >:: test_midnight_display_dynamic_array_lowers_when_values_static;
         "goback returning dynamic array lowers when values static"
         >:: test_midnight_goback_returning_dynamic_array_lowers_when_values_static;
         "static array element arithmetic lowers"
         >:: test_midnight_static_array_element_arithmetic_lowers;
         "compute from static array element lowers"
         >:: test_midnight_compute_from_static_array_element_lowers;
         "arithmetic source from static array element lowers"
         >:: test_midnight_arithmetic_source_from_static_array_element_lowers;
         "qualified static array element lowers"
         >:: test_midnight_qualified_static_array_element_lowers;
         "if static array condition lowers"
         >:: test_midnight_if_static_array_condition_lowers;
         "search static array arithmetic values lower"
         >:: test_midnight_search_static_array_arithmetic_values_lower;
         "search all uses indexed by name"
         >:: test_midnight_search_all_uses_indexed_by_name;
         "search missing occurs is diagnostic"
         >:: test_midnight_search_missing_occurs_is_diagnostic;
         "search table value default initializer lowers"
         >:: test_midnight_search_table_value_default_initializer_lowers;
         "search table value runtime materialized lowers"
         >:: test_midnight_search_table_value_runtime_materialized_lowers;
         "search table value ledger materialized lowers"
         >:: test_midnight_search_table_value_ledger_materialized_lowers;
         "search dynamic table value lowers when materialized"
         >:: test_midnight_search_dynamic_table_value_lowers_when_materialized;
         "search dynamic field table materialization lowers"
         >:: test_midnight_search_dynamic_field_table_materialization_lowers;
         "occurs transitive runtime materialization lowers"
         >:: test_midnight_occurs_transitive_runtime_materialization_lowers;
         "occurs function arg runtime materialization lowers"
         >:: test_midnight_occurs_function_arg_runtime_materialization_lowers;
         "occurs mutable local materialization lowers"
         >:: test_midnight_occurs_mutable_local_materialization_lowers;
         "occurs mutable local snapshot survives reassignment"
         >:: test_midnight_occurs_mutable_local_snapshot_survives_reassignment_lowers;
         "dynamic array element assignment lowers"
         >:: test_midnight_dynamic_array_element_assignment_lowers;
         "dynamic array element read default initializer lowers"
         >:: test_midnight_dynamic_array_element_read_default_initializer_lowers;
         "static array element read runtime materialized lowers"
         >:: test_midnight_static_array_element_read_runtime_materialized_lowers;
         "dynamic array element read runtime materialized lowers"
         >:: test_midnight_dynamic_array_element_read_runtime_materialized_lowers;
         "qualified dynamic array element default initializer lowers"
         >:: test_midnight_qualified_dynamic_array_element_default_initializer_lowers;
         "dynamic array element arithmetic lowers"
         >:: test_midnight_dynamic_array_element_arithmetic_lowers;
         "compute from dynamic array element default initializer lowers"
         >:: test_midnight_compute_from_dynamic_array_element_default_initializer_lowers;
         "perform varying static lowers"
         >:: test_midnight_perform_varying_static_lowers;
         "perform varying uses prior static assignments"
         >:: test_midnight_perform_varying_uses_prior_static_assignments;
         "perform varying static set condition lowers"
         >:: test_midnight_perform_varying_static_set_condition_lowers;
         "perform varying dynamic until lowers"
         >:: test_midnight_perform_varying_dynamic_until_lowers;
         "perform varying dynamic runtime bounds lower"
         >:: test_midnight_perform_varying_dynamic_runtime_bounds_lower;
         "perform varying private runtime bound is diagnostic"
         >:: test_midnight_perform_varying_private_runtime_bound_is_diagnostic;
         "perform varying dynamic disclosure lowers"
         >:: test_midnight_perform_varying_dynamic_disclosure_lowers;
         "perform varying dynamic map disclosure lowers"
         >:: test_midnight_perform_varying_dynamic_map_disclosure_lowers;
         "perform varying dynamic map add disclosure lowers"
         >:: test_midnight_perform_varying_dynamic_map_add_disclosure_lowers;
         "perform varying dynamic map add occurs key lowers"
         >:: test_midnight_perform_varying_dynamic_map_add_occurs_key_lowers;
         "perform varying dynamic set condition lowers"
         >:: test_midnight_perform_varying_dynamic_set_condition_lowers;
         "perform varying dynamic set condition false is diagnostic"
         >:: test_midnight_perform_varying_dynamic_set_condition_false_is_diagnostic;
         "perform varying dynamic set occurs read lowers"
         >:: test_midnight_perform_varying_dynamic_set_occurs_read_lowers;
         "perform varying dynamic display lowers"
         >:: test_midnight_perform_varying_dynamic_display_lowers;
         "perform varying dynamic move occurs read lowers"
         >:: test_midnight_perform_varying_dynamic_move_occurs_read_lowers;
         "perform varying dynamic display occurs read lowers"
         >:: test_midnight_perform_varying_dynamic_display_occurs_read_lowers;
         "perform varying dynamic add occurs read lowers"
         >:: test_midnight_perform_varying_dynamic_add_occurs_read_lowers;
         "perform varying dynamic compute occurs read lowers"
         >:: test_midnight_perform_varying_dynamic_compute_occurs_read_lowers;
         "perform varying dynamic disclosure occurs read lowers"
         >:: test_midnight_perform_varying_dynamic_disclosure_occurs_read_lowers;
         "perform varying dynamic add disclosure occurs read lowers"
         >:: test_midnight_perform_varying_dynamic_add_disclosure_occurs_read_lowers;
         "perform varying dynamic if occurs condition lowers"
         >:: test_midnight_perform_varying_dynamic_if_occurs_condition_lowers;
         "perform varying dynamic evaluate occurs condition lowers"
         >:: test_midnight_perform_varying_dynamic_evaluate_occurs_condition_lowers;
         "perform varying dynamic until occurs condition lowers"
         >:: test_midnight_perform_varying_dynamic_until_occurs_condition_lowers;
         "perform varying dynamic display witness is diagnostic"
         >:: test_midnight_perform_varying_dynamic_display_witness_is_diagnostic;
         "perform varying dynamic data constr call lowers"
         >:: test_midnight_perform_varying_dynamic_data_constr_call_lowers;
         "perform varying dynamic data constr call occurs read lowers"
         >:: test_midnight_perform_varying_dynamic_data_constr_call_occurs_read_lowers;
         "perform varying dynamic data constr bad index is diagnostic"
         >:: test_midnight_perform_varying_dynamic_data_constr_call_bad_index_is_diagnostic;
         "perform varying dynamic string lowers"
         >:: test_midnight_perform_varying_dynamic_string_lowers;
         "perform varying dynamic string runtime delimiter lowers"
         >:: test_midnight_perform_varying_dynamic_string_runtime_delimiter_lowers;
         "perform varying dynamic string runtime delimiter impossible width is diagnostic"
         >:: test_midnight_perform_varying_dynamic_string_runtime_delimiter_impossible_width_is_diagnostic;
         "perform varying dynamic string pointer lowers"
         >:: test_midnight_perform_varying_dynamic_string_pointer_lowers;
         "perform varying dynamic string runtime delimiter pointer lowers"
         >:: test_midnight_perform_varying_dynamic_string_runtime_delimiter_pointer_lowers;
         "perform varying dynamic string default target lowers"
         >:: test_midnight_perform_varying_dynamic_string_default_target_lowers;
         "perform varying dynamic unstring lowers"
         >:: test_midnight_perform_varying_dynamic_unstring_lowers;
         "perform varying dynamic unstring pointer lowers"
         >:: test_midnight_perform_varying_dynamic_unstring_pointer_lowers;
         "perform varying dynamic inspect tallying lowers"
         >:: test_midnight_perform_varying_dynamic_inspect_tallying_lowers;
         "perform varying dynamic inspect occurs tallying lowers"
         >:: test_midnight_perform_varying_dynamic_inspect_occurs_tallying_lowers;
         "perform varying dynamic inspect any asset is diagnostic"
         >:: test_midnight_perform_varying_dynamic_inspect_any_asset_is_diagnostic;
         "perform varying dynamic inspect default counter lowers"
         >:: test_midnight_perform_varying_dynamic_inspect_default_counter_lowers;
         "perform varying dynamic inspect replacing lowers"
         >:: test_midnight_perform_varying_dynamic_inspect_replacing_lowers;
         "perform varying dynamic inspect replacing default target lowers"
         >:: test_midnight_perform_varying_dynamic_inspect_replacing_default_target_lowers;
         "perform varying dynamic move corresponding lowers"
         >:: test_midnight_perform_varying_dynamic_move_corresponding_lowers;
         "perform varying dynamic if body lowers"
         >:: test_midnight_perform_varying_dynamic_if_body_lowers;
         "perform varying private if disclosure is diagnostic"
         >:: test_midnight_perform_varying_private_if_disclosure_is_diagnostic;
         "perform varying dynamic disclosure to local is diagnostic"
         >:: test_midnight_perform_varying_dynamic_disclosure_to_local_is_diagnostic;
         "perform varying dynamic static exit lowers"
         >:: test_midnight_perform_varying_dynamic_static_exit_lowers;
         "perform varying dynamic runtime exit lowers"
         >:: test_midnight_perform_varying_dynamic_runtime_exit_lowers;
         "perform varying dynamic runtime evaluate exit lowers"
         >:: test_midnight_perform_varying_dynamic_runtime_evaluate_exit_lowers;
         "perform varying private runtime evaluate exit is diagnostic"
         >:: test_midnight_perform_varying_private_runtime_evaluate_exit_is_diagnostic;
         "perform varying dynamic matching exit lowers"
         >:: test_midnight_perform_varying_dynamic_matching_exit_lowers;
         "perform varying private matching exit is diagnostic"
         >:: test_midnight_perform_varying_private_matching_exit_is_diagnostic;
         "perform varying dynamic reject lowers"
         >:: test_midnight_perform_varying_dynamic_reject_lowers;
         "perform varying zero step is diagnostic"
         >:: test_midnight_perform_varying_zero_step_is_diagnostic;
         "perform varying unroll limit is diagnostic"
         >:: test_midnight_perform_varying_unroll_limit_is_diagnostic;
         "perform until static lowers"
         >:: test_midnight_perform_until_static_lowers;
         "perform until static evaluate lowers"
         >:: test_midnight_perform_until_static_evaluate_lowers;
         "perform until static disclosure lowers"
         >:: test_midnight_perform_until_static_disclosure_lowers;
         "perform until uses prior static assignments"
         >:: test_midnight_perform_until_uses_prior_static_assignments;
         "perform until static condition-name lowers"
         >:: test_midnight_perform_until_static_condition_name_lowers;
         "perform until dynamic condition lowers"
         >:: test_midnight_perform_until_dynamic_condition_lowers;
         "perform until dynamic occurs condition lowers"
         >:: test_midnight_perform_until_dynamic_occurs_condition_lowers;
         "perform until dynamic if body lowers"
         >:: test_midnight_perform_until_dynamic_if_body_lowers;
         "perform until dynamic disclosure lowers"
         >:: test_midnight_perform_until_dynamic_disclosure_lowers;
         "perform until dynamic map disclosure lowers"
         >:: test_midnight_perform_until_dynamic_map_disclosure_lowers;
         "perform until dynamic subtract disclosure lowers"
         >:: test_midnight_perform_until_dynamic_subtract_disclosure_lowers;
         "perform until dynamic move corresponding disclosure lowers"
         >:: test_midnight_perform_until_dynamic_move_corresponding_disclosure_lowers;
         "perform until dynamic static exit lowers"
         >:: test_midnight_perform_until_dynamic_static_exit_lowers;
         "perform until dynamic runtime exit lowers"
         >:: test_midnight_perform_until_dynamic_runtime_exit_lowers;
         "perform until dynamic runtime evaluate exit lowers"
         >:: test_midnight_perform_until_dynamic_runtime_evaluate_exit_lowers;
         "perform until dynamic matching exit lowers"
         >:: test_midnight_perform_until_dynamic_matching_exit_lowers;
         "perform until dynamic reject lowers"
         >:: test_midnight_perform_until_dynamic_reject_lowers;
         "perform until dynamic display lowers"
         >:: test_midnight_perform_until_dynamic_display_lowers;
         "perform until dynamic data constr call lowers"
         >:: test_midnight_perform_until_dynamic_data_constr_call_lowers;
         "perform until dynamic string lowers"
         >:: test_midnight_perform_until_dynamic_string_lowers;
         "perform until dynamic string runtime delimiter lowers"
         >:: test_midnight_perform_until_dynamic_string_runtime_delimiter_lowers;
         "perform until dynamic string pointer lowers"
         >:: test_midnight_perform_until_dynamic_string_pointer_lowers;
         "perform until dynamic unstring lowers"
         >:: test_midnight_perform_until_dynamic_unstring_lowers;
         "perform until dynamic unstring pointer lowers"
         >:: test_midnight_perform_until_dynamic_unstring_pointer_lowers;
         "perform until dynamic inspect tallying lowers"
         >:: test_midnight_perform_until_dynamic_inspect_tallying_lowers;
         "perform until dynamic inspect replacing lowers"
         >:: test_midnight_perform_until_dynamic_inspect_replacing_lowers;
         "perform until unsupported body is diagnostic"
         >:: test_midnight_perform_until_unsupported_body_is_diagnostic;
         "perform until unroll limit is diagnostic"
         >:: test_midnight_perform_until_unroll_limit_is_diagnostic;
         "exit perform in varying stops unroll"
         >:: test_midnight_exit_perform_in_varying_stops_unroll;
         "exit perform in until stops unroll"
         >:: test_midnight_exit_perform_in_until_stops_unroll;
         "circuit exit in static loop is diagnostic"
         >:: test_midnight_circuit_exit_in_static_loop_is_diagnostic;
         "circuit exit in dynamic loop is diagnostic"
         >:: test_midnight_circuit_exit_in_dynamic_loop_is_diagnostic;
         "nested exit perform in varying static if stops unroll"
         >:: test_midnight_nested_exit_perform_in_varying_static_if_stops_unroll;
         "nested exit perform in varying static evaluate stops unroll"
         >:: test_midnight_nested_exit_perform_in_varying_static_evaluate_stops_unroll;
         "nested exit perform after static disclosure stops unroll"
         >:: test_midnight_nested_exit_perform_after_static_disclosure_stops_unroll;
         "nested exit perform in until static if stops unroll"
         >:: test_midnight_nested_exit_perform_in_until_static_if_stops_unroll;
         "nested exit perform dynamic if is diagnostic"
         >:: test_midnight_nested_exit_perform_dynamic_if_is_diagnostic;
         "exit perform outside loop is diagnostic"
         >:: test_midnight_exit_perform_outside_loop_is_diagnostic;
       ]

let () = run_test_tt_main suite

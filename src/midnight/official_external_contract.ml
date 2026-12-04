let target = "MIDNIGHT-ZKIR-V1"
let decision_format = "cabol-midnight-official-external-contract-decision"
let decision_status = "stable-ledger-v8-selected"
let selected_channel = "stable"
let selected_ledger = "ledger-v8"
let selected_ledger_package = "@midnight-ntwrk/ledger-v8"
let selected_ledger_package_version = "8.0.3"
let selected_runtime_family = "onchain-runtime-v3"
let selected_source_repository = "midnightntwrk/midnight-ledger"

let selected_source_uri =
  "https://github.com/midnightntwrk/midnight-ledger/tree/b3551952593f44e82308ca4802bfb849453ea199/zkir"

let selected_source_repository_ref =
  "ledger-8:b3551952593f44e82308ca4802bfb849453ea199"

let selected_content_digest =
  "git:b3551952593f44e82308ca4802bfb849453ea199"

let selected_zkir_crate = "midnight-zkir"
let selected_zkir_crate_version = "2.1.0"
let selected_ir_source_format = "serde-json-ir-source-v2-generic"
let selected_instruction_set_version = "ir-source-v2.1"
let selected_serializer_contract = "midnight-zkir-ir-json-v2"
let selected_serializer_contract_version = "midnight-zkir-2.1.0-ledger-8-b355195"
let selected_proof_tool_contract = "midnight-zkir-proof-artifact-compile-v1"
let selected_proof_runner_contract = "midnight-zkir-proof-runner-replay-v1"
let selected_proof_contract_version = "ledger-v8-8.0.3-zkir-2.1.0"
let selected_serializer_binary_tool_name = "zkir"
let selected_proof_tool_binary_tool_name = "zkir"
let selected_proof_runner_binary_tool_name = "midnight-proof-runner"
let pre_release_channel = "pre-release"
let pre_release_ledger = "ledger-v9"
(* Historical node-2.0.0-alpha.1 pre-release observation. This record is
   embedded verbatim in the default v2 legacy manifests, so every string
   here must stay byte-identical to the recorded observation (zkir 2.2.0);
   the ledger-v9 / ZKIR v3 era lives in the v9_* descriptors below and is
   only referenced when ir_major = 3 / V3_ledger9 is explicitly selected. *)
let pre_release_zkir_crate_version = "2.2.0"
let pre_release_observed_in = "node-2.0.0-alpha.1"
let pre_release_selection_status = "observed-not-selected"

(* WP1/WP2: central version/pin authority. Defaults preserve the deployed
   ledger-v8 + ZKIR 2.x line byte-identically; v3/v9 values are accepted
   only behind explicit --zkir-version/--ledger-version (or env) selection. *)
type era = V2_ledger8 | V3_ledger9

(* ledger-v9 era descriptors (midnight-zkir 3.x line): ledger 9.1.0.1 +
   onchain-runtime-v4 4.0.1 + serde-json-ir-source-v3-generic + Compact
   0.36.0 (v3-only). Referenced only on the explicit v3 / V3_ledger9 path
   (era_descriptor_json V3_ledger9); never on the default v2 route. *)
let v9_selected_zkir_crate_version = "3.0.0"
let v9_selected_zkir_crate_versions = [ "3.0.0"; "3.1.0" ]
let v9_ledger_package = "@midnightntwrk/ledger-v9"
let v9_ledger_package_version = "9.1.0.1"
let v9_ledger_package_versions = [ "9.1.0"; "9.1.0.0"; "9.1.0.1" ]
let v9_runtime_family = "onchain-runtime-v4"
let v9_runtime_version = "4.0.1"
let v9_ir_source_format = "serde-json-ir-source-v3-generic"
let v9_ir_source_tag = "ir-source[v3-generic]"
let v9_ir_instruction_tag = "ir-instruction[v3]"
let v9_compact_version = "0.36.0"

let retarget_policy = "do-not-retarget-to-pre-release-without-explicit-slice"

let supported_zkir_versions =
  [ "2.0"; "2.0.0"; "2.1"; "2.1.0"; "3.0"; "3.0.0"; "3.1"; "3.1.0" ]

let supported_ledger_versions =
  [ "8.0.3"; "8.1.0"; "8.1.2"; "8.1.3"; "9.1.0"; "9.1.0.0"; "9.1.0.1" ]

let default_zkir_version = "2.1.0"

let default_ledger_version = "8.0.3"

let string_of_era = function V2_ledger8 -> "V2_ledger8" | V3_ledger9 -> "V3_ledger9"

let normalize_version v = String.trim v

let era_of_zkir_version v =
  match normalize_version v with
  | "2.0" | "2.0.0" | "2.1" | "2.1.0" -> Some V2_ledger8
  | "3.0" | "3.0.0" | "3.1" | "3.1.0" -> Some V3_ledger9
  | _ -> None

let era_of_ledger_version v =
  match normalize_version v with
  | "8.0.3" | "8.1.0" | "8.1.2" | "8.1.3" -> Some V2_ledger8
  | "9.1.0" | "9.1.0.0" | "9.1.0.1" -> Some V3_ledger9
  | _ -> None

let is_supported_zkir_version v = List.mem (normalize_version v) supported_zkir_versions

let is_supported_ledger_version v =
  List.mem (normalize_version v) supported_ledger_versions

let v8_tags =
  [
    "contract-deploy[v4]";
    "contract-state[v6]";
    "contract-operation[v4]";
    "event[v9]";
    "ir-source[v2-generic]";
    "ir-instruction[v2]";
  ]

let v9_tags =
  [
    "contract-deploy[v6]";
    "contract-state[v8]";
    "contract-operation[v6]";
    "event[v14]";
    "ir-source[v3-generic]";
    "ir-instruction[v3]";
    "VersionedVerifierKey V4";
  ]

let tags_for_era = function V2_ledger8 -> v8_tags | V3_ledger9 -> v9_tags

let ir_source_tag_for_era = function
  | V2_ledger8 -> "ir-source[v2-generic]"
  | V3_ledger9 -> "ir-source[v3-generic]"

let ir_instruction_tag_for_era = function
  | V2_ledger8 -> "ir-instruction[v2]"
  | V3_ledger9 -> "ir-instruction[v3]"

let eras_compatible zkir_version ledger_version =
  match (era_of_zkir_version zkir_version, era_of_ledger_version ledger_version) with
  | Some a, Some b -> a = b
  | _ -> false

let check_compatible ~zkir_version ~ledger_version =
  let zkir = normalize_version zkir_version and ledger = normalize_version ledger_version in
  if not (is_supported_zkir_version zkir) then
    Error
      (Printf.sprintf
         "Unsupported ZKIR version %S; supported set: %s (default %s). Pair ledger 8.x with zkir 2.x and ledger 9.x with zkir 3.x."
         zkir_version (String.concat ", " supported_zkir_versions) default_zkir_version)
  else if not (is_supported_ledger_version ledger) then
    Error
      (Printf.sprintf
         "Unsupported ledger version %S; supported set: %s (default %s). Pair ledger 8.x with zkir 2.x and ledger 9.x with zkir 3.x."
         ledger_version (String.concat ", " supported_ledger_versions) default_ledger_version)
  else if not (eras_compatible zkir ledger) then
    Error
      (Printf.sprintf
         "Incompatible ZKIR/ledger era: zkir %s pairs with %s, not ledger %s. Use zkir 2.1.0 with ledger 8.0.3/8.1.x, or zkir 3.0/3.1 with ledger 9.1.0.x (explicit v3/v9 selection required)."
         zkir_version
         (match era_of_zkir_version zkir with
         | Some V2_ledger8 -> "ledger 8.x"
         | Some V3_ledger9 -> "ledger 9.x"
         | None -> "a supported ledger")
         ledger_version)
  else Ok (match era_of_zkir_version zkir with Some e -> e | None -> V2_ledger8)

(* ------------------------------------------------------------------ *)
(* Unified (zkir_version, ledger_version, ir_major) resolution.         *)
(*                                                                     *)
(* Single authority for every route (legacy --midnight-summary-json,    *)
(* Direct_zkir_emit defaults, Direct_toolchain.environment_overrides,  *)
(* Midnight_product_config.toolchain): CLI args win over env, env wins *)
(* over the deployed defaults. Unknown versions, ZKIR/IR_MAJOR         *)
(* conflicts, and cross-era mixes all fail closed with an actionable   *)
(* message. Short/long spellings of the same release compare equal     *)
(* (2.0 = 2.0.0, 2.1 = 2.1.0, 3.0 = 3.0.0, 3.1 = 3.1.0,               *)
(* 9.1.0 = 9.1.0.1).                                                   *)
(* ------------------------------------------------------------------ *)

type version_selection = {
  sel_zkir_version : string;
  sel_ledger_version : string;
  sel_ir_major : int;
}

let default_version_selection =
  {
    sel_zkir_version = default_zkir_version;
    sel_ledger_version = default_ledger_version;
    sel_ir_major = 2;
  }

let canonical_zkir_version v =
  match normalize_version v with
  | "2.0" | "2.0.0" -> "2.0.0"
  | "2.1" | "2.1.0" -> "2.1.0"
  | "3.0" | "3.0.0" -> "3.0.0"
  | "3.1" | "3.1.0" -> "3.1.0"
  | other -> other

let canonical_ledger_version v =
  match normalize_version v with "9.1.0" -> "9.1.0.1" | other -> other

let nonblank_opt = function
  | None -> None
  | Some s -> (
      let t = String.trim s in
      if t = "" then None else Some t)

let unsupported_version_error what supported default v =
  Error
    (Printf.sprintf
       "Unsupported %s version %S; supported set: %s (default %s). Pair \
        ledger 8.x with zkir 2.x and ledger 9.x with zkir 3.x."
       what v (String.concat ", " supported) default)

let resolve_version_selection ?zkir_version ?ledger_version ?ir_major () =
  let zkir = Option.map canonical_zkir_version (nonblank_opt zkir_version) in
  let ledger =
    Option.map canonical_ledger_version (nonblank_opt ledger_version)
  in
  match zkir with
  | Some v when not (is_supported_zkir_version v) ->
      unsupported_version_error "ZKIR" supported_zkir_versions
        default_zkir_version v
  | _ -> (
      match ledger with
      | Some v when not (is_supported_ledger_version v) ->
          unsupported_version_error "ledger" supported_ledger_versions
            default_ledger_version v
      | _ -> (
          match ir_major with
          | Some m when m <> 2 && m <> 3 ->
              Error
                (Printf.sprintf
                   "Unsupported IR major %d (want 2 or 3)" m)
          | _ -> (
              let implied_era = Option.bind zkir era_of_zkir_version in
              let ledger_era = Option.bind ledger era_of_ledger_version in
              let major_era =
                match ir_major with
                | Some 3 -> Some V3_ledger9
                | Some 2 -> Some V2_ledger8
                | _ -> None
              in
              match (implied_era, ir_major) with
              | Some V3_ledger9, Some 2 | Some V2_ledger8, Some 3 ->
                  Error
                    (Printf.sprintf
                       "Conflicting ZKIR/IR selection: ZKIR version %s \
                        selects IR major %d, not %d. Pair zkir 2.x with IR \
                        major 2 and zkir 3.x with IR major 3."
                       (Option.value zkir ~default:"")
                       (match implied_era with
                       | Some V3_ledger9 -> 3
                       | _ -> 2)
                       (Option.value ir_major ~default:2))
              | _ -> (
                  match (implied_era, ledger_era) with
                  | Some a, Some b when a <> b ->
                      Error
                        (Printf.sprintf
                           "Incompatible ZKIR/ledger era: zkir %s pairs with \
                            %s, not ledger %s. Use zkir 2.1.0 with ledger \
                            8.0.3/8.1.x, or zkir 3.0/3.1 with ledger \
                            9.1.0.x (explicit v3/v9 selection required)."
                           (Option.value zkir ~default:"")
                           (match implied_era with
                           | Some V3_ledger9 -> "ledger 9.x"
                           | _ -> "ledger 8.x")
                           (Option.value ledger ~default:""))
                  | _ -> (
                      match (major_era, ledger_era) with
                      | Some a, Some b when a <> b ->
                          Error
                            (Printf.sprintf
                               "Incompatible IR/ledger selection: IR major \
                                %d pairs with %s, not ledger %s. Pair IR \
                                major 2 with ledger 8.x and IR major 3 with \
                                ledger 9.x."
                               (Option.value ir_major ~default:2)
                               (match major_era with
                               | Some V3_ledger9 -> "ledger 9.x"
                               | _ -> "ledger 8.x")
                               (Option.value ledger ~default:""))
                      | _ ->
                          let era =
                            match implied_era with
                            | Some e -> e
                            | None -> (
                                match ledger_era with
                                | Some e -> e
                                | None -> (
                                    match major_era with
                                    | Some e -> e
                                    | None -> V2_ledger8))
                          in
                          Ok
                            {
                              sel_zkir_version =
                                Option.value zkir
                                  ~default:
                                    (if era = V3_ledger9 then
                                       v9_selected_zkir_crate_version
                                     else default_zkir_version);
                              sel_ledger_version =
                                Option.value ledger
                                  ~default:
                                    (if era = V3_ledger9 then
                                       v9_ledger_package_version
                                     else default_ledger_version);
                              sel_ir_major =
                                Option.value ir_major
                                  ~default:
                                    (if era = V3_ledger9 then 3 else 2);
                            })))))

let version_selection_of_env ?(getenv = Sys.getenv_opt) ?zkir_version
    ?ledger_version ?ir_major () =
  (* CLI overrides win per setting; env fills the rest. Blank strings count
     as unset on both sides so `VAR= cmd --flag ...` cannot smuggle an
     empty value past conflict detection. *)
  let get2 a b =
    match nonblank_opt (getenv a) with
    | Some _ as v -> v
    | None -> nonblank_opt (getenv b)
  in
  let zkir =
    match nonblank_opt zkir_version with
    | Some _ as v -> v
    | None ->
        get2 "CABOL_MIDNIGHT_ZKIR_VERSION"
          "CABOL_MIDNIGHT_ZKIR_VERSION_OVERRIDE"
  in
  let ledger =
    match nonblank_opt ledger_version with
    | Some _ as v -> v
    | None ->
        get2 "CABOL_MIDNIGHT_LEDGER_VERSION"
          "CABOL_MIDNIGHT_LEDGER_VERSION_OVERRIDE"
  in
  let major =
    match ir_major with
    | Some _ as m -> Ok m
    | None -> (
        match
          get2 "CABOL_MIDNIGHT_IR_MAJOR" "CABOL_MIDNIGHT_IR_MAJOR_VERSION"
        with
        | None -> Ok None
        | Some s -> (
            match int_of_string_opt s with
            | Some n -> Ok (Some n)
            | None ->
                Error
                  (Printf.sprintf
                     "Unsupported CABOL_MIDNIGHT_IR_MAJOR %S (want 2 or 3)"
                     s)))
  in
  match major with
  | Error _ as e -> e
  | Ok major -> resolve_version_selection ?zkir_version:zkir ?ledger_version:ledger ?ir_major:major ()

let version_selection_of_env_exn ?getenv ?zkir_version ?ledger_version
    ?ir_major () =
  match version_selection_of_env ?getenv ?zkir_version ?ledger_version ?ir_major () with
  | Ok selection -> selection
  | Error detail -> invalid_arg detail

let official_success_policy =
  "pinning-alone-never-produces-official-success; text, binary/key, replay, verifier, and verified runner gates must all pass"

let string_list_json values =
  `List (List.map (fun value -> `String value) values)

(* Era descriptor for v3 queries: the ledger-v9 / ZKIR 3.x line as a JSON
   record. V2_ledger8 selects the historical pre-release observation
   above; V3_ledger9 selects the v9 line below. *)
let v9_era_descriptor_json =
  `Assoc
    [
      ("channel", `String pre_release_channel);
      ("ledger", `String pre_release_ledger);
      ("ledgerPackage", `String v9_ledger_package);
      ("ledgerPackageVersion", `String v9_ledger_package_version);
      ("runtimeFamily", `String v9_runtime_family);
      ("runtimeVersion", `String v9_runtime_version);
      ("zkirCrate", `String selected_zkir_crate);
      ("zkirCrateVersion", `String v9_selected_zkir_crate_version);
      ("zkirCrateVersions", string_list_json v9_selected_zkir_crate_versions);
      ("irSourceFormat", `String v9_ir_source_format);
      ("irSourceTag", `String v9_ir_source_tag);
      ("compactVersion", `String v9_compact_version);
      ("observedIn", `String pre_release_observed_in);
      ("selectionStatus", `String "explicit-v3-selection-required");
    ]

let pre_release_observation_json =
  `Assoc
    [
      ("channel", `String pre_release_channel);
      ("ledger", `String pre_release_ledger);
      ("zkirCrateVersion", `String pre_release_zkir_crate_version);
      ("observedIn", `String pre_release_observed_in);
      ("selectionStatus", `String pre_release_selection_status);
    ]

let era_descriptor_json = function
  | V2_ledger8 -> pre_release_observation_json
  | V3_ledger9 -> v9_era_descriptor_json

let selected_contract_evidence_status =
  "selected-public-contracts-structured-audited-execution-pending"

(* NOTE (MUS-R12 Items 2+4): publicExecutionEvidenceStatus is intentionally
   NOT a common field: each row carries its own audited-execution state.
   Serializer + proof-tool rows record the 2026-09-29 audited execution
   with full digests (Item 2); the proof-runner row records the 2026-09-29
   audited in-process prove-and-verify execution (Item 4, Route A). Only
   the ledger-package row stays pending. *)
let selected_evidence_common_fields =
  [
    ("selectionStatus", `String "selected-stable");
    ("channel", `String selected_channel);
    ("ledger", `String selected_ledger);
    ("authority", `String "midnight-official");
    ("sourceRepository", `String selected_source_repository);
    ("sourceUri", `String selected_source_uri);
    ("sourceRepositoryRef", `String selected_source_repository_ref);
    ("contentDigest", `String selected_content_digest);
  ]

let pending_execution_evidence_status = "pending-audited-real-tool-contract"

let executed_execution_evidence_status = "executed-with-digests-2026-09-29"

let selected_ledger_package_evidence_json =
  `Assoc
    ([
       ("evidenceKind", `String "selected-ledger-package");
       ("contractKind", `String "ledger-package");
       ("evidenceSourceStatus", `String "public-source-backed");
       ("ledgerPackage", `String selected_ledger_package);
       ("ledgerPackageVersion", `String selected_ledger_package_version);
       ("runtimeFamily", `String selected_runtime_family);
       ( "publicExecutionEvidenceStatus",
         `String pending_execution_evidence_status );
     ]
    @ selected_evidence_common_fields)

let selected_serializer_evidence_json =
  `Assoc
    ([
       ("evidenceKind", `String "selected-zkir-serializer-contract");
       ("contractKind", `String "zkir-ir-serializer");
       ("evidenceSourceStatus", `String "public-source-backed");
       ("contractName", `String selected_serializer_contract);
       ("contractVersion", `String selected_serializer_contract_version);
       ("crateName", `String selected_zkir_crate);
       ("crateVersion", `String selected_zkir_crate_version);
       ("irSourceFormat", `String selected_ir_source_format);
       ("instructionSetVersion", `String selected_instruction_set_version);
       ("binaryToolName", `String selected_serializer_binary_tool_name);
       ("requiredPinSubcommands", string_list_json [ "mock-compile" ]);
       ( "observedCliSubcommands",
         string_list_json
           [ "mock-compile"; "mock-compile-many"; "compile"; "compile-many" ]
       );
       ( "acceptedInputExtensions",
         string_list_json [ ".zkir"; ".zkir.map.json"; ".json" ] );
       (* Lane X: the OCaml serializer emits .bzkir under this pin. *)
       ( "generatedOutputExtensions",
         string_list_json [ ".zkir"; ".zkir.map.json"; ".bzkir" ] );
       ("validationCommandTemplate", `String "zkir mock-compile <candidate>");
       ( "trustBoundary",
         `String "pin-plus-audited-tool-execution-2026-09-29" );
       ( "publicExecutionEvidenceStatus",
         `String executed_execution_evidence_status );
       ( "auditedToolBinarySha256",
         `String
           "ad0ab522f9f513614f21544043e55f3c17d3a8c9c6de667ffad102e64b0f702a"
       );
       ( "auditedPromotedTextSha256",
         `String
           "d7f8d21a38f4533bfc3a0305730d9efd4bedbba770af8e188561d3ea51deedf6"
       );
     ]
    @ selected_evidence_common_fields)

let selected_proof_tool_evidence_json =
  `Assoc
    ([
       ("evidenceKind", `String "selected-proof-tool-contract");
       ("contractKind", `String "proof-artifact-compiler");
       ("evidenceSourceStatus", `String "public-source-backed");
       ("contractName", `String selected_proof_tool_contract);
       ("contractVersion", `String selected_proof_contract_version);
       ("binaryToolName", `String selected_proof_tool_binary_tool_name);
       ("requiredPinSubcommands", string_list_json [ "compile" ]);
       (* Lane X item 2: the tool consumes the serializer-owned bzkir and
          generates keys only. *)
       ( "acceptedInputExtensions",
         string_list_json [ ".zkir"; ".zkir.map.json"; ".json"; ".bzkir" ] );
       ( "generatedOutputExtensions",
         string_list_json [ ".prover"; ".verifier" ] );
       ("versionProbeTemplate", `String "zkir --version");
       ( "compileCommandTemplate",
         `String
           "zkir compile <official-zkir-binary> <prover-key-output> <verifier-key-output>"
       );
       ( "trustBoundary",
         `String "pin-plus-audited-tool-execution-2026-09-29" );
       ( "publicExecutionEvidenceStatus",
         `String executed_execution_evidence_status );
       ( "auditedToolBinarySha256",
         `String
           "ad0ab522f9f513614f21544043e55f3c17d3a8c9c6de667ffad102e64b0f702a"
       );
       ( "auditedBzkirSha256",
         `String
           "915bab14373d456f43ea6196618bf3a6d5220b7df76133b72569fe5b78e3ab66"
       );
       ( "auditedProverKeySha256",
         `String
           "45695a20d2bb7d85843329cb9050e198b7f4670ac537ae573338f340fc71951d"
       );
       ( "auditedVerifierKeySha256",
         `String
           "873cd0a65dc702459417a9fee908b4267d18f14725fd7a078e3b91cdda6be1e5"
       );
     ]
    @ selected_evidence_common_fields)

let selected_proof_runner_evidence_json =
  `Assoc
    ([
       ("evidenceKind", `String "selected-proof-runner-contract");
       ("contractKind", `String "proof-runner-replay");
       ("evidenceSourceStatus", `String "public-source-backed");
       ("contractName", `String selected_proof_runner_contract);
       ("contractVersion", `String selected_proof_contract_version);
       ("binaryToolName", `String selected_proof_runner_binary_tool_name);
       ("requiredPinSubcommands", string_list_json [ "prove-and-verify" ]);
       ( "acceptedInputExtensions",
         string_list_json [ ".json"; ".bzkir"; ".prover"; ".verifier" ] );
       ( "generatedOutputExtensions",
         string_list_json [ ".proof.json"; ".verification.json" ] );
       ( "versionProbeTemplate",
         `String "midnight-proof-runner --version" );
       ( "proveAndVerifyCommandTemplate",
         `String
           "midnight-proof-runner prove-and-verify <contract.midnight-abi.json> <contract.proof-artifacts.json> <replay-input.json> <proof-output.json> <verification-output.json>"
       );
       ( "trustBoundary",
         `String "pin-plus-audited-tool-execution-2026-09-29" );
       ( "releaseEligibility",
         `String "not-release-eligible-without-audited-runner-evidence" );
       ("currentHarnessStatus", `String "audited-execution-2026-09-29");
       ( "publicExecutionEvidenceStatus",
         `String executed_execution_evidence_status );
       ( "auditedRunnerBinarySha256",
         `String
           "4cca6d372b8a784967a61c6682168e2d90d94a84075a07b372c6442c78d9518d"
       );
       ( "auditedProofReturnValueSha256",
         `String
           "7155178159e3398e515d693e5ba406ebc648312797732ad61359f798d8edaa95"
       );
     ]
    @ selected_evidence_common_fields)

let selected_contract_evidence_json =
  `List
    [
      selected_ledger_package_evidence_json;
      selected_serializer_evidence_json;
      selected_proof_tool_evidence_json;
      selected_proof_runner_evidence_json;
    ]

let observed_not_selected_evidence_json =
  `List
    [
      `Assoc
        [
          ("evidenceKind", `String "pre-release-runtime-line");
          ("selectionStatus", `String pre_release_selection_status);
          ("channel", `String pre_release_channel);
          ("ledger", `String pre_release_ledger);
          ("zkirCrateVersion", `String pre_release_zkir_crate_version);
          ("observedIn", `String pre_release_observed_in);
          ("retargetPolicy", `String retarget_policy);
          ( "reason",
            `String
              "The public stable compatibility matrix targets ledger-v8; ledger-v9 / zkir 2.2.0 is treated as a future retarget decision." );
        ];
    ]

let decision_json =
  `Assoc
    [
      ("format", `String decision_format);
      ("version", `Int 1);
      ("target", `String target);
      ("decisionStatus", `String decision_status);
      ("selectedChannel", `String selected_channel);
      ("selectedLedger", `String selected_ledger);
      ("selectedLedgerPackage", `String selected_ledger_package);
      ("selectedLedgerPackageVersion", `String selected_ledger_package_version);
      ("selectedRuntimeFamily", `String selected_runtime_family);
      ("selectedSourceRepository", `String selected_source_repository);
      ("selectedSourceUri", `String selected_source_uri);
      ("selectedSourceRepositoryRef", `String selected_source_repository_ref);
      ("selectedContentDigest", `String selected_content_digest);
      ("selectedZkirCrate", `String selected_zkir_crate);
      ("selectedZkirCrateVersion", `String selected_zkir_crate_version);
      ("selectedIrSourceFormat", `String selected_ir_source_format);
      ( "selectedInstructionSetVersion",
        `String selected_instruction_set_version );
      ("selectedSerializerContract", `String selected_serializer_contract);
      ( "selectedSerializerContractVersion",
        `String selected_serializer_contract_version );
      ( "selectedSerializerBinaryToolName",
        `String selected_serializer_binary_tool_name );
      ("selectedProofToolContract", `String selected_proof_tool_contract);
      ( "selectedProofToolContractVersion",
        `String selected_proof_contract_version );
      ( "selectedProofToolBinaryToolName",
        `String selected_proof_tool_binary_tool_name );
      ("selectedProofRunnerContract", `String selected_proof_runner_contract);
      ( "selectedProofRunnerContractVersion",
        `String selected_proof_contract_version );
      ( "selectedProofRunnerBinaryToolName",
        `String selected_proof_runner_binary_tool_name );
      ( "selectedContractEvidenceStatus",
        `String selected_contract_evidence_status );
      ("selectedContractEvidence", selected_contract_evidence_json);
      ("observedNotSelectedEvidence", observed_not_selected_evidence_json);
      ( "preReleaseCandidate",
        `Assoc
          [
            ("channel", `String pre_release_channel);
            ("ledger", `String pre_release_ledger);
            ("zkirCrateVersion", `String pre_release_zkir_crate_version);
            ("observedIn", `String pre_release_observed_in);
            ("selectionStatus", `String pre_release_selection_status);
            ( "reason",
              `String
                "The public stable compatibility matrix targets ledger-v8; ledger-v9 / zkir 2.2.0 is treated as a future retarget decision." );
          ] );
      ("retargetPolicy", `String retarget_policy);
      ("officialSuccessPolicy", `String official_success_policy);
      ( "publicEvidence",
        string_list_json
          [
            "Midnight release overview records Ledger 8.0 on Preview, Preprod, and Mainnet.";
            "Midnight SDK compatibility matrix records @midnight-ntwrk/ledger-v8 8.0.3 as the stable ledger package.";
            "Node 2.0.0 alpha release notes mention ledger 9 / zkir 2.2.0 as a pre-release runtime line.";
          ] );
    ]

(* MZK-J-01 (S4 freeze): versioned replay-input + verifier-output schema
   contract. Unlike the selected external contracts above, these schemas are
   CABOL-defined (authority "cabol"); the constants mirror the shape the
   Backend/Replay_file validators enforce, and the freeze fixtures prove the
   lockstep. Any field change bumps the corresponding *_schema_version to 2
   and keeps version 1 readable. *)
let replay_schema_authority = "cabol"

let replay_schema_version = 1

let replay_input_schema_format = "cabol-midnight-replay-input"

let replay_input_bundle_schema_format = "cabol-midnight-replay-input-bundle"

let replay_input_schema_version = 1

let replay_input_required_top_level_fields =
  [ "format"; "version"; "target"; "contract"; "backendMode"; "circuit" ]

let replay_input_required_sections =
  [ "entryArguments"; "ledgerSnapshots"; "witnessReturns" ]

let replay_input_digest_fields =
  [ "midnightAbiDigest"; "proofArtifactIndexDigest" ]

let verifier_result_schema_format =
  "cabol-official-proof-runner-verifier-result"

let verifier_result_schema_version = 1

let verifier_result_statuses =
  [ "accepted"; "rejected"; "schema-invalid"; "contract-rejected"; "not-run" ]

let verifier_success_fields = [ "verified"; "success" ]

let proof_runner_replay_artifact_schema_format =
  "cabol-official-proof-runner-replay-artifact"

let proof_runner_replay_artifact_schema_version = 1

let command_summary_schema_format = "cabol-command-summary"

let command_summary_schema_version = 1

(* Must stay equal to Backend.semantic_value_digest_algorithm; pinned by the
   freeze test (this module sits below Backend, so the string is repeated
   rather than referenced). *)
let semantic_value_digest_algorithm =
  "sha256-normalized-proof-output-value-fingerprint-v1"

let semantic_value_digest_match_statuses =
  [
    "not-required";
    "algorithm-missing";
    "algorithm-unsupported";
    "observed-unavailable";
    "matched";
    "mismatched";
  ]

let digest_binding_algorithm = "sha256"

let digest_binding_fields =
  [
    "replayInputDigest";
    "proofArtifactIndexDigest";
    "trustedOfficialProofArtifacts";
    "proofOutputDigest";
    "verificationOutputDigest";
  ]

let replay_schema_freeze_json =
  `Assoc
    [
      ("format", `String "cabol-replay-schema-freeze-v1");
      ("version", `Int replay_schema_version);
      ("authority", `String replay_schema_authority);
      ("target", `String target);
      ( "replayInput",
        `Assoc
          [
            ("format", `String replay_input_schema_format);
            ("bundleFormat", `String replay_input_bundle_schema_format);
            ("version", `Int replay_input_schema_version);
            ( "requiredTopLevelFields",
              string_list_json replay_input_required_top_level_fields );
            ("requiredSections", string_list_json replay_input_required_sections);
            ("digestFields", string_list_json replay_input_digest_fields);
          ] );
      ( "verifierResult",
        `Assoc
          [
            ("format", `String verifier_result_schema_format);
            ("version", `Int verifier_result_schema_version);
            ("statuses", string_list_json verifier_result_statuses);
            ("successFields", string_list_json verifier_success_fields);
          ] );
      ( "proofRunnerReplayArtifact",
        `Assoc
          [
            ( "format",
              `String proof_runner_replay_artifact_schema_format );
            ("version", `Int proof_runner_replay_artifact_schema_version);
          ] );
      ( "commandSummary",
        `Assoc
          [
            ("format", `String command_summary_schema_format);
            ("version", `Int command_summary_schema_version);
          ] );
      ( "semanticValueDigest",
        `Assoc
          [
            ("algorithm", `String semantic_value_digest_algorithm);
            ( "matchStatuses",
              string_list_json semantic_value_digest_match_statuses );
          ] );
      ( "digestBinding",
        `Assoc
          [
            ("algorithm", `String digest_binding_algorithm);
            ("fields", string_list_json digest_binding_fields);
          ] );
    ]

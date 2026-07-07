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
let pre_release_zkir_crate_version = "2.2.0"
let pre_release_observed_in = "node-2.0.0-alpha.1"
let pre_release_selection_status = "observed-not-selected"
let retarget_policy = "do-not-retarget-to-pre-release-without-explicit-slice"

let official_success_policy =
  "pinning-alone-never-produces-official-success; text, binary/key, replay, verifier, and verified runner gates must all pass"

let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let selected_contract_evidence_status =
  "selected-public-contracts-structured-audited-execution-pending"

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
    ( "publicExecutionEvidenceStatus",
      `String "pending-audited-real-tool-contract" );
  ]

let selected_ledger_package_evidence_json =
  `Assoc
    ([
       ("evidenceKind", `String "selected-ledger-package");
       ("contractKind", `String "ledger-package");
       ("evidenceSourceStatus", `String "public-source-backed");
       ("ledgerPackage", `String selected_ledger_package);
       ("ledgerPackageVersion", `String selected_ledger_package_version);
       ("runtimeFamily", `String selected_runtime_family);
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
       ( "generatedOutputExtensions",
         string_list_json [ ".zkir"; ".zkir.map.json" ] );
       ("validationCommandTemplate", `String "zkir mock-compile <candidate>");
       ( "trustBoundary",
         `String "pin-validation-only-until-audited-tool-evidence" );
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
       ( "acceptedInputExtensions",
         string_list_json [ ".zkir"; ".zkir.map.json"; ".json" ] );
       ( "generatedOutputExtensions",
         string_list_json [ ".bzkir"; ".prover"; ".verifier" ] );
       ("versionProbeTemplate", `String "zkir --version");
       ( "compileCommandTemplate",
         `String
           "zkir compile <official-zkir-text> <official-zkir-source-map> <contract.midnight-abi.json> <binary-zkir-output> <prover-key-output> <verifier-key-output>"
       );
       ( "trustBoundary",
         `String "pin-validation-only-until-audited-tool-evidence" );
     ]
    @ selected_evidence_common_fields)

let selected_proof_runner_evidence_json =
  `Assoc
    ([
       ("evidenceKind", `String "selected-proof-runner-contract");
       ("contractKind", `String "proof-runner-replay");
       ( "evidenceSourceStatus",
         `String "public-runner-contract-evidence-unavailable" );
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
         `String "pin-validation-only-until-audited-runner-evidence" );
       ( "releaseEligibility",
         `String "not-release-eligible-without-audited-runner-evidence" );
       ("currentHarnessStatus", `String "test-harness-only");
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

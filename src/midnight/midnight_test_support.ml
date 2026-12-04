(* M51 (controller-full-code-review-2026-09-12): test-support surface for the
   Midnight fake official-tool machinery.

   This module lives in a workspace-private, unwrapped library
   ([midnight_test_support], no [public_name]) on purpose:

   - the installed [cabol.midnight] interface must not advertise the fake-tool
     lifecycle constructors (see [Backend.make_official_*_config] consumers);
   - production code must never depend on this library (dune dependency
     direction: only test stanzas link it).

   The lifecycle *types* remain in [Backend] because the production official
   tool config records ([official_proof_tool_config.fake_lifecycle],
   [official_serializer_tool_config.serializer_fake_lifecycle]) embed them and
   the compile path's fake lifecycle JSON is pinned by test_midnight. Only the
   construction surface moved here, verbatim from [backend.ml]. *)

let make_official_fake_tool_lifecycle ?(version_exit_code = 0)
    ?(version_stdout = "fake-midnight-proof-tool 1.0")
    ?compatible_version_prefix ?(invocation_exit_code = 0) ?(outputs = []) () =
  {
    Cabol_midnight.Backend.version_exit_code = version_exit_code;
    Cabol_midnight.Backend.version_stdout = version_stdout;
    Cabol_midnight.Backend.compatible_version_prefix =
      compatible_version_prefix;
    Cabol_midnight.Backend.invocation_exit_code = invocation_exit_code;
    Cabol_midnight.Backend.outputs = outputs;
  }

let make_official_fake_serializer_lifecycle
    ?(version_exit_code = 0)
    ?(version_stdout = "fake-midnight-zkir-serializer 1.0")
    ?compatible_version_prefix ?(invocation_exit_code = 0)
    ?(validation_exit_code = 0) ?(outputs = []) () =
  {
    Cabol_midnight.Backend.serializer_version_exit_code = version_exit_code;
    Cabol_midnight.Backend.serializer_version_stdout = version_stdout;
    Cabol_midnight.Backend.serializer_compatible_version_prefix =
      compatible_version_prefix;
    Cabol_midnight.Backend.serializer_invocation_exit_code =
      invocation_exit_code;
    Cabol_midnight.Backend.serializer_validation_exit_code =
      validation_exit_code;
    Cabol_midnight.Backend.serializer_outputs = outputs;
  }

(* M52: the fake official-tool scripts and verified-official pin fixtures
   previously defined twice (test_midnight.ml and the generated-property
   harness). Both suites consume this single definition; the script strings
   and pin values are byte-identical to the definitions they replace
   (contract names/versions come from the selected contract so both suites
   see exactly the values they hard-coded / selected). *)

let serializer_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-zkir-serializer 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"mock-compile\" ] && [ -s \"$2\" ]; then\n\
   \  printf 'validated %s\\n' \"$2\"\n\
   \  exit 0\n\
   fi\n\
   printf 'unexpected serializer arguments: %s %s\\n' \"$1\" \"$2\" >&2\n\
   exit 23\n"

(* Lane X item 2: the fake tool mirrors the honest contract — $2 is the
   serializer-owned .bzkir (required non-empty); the tool writes keys
   only and stages the consumable zkir/ + keys/ layout from them. *)
let proof_tool_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-tool 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"compile\" ] && [ -s \"$2\" ]; then\n\
   \  bzkir=\"$2\"\n\
   \  official_dir=$(dirname \"$2\")\n\
   \  root_dir=$(dirname \"$(dirname \"$official_dir\")\")\n\
   \  circuit=$(basename \"$2\" .bzkir)\n\
   \  mkdir -p \"$(dirname \"$bzkir\")\" \"$(dirname \"$3\")\" \"$(dirname \"$4\")\" \"$root_dir/zkir\" \"$root_dir/keys\"\n\
   \  printf 'fake-prover:%s\\n' \"$2\" > \"$3\"\n\
   \  printf 'fake-verifier:%s\\n' \"$2\" > \"$4\"\n\
   \  raw_ref=\"$root_dir/direct-zkir/raw-artifact/$circuit.zkir.experimental\"\n\
   \  if [ -s \"$raw_ref\" ]; then\n\
   \    cp \"$raw_ref\" \"$root_dir/zkir/$circuit.zkir\"\n\
   \  else\n\
   \    printf 'fake-managed-zkir:%s\\n' \"$2\" > \"$root_dir/zkir/$circuit.zkir\"\n\
   \  fi\n\
   \  cp \"$bzkir\" \"$root_dir/zkir/$circuit.bzkir\"\n\
   \  cp \"$3\" \"$root_dir/keys/$circuit.prover\"\n\
   \  cp \"$4\" \"$root_dir/keys/$circuit.verifier\"\n\
   \  printf 'generated %s %s %s\\n' \"$bzkir\" \"$3\" \"$4\"\n\
   \  exit 0\n\
   fi\n\
   printf 'unexpected proof arguments: %s %s %s %s\\n' \"$1\" \"$2\" \"$3\" \"$4\" >&2\n\
   exit 31\n"

let verified_official_serializer_pin () =
  Cabol_midnight.Direct_zkir_emit.make_official_serializer_pin
    ~pin_kind:"official-serializer-command-contract"
    ~contract_name:"midnight-zkir-ir-json-v2"
    ~contract_version:"midnight-zkir-2.1.0-ledger-8-b355195"
    ~authority:"midnight-official"
    ~source_uri:
      ("https://github.com/midnightntwrk/midnight-ledger/tree/"
     ^ "b3551952593f44e82308ca4802bfb849453ea199/zkir")
    ~content_digest:"git:b3551952593f44e82308ca4802bfb849453ea199"
    ~source_repository_ref:"ledger-8:b3551952593f44e82308ca4802bfb849453ea199"
    ~crate_name:"midnight-zkir" ~crate_version:"2.1.0"
    ~ir_format:"serde-json-ir-source-v2-generic"
    ~instruction_set_version:"ir-source-v2.1" ~binary_tool_name:"zkir"
    ~validation_command:"zkir mock-compile <candidate>"
    ~supported_cli_subcommands:
      [ "mock-compile"; "mock-compile-many"; "compile"; "compile-many" ]
    ~accepted_input_extensions:[ ".zkir"; ".zkir.map.json"; ".json" ]
    ~generated_output_extensions:[ ".zkir"; ".zkir.map.json"; ".bzkir" ]
    ~verified_official:true ()

let verified_official_proof_tool_pin () =
  Cabol_midnight.Backend.make_official_proof_tool_pin
    ~pin_kind:"official-proof-tool-command-contract"
    ~contract_name:
      Cabol_midnight.Official_external_contract.selected_proof_tool_contract
    ~contract_version:
      Cabol_midnight.Official_external_contract.selected_proof_contract_version
    ~authority:"midnight-official"
    ~source_uri:
      ("https://github.com/midnightntwrk/midnight-ledger/tree/"
     ^ "b3551952593f44e82308ca4802bfb849453ea199/zkir")
    ~content_digest:"git:b3551952593f44e82308ca4802bfb849453ea199"
    ~source_repository_ref:"ledger-8:b3551952593f44e82308ca4802bfb849453ea199"
    ~binary_tool_name:"zkir"
    ~version_probe_command:"zkir --version"
    ~compile_command:
      "zkir compile <official-zkir-binary> <prover-key-output> <verifier-key-output>"
    ~supported_cli_subcommands:[ "compile" ]
    ~accepted_input_extensions:[ ".zkir"; ".zkir.map.json"; ".json"; ".bzkir" ]
    ~generated_output_extensions:[ ".prover"; ".verifier" ]
    ~verified_official:true ()

let verified_official_proof_runner_pin () =
  Cabol_midnight.Backend.make_official_proof_runner_pin
    ~pin_kind:"official-proof-runner-command-contract"
    ~contract_name:
      Cabol_midnight.Official_external_contract.selected_proof_runner_contract
    ~contract_version:
      Cabol_midnight.Official_external_contract.selected_proof_contract_version
    ~authority:"midnight-official"
    ~source_uri:
      ("https://github.com/midnightntwrk/midnight-ledger/tree/"
     ^ "b3551952593f44e82308ca4802bfb849453ea199/zkir")
    ~content_digest:"git:b3551952593f44e82308ca4802bfb849453ea199"
    ~source_repository_ref:"ledger-8:b3551952593f44e82308ca4802bfb849453ea199"
    ~binary_tool_name:"midnight-proof-runner"
    ~version_probe_command:"midnight-proof-runner --version"
    ~prove_and_verify_command:
      "midnight-proof-runner prove-and-verify <contract.midnight-abi.json> <contract.proof-artifacts.json> <replay-input.json> <proof-output.json> <verification-output.json>"
    ~supported_cli_subcommands:[ "prove-and-verify" ]
    ~accepted_input_extensions:[ ".json"; ".bzkir"; ".prover"; ".verifier" ]
    ~generated_output_extensions:[ ".proof.json"; ".verification.json" ]
    ~verified_official:true ()

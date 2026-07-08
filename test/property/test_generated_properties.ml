(* Deterministic generated-property harness.
 *
 * This executable is intentionally separate from the corpus QCheck
 * properties. It gives future generated CABOL models a stable command
 * surface for seed/count/property selection and replay-file emission.
 *
 * The first concrete generated property targets the Midnight
 * proof-runner replay artifact. It compiles a small official-direct
 * pure-hash fixture through fake official serializer/proof/runner tools
 * and checks the replay artifact fields that later minimized property
 * replay will consume.
 *
 * Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
 * Licensed under Apache 2.0 *)

type config = {
  seed : int;
  count : int;
  shrink_limit : int;
  target_filter : string option;
  backend_mode_filter : string option;
  property_filter : string option;
  replay_output_dir : string option;
  replay_input_path : string option;
}

type scenario =
  | Static_readiness
  | Successful_replay
  | Verified_success
  | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success
  | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success
  | Witness_hash_short_return
  | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success
  | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success
  | Verified_unit_goback_success
  | Verified_byte_identity_success
  | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Byte_identity_short_input
  | Uint64_identity_negative
  | Uint64_identity_overflow
  | Verified_ledger_success
  | Verified_ledger_bytes_success
  | Verified_ledger_group_leaf_success
  | Verified_field_identity_success
  | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success
  | Ledger_snapshot_overflow
  | Ledger_bytes_short_snapshot
  | Field_identity_over_modulus
  | Field_identity_wrong_domain
  | Boolean_identity_wrong_domain
  | Overwide_public_input
  | Replay_invalid_json
  | Replay_top_level_array
  | Replay_missing_entry_arguments_section
  | Proof_output_circuit_mismatch
  | Proof_output_not_object
  | Verification_circuit_mismatch
  | Verification_output_not_object
  | Verification_success_conflict
  | Verification_success_not_boolean
  | Verifier_reject
  | Contract_reject
  | Verified_incomplete_replay_coverage
  | Verified_bulletin_bundle_success

let property_midnight_replay_schema =
  "midnight-proof-runner-replay-schema"

let property_midnight_replay_file =
  "midnight-proof-runner-replay-file"

let property_midnight_replay_determinism =
  "midnight-proof-runner-replay-determinism"

let property_midnight_direct_comparison_machine_schema =
  "midnight-direct-comparison-machine-schema"

let property_midnight_direct_comparison_replay_file =
  "midnight-direct-comparison-replay-file"

let property_generated_model_skeleton = "generated-model-skeleton"

let property_generated_model_invariants = "generated-model-invariants"

let property_generated_model_positive_renderers =
  "generated-model-positive-renderers"

let property_generated_model_invalid_renderers =
  "generated-model-invalid-renderers"

let property_generated_model_invalid_families =
  "generated-model-invalid-families"

let property_generated_model_invalid_shrinkers =
  "generated-model-invalid-shrinkers"

let property_generated_model_invalid_replays =
  "generated-model-invalid-replays"

let property_generated_model_invalid_replay_file =
  "generated-model-invalid-replay-file"

let property_generated_model_invalid_replay_determinism =
  "generated-model-invalid-replay-determinism"

let target_name = "MIDNIGHT-ZKIR-V1"

let backend_mode_name = "official-direct-zkir"

let field_identity_contract_name =
  (Generated_model.midnight_field_identity_program ()).contract_name

let boolean_identity_contract_name =
  (Generated_model.midnight_boolean_identity_program ()).contract_name

let byte_identity_contract_name =
  (Generated_model.midnight_byte_identity_program ()).contract_name

let byte5_identity_contract_name =
  (Generated_model.midnight_byte5_identity_program ()).contract_name

let uint64_identity_contract_name =
  (Generated_model.midnight_uint64_identity_program ()).contract_name

let field_equality_contract_name =
  (Generated_model.midnight_field_equality_program ()).contract_name

let vector_length_contract_name =
  (Generated_model.midnight_vector_length_program ()).contract_name

let vector_index_contract_name =
  (Generated_model.midnight_vector_index_program ()).contract_name

let field_constant_contract_name =
  (Generated_model.midnight_field_constant_program ()).contract_name

let ledger_group_leaf_contract_name =
  (Generated_model.midnight_read_only_ledger_group_leaf_program ()).contract_name

let scenario_count = 71

let default_config =
  {
    seed = 0xCAB0;
    count = scenario_count;
    shrink_limit = 0;
    target_filter = None;
    backend_mode_filter = None;
    property_filter = None;
    replay_output_dir = None;
    replay_input_path = None;
  }

let usage () =
  let text =
    "usage: test_generated_properties.exe [--seed N] [--count N] "
    ^ "[--shrink-limit N] [--target NAME] [--backend-mode NAME] "
    ^ "[--property NAME] [--replay-output DIR] [--replay-input PATH]\n"
    ^ "properties:\n  "
    ^ property_midnight_replay_schema ^ "\n  "
    ^ property_midnight_replay_file ^ "\n  "
    ^ property_midnight_replay_determinism ^ "\n  "
    ^ property_midnight_direct_comparison_machine_schema ^ "\n  "
    ^ property_midnight_direct_comparison_replay_file ^ "\n  "
    ^ property_generated_model_skeleton ^ "\n  "
    ^ property_generated_model_invariants ^ "\n  "
    ^ property_generated_model_positive_renderers ^ "\n  "
    ^ property_generated_model_invalid_renderers ^ "\n  "
    ^ property_generated_model_invalid_families ^ "\n  "
    ^ property_generated_model_invalid_shrinkers ^ "\n  "
    ^ property_generated_model_invalid_replays ^ "\n  "
    ^ property_generated_model_invalid_replay_file ^ "\n  "
    ^ property_generated_model_invalid_replay_determinism ^ "\n"
  in
  Printf.eprintf "%s" text

let parse_args argv =
  let rec loop cfg i =
    if i >= Array.length argv then cfg
    else
      match argv.(i) with
      | "--seed" when i + 1 < Array.length argv ->
          loop { cfg with seed = int_of_string argv.(i + 1) } (i + 2)
      | "--count" when i + 1 < Array.length argv ->
          loop { cfg with count = int_of_string argv.(i + 1) } (i + 2)
      | "--shrink-limit" when i + 1 < Array.length argv ->
          loop { cfg with shrink_limit = int_of_string argv.(i + 1) } (i + 2)
      | "--target" when i + 1 < Array.length argv ->
          loop { cfg with target_filter = Some argv.(i + 1) } (i + 2)
      | "--backend-mode" when i + 1 < Array.length argv ->
          loop { cfg with backend_mode_filter = Some argv.(i + 1) } (i + 2)
      | "--property" when i + 1 < Array.length argv ->
          loop { cfg with property_filter = Some argv.(i + 1) } (i + 2)
      | "--replay-output" when i + 1 < Array.length argv ->
          loop { cfg with replay_output_dir = Some argv.(i + 1) } (i + 2)
      | "--replay-input" when i + 1 < Array.length argv ->
          loop { cfg with replay_input_path = Some argv.(i + 1) } (i + 2)
      | "--help" | "-h" ->
          usage ();
          exit 0
      | arg ->
          usage ();
          failwith ("unknown or incomplete generated-property argument: " ^ arg)
  in
  let cfg = loop default_config 1 in
  if cfg.count < 1 then failwith "--count must be positive";
  if cfg.shrink_limit < 0 then failwith "--shrink-limit must be non-negative";
  cfg

let find_project_root () =
  let rec search dir =
    if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then failwith "Cannot find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let project_root = find_project_root ()

let () = Sys.chdir project_root

let ensure_dir path =
  let rec loop dir =
    if dir = "" || dir = Filename.dirname dir then ()
    else if Sys.file_exists dir then ()
    else (
      loop (Filename.dirname dir);
      Unix.mkdir dir 0o755)
  in
  loop path

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let write_text_file path content =
  ensure_dir (Filename.dirname path);
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content)

let write_executable path content =
  write_text_file path content;
  Unix.chmod path 0o755

let make_temp_dir prefix =
  let base = Filename.get_temp_dir_name () in
  let rec loop attempts =
    let path =
      Filename.concat base
        (Printf.sprintf "%s_%d_%d" prefix (Unix.getpid ()) attempts)
    in
    try
      Unix.mkdir path 0o755;
      path
    with Unix.Unix_error (Unix.EEXIST, _, _) -> loop (attempts + 1)
  in
  loop 0

let parse_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok program -> program
  | Error err -> failwith (Cabol_parser.Parse.format_error err)

let parse_pure_hash_commitment () =
  let path =
    Filename.concat project_root
      "test/golden/midnight/pure_hash_commitment/pure_hash_commitment.cabol"
  in
  parse_source ~filename:path (read_file path)

let parse_privacy_bulletin_board () =
  let path =
    Filename.concat project_root
      "test/golden/midnight/privacy_bulletin_board/privacy_bulletin_board.cabol"
  in
  parse_source ~filename:path (read_file path)

let parse_ledger_map_lookup_program () =
  parse_source ~filename:"ledger_map_lookup.generated.cabol"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LEDGER-MAP-LOOKUP.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 LOOKUP-INPUTS.
   05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT LOOKUP-BALANCE USING ACCOUNT-KEY.
    GOBACK RETURNING BALANCES(ACCOUNT-KEY).

END CONTRACT LEDGER-MAP-LOOKUP.
|}

let generated_map_write_cases =
  Generated_model.generated_map_write_proof_output_cases

let generated_map_insert_case =
  Generated_model.generated_map_insert_proof_output_case

let expected_map_output_semantics_status
    (map_case : Generated_model.map_write_proof_output_case) =
  map_case.expected_output_semantics_status

let expected_map_ledger_write_output_policy
    (map_case : Generated_model.map_write_proof_output_case) =
  map_case.expected_output_policy

let parse_map_ledger_write_program
    (map_case : Generated_model.map_write_proof_output_case) =
  parse_source
    ~filename:("map_ledger_write_" ^ map_case.case_id ^ ".generated.cabol")
    (Printf.sprintf
       {|
IDENTIFICATION DIVISION.
CONTRACT-ID. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
%s

LINKAGE SECTION.
01 RUN-INPUTS.
%s

PROCEDURE DIVISION.
ENTRY-POINT %s USING %s.
    %s
    EXIT-CIRCUIT.

END CONTRACT %s.
|}
       map_case.contract_id map_case.map_declaration
       map_case.linkage_declarations map_case.entry_name
       map_case.entry_arguments map_case.source_statement
       map_case.contract_id)

let parse_map_proof_output_duplicate_program () =
  parse_source ~filename:"ledger_map_proof_output.generated.cabol"
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. LEDGER-MAP-PROOF-OUTPUT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
01 BALANCES MAP-OF BYTESTRING TO INTEGER.

LINKAGE SECTION.
01 SET-BALANCE-INPUTS.
   05 ACCOUNT-KEY-A OCTET-VECTOR LENGTH 32.
   05 ACCOUNT-KEY-B OCTET-VECTOR LENGTH 32.

PROCEDURE DIVISION.
ENTRY-POINT SET-BALANCE USING ACCOUNT-KEY-A ACCOUNT-KEY-B.
    ADD 7 TO BALANCES(ACCOUNT-KEY-A) WITH DISCLOSURE.
    ADD 9 TO BALANCES(ACCOUNT-KEY-B) WITH DISCLOSURE.
    EXIT-CIRCUIT.

END CONTRACT LEDGER-MAP-PROOF-OUTPUT.
|}

let map_replay_hex = Generated_model.map_boundary_replay_hex

let generated_map_replay_cases =
  Generated_model.generated_map_boundary_replay_cases

let parse_map_replay_lookup_program replay_case =
  parse_source
    ~filename:
      ( "map_replay_lookup_"
      ^ replay_case.Generated_model.replay_case_id
      ^ ".generated.cabol" )
    (Printf.sprintf
       {|
IDENTIFICATION DIVISION.
CONTRACT-ID. %s.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
LEDGER-STORAGE SECTION.
%s

LINKAGE SECTION.
01 LOOKUP-INPUTS.
%s

PROCEDURE DIVISION.
ENTRY-POINT %s USING %s.
    GOBACK RETURNING %s.

END CONTRACT %s.
|}
       replay_case.Generated_model.replay_contract_id
       replay_case.Generated_model.replay_map_declaration
       replay_case.Generated_model.replay_linkage_declarations
       replay_case.Generated_model.replay_entry_name
       replay_case.Generated_model.replay_entry_arguments
       replay_case.Generated_model.replay_return_expression
       replay_case.Generated_model.replay_contract_id)

let midnight_abi_json program =
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  if ir.diagnostics <> [] then
    failwith
      (Printf.sprintf "Midnight ABI fixture lowered with diagnostics: %s"
         (ir.diagnostics
         |> List.map (fun (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) ->
                diagnostic.code)
         |> String.concat ", "));
  Cabol_midnight.Backend.midnight_abi_json
    ~backend_mode:Cabol_midnight.Backend.Official_direct_zkir ir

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
    ~generated_output_extensions:[ ".zkir"; ".zkir.map.json" ]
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
      "zkir compile <official-zkir-text> <official-zkir-source-map> <contract.midnight-abi.json> <binary-zkir-output> <prover-key-output> <verifier-key-output>"
    ~supported_cli_subcommands:[ "compile" ]
    ~accepted_input_extensions:[ ".zkir"; ".zkir.map.json"; ".json" ]
    ~generated_output_extensions:[ ".bzkir"; ".prover"; ".verifier" ]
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

let proof_tool_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-tool 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"compile\" ] && [ -s \"$2\" ] && [ -s \"$3\" ] && [ -s \"$4\" ]; then\n\
   \  official_dir=$(dirname \"$2\")\n\
   \  root_dir=$(dirname \"$(dirname \"$official_dir\")\")\n\
   \  circuit=$(basename \"$2\" .zkir)\n\
   \  mkdir -p \"$(dirname \"$5\")\" \"$(dirname \"$6\")\" \"$(dirname \"$7\")\" \"$root_dir/zkir\" \"$root_dir/keys\"\n\
   \  printf 'fake-bzkir:%s\\n' \"$2\" > \"$5\"\n\
   \  printf 'fake-prover:%s\\n' \"$4\" > \"$6\"\n\
   \  printf 'fake-verifier:%s\\n' \"$4\" > \"$7\"\n\
   \  raw_ref=\"$root_dir/direct-zkir/raw-artifact/$circuit.zkir.experimental\"\n\
   \  if [ -s \"$raw_ref\" ]; then\n\
   \    cp \"$raw_ref\" \"$root_dir/zkir/$circuit.zkir\"\n\
   \  else\n\
   \    printf 'fake-managed-zkir:%s\\n' \"$2\" > \"$root_dir/zkir/$circuit.zkir\"\n\
   \  fi\n\
   \  cp \"$5\" \"$root_dir/zkir/$circuit.bzkir\"\n\
   \  cp \"$6\" \"$root_dir/keys/$circuit.prover\"\n\
   \  cp \"$7\" \"$root_dir/keys/$circuit.verifier\"\n\
   \  printf 'generated %s %s %s\\n' \"$5\" \"$6\" \"$7\"\n\
   \  exit 0\n\
   fi\n\
   printf 'unexpected proof arguments: %s %s %s %s %s %s %s\\n' \"$1\" \"$2\" \"$3\" \"$4\" \"$5\" \"$6\" \"$7\" >&2\n\
   exit 31\n"

let proof_runner_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-runner 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"prove-and-verify\" ] && [ -s \"$2\" ] && [ -s \"$3\" ] && [ -s \"$4\" ]; then\n\
   \  mkdir -p \"$(dirname \"$5\")\" \"$(dirname \"$6\")\"\n\
   \  printf '{\"circuit\":\"commit\",\"proof\":\"fake-proof\",\"returnValue\":{\"value\":{\"bytesHex\":\"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f\"}}}\\n' > \"$5\"\n\
   \  printf '{\"circuit\":\"commit\",\"verified\":true}\\n' > \"$6\"\n\
   \  printf 'proved %s verified %s\\n' \"$5\" \"$6\"\n\
   \  exit 0\n\
   fi\n\
   printf 'proof runner replay should not run\\n' >&2\n\
   exit 41\n"

let verifier_reject_proof_runner_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-runner 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"prove-and-verify\" ] && [ -s \"$2\" ] && [ -s \"$3\" ] && [ -s \"$4\" ]; then\n\
   \  mkdir -p \"$(dirname \"$5\")\" \"$(dirname \"$6\")\"\n\
   \  printf '{\"circuit\":\"commit\",\"proof\":\"fake-proof\",\"returnValue\":{\"value\":{\"bytesHex\":\"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f\"}}}\\n' > \"$5\"\n\
   \  printf '{\"circuit\":\"commit\",\"verified\":false}\\n' > \"$6\"\n\
   \  printf 'proved %s rejected %s\\n' \"$5\" \"$6\"\n\
   \  exit 0\n\
   fi\n\
   printf 'proof runner replay should not run\\n' >&2\n\
   exit 41\n"

let contract_reject_proof_runner_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-runner 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"prove-and-verify\" ] && [ -s \"$2\" ] && [ -s \"$3\" ] && [ -s \"$4\" ]; then\n\
   \  mkdir -p \"$(dirname \"$5\")\" \"$(dirname \"$6\")\"\n\
   \  printf '{\"circuit\":\"commit\",\"proof\":\"fake-proof\",\"returnValue\":{\"value\":{\"bytesHex\":\"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f\"}}}\\n' > \"$5\"\n\
   \  printf '{\"circuit\":\"commit\",\"verified\":false,\"failurePhase\":\"contract-reject\",\"contractRejectCode\":\"COMMIT-REJECT-001\",\"contractRejectReason\":\"COMMIT REJECTED\"}\\n' > \"$6\"\n\
   \  printf 'proved %s contract-rejected %s\\n' \"$5\" \"$6\"\n\
   \  exit 0\n\
   fi\n\
   printf 'proof runner replay should not run\\n' >&2\n\
   exit 41\n"

let proof_output_circuit_mismatch_proof_runner_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-runner 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"prove-and-verify\" ] && [ -s \"$2\" ] && [ -s \"$3\" ] && [ -s \"$4\" ]; then\n\
   \  mkdir -p \"$(dirname \"$5\")\" \"$(dirname \"$6\")\"\n\
   \  printf '{\"circuit\":\"wrong_circuit\",\"proof\":\"fake-proof\",\"returnValue\":{\"value\":{\"bytesHex\":\"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f\"}}}\\n' > \"$5\"\n\
   \  printf '{\"circuit\":\"commit\",\"verified\":true}\\n' > \"$6\"\n\
   \  printf 'proved %s verified %s\\n' \"$5\" \"$6\"\n\
   \  exit 0\n\
   fi\n\
   printf 'proof runner replay should not run\\n' >&2\n\
   exit 41\n"

let proof_output_not_object_proof_runner_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-runner 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"prove-and-verify\" ] && [ -s \"$2\" ] && [ -s \"$3\" ] && [ -s \"$4\" ]; then\n\
   \  mkdir -p \"$(dirname \"$5\")\" \"$(dirname \"$6\")\"\n\
   \  printf '[]\\n' > \"$5\"\n\
   \  printf '{\"circuit\":\"commit\",\"verified\":true}\\n' > \"$6\"\n\
   \  printf 'proved %s proof-output-not-object %s\\n' \"$5\" \"$6\"\n\
   \  exit 0\n\
   fi\n\
   printf 'proof runner replay should not run\\n' >&2\n\
   exit 41\n"

let verification_circuit_mismatch_proof_runner_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-runner 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"prove-and-verify\" ] && [ -s \"$2\" ] && [ -s \"$3\" ] && [ -s \"$4\" ]; then\n\
   \  mkdir -p \"$(dirname \"$5\")\" \"$(dirname \"$6\")\"\n\
   \  printf '{\"circuit\":\"commit\",\"proof\":\"fake-proof\",\"returnValue\":{\"value\":{\"bytesHex\":\"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f\"}}}\\n' > \"$5\"\n\
   \  printf '{\"circuit\":\"wrong_circuit\",\"verified\":true}\\n' > \"$6\"\n\
   \  printf 'proved %s verifier-schema-mismatch %s\\n' \"$5\" \"$6\"\n\
   \  exit 0\n\
   fi\n\
   printf 'proof runner replay should not run\\n' >&2\n\
   exit 41\n"

let verification_output_not_object_proof_runner_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-runner 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"prove-and-verify\" ] && [ -s \"$2\" ] && [ -s \"$3\" ] && [ -s \"$4\" ]; then\n\
   \  mkdir -p \"$(dirname \"$5\")\" \"$(dirname \"$6\")\"\n\
   \  printf '{\"circuit\":\"commit\",\"proof\":\"fake-proof\",\"returnValue\":{\"value\":{\"bytesHex\":\"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f\"}}}\\n' > \"$5\"\n\
   \  printf '[]\\n' > \"$6\"\n\
   \  printf 'proved %s verification-output-not-object %s\\n' \"$5\" \"$6\"\n\
   \  exit 0\n\
   fi\n\
   printf 'proof runner replay should not run\\n' >&2\n\
   exit 41\n"

let verification_success_conflict_proof_runner_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-runner 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"prove-and-verify\" ] && [ -s \"$2\" ] && [ -s \"$3\" ] && [ -s \"$4\" ]; then\n\
   \  mkdir -p \"$(dirname \"$5\")\" \"$(dirname \"$6\")\"\n\
   \  printf '{\"circuit\":\"commit\",\"proof\":\"fake-proof\",\"returnValue\":{\"value\":{\"bytesHex\":\"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f\"}}}\\n' > \"$5\"\n\
   \  printf '{\"circuit\":\"commit\",\"verified\":true,\"success\":false}\\n' > \"$6\"\n\
   \  printf 'proved %s verifier-success-conflict %s\\n' \"$5\" \"$6\"\n\
   \  exit 0\n\
   fi\n\
   printf 'proof runner replay should not run\\n' >&2\n\
   exit 41\n"

let verification_success_not_boolean_proof_runner_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-runner 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"prove-and-verify\" ] && [ -s \"$2\" ] && [ -s \"$3\" ] && [ -s \"$4\" ]; then\n\
   \  mkdir -p \"$(dirname \"$5\")\" \"$(dirname \"$6\")\"\n\
   \  printf '{\"circuit\":\"commit\",\"proof\":\"fake-proof\",\"returnValue\":{\"value\":{\"bytesHex\":\"000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f\"}}}\\n' > \"$5\"\n\
   \  printf '{\"circuit\":\"commit\",\"verified\":\"true\",\"success\":true}\\n' > \"$6\"\n\
   \  printf 'proved %s verifier-success-not-boolean %s\\n' \"$5\" \"$6\"\n\
   \  exit 0\n\
   fi\n\
   printf 'proof runner replay should not run\\n' >&2\n\
   exit 41\n"

let validation_failure_runner_script =
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-runner 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"prove-and-verify\" ]; then\n\
   \  printf 'validation failure scenario must not run proofs\\n' >&2\n\
   \  exit 77\n\
   fi\n\
   exit 41\n"

let base_secret_hex =
  "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"

let repeated_hex byte count =
  String.concat "" (List.init count (fun _ -> byte))

let bulletin_message_hex = repeated_hex "41" 64

let bulletin_author_hex =
  "f00102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"

let bulletin_zero_message_hex = repeated_hex "00" 64

let bulletin_zero_author_hex = repeated_hex "00" 32

let overwide_public_input_code =
  "official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:"
  ^ "entryArguments:passing_secret"

let invalid_json_replay_input = "{\n"

let top_level_array_replay_input = "[]\n"

let missing_entry_arguments_replay_input =
  "{\n\
  \  \"format\": \"cabol-midnight-replay-input\",\n\
  \  \"version\": 1,\n\
  \  \"target\": \"MIDNIGHT-ZKIR-V1\",\n\
  \  \"contract\": \"PURE-HASH-COMMITMENT\",\n\
  \  \"backendMode\": \"official-direct-zkir\",\n\
  \  \"circuit\": \"commit\",\n\
  \  \"ledgerSnapshots\": [],\n\
  \  \"witnessReturns\": []\n\
  }\n"

let replay_value_bytes_hex bytes_hex =
  `Assoc [ ("bytesHex", `String bytes_hex) ]

let replay_value_integer integer =
  `Assoc [ ("integer", `String integer) ]

let replay_value_boolean value =
  `Assoc [ ("boolean", `Bool value) ]

let scenario_name = function
  | Static_readiness -> "static-readiness"
  | Successful_replay -> "successful-replay"
  | Verified_success -> "verified-success"
  | Verified_disclosed_write_success -> "verified-disclosed-write-success"
  | Verified_disclosed_bytes_success -> "verified-disclosed-bytes-success"
  | Verified_disclosed_field_success -> "verified-disclosed-field-success"
  | Verified_branch_field_ledger_write_success ->
      "verified-branch-field-ledger-write-success"
  | Verified_branch_boolean_ledger_write_success ->
      "verified-branch-boolean-ledger-write-success"
  | Verified_branch_bytes_ledger_write_success ->
      "verified-branch-bytes-ledger-write-success"
  | Verified_witness_hash_disclose_success ->
      "verified-witness-hash-disclose-success"
  | Witness_hash_short_return -> "witness-hash-short-return"
  | Verified_byte_constant_success -> "verified-byte-constant-success"
  | Verified_string_fixed_byte_concat_success ->
      "verified-string-fixed-byte-concat-success"
  | Verified_constant_bytes_concat_success ->
      "verified-constant-bytes-concat-success"
  | Verified_runtime_string_delimiter_success ->
      "verified-runtime-string-delimiter-success"
  | Verified_runtime_unstring_delimiter_success ->
      "verified-runtime-unstring-delimiter-success"
  | Verified_runtime_string_pointer_success ->
      "verified-runtime-string-pointer-success"
  | Verified_runtime_unstring_pointer_success ->
      "verified-runtime-unstring-pointer-success"
  | Verified_fixed_byte_length_success ->
      "verified-fixed-byte-length-success"
  | Verified_vector_length_success -> "verified-vector-length-success"
  | Verified_vector_index_success -> "verified-vector-index-success"
  | Verified_fixed_byte_slice_success -> "verified-fixed-byte-slice-success"
  | Verified_fixed_byte_index_success -> "verified-fixed-byte-index-success"
  | Verified_inspect_replacing_success ->
      "verified-inspect-replacing-success"
  | Verified_inspect_replacing_first_success ->
      "verified-inspect-replacing-first-success"
  | Verified_inspect_replacing_leading_success ->
      "verified-inspect-replacing-leading-success"
  | Verified_inspect_tallying_success ->
      "verified-inspect-tallying-success"
  | Verified_boolean_value_constant_success ->
      "verified-boolean-value-constant-success"
  | Verified_field_constant_success -> "verified-field-constant-success"
  | Verified_uint64_constant_arithmetic_success ->
      "verified-uint64-constant-arithmetic-success"
  | Verified_uint64_guarded_increment_success ->
      "verified-uint64-guarded-increment-success"
  | Verified_uint64_guarded_decrement_success ->
      "verified-uint64-guarded-decrement-success"
  | Verified_uint64_guarded_add_delta_success ->
      "verified-uint64-guarded-add-delta-success"
  | Verified_uint64_guarded_reversed_add_delta_success ->
      "verified-uint64-guarded-reversed-add-delta-success"
  | Verified_uint64_guarded_subtract_delta_success ->
      "verified-uint64-guarded-subtract-delta-success"
  | Verified_unit_exit_success -> "verified-unit-exit-success"
  | Verified_unit_goback_success -> "verified-unit-goback-success"
  | Verified_byte_identity_success -> "verified-byte-identity-success"
  | Verified_byte5_identity_success -> "verified-byte5-identity-success"
  | Verified_uint64_identity_success -> "verified-uint64-identity-success"
  | Verified_map_insert_success -> "verified-map-insert-success"
  | Verified_boolean_binary_success -> "verified-boolean-binary-success"
  | Verified_field_equality_success -> "verified-field-equality-success"
  | Byte_identity_short_input -> "byte-identity-short-input"
  | Uint64_identity_negative -> "uint64-identity-negative"
  | Uint64_identity_overflow -> "uint64-identity-overflow"
  | Verified_ledger_success -> "verified-ledger-success"
  | Verified_ledger_bytes_success -> "verified-ledger-bytes-success"
  | Verified_ledger_group_leaf_success ->
      "verified-ledger-group-leaf-success"
  | Verified_field_identity_success -> "verified-field-identity-success"
  | Verified_boolean_identity_success -> "verified-boolean-identity-success"
  | Verified_boolean_identity_false_success ->
      "verified-boolean-identity-false-success"
  | Ledger_snapshot_overflow -> "ledger-snapshot-overflow"
  | Ledger_bytes_short_snapshot -> "ledger-bytes-short-snapshot"
  | Field_identity_over_modulus -> "field-identity-over-modulus"
  | Field_identity_wrong_domain -> "field-identity-wrong-domain"
  | Boolean_identity_wrong_domain -> "boolean-identity-wrong-domain"
  | Overwide_public_input -> "overwide-public-input"
  | Replay_invalid_json -> "replay-invalid-json"
  | Replay_top_level_array -> "replay-top-level-array"
  | Replay_missing_entry_arguments_section ->
      "replay-missing-entry-arguments-section"
  | Proof_output_circuit_mismatch -> "proof-output-circuit-mismatch"
  | Proof_output_not_object -> "proof-output-not-object"
  | Verification_circuit_mismatch -> "verification-circuit-mismatch"
  | Verification_output_not_object -> "verification-output-not-object"
  | Verification_success_conflict -> "verification-success-conflict"
  | Verification_success_not_boolean -> "verification-success-not-boolean"
  | Verifier_reject -> "verifier-reject"
  | Contract_reject -> "contract-reject"
  | Verified_incomplete_replay_coverage -> "verified-incomplete-replay-coverage"
  | Verified_bulletin_bundle_success -> "verified-bulletin-bundle-success"

let scenario_trusted_success = function
  | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Verified_incomplete_replay_coverage
  | Verified_bulletin_bundle_success ->
      true
  | Static_readiness | Successful_replay | Ledger_snapshot_overflow
  | Ledger_bytes_short_snapshot | Field_identity_over_modulus
  | Field_identity_wrong_domain | Boolean_identity_wrong_domain
  | Witness_hash_short_return
  | Byte_identity_short_input | Uint64_identity_negative
  | Uint64_identity_overflow
  | Overwide_public_input | Replay_invalid_json
  | Replay_top_level_array
  | Replay_missing_entry_arguments_section
  | Proof_output_circuit_mismatch | Proof_output_not_object
  | Verification_circuit_mismatch | Verification_output_not_object
  | Verification_success_conflict | Verification_success_not_boolean
  | Verifier_reject | Contract_reject ->
      false

let scenario_gate_status = function
  | Successful_replay -> "blocked-unverified-proof-runner-contract"
  | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Verified_bulletin_bundle_success ->
      "proof-runner-success-trusted"
  | Verified_incomplete_replay_coverage ->
      "blocked-incomplete-proof-circuit-replay-coverage"
  | Static_readiness | Ledger_snapshot_overflow | Ledger_bytes_short_snapshot
  | Field_identity_over_modulus | Field_identity_wrong_domain
  | Witness_hash_short_return
  | Boolean_identity_wrong_domain | Byte_identity_short_input
  | Uint64_identity_negative | Uint64_identity_overflow
  | Overwide_public_input | Replay_invalid_json
  | Replay_top_level_array
  | Replay_missing_entry_arguments_section | Proof_output_circuit_mismatch
  | Proof_output_not_object | Verification_circuit_mismatch
  | Verification_output_not_object | Verification_success_conflict
  | Verification_success_not_boolean | Verifier_reject | Contract_reject ->
      "proof-runner-not-successful"

let scenario_promotion_status = function
  | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Verified_bulletin_bundle_success ->
      "promoted-official-direct-zkir"
  | Verified_incomplete_replay_coverage ->
      "blocked-incomplete-proof-circuit-replay-coverage"
  | scenario -> scenario_gate_status scenario

let scenario_official_success = function
  | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Verified_bulletin_bundle_success ->
      true
  | Static_readiness | Successful_replay | Ledger_snapshot_overflow
  | Ledger_bytes_short_snapshot | Field_identity_over_modulus
  | Field_identity_wrong_domain | Boolean_identity_wrong_domain
  | Witness_hash_short_return
  | Byte_identity_short_input | Uint64_identity_negative
  | Uint64_identity_overflow
  | Overwide_public_input | Replay_invalid_json
  | Replay_top_level_array
  | Replay_missing_entry_arguments_section
  | Proof_output_circuit_mismatch | Proof_output_not_object
  | Verification_circuit_mismatch | Verification_output_not_object
  | Verification_success_conflict | Verification_success_not_boolean
  | Verifier_reject | Contract_reject | Verified_incomplete_replay_coverage ->
      false

let scenario_proof_runner_succeeded = function
  | Successful_replay | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Verified_incomplete_replay_coverage
  | Verified_bulletin_bundle_success ->
      true
  | Static_readiness | Ledger_snapshot_overflow | Ledger_bytes_short_snapshot
  | Field_identity_over_modulus | Field_identity_wrong_domain
  | Witness_hash_short_return
  | Boolean_identity_wrong_domain | Byte_identity_short_input
  | Uint64_identity_negative | Uint64_identity_overflow
  | Overwide_public_input | Replay_invalid_json
  | Replay_top_level_array
  | Replay_missing_entry_arguments_section | Proof_output_circuit_mismatch
  | Proof_output_not_object | Verification_circuit_mismatch
  | Verification_output_not_object | Verification_success_conflict
  | Verification_success_not_boolean | Verifier_reject | Contract_reject ->
      false

let scenario_verifier_status = function
  | Verification_circuit_mismatch | Verification_success_conflict
  | Verification_success_not_boolean | Verification_output_not_object ->
      "schema-invalid"
  | Contract_reject -> "contract-rejected"
  | Verifier_reject -> "rejected"
  | _ -> "accepted"

let scenario_verifier_success = function
  | Verification_success_conflict | Verification_success_not_boolean
  | Verification_output_not_object ->
      None
  | Verifier_reject | Contract_reject -> Some false
  | _ -> Some true

let scenario_verifier_success_field = function
  | Verification_success_conflict | Verification_success_not_boolean
  | Verification_output_not_object ->
      None
  | _ -> Some "verified"

let scenario_verifier_circuit_matches = function
  | Verification_circuit_mismatch -> Some false
  | Verification_output_not_object -> None
  | _ -> Some true

let scenario_trusted_proof_artifact_count = function
  | Verified_incomplete_replay_coverage | Verified_bulletin_bundle_success -> 6
  | _ -> 3

let scenario_replay_input_validation_status = function
  | Verified_bulletin_bundle_success -> Some "replay-bundle-inputs-valid"
  | Successful_replay | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Proof_output_circuit_mismatch
  | Proof_output_not_object
  | Verification_circuit_mismatch | Verification_output_not_object
  | Verification_success_conflict | Verification_success_not_boolean
  | Verifier_reject | Contract_reject | Verified_incomplete_replay_coverage ->
      Some "replay-input-valid"
  | Replay_invalid_json -> Some "invalid-json"
  | Ledger_snapshot_overflow | Ledger_bytes_short_snapshot ->
      Some "replay-input-validation-failed"
  | Field_identity_over_modulus | Field_identity_wrong_domain
  | Witness_hash_short_return
  | Boolean_identity_wrong_domain | Byte_identity_short_input
  | Uint64_identity_negative | Uint64_identity_overflow
  | Overwide_public_input | Replay_top_level_array
  | Replay_missing_entry_arguments_section ->
      Some "replay-input-validation-failed"
  | Static_readiness ->
      None

let scenario_replay_input_top_level_shape_status = function
  | Static_readiness -> None
  | Replay_invalid_json -> Some "replay-top-level-unparseable"
  | Replay_top_level_array -> Some "replay-top-level-not-object"
  | Successful_replay | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Ledger_snapshot_overflow
  | Ledger_bytes_short_snapshot
  | Field_identity_over_modulus | Field_identity_wrong_domain
  | Witness_hash_short_return
  | Boolean_identity_wrong_domain | Byte_identity_short_input
  | Uint64_identity_negative | Uint64_identity_overflow
  | Overwide_public_input
  | Replay_missing_entry_arguments_section
  | Proof_output_circuit_mismatch | Proof_output_not_object
  | Verification_circuit_mismatch | Verification_output_not_object
  | Verification_success_conflict | Verification_success_not_boolean
  | Verifier_reject | Contract_reject | Verified_incomplete_replay_coverage ->
      Some "replay-top-level-valid"
  | Verified_bulletin_bundle_success ->
      None

let scenario_replay_input_section_shape_status = function
  | Successful_replay | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Ledger_snapshot_overflow
  | Ledger_bytes_short_snapshot
  | Field_identity_over_modulus | Field_identity_wrong_domain
  | Boolean_identity_wrong_domain | Witness_hash_short_return
  | Byte_identity_short_input
  | Uint64_identity_negative | Uint64_identity_overflow
  | Overwide_public_input
  | Proof_output_circuit_mismatch
  | Proof_output_not_object | Verification_circuit_mismatch
  | Verification_output_not_object | Verification_success_conflict
  | Verification_success_not_boolean | Verifier_reject | Contract_reject
  | Verified_incomplete_replay_coverage ->
      Some "replay-sections-valid"
  | Verified_bulletin_bundle_success ->
      None
  | Replay_missing_entry_arguments_section ->
      Some "replay-section-shape-invalid"
  | Static_readiness | Replay_invalid_json | Replay_top_level_array -> None

let scenario_contract = function
  | Verified_byte_constant_success -> "PURE-BYTE-CONSTANT-OFFICIAL"
  | Verified_string_fixed_byte_concat_success ->
      "STRING-FIXED-BYTE-CONCAT-OFFICIAL"
  | Verified_constant_bytes_concat_success ->
      "PURE-CONSTANT-CONCAT-OFFICIAL"
  | Verified_runtime_string_delimiter_success ->
      "RUNTIME-STRING-DIRECT-HANDOFF"
  | Verified_runtime_unstring_delimiter_success ->
      "UNSTRING-DIRECT-HANDOFF"
  | Verified_runtime_string_pointer_success ->
      "STRING-POINTER-DIRECT-HANDOFF"
  | Verified_runtime_unstring_pointer_success ->
      "UNSTRING-POINTER-DIRECT-HANDOFF"
  | Verified_fixed_byte_length_success -> "PURE-OCTET-LENGTH-OFFICIAL"
  | Verified_vector_length_success -> vector_length_contract_name
  | Verified_vector_index_success -> vector_index_contract_name
  | Verified_fixed_byte_slice_success -> "PURE-SLICE-OFFICIAL"
  | Verified_fixed_byte_index_success -> "PURE-FIXED-BYTE-INDEX-OFFICIAL"
  | Verified_inspect_replacing_success -> "INSPECT-REPLACING-DIRECT-HANDOFF"
  | Verified_inspect_replacing_first_success ->
      "INSPECT-REPLACING-FIRST-DIRECT-HANDOFF"
  | Verified_inspect_replacing_leading_success ->
      "INSPECT-REPLACING-LEADING-DIRECT-HANDOFF"
  | Verified_inspect_tallying_success -> "INSPECT-TALLYING-DIRECT-HANDOFF"
  | Verified_boolean_value_constant_success ->
      "PURE-BOOLEAN-VALUE-CONSTANT-OFFICIAL"
  | Verified_field_constant_success ->
      field_constant_contract_name
  | Verified_uint64_constant_arithmetic_success ->
      "PURE-CONSTANT-ARITHMETIC-OFFICIAL"
  | Verified_uint64_guarded_increment_success ->
      "PURE-GUARDED-UINT-INCREMENT-OFFICIAL"
  | Verified_uint64_guarded_decrement_success ->
      "PURE-GUARDED-UINT-DECREMENT-OFFICIAL"
  | Verified_uint64_guarded_add_delta_success ->
      "PURE-GUARDED-UINT-ADD-DELTA-OFFICIAL"
  | Verified_uint64_guarded_reversed_add_delta_success ->
      "PURE-GUARDED-UINT-REVERSED-ADD-DELTA-OFFICIAL"
  | Verified_uint64_guarded_subtract_delta_success ->
      "PURE-GUARDED-UINT-SUBTRACT-DELTA-OFFICIAL"
  | Verified_unit_exit_success -> "PURE-UNIT-EXIT-OFFICIAL"
  | Verified_unit_goback_success -> "PURE-UNIT-GOBACK-OFFICIAL"
  | Verified_byte_identity_success | Byte_identity_short_input ->
      byte_identity_contract_name
  | Verified_byte5_identity_success ->
      byte5_identity_contract_name
  | Verified_uint64_identity_success | Uint64_identity_negative
  | Uint64_identity_overflow ->
      uint64_identity_contract_name
  | Verified_disclosed_write_success -> "DISCLOSED-LEDGER-WRITE-OFFICIAL"
  | Verified_disclosed_bytes_success -> "DISCLOSED-LEDGER-BYTES-OFFICIAL"
  | Verified_disclosed_field_success -> "DISCLOSED-LEDGER-FIELD-OFFICIAL"
  | Verified_branch_field_ledger_write_success ->
      "BRANCH-SAME-TARGET-LEDGER-FIELD-OFFICIAL"
  | Verified_branch_boolean_ledger_write_success ->
      "BRANCH-SAME-TARGET-LEDGER-BOOLEAN-OFFICIAL"
  | Verified_branch_bytes_ledger_write_success ->
      "BRANCH-SAME-TARGET-LEDGER-BYTES-OFFICIAL"
  | Verified_witness_hash_disclose_success | Witness_hash_short_return ->
      "WITNESS-HASH-DISCLOSE-OFFICIAL"
  | Verified_ledger_success | Ledger_snapshot_overflow ->
      "READ-ONLY-LEDGER-DIRECT"
  | Verified_ledger_bytes_success | Ledger_bytes_short_snapshot ->
      "READ-ONLY-LEDGER-BYTES"
  | Verified_ledger_group_leaf_success ->
      ledger_group_leaf_contract_name
  | Verified_field_identity_success | Field_identity_over_modulus
  | Field_identity_wrong_domain ->
      field_identity_contract_name
  | Verified_boolean_identity_success | Verified_boolean_identity_false_success
  | Boolean_identity_wrong_domain ->
      boolean_identity_contract_name
  | Verified_boolean_binary_success ->
      "PURE-BOOLEAN-BINARY-OFFICIAL"
  | Verified_field_equality_success ->
      field_equality_contract_name
  | Verified_map_insert_success ->
      generated_map_insert_case.contract_id
  | Verified_incomplete_replay_coverage | Verified_bulletin_bundle_success ->
      "PRIVACY-BULLETIN-BOARD"
  | Static_readiness | Successful_replay | Verified_success
  | Overwide_public_input | Replay_invalid_json | Replay_top_level_array
  | Replay_missing_entry_arguments_section | Proof_output_circuit_mismatch
  | Proof_output_not_object | Verification_circuit_mismatch
  | Verification_output_not_object | Verification_success_conflict
  | Verification_success_not_boolean | Verifier_reject | Contract_reject ->
      "PURE-HASH-COMMITMENT"

let model_program_for_replay_scenario = function
  | Successful_replay | Verified_success | Overwide_public_input
  | Proof_output_circuit_mismatch | Proof_output_not_object
  | Verification_circuit_mismatch | Verification_output_not_object
  | Verification_success_conflict | Verification_success_not_boolean
  | Verifier_reject | Contract_reject ->
      Some (Generated_model.midnight_pure_hash_program ())
  | Verified_ledger_success | Ledger_snapshot_overflow ->
      Some (Generated_model.midnight_read_only_ledger_program ())
  | Verified_ledger_bytes_success | Ledger_bytes_short_snapshot ->
      Some (Generated_model.midnight_read_only_ledger_bytes_program ())
  | Verified_ledger_group_leaf_success ->
      Some (Generated_model.midnight_read_only_ledger_group_leaf_program ())
  | Verified_byte_identity_success | Byte_identity_short_input ->
      Some (Generated_model.midnight_byte_identity_program ())
  | Verified_byte5_identity_success ->
      Some (Generated_model.midnight_byte5_identity_program ())
  | Verified_uint64_identity_success | Uint64_identity_negative
  | Uint64_identity_overflow ->
      Some (Generated_model.midnight_uint64_identity_program ())
  | Verified_runtime_string_delimiter_success ->
      Some (Generated_model.midnight_runtime_string_delimiter_program ())
  | Verified_runtime_unstring_delimiter_success ->
      Some (Generated_model.midnight_runtime_unstring_delimiter_program ())
  | Verified_runtime_string_pointer_success ->
      Some (Generated_model.midnight_runtime_string_pointer_program ())
  | Verified_runtime_unstring_pointer_success ->
      Some (Generated_model.midnight_runtime_unstring_pointer_program ())
  | Verified_string_fixed_byte_concat_success ->
      Some (Generated_model.midnight_string_fixed_byte_concat_program ())
  | Verified_constant_bytes_concat_success ->
      Some (Generated_model.midnight_constant_bytes_concat_program ())
  | Verified_fixed_byte_length_success ->
      Some (Generated_model.midnight_fixed_byte_length_program ())
  | Verified_vector_length_success ->
      Some (Generated_model.midnight_vector_length_program ())
  | Verified_vector_index_success ->
      Some (Generated_model.midnight_vector_index_program ())
  | Verified_fixed_byte_slice_success ->
      Some (Generated_model.midnight_fixed_byte_slice_program ())
  | Verified_fixed_byte_index_success ->
      Some (Generated_model.midnight_fixed_byte_index_program ())
  | Verified_inspect_replacing_success ->
      Some (Generated_model.midnight_inspect_replacing_program ())
  | Verified_inspect_replacing_first_success ->
      Some (Generated_model.midnight_inspect_replacing_first_program ())
  | Verified_inspect_replacing_leading_success ->
      Some (Generated_model.midnight_inspect_replacing_leading_program ())
  | Verified_inspect_tallying_success ->
      Some (Generated_model.midnight_inspect_tallying_program ())
  | Verified_field_identity_success | Field_identity_over_modulus
  | Field_identity_wrong_domain ->
      Some (Generated_model.midnight_field_identity_program ())
  | Verified_boolean_identity_success | Verified_boolean_identity_false_success
  | Boolean_identity_wrong_domain ->
      Some (Generated_model.midnight_boolean_identity_program ())
  | Verified_boolean_binary_success ->
      Some (Generated_model.midnight_boolean_binary_program ())
  | Verified_field_equality_success ->
      Some (Generated_model.midnight_field_equality_program ())
  | Verified_witness_hash_disclose_success | Witness_hash_short_return ->
      Some (Generated_model.midnight_witness_hash_disclosure_program ())
  | Verified_disclosed_write_success ->
      Some (Generated_model.midnight_disclosed_ledger_write_program ())
  | Verified_disclosed_bytes_success ->
      Some (Generated_model.midnight_disclosed_ledger_bytes_program ())
  | Verified_disclosed_field_success ->
      Some (Generated_model.midnight_disclosed_ledger_field_program ())
  | Verified_branch_field_ledger_write_success ->
      Some (Generated_model.midnight_branch_same_target_ledger_field_program ())
  | Verified_branch_boolean_ledger_write_success ->
      Some
        (Generated_model.midnight_branch_same_target_ledger_boolean_program ())
  | Verified_branch_bytes_ledger_write_success ->
      Some (Generated_model.midnight_branch_same_target_ledger_bytes_program ())
  | Verified_byte_constant_success ->
      Some (Generated_model.midnight_fixed_byte_constant_program ())
  | Verified_boolean_value_constant_success ->
      Some (Generated_model.midnight_boolean_value_constant_program ())
  | Verified_field_constant_success ->
      Some (Generated_model.midnight_field_constant_program ())
  | Verified_uint64_constant_arithmetic_success ->
      Some (Generated_model.midnight_uint64_constant_arithmetic_program ())
  | Verified_uint64_guarded_increment_success ->
      Some (Generated_model.midnight_uint64_guarded_increment_program ())
  | Verified_uint64_guarded_decrement_success ->
      Some (Generated_model.midnight_uint64_guarded_decrement_program ())
  | Verified_uint64_guarded_add_delta_success ->
      Some (Generated_model.midnight_uint64_guarded_add_delta_program ())
  | Verified_uint64_guarded_reversed_add_delta_success ->
      Some
        (Generated_model.midnight_uint64_guarded_reversed_add_delta_program ())
  | Verified_uint64_guarded_subtract_delta_success ->
      Some (Generated_model.midnight_uint64_guarded_subtract_delta_program ())
  | Verified_unit_exit_success ->
      Some (Generated_model.midnight_unit_exit_program ())
  | Verified_unit_goback_success ->
      Some (Generated_model.midnight_unit_goback_program ())
  | Static_readiness
  | Replay_invalid_json | Replay_top_level_array
  | Replay_missing_entry_arguments_section
  | Verified_map_insert_success
  | Verified_incomplete_replay_coverage | Verified_bulletin_bundle_success ->
      None

let find_model_replay_scenario harness_scenario
    (program : Generated_model.program) =
  let expected_name =
    match harness_scenario with
    | Proof_output_circuit_mismatch | Proof_output_not_object
    | Verification_circuit_mismatch | Verification_output_not_object
    | Verification_success_conflict | Verification_success_not_boolean
    | Verifier_reject | Contract_reject ->
        "verified-success"
    | _ -> scenario_name harness_scenario
  in
  match
    program.scenarios
    |> List.filter (fun scenario ->
           String.equal scenario.Generated_model.scenario_name expected_name)
  with
  | [ scenario ] -> scenario
  | [] ->
      failwith
        (Printf.sprintf
           "replay payload scenario %s is not owned by generated model program %s"
           expected_name program.contract_name)
  | _ :: _ :: _ ->
      failwith
        (Printf.sprintf
           "replay payload scenario %s is ambiguous in generated model program %s"
           expected_name program.contract_name)

let model_scenario_for_replay scenario =
  match scenario with
  | Verified_map_insert_success ->
      Some (Generated_model.generated_map_insert_replay_scenario ())
  | _ ->
      model_program_for_replay_scenario scenario
      |> Option.map (find_model_replay_scenario scenario)

let scenario_expectation = function
  | Static_readiness ->
      ( "proof-runner-contract-ready-runtime-inputs-required",
        "input-adapter",
        "official-proof-runner-replay-inputs-not-supplied",
        "blocked-before-runner-invocation",
        false )
  | Successful_replay ->
      ( "proof-runner-prove-and-verify-succeeded-untrusted",
        "verification",
        "proof-runner-prove-and-verify-succeeded-untrusted",
        "success-untrusted",
        true )
  | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Verified_bulletin_bundle_success ->
      ( "proof-runner-prove-and-verify-succeeded-verified",
        "verification",
        "proof-runner-prove-and-verify-succeeded-verified",
        "success-verified",
        true )
  | Ledger_snapshot_overflow ->
      ( "proof-runner-replay-input-validation-failed",
        "input-adapter",
        "official-proof-runner-replay-integer-out-of-range:input-adapter:ledgerSnapshots:current_value",
        "blocked-before-runner-invocation",
        false )
  | Ledger_bytes_short_snapshot ->
      ( "proof-runner-replay-input-validation-failed",
        "input-adapter",
        "official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:ledgerSnapshots:ledger_key",
        "blocked-before-runner-invocation",
        false )
  | Field_identity_over_modulus ->
      ( "proof-runner-replay-input-validation-failed",
        "input-adapter",
        "official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:source_field",
        "blocked-before-runner-invocation",
        false )
  | Field_identity_wrong_domain ->
      ( "proof-runner-replay-input-validation-failed",
        "input-adapter",
        "official-proof-runner-replay-missing-integer:input-adapter:entryArguments:source_field",
        "blocked-before-runner-invocation",
        false )
  | Boolean_identity_wrong_domain ->
      ( "proof-runner-replay-input-validation-failed",
        "input-adapter",
        "official-proof-runner-replay-missing-boolean:input-adapter:entryArguments:flag",
        "blocked-before-runner-invocation",
        false )
  | Witness_hash_short_return ->
      ( "proof-runner-replay-input-validation-failed",
        "proof-setup",
        "official-proof-runner-replay-bytes-wrong-exact-width:proof-setup:witnessReturns:get_local_witness",
        "blocked-before-runner-invocation",
        false )
  | Byte_identity_short_input ->
      ( "proof-runner-replay-input-validation-failed",
        "input-adapter",
        "official-proof-runner-replay-bytes-wrong-exact-width:input-adapter:entryArguments:source_value",
        "blocked-before-runner-invocation",
        false )
  | Uint64_identity_negative | Uint64_identity_overflow ->
      ( "proof-runner-replay-input-validation-failed",
        "input-adapter",
        "official-proof-runner-replay-integer-out-of-range:input-adapter:entryArguments:source_value",
        "blocked-before-runner-invocation",
        false )
  | Overwide_public_input ->
      ( "proof-runner-replay-input-validation-failed",
        "input-adapter",
        overwide_public_input_code,
        "blocked-before-runner-invocation",
        false )
  | Replay_invalid_json ->
      ( "proof-runner-replay-input-validation-failed",
        "input-adapter",
        "official-proof-runner-replay-input-invalid-json",
        "blocked-before-runner-invocation",
        false )
  | Replay_top_level_array ->
      ( "proof-runner-replay-input-validation-failed",
        "input-adapter",
        "official-proof-runner-replay-top-level-not-object",
        "blocked-before-runner-invocation",
        false )
  | Replay_missing_entry_arguments_section ->
      ( "proof-runner-replay-input-validation-failed",
        "input-adapter",
        "official-proof-runner-replay-section-missing:input-adapter:entryArguments",
        "blocked-before-runner-invocation",
        false )
  | Proof_output_circuit_mismatch ->
      ( "proof-runner-output-validation-failed",
        "proof-output",
        "official-proof-runner-output-circuit-mismatch:proof-output:circuit",
        "runner-failed",
        true )
  | Proof_output_not_object ->
      ( "proof-runner-output-validation-failed",
        "proof-output",
        "official-proof-runner-proof-output-not-object:proof-output:proofOutput",
        "runner-failed",
        true )
  | Verification_circuit_mismatch ->
      ( "proof-runner-output-validation-failed",
        "verification",
        "official-proof-runner-verification-circuit-mismatch",
        "runner-failed",
        true )
  | Verification_output_not_object ->
      ( "proof-runner-output-validation-failed",
        "verification",
        "official-proof-runner-verification-output-not-object",
        "runner-failed",
        true )
  | Verification_success_conflict ->
      ( "proof-runner-output-validation-failed",
        "verification",
        "official-proof-runner-verification-success-flag-conflict",
        "runner-failed",
        true )
  | Verification_success_not_boolean ->
      ( "proof-runner-output-validation-failed",
        "verification",
        "official-proof-runner-verification-success-flag-not-boolean",
        "runner-failed",
        true )
  | Verifier_reject ->
      ( "proof-runner-verifier-rejected",
        "verifier-reject",
        "official-proof-runner-verifier-rejected",
        "runner-failed",
        true )
  | Contract_reject ->
      ( "proof-runner-contract-rejected",
        "contract-reject",
        "MIDNIGHT-CONTRACT-REJECT",
        "runner-failed",
        true )
  | Verified_incomplete_replay_coverage ->
      (* Successful runner paths keep machineStatus.code equal to status; the
         replay-coverage blocker is asserted on the runner failure fields. *)
      ( "proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage",
        "replay-coverage",
        "proof-runner-prove-and-verify-succeeded-incomplete-replay-coverage",
        "success-trusted-incomplete-replay-coverage",
        true )

let scenario_missing_digest_fields = function
  | Static_readiness ->
      [ "replayInputDigest"; "proofOutputDigest"; "verificationOutputDigest" ]
  | Ledger_snapshot_overflow | Ledger_bytes_short_snapshot
  | Field_identity_over_modulus | Field_identity_wrong_domain
  | Boolean_identity_wrong_domain | Witness_hash_short_return
  | Byte_identity_short_input
  | Uint64_identity_negative | Uint64_identity_overflow
  | Overwide_public_input | Replay_invalid_json
  | Replay_top_level_array
  | Replay_missing_entry_arguments_section ->
      [ "proofOutputDigest"; "verificationOutputDigest" ]
  | Successful_replay | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Proof_output_circuit_mismatch
  | Proof_output_not_object
  | Verification_circuit_mismatch | Verification_output_not_object
  | Verification_success_conflict | Verification_success_not_boolean
  | Verifier_reject | Contract_reject | Verified_incomplete_replay_coverage
  | Verified_bulletin_bundle_success ->
      []

type expected_machine_diagnostic = {
  expected_diagnostic_phase : string;
  expected_diagnostic_code : string;
  expected_diagnostic_section : string option;
  expected_diagnostic_name : string option;
}

let machine_diagnostic ?section ?name phase code =
  {
    expected_diagnostic_phase = phase;
    expected_diagnostic_code = code;
    expected_diagnostic_section = section;
    expected_diagnostic_name = name;
  }

let stable_failure_code failure =
  match String.split_on_char ':' failure with
  | code :: _ when String.trim code <> "" -> code
  | _ -> failure

let scenario_expected_machine_diagnostics scenario =
  let _status, phase, code, _outcome, _proof_outputs_expected =
    scenario_expectation scenario
  in
  let default ?section ?name () =
    [ machine_diagnostic ?section ?name phase (stable_failure_code code) ]
  in
  match scenario with
  | Successful_replay ->
      [
        machine_diagnostic "verification"
          "official-success-disabled-unverified-proof-runner-contract";
        machine_diagnostic "verification"
          "official-proof-runner-contract-pin-not-provided";
      ]
  | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Verified_bulletin_bundle_success ->
      []
  | Static_readiness | Replay_invalid_json | Replay_top_level_array
  | Verification_circuit_mismatch | Verification_output_not_object
  | Verification_success_conflict | Verification_success_not_boolean
  | Verifier_reject ->
      default ()
  | Verified_incomplete_replay_coverage ->
      [
        machine_diagnostic "replay-coverage"
          "official-proof-runner-replay-incomplete-proof-circuit-coverage";
      ]
  | Ledger_snapshot_overflow ->
      default ~section:"ledgerSnapshots" ~name:"current_value" ()
  | Ledger_bytes_short_snapshot ->
      default ~section:"ledgerSnapshots" ~name:"ledger_key" ()
  | Field_identity_over_modulus | Field_identity_wrong_domain ->
      default ~section:"entryArguments" ~name:"source_field" ()
  | Boolean_identity_wrong_domain ->
      default ~section:"entryArguments" ~name:"flag" ()
  | Witness_hash_short_return ->
      default ~section:"witnessReturns" ~name:"get_local_witness" ()
  | Byte_identity_short_input | Uint64_identity_negative
  | Uint64_identity_overflow ->
      default ~section:"entryArguments" ~name:"source_value" ()
  | Overwide_public_input ->
      default ~section:"entryArguments" ~name:"passing_secret" ()
  | Replay_missing_entry_arguments_section ->
      default ~section:"entryArguments" ()
  | Proof_output_circuit_mismatch -> default ~section:"circuit" ()
  | Proof_output_not_object -> default ~section:"proofOutput" ()
  | Contract_reject ->
      default ~section:"rejections" ~name:"COMMIT-REJECT-001" ()

let scenario_for_iteration seed iteration =
  match (seed + iteration) mod scenario_count with
  | 0 -> Static_readiness
  | 1 -> Successful_replay
  | 2 -> Verified_success
  | 3 -> Verified_byte_constant_success
  | 4 -> Verified_ledger_success
  | 5 -> Verified_ledger_bytes_success
  | 6 -> Verified_field_identity_success
  | 7 -> Ledger_snapshot_overflow
  | 8 -> Ledger_bytes_short_snapshot
  | 9 -> Field_identity_over_modulus
  | 10 -> Field_identity_wrong_domain
  | 11 -> Overwide_public_input
  | 12 -> Replay_invalid_json
  | 13 -> Replay_top_level_array
  | 14 -> Replay_missing_entry_arguments_section
  | 15 -> Verifier_reject
  | 16 -> Contract_reject
  | 17 -> Proof_output_circuit_mismatch
  | 18 -> Proof_output_not_object
  | 19 -> Verification_circuit_mismatch
  | 20 -> Verification_output_not_object
  | 21 -> Verification_success_conflict
  | 22 -> Verification_success_not_boolean
  | 23 -> Verified_disclosed_write_success
  | 24 -> Verified_disclosed_bytes_success
  | 25 -> Verified_disclosed_field_success
  | 26 -> Verified_branch_field_ledger_write_success
  | 27 -> Verified_witness_hash_disclose_success
  | 28 -> Witness_hash_short_return
  | 29 -> Verified_incomplete_replay_coverage
  | 30 -> Verified_boolean_identity_success
  | 31 -> Verified_boolean_identity_false_success
  | 32 -> Boolean_identity_wrong_domain
  | 33 -> Verified_boolean_value_constant_success
  | 34 -> Verified_bulletin_bundle_success
  | 35 -> Verified_ledger_group_leaf_success
  | 36 -> Verified_uint64_constant_arithmetic_success
  | 37 -> Verified_byte_identity_success
  | 38 -> Verified_byte5_identity_success
  | 39 -> Verified_uint64_identity_success
  | 40 -> Byte_identity_short_input
  | 41 -> Uint64_identity_negative
  | 42 -> Uint64_identity_overflow
  | 43 -> Verified_string_fixed_byte_concat_success
  | 44 -> Verified_constant_bytes_concat_success
  | 45 -> Verified_fixed_byte_length_success
  | 46 -> Verified_field_constant_success
  | 47 -> Verified_fixed_byte_slice_success
  | 48 -> Verified_fixed_byte_index_success
  | 49 -> Verified_inspect_replacing_success
  | 50 -> Verified_inspect_replacing_first_success
  | 51 -> Verified_inspect_replacing_leading_success
  | 52 -> Verified_inspect_tallying_success
  | 53 -> Verified_unit_exit_success
  | 54 -> Verified_unit_goback_success
  | 55 -> Verified_runtime_string_delimiter_success
  | 56 -> Verified_runtime_unstring_delimiter_success
  | 57 -> Verified_runtime_string_pointer_success
  | 58 -> Verified_runtime_unstring_pointer_success
  | 59 -> Verified_uint64_guarded_increment_success
  | 60 -> Verified_uint64_guarded_decrement_success
  | 61 -> Verified_uint64_guarded_add_delta_success
  | 62 -> Verified_uint64_guarded_reversed_add_delta_success
  | 63 -> Verified_uint64_guarded_subtract_delta_success
  | 64 -> Verified_map_insert_success
  | 65 -> Verified_branch_boolean_ledger_write_success
  | 66 -> Verified_branch_bytes_ledger_write_success
  | 67 -> Verified_boolean_binary_success
  | 68 -> Verified_field_equality_success
  | 69 -> Verified_vector_length_success
  | 70 -> Verified_vector_index_success
  | _ -> failwith "scenario_for_iteration index outside scenario_count"

let all_scenarios =
  [
    Static_readiness;
    Successful_replay;
    Verified_success;
    Verified_byte_constant_success;
    Verified_ledger_success;
    Verified_ledger_bytes_success;
    Verified_field_identity_success;
    Ledger_snapshot_overflow;
    Ledger_bytes_short_snapshot;
    Field_identity_over_modulus;
    Field_identity_wrong_domain;
    Overwide_public_input;
    Replay_invalid_json;
    Replay_top_level_array;
    Replay_missing_entry_arguments_section;
    Verifier_reject;
    Contract_reject;
    Proof_output_circuit_mismatch;
    Proof_output_not_object;
    Verification_circuit_mismatch;
    Verification_output_not_object;
    Verification_success_conflict;
    Verification_success_not_boolean;
    Verified_disclosed_write_success;
    Verified_disclosed_bytes_success;
    Verified_disclosed_field_success;
    Verified_branch_field_ledger_write_success;
    Verified_branch_boolean_ledger_write_success;
    Verified_branch_bytes_ledger_write_success;
    Verified_witness_hash_disclose_success;
    Witness_hash_short_return;
    Verified_incomplete_replay_coverage;
    Verified_boolean_identity_success;
    Verified_boolean_identity_false_success;
    Boolean_identity_wrong_domain;
    Verified_boolean_value_constant_success;
    Verified_bulletin_bundle_success;
    Verified_ledger_group_leaf_success;
    Verified_uint64_constant_arithmetic_success;
    Verified_uint64_guarded_increment_success;
    Verified_uint64_guarded_decrement_success;
    Verified_uint64_guarded_add_delta_success;
    Verified_uint64_guarded_reversed_add_delta_success;
    Verified_uint64_guarded_subtract_delta_success;
    Verified_byte_identity_success;
    Verified_byte5_identity_success;
    Verified_uint64_identity_success;
    Byte_identity_short_input;
    Uint64_identity_negative;
    Uint64_identity_overflow;
    Verified_string_fixed_byte_concat_success;
    Verified_constant_bytes_concat_success;
    Verified_runtime_string_delimiter_success;
    Verified_runtime_unstring_delimiter_success;
    Verified_runtime_string_pointer_success;
    Verified_runtime_unstring_pointer_success;
    Verified_fixed_byte_length_success;
    Verified_vector_length_success;
    Verified_vector_index_success;
    Verified_field_constant_success;
    Verified_fixed_byte_slice_success;
    Verified_fixed_byte_index_success;
    Verified_inspect_replacing_success;
    Verified_inspect_replacing_first_success;
    Verified_inspect_replacing_leading_success;
    Verified_inspect_tallying_success;
    Verified_unit_exit_success;
    Verified_unit_goback_success;
    Verified_map_insert_success;
    Verified_boolean_binary_success;
    Verified_field_equality_success;
  ]

let scenario_of_name name =
  all_scenarios
  |> List.find_opt (fun scenario -> String.equal (scenario_name scenario) name)

module Model = Generated_model

module Renderer = Generated_renderer

module Ast = Cabol_common.Ast

let assoc name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let rec json_path json = function
  | [] -> Some json
  | name :: rest -> (
      match assoc name json with
      | None -> None
      | Some child -> json_path child rest)

let json_string_path json path =
  match json_path json path with Some (`String value) -> Some value | _ -> None

let json_bool_path json path =
  match json_path json path with Some (`Bool value) -> Some value | _ -> None

let json_int_path json path =
  match json_path json path with Some (`Int value) -> Some value | _ -> None

let json_string_list_path json path =
  match json_path json path with
  | Some (`List values) ->
      let rec loop acc = function
        | [] -> Some (List.rev acc)
        | `String value :: rest -> loop (value :: acc) rest
        | _ -> None
      in
      loop [] values
  | _ -> None

let json_list_path json path =
  match json_path json path with Some (`List values) -> Some values | _ -> None

let json_is_non_null_path json path =
  match json_path json path with Some `Null | None -> false | Some _ -> true

let assert_string path expected json =
  match json_string_path json path with
  | Some actual when String.equal actual expected -> ()
  | Some actual ->
      failwith
        (Printf.sprintf "%s expected %S, got %S"
           (String.concat "." path) expected actual)
  | None ->
      failwith (Printf.sprintf "%s expected string %S" (String.concat "." path) expected)

let assert_bool path expected json =
  match json_bool_path json path with
  | Some actual when Bool.equal actual expected -> ()
  | Some actual ->
      failwith
        (Printf.sprintf "%s expected %b, got %b"
           (String.concat "." path) expected actual)
  | None ->
      failwith (Printf.sprintf "%s expected bool %b" (String.concat "." path) expected)

let assert_int path expected json =
  match json_int_path json path with
  | Some actual when actual = expected -> ()
  | Some actual ->
      failwith
        (Printf.sprintf "%s expected %d, got %d"
           (String.concat "." path) expected actual)
  | None ->
      failwith (Printf.sprintf "%s expected int %d" (String.concat "." path) expected)

let assert_string_list path expected json =
  match json_string_list_path json path with
  | Some actual when actual = expected -> ()
  | Some actual ->
      failwith
        (Printf.sprintf "%s expected [%s], got [%s]"
           (String.concat "." path)
           (String.concat ", " expected)
           (String.concat ", " actual))
  | None ->
      failwith
        (Printf.sprintf "%s expected string list [%s]"
           (String.concat "." path)
           (String.concat ", " expected))

let assert_string_list_contains path expected json =
  match json_string_list_path json path with
  | Some actual when List.mem expected actual -> ()
  | Some actual ->
      failwith
        (Printf.sprintf "%s expected to contain %S, got [%s]"
           (String.concat "." path) expected (String.concat ", " actual))
  | None ->
      failwith
        (Printf.sprintf "%s expected string list containing %S"
           (String.concat "." path) expected)

let assert_string_list_not_contains path unexpected json =
  match json_string_list_path json path with
  | Some actual when not (List.mem unexpected actual) -> ()
  | Some actual ->
      failwith
        (Printf.sprintf "%s expected not to contain %S, got [%s]"
           (String.concat "." path) unexpected (String.concat ", " actual))
  | None ->
      failwith
        (Printf.sprintf "%s expected string list not containing %S"
           (String.concat "." path) unexpected)

let assert_non_null path json =
  if not (json_is_non_null_path json path) then
    failwith (Printf.sprintf "%s expected non-null" (String.concat "." path))

let assert_null path json =
  match json_path json path with
  | Some `Null -> ()
  | Some _ ->
      failwith (Printf.sprintf "%s expected null" (String.concat "." path))
  | None ->
      failwith (Printf.sprintf "%s expected null" (String.concat "." path))

let assert_null_or_absent path json =
  match json_path json path with
  | Some `Null | None -> ()
  | Some _ ->
      failwith
        (Printf.sprintf "%s expected null or absent" (String.concat "." path))

let assert_list_length path expected json =
  match json_list_path json path with
  | Some actual when List.length actual = expected -> ()
  | Some actual ->
      failwith
        (Printf.sprintf "%s expected list length %d, got %d"
           (String.concat "." path) expected (List.length actual))
  | None ->
      failwith
        (Printf.sprintf "%s expected list length %d"
           (String.concat "." path) expected)

let assert_list_items_string path field expected json =
  match json_list_path json path with
  | Some items ->
      List.iteri
        (fun index item ->
          match json_string_path item [ field ] with
          | Some actual when String.equal actual expected -> ()
          | Some actual ->
              failwith
                (Printf.sprintf "%s[%d].%s expected %S, got %S"
                   (String.concat "." path) index field expected actual)
          | None ->
              failwith
                (Printf.sprintf "%s[%d].%s expected string %S"
                   (String.concat "." path) index field expected))
        items
  | None ->
      failwith
        (Printf.sprintf "%s expected list for item field assertion"
           (String.concat "." path))

let assert_list_items_bool path field expected json =
  match json_list_path json path with
  | Some items ->
      List.iteri
        (fun index item ->
          match json_bool_path item [ field ] with
          | Some actual when actual = expected -> ()
          | Some actual ->
              failwith
                (Printf.sprintf "%s[%d].%s expected %b, got %b"
                   (String.concat "." path) index field expected actual)
          | None ->
              failwith
                (Printf.sprintf "%s[%d].%s expected bool %b"
                   (String.concat "." path) index field expected))
        items
  | None ->
      failwith
        (Printf.sprintf "%s expected list for item field assertion"
           (String.concat "." path))

let contains_substring needle haystack =
  let needle_len = String.length needle in
  let haystack_len = String.length haystack in
  let rec loop index =
    index + needle_len <= haystack_len
    && (String.sub haystack index needle_len = needle || loop (index + 1))
  in
  needle_len > 0 && loop 0

let assert_scalar_field_boundary_metadata label json =
  let artifact_text = Yojson.Safe.pretty_to_string json in
  [
    {|"fieldPayloadKind": "scalar-field"|};
    {|"fieldPayloadShape": "decimal-integer-string"|};
    {|"fieldRangePolicy": "compact-v1-scalar-field"|};
    Printf.sprintf {|"fieldMaximumInteger": "%s"|}
      Cabol_midnight.Field_policy.maximum_value;
  ]
  |> List.iter (fun needle ->
         if not (contains_substring needle artifact_text) then
           failwith
             (Printf.sprintf "%s missing scalar Field metadata %s" label
                needle))

let expected_ledger_replay_row = function
  | Verified_ledger_success | Ledger_snapshot_overflow ->
      Some ("current_value", "uint", "Uint<64>", None, None)
  | Verified_ledger_bytes_success | Ledger_bytes_short_snapshot ->
      Some ("ledger_key", "bytes", "Bytes<32>", None, None)
  | Verified_ledger_group_leaf_success ->
      Some
        ( "account_nonce",
          "uint",
          "Uint<64>",
          Some "ACCOUNT-NONCE",
          Some [ "ACCOUNT-STATE" ] )
  | Static_readiness | Successful_replay | Verified_success
  | Verified_disclosed_write_success | Verified_disclosed_bytes_success
  | Verified_disclosed_field_success | Verified_witness_hash_disclose_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Witness_hash_short_return
  | Verified_byte_constant_success | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success
  | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Byte_identity_short_input | Uint64_identity_negative
  | Uint64_identity_overflow
  | Verified_field_identity_success | Field_identity_over_modulus
  | Field_identity_wrong_domain | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Boolean_identity_wrong_domain
  | Overwide_public_input | Replay_invalid_json | Replay_top_level_array
  | Replay_missing_entry_arguments_section | Proof_output_circuit_mismatch
  | Proof_output_not_object | Verification_circuit_mismatch
  | Verification_output_not_object | Verification_success_conflict
  | Verification_success_not_boolean | Verifier_reject | Contract_reject
  | Verified_incomplete_replay_coverage | Verified_bulletin_bundle_success ->
      None

let replay_boundary_kind_of_model_domain = function
  | Model.Domain_integer -> Some "uint"
  | Model.Domain_bytes | Model.Domain_byte_vector -> Some "bytes"
  | Model.Domain_field -> Some "field"
  | Model.Domain_boolean -> Some "boolean"
  | Model.Domain_map -> Some "map"
  | Model.Domain_data | Model.Domain_invalid_profile -> None

let model_scenario_allows_entry_domain_mismatch (scenario : Model.scenario) =
  match scenario.Model.expected_outcome with
  | Model.Expect_failure failure ->
      failure.phase = Model.Phase_input_adapter
      &&
      (String.equal failure.diagnostic_code "MIDNIGHT-INPUT-002"
      || String.equal failure.diagnostic_code
           "official-proof-runner-replay-missing-integer"
      || String.equal failure.diagnostic_code
           "official-proof-runner-replay-missing-boolean")
  | Model.Expect_success _ -> false

let assert_model_owned_ledger_replay_row scenario compact_name boundary_kind =
  match model_scenario_for_replay scenario with
  | None -> ()
  | Some model_scenario ->
      let actual_boundary =
        Model.scenario_boundary_kind_name model_scenario.boundary
      in
      if not (String.equal actual_boundary "ledger-snapshots") then
        failwith
          (Printf.sprintf
             "scenario %s expected model boundary ledger-snapshots, got %s"
             (scenario_name scenario) actual_boundary);
      begin
        match model_scenario.inputs with
      | [ input ] ->
          if not (String.equal input.compact_name compact_name) then
            failwith
              (Printf.sprintf
                 "scenario %s expected replay compactName %s from model, got %s"
                 (scenario_name scenario) input.compact_name compact_name);
          if input.declaration.privacy_role <> Model.Public_ledger_snapshot
          then
            failwith
              (Printf.sprintf
                 "scenario %s model input %s is not a ledger snapshot"
                 (scenario_name scenario) input.compact_name);
          if
            input.declaration.semantic_domain
            <> Model.scenario_value_domain input.value
            && not
                 (model_scenario_allows_entry_domain_mismatch model_scenario)
          then
            failwith
              (Printf.sprintf
                 "scenario %s model input %s declaration/value domains drifted"
                 (scenario_name scenario) input.compact_name);
          begin
            match
              replay_boundary_kind_of_model_domain
                input.declaration.semantic_domain
            with
          | Some expected when String.equal expected boundary_kind -> ()
          | Some expected ->
              failwith
                (Printf.sprintf
                   "scenario %s expected replay boundary kind %s from model, got %s"
                   (scenario_name scenario) expected boundary_kind)
          | None ->
              failwith
                (Printf.sprintf
                   "scenario %s cannot map model domain %s to replay boundary kind"
                   (scenario_name scenario)
                   (Model.semantic_domain_name
                      input.declaration.semantic_domain))
          end
      | inputs ->
          failwith
            (Printf.sprintf
               "scenario %s expected one model ledger input, got %d"
               (scenario_name scenario) (List.length inputs))
      end

let assert_ledger_replay_input_row scenario json =
  let compact_name, boundary_kind, compact_type, source_name, group_path =
    match expected_ledger_replay_row scenario with
    | Some expected -> expected
    | None ->
        failwith
          ("scenario " ^ scenario_name scenario
         ^ " does not have a ledger replay row")
  in
  assert_model_owned_ledger_replay_row scenario compact_name boundary_kind;
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let matches row =
    json_string_path row [ "section" ] = Some "ledgerSnapshots"
    && json_string_path row [ "compactName" ] = Some compact_name
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some boundary_kind
    && json_string_path row [ "compactType" ] = Some compact_type
  in
  if not (List.exists matches rows) then
    failwith
      (Printf.sprintf
         "expected redacted ledgerSnapshots/%s %s %s replay input row in proof-runner artifact"
         compact_name boundary_kind compact_type);
  (match (source_name, group_path) with
  | Some expected_source_name, Some expected_group_path ->
      let contract_rows =
        match
          json_list_path json
            [
              "officialDirectProofRunner";
              "proofRunnerInputContract";
              "circuits";
            ]
        with
        | Some circuits ->
            List.concat_map
              (fun circuit ->
                match json_list_path circuit [ "ledgerSnapshots" ] with
                | Some rows -> rows
                | None -> [])
              circuits
        | None ->
            failwith
              "officialDirectProofRunner.proofRunnerInputContract.circuits expected list"
      in
      let matches_contract row =
        json_string_path row [ "compactName" ] = Some compact_name
        && json_string_path row [ "sourceName" ] = Some expected_source_name
        && json_string_list_path row [ "groupPath" ]
           = Some expected_group_path
      in
      if not (List.exists matches_contract contract_rows) then
        failwith
          (Printf.sprintf
             "expected proof-runner input contract to preserve %s sourceName %s groupPath [%s]"
             compact_name expected_source_name
             (String.concat ", " expected_group_path))
  | None, None -> ()
  | _ ->
      failwith
        ("scenario " ^ scenario_name scenario
       ^ " configured incomplete ledger replay metadata expectation"))

let assert_model_owned_witness_replay_row scenario callback_compact_name
    boundary_kind =
  match model_scenario_for_replay scenario with
  | None -> ()
  | Some model_scenario ->
      let actual_boundary =
        Model.scenario_boundary_kind_name model_scenario.boundary
      in
      if not (String.equal actual_boundary "witness-return") then
        failwith
          (Printf.sprintf
             "scenario %s expected model boundary witness-return, got %s"
             (scenario_name scenario) actual_boundary);
      begin
        match Model.scenario_boundary_callback_name model_scenario.boundary with
        | Some callback_name
          when String.equal
                 (Cabol_midnight.Input_adapter.normalized_name callback_name)
                 (Cabol_midnight.Input_adapter.normalized_name
                    callback_compact_name) ->
            ()
        | Some callback_name ->
            failwith
              (Printf.sprintf
                 "scenario %s expected witness callback %s from model, got %s"
                 (scenario_name scenario) callback_name callback_compact_name)
        | None ->
            failwith
              (Printf.sprintf "scenario %s model has no witness callback name"
                 (scenario_name scenario))
      end;
      begin
        match model_scenario.inputs with
      | [ input ] ->
          if input.declaration.privacy_role <> Model.Private_witness_input
          then
            failwith
              (Printf.sprintf
                 "scenario %s model input %s is not a private witness return"
                 (scenario_name scenario) input.compact_name);
          if
            input.declaration.semantic_domain
            <> Model.scenario_value_domain input.value
          then
            failwith
              (Printf.sprintf
                 "scenario %s model input %s declaration/value domains drifted"
                 (scenario_name scenario) input.compact_name);
          begin
            match
              replay_boundary_kind_of_model_domain
                input.declaration.semantic_domain
            with
          | Some expected when String.equal expected boundary_kind -> ()
          | Some expected ->
              failwith
                (Printf.sprintf
                   "scenario %s expected replay boundary kind %s from model, got %s"
                   (scenario_name scenario) expected boundary_kind)
          | None ->
              failwith
                (Printf.sprintf
                   "scenario %s cannot map model domain %s to replay boundary kind"
                   (scenario_name scenario)
                   (Model.semantic_domain_name
                      input.declaration.semantic_domain))
          end;
          if not (Model.scenario_value_private_payload input.value) then
            failwith
              (Printf.sprintf
                 "scenario %s witness replay value is not marked private"
                 (scenario_name scenario))
      | inputs ->
          failwith
            (Printf.sprintf
               "scenario %s expected one model witness input, got %d"
               (scenario_name scenario) (List.length inputs))
      end

let assert_witness_replay_input_row scenario json =
  assert_model_owned_witness_replay_row scenario "get_local_witness" "bytes";
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let matches row =
    json_string_path row [ "section" ] = Some "witnessReturns"
    && json_string_path row [ "compactName" ] = Some "get_local_witness"
    && json_string_path row [ "failurePhase" ] = Some "proof-setup"
    && json_string_path row [ "boundaryKind" ] = Some "bytes"
    && json_string_path row [ "compactType" ] = Some "Bytes<32>"
    && json_string_path row [ "payloadShape" ] = Some "bytesHex"
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  if not (List.exists matches rows) then
    failwith
      (Printf.sprintf
         "scenario %s expected redacted witnessReturns/get_local_witness Bytes<32> replay input row"
         (scenario_name scenario));
  assert_int [ "officialDirectProofRunner"; "requiredReplayInputCount" ] 1 json

let expected_entry_argument_replay_row = function
  | Successful_replay | Verified_success | Overwide_public_input
  | Proof_output_circuit_mismatch | Proof_output_not_object
  | Verification_circuit_mismatch | Verification_output_not_object
  | Verification_success_conflict | Verification_success_not_boolean
  | Verifier_reject | Contract_reject ->
      Some ("passing_secret", "bytes", "Bytes<32>", "bytesHex")
  | Verified_disclosed_write_success ->
      Some ("passing_value", "uint", "Uint<64>", "integer")
  | Verified_disclosed_bytes_success ->
      Some ("passing_key", "bytes", "Bytes<32>", "bytesHex")
  | Verified_disclosed_field_success ->
      Some ("passing_field", "field", "Field", "integer")
  | Verified_byte_identity_success | Byte_identity_short_input ->
      Some ("source_value", "bytes", "Bytes<32>", "bytesHex")
  | Verified_byte5_identity_success ->
      Some ("source_value", "bytes", "Bytes<5>", "bytesHex")
  | Verified_fixed_byte_length_success
  | Verified_fixed_byte_slice_success ->
      Some ("source_value", "bytes", "Bytes<32>", "bytesHex")
  | Verified_vector_length_success ->
      Some ("allowed_keys", "vector", "Vector<Bytes<32>>", "vectorElements")
  | Verified_uint64_identity_success | Uint64_identity_negative
  | Uint64_identity_overflow ->
      Some ("source_value", "uint", "Uint<64>", "integer")
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success ->
      Some ("idx", "uint", "Uint<64>", "integer")
  | Verified_map_insert_success ->
      Some ("account_key", "bytes", "Bytes<32>", "bytesHex")
  | Static_readiness
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Witness_hash_short_return
  | Verified_byte_constant_success | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_index_success
  | Verified_vector_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success
  | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Ledger_snapshot_overflow
  | Ledger_bytes_short_snapshot
  | Field_identity_over_modulus | Field_identity_wrong_domain
  | Boolean_identity_wrong_domain
  | Replay_invalid_json | Replay_top_level_array
  | Replay_missing_entry_arguments_section
  | Verified_incomplete_replay_coverage | Verified_bulletin_bundle_success ->
      None

let assert_model_owned_entry_argument_replay_rows scenario expected_rows =
  match model_scenario_for_replay scenario with
  | None -> ()
  | Some model_scenario ->
      let actual_boundary =
        Model.scenario_boundary_kind_name model_scenario.boundary
      in
      if not (String.equal actual_boundary "entry-arguments") then
        failwith
          (Printf.sprintf
             "scenario %s expected model boundary entry-arguments, got %s"
             (scenario_name scenario) actual_boundary);
      let expected_count = List.length expected_rows in
      let actual_count = List.length model_scenario.inputs in
      if actual_count <> expected_count then
        failwith
          (Printf.sprintf
             "scenario %s expected %d model entry inputs, got %d"
             (scenario_name scenario) expected_count actual_count);
      let find_input compact_name =
        match
          List.filter
            (fun input -> String.equal input.Model.compact_name compact_name)
            model_scenario.inputs
        with
        | [ input ] -> input
        | [] ->
            failwith
              (Printf.sprintf
                 "scenario %s expected replay compactName %s from model"
                 (scenario_name scenario) compact_name)
        | _ :: _ :: _ ->
            failwith
              (Printf.sprintf
                 "scenario %s has duplicate model input compactName %s"
                 (scenario_name scenario) compact_name)
      in
      List.iter
        (fun (compact_name, boundary_kind, _, _) ->
          let input = find_input compact_name in
          if input.declaration.privacy_role <> Model.Public_entry_input
          then
            failwith
              (Printf.sprintf
                 "scenario %s model input %s is not an entry argument"
                 (scenario_name scenario) input.compact_name);
          if
            input.declaration.semantic_domain
            <> Model.scenario_value_domain input.value
            && not
                 (model_scenario_allows_entry_domain_mismatch model_scenario)
          then
            failwith
              (Printf.sprintf
                 "scenario %s model input %s declaration/value domains drifted"
                 (scenario_name scenario) input.compact_name);
          let expected_model_boundary_kind =
            match input.value with
            | Model.Scenario_vector_elements _ -> Some "vector"
            | _ ->
                replay_boundary_kind_of_model_domain
                  input.declaration.semantic_domain
          in
          begin
            match expected_model_boundary_kind with
          | Some expected when String.equal expected boundary_kind -> ()
          | Some expected ->
              failwith
                (Printf.sprintf
                   "scenario %s expected replay boundary kind %s from model, got %s"
                   (scenario_name scenario) expected boundary_kind)
          | None ->
              failwith
                (Printf.sprintf
                   "scenario %s cannot map model domain %s to replay boundary kind"
                   (scenario_name scenario)
                   (Model.semantic_domain_name
                      input.declaration.semantic_domain))
          end)
        expected_rows

let assert_model_owned_entry_argument_replay_row scenario compact_name
    boundary_kind =
  assert_model_owned_entry_argument_replay_rows scenario
    [ (compact_name, boundary_kind, "", "") ]

let assert_model_owned_zero_entry_arguments scenario =
  match model_scenario_for_replay scenario with
  | None ->
      failwith
        (Printf.sprintf
           "scenario %s must be routed through a generated model replay scenario"
           (scenario_name scenario))
  | Some model_scenario ->
      let actual_boundary =
        Model.scenario_boundary_kind_name model_scenario.boundary
      in
      if not (String.equal actual_boundary "entry-arguments") then
        failwith
          (Printf.sprintf
             "scenario %s expected model boundary entry-arguments, got %s"
             (scenario_name scenario) actual_boundary);
      if model_scenario.inputs <> [] then
        failwith
          (Printf.sprintf "scenario %s expected zero model entry inputs, got %d"
             (scenario_name scenario) (List.length model_scenario.inputs))

let assert_entry_argument_replay_input_row scenario json =
  let compact_name, boundary_kind, compact_type, payload_shape =
    match expected_entry_argument_replay_row scenario with
    | Some expected -> expected
    | None ->
        failwith
          ("scenario " ^ scenario_name scenario
         ^ " does not have an entry argument replay row")
  in
  assert_model_owned_entry_argument_replay_row scenario compact_name boundary_kind;
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let matches row =
    json_string_path row [ "section" ] = Some "entryArguments"
    && json_string_path row [ "compactName" ] = Some compact_name
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some boundary_kind
    && json_string_path row [ "compactType" ] = Some compact_type
    && json_string_path row [ "payloadShape" ] = Some payload_shape
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  if not (List.exists matches rows) then
    failwith
      (Printf.sprintf
         "expected redacted entryArguments/%s %s %s replay input row in proof-runner artifact"
         compact_name boundary_kind compact_type);
  if String.equal boundary_kind "field" then
    assert_scalar_field_boundary_metadata
      ("entryArguments/" ^ compact_name ^ " replay artifact")
      json;
  if String.equal boundary_kind "vector" then (
    let matching_rows = List.filter matches rows in
    match matching_rows with
    | row :: _ ->
        assert_int [ "occursCount" ] 3 row;
        assert_string [ "vectorElementType" ] "Bytes<32>" row;
        assert_string [ "vectorElementKind" ] "bytes" row
    | [] -> ())

let branch_ledger_write_expected_rows = function
  | Verified_branch_field_ledger_write_success ->
      [
        ("selector", "uint", "Uint<64>", "integer");
        ("then_field", "field", "Field", "integer");
        ("else_field", "field", "Field", "integer");
      ]
  | Verified_branch_boolean_ledger_write_success ->
      [
        ("selector", "uint", "Uint<64>", "integer");
        ("then_flag", "boolean", "Boolean", "boolean");
        ("else_flag", "boolean", "Boolean", "boolean");
      ]
  | Verified_branch_bytes_ledger_write_success ->
      [
        ("selector", "uint", "Uint<64>", "integer");
        ("then_key", "bytes", "Bytes<32>", "bytesHex");
        ("else_key", "bytes", "Bytes<32>", "bytesHex");
      ]
  | scenario ->
      failwith
        ("scenario " ^ scenario_name scenario
       ^ " is not a selected branch ledger-write scenario")

let branch_ledger_write_selected_target = function
  | Verified_branch_field_ledger_write_success -> "current_field"
  | Verified_branch_boolean_ledger_write_success -> "current_flag"
  | Verified_branch_bytes_ledger_write_success -> "current_key"
  | scenario ->
      failwith
        ("scenario " ^ scenario_name scenario
       ^ " is not a selected branch ledger-write scenario")

let assert_branch_ledger_write_replay_input_rows scenario json =
  let expected_rows = branch_ledger_write_expected_rows scenario in
  assert_model_owned_entry_argument_replay_rows scenario expected_rows;
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let row_matches compact_name boundary_kind compact_type payload_shape row =
    json_string_path row [ "section" ] = Some "entryArguments"
    && json_string_path row [ "compactName" ] = Some compact_name
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some boundary_kind
    && json_string_path row [ "compactType" ] = Some compact_type
    && json_string_path row [ "payloadShape" ] = Some payload_shape
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  List.iter
    (fun (compact_name, boundary_kind, compact_type, payload_shape) ->
      if
        not
          (List.exists
             (row_matches compact_name boundary_kind compact_type payload_shape)
             rows)
      then
        failwith
          (Printf.sprintf
             "branch Field ledger write expected redacted entryArguments/%s %s replay input row"
             compact_name compact_type))
    expected_rows;
  if scenario = Verified_branch_field_ledger_write_success then
    assert_scalar_field_boundary_metadata
      "branch Field ledger write replay artifact" json;
  assert_int [ "officialDirectProofRunner"; "requiredReplayInputCount" ] 3 json

let boolean_binary_expected_rows =
  [
    ("left_value", "uint", "Uint<64>", "integer");
    ("right_value", "uint", "Uint<64>", "integer");
    ("check_value", "uint", "Uint<64>", "integer");
    ("floor_value", "uint", "Uint<64>", "integer");
    ("backup_value", "uint", "Uint<64>", "integer");
    ("backup_match", "uint", "Uint<64>", "integer");
  ]

let field_equality_expected_rows =
  [
    ("left_field", "field", "Field", "integer");
    ("right_field", "field", "Field", "integer");
  ]

let assert_boolean_binary_replay_input_rows scenario json =
  if scenario <> Verified_boolean_binary_success then
    failwith
      ("scenario " ^ scenario_name scenario
     ^ " is not a Boolean binary branch-return scenario");
  assert_model_owned_entry_argument_replay_rows scenario
    boolean_binary_expected_rows;
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let row_matches compact_name boundary_kind compact_type payload_shape row =
    json_string_path row [ "section" ] = Some "entryArguments"
    && json_string_path row [ "compactName" ] = Some compact_name
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some boundary_kind
    && json_string_path row [ "compactType" ] = Some compact_type
    && json_string_path row [ "payloadShape" ] = Some payload_shape
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  List.iter
    (fun (compact_name, boundary_kind, compact_type, payload_shape) ->
      if
        not
          (List.exists
             (row_matches compact_name boundary_kind compact_type payload_shape)
             rows)
      then
        failwith
          (Printf.sprintf
             "Boolean binary branch-return expected redacted entryArguments/%s %s replay input row"
             compact_name compact_type))
    boolean_binary_expected_rows;
  assert_int [ "officialDirectProofRunner"; "requiredReplayInputCount" ] 6 json

let assert_field_equality_replay_input_rows scenario json =
  if scenario <> Verified_field_equality_success then
    failwith
      ("scenario " ^ scenario_name scenario
     ^ " is not a Field equality branch-return scenario");
  assert_model_owned_entry_argument_replay_rows scenario
    field_equality_expected_rows;
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let row_matches compact_name boundary_kind compact_type payload_shape row =
    json_string_path row [ "section" ] = Some "entryArguments"
    && json_string_path row [ "compactName" ] = Some compact_name
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some boundary_kind
    && json_string_path row [ "compactType" ] = Some compact_type
    && json_string_path row [ "payloadShape" ] = Some payload_shape
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  List.iter
    (fun (compact_name, boundary_kind, compact_type, payload_shape) ->
      if
        not
          (List.exists
             (row_matches compact_name boundary_kind compact_type payload_shape)
             rows)
      then
        failwith
          (Printf.sprintf
             "Field equality branch-return expected redacted entryArguments/%s %s replay input row"
             compact_name compact_type))
    field_equality_expected_rows;
  assert_scalar_field_boundary_metadata
    "Field equality branch-return replay artifact" json;
  assert_int [ "officialDirectProofRunner"; "requiredReplayInputCount" ] 2 json

let assert_branch_ledger_write_replay_artifact scenario json =
  assert_string
    [
      "officialDirectProofRunner";
      "proofRunnerOutputValidation";
      "ledgerWritePathSelectionPolicy";
    ]
    "select-exhaustive-same-target-set-if-else-ledger-write-v1"
    json;
  assert_string_list
    [
      "officialDirectProofRunner";
      "proofRunnerOutputValidation";
      "selectedBranchLedgerWriteTargets";
    ]
    [ branch_ledger_write_selected_target scenario ] json

let assert_string_concat_replay_input_rows scenario json =
  let expected_rows =
    [
      ("part_a", "bytes", "Bytes<2>", "bytesHex");
      ("part_b", "bytes", "Bytes<3>", "bytesHex");
    ]
  in
  assert_model_owned_entry_argument_replay_rows scenario expected_rows;
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let assert_row compact_name boundary_kind compact_type payload_shape row =
    json_string_path row [ "section" ] = Some "entryArguments"
    && json_string_path row [ "compactName" ] = Some compact_name
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some boundary_kind
    && json_string_path row [ "compactType" ] = Some compact_type
    && json_string_path row [ "payloadShape" ] = Some payload_shape
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  List.iter
    (fun (compact_name, boundary_kind, compact_type, payload_shape) ->
      if
        not
          (List.exists
             (assert_row compact_name boundary_kind compact_type payload_shape)
             rows)
      then
        failwith
          (Printf.sprintf
             "scenario %s expected redacted entryArguments/%s %s replay input row"
             (scenario_name scenario) compact_name compact_type))
    expected_rows;
  assert_int [ "officialDirectProofRunner"; "requiredReplayInputCount" ] 2 json

let assert_runtime_string_delimiter_replay_input_rows scenario json =
  let expected_rows, expected_count =
    match scenario with
    | Verified_runtime_string_delimiter_success ->
        ([ ("delim", "bytes", "Bytes<1>", "bytesHex") ], 1)
    | Verified_runtime_unstring_delimiter_success ->
        ( [
            ("source_value", "bytes", "Bytes<5>", "bytesHex");
            ("delim", "bytes", "Bytes<1>", "bytesHex");
          ],
          2 )
    | Verified_runtime_string_pointer_success ->
        ( [
            ("delim", "bytes", "Bytes<1>", "bytesHex");
            ("input_ptr", "uint", "Uint<64>", "integer");
          ],
          2 )
    | Verified_runtime_unstring_pointer_success ->
        ([ ("input_ptr", "uint", "Uint<64>", "integer") ], 1)
    | _ ->
        failwith
          ("scenario " ^ scenario_name scenario
         ^ " does not have runtime string delimiter replay rows")
  in
  assert_model_owned_entry_argument_replay_rows scenario expected_rows;
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let assert_row compact_name boundary_kind compact_type payload_shape row =
    json_string_path row [ "section" ] = Some "entryArguments"
    && json_string_path row [ "compactName" ] = Some compact_name
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some boundary_kind
    && json_string_path row [ "compactType" ] = Some compact_type
    && json_string_path row [ "payloadShape" ] = Some payload_shape
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  List.iter
    (fun (compact_name, boundary_kind, compact_type, payload_shape) ->
      if
        not
          (List.exists
             (assert_row compact_name boundary_kind compact_type payload_shape)
             rows)
      then
        failwith
          (Printf.sprintf
             "scenario %s expected redacted entryArguments/%s %s %s replay input row"
             (scenario_name scenario) compact_name boundary_kind compact_type))
    expected_rows;
  assert_int [ "officialDirectProofRunner"; "requiredReplayInputCount" ]
    expected_count json

let assert_fixed_byte_index_replay_input_rows scenario json =
  let expected_rows =
    match scenario with
    | Verified_fixed_byte_index_success ->
        [
          ("source_bytes", "bytes", "Bytes<5>", "bytesHex");
          ("input_idx", "uint", "Uint<64>", "integer");
        ]
    | Verified_vector_index_success ->
        [
          ("allowed_keys", "vector", "Vector<Bytes<32>>", "vectorElements");
          ("input_idx", "uint", "Uint<64>", "integer");
        ]
    | _ ->
        failwith
          ("scenario " ^ scenario_name scenario
         ^ " is not an indexed-read replay scenario")
  in
  assert_model_owned_entry_argument_replay_rows scenario expected_rows;
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let assert_row compact_name boundary_kind compact_type payload_shape row =
    json_string_path row [ "section" ] = Some "entryArguments"
    && json_string_path row [ "compactName" ] = Some compact_name
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some boundary_kind
    && json_string_path row [ "compactType" ] = Some compact_type
    && json_string_path row [ "payloadShape" ] = Some payload_shape
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  List.iter
    (fun (compact_name, boundary_kind, compact_type, payload_shape) ->
      if
        not
          (List.exists
             (assert_row compact_name boundary_kind compact_type payload_shape)
             rows)
      then
        failwith
          (Printf.sprintf
             "scenario %s expected redacted entryArguments/%s %s replay input row"
             (scenario_name scenario) compact_name compact_type))
    expected_rows;
  (match scenario with
  | Verified_vector_index_success -> (
      match
        List.find_opt
          (fun row ->
            assert_row "allowed_keys" "vector" "Vector<Bytes<32>>"
              "vectorElements" row)
          rows
      with
      | Some row ->
          assert_int [ "occursCount" ] 3 row;
          assert_string [ "vectorElementType" ] "Bytes<32>" row;
          assert_string [ "vectorElementKind" ] "bytes" row
      | None -> ())
  | _ -> ());
  assert_int [ "officialDirectProofRunner"; "requiredReplayInputCount" ]
    (List.length expected_rows) json

let assert_inspect_replacing_replay_input_rows scenario json =
  let expected_rows =
    [
      ("passing_text", "bytes", "Bytes<5>", "bytesHex");
      ("search_byte", "bytes", "Bytes<1>", "bytesHex");
      ("replacement_byte", "bytes", "Bytes<1>", "bytesHex");
    ]
  in
  assert_model_owned_entry_argument_replay_rows scenario expected_rows;
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let assert_row compact_name boundary_kind compact_type payload_shape row =
    json_string_path row [ "section" ] = Some "entryArguments"
    && json_string_path row [ "compactName" ] = Some compact_name
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some boundary_kind
    && json_string_path row [ "compactType" ] = Some compact_type
    && json_string_path row [ "payloadShape" ] = Some payload_shape
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  List.iter
    (fun (compact_name, boundary_kind, compact_type, payload_shape) ->
      if
        not
          (List.exists
             (assert_row compact_name boundary_kind compact_type payload_shape)
             rows)
      then
        failwith
          (Printf.sprintf
             "scenario %s expected redacted entryArguments/%s %s replay input row"
             (scenario_name scenario) compact_name compact_type))
    expected_rows;
  assert_int [ "officialDirectProofRunner"; "requiredReplayInputCount" ] 3 json

let assert_inspect_tallying_replay_input_rows scenario json =
  let expected_rows =
    [
      ("passing_text", "bytes", "Bytes<5>", "bytesHex");
      ("needle", "bytes", "Bytes<1>", "bytesHex");
    ]
  in
  assert_model_owned_entry_argument_replay_rows scenario expected_rows;
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let assert_row compact_name boundary_kind compact_type payload_shape row =
    json_string_path row [ "section" ] = Some "entryArguments"
    && json_string_path row [ "compactName" ] = Some compact_name
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some boundary_kind
    && json_string_path row [ "compactType" ] = Some compact_type
    && json_string_path row [ "payloadShape" ] = Some payload_shape
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  List.iter
    (fun (compact_name, boundary_kind, compact_type, payload_shape) ->
      if
        not
          (List.exists
             (assert_row compact_name boundary_kind compact_type payload_shape)
             rows)
      then
        failwith
          (Printf.sprintf
             "scenario %s expected redacted entryArguments/%s %s replay input row"
             (scenario_name scenario) compact_name compact_type))
    expected_rows;
  assert_int [ "officialDirectProofRunner"; "requiredReplayInputCount" ] 2 json

let assert_no_replay_input_rows scenario json =
  assert_model_owned_zero_entry_arguments scenario;
  match
    json_list_path json
      [
        "officialDirectProofRunner";
        "replayInputValidation";
        "replayInputPayload";
        "inputRows";
      ]
  with
  | Some [] -> ()
  | Some rows ->
      failwith
        (Printf.sprintf "scenario %s expected no replay input rows, got %d"
           (scenario_name scenario) (List.length rows))
  | None ->
      failwith
        ("scenario " ^ scenario_name scenario
       ^ " expected replay input row list")

let assert_field_identity_replay_input_row scenario json =
  let expected_payload_shape =
    match scenario with
    | Field_identity_wrong_domain -> "bytesHex"
    | _ -> "integer"
  in
  assert_model_owned_entry_argument_replay_rows scenario
    [ ("source_field", "field", "Field", expected_payload_shape) ];
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let matches row =
    json_string_path row [ "section" ] = Some "entryArguments"
    && json_string_path row [ "compactName" ] = Some "source_field"
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some "field"
    && json_string_path row [ "compactType" ] = Some "Field"
    && json_string_path row [ "payloadShape" ] = Some expected_payload_shape
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  if not (List.exists matches rows) then
    failwith
      (Printf.sprintf
         "expected redacted entryArguments/source_field Field replay input row in proof-runner artifact for %s"
         (scenario_name scenario));
  assert_scalar_field_boundary_metadata
    ("entryArguments/source_field replay artifact for " ^ scenario_name scenario)
    json;
  let artifact_text = Yojson.Safe.pretty_to_string json in
  match scenario with
  | Field_identity_over_modulus ->
      let raw_value = Cabol_midnight.Field_policy.modulus ^ "0" in
      if contains_substring raw_value artifact_text then
        failwith
          "field identity over-modulus replay artifact must redact raw scalar value"
  | _ -> ()

let assert_boolean_identity_replay_input_row scenario json =
  let expected_payload_shape =
    match scenario with
    | Boolean_identity_wrong_domain -> "integer"
    | _ -> "boolean"
  in
  assert_model_owned_entry_argument_replay_rows scenario
    [ ("flag", "boolean", "Boolean", expected_payload_shape) ];
  let rows =
    match
      json_list_path json
        [
          "officialDirectProofRunner";
          "replayInputValidation";
          "replayInputPayload";
          "inputRows";
        ]
    with
    | Some rows -> rows
    | None ->
        failwith
          "officialDirectProofRunner.replayInputValidation.replayInputPayload.inputRows expected list"
  in
  let matches row =
    json_string_path row [ "section" ] = Some "entryArguments"
    && json_string_path row [ "compactName" ] = Some "flag"
    && json_string_path row [ "failurePhase" ] = Some "input-adapter"
    && json_string_path row [ "boundaryKind" ] = Some "boolean"
    && json_string_path row [ "compactType" ] = Some "Boolean"
    && json_string_path row [ "payloadShape" ] = Some expected_payload_shape
    && json_bool_path row [ "payloadRedacted" ] = Some true
  in
  if not (List.exists matches rows) then
    failwith
      (Printf.sprintf
         "expected redacted entryArguments/flag Boolean replay input row in proof-runner artifact for %s"
         (scenario_name scenario))

let assert_model_ids_nonempty label program =
  Model.all_model_ids program
  |> List.iter (fun id ->
         if String.trim id = "" then
           failwith (label ^ " contains an empty model id"))

let assert_no_model_violations label violations =
  match violations with
  | [] -> ()
  | _ ->
      failwith
        (Printf.sprintf "%s unexpected invariant violations: %s" label
           (Model.format_invariant_violations violations))

let assert_model_violation label expected_code violations =
  if
    not
      (List.exists
         (fun violation ->
           String.equal violation.Model.diagnostic_code expected_code)
         violations)
  then
    failwith
      (Printf.sprintf "%s expected invariant violation %s, got %s" label
         expected_code (Model.format_invariant_violations violations))

let assert_program_valid label program =
  assert_no_model_violations label (Model.validate_program program)

let assert_scenario_valid label scenario =
  assert_no_model_violations label (Model.validate_scenario scenario)

let assert_map_boundary_replay_case_valid label replay_case =
  assert_no_model_violations label
    (Model.validate_map_boundary_replay_case replay_case)

let assert_map_write_proof_output_case_valid label map_case =
  assert_no_model_violations label
    (Model.validate_map_write_proof_output_case map_case)

let assert_generated_map_write_proof_output_model_cases label =
  let map_cases = Model.generated_map_write_proof_output_cases in
  if List.length map_cases <> 8 then
    failwith
      (Printf.sprintf
         "%s expected 8 map-write proof-output cases, got %d" label
         (List.length map_cases));
  let stable_case_ids = List.map (fun case -> case.Model.case_id) map_cases in
  if List.length (List.sort_uniq String.compare stable_case_ids) <> 8 then
    failwith (label ^ " map-write proof-output case IDs are not unique");
  map_cases
  |> List.iter (fun map_case ->
         let case_label =
           label ^ " map-write proof-output " ^ map_case.Model.case_id
         in
         assert_map_write_proof_output_case_valid case_label map_case;
         if map_case.Model.target <> Model.Midnight_zkir_v1 then
           failwith (case_label ^ " must target MIDNIGHT-ZKIR-V1");
         if map_case.Model.backend_mode <> Model.Official_direct_zkir then
           failwith (case_label ^ " must use official-direct-zkir");
         if not map_case.Model.private_data_must_be_redacted then
           failwith (case_label ^ " must require redacted proof payloads"));
  if
    not
      (String.equal Model.generated_map_insert_proof_output_case.Model.case_id
         "assign")
  then failwith (label ^ " promoted map insert case must be assign");
  let scenario = Model.generated_map_insert_replay_scenario () in
  assert_scenario_valid (label ^ " map insert replay scenario") scenario;
  if not (String.equal scenario.Model.scenario_name "verified-map-insert-success")
  then failwith (label ^ " map insert replay scenario name changed");
  begin
    match scenario.boundary with
    | Model.Boundary_entry_arguments { abi_fixture_name; entry_name } ->
        if
          not
            (String.equal abi_fixture_name
               "generated-map-write-proof-output:assign")
        then failwith (label ^ " map insert replay ABI fixture changed");
        if not (String.equal entry_name "RUN") then
          failwith (label ^ " map insert replay entry name changed")
    | Model.Boundary_ledger_snapshots _
    | Model.Boundary_witness_return _ ->
        failwith (label ^ " map insert replay must use entry arguments")
  end;
  match scenario.inputs with
  | [ input ] ->
      if not (String.equal input.Model.compact_name "account_key") then
        failwith (label ^ " map insert replay input compact name changed");
      if input.declaration.Model.privacy_role <> Model.Public_entry_input then
        failwith (label ^ " map insert replay input must be public entry input")
  | inputs ->
      failwith
        (Printf.sprintf "%s map insert replay expected one input, got %d"
           label (List.length inputs))

let assert_generated_map_boundary_model_cases label =
  let replay_cases = Model.generated_map_boundary_replay_cases in
  if List.length replay_cases <> 4 then
    failwith
      (Printf.sprintf "%s expected 4 map-boundary replay cases, got %d" label
         (List.length replay_cases));
  replay_cases
  |> List.iter (fun replay_case ->
         let case_label =
           label ^ " map-boundary replay " ^ replay_case.Model.replay_case_id
         in
         assert_map_boundary_replay_case_valid case_label replay_case;
         let input = Model.map_boundary_replay_input replay_case in
         let scenario =
           Model.map_boundary_replay_scenario replay_case input
         in
         assert_scenario_valid (case_label ^ " scenario") scenario;
         if
           not
             (String.equal input.Model.compact_name
                replay_case.Model.replay_map_compact_name)
         then
           failwith (case_label ^ " input compact name changed");
         if input.Model.declaration.Model.semantic_domain <> Model.Domain_map then
           failwith (case_label ^ " declaration must use map domain");
         if
           input.Model.declaration.Model.privacy_role
           <> Model.Public_ledger_snapshot
         then
           failwith (case_label ^ " declaration must be a ledger snapshot");
         match input.Model.value with
         | Model.Scenario_map_entries { entries; private_payload; _ } ->
             if private_payload then
               failwith (case_label ^ " map snapshot must be public");
             if List.length entries <> 2 then
               failwith (case_label ^ " expected a two-entry map snapshot")
         | Model.Scenario_integer _ | Model.Scenario_integer_text _
         | Model.Scenario_boolean _ | Model.Scenario_field_integer_text _
         | Model.Scenario_bytes_hex _ | Model.Scenario_vector_elements _ ->
             failwith (case_label ^ " input must be map entries"))

let assert_malformed_direct_emitter_fixture_valid label fixture =
  assert_no_model_violations label
    (Model.validate_malformed_direct_emitter_fixture fixture)

let assert_unsupported_direct_function_call_fixture_valid label fixture =
  assert_no_model_violations label
    (Model.validate_unsupported_direct_function_call_fixture fixture)

let assert_unsupported_direct_compact_expression_fixture_valid label fixture =
  assert_no_model_violations label
    (Model.validate_unsupported_direct_compact_expression_fixture fixture)

let assert_structured_blocked_map_lookup_fixture_valid label fixture =
  assert_no_model_violations label
    (Model.validate_structured_blocked_map_lookup_fixture fixture)

let json_list_at label path json =
  match json_list_path json path with
  | Some rows -> rows
  | None -> failwith (label ^ " expected list at " ^ String.concat "." path)

let find_single_json_row label path predicate json =
  match List.filter predicate (json_list_at label path json) with
  | [ row ] -> row
  | [] -> failwith (label ^ " expected row at " ^ String.concat "." path)
  | _ :: _ :: _ ->
      failwith (label ^ " expected exactly one row at " ^ String.concat "." path)

let assert_program_violation label expected_code program =
  let violations = Model.validate_program program in
  assert_model_violation label expected_code violations

let assert_scenario_violation label expected_code scenario =
  let violations = Model.validate_scenario scenario in
  assert_model_violation label expected_code violations

let assert_contains_text label needle haystack =
  let needle_length = String.length needle in
  let haystack_length = String.length haystack in
  let rec loop index =
    index + needle_length <= haystack_length
    && (String.sub haystack index needle_length = needle || loop (index + 1))
  in
  if needle_length > 0 && not (loop 0) then
    failwith (Printf.sprintf "%s expected rendered source to contain %S" label needle)

let assert_not_contains_text label needle haystack =
  let needle_length = String.length needle in
  let haystack_length = String.length haystack in
  let rec loop index =
    index + needle_length <= haystack_length
    && (String.sub haystack index needle_length = needle || loop (index + 1))
  in
  if needle_length > 0 && loop 0 then
    failwith
      (Printf.sprintf "%s did not expect rendered source to contain %S" label
         needle)

let parse_rendered_source label (rendered : Renderer.rendered_source) =
  match
    Cabol_parser.Parse.parse_string
      ~filename:(rendered.Renderer.contract_name ^ ".generated.cabol")
      rendered.Renderer.source
  with
  | Cabol_parser.Parse.Ok program -> program
  | Cabol_parser.Parse.Error error ->
      failwith
        (Printf.sprintf "%s rendered source did not parse: %s\n%s" label
           (Cabol_parser.Parse.format_error error)
           rendered.Renderer.source)

let parse_invalid_rendered_source
    (rendered : Renderer.invalid_rendered_source) =
  Cabol_parser.Parse.parse_string
    ~filename:(rendered.Renderer.contract_name ^ ".invalid.generated.cabol")
    rendered.Renderer.source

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
        match error.diagnostic_code with
        | Some code -> `String code
        | None -> `Null );
    ]

let source_span_of_midnight_diagnostic
    (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) =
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

let assert_has_diagnostic label code diagnostics =
  if
    not
      (List.exists
         (fun (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) ->
           String.equal diagnostic.code code)
         diagnostics)
  then
    let actual =
      diagnostics
      |> List.map
           (fun (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) ->
             diagnostic.code)
      |> String.concat ", "
    in
    failwith
      (Printf.sprintf "%s expected diagnostic %s, got [%s]" label code actual)

let assert_has_phased_diagnostic label phase code diagnostics =
  if
    not
      (List.exists
         (fun (diagnostic : Cabol_midnight.Input_adapter.phased_diagnostic) ->
           diagnostic.phase = phase
           && String.equal diagnostic.diagnostic.code code)
         diagnostics)
  then
    let actual =
      diagnostics
      |> List.map (fun (diagnostic : Cabol_midnight.Input_adapter.phased_diagnostic) ->
             Printf.sprintf "%s/%s"
               (Cabol_midnight.Input_adapter.string_of_failure_phase
                  diagnostic.phase)
               diagnostic.diagnostic.code)
      |> String.concat ", "
    in
    failwith
      (Printf.sprintf "%s expected phased diagnostic %s/%s, got [%s]"
         label (Cabol_midnight.Input_adapter.string_of_failure_phase phase)
         code actual)

let assert_parse_diagnostic_code label expected_code error =
  match error.Cabol_parser.Parse.diagnostic_code with
  | Some actual when String.equal actual expected_code -> ()
  | Some actual ->
      failwith
        (Printf.sprintf "%s expected parser diagnostic %s, got %s" label
           expected_code actual)
  | None ->
      failwith
        (Printf.sprintf "%s expected parser diagnostic %s, got <none>"
           label expected_code)

type source_machine_diagnostic = {
  diagnostic_phase : string;
  diagnostic_layer : string;
  diagnostic_code : string;
  diagnostic_source_span : Yojson.Safe.t;
  diagnostic_source_construct : string;
  diagnostic_source_construct_present : bool;
}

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

let source_construct_should_be_present construct =
  let normalized = collapse_source_whitespace construct in
  normalized <> "" && not (string_contains normalized " WITHOUT ")

let source_span_has_location span =
  match
    ( json_int_path span [ "lineStart" ],
      json_int_path span [ "lineEnd" ],
      json_int_path span [ "columnStart" ],
      json_int_path span [ "columnEnd" ] )
  with
  | Some line_start, Some line_end, Some column_start, Some column_end ->
      line_start >= 1 && line_end >= line_start && column_start >= 0
      && column_end >= column_start
  | _ -> false

let source_machine_diagnostic_json_from_fields ~phase ~layer ~code
    ~source_span ~source_construct ~source_construct_present =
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

let source_machine_diagnostic_json diagnostic =
  source_machine_diagnostic_json_from_fields
    ~phase:diagnostic.diagnostic_phase ~layer:diagnostic.diagnostic_layer
    ~code:diagnostic.diagnostic_code
    ~source_span:diagnostic.diagnostic_source_span
    ~source_construct:diagnostic.diagnostic_source_construct
    ~source_construct_present:diagnostic.diagnostic_source_construct_present

let source_machine_diagnostic_of_parse_error source failure error =
  let code =
    match error.Cabol_parser.Parse.diagnostic_code with
    | Some code -> code
    | None -> "<missing-parser-code>"
  in
  {
    diagnostic_phase = Model.failure_phase_name failure.Model.phase;
    diagnostic_layer = "parser";
    diagnostic_code = code;
    diagnostic_source_span = source_span_of_parse_error error;
    diagnostic_source_construct = failure.source_construct;
    diagnostic_source_construct_present =
      source_construct_present source failure.source_construct;
  }

let source_machine_diagnostic_of_midnight_diagnostic source failure
    (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) =
  {
    diagnostic_phase = Model.failure_phase_name failure.Model.phase;
    diagnostic_layer = "lowerer";
    diagnostic_code = diagnostic.code;
    diagnostic_source_span = source_span_of_midnight_diagnostic diagnostic;
    diagnostic_source_construct = failure.source_construct;
    diagnostic_source_construct_present =
      source_construct_present source failure.source_construct;
  }

let source_machine_diagnostic_of_validation_error source failure
    (error : Cabol_validation.Validator.validation_error) =
  {
    diagnostic_phase = Model.failure_phase_name failure.Model.phase;
    diagnostic_layer = "validation";
    diagnostic_code = error.code;
    diagnostic_source_span = source_span_of_validation_error error;
    diagnostic_source_construct = failure.source_construct;
    diagnostic_source_construct_present =
      source_construct_present source failure.source_construct;
  }

let find_validation_error label code errors =
  match
    List.find_opt
      (fun (error : Cabol_validation.Validator.validation_error) ->
        String.equal error.code code)
      errors
  with
  | Some error -> error
  | None ->
      let actual =
        errors
        |> List.map (fun (error : Cabol_validation.Validator.validation_error) ->
               error.code)
        |> String.concat ", "
      in
      failwith
        (Printf.sprintf "%s expected validation diagnostic %s, got [%s]"
           label code actual)

let find_midnight_diagnostic label code diagnostics =
  match
    List.find_opt
      (fun (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) ->
        String.equal diagnostic.code code)
      diagnostics
  with
  | Some diagnostic -> diagnostic
  | None ->
      let actual =
        diagnostics
        |> List.map
             (fun (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) ->
               diagnostic.code)
        |> String.concat ", "
      in
      failwith
        (Printf.sprintf "%s expected lowerer diagnostic %s, got [%s]"
           label code actual)

let invalid_source_machine_diagnostics label
    (rendered : Renderer.invalid_rendered_source) =
  let failure = rendered.expected_failure in
  match parse_invalid_rendered_source rendered with
  | Cabol_parser.Parse.Error error ->
      (match rendered.expected_parse_diagnostic_code with
      | Some expected_code -> assert_parse_diagnostic_code label expected_code error
      | None ->
          failwith
            (label
           ^ " source failed in parser without a modeled parser diagnostic"));
      [ source_machine_diagnostic_of_parse_error rendered.source failure error ]
  | Cabol_parser.Parse.Ok parsed ->
      (match rendered.expected_parse_diagnostic_code with
      | Some expected_code ->
          failwith
            (Printf.sprintf
               "%s source parsed but expected parser diagnostic %s" label
               expected_code)
      | None -> ());
      let expected_codes =
        match rendered.expected_lowerer_diagnostic_codes with
        | [] -> [ failure.diagnostic_code ]
        | codes -> codes
      in
      (match Cabol_validation.Validator.validate_program parsed with
      | Cabol_validation.Validator.Invalid errors ->
          if
            List.exists
              (fun code ->
                List.exists
                  (fun
                    (error : Cabol_validation.Validator.validation_error)
                  -> String.equal error.code code)
                  errors)
              expected_codes
          then
            expected_codes
            |> List.map (fun code ->
                   find_validation_error label code errors
                   |> source_machine_diagnostic_of_validation_error
                        rendered.source failure)
          else
            let ir = Cabol_midnight.Midnight_ir.lower_program parsed in
            expected_codes
            |> List.map (fun code ->
                   find_midnight_diagnostic label code ir.diagnostics
                   |> source_machine_diagnostic_of_midnight_diagnostic
                        rendered.source failure)
      | Cabol_validation.Validator.Valid ->
          let ir = Cabol_midnight.Midnight_ir.lower_program parsed in
          expected_codes
          |> List.map (fun code ->
                 find_midnight_diagnostic label code ir.diagnostics
                 |> source_machine_diagnostic_of_midnight_diagnostic
                      rendered.source failure))

let assert_source_machine_diagnostics label expected_failure expected_codes
    diagnostics =
  if diagnostics = [] then
    failwith (label ^ " expected at least one source machine diagnostic");
  diagnostics
  |> List.iter (fun diagnostic ->
         if
           not
             (String.equal diagnostic.diagnostic_phase
                (Model.failure_phase_name expected_failure.Model.phase))
         then
           failwith
             (Printf.sprintf "%s expected machine phase %s, got %s" label
                (Model.failure_phase_name expected_failure.phase)
                diagnostic.diagnostic_phase);
         if not (List.mem diagnostic.diagnostic_code expected_codes) then
           failwith
             (Printf.sprintf "%s unexpected machine diagnostic code %s" label
                diagnostic.diagnostic_code);
         if not (source_span_has_location diagnostic.diagnostic_source_span)
         then
           failwith (label ^ " machine diagnostic is missing source location");
         if
           source_construct_should_be_present
             expected_failure.source_construct
           && not diagnostic.diagnostic_source_construct_present
         then
           failwith
             (Printf.sprintf
                "%s expected source construct to survive render: %s" label
                expected_failure.source_construct));
  if
    not
      (List.exists
         (fun diagnostic ->
           String.equal diagnostic.diagnostic_code
             expected_failure.diagnostic_code)
         diagnostics)
  then
    failwith
      (Printf.sprintf "%s missing expected machine diagnostic code %s" label
         expected_failure.diagnostic_code)

let parsed_target_name program =
  Cabol_common.Ast.string_of_compiler_target
    program.Cabol_common.Ast.environment.node.compiler_target

let assert_rendered_target label expected (rendered : Renderer.rendered_source) =
  let parsed = parse_rendered_source label rendered in
  let actual = parsed_target_name parsed in
  if not (String.equal actual expected) then
    failwith
      (Printf.sprintf "%s parsed target expected %s, got %s" label expected
         actual)

let assert_string_equal label expected actual =
  if not (String.equal expected actual) then
    failwith (Printf.sprintf "%s expected %S, got %S" label expected actual)

let assert_string_list_equal label expected actual =
  if expected <> actual then
    failwith
      (Printf.sprintf "%s expected [%s], got [%s]" label
         (String.concat ", " expected)
         (String.concat ", " actual))

let expected_picture_of_canonical_pic = function
  | None -> None
  | Some pic ->
      let prefix = "PIC " in
      let prefix_len = String.length prefix in
      if String.length pic >= prefix_len
         && String.sub pic 0 prefix_len = prefix
      then Some (String.sub pic prefix_len (String.length pic - prefix_len))
      else Some pic

let expected_ast_usage = function
  | Model.Usage_display -> None
  | Model.Usage_octet_vector -> Some Ast.OctetVector
  | Model.Usage_computational_x | Model.Usage_zk_field_element ->
      Some Ast.ComputationalX
  | Model.Usage_data -> Some Ast.Data

let option_usage_name = function
  | None -> "<none>"
  | Some usage -> Ast.string_of_usage usage

let rec find_data_descriptions name entries =
  entries
  |> List.concat_map (fun entry ->
         match entry.Ast.node with
         | Ast.DataDescription desc ->
             let nested = find_data_descriptions name desc.subordinates in
             if String.equal desc.name name then desc :: nested else nested
         | Ast.ConditionName _ -> [])

let linkage_entries (parsed : Ast.program) =
  parsed.data.node.linkage_records
  |> List.concat_map (fun (_record_name, _loc, entries) -> entries)

let entries_for_privacy_role (parsed : Ast.program) = function
  | Model.Public_entry_input -> linkage_entries parsed
  | Model.Public_ledger_output | Model.Public_ledger_snapshot ->
      parsed.data.node.ledger_storage
  | Model.Private_witness_input -> parsed.data.node.witness_storage
  | Model.Source_only | Model.Local_scratch -> parsed.data.node.working_storage
  | Model.Invalid_profile_fixture ->
      failwith "invalid-profile declarations cannot appear in positive source"

let assert_parsed_declaration_intent label parsed
    (declaration : Model.declaration) =
  let entries = entries_for_privacy_role parsed declaration.privacy_role in
  match find_data_descriptions declaration.source_name entries with
  | [ actual ] ->
      let expected_picture =
        expected_picture_of_canonical_pic declaration.canonical_pic
      in
      if actual.picture <> expected_picture then
        failwith
          (Printf.sprintf "%s declaration %s picture expected %s, got %s"
             label declaration.source_name
             (Option.value expected_picture ~default:"<none>")
             (Option.value actual.picture ~default:"<none>"));
      let expected_usage = expected_ast_usage declaration.canonical_usage in
      if actual.usage <> expected_usage then
        failwith
          (Printf.sprintf "%s declaration %s usage expected %s, got %s"
             label declaration.source_name
             (option_usage_name expected_usage)
             (option_usage_name actual.usage))
  | [] ->
      failwith
        (Printf.sprintf "%s missing declaration %s in expected storage section"
           label declaration.source_name)
  | _ :: _ :: _ ->
      failwith
        (Printf.sprintf "%s declaration %s parsed more than once in storage section"
           label declaration.source_name)

let model_source_name_by_compact label program compact_name =
  match
    List.find_opt
      (fun (declaration : Model.declaration) ->
        String.equal declaration.compact_name compact_name)
      (Model.program_declarations program)
  with
  | Some declaration -> declaration.source_name
  | None ->
      failwith
        (Printf.sprintf "%s model has no declaration for compact name %s"
           label compact_name)

let model_declaration_by_compact label program compact_name =
  match
    List.find_opt
      (fun (declaration : Model.declaration) ->
        String.equal declaration.compact_name compact_name)
      (Model.program_declarations program)
  with
  | Some declaration -> declaration
  | None ->
      failwith
        (Printf.sprintf "%s model has no declaration for compact name %s"
           label compact_name)

let expected_source_name_of_expr label program = function
  | Model.Expr_variable { compact_name; _ } ->
      model_source_name_by_compact label program compact_name
  | Model.Expr_bytes_hex _ -> "DOMAIN-SEPARATOR"
  | Model.Expr_integer { value; _ } -> string_of_int value
  | Model.Expr_length_of { expression_id; _ } ->
      failwith
        (Printf.sprintf
           "%s LENGTH OF expression %s is not supported by this identifier \
            roundtrip check"
           label expression_id)
  | Model.Expr_index_access { expression_id; _ } ->
      failwith
        (Printf.sprintf
           "%s indexed-access expression %s is not supported by this \
            identifier roundtrip check"
           label expression_id)
  | Model.Expr_binary_operation { expression_id; _ } ->
      failwith
        (Printf.sprintf
           "%s binary expression %s is not supported by this identifier \
            roundtrip check"
           label expression_id)
  | Model.Expr_intrinsic_call { expression_id; _ } ->
      failwith
        (Printf.sprintf
           "%s nested intrinsic expression %s is not supported by this \
            roundtrip check"
           label expression_id)

let assert_operand_identifier label expected = function
  | Ast.OpIdentifier actual -> assert_string_equal label expected actual
  | operand ->
      failwith
        (Printf.sprintf "%s expected identifier %s, got %s" label expected
           (Cabol_common.Ast_pp.show_operand operand))

let is_group_leaf_ledger_model model_program =
  String.equal model_program.Model.program_id
    "model:program:midnight:read-only-ledger-group-leaf"

let rec statement_has_persistent_hash_call (statement : Ast.statement) =
  match statement with
  | Ast.CallStmt { call_target = Ast.CallLiteral "PERSISTENT-HASH"; _ }
  | Ast.CallStmt { call_target = Ast.CallIdentifier "PERSISTENT-HASH"; _ } ->
      true
  | Ast.CallStmt _ -> false
  | Ast.IfStmt { then_stmts; else_stmts; _ } ->
      List.exists
        (fun stmt -> statement_has_persistent_hash_call stmt.Ast.node)
        then_stmts
      || Option.value
           (Option.map
              (List.exists (fun stmt ->
                   statement_has_persistent_hash_call stmt.Ast.node))
              else_stmts)
           ~default:false
  | Ast.EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists
        (fun (_when_value, stmts) ->
          List.exists
            (fun stmt -> statement_has_persistent_hash_call stmt.Ast.node)
            stmts)
        when_clauses
      || Option.value
           (Option.map
              (List.exists (fun stmt ->
                   statement_has_persistent_hash_call stmt.Ast.node))
              when_other)
           ~default:false
  | Ast.EvaluateMatchingStmt { arms; when_other; _ } ->
      List.exists
        (fun arm ->
          List.exists
            (fun stmt -> statement_has_persistent_hash_call stmt.Ast.node)
            arm.Ast.arm_stmts)
        arms
      || Option.value
           (Option.map
              (List.exists (fun stmt ->
                   statement_has_persistent_hash_call stmt.Ast.node))
              when_other)
           ~default:false
  | Ast.PerformStmt (Ast.PerformVarying { body; _ })
  | Ast.PerformStmt (Ast.PerformUntil { body; _ })
  | Ast.PerformStmt (Ast.PerformVaryingMap { body; _ }) ->
      List.exists
        (fun stmt -> statement_has_persistent_hash_call stmt.Ast.node)
        body
  | Ast.PerformStmt (Ast.PerformParagraph _ | Ast.PerformThru _)
  | Ast.MoveStmt _ | Ast.MoveDisclosureStmt _ | Ast.MoveCorresponding _
  | Ast.AddStmt _ | Ast.SubtractStmt _ | Ast.ComputeStmt _
  | Ast.InspectStmt _ | Ast.InspectReplacingStmt _ | Ast.ValidateStmt _
  | Ast.AssertStmt _ | Ast.RejectStmt _ | Ast.RejectTransactionStmt _
  | Ast.GobackStmt _ | Ast.AcceptStmt | Ast.DisplayStmt _ | Ast.StringStmt _
  | Ast.UnstringStmt _ | Ast.SetStmt _ | Ast.SearchStmt _ | Ast.ExitCircuitStmt
  | Ast.ExitPerformStmt | Ast.ContinueStmt ->
      false

let assert_midnight_disclosure_statement_intent label model_program
    model_statement actual_statement =
  match (model_statement, actual_statement.Ast.node) with
  | ( Model.Stmt_disclose
        {
          source =
            Model.Expr_intrinsic_call
              { intrinsic_name; arguments; semantic_domain; _ };
          target;
          _;
        },
      Ast.MoveDisclosureStmt
        ({ node = Ast.OpFunctionCall (actual_intrinsic, actual_args); _ }, dest)
    ) ->
      assert_string_equal (label ^ " intrinsic") intrinsic_name
        actual_intrinsic;
      if semantic_domain <> Model.Domain_byte_vector then
        failwith (label ^ " expected byte-vector hash result domain");
      let expected_args =
        List.map
          (expected_source_name_of_expr label model_program)
          arguments
      in
      let actual_args =
        List.map
          (function
            | Ast.OpIdentifier name -> name
            | operand ->
                failwith
                  (Printf.sprintf "%s expected identifier hash argument, got %s"
                     label (Cabol_common.Ast_pp.show_operand operand)))
          actual_args
      in
      assert_string_list_equal (label ^ " intrinsic arguments") expected_args
        actual_args;
      assert_operand_identifier (label ^ " disclosure target")
        (expected_source_name_of_expr label model_program target)
        dest
  | ( Model.Stmt_disclose
        { source = Model.Expr_variable source; target; _ },
      Ast.MoveDisclosureStmt
        ({ node = Ast.OpIdentifier actual_source; _ }, dest) ) ->
      assert_string_equal (label ^ " disclosure source")
        (model_source_name_by_compact label model_program source.compact_name)
        actual_source;
      assert_operand_identifier (label ^ " disclosure target")
        (expected_source_name_of_expr label model_program target)
        dest
  | Model.Stmt_disclose _, _ ->
      failwith (label ^ " expected parsed MOVE ... WITH DISCLOSURE")
  | _, _ -> failwith (label ^ " expected model disclosure statement")

let assert_midnight_return_statement_intent label model_program model_statement
    parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_return
        { value = Model.Expr_variable { compact_name = "account_nonce"; _ }; _ },
      Ast.GobackStmt (Some (Ast.OpQualified (field, record))) )
    when is_group_leaf_ledger_model model_program ->
      assert_string_equal (label ^ " qualified return field") "ACCOUNT-NONCE"
        field;
      assert_string_equal (label ^ " qualified return record") "ACCOUNT-STATE"
        record
  | ( Model.Stmt_return
        { value = Model.Expr_variable { compact_name = "account_nonce"; _ }; _ },
      Ast.GobackStmt (Some (Ast.OpQualifiedMulti (field, records))) )
    when is_group_leaf_ledger_model model_program ->
      assert_string_equal (label ^ " qualified return field") "ACCOUNT-NONCE"
        field;
      assert_string_list_equal (label ^ " qualified return records")
        [ "ACCOUNT-STATE" ] records
  | Model.Stmt_return { value; _ }, Ast.GobackStmt (Some operand) ->
      assert_operand_identifier (label ^ " return value")
        (expected_source_name_of_expr label model_program value)
        operand
  | Model.Stmt_return _, Ast.GobackStmt None ->
      failwith (label ^ " expected GOBACK RETURNING value")
  | Model.Stmt_return _, _ ->
      failwith (label ^ " expected parsed GOBACK RETURNING")
  | _, _ -> failwith (label ^ " expected model return statement")

let assert_midnight_call_statement_intent label model_program model_statement
    parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_call
        {
          target_name = expected_target;
          arguments = [];
          returning = Some (Model.Expr_variable returning);
          _;
        },
      Ast.CallStmt
        {
          call_target = Ast.CallLiteral actual_target;
          using_params = [];
          returning = Some actual_returning;
        } ) ->
      assert_string_equal (label ^ " witness call target") expected_target
        actual_target;
      assert_string_equal (label ^ " witness call returning")
        (model_source_name_by_compact label model_program returning.compact_name)
        actual_returning
  | Model.Stmt_call _, Ast.CallStmt _ ->
      failwith (label ^ " expected no-argument CALL literal with RETURNING")
  | Model.Stmt_call _, _ ->
      failwith (label ^ " expected parsed CALL")
  | _, _ -> failwith (label ^ " expected model CALL statement")

let assert_midnight_assignment_statement_intent label model_program model_statement
    parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_assign
        {
          source =
            Model.Expr_intrinsic_call
              { intrinsic_name; arguments; semantic_domain; _ };
          target;
          _;
          },
        Ast.MoveStmt
          ({ node = Ast.OpFunctionCall (actual_intrinsic, actual_args); _ }, dest)
      ) ->
        assert_string_equal (label ^ " assignment intrinsic") intrinsic_name
          actual_intrinsic;
        (match (intrinsic_name, semantic_domain) with
        | "PERSISTENT-HASH", Model.Domain_byte_vector
        | ( "IDENTITY",
            ( Model.Domain_boolean | Model.Domain_byte_vector
            | Model.Domain_field | Model.Domain_integer ) ) ->
            ()
        | _ ->
            failwith
              (Printf.sprintf
                 "%s unsupported generated assignment intrinsic %s/%s" label
                 intrinsic_name (Model.semantic_domain_name semantic_domain)));
        let expected_args =
          List.map (expected_source_name_of_expr label model_program) arguments
        in
      let actual_args =
        List.map
          (function
            | Ast.OpIdentifier name -> name
            | operand ->
                failwith
                  (Printf.sprintf
                     "%s expected identifier assignment argument, got %s" label
                     (Cabol_common.Ast_pp.show_operand operand)))
          actual_args
      in
      assert_string_list_equal (label ^ " assignment intrinsic arguments")
        expected_args actual_args;
      assert_operand_identifier (label ^ " assignment target")
        (expected_source_name_of_expr label model_program target)
        dest
  | ( Model.Stmt_assign
        {
          source = Model.Expr_variable source;
          target = Model.Expr_variable target;
          _;
        },
      Ast.MoveStmt ({ node = Ast.OpIdentifier actual_source; _ }, dest) ) ->
      assert_string_equal (label ^ " assignment source")
        (model_source_name_by_compact label model_program source.compact_name)
        actual_source;
      assert_operand_identifier (label ^ " assignment target")
        (model_source_name_by_compact label model_program target.compact_name)
        dest
  | Model.Stmt_assign _, Ast.MoveStmt _ ->
      failwith
        (label ^ " expected parsed MOVE FUNCTION or variable assignment")
  | Model.Stmt_assign _, _ ->
      failwith (label ^ " expected parsed MOVE assignment")
  | _, _ -> failwith (label ^ " expected model assignment statement")

let assert_midnight_slice_bytes_statement_intent label model_program
    model_statement parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_assign
        {
          source =
            Model.Expr_intrinsic_call
              {
                intrinsic_name = "SLICE-BYTES";
                arguments =
                  [
                    Model.Expr_integer { value = expected_start; _ };
                    Model.Expr_integer { value = expected_length; _ };
                    Model.Expr_variable source_value;
                  ];
                semantic_domain = Model.Domain_byte_vector;
                _;
              };
          target = Model.Expr_variable target;
          _;
        },
      Ast.MoveStmt
        ( { node =
              Ast.OpFunctionCall
                ( "SLICE-BYTES",
                  [
                    Ast.OpInteger actual_start;
                    Ast.OpInteger actual_length;
                    Ast.OpIdentifier actual_source;
                  ] );
            _ },
          dest ) ) ->
      if expected_start <> actual_start then
        failwith
          (Printf.sprintf "%s expected slice start %d, got %d" label
             expected_start actual_start);
      if expected_length <> actual_length then
        failwith
          (Printf.sprintf "%s expected slice length %d, got %d" label
             expected_length actual_length);
      assert_string_equal (label ^ " slice source")
        (model_source_name_by_compact label model_program
           source_value.compact_name)
        actual_source;
      assert_operand_identifier (label ^ " slice target")
        (model_source_name_by_compact label model_program target.compact_name)
        dest
  | Model.Stmt_assign _, Ast.MoveStmt _ ->
      failwith
        (label
       ^ " expected parsed MOVE FUNCTION SLICE-BYTES(integer, integer, \
          identifier)")
  | Model.Stmt_assign _, _ ->
      failwith (label ^ " expected parsed MOVE SLICE-BYTES assignment")
  | _, _ -> failwith (label ^ " expected model SLICE-BYTES assignment")

let assert_midnight_index_access_statement_intent label model_program
    model_statement parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_assign
        {
          source =
            Model.Expr_index_access
              {
                receiver = Model.Expr_variable receiver;
                index = Model.Expr_variable index;
                semantic_domain = Model.Domain_byte_vector;
                _;
              };
          target = Model.Expr_variable target;
          _;
        },
      Ast.MoveStmt
        ( { node =
              Ast.OpArrayAccess
                ( actual_receiver,
                  [ Ast.OpIdentifier actual_index ] );
            _ },
          dest ) ) ->
      assert_string_equal (label ^ " indexed receiver")
        (model_source_name_by_compact label model_program receiver.compact_name)
        actual_receiver;
      assert_string_equal (label ^ " indexed position")
        (model_source_name_by_compact label model_program index.compact_name)
        actual_index;
      assert_operand_identifier (label ^ " indexed target")
        (model_source_name_by_compact label model_program target.compact_name)
        dest
  | Model.Stmt_assign _, Ast.MoveStmt _ ->
      failwith
        (label ^ " expected parsed MOVE receiver(index) indexed assignment")
  | Model.Stmt_assign _, _ ->
      failwith (label ^ " expected parsed MOVE indexed assignment")
  | _, _ -> failwith (label ^ " expected model indexed assignment")

let assert_midnight_inspect_replacing_statement_intent label model_program
    model_statement parsed_statement =
  let expected_ast_mode = function
    | Model.Inspect_replace_all -> Ast.ReplacingAll
    | Model.Inspect_replace_first -> Ast.ReplacingFirst
    | Model.Inspect_replace_leading -> Ast.ReplacingLeading
  in
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_inspect_replacing
        {
          target = Model.Expr_variable target;
          mode;
          search = Model.Expr_variable search;
          replacement = Model.Expr_variable replacement;
          _;
        },
      Ast.InspectReplacingStmt
        {
          target = actual_target;
          replacing = actual_mode;
          search = Ast.OpIdentifier actual_search;
          replacement = Ast.OpIdentifier actual_replacement;
        } )
    when actual_mode = expected_ast_mode mode ->
      assert_string_equal (label ^ " INSPECT target")
        (model_source_name_by_compact label model_program target.compact_name)
        actual_target;
      assert_string_equal (label ^ " INSPECT search")
        (model_source_name_by_compact label model_program search.compact_name)
        actual_search;
      assert_string_equal (label ^ " INSPECT replacement")
        (model_source_name_by_compact label model_program
           replacement.compact_name)
        actual_replacement
  | Model.Stmt_inspect_replacing _, Ast.InspectReplacingStmt _ ->
      failwith
        (label
       ^ " expected INSPECT target REPLACING modeled mode identifier BY \
          identifier")
  | Model.Stmt_inspect_replacing _, _ ->
      failwith (label ^ " expected parsed INSPECT REPLACING statement")
  | _, _ -> failwith (label ^ " expected model INSPECT REPLACING statement")

let assert_midnight_inspect_tallying_statement_intent label model_program
    model_statement parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_inspect_tallying
        {
          target = Model.Expr_variable target;
          counter = Model.Expr_variable counter;
          search = Model.Expr_variable search;
          _;
        },
      Ast.InspectStmt
        {
          target = actual_target;
          tallying = actual_counter;
          for_what = Ast.InspectAll actual_search;
        } ) ->
      assert_string_equal (label ^ " INSPECT TALLYING target")
        (model_source_name_by_compact label model_program target.compact_name)
        actual_target;
      assert_string_equal (label ^ " INSPECT TALLYING counter")
        (model_source_name_by_compact label model_program counter.compact_name)
        actual_counter;
      assert_string_equal (label ^ " INSPECT TALLYING search")
        (model_source_name_by_compact label model_program search.compact_name)
        actual_search
  | Model.Stmt_inspect_tallying _, Ast.InspectStmt _ ->
      failwith
        (label
       ^ " expected INSPECT target TALLYING counter FOR ALL identifier")
  | Model.Stmt_inspect_tallying _, _ ->
      failwith (label ^ " expected parsed INSPECT TALLYING statement")
  | _, _ -> failwith (label ^ " expected model INSPECT TALLYING statement")

let assert_midnight_string_statement_intent label model_program model_statement
    parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_string_delimited_by_size
        {
          target = Model.Expr_variable target;
          sources = [ Model.Expr_variable left; Model.Expr_variable right ];
          _;
        },
      Ast.StringStmt
        {
          sources =
            [
              (Ast.OpIdentifier actual_left, Some Ast.DelimitedSize);
              (Ast.OpIdentifier actual_right, Some Ast.DelimitedSize);
            ];
          target = actual_target;
          string_pointer = None;
        } ) ->
      assert_string_equal (label ^ " STRING left source")
        (model_source_name_by_compact label model_program left.compact_name)
        actual_left;
      assert_string_equal (label ^ " STRING right source")
        (model_source_name_by_compact label model_program right.compact_name)
        actual_right;
      assert_string_equal (label ^ " STRING target")
        (model_source_name_by_compact label model_program target.compact_name)
        actual_target
  | Model.Stmt_string_delimited_by_size _, Ast.StringStmt _ ->
      failwith
        (label
       ^ " expected two identifier sources DELIMITED BY SIZE and no POINTER")
  | Model.Stmt_string_delimited_by_size _, _ ->
      failwith (label ^ " expected parsed STRING DELIMITED BY SIZE statement")
  | ( Model.Stmt_string_delimited_by_operand
        {
          target = Model.Expr_variable target;
          source = Model.Expr_variable source;
          delimiter = Model.Expr_variable delimiter;
          pointer = None;
          _;
        },
      Ast.StringStmt
        {
          sources =
            [
              ( Ast.OpIdentifier actual_source,
                Some (Ast.DelimitedBy (Ast.OpIdentifier actual_delimiter)) );
            ];
          target = actual_target;
          string_pointer = None;
        } ) ->
      assert_string_equal (label ^ " runtime STRING source")
        (model_source_name_by_compact label model_program source.compact_name)
        actual_source;
      assert_string_equal (label ^ " runtime STRING delimiter")
        (model_source_name_by_compact label model_program delimiter.compact_name)
        actual_delimiter;
      assert_string_equal (label ^ " runtime STRING target")
        (model_source_name_by_compact label model_program target.compact_name)
        actual_target
  | ( Model.Stmt_string_delimited_by_operand
        {
          target = Model.Expr_variable target;
          source = Model.Expr_variable source;
          delimiter = Model.Expr_variable delimiter;
          pointer = Some (Model.Expr_variable pointer);
          _;
        },
      Ast.StringStmt
        {
          sources =
            [
              ( Ast.OpIdentifier actual_source,
                Some (Ast.DelimitedBy (Ast.OpIdentifier actual_delimiter)) );
            ];
          target = actual_target;
          string_pointer = Some actual_pointer;
        } ) ->
      assert_string_equal (label ^ " runtime STRING source")
        (model_source_name_by_compact label model_program source.compact_name)
        actual_source;
      assert_string_equal (label ^ " runtime STRING delimiter")
        (model_source_name_by_compact label model_program delimiter.compact_name)
        actual_delimiter;
      assert_string_equal (label ^ " runtime STRING target")
        (model_source_name_by_compact label model_program target.compact_name)
        actual_target;
      assert_string_equal (label ^ " runtime STRING pointer")
        (model_source_name_by_compact label model_program pointer.compact_name)
        actual_pointer
  | Model.Stmt_string_delimited_by_operand _, Ast.StringStmt _ ->
      failwith
        (label
       ^ " expected one identifier source DELIMITED BY identifier and matching POINTER shape")
  | Model.Stmt_string_delimited_by_operand _, _ ->
      failwith
        (label ^ " expected parsed STRING DELIMITED BY operand statement")
  | _, _ -> failwith (label ^ " expected model STRING statement")

let assert_byte_operand_intent label model_program model_expression
    parsed_operand =
  match (model_expression, parsed_operand) with
  | Model.Expr_variable variable, Ast.OpIdentifier actual ->
      assert_string_equal label
        (model_source_name_by_compact label model_program variable.compact_name)
        actual
  | Model.Expr_bytes_hex { bytes_hex = "7c"; _ }, Ast.OpLiteral actual ->
      assert_string_equal label "|" actual
  | Model.Expr_bytes_hex _, Ast.OpLiteral _ ->
      failwith (label ^ " unsupported generated byte literal")
  | Model.Expr_variable _, _ ->
      failwith (label ^ " expected identifier byte operand")
  | Model.Expr_bytes_hex _, _ ->
      failwith (label ^ " expected literal byte operand")
  | _ ->
      failwith (label ^ " expected generated byte operand")

let assert_midnight_unstring_statement_intent label model_program
    model_statement parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_unstring_delimited_by_operand
        {
          source = Model.Expr_variable source;
          delimiter = Model.Expr_variable delimiter;
          targets =
            [
              Model.Expr_variable left_target;
              Model.Expr_variable right_target;
            ];
          pointer = None;
          _;
        },
      Ast.UnstringStmt
        {
          source = Ast.OpIdentifier actual_source;
          delimiters = [ Ast.OpIdentifier actual_delimiter ];
          targets = [ actual_left; actual_right ];
          unstring_pointer = None;
          tallying = None;
        } ) ->
      assert_string_equal (label ^ " UNSTRING source")
        (model_source_name_by_compact label model_program source.compact_name)
        actual_source;
      assert_string_equal (label ^ " UNSTRING delimiter")
        (model_source_name_by_compact label model_program delimiter.compact_name)
        actual_delimiter;
      assert_string_equal (label ^ " UNSTRING left target")
        (model_source_name_by_compact label model_program
           left_target.compact_name)
        actual_left;
      assert_string_equal (label ^ " UNSTRING right target")
        (model_source_name_by_compact label model_program
           right_target.compact_name)
        actual_right
  | ( Model.Stmt_unstring_delimited_by_operand
        {
          source = Model.Expr_variable source;
          delimiter;
          targets =
            [
              Model.Expr_variable left_target;
              Model.Expr_variable right_target;
            ];
          pointer = Some (Model.Expr_variable pointer);
          _;
        },
      Ast.UnstringStmt
        {
          source = Ast.OpIdentifier actual_source;
          delimiters = [ actual_delimiter ];
          targets = [ actual_left; actual_right ];
          unstring_pointer = Some actual_pointer;
          tallying = None;
        } ) ->
      assert_string_equal (label ^ " UNSTRING source")
        (model_source_name_by_compact label model_program source.compact_name)
        actual_source;
      assert_byte_operand_intent (label ^ " UNSTRING delimiter")
        model_program delimiter actual_delimiter;
      assert_string_equal (label ^ " UNSTRING left target")
        (model_source_name_by_compact label model_program
           left_target.compact_name)
        actual_left;
      assert_string_equal (label ^ " UNSTRING right target")
        (model_source_name_by_compact label model_program
           right_target.compact_name)
        actual_right;
      assert_string_equal (label ^ " UNSTRING pointer")
        (model_source_name_by_compact label model_program pointer.compact_name)
        actual_pointer
  | Model.Stmt_unstring_delimited_by_operand _, Ast.UnstringStmt _ ->
      failwith
        (label
       ^ " expected identifier source, byte delimiter, two targets, matching \
          POINTER shape, and no TALLYING")
  | Model.Stmt_unstring_delimited_by_operand _, _ ->
      failwith (label ^ " expected parsed UNSTRING DELIMITED BY statement")
  | _, _ -> failwith (label ^ " expected model UNSTRING statement")

let ast_operator_of_model = function
  | Model.Binary_add -> Ast.Add
  | Model.Binary_subtract -> Ast.Subtract
  | Model.Binary_multiply -> Ast.Multiply
  | Model.Binary_divide -> Ast.Divide

let rec assert_arithmetic_expression_intent label model_program model_expression
    parsed_expression =
  match (model_expression, parsed_expression.Ast.node) with
  | Model.Expr_integer { value = expected; _ }, Ast.AEOperand (Ast.OpInteger actual)
    when expected = actual ->
      ()
  | ( Model.Expr_length_of
        { receiver = Model.Expr_variable { compact_name; _ }; _ },
      Ast.AELengthOf actual ) ->
      assert_string_equal (label ^ " LENGTH OF receiver")
        (model_source_name_by_compact label model_program compact_name)
        actual
  | ( Model.Expr_variable { compact_name; _ },
      Ast.AEOperand (Ast.OpIdentifier actual) ) ->
      assert_string_equal (label ^ " variable")
        (model_source_name_by_compact label model_program compact_name)
        actual
  | Model.Expr_binary_operation { operator; left; right; _ },
    Ast.AEBinary (parsed_left, parsed_operator, parsed_right) ->
      let expected_operator = ast_operator_of_model operator in
      if parsed_operator <> expected_operator then
        failwith
          (Printf.sprintf "%s expected arithmetic operator %s, got %s" label
             (Model.binary_operator_source operator)
             (Cabol_common.Ast.string_of_arithmetic_op parsed_operator));
      assert_arithmetic_expression_intent (label ^ " left") model_program left
        parsed_left;
      assert_arithmetic_expression_intent (label ^ " right") model_program
        right parsed_right
  | _ ->
      failwith
        (Printf.sprintf "%s expected parsed arithmetic expression %s, got %s"
           label
           (match model_expression with
           | Model.Expr_integer { value; _ } -> string_of_int value
           | Model.Expr_length_of _ -> "LENGTH OF"
           | Model.Expr_binary_operation { operator; _ } ->
               "binary " ^ Model.binary_operator_source operator
           | Model.Expr_index_access _ -> "indexed read"
           | Model.Expr_bytes_hex _ -> "bytes"
           | Model.Expr_variable _ -> "variable"
           | Model.Expr_intrinsic_call { intrinsic_name; _ } -> intrinsic_name)
           (Cabol_common.Ast_pp.show_arithmetic_expr parsed_expression.Ast.node))

let assert_midnight_constant_arithmetic_statement_intent label model_program
    model_statement parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_assign
        { target = Model.Expr_variable target; source; _ },
      Ast.ComputeStmt
        {
          dest;
          extra_dests = [];
          expr;
          on_size_error = None;
          not_on_size_error = None;
        } ) ->
      assert_string_equal (label ^ " compute target")
        (model_source_name_by_compact label model_program target.compact_name)
        dest;
      assert_arithmetic_expression_intent label model_program source expr
  | Model.Stmt_assign _, Ast.ComputeStmt _ ->
      failwith
        (label
       ^ " expected handler-free single-target COMPUTE for constant arithmetic")
  | Model.Stmt_assign _, _ ->
      failwith (label ^ " expected parsed COMPUTE assignment")
  | _, _ -> failwith (label ^ " expected model assignment statement")

let assert_midnight_length_of_statement_intent label model_program
    model_statement parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_assign
        {
          target = Model.Expr_variable target;
          source = (Model.Expr_length_of _ as source);
          _;
        },
      Ast.ComputeStmt
        {
          dest;
          extra_dests = [];
          expr;
          on_size_error = None;
          not_on_size_error = None;
        } ) ->
      assert_string_equal (label ^ " length target")
        (model_source_name_by_compact label model_program target.compact_name)
        dest;
      assert_arithmetic_expression_intent label model_program
        source expr
  | Model.Stmt_assign _, Ast.ComputeStmt _ ->
      failwith
        (label ^ " expected handler-free single-target COMPUTE for LENGTH OF")
  | Model.Stmt_assign _, _ ->
      failwith (label ^ " expected parsed COMPUTE LENGTH OF assignment")
  | _, _ -> failwith (label ^ " expected model assignment statement")

let assert_midnight_lowering label model_entry parsed =
  let ir = Cabol_midnight.Midnight_ir.lower_program parsed in
  (match ir.diagnostics with
  | [] -> ()
  | diagnostics ->
      failwith
        (Printf.sprintf "%s expected no Midnight IR diagnostics, got [%s]" label
           (String.concat ", "
              (List.map
                 (fun (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) ->
                   diagnostic.code)
                 diagnostics))));
  match ir.circuits with
  | [ circuit ] ->
      assert_string_equal (label ^ " lowered circuit name")
        model_entry.Model.source_name circuit.source_name;
      assert_string_list_equal (label ^ " lowered public args")
        (List.map
           (fun (declaration : Model.declaration) -> declaration.compact_name)
           model_entry.public_arguments)
        (List.map
           (fun (declaration : Cabol_midnight.Midnight_ir.declaration) ->
             declaration.compact_name)
           circuit.public_args);
      (ir, circuit)
  | circuits ->
      failwith
        (Printf.sprintf "%s expected one lowered circuit, got %d" label
           (List.length circuits))

let assert_midnight_disclosed_write_ir label model_program model_statement ir
    circuit =
  match model_statement with
  | Model.Stmt_disclose
      {
        source = Model.Expr_variable { compact_name = expected_source; _ };
        target = Model.Expr_variable { compact_name = expected_target; _ };
        _;
      } ->
      let expected_source_name =
        model_source_name_by_compact label model_program expected_source
      in
      let expected_target_name =
        model_source_name_by_compact label model_program expected_target
      in
      let matching_declarations =
        ir.Cabol_midnight.Midnight_ir.declarations
        |> List.filter
             (fun (declaration : Cabol_midnight.Midnight_ir.declaration) ->
               String.equal declaration.compact_name expected_target)
      in
      (match matching_declarations with
      | [ declaration ] ->
          if
            declaration.storage <> Cabol_midnight.Midnight_ir.Ledger
          then
            failwith
              (Printf.sprintf
                 "%s expected %s to lower as ledger storage, got %s" label
                 expected_target
                 (Cabol_midnight.Midnight_ir.storage_to_string
                    declaration.storage))
      | declarations ->
          failwith
            (Printf.sprintf "%s expected one lowered declaration for %s, got %d"
               label expected_target (List.length declarations)));
      let non_exit_body =
        circuit.Cabol_midnight.Midnight_ir.body
        |> List.filter (function
             | Cabol_midnight.Midnight_ir.ExitCircuit _ -> false
             | _ -> true)
      in
      (match non_exit_body with
      | [
          Cabol_midnight.Midnight_ir.Assign
            { source; target; disclosure = true; _ };
        ] ->
          assert_string_equal (label ^ " disclosed write source")
            expected_source_name source.source;
          assert_string_equal (label ^ " disclosed write source compact")
            expected_source source.compact;
          assert_string_equal (label ^ " disclosed write target")
            expected_target_name target.source;
          assert_string_equal (label ^ " disclosed write target compact")
            expected_target target.compact
      | [
          Cabol_midnight.Midnight_ir.Assign { disclosure = false; _ };
        ] ->
          failwith (label ^ " expected disclosed ledger write assignment")
      | body ->
          failwith
            (Printf.sprintf
               "%s expected one lowered disclosed assignment, got %d \
                non-exit statements"
               label (List.length body)))
  | Model.Stmt_disclose _ ->
      failwith (label ^ " expected variable disclosure model")
  | _ -> failwith (label ^ " expected disclosure model")

let assert_selector_equals_one_condition label model_program condition
    parsed_condition =
  match (condition, parsed_condition.Ast.node) with
  | ( Model.Expr_intrinsic_call
        {
          intrinsic_name = "EQUAL";
          arguments =
            [
              Model.Expr_variable selector;
              Model.Expr_integer { value = 1; _ };
            ];
          semantic_domain = Model.Domain_boolean;
          _;
        },
      Ast.CondCompare
        ( { node = Ast.AEOperand (Ast.OpIdentifier actual_selector); _ },
          Ast.Equal,
          { node = Ast.AEOperand (Ast.OpInteger 1); _ } ) ) ->
      assert_string_equal (label ^ " branch selector")
        (model_source_name_by_compact label model_program selector.compact_name)
        actual_selector
  | Model.Expr_intrinsic_call _, Ast.CondCompare _ ->
      failwith (label ^ " expected SELECTOR EQUAL 1 parsed condition")
  | Model.Expr_intrinsic_call _, _ ->
      failwith (label ^ " expected parsed IF comparison condition")
  | _, _ -> failwith (label ^ " expected modeled branch condition")

let assert_boolean_binary_scalar_operand label model_program model_expression
    parsed_expression =
  match (model_expression, parsed_expression.Ast.node) with
  | ( Model.Expr_variable { compact_name; _ },
      Ast.AEOperand (Ast.OpIdentifier actual) ) ->
      assert_string_equal (label ^ " variable")
        (model_source_name_by_compact label model_program compact_name)
        actual
  | Model.Expr_integer { value = expected; _ }, Ast.AEOperand (Ast.OpInteger actual)
    when expected = actual ->
      ()
  | _ ->
      failwith
        (Printf.sprintf "%s expected scalar Boolean-condition operand, got %s"
           label
           (Cabol_common.Ast_pp.show_arithmetic_expr parsed_expression.Ast.node))

let rec assert_boolean_binary_condition_intent label model_program condition
    parsed_condition =
  match (condition, parsed_condition.Ast.node) with
  | ( Model.Expr_intrinsic_call
        {
          intrinsic_name = "EQUAL";
          arguments = [ left; right ];
          semantic_domain = Model.Domain_boolean;
          _;
        },
      Ast.CondCompare (parsed_left, Ast.Equal, parsed_right) ) ->
      assert_boolean_binary_scalar_operand (label ^ " equal left")
        model_program left parsed_left;
      assert_boolean_binary_scalar_operand (label ^ " equal right")
        model_program right parsed_right
  | ( Model.Expr_intrinsic_call
        {
          intrinsic_name = "GREATER-THAN";
          arguments = [ left; right ];
          semantic_domain = Model.Domain_boolean;
          _;
        },
      Ast.CondCompare (parsed_left, Ast.GreaterThan, parsed_right) ) ->
      assert_boolean_binary_scalar_operand (label ^ " greater-than left")
        model_program left parsed_left;
      assert_boolean_binary_scalar_operand (label ^ " greater-than right")
        model_program right parsed_right
  | ( Model.Expr_intrinsic_call
        {
          intrinsic_name = "AND";
          arguments = [ left; right ];
          semantic_domain = Model.Domain_boolean;
          _;
        },
      Ast.CondAnd (parsed_left, parsed_right) ) ->
      assert_boolean_binary_condition_intent (label ^ " AND left")
        model_program left parsed_left;
      assert_boolean_binary_condition_intent (label ^ " AND right")
        model_program right parsed_right
  | ( Model.Expr_intrinsic_call
        {
          intrinsic_name = "OR";
          arguments = [ left; right ];
          semantic_domain = Model.Domain_boolean;
          _;
        },
      Ast.CondOr (parsed_left, parsed_right) ) ->
      assert_boolean_binary_condition_intent (label ^ " OR left")
        model_program left parsed_left;
      assert_boolean_binary_condition_intent (label ^ " OR right")
        model_program right parsed_right
  | Model.Expr_intrinsic_call { intrinsic_name; _ }, _ ->
      failwith
        (Printf.sprintf "%s expected parsed Boolean condition for %s" label
           intrinsic_name)
  | _ -> failwith (label ^ " expected modeled Boolean condition")

let assert_midnight_boolean_binary_if_statement_intent label model_program
    model_statement parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_if
        {
          condition;
          then_statements = [ then_statement ];
          else_statements = [ else_statement ];
          _;
        },
      Ast.IfStmt
        {
          condition = parsed_condition;
          then_stmts = [ parsed_then ];
          else_stmts = Some [ parsed_else ];
        } ) ->
      assert_boolean_binary_condition_intent label model_program condition
        parsed_condition;
      assert_midnight_return_statement_intent (label ^ " THEN branch")
        model_program then_statement parsed_then;
      assert_midnight_return_statement_intent (label ^ " ELSE branch")
        model_program else_statement parsed_else
  | Model.Stmt_if _, Ast.IfStmt _ ->
      failwith
        (label ^ " expected IF with one THEN return and one ELSE return")
  | Model.Stmt_if _, _ ->
      failwith (label ^ " expected parsed IF statement")
  | _, _ -> failwith (label ^ " expected model IF statement")

let assert_midnight_branch_if_statement_intent label model_program
    model_statement parsed_statement =
  match (model_statement, parsed_statement.Ast.node) with
  | ( Model.Stmt_if
        {
          condition;
          then_statements = [ then_statement ];
          else_statements = [ else_statement ];
          _;
        },
      Ast.IfStmt
        {
          condition = parsed_condition;
          then_stmts = [ parsed_then ];
          else_stmts = Some [ parsed_else ];
        } ) ->
      assert_selector_equals_one_condition label model_program condition
        parsed_condition;
      assert_midnight_disclosure_statement_intent (label ^ " THEN branch")
        model_program then_statement parsed_then;
      assert_midnight_disclosure_statement_intent (label ^ " ELSE branch")
        model_program else_statement parsed_else
  | Model.Stmt_if _, Ast.IfStmt _ ->
      failwith
        (label
       ^ " expected IF with one THEN disclosure and one ELSE disclosure")
  | Model.Stmt_if _, _ ->
      failwith (label ^ " expected parsed IF statement")
  | _, _ -> failwith (label ^ " expected model IF statement")

let assert_midnight_branch_arm_ir label model_program model_statement body =
  match (model_statement, body) with
  | ( Model.Stmt_disclose
        {
          source = Model.Expr_variable { compact_name = expected_source; _ };
          target = Model.Expr_variable { compact_name = expected_target; _ };
          _;
        },
      [
        Cabol_midnight.Midnight_ir.Assign
          { source; target; disclosure = true; _ };
      ] ) ->
      assert_string_equal (label ^ " disclosed source")
        (model_source_name_by_compact label model_program expected_source)
        source.source;
      assert_string_equal (label ^ " disclosed source compact")
        expected_source source.compact;
      assert_string_equal (label ^ " disclosed target")
        (model_source_name_by_compact label model_program expected_target)
        target.source;
      assert_string_equal (label ^ " disclosed target compact")
        expected_target target.compact
  | Model.Stmt_disclose _, [ Cabol_midnight.Midnight_ir.Assign _ ] ->
      failwith (label ^ " expected disclosed ledger assignment")
  | Model.Stmt_disclose _, body ->
      failwith
        (Printf.sprintf "%s expected one disclosed branch assignment, got %d"
           label (List.length body))
  | _ -> failwith (label ^ " expected disclosure branch model")

let assert_midnight_branch_field_ledger_write_ir label model_program
    model_entry model_statement parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  let expected_target =
    match
      List.filter
        (fun (declaration : Model.declaration) ->
          declaration.privacy_role = Model.Public_ledger_output)
        model_program.Model.declarations
    with
    | [ declaration ] -> declaration.compact_name
    | declarations ->
        failwith
          (Printf.sprintf
             "%s expected one model public ledger output, got %d" label
             (List.length declarations))
  in
  let matching_declarations =
    ir.Cabol_midnight.Midnight_ir.declarations
    |> List.filter
         (fun (declaration : Cabol_midnight.Midnight_ir.declaration) ->
           String.equal declaration.compact_name expected_target)
  in
  (match matching_declarations with
  | [ declaration ]
    when declaration.storage = Cabol_midnight.Midnight_ir.Ledger ->
      ()
  | [ declaration ] ->
      failwith
        (Printf.sprintf
           "%s expected %s to lower as ledger storage, got %s" label
           expected_target
           (Cabol_midnight.Midnight_ir.storage_to_string declaration.storage))
  | declarations ->
      failwith
        (Printf.sprintf "%s expected one lowered %s, got %d" label
           expected_target (List.length declarations)));
  match (model_statement, circuit.Cabol_midnight.Midnight_ir.body) with
  | ( Model.Stmt_if
        {
          then_statements = [ then_statement ];
          else_statements = [ else_statement ];
          _;
        },
      [
        Cabol_midnight.Midnight_ir.If
          { condition; then_body; else_body; _ };
        Cabol_midnight.Midnight_ir.ExitCircuit _;
      ] ) ->
      assert_string_equal (label ^ " lowered branch condition compact")
        "selector == 1" condition.compact;
      assert_midnight_branch_arm_ir (label ^ " lowered THEN branch")
        model_program then_statement then_body;
      assert_midnight_branch_arm_ir (label ^ " lowered ELSE branch")
        model_program else_statement else_body
  | Model.Stmt_if _, body ->
      failwith
        (Printf.sprintf
           "%s expected one lowered IF followed by EXIT-CIRCUIT, got %d \
            statements"
           label (List.length body))
  | _ -> failwith (label ^ " expected model IF statement")

let assert_midnight_witness_hash_ir label _model_program model_entry call_statement
    assign_statement disclose_statement parsed =
  let _ir, circuit = assert_midnight_lowering label model_entry parsed in
  match (call_statement, assign_statement, disclose_statement, circuit.body) with
  | ( Model.Stmt_call
        {
          target_name = expected_call_target;
          returning = Some (Model.Expr_variable returning);
          _;
        },
      Model.Stmt_assign
        {
          source = Model.Expr_intrinsic_call { intrinsic_name; _ };
          target = Model.Expr_variable assign_target;
          _;
        },
      Model.Stmt_disclose
        {
          source = Model.Expr_variable disclosure_source;
          target = Model.Expr_variable disclosure_target;
          _;
        },
      [
        Cabol_midnight.Midnight_ir.HostCall host_call;
        Cabol_midnight.Midnight_ir.Assign hash_assign;
        Cabol_midnight.Midnight_ir.Assign ledger_assign;
        Cabol_midnight.Midnight_ir.ExitCircuit _;
      ] ) ->
      assert_string_equal (label ^ " lowered witness call target")
        expected_call_target host_call.target;
      assert_string_equal (label ^ " lowered witness call compact")
        "get_local_witness" host_call.compact_target;
      if host_call.args <> [] then
        failwith (label ^ " expected no witness call arguments");
      (match host_call.returning with
      | Some returning_expr ->
          assert_string_equal (label ^ " lowered witness returning compact")
            returning.compact_name returning_expr.compact
      | None -> failwith (label ^ " expected witness call returning value"));
      assert_string_equal (label ^ " lowered hash assignment target")
        assign_target.compact_name hash_assign.target.compact;
      if hash_assign.disclosure then
        failwith (label ^ " expected private hash assignment without disclosure");
      if
        not
          (String.equal intrinsic_name "PERSISTENT-HASH"
          && String.contains hash_assign.source.source '(')
      then
        failwith (label ^ " expected lowered persistent hash assignment source");
      assert_string_equal (label ^ " lowered disclosure source")
        disclosure_source.compact_name ledger_assign.source.compact;
      assert_string_equal (label ^ " lowered disclosure target")
        disclosure_target.compact_name ledger_assign.target.compact;
      if not ledger_assign.disclosure then
        failwith (label ^ " expected disclosed ledger assignment")
    | _ ->
        failwith
          (Printf.sprintf
             "%s expected HostCall, hash Assign, disclosed Assign, EXIT-CIRCUIT \
              in lowered witness body"
             label)

let expected_midnight_return_type label (declaration : Model.declaration) =
  match declaration.semantic_domain with
  | Model.Domain_integer -> "Uint<64>"
  | Model.Domain_boolean -> "Boolean"
  | Model.Domain_field -> "Field"
  | Model.Domain_byte_vector | Model.Domain_bytes -> (
      match Model.parse_pic_x_width declaration.canonical_pic with
      | Some width -> Printf.sprintf "Bytes<%d>" width
      | None ->
          failwith
            (Printf.sprintf
               "%s expected byte-vector declaration %s to carry PIC X(N)"
               label declaration.compact_name))
  | Model.Domain_data -> "Data"
  | Model.Domain_map | Model.Domain_invalid_profile ->
      failwith
        (Printf.sprintf "%s unsupported return declaration domain %s" label
           (Model.semantic_domain_name declaration.semantic_domain))

let assert_midnight_boolean_binary_return_arm_ir label model_program
    model_statement body =
  match (model_statement, body) with
  | ( Model.Stmt_return
        { value = Model.Expr_variable { compact_name = expected; _ }; _ },
      [
        Cabol_midnight.Midnight_ir.Return { value; value_type; _ };
      ] ) ->
      let declaration = model_declaration_by_compact label model_program expected in
      assert_string_equal (label ^ " returned source")
        (model_source_name_by_compact label model_program expected)
        value.source;
      assert_string_equal (label ^ " returned compact") expected value.compact;
      assert_string_equal (label ^ " return type")
        (expected_midnight_return_type label declaration)
        value_type
  | Model.Stmt_return _, body ->
      failwith
        (Printf.sprintf "%s expected one lowered return arm, got %d" label
           (List.length body))
  | _ -> failwith (label ^ " expected return branch model")

let assert_midnight_boolean_binary_branch_ir label model_program model_entry
    model_statement parsed =
  let _ir, circuit = assert_midnight_lowering label model_entry parsed in
  assert_string_equal (label ^ " lowered return type") "Uint<64>"
    circuit.Cabol_midnight.Midnight_ir.return_type;
  match (model_statement, circuit.Cabol_midnight.Midnight_ir.body) with
  | ( Model.Stmt_if
        {
          then_statements = [ then_statement ];
          else_statements = [ else_statement ];
          _;
        },
      [
        Cabol_midnight.Midnight_ir.If
          { condition; then_body; else_body; _ };
      ] ) ->
      if
        not
          (contains_substring "&&" condition.compact
          && contains_substring "||" condition.compact)
      then
        failwith
          (Printf.sprintf "%s expected lowered Boolean AND/OR condition, got %s"
             label condition.compact);
      assert_midnight_boolean_binary_return_arm_ir
        (label ^ " lowered THEN branch") model_program then_statement then_body;
      assert_midnight_boolean_binary_return_arm_ir
        (label ^ " lowered ELSE branch") model_program else_statement else_body
  | Model.Stmt_if _, body ->
      failwith
        (Printf.sprintf "%s expected one lowered IF, got %d statements" label
           (List.length body))
  | _ -> failwith (label ^ " expected model IF statement")

let assert_midnight_field_equality_branch_ir label model_program model_entry
    model_statement parsed =
  let _ir, circuit = assert_midnight_lowering label model_entry parsed in
  assert_string_equal (label ^ " lowered return type") "Field"
    circuit.Cabol_midnight.Midnight_ir.return_type;
  match (model_statement, circuit.Cabol_midnight.Midnight_ir.body) with
  | ( Model.Stmt_if
        {
          then_statements = [ then_statement ];
          else_statements = [ else_statement ];
          _;
        },
      [
        Cabol_midnight.Midnight_ir.If
          { condition; then_body; else_body; _ };
      ] ) ->
      if
        not
          (contains_substring "left_field" condition.compact
          && contains_substring "right_field" condition.compact
          && contains_substring "==" condition.compact)
      then
        failwith
          (Printf.sprintf "%s expected lowered Field equality, got %s" label
             condition.compact);
      assert_midnight_boolean_binary_return_arm_ir
        (label ^ " lowered THEN branch") model_program then_statement then_body;
      assert_midnight_boolean_binary_return_arm_ir
        (label ^ " lowered ELSE branch") model_program else_statement else_body
  | Model.Stmt_if _, body ->
      failwith
        (Printf.sprintf "%s expected one lowered IF, got %d statements" label
           (List.length body))
  | _ -> failwith (label ^ " expected model IF statement")

let assert_midnight_identity_ir label model_program model_entry
    assign_statement return_statement parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  match (assign_statement, return_statement, circuit.body) with
  | ( Model.Stmt_assign
        {
          source =
            Model.Expr_intrinsic_call
              {
                intrinsic_name = "IDENTITY";
                arguments = [ Model.Expr_variable source_arg ];
                semantic_domain;
                _;
              };
          target = Model.Expr_variable target;
          _;
        },
      Model.Stmt_return
        { value = Model.Expr_variable returned_value; _ },
      [
        Cabol_midnight.Midnight_ir.Assign assign;
        Cabol_midnight.Midnight_ir.Return return_;
      ] ) ->
      let expected_source =
        model_source_name_by_compact label model_program source_arg.compact_name
      in
      let expected_target =
        model_source_name_by_compact label model_program target.compact_name
      in
      let source_declaration =
        model_declaration_by_compact label model_program source_arg.compact_name
      in
      let target_declaration =
        model_declaration_by_compact label model_program target.compact_name
      in
      let expected_type =
        expected_midnight_return_type label target_declaration
      in
      if source_declaration.semantic_domain <> semantic_domain then
        failwith
          (Printf.sprintf
             "%s identity source domain %s must match intrinsic domain %s"
             label
             (Model.semantic_domain_name source_declaration.semantic_domain)
             (Model.semantic_domain_name semantic_domain));
      if target_declaration.semantic_domain <> semantic_domain then
        failwith
          (Printf.sprintf
             "%s identity target domain %s must match intrinsic domain %s"
             label
             (Model.semantic_domain_name target_declaration.semantic_domain)
             (Model.semantic_domain_name semantic_domain));
      if not (String.equal target.compact_name returned_value.compact_name) then
        failwith
          (Printf.sprintf
             "%s identity assignment target %s must match returned value %s"
             label target.compact_name returned_value.compact_name);
      let matching_declarations =
        ir.Cabol_midnight.Midnight_ir.declarations
        |> List.filter
             (fun (declaration : Cabol_midnight.Midnight_ir.declaration) ->
               String.equal declaration.compact_name target.compact_name)
      in
      (match matching_declarations with
      | [ declaration ] ->
          if declaration.storage <> Cabol_midnight.Midnight_ir.Working then
            failwith
              (Printf.sprintf
                 "%s expected %s to lower as working storage, got %s" label
                 target.compact_name
                 (Cabol_midnight.Midnight_ir.storage_to_string
                    declaration.storage))
      | declarations ->
          failwith
            (Printf.sprintf "%s expected one lowered declaration for %s, got %d"
               label target.compact_name (List.length declarations)));
      if assign.disclosure then
        failwith (label ^ " expected identity assignment without disclosure");
      assert_string_equal (label ^ " identity assignment target")
        expected_target assign.target.source;
      assert_string_equal (label ^ " identity assignment target compact")
        target.compact_name assign.target.compact;
      assert_contains_text (label ^ " identity assignment source")
        "FUNCTION IDENTITY" assign.source.source;
      assert_contains_text (label ^ " identity assignment source argument")
        expected_source assign.source.source;
      assert_string_equal (label ^ " identity assignment source compact")
        (Printf.sprintf "identity<%s>(%s)" expected_type source_arg.compact_name)
        assign.source.compact;
      assert_string_equal (label ^ " identity return type") expected_type
        circuit.Cabol_midnight.Midnight_ir.return_type;
      assert_string_equal (label ^ " identity return source") expected_target
        return_.value.source;
      assert_string_equal (label ^ " identity return compact") target.compact_name
        return_.value.compact;
      assert_string_equal (label ^ " identity return value type") expected_type
        return_.value_type
  | _ ->
      failwith
        (Printf.sprintf
           "%s expected non-disclosed identity Assign followed by Return"
           label)

let assert_midnight_read_only_ledger_ir label model_program model_statement ir
    circuit =
  match model_statement with
  | Model.Stmt_return
      { value = Model.Expr_variable { compact_name = expected_compact; _ }; _ }
    ->
      let expected_source =
        model_source_name_by_compact label model_program expected_compact
      in
      let expected_return_source =
        if
          is_group_leaf_ledger_model model_program
          && String.equal expected_compact "account_nonce"
        then "ACCOUNT-NONCE OF ACCOUNT-STATE"
        else expected_source
      in
      let model_declaration =
        model_declaration_by_compact label model_program expected_compact
      in
      let expected_return_type =
        expected_midnight_return_type label model_declaration
      in
      let matching_declarations =
        ir.Cabol_midnight.Midnight_ir.declarations
        |> List.filter
             (fun (declaration : Cabol_midnight.Midnight_ir.declaration) ->
               String.equal declaration.compact_name expected_compact)
      in
      (match matching_declarations with
      | [ declaration ] ->
          if
            declaration.storage <> Cabol_midnight.Midnight_ir.Ledger
          then
            failwith
              (Printf.sprintf
                 "%s expected %s to lower as ledger storage, got %s" label
                 expected_compact
                 (Cabol_midnight.Midnight_ir.storage_to_string
                    declaration.storage))
      | declarations ->
          failwith
            (Printf.sprintf "%s expected one lowered declaration for %s, got %d"
               label expected_compact (List.length declarations)));
      assert_string_equal (label ^ " read-only return type")
        expected_return_type circuit.Cabol_midnight.Midnight_ir.return_type;
      (match circuit.body with
      | [ Cabol_midnight.Midnight_ir.Return { value; value_type; _ } ] ->
          assert_string_equal (label ^ " return source") expected_return_source
            value.source;
          assert_string_equal (label ^ " return compact") expected_compact
            value.compact;
          assert_string_equal (label ^ " return value type")
            expected_return_type value_type
      | body ->
          failwith
            (Printf.sprintf
               "%s expected one lowered return statement, got %d statements"
               label (List.length body)))
  | Model.Stmt_return _ ->
      failwith (label ^ " expected variable return model")
  | _ -> failwith (label ^ " expected return model")

let assert_midnight_fixed_byte_constant_ir label model_program model_statement ir
    circuit =
  match model_statement with
  | Model.Stmt_return
      { value = Model.Expr_variable { compact_name = expected_compact; _ }; _ }
    ->
      let expected_source =
        model_source_name_by_compact label model_program expected_compact
      in
      let matching_declarations =
        ir.Cabol_midnight.Midnight_ir.declarations
        |> List.filter
             (fun (declaration : Cabol_midnight.Midnight_ir.declaration) ->
               String.equal declaration.compact_name expected_compact)
      in
      (match matching_declarations with
      | [ declaration ] ->
          if declaration.storage <> Cabol_midnight.Midnight_ir.Working then
            failwith
              (Printf.sprintf
                 "%s expected %s to lower as working storage, got %s" label
                 expected_compact
                 (Cabol_midnight.Midnight_ir.storage_to_string
                    declaration.storage));
          (match declaration.value with
          | Some (Ast.OpLiteral "HELLO") -> ()
          | Some operand ->
              failwith
                (Printf.sprintf
                   "%s expected HELLO literal initializer, got %s" label
                   (Cabol_common.Ast_pp.show_operand operand))
          | None ->
              failwith (label ^ " expected fixed byte initializer"))
      | declarations ->
          failwith
            (Printf.sprintf "%s expected one lowered declaration for %s, got %d"
               label expected_compact (List.length declarations)));
      assert_string_equal (label ^ " byte constant return type") "Bytes<5>"
        circuit.Cabol_midnight.Midnight_ir.return_type;
      (match circuit.body with
      | [ Cabol_midnight.Midnight_ir.Return { value; value_type; _ } ] ->
          assert_string_equal (label ^ " return source") expected_source
            value.source;
          assert_string_equal (label ^ " return compact") expected_compact
            value.compact;
          assert_string_equal (label ^ " return value type") "Bytes<5>"
            value_type
      | body ->
          failwith
            (Printf.sprintf
               "%s expected one lowered byte return statement, got %d \
                statements"
               label (List.length body)))
  | Model.Stmt_return _ ->
      failwith (label ^ " expected variable return model")
  | _ -> failwith (label ^ " expected return model")

let assert_midnight_boolean_value_constant_ir label model_program model_statement ir
    circuit =
  match model_statement with
  | Model.Stmt_return
      { value = Model.Expr_variable { compact_name = expected_compact; _ }; _ }
    ->
      let expected_source =
        model_source_name_by_compact label model_program expected_compact
      in
      let matching_declarations =
        ir.Cabol_midnight.Midnight_ir.declarations
        |> List.filter
             (fun (declaration : Cabol_midnight.Midnight_ir.declaration) ->
               String.equal declaration.compact_name expected_compact)
      in
      (match matching_declarations with
      | [ declaration ] ->
          if declaration.storage <> Cabol_midnight.Midnight_ir.Working then
            failwith
              (Printf.sprintf
                 "%s expected %s to lower as working storage, got %s" label
                 expected_compact
                 (Cabol_midnight.Midnight_ir.storage_to_string
                    declaration.storage));
          (match declaration.value with
          | Some (Ast.OpBool true) -> ()
          | Some operand ->
              failwith
                (Printf.sprintf
                   "%s expected TRUE Boolean initializer, got %s" label
                   (Cabol_common.Ast_pp.show_operand operand))
          | None ->
              failwith (label ^ " expected Boolean initializer"))
      | declarations ->
          failwith
            (Printf.sprintf "%s expected one lowered declaration for %s, got %d"
               label expected_compact (List.length declarations)));
      assert_string_equal (label ^ " Boolean constant return type") "Boolean"
        circuit.Cabol_midnight.Midnight_ir.return_type;
      (match circuit.body with
      | [ Cabol_midnight.Midnight_ir.Return { value; value_type; _ } ] ->
          assert_string_equal (label ^ " return source") expected_source
            value.source;
          assert_string_equal (label ^ " return compact") expected_compact
            value.compact;
          assert_string_equal (label ^ " return value type") "Boolean"
            value_type
      | body ->
          failwith
            (Printf.sprintf
               "%s expected one lowered Boolean return statement, got %d \
                statements"
               label (List.length body)))
  | Model.Stmt_return _ ->
      failwith (label ^ " expected variable return model")
  | _ -> failwith (label ^ " expected return model")

let assert_midnight_field_constant_ir label model_program model_statement ir
    circuit =
  match model_statement with
  | Model.Stmt_return
      { value = Model.Expr_variable { compact_name = expected_compact; _ }; _ }
    ->
      let expected_source =
        model_source_name_by_compact label model_program expected_compact
      in
      let matching_declarations =
        ir.Cabol_midnight.Midnight_ir.declarations
        |> List.filter
             (fun (declaration : Cabol_midnight.Midnight_ir.declaration) ->
               String.equal declaration.compact_name expected_compact)
      in
      (match matching_declarations with
      | [ declaration ] ->
          if declaration.storage <> Cabol_midnight.Midnight_ir.Working then
            failwith
              (Printf.sprintf
                 "%s expected %s to lower as working storage, got %s" label
                 expected_compact
                 (Cabol_midnight.Midnight_ir.storage_to_string
                    declaration.storage));
          (match declaration.value with
          | Some (Ast.OpInteger 42) -> ()
          | Some operand ->
              failwith
                (Printf.sprintf
                   "%s expected 42 Field initializer, got %s" label
                   (Cabol_common.Ast_pp.show_operand operand))
          | None -> failwith (label ^ " expected Field initializer"))
      | declarations ->
          failwith
            (Printf.sprintf "%s expected one lowered declaration for %s, got %d"
               label expected_compact (List.length declarations)));
      assert_string_equal (label ^ " Field constant return type") "Field"
        circuit.Cabol_midnight.Midnight_ir.return_type;
      (match circuit.body with
      | [ Cabol_midnight.Midnight_ir.Return { value; value_type; _ } ] ->
          assert_string_equal (label ^ " return source") expected_source
            value.source;
          assert_string_equal (label ^ " return compact") expected_compact
            value.compact;
          assert_string_equal (label ^ " return value type") "Field"
            value_type
      | body ->
          failwith
            (Printf.sprintf
               "%s expected one lowered Field return statement, got %d \
                statements"
               label (List.length body)))
  | Model.Stmt_return _ ->
      failwith (label ^ " expected variable return model")
  | _ -> failwith (label ^ " expected return model")

let assert_midnight_uint64_constant_arithmetic_ir label model_program
    model_assign model_return parsed =
  let model_entry =
    match model_program.Model.entry_points with
    | [ entry ] -> entry
    | entries ->
        failwith
          (Printf.sprintf
             "%s expected one model entry for constant arithmetic, got %d"
             label (List.length entries))
  in
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  match (model_assign, model_return) with
  | ( Model.Stmt_assign
        {
          target = Model.Expr_variable { compact_name = expected_compact; _ };
          source = Model.Expr_binary_operation _;
          _;
        },
      Model.Stmt_return
        { value = Model.Expr_variable { compact_name = returned_compact; _ }; _ }
    )
    when String.equal expected_compact returned_compact ->
      let expected_source =
        model_source_name_by_compact label model_program expected_compact
      in
      let matching_declarations =
        ir.Cabol_midnight.Midnight_ir.declarations
        |> List.filter
             (fun (declaration : Cabol_midnight.Midnight_ir.declaration) ->
               String.equal declaration.compact_name expected_compact)
      in
      (match matching_declarations with
      | [ declaration ] ->
          if declaration.storage <> Cabol_midnight.Midnight_ir.Working then
            failwith
              (Printf.sprintf
                 "%s expected %s to lower as working storage, got %s" label
                 expected_compact
                 (Cabol_midnight.Midnight_ir.storage_to_string
                    declaration.storage));
          (match declaration.value with
          | None -> ()
          | Some operand ->
              failwith
                (Printf.sprintf
                   "%s expected no declaration initializer for computed \
                    arithmetic result, got %s"
                   label (Cabol_common.Ast_pp.show_operand operand)))
      | declarations ->
          failwith
            (Printf.sprintf "%s expected one lowered declaration for %s, got %d"
               label expected_compact (List.length declarations)));
      assert_string_equal (label ^ " arithmetic return type") "Uint<64>"
        circuit.Cabol_midnight.Midnight_ir.return_type;
      (match circuit.body with
      | [
       Cabol_midnight.Midnight_ir.Assign assign;
       Cabol_midnight.Midnight_ir.Return return_;
      ] ->
          if assign.disclosure then
            failwith (label ^ " expected constant arithmetic without disclosure");
          assert_string_equal (label ^ " arithmetic assignment target")
            expected_source assign.target.source;
          assert_string_equal (label ^ " arithmetic assignment target compact")
            expected_compact assign.target.compact;
          assert_contains_text (label ^ " arithmetic assignment source") "1"
            assign.source.source;
          assert_contains_text (label ^ " arithmetic assignment source") "+"
            assign.source.source;
          assert_contains_text (label ^ " arithmetic assignment source") "2"
            assign.source.source;
          assert_string_equal (label ^ " arithmetic folded compact") "3"
            assign.source.compact;
          assert_string_equal (label ^ " arithmetic return source")
            expected_source return_.value.source;
          assert_string_equal (label ^ " arithmetic return compact")
            expected_compact return_.value.compact;
          assert_string_equal (label ^ " arithmetic return value type")
            "Uint<64>" return_.value_type
      | body ->
          failwith
            (Printf.sprintf
               "%s expected Assign followed by Return for constant arithmetic, \
                got %d statements"
               label (List.length body)))
  | Model.Stmt_assign _, Model.Stmt_return _ ->
      failwith
        (label
       ^ " expected constant arithmetic assignment target to match returned \
          value")
  | _ -> failwith (label ^ " expected assignment and return model")

let assert_midnight_uint64_guarded_arithmetic_ir label ~operator
    ~binding_kind ~description parsed =
  let program = Cabol_midnight.Midnight_ir.lower_program parsed in
  if program.diagnostics <> [] then
    failwith
      (Printf.sprintf "%s unexpected Midnight diagnostics: %s" label
         (program.diagnostics
         |> List.map (fun (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) ->
                diagnostic.code)
         |> String.concat "; "));
  let official_text =
    Cabol_midnight.Direct_zkir_emit.render_official_text program
  in
  assert_contains_text (label ^ " official text candidate ready")
    {|"status": "official-text-candidate-ready"|} official_text;
  assert_contains_text (label ^ " IrSource candidate ready")
    {|"officialIrSourceJsonCandidateReady": true|} official_text;
  assert_contains_text (label ^ " records public IDX input")
    {|"officialIrSourceJsonCandidateNumInputs": 1|} official_text;
  assert_contains_text (label ^ " emits range guard")
    {|"operatorKind": "or"|} official_text;
  assert_contains_text (label ^ " emits lower-bound comparison")
    {|"operatorKind": "less-than"|} official_text;
  assert_contains_text (label ^ " emits upper-bound comparison")
    {|"operatorKind": "greater-than"|} official_text;
  let policy_op =
    match operator with
    | Model.Binary_add -> "add"
    | Model.Binary_subtract -> "subtract"
    | _ ->
        failwith
          (label ^ " expected guarded Uint<64> increment or decrement operator")
  in
  assert_contains_text (label ^ " emits " ^ description)
    (Printf.sprintf {|"bindingKind": "%s"|} binding_kind)
    official_text;
  assert_not_contains_text (label ^ " avoids " ^ policy_op ^ " range policy")
    (Printf.sprintf
       "official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned:%s"
       policy_op)
    official_text

let assert_midnight_fixed_byte_length_ir label model_program model_entry
    model_assign model_return parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  match (model_assign, model_return) with
  | ( Model.Stmt_assign
        {
          target = Model.Expr_variable { compact_name = target_compact; _ };
          source =
            Model.Expr_length_of
              {
                receiver =
                  Model.Expr_variable { compact_name = receiver_compact; _ };
                semantic_domain = Model.Domain_integer;
                _;
              };
          _;
        },
      Model.Stmt_return
        { value = Model.Expr_variable { compact_name = returned_compact; _ }; _ }
    )
    when String.equal target_compact returned_compact ->
      let expected_target =
        model_source_name_by_compact label model_program target_compact
      in
      let expected_receiver =
        model_source_name_by_compact label model_program receiver_compact
      in
      let output_declaration =
        model_declaration_by_compact label model_program target_compact
      in
      let receiver_declaration =
        model_declaration_by_compact label model_program receiver_compact
      in
      if output_declaration.semantic_domain <> Model.Domain_integer then
        failwith (label ^ " length output must be modeled as integer");
      if receiver_declaration.semantic_domain <> Model.Domain_byte_vector then
        failwith (label ^ " length receiver must be modeled as byte-vector");
      assert_string_equal (label ^ " length return type") "Uint<64>"
        circuit.Cabol_midnight.Midnight_ir.return_type;
      (match circuit.Cabol_midnight.Midnight_ir.body with
      | [
       Cabol_midnight.Midnight_ir.Assign assign;
       Cabol_midnight.Midnight_ir.Return return_;
      ] ->
          if assign.disclosure then
            failwith (label ^ " expected LENGTH OF assignment without disclosure");
          assert_string_equal (label ^ " length assignment target")
            expected_target assign.target.source;
          assert_string_equal (label ^ " length assignment target compact")
            target_compact assign.target.compact;
          assert_contains_text (label ^ " length assignment receiver source")
            expected_receiver assign.source.source;
          assert_contains_text (label ^ " length assignment compact")
            (receiver_compact ^ ".length") assign.source.compact;
          assert_string_equal (label ^ " length return source")
            expected_target return_.value.source;
          assert_string_equal (label ^ " length return compact") target_compact
            return_.value.compact;
          assert_string_equal (label ^ " length return value type") "Uint<64>"
            return_.value_type
      | body ->
          failwith
            (Printf.sprintf
               "%s expected LENGTH OF Assign followed by Return, got %d \
                statements"
               label (List.length body)));
      let official_text =
        Cabol_midnight.Direct_zkir_emit.render_official_text ir
      in
      assert_contains_text (label ^ " length official opcode")
        {|"wireOpcode": "wire.expr.length-property"|} official_text;
      assert_contains_text (label ^ " length official candidate ready")
        {|"officialIrSourceJsonCandidateReady": true|} official_text;
      if
        String.equal model_program.Model.program_id
          "model:program:midnight:vector-length"
      then (
        assert_contains_text (label ^ " vector length official receiver type")
          {|"receiverType": "Vector<Bytes<32>>"|} official_text;
        assert_contains_text (label ^ " vector length official element type")
          {|"receiverVectorElementType": "Bytes<32>"|} official_text;
        assert_contains_text (label ^ " vector length official static count")
          {|"receiverVectorLength": 3|} official_text;
        assert_contains_text
          (label ^ " vector length official scalarized input count")
          {|"officialIrSourceJsonCandidateNumInputs": 0|} official_text)
      else (
        assert_contains_text (label ^ " length official scalarized input count")
          {|"officialIrSourceJsonCandidateNumInputs": 2|} official_text;
        assert_contains_text (label ^ " length official bytes32 chunking")
          {|"fieldByteWidths": [ 1, 31 ]|} official_text);
      assert_contains_text (label ^ " length official output binding")
        {|"bindingKind": "length-property-output"|} official_text;
      assert_contains_text (label ^ " length official uint64 width")
        {|"fieldByteWidths": [ 8 ]|} official_text;
      assert_contains_text (label ^ " length official immediate")
        (if
           String.equal model_program.Model.program_id
             "model:program:midnight:vector-length"
         then {|"op": "load_imm", "imm": "0000000000000003"|}
         else {|"op": "load_imm", "imm": "0000000000000020"|})
        official_text
  | Model.Stmt_assign _, Model.Stmt_return _ ->
      failwith
        (label
       ^ " expected LENGTH OF assignment target to match returned variable")
  | _ -> failwith (label ^ " expected LENGTH OF assignment and return model")

let assert_midnight_fixed_byte_slice_ir label model_program model_entry
    model_assign model_return parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  match (model_assign, model_return) with
  | ( Model.Stmt_assign
        {
          target = Model.Expr_variable { compact_name = target_compact; _ };
          source =
            Model.Expr_intrinsic_call
              {
                intrinsic_name = "SLICE-BYTES";
                arguments =
                  [
                    Model.Expr_integer { value = 1; _ };
                    Model.Expr_integer { value = 31; _ };
                    Model.Expr_variable { compact_name = receiver_compact; _ };
                  ];
                semantic_domain = Model.Domain_byte_vector;
                _;
              };
          _;
        },
      Model.Stmt_return
        { value = Model.Expr_variable { compact_name = returned_compact; _ }; _ }
    )
    when String.equal target_compact returned_compact ->
      let expected_target =
        model_source_name_by_compact label model_program target_compact
      in
      let expected_receiver =
        model_source_name_by_compact label model_program receiver_compact
      in
      let output_declaration =
        model_declaration_by_compact label model_program target_compact
      in
      let receiver_declaration =
        model_declaration_by_compact label model_program receiver_compact
      in
      if output_declaration.semantic_domain <> Model.Domain_byte_vector then
        failwith (label ^ " slice output must be modeled as byte-vector");
      if receiver_declaration.semantic_domain <> Model.Domain_byte_vector then
        failwith (label ^ " slice receiver must be modeled as byte-vector");
      assert_string_equal (label ^ " slice return type") "Bytes<31>"
        circuit.Cabol_midnight.Midnight_ir.return_type;
      (match circuit.Cabol_midnight.Midnight_ir.body with
      | [
       Cabol_midnight.Midnight_ir.Assign assign;
       Cabol_midnight.Midnight_ir.Return return_;
      ] ->
          if assign.disclosure then
            failwith
              (label ^ " expected SLICE-BYTES assignment without disclosure");
          assert_string_equal (label ^ " slice assignment target")
            expected_target assign.target.source;
          assert_string_equal (label ^ " slice assignment target compact")
            target_compact assign.target.compact;
          assert_contains_text (label ^ " slice assignment receiver source")
            expected_receiver assign.source.source;
          assert_contains_text (label ^ " slice assignment compact")
            (Printf.sprintf "slice<31>(%s, 1)" receiver_compact)
            assign.source.compact;
          assert_string_equal (label ^ " slice return source")
            expected_target return_.value.source;
          assert_string_equal (label ^ " slice return compact") target_compact
            return_.value.compact;
          assert_string_equal (label ^ " slice return value type") "Bytes<31>"
            return_.value_type
      | body ->
          failwith
            (Printf.sprintf
               "%s expected SLICE-BYTES Assign followed by Return, got %d \
                statements"
               label (List.length body)));
      let official_text =
        Cabol_midnight.Direct_zkir_emit.render_official_text ir
      in
      assert_contains_text (label ^ " slice official opcode")
        {|"wireOpcode": "wire.expr.slice"|} official_text;
      assert_contains_text (label ^ " slice official offset")
        {|"sliceOffset": 1|} official_text;
      assert_contains_text (label ^ " slice official width")
        {|"sliceWidth": 31|} official_text;
      assert_contains_text (label ^ " slice official candidate ready")
        {|"officialIrSourceJsonCandidateReady": true|} official_text;
      assert_contains_text (label ^ " slice official scalarized input count")
        {|"officialIrSourceJsonCandidateNumInputs": 2|} official_text;
      assert_contains_text (label ^ " slice official output binding")
        {|"bindingKind": "slice-output"|} official_text;
      assert_contains_text (label ^ " slice official assignment binding")
        {|"bindingKind": "assignment-output"|} official_text;
      assert_contains_text (label ^ " slice official output width")
        {|"fieldByteWidths": [ 31 ]|} official_text
  | Model.Stmt_assign _, Model.Stmt_return _ ->
      failwith
        (label
       ^ " expected SLICE-BYTES assignment target to match returned variable")
  | _ -> failwith (label ^ " expected SLICE-BYTES assignment and return model")

let assert_midnight_fixed_byte_index_ir label model_program model_entry
    model_assign model_return parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  match (model_assign, model_return) with
  | ( Model.Stmt_assign
        {
          target = Model.Expr_variable { compact_name = target_compact; _ };
          source =
            Model.Expr_index_access
              {
                receiver =
                  Model.Expr_variable { compact_name = receiver_compact; _ };
                index = Model.Expr_variable { compact_name = index_compact; _ };
                semantic_domain = Model.Domain_byte_vector;
                _;
              };
          _;
        },
      Model.Stmt_return
        { value = Model.Expr_variable { compact_name = returned_compact; _ }; _ }
    )
    when String.equal target_compact returned_compact ->
      let target_declaration =
        model_declaration_by_compact label model_program target_compact
      in
      let receiver_declaration =
        model_declaration_by_compact label model_program receiver_compact
      in
      let index_declaration =
        model_declaration_by_compact label model_program index_compact
      in
      if target_declaration.semantic_domain <> Model.Domain_byte_vector then
        failwith (label ^ " fixed-byte index output must be byte-vector");
      if receiver_declaration.semantic_domain <> Model.Domain_byte_vector then
        failwith (label ^ " fixed-byte index receiver must be byte-vector");
      if index_declaration.semantic_domain <> Model.Domain_integer then
        failwith (label ^ " fixed-byte index selector must be integer");
      let vector_index =
        String.equal model_program.Model.program_id
          "model:program:midnight:vector-index"
      in
      let expected_return_type = if vector_index then "Bytes<32>" else "Bytes<1>" in
      let expected_receiver_type =
        if vector_index then "Vector<Bytes<32>>" else "Bytes<5>"
      in
      let expected_input_count = if vector_index then 7 else 6 in
      assert_string_equal (label ^ " indexed-read return type")
        expected_return_type circuit.Cabol_midnight.Midnight_ir.return_type;
      let official_text =
        Cabol_midnight.Direct_zkir_emit.render_official_text ir
      in
      assert_contains_text (label ^ " indexed-read official opcode")
        {|"wireOpcode": "wire.expr.index-access"|} official_text;
      assert_contains_text (label ^ " indexed-read receiver type")
        (Printf.sprintf {|"receiverType": "%s"|} expected_receiver_type)
        official_text;
      if vector_index then (
        assert_contains_text (label ^ " vector index official element type")
          {|"receiverVectorElementType": "Bytes<32>"|} official_text;
        assert_contains_text (label ^ " vector index official static count")
          {|"receiverVectorLength": 3|} official_text);
      assert_contains_text (label ^ " indexed-read official ready")
        {|"officialIrSourceJsonCandidateReady": true|} official_text;
      assert_contains_text (label ^ " indexed-read input count")
        (Printf.sprintf {|"officialIrSourceJsonCandidateNumInputs": %d|}
           expected_input_count)
        official_text;
      if not vector_index then (
        assert_contains_text (label ^ " fixed-byte index byte-split input")
          {|"bindingKind": "public-input-byte-split"|} official_text;
        assert_contains_text (label ^ " fixed-byte index byte-split widths")
          {|"fieldByteWidths": [ 1, 1, 1, 1, 1 ]|} official_text);
      assert_contains_text (label ^ " indexed-read output binding")
        {|"bindingKind": "index-access-output"|} official_text;
      assert_contains_text (label ^ " indexed-read output width")
        (if vector_index then {|"fieldByteWidths": [ 1, 31 ]|}
         else {|"fieldByteWidths": [ 1 ]|})
        official_text;
      assert_contains_text (label ^ " indexed-read emits lower bound")
        {|"op": "less_than"|} official_text;
      assert_contains_text (label ^ " indexed-read emits assertions")
        {|"op": "assert"|} official_text;
      assert_contains_text (label ^ " indexed-read emits equality checks")
        {|"op": "test_eq"|} official_text;
      assert_contains_text (label ^ " indexed-read emits selected muxes")
        {|"op": "cond_select"|} official_text;
      assert_contains_text (label ^ " indexed-read emits output")
        {|"op": "output"|} official_text
  | Model.Stmt_assign _, Model.Stmt_return _ ->
      failwith
        (label
       ^ " expected indexed assignment target to match returned variable")
  | _ -> failwith (label ^ " expected indexed assignment and return model")

let assert_midnight_string_concat_ir label model_program model_entry model_string
    model_return parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  match (model_string, model_return) with
  | ( Model.Stmt_string_delimited_by_size
        {
          target = Model.Expr_variable target;
          sources = [ Model.Expr_variable left; Model.Expr_variable right ];
          _;
        },
      Model.Stmt_return
        { value = Model.Expr_variable { compact_name = returned; _ }; _ } )
    when String.equal target.compact_name returned ->
      let expected_target =
        model_source_name_by_compact label model_program target.compact_name
      in
      let left_declaration =
        model_declaration_by_compact label model_program left.compact_name
      in
      let right_declaration =
        model_declaration_by_compact label model_program right.compact_name
      in
      let expected_type = "Bytes<5>" in
      (match circuit.Cabol_midnight.Midnight_ir.body with
      | [
       Cabol_midnight.Midnight_ir.Assign assign;
       Cabol_midnight.Midnight_ir.Return return_;
      ] ->
          if assign.disclosure then
            failwith (label ^ " expected STRING concat without disclosure");
          assert_string_equal (label ^ " STRING assignment target")
            expected_target assign.target.source;
          assert_string_equal (label ^ " STRING assignment target compact")
            target.compact_name assign.target.compact;
          assert_contains_text (label ^ " STRING assignment source left")
            (model_source_name_by_compact label model_program left.compact_name)
            assign.source.source;
          assert_contains_text (label ^ " STRING assignment source right")
            (model_source_name_by_compact label model_program right.compact_name)
            assign.source.source;
          assert_string_equal (label ^ " STRING return type") expected_type
            circuit.Cabol_midnight.Midnight_ir.return_type;
          assert_string_equal (label ^ " STRING return source")
            expected_target return_.value.source;
          assert_string_equal (label ^ " STRING return compact")
            target.compact_name return_.value.compact;
          assert_string_equal (label ^ " STRING return value type")
            expected_type return_.value_type
      | body ->
          failwith
            (Printf.sprintf
               "%s expected STRING Assign followed by Return, got %d statements"
               label (List.length body)));
      let official_text =
        Cabol_midnight.Direct_zkir_emit.render_official_text ir
      in
      assert_contains_text (label ^ " STRING official concat opcode")
        {|"wireOpcode": "wire.expr.bytes-concat"|} official_text;
      assert_contains_text (label ^ " STRING official candidate status")
        {|"status": "official-text-candidate-ready"|} official_text;
      assert_contains_text (label ^ " STRING official candidate ready")
        {|"officialIrSourceJsonCandidateReady": true|} official_text;
      assert_contains_text (label ^ " STRING official concat output binding")
        {|"bindingKind": "bytes-concat-output"|} official_text;
      (match
         (left_declaration.privacy_role, right_declaration.privacy_role)
       with
      | Model.Public_entry_input, Model.Public_entry_input ->
          assert_contains_text
            (label ^ " STRING official scalarized input count")
            {|"officialIrSourceJsonCandidateNumInputs": 5|} official_text;
          assert_contains_text
            (label ^ " STRING official byte-split input layout")
            {|"bindingKind": "public-input-byte-split"|} official_text;
          assert_contains_text
            (label ^ " STRING official packed output widths")
            {|"fieldByteWidths": [ 1, 1, 1, 1, 1 ]|} official_text;
          assert_contains_text
            (label ^ " STRING official copies first byte field")
            {|"op": "copy", "var": 0|} official_text;
          assert_contains_text
            (label ^ " STRING official copies final byte field")
            {|"op": "copy", "var": 4|} official_text
      | Model.Local_scratch, Model.Local_scratch ->
          assert_contains_text
            (label ^ " STRING official zero scalarized input count")
            {|"officialIrSourceJsonCandidateNumInputs": 0|} official_text;
          assert_contains_text (label ^ " STRING official folded bytes")
            {|"op": "load_imm", "imm": "4142434445"|} official_text;
          assert_contains_text
            (label ^ " STRING official constant output width")
            {|"fieldByteWidths": [ 5 ]|} official_text
      | _ ->
          failwith
            (label
           ^ " expected STRING concat sources to be both public inputs or both \
              local scratch"));
      assert_contains_text (label ^ " STRING official emits output")
        {|"op": "output"|} official_text;
      assert_not_contains_text (label ^ " STRING official packed concat promoted")
        "official-irsource-bytes-concat-field-alignment-unsupported"
        official_text
  | Model.Stmt_string_delimited_by_size _, Model.Stmt_return _ ->
      failwith
        (label ^ " expected STRING target to match returned variable")
  | _ -> failwith (label ^ " expected STRING statement and return model")

let assert_midnight_runtime_string_ir label _model_program model_entry
    model_string model_return parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  match (model_string, model_return) with
  | ( Model.Stmt_string_delimited_by_operand
        { target = Model.Expr_variable target; pointer; _ },
      Model.Stmt_return
        { value = Model.Expr_variable { compact_name = returned; _ }; _ } )
    when String.equal target.compact_name returned ->
      let official_text =
        Cabol_midnight.Direct_zkir_emit.render_official_text ir
      in
      (match pointer with
      | None ->
          assert_string_equal (label ^ " runtime STRING return type")
            "Bytes<2>" circuit.Cabol_midnight.Midnight_ir.return_type;
          assert_contains_text (label ^ " runtime STRING official ready")
            {|"officialIrSourceJsonCandidateReady": true|} official_text;
          assert_contains_text (label ^ " runtime STRING one delimiter input")
            {|"officialIrSourceJsonCandidateNumInputs": 1|} official_text;
          assert_contains_text (label ^ " runtime STRING constant delimiter byte")
            {|"op": "load_imm", "imm": "2D"|} official_text;
          assert_contains_text (label ^ " runtime STRING selected prefix")
            {|"op": "load_imm", "imm": "4142"|} official_text;
          assert_contains_text (label ^ " runtime STRING delimiter comparison")
            {|"op": "test_eq"|} official_text;
          assert_contains_text (label ^ " runtime STRING delimiter assertion")
            {|"op": "assert"|} official_text;
          assert_contains_text (label ^ " runtime STRING slice output")
            {|"bindingKind": "slice-output"|} official_text;
          assert_contains_text (label ^ " runtime STRING return width")
            {|"fieldByteWidths": [ 2 ]|} official_text;
          assert_not_contains_text
            (label ^ " runtime STRING avoids delimiter blocker")
            "official-irsource-source-string-runtime-delimiter-not-lowered"
            official_text;
          assert_not_contains_text
            (label ^ " runtime STRING avoids dynamic delimiter blocker")
            "official-irsource-source-dynamic-string-runtime-delimiter-not-lowered"
            official_text;
          assert_not_contains_text
            (label ^ " runtime STRING avoids slice alignment blocker")
            "official-irsource-slice-field-alignment-unsupported"
            official_text
      | Some _ ->
          assert_string_equal (label ^ " runtime STRING pointer return type")
            "Bytes<5>" circuit.Cabol_midnight.Midnight_ir.return_type;
          assert_contains_text (label ^ " runtime STRING pointer official ready")
            {|"officialIrSourceJsonCandidateReady": true|} official_text;
          assert_contains_text
            (label ^ " runtime STRING pointer delimiter plus pointer inputs")
            {|"officialIrSourceJsonCandidateNumInputs": 2|} official_text;
          assert_contains_text
            (label ^ " runtime STRING pointer delimiter comparison")
            {|"op": "test_eq"|} official_text;
          assert_contains_text
            (label ^ " runtime STRING pointer delimiter/pointer assertions")
            {|"op": "assert"|} official_text;
          assert_contains_text
            (label ^ " runtime STRING pointer conditional output")
            {|"bindingKind": "conditional-output"|} official_text;
          assert_contains_text
            (label ^ " runtime STRING pointer assignment output")
            {|"bindingKind": "assignment-output"|} official_text;
          assert_contains_text (label ^ " runtime STRING pointer return width")
            {|"fieldByteWidths": [ 1, 1, 1, 1, 1 ]|} official_text;
          assert_not_contains_text
            (label ^ " runtime STRING pointer avoids pointer blocker")
            "official-irsource-source-string-pointer-not-lowered"
            official_text;
          assert_not_contains_text
            (label ^ " runtime STRING pointer avoids dynamic pointer blocker")
            "official-irsource-source-dynamic-string-pointer-not-lowered"
            official_text)
  | Model.Stmt_string_delimited_by_operand _, Model.Stmt_return _ ->
      failwith
        (label ^ " expected runtime STRING target to match returned variable")
  | _ ->
      failwith (label ^ " expected runtime STRING statement and return model")

let assert_midnight_runtime_unstring_ir label _model_program model_entry
    model_unstring model_concat model_return parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  match (model_unstring, model_concat, model_return) with
  | ( Model.Stmt_unstring_delimited_by_operand
        {
          pointer;
          targets =
            [
              Model.Expr_variable { compact_name = left_compact; _ };
              Model.Expr_variable { compact_name = right_compact; _ };
            ];
          _;
        },
      Model.Stmt_string_delimited_by_size
        {
          target = Model.Expr_variable { compact_name = joined_compact; _ };
          sources =
            [
              Model.Expr_variable { compact_name = concat_left; _ };
              Model.Expr_variable { compact_name = concat_right; _ };
            ];
          _;
        },
      Model.Stmt_return
        { value = Model.Expr_variable { compact_name = returned_compact; _ }; _ }
    )
    when String.equal left_compact concat_left
         && String.equal right_compact concat_right
         && String.equal joined_compact returned_compact ->
      let official_text =
        Cabol_midnight.Direct_zkir_emit.render_official_text ir
      in
      (match pointer with
      | None ->
          assert_string_equal (label ^ " runtime UNSTRING return type")
            "Bytes<4>" circuit.Cabol_midnight.Midnight_ir.return_type;
          assert_contains_text (label ^ " runtime UNSTRING official ready")
            {|"officialIrSourceJsonCandidateReady": true|} official_text;
          assert_contains_text
            (label ^ " runtime UNSTRING source plus delimiter input count")
            {|"officialIrSourceJsonCandidateNumInputs": 6|} official_text;
          assert_contains_text (label ^ " runtime UNSTRING byte-split source")
            {|"bindingKind": "public-input-byte-split"|} official_text;
          assert_contains_text (label ^ " runtime UNSTRING delimiter comparison")
            {|"op": "test_eq"|} official_text;
          assert_contains_text (label ^ " runtime UNSTRING delimiter assertion")
            {|"op": "assert"|} official_text;
          assert_contains_text (label ^ " runtime UNSTRING slice outputs")
            {|"bindingKind": "slice-output"|} official_text;
          assert_contains_text (label ^ " runtime UNSTRING concat output")
            {|"bindingKind": "bytes-concat-output"|} official_text;
          assert_contains_text (label ^ " runtime UNSTRING return width")
            {|"fieldByteWidths": [ 1, 1, 1, 1 ]|} official_text;
          assert_not_contains_text
            (label ^ " runtime UNSTRING avoids delimiter blocker")
            "official-irsource-source-unstring-delimiter-not-lowered"
            official_text;
          assert_not_contains_text
            (label ^ " runtime UNSTRING avoids slice alignment blocker")
            "official-irsource-slice-field-alignment-unsupported"
            official_text
      | Some _ ->
          assert_string_equal (label ^ " runtime UNSTRING pointer return type")
            "Bytes<3>" circuit.Cabol_midnight.Midnight_ir.return_type;
          assert_contains_text
            (label ^ " runtime UNSTRING pointer official ready")
            {|"officialIrSourceJsonCandidateReady": true|} official_text;
          assert_contains_text
            (label ^ " runtime UNSTRING pointer input count")
            {|"officialIrSourceJsonCandidateNumInputs": 1|} official_text;
          assert_contains_text
            (label ^ " runtime UNSTRING pointer range check")
            {|"op": "less_than"|} official_text;
          assert_contains_text
            (label ^ " runtime UNSTRING pointer delimiter comparison")
            {|"op": "test_eq"|} official_text;
          assert_contains_text
            (label ^ " runtime UNSTRING pointer assertions")
            {|"op": "assert"|} official_text;
          assert_contains_text
            (label ^ " runtime UNSTRING pointer conditional output")
            {|"bindingKind": "conditional-output"|} official_text;
          assert_contains_text
            (label ^ " runtime UNSTRING pointer concat output")
            {|"bindingKind": "bytes-concat-output"|} official_text;
          assert_contains_text (label ^ " runtime UNSTRING pointer return width")
            {|"fieldByteWidths": [ 1, 2 ]|} official_text;
          assert_not_contains_text
            (label ^ " runtime UNSTRING pointer avoids pointer blocker")
            "official-irsource-source-unstring-pointer-not-lowered"
            official_text;
          assert_not_contains_text
            (label ^ " runtime UNSTRING pointer avoids dynamic pointer blocker")
            "official-irsource-source-dynamic-unstring-pointer-not-lowered"
            official_text)
  | ( Model.Stmt_unstring_delimited_by_operand _,
      Model.Stmt_string_delimited_by_size _,
      Model.Stmt_return _ ) ->
      failwith
        (label
       ^ " expected UNSTRING targets, STRING sources, and returned value to \
          match")
  | _ ->
      failwith
        (label ^ " expected UNSTRING, STRING DELIMITED BY SIZE, and return model")

let assert_midnight_inspect_replacing_ir label model_program model_entry
    model_move model_inspect model_return parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  match (model_move, model_inspect, model_return) with
  | ( Model.Stmt_assign
        {
          target = Model.Expr_variable { compact_name = move_target; _ };
          source = Model.Expr_variable { compact_name = move_source; _ };
          _;
        },
      Model.Stmt_inspect_replacing
        {
          target = Model.Expr_variable { compact_name = inspect_target; _ };
          search = Model.Expr_variable { compact_name = search_compact; _ };
          replacement =
            Model.Expr_variable { compact_name = replacement_compact; _ };
          _;
        },
      Model.Stmt_return
        { value = Model.Expr_variable { compact_name = returned_compact; _ }; _ }
    )
    when String.equal move_target inspect_target
         && String.equal inspect_target returned_compact ->
      let text_declaration =
        model_declaration_by_compact label model_program move_target
      in
      let source_declaration =
        model_declaration_by_compact label model_program move_source
      in
      let search_declaration =
        model_declaration_by_compact label model_program search_compact
      in
      let replacement_declaration =
        model_declaration_by_compact label model_program replacement_compact
      in
      List.iter
        (fun (name, declaration) ->
          if declaration.Model.semantic_domain <> Model.Domain_byte_vector then
            failwith
              (Printf.sprintf "%s %s must be modeled as byte-vector" label name))
        [
          ("INSPECT target", text_declaration);
          ("INSPECT source", source_declaration);
          ("INSPECT search", search_declaration);
          ("INSPECT replacement", replacement_declaration);
        ];
      assert_string_equal (label ^ " INSPECT return type") "Bytes<5>"
        circuit.Cabol_midnight.Midnight_ir.return_type;
      let official_text =
        Cabol_midnight.Direct_zkir_emit.render_official_text ir
      in
      assert_contains_text (label ^ " INSPECT official ready")
        {|"officialIrSourceJsonCandidateReady": true|} official_text;
      assert_contains_text (label ^ " INSPECT scalarized input count")
        {|"officialIrSourceJsonCandidateNumInputs": 7|} official_text;
      assert_contains_text (label ^ " INSPECT split return/input widths")
        {|"fieldByteWidths": [ 1, 1, 1, 1, 1 ]|} official_text;
      assert_contains_text (label ^ " INSPECT emits byte comparisons")
        {|"op": "test_eq"|} official_text;
      assert_contains_text (label ^ " INSPECT emits byte selections")
        {|"op": "cond_select"|} official_text;
      assert_contains_text (label ^ " INSPECT emits byte copies")
        {|"op": "copy"|} official_text;
      assert_contains_text (label ^ " INSPECT emits output")
        {|"op": "output"|} official_text;
      assert_not_contains_text
        (label ^ " INSPECT avoids dynamic replacing blocker")
        "official-irsource-source-dynamic-inspect-replacing-not-lowered"
        official_text
  | Model.Stmt_assign _, Model.Stmt_inspect_replacing _, Model.Stmt_return _ ->
      failwith
        (label
       ^ " expected MOVE target, INSPECT target, and return value to match")
  | _ ->
      failwith (label ^ " expected MOVE, INSPECT REPLACING, and return model")

let assert_midnight_inspect_tallying_ir label model_program model_entry
    model_inspect model_return parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  match (model_inspect, model_return) with
  | ( Model.Stmt_inspect_tallying
        {
          target = Model.Expr_variable { compact_name = target_compact; _ };
          counter = Model.Expr_variable { compact_name = counter_compact; _ };
          search = Model.Expr_variable { compact_name = search_compact; _ };
          _;
        },
      Model.Stmt_return
        { value = Model.Expr_variable { compact_name = returned_compact; _ }; _ }
    )
    when String.equal counter_compact returned_compact ->
      let target_declaration =
        model_declaration_by_compact label model_program target_compact
      in
      let counter_declaration =
        model_declaration_by_compact label model_program counter_compact
      in
      let search_declaration =
        model_declaration_by_compact label model_program search_compact
      in
      if target_declaration.Model.semantic_domain <> Model.Domain_byte_vector
      then failwith (label ^ " INSPECT TALLYING target must be byte-vector");
      if search_declaration.semantic_domain <> Model.Domain_byte_vector then
        failwith (label ^ " INSPECT TALLYING search must be byte-vector");
      if counter_declaration.semantic_domain <> Model.Domain_integer then
        failwith (label ^ " INSPECT TALLYING counter must be integer");
      assert_string_equal (label ^ " INSPECT TALLYING return type") "Uint<64>"
        circuit.Cabol_midnight.Midnight_ir.return_type;
      let official_text =
        Cabol_midnight.Direct_zkir_emit.render_official_text ir
      in
      assert_contains_text (label ^ " INSPECT TALLYING official ready")
        {|"officialIrSourceJsonCandidateReady": true|} official_text;
      assert_contains_text (label ^ " INSPECT TALLYING scalarized input count")
        {|"officialIrSourceJsonCandidateNumInputs": 6|} official_text;
      assert_contains_text (label ^ " INSPECT TALLYING byte-split input widths")
        {|"fieldByteWidths": [ 1, 1, 1, 1, 1 ]|} official_text;
      assert_contains_text (label ^ " INSPECT TALLYING uint64 return width")
        {|"fieldByteWidths": [ 8 ]|} official_text;
      assert_contains_text (label ^ " INSPECT TALLYING byte comparisons")
        {|"op": "test_eq"|} official_text;
      assert_contains_text (label ^ " INSPECT TALLYING counter selections")
        {|"op": "cond_select"|} official_text;
      assert_contains_text (label ^ " INSPECT TALLYING bounded increment")
        {|"bindingKind": "binary-op-bounded-uint-increment-output"|}
        official_text;
      assert_not_contains_text
        (label ^ " INSPECT TALLYING avoids source tallying blocker")
        "official-irsource-source-inspect-tallying-arithmetic-not-lowered"
        official_text;
      assert_not_contains_text
        (label ^ " INSPECT TALLYING avoids generic arithmetic blocker")
        "official-irsource-binary-op-uint-arithmetic-range-policy-not-pinned"
        official_text;
      assert_not_contains_text
        (label ^ " INSPECT TALLYING avoids dynamic tallying blocker")
        "official-irsource-source-dynamic-inspect-tallying-not-lowered"
        official_text
  | Model.Stmt_inspect_tallying _, Model.Stmt_return _ ->
      failwith
        (label ^ " expected INSPECT TALLYING counter to match returned value")
  | _ -> failwith (label ^ " expected INSPECT TALLYING and return model")

let declaration_for_return_statement label model_program = function
  | Model.Stmt_return
      { value = Model.Expr_variable { compact_name = expected_compact; _ }; _ }
    -> (
      match
        List.find_opt
          (fun (declaration : Model.declaration) ->
            String.equal declaration.compact_name expected_compact)
          (Model.program_declarations model_program)
      with
      | Some declaration -> declaration
      | None ->
          failwith
            (Printf.sprintf "%s model has no declaration for returned %s"
               label expected_compact))
  | Model.Stmt_return _ ->
      failwith (label ^ " expected variable return model")
  | _ -> failwith (label ^ " expected return model")

let assert_midnight_return_lowering_intent label model_program model_entry
    model_return parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  match
    (declaration_for_return_statement label model_program model_return)
      .privacy_role
  with
  | Model.Public_ledger_snapshot ->
      assert_midnight_read_only_ledger_ir label model_program model_return ir
        circuit
  | Model.Local_scratch -> (
      match
        (declaration_for_return_statement label model_program model_return)
          .semantic_domain
      with
      | Model.Domain_byte_vector ->
          assert_midnight_fixed_byte_constant_ir label model_program model_return
            ir circuit
      | Model.Domain_boolean ->
          assert_midnight_boolean_value_constant_ir label model_program
            model_return ir circuit
      | Model.Domain_field ->
          assert_midnight_field_constant_ir label model_program model_return ir
            circuit
      | domain ->
          failwith
            (Printf.sprintf
               "%s unsupported generated local-scratch return domain %s" label
               (Model.semantic_domain_name domain)))
  | role ->
      failwith
        (Printf.sprintf "%s unsupported generated return privacy role %s" label
           (match role with
           | Model.Source_only -> "source-only"
           | Model.Public_entry_input -> "public-entry-input"
           | Model.Public_ledger_snapshot -> "public-ledger-snapshot"
           | Model.Public_ledger_output -> "public-ledger-output"
           | Model.Private_witness_input -> "private-witness-input"
           | Model.Local_scratch -> "local-scratch"
           | Model.Invalid_profile_fixture -> "invalid-profile"))

let assert_midnight_unit_completion_ir label model_entry parsed =
  let ir, circuit = assert_midnight_lowering label model_entry parsed in
  assert_string_equal (label ^ " unit return type") "[]"
    circuit.Cabol_midnight.Midnight_ir.return_type;
  (match circuit.Cabol_midnight.Midnight_ir.body with
  | [ Cabol_midnight.Midnight_ir.ExitCircuit _ ] -> ()
  | body ->
      failwith
        (Printf.sprintf "%s expected one lowered EXIT-CIRCUIT, got %d statements"
           label (List.length body)));
  let official_text =
    Cabol_midnight.Direct_zkir_emit.render_official_text ir
  in
  assert_contains_text (label ^ " unit return opcode")
    {|"wireOpcode": "wire.return-unit"|} official_text;
  assert_contains_text (label ^ " unit scalarized input count")
    {|"officialIrSourceJsonCandidateNumInputs": 0|} official_text;
  assert_contains_text (label ^ " unit instruction count")
    {|"officialIrSourceJsonCandidateInstructionCount": 0|} official_text;
  assert_not_contains_text (label ^ " unit avoids return blocker")
    "official-irsource-opcode-unsupported:wire.return-unit" official_text

let assert_reject_transaction_code label expected_code statement =
  match statement.Ast.node with
  | Ast.RejectTransactionStmt { reject_code; _ } ->
      assert_string_equal (label ^ " reject code") expected_code reject_code
  | _ -> failwith (label ^ " expected REJECT-TRANSACTION")

let assert_guard_reject label expected_condition expected_code statement =
  match statement.Ast.node with
  | Ast.IfStmt { condition; then_stmts; else_stmts } ->
      assert_string_equal (label ^ " condition") expected_condition
        (Cabol_common.Ast_pp.show_condition condition.Ast.node);
      (match else_stmts with
      | None -> ()
      | Some _ -> failwith (label ^ " guard should not have ELSE branch"));
      (match then_stmts with
      | [ reject ] -> assert_reject_transaction_code label expected_code reject
      | statements ->
          failwith
            (Printf.sprintf "%s expected one reject statement, got %d" label
               (List.length statements)))
  | _ -> failwith (label ^ " expected IF guard")

let assert_midnight_positive_intent label model_program (parsed : Ast.program) =
  if parsed.procedure.node.paragraphs <> [] then
    failwith (label ^ " Midnight positive source should not parse paragraphs");
  match (model_program.Model.entry_points, parsed.procedure.node.entry_points) with
  | [ model_entry ], [ parsed_entry_node ] ->
      let parsed_entry = parsed_entry_node.Ast.node in
      assert_string_equal (label ^ " entry name") model_entry.source_name
        parsed_entry.entry_name;
      assert_string_list_equal (label ^ " entry USING")
        (List.map
           (fun (declaration : Model.declaration) -> declaration.source_name)
           model_entry.public_arguments)
        parsed_entry.entry_using;
      let parsed_statements = List.concat parsed_entry.entry_sentences in
        if
          List.exists
            (fun stmt -> statement_has_persistent_hash_call stmt.Ast.node)
            parsed_statements
        then failwith (label ^ " parsed old PERSISTENT-HASH CALL");
        (match (model_entry.statements, parsed_statements) with
        | [ model_call; model_assign; model_disclosure; Model.Stmt_exit_circuit _ ],
          [ parsed_call; parsed_assign; parsed_disclosure; parsed_exit ] ->
            assert_midnight_call_statement_intent label model_program model_call
              parsed_call;
            assert_midnight_assignment_statement_intent label model_program
              model_assign parsed_assign;
            assert_midnight_disclosure_statement_intent label model_program
              model_disclosure parsed_disclosure;
            (match parsed_exit.Ast.node with
            | Ast.ExitCircuitStmt -> ()
            | _ ->
                failwith
                  (label ^ " expected EXIT-CIRCUIT after witness disclosure"));
            assert_midnight_witness_hash_ir label model_program model_entry
              model_call model_assign model_disclosure parsed
        | [ (Model.Stmt_if _ as model_branch) ], [ parsed_branch ]
          when String.equal model_program.Model.program_id
                 "model:program:midnight:boolean-binary" ->
            assert_midnight_boolean_binary_if_statement_intent label
              model_program model_branch parsed_branch;
            assert_midnight_boolean_binary_branch_ir label model_program
              model_entry model_branch parsed
        | [ (Model.Stmt_if _ as model_branch) ], [ parsed_branch ]
          when String.equal model_program.Model.program_id
                 "model:program:midnight:field-equality" ->
            assert_midnight_boolean_binary_if_statement_intent label
              model_program model_branch parsed_branch;
            assert_midnight_field_equality_branch_ir label model_program
              model_entry model_branch parsed
        | [ (Model.Stmt_if _ as model_branch); Model.Stmt_exit_circuit _ ],
          [ parsed_branch; parsed_exit ] ->
            assert_midnight_branch_if_statement_intent label model_program
              model_branch parsed_branch;
            (match parsed_exit.Ast.node with
            | Ast.ExitCircuitStmt -> ()
            | _ -> failwith (label ^ " expected EXIT-CIRCUIT after branch"));
            assert_midnight_branch_field_ledger_write_ir label model_program
              model_entry model_branch parsed
        | [ model_disclosure; Model.Stmt_exit_circuit _ ],
          [ parsed_disclosure; parsed_exit ] ->
            assert_midnight_disclosure_statement_intent label model_program
              model_disclosure parsed_disclosure;
            (match parsed_exit.Ast.node with
            | Ast.ExitCircuitStmt -> ()
            | _ -> failwith (label ^ " expected EXIT-CIRCUIT after disclosure"));
            let ir, circuit = assert_midnight_lowering label model_entry parsed in
            (match model_disclosure with
            | Model.Stmt_disclose { source = Model.Expr_variable _; _ } ->
                assert_midnight_disclosed_write_ir label model_program
                  model_disclosure ir circuit
            | _ -> ())
        | ( (Model.Stmt_string_delimited_by_size _ as model_string)
            :: [ model_return ],
            [ parsed_string; parsed_return ] ) ->
            assert_midnight_string_statement_intent label model_program
              model_string parsed_string;
            assert_midnight_return_statement_intent label model_program
              model_return parsed_return;
            assert_midnight_string_concat_ir label model_program model_entry
              model_string model_return parsed
        | ( (Model.Stmt_string_delimited_by_operand _ as model_string)
            :: [ model_return ],
            [ parsed_string; parsed_return ] ) ->
            assert_midnight_string_statement_intent label model_program
              model_string parsed_string;
            assert_midnight_return_statement_intent label model_program
              model_return parsed_return;
            assert_midnight_runtime_string_ir label model_program model_entry
              model_string model_return parsed
        | ( [
              model_move;
              (Model.Stmt_string_delimited_by_operand _ as model_string);
              model_return;
            ],
            [ parsed_move; parsed_string; parsed_return ] ) ->
            assert_midnight_assignment_statement_intent label model_program
              model_move parsed_move;
            assert_midnight_string_statement_intent label model_program
              model_string parsed_string;
            assert_midnight_return_statement_intent label model_program
              model_return parsed_return;
            assert_midnight_runtime_string_ir label model_program model_entry
              model_string model_return parsed
        | ( [
              (Model.Stmt_unstring_delimited_by_operand _ as model_unstring);
              (Model.Stmt_string_delimited_by_size _ as model_concat);
              model_return;
            ],
            [ parsed_unstring; parsed_concat; parsed_return ] ) ->
            assert_midnight_unstring_statement_intent label model_program
              model_unstring parsed_unstring;
            assert_midnight_string_statement_intent label model_program
              model_concat parsed_concat;
            assert_midnight_return_statement_intent label model_program
              model_return parsed_return;
            assert_midnight_runtime_unstring_ir label model_program model_entry
              model_unstring model_concat model_return parsed
        | ( [
              model_move;
              (Model.Stmt_unstring_delimited_by_operand _ as model_unstring);
              (Model.Stmt_string_delimited_by_size _ as model_concat);
              model_return;
            ],
            [ parsed_move; parsed_unstring; parsed_concat; parsed_return ] ) ->
            assert_midnight_assignment_statement_intent label model_program
              model_move parsed_move;
            assert_midnight_unstring_statement_intent label model_program
              model_unstring parsed_unstring;
            assert_midnight_string_statement_intent label model_program
              model_concat parsed_concat;
            assert_midnight_return_statement_intent label model_program
              model_return parsed_return;
            assert_midnight_runtime_unstring_ir label model_program
              model_entry model_unstring model_concat model_return parsed
        | ( [
              model_move;
              (Model.Stmt_inspect_replacing _ as model_inspect);
              model_return;
            ],
            [ parsed_move; parsed_inspect; parsed_return ] ) ->
            assert_midnight_assignment_statement_intent label model_program
              model_move parsed_move;
            assert_midnight_inspect_replacing_statement_intent label
              model_program model_inspect parsed_inspect;
            assert_midnight_return_statement_intent label model_program
              model_return parsed_return;
            assert_midnight_inspect_replacing_ir label model_program
              model_entry model_move model_inspect model_return parsed
        | ( [
              (Model.Stmt_inspect_tallying _ as model_inspect);
              model_return;
            ],
            [ parsed_inspect; parsed_return ] ) ->
            assert_midnight_inspect_tallying_statement_intent label
              model_program model_inspect parsed_inspect;
            assert_midnight_return_statement_intent label model_program
              model_return parsed_return;
            assert_midnight_inspect_tallying_ir label model_program model_entry
              model_inspect model_return parsed
        | ( [
              Model.Stmt_reject { failure; _ };
              (Model.Stmt_assign
                {
                  source =
                    Model.Expr_binary_operation
                      { operator = guarded_op; left; right; _ };
                  _;
                } as model_assign);
              model_return;
            ],
            [ parsed_guard; parsed_assign; parsed_return ] ) ->
            let expected_guard_condition =
              match model_program.program_id with
              | "model:program:midnight:uint64-guarded-add-delta"
              | "model:program:midnight:uint64-guarded-reversed-add-delta"
              | "model:program:midnight:uint64-guarded-subtract-delta" ->
                  "(IDX < 2 OR IDX > 4)"
              | _ -> "(IDX < 1 OR IDX > 3)"
            in
            assert_guard_reject label expected_guard_condition
              failure.diagnostic_code parsed_guard;
            assert_midnight_constant_arithmetic_statement_intent label
              model_program model_assign parsed_assign;
            assert_midnight_return_statement_intent label model_program
              model_return parsed_return;
            let guarded_delta =
              match (left, right) with
              | ( Model.Expr_variable { compact_name = "idx"; _ },
                  Model.Expr_integer { value; _ } )
              | ( Model.Expr_integer { value; _ },
                  Model.Expr_variable { compact_name = "idx"; _ } ) ->
                  value
              | _ -> failwith (label ^ " guarded Uint<64> operands drifted")
            in
            let binding_kind, description =
              match (guarded_op, guarded_delta) with
              | Model.Binary_add, 1 ->
                  ( "binary-op-bounded-uint-increment-output",
                    "bounded increment" )
              | Model.Binary_add, _ ->
                  ( "binary-op-bounded-uint-add-delta-output",
                    "bounded add delta" )
              | Model.Binary_subtract, 1 ->
                  ( "binary-op-bounded-uint-decrement-output",
                    "bounded decrement" )
              | Model.Binary_subtract, _ ->
                  ( "binary-op-bounded-uint-subtract-delta-output",
                    "bounded subtract delta" )
              | _ ->
                  failwith
                    (label
                   ^ " expected guarded Uint<64> increment/decrement operator")
            in
            assert_midnight_uint64_guarded_arithmetic_ir label
              ~operator:guarded_op ~binding_kind ~description parsed
        | [ model_assign; model_return ], [ parsed_assign; parsed_return ] ->
            (match model_assign with
            | Model.Stmt_assign { source = Model.Expr_length_of _; _ } ->
                assert_midnight_length_of_statement_intent label model_program
                  model_assign parsed_assign;
                assert_midnight_return_statement_intent label model_program
                  model_return parsed_return;
                assert_midnight_fixed_byte_length_ir label model_program
                  model_entry model_assign model_return parsed
            | Model.Stmt_assign
                {
                  source =
                    Model.Expr_intrinsic_call
                      { intrinsic_name = "SLICE-BYTES"; _ };
                  _;
                } ->
                assert_midnight_slice_bytes_statement_intent label
                  model_program model_assign parsed_assign;
                assert_midnight_return_statement_intent label model_program
                  model_return parsed_return;
                assert_midnight_fixed_byte_slice_ir label model_program
                  model_entry model_assign model_return parsed
            | Model.Stmt_assign { source = Model.Expr_index_access _; _ } ->
                assert_midnight_index_access_statement_intent label
                  model_program model_assign parsed_assign;
                assert_midnight_return_statement_intent label model_program
                  model_return parsed_return;
                assert_midnight_fixed_byte_index_ir label model_program
                  model_entry model_assign model_return parsed
            | Model.Stmt_assign
                { source = Model.Expr_binary_operation _; _ } ->
                assert_midnight_constant_arithmetic_statement_intent label
                  model_program model_assign parsed_assign;
                assert_midnight_return_statement_intent label model_program
                  model_return parsed_return;
                assert_midnight_uint64_constant_arithmetic_ir label
                  model_program model_assign model_return parsed
            | _ ->
                assert_midnight_assignment_statement_intent label model_program
                  model_assign parsed_assign;
                assert_midnight_return_statement_intent label model_program
                  model_return parsed_return;
                assert_midnight_identity_ir label model_program model_entry
                  model_assign model_return parsed)
        | [ Model.Stmt_exit_circuit _ ], [ parsed_exit ] ->
            (match parsed_exit.Ast.node with
            | Ast.ExitCircuitStmt -> ()
            | _ -> failwith (label ^ " expected parsed EXIT-CIRCUIT"));
            assert_midnight_unit_completion_ir label model_entry parsed
        | [ Model.Stmt_goback _ ], [ parsed_goback ] ->
            (match parsed_goback.Ast.node with
            | Ast.GobackStmt None -> ()
            | _ -> failwith (label ^ " expected parsed bare GOBACK"));
            assert_midnight_unit_completion_ir label model_entry parsed
        | [ model_return ], [ parsed_return ] ->
            assert_midnight_return_statement_intent label model_program
              model_return parsed_return;
            assert_midnight_return_lowering_intent label model_program model_entry
              model_return parsed
        | _ ->
            failwith
              (label
              ^ " expected disclosure followed by EXIT-CIRCUIT, identity \
                 assignment followed by GOBACK RETURNING, STRING followed by \
                 GOBACK RETURNING, or GOBACK RETURNING"));
  | _ ->
      failwith
        (Printf.sprintf "%s expected one model entry and one parsed entry"
           label)

let is_privacy_bulletin_board_model model_program =
  String.equal model_program.Model.program_id
    "model:program:midnight:privacy-bulletin-board"

let parsed_entry_by_name label name (parsed : Ast.program) =
  match
    List.find_opt
      (fun (entry : Ast.entry_point Ast.node) ->
        String.equal entry.Ast.node.entry_name name)
      parsed.procedure.node.entry_points
  with
  | Some entry -> entry.Ast.node
  | None ->
      failwith
        (Printf.sprintf "%s missing parsed ENTRY-POINT %s" label name)

let assert_disclosure_source_integer label expected = function
  | Ast.OpInteger actual when actual = expected -> ()
  | actual ->
      failwith
        (Printf.sprintf "%s disclosure source expected integer %d, got %s"
           label expected (Cabol_common.Ast_pp.show_operand actual))

let assert_disclosure_source_identifier label expected = function
  | Ast.OpIdentifier actual -> assert_string_equal label expected actual
  | actual ->
      failwith
        (Printf.sprintf "%s disclosure source expected identifier %s, got %s"
           label expected (Cabol_common.Ast_pp.show_operand actual))

let assert_disclosure_source_spaces label = function
  | Ast.OpLiteral "" -> ()
  | actual ->
      failwith
        (Printf.sprintf "%s disclosure source expected SPACES, got %s" label
           (Cabol_common.Ast_pp.show_operand actual))

let assert_disclosure_source_low_values label = function
  | Ast.OpIdentifier "LOW-VALUES" -> ()
  | actual ->
      failwith
        (Printf.sprintf "%s disclosure source expected LOW-VALUES, got %s"
           label (Cabol_common.Ast_pp.show_operand actual))

let assert_bulletin_disclosure label assert_source expected_target statement =
  match statement.Ast.node with
  | Ast.MoveDisclosureStmt (source, dest) ->
      assert_source source.Ast.node;
      assert_operand_identifier (label ^ " disclosure target") expected_target
        dest
  | _ -> failwith (label ^ " expected MOVE ... WITH DISCLOSURE")

let assert_privacy_bulletin_board_intent label model_program
    (parsed : Ast.program) =
  if parsed.procedure.node.paragraphs <> [] then
    failwith (label ^ " bulletin source should not parse paragraphs");
  (match model_program.Model.entry_points with
  | [ post_model; clear_model ] ->
      assert_string_equal (label ^ " post model entry") "POST-MESSAGE"
        post_model.source_name;
      assert_string_equal (label ^ " clear model entry") "CLEAR-MESSAGE"
        clear_model.source_name
  | entries ->
      failwith
        (Printf.sprintf "%s expected two bulletin model entries, got %d"
           label (List.length entries)));
  if List.length parsed.procedure.node.entry_points <> 2 then
    failwith
      (Printf.sprintf "%s expected two parsed entry points, got %d" label
         (List.length parsed.procedure.node.entry_points));
  let post = parsed_entry_by_name label "POST-MESSAGE" parsed in
  let clear = parsed_entry_by_name label "CLEAR-MESSAGE" parsed in
  assert_string_list_equal (label ^ " post USING") [ "PASSING-MESSAGE" ]
    post.entry_using;
  assert_string_list_equal (label ^ " clear USING") [] clear.entry_using;
  let post_statements = List.concat post.entry_sentences in
  let clear_statements = List.concat clear.entry_sentences in
  if
    List.exists
      (fun stmt -> statement_has_persistent_hash_call stmt.Ast.node)
      (post_statements @ clear_statements)
  then failwith (label ^ " parsed old PERSISTENT-HASH CALL");
  (match post_statements with
  | [
   post_guard;
   post_call;
   post_assign;
   post_status;
   post_message;
   post_author;
   post_exit;
  ] ->
      assert_guard_reject (label ^ " post guard") "NOT STATUS-VACANT"
        "BB-POST-001" post_guard;
      assert_midnight_call_statement_intent (label ^ " post")
        model_program
        (List.nth (List.hd model_program.Model.entry_points).statements 1)
        post_call;
      assert_midnight_assignment_statement_intent (label ^ " post")
        model_program
        (List.nth (List.hd model_program.Model.entry_points).statements 2)
        post_assign;
      assert_bulletin_disclosure (label ^ " post status")
        (assert_disclosure_source_integer (label ^ " post status") 1)
        "BOARD-STATUS" post_status;
      assert_bulletin_disclosure (label ^ " post message")
        (assert_disclosure_source_identifier (label ^ " post message")
           "PASSING-MESSAGE")
        "CURRENT-MESSAGE" post_message;
      assert_bulletin_disclosure (label ^ " post author")
        (assert_disclosure_source_identifier (label ^ " post author")
           "DERIVED-KEY")
        "AUTHOR-PUBLIC-KEY" post_author;
      (match post_exit.Ast.node with
      | Ast.ExitCircuitStmt -> ()
      | _ -> failwith (label ^ " post expected EXIT-CIRCUIT"))
  | statements ->
      failwith
        (Printf.sprintf "%s expected seven post statements, got %d" label
           (List.length statements)));
  (match clear_statements with
  | [
   clear_vacant_guard;
   clear_call;
   clear_assign;
   clear_auth_guard;
   clear_status;
   clear_message;
   clear_author;
   clear_exit;
  ] ->
      assert_guard_reject (label ^ " clear vacant guard")
        "NOT STATUS-OCCUPIED" "BB-CLEAR-001" clear_vacant_guard;
      let clear_model = List.nth model_program.Model.entry_points 1 in
      assert_midnight_call_statement_intent (label ^ " clear") model_program
        (List.nth clear_model.statements 1)
        clear_call;
      assert_midnight_assignment_statement_intent (label ^ " clear")
        model_program
        (List.nth clear_model.statements 2)
        clear_assign;
      assert_guard_reject (label ^ " clear auth guard")
        "DERIVED-KEY IS NOT EQUAL TO AUTHOR-PUBLIC-KEY" "BB-AUTH-001"
        clear_auth_guard;
      assert_bulletin_disclosure (label ^ " clear status")
        (assert_disclosure_source_integer (label ^ " clear status") 0)
        "BOARD-STATUS" clear_status;
      assert_bulletin_disclosure (label ^ " clear message")
        (assert_disclosure_source_spaces (label ^ " clear message"))
        "CURRENT-MESSAGE" clear_message;
      assert_bulletin_disclosure (label ^ " clear author")
        (assert_disclosure_source_low_values (label ^ " clear author"))
        "AUTHOR-PUBLIC-KEY" clear_author;
      (match clear_exit.Ast.node with
      | Ast.ExitCircuitStmt -> ()
      | _ -> failwith (label ^ " clear expected EXIT-CIRCUIT"))
  | statements ->
      failwith
        (Printf.sprintf "%s expected eight clear statements, got %d" label
           (List.length statements)))

let expected_cardano_paragraph_name label (model_entry : Model.entry_point) =
  match model_entry.source_name with
  | "VALIDATE" -> "MAIN-LOGIC"
  | source_name ->
      failwith
        (Printf.sprintf
           "%s has no legacy Cardano paragraph mapping for model entry %s"
           label source_name)

let assert_cardano_positive_intent label model_program (parsed : Ast.program) =
  if parsed.procedure.node.entry_points <> [] then
    failwith (label ^ " Cardano positive source should not parse ENTRY-POINTs");
  match (model_program.Model.entry_points, parsed.procedure.node.paragraphs) with
  | [ model_entry ], [ paragraph ] ->
      assert_string_list_equal (label ^ " Cardano public args")
        (List.map
           (fun (declaration : Model.declaration) -> declaration.source_name)
           model_entry.public_arguments)
        (List.map (fun (declaration : Model.declaration) -> declaration.source_name)
           model_program.declarations);
      assert_string_equal (label ^ " paragraph name")
        (expected_cardano_paragraph_name label model_entry)
        paragraph.Ast.node.name
  | [ _ ], paragraphs ->
      failwith
        (Printf.sprintf "%s expected one paragraph, got %d" label
           (List.length paragraphs))
  | entries, _ ->
      failwith
        (Printf.sprintf "%s expected one model entry, got %d" label
           (List.length entries))

let assert_positive_parser_intent label model_program
    (rendered : Renderer.rendered_source) =
  assert_string_equal (label ^ " renderer model id") model_program.Model.program_id
    rendered.program_id;
  assert_string_list_equal (label ^ " renderer model ids")
    (Model.all_model_ids model_program)
    rendered.source_model_ids;
  let parsed = parse_rendered_source label rendered in
  assert_string_equal (label ^ " contract id") model_program.contract_name
    parsed.identification.node.contract_id;
  assert_string_equal (label ^ " end contract") model_program.contract_name
    parsed.end_contract_name;
  assert_string_equal (label ^ " target")
    (Model.target_name model_program.target)
    (parsed_target_name parsed);
  List.iter
    (assert_parsed_declaration_intent label parsed)
    model_program.declarations;
  match model_program.target with
  | Model.Cardano_uplc_v3 ->
      assert_cardano_positive_intent label model_program parsed
  | Model.Midnight_zkir_v1 when is_privacy_bulletin_board_model model_program
    ->
      assert_privacy_bulletin_board_intent label model_program parsed
  | Model.Midnight_zkir_v1 ->
      assert_midnight_positive_intent label model_program parsed
  | Model.Unsupported_target _ ->
      failwith (label ^ " unsupported targets cannot be positive")

let render_positive_or_fail label program =
  match Renderer.render_positive_program program with
  | Ok rendered -> rendered
  | Error errors ->
      failwith
        (Printf.sprintf "%s failed to render: %s" label
           (Renderer.format_render_errors errors))

let render_invalid_or_fail label program =
  match Renderer.render_invalid_profile_program program with
  | Ok rendered -> rendered
  | Error errors ->
      failwith
        (Printf.sprintf "%s failed to render invalid fixture: %s" label
           (Renderer.format_render_errors errors))

let assert_render_error label expected_code program =
  match Renderer.render_positive_program program with
  | Ok rendered ->
      failwith
        (Printf.sprintf "%s unexpectedly rendered source:\n%s" label
           rendered.Renderer.source)
  | Error errors ->
      if
        not
          (List.exists
             (fun error ->
               String.equal error.Renderer.diagnostic_code expected_code)
             errors)
      then
        failwith
          (Printf.sprintf "%s expected render error %s, got %s" label
             expected_code (Renderer.format_render_errors errors))

let assert_target label expected (program : Model.program) =
  let actual = Model.target_name program.Model.target in
  if not (String.equal actual expected) then
    failwith
      (Printf.sprintf "%s target expected %s, got %s" label expected actual)

let assert_backend label expected (program : Model.program) =
  let actual =
    Option.map Model.backend_mode_name program.Model.backend_mode
    |> Option.value ~default:"<none>"
  in
  if not (String.equal actual expected) then
    failwith
      (Printf.sprintf "%s backend expected %s, got %s" label expected actual)

let assert_expected_failure label expected_phase expected_code = function
  | Model.Expect_failure failure ->
      let actual_phase = Model.failure_phase_name failure.phase in
      if not (String.equal actual_phase expected_phase) then
        failwith
          (Printf.sprintf "%s phase expected %s, got %s" label expected_phase
             actual_phase);
      if not (String.equal failure.diagnostic_code expected_code) then
        failwith
          (Printf.sprintf "%s code expected %s, got %s" label expected_code
             failure.diagnostic_code)
  | Model.Expect_success _ ->
      failwith (label ^ " expected a modeled failure outcome")

let rec expression_contains_intrinsic intrinsic_name = function
  | Model.Expr_intrinsic_call { intrinsic_name = actual; arguments; _ } ->
      String.equal actual intrinsic_name
      || List.exists (expression_contains_intrinsic intrinsic_name) arguments
  | Model.Expr_length_of { receiver; _ } ->
      expression_contains_intrinsic intrinsic_name receiver
  | Model.Expr_index_access { receiver; index; _ } ->
      expression_contains_intrinsic intrinsic_name receiver
      || expression_contains_intrinsic intrinsic_name index
  | Model.Expr_binary_operation { left; right; _ } ->
      expression_contains_intrinsic intrinsic_name left
      || expression_contains_intrinsic intrinsic_name right
  | Model.Expr_integer _ | Model.Expr_bytes_hex _ | Model.Expr_variable _ ->
      false

let rec statement_contains_intrinsic intrinsic_name = function
  | Model.Stmt_assign { target; source; _ }
  | Model.Stmt_disclose { source; target; _ } ->
      expression_contains_intrinsic intrinsic_name source
      || expression_contains_intrinsic intrinsic_name target
  | Model.Stmt_string_delimited_by_size { target; sources; _ } ->
      expression_contains_intrinsic intrinsic_name target
      || List.exists (expression_contains_intrinsic intrinsic_name) sources
  | Model.Stmt_string_delimited_by_operand
      { target; source; delimiter; _ } ->
      expression_contains_intrinsic intrinsic_name target
      || expression_contains_intrinsic intrinsic_name source
      || expression_contains_intrinsic intrinsic_name delimiter
  | Model.Stmt_unstring_delimited_by_operand
      { source; delimiter; targets; _ } ->
      expression_contains_intrinsic intrinsic_name source
      || expression_contains_intrinsic intrinsic_name delimiter
      || List.exists (expression_contains_intrinsic intrinsic_name) targets
  | Model.Stmt_inspect_replacing { target; search; replacement; _ } ->
      expression_contains_intrinsic intrinsic_name target
      || expression_contains_intrinsic intrinsic_name search
      || expression_contains_intrinsic intrinsic_name replacement
  | Model.Stmt_inspect_tallying { target; counter; search; _ } ->
      expression_contains_intrinsic intrinsic_name target
      || expression_contains_intrinsic intrinsic_name counter
      || expression_contains_intrinsic intrinsic_name search
  | Model.Stmt_call { arguments; returning; _ } ->
      List.exists (expression_contains_intrinsic intrinsic_name) arguments
      || Option.value
           (Option.map (expression_contains_intrinsic intrinsic_name) returning)
           ~default:false
  | Model.Stmt_return { value; _ } ->
      expression_contains_intrinsic intrinsic_name value
  | Model.Stmt_if { condition; then_statements; else_statements; _ } ->
      expression_contains_intrinsic intrinsic_name condition
      || List.exists (statement_contains_intrinsic intrinsic_name)
           then_statements
      || List.exists (statement_contains_intrinsic intrinsic_name)
           else_statements
  | Model.Stmt_reject _ | Model.Stmt_exit_circuit _ | Model.Stmt_goback _ ->
      false

let program_contains_intrinsic intrinsic_name program =
  program.Model.entry_points
  |> List.exists (fun entry ->
         List.exists (statement_contains_intrinsic intrinsic_name)
           entry.Model.statements)

let assert_generated_model_skeleton () =
  let assert_model_scenario_names label expected program =
    let actual =
      List.map
        (fun scenario -> scenario.Model.scenario_name)
        program.Model.scenarios
    in
    assert_string_list_equal label expected actual;
    List.iter
      (fun scenario ->
        assert_scenario_valid
          (label ^ " " ^ scenario.Model.scenario_name)
          scenario)
      program.scenarios
  in
  let find_program_scenario label program name =
    match
      List.filter
        (fun scenario -> String.equal scenario.Model.scenario_name name)
        program.Model.scenarios
    with
    | [ scenario ] -> scenario
    | [] -> failwith (label ^ " missing scenario " ^ name)
    | _ :: _ :: _ -> failwith (label ^ " duplicate scenario " ^ name)
  in
  let assert_single_ledger_scenario label program name compact_name
      expected_value =
    let scenario = find_program_scenario label program name in
    if
      not
        (String.equal
           (Model.scenario_boundary_kind_name scenario.Model.boundary)
           "ledger-snapshots")
    then failwith (label ^ " scenario " ^ name ^ " must use ledger snapshots");
    match scenario.inputs with
    | [ input ] ->
        if not (String.equal input.compact_name compact_name) then
          failwith
            (Printf.sprintf "%s scenario %s expected input %s, got %s" label
               name compact_name input.compact_name);
        if input.declaration.privacy_role <> Model.Public_ledger_snapshot
        then
          failwith
            (Printf.sprintf "%s scenario %s input %s is not a ledger snapshot"
               label name input.compact_name);
        (match (expected_value, input.value) with
        | `Integer expected, Model.Scenario_integer { value; _ } ->
            if value <> expected then
              failwith
                (Printf.sprintf "%s scenario %s expected integer %d, got %d"
                   label name expected value)
        | `Integer_text expected,
          Model.Scenario_integer_text { integer_text; _ } ->
            if not (String.equal integer_text expected) then
              failwith
                (Printf.sprintf "%s scenario %s expected integer text %s, got %s"
                   label name expected integer_text)
        | `Field_text expected,
          Model.Scenario_field_integer_text { integer_text; _ } ->
            if not (String.equal integer_text expected) then
              failwith
                (Printf.sprintf "%s scenario %s expected Field text %s, got %s"
                   label name expected integer_text)
        | `Boolean expected, Model.Scenario_boolean { value; _ } ->
            if value <> expected then
              failwith
                (Printf.sprintf "%s scenario %s expected Boolean %b, got %b"
                   label name expected value)
        | `Bytes expected_bytes,
          Model.Scenario_bytes_hex
            { bytes_hex; semantic_domain; private_payload; _ } ->
            if semantic_domain <> Model.Domain_byte_vector then
              failwith
                (Printf.sprintf
                   "%s scenario %s expected byte-vector payload" label name);
            if private_payload then
              failwith
                (Printf.sprintf
                   "%s scenario %s must not use a private payload" label name);
            let actual_bytes =
              Option.value (Model.byte_length_of_hex bytes_hex) ~default:(-1)
            in
            if actual_bytes <> expected_bytes then
              failwith
                (Printf.sprintf "%s scenario %s expected %d bytes, got %d"
                   label name expected_bytes actual_bytes)
        | `Bytes_hex expected_hex,
          Model.Scenario_bytes_hex
            { bytes_hex; semantic_domain; private_payload; _ } ->
            if semantic_domain <> Model.Domain_byte_vector then
              failwith
                (Printf.sprintf
                   "%s scenario %s expected byte-vector payload" label name);
            if private_payload then
              failwith
                (Printf.sprintf
                   "%s scenario %s must not use a private payload" label name);
            if
              not
                (String.equal (String.lowercase_ascii bytes_hex)
                   (String.lowercase_ascii expected_hex))
            then
              failwith
                (Printf.sprintf "%s scenario %s expected bytes %s, got %s"
                   label name expected_hex bytes_hex)
        | `Vector_count expected_count,
          Model.Scenario_vector_elements
            { elements; element_semantic_domain; private_payload; _ } ->
            if element_semantic_domain <> Model.Domain_byte_vector then
              failwith
                (Printf.sprintf
                   "%s scenario %s expected byte-vector vector elements" label
                   name);
            if private_payload then
              failwith
                (Printf.sprintf
                   "%s scenario %s must not use a private vector payload" label
                   name);
            let actual_count = List.length elements in
            if actual_count <> expected_count then
              failwith
                (Printf.sprintf "%s scenario %s expected vector count %d, got %d"
                   label name expected_count actual_count)
        | _ ->
            failwith
              (Printf.sprintf "%s scenario %s has unexpected value shape"
                 label name))
    | inputs ->
        failwith
          (Printf.sprintf "%s scenario %s expected one input, got %d" label
             name (List.length inputs))
  in
  let assert_entry_scenario_inputs label program name expected_inputs =
    let scenario = find_program_scenario label program name in
    if
      not
        (String.equal
           (Model.scenario_boundary_kind_name scenario.Model.boundary)
           "entry-arguments")
    then failwith (label ^ " scenario " ^ name ^ " must use entry arguments");
    let expected_count = List.length expected_inputs in
    let actual_count = List.length scenario.inputs in
    if actual_count <> expected_count then
      failwith
        (Printf.sprintf "%s scenario %s expected %d inputs, got %d" label name
           expected_count actual_count);
    List.iter2
      (fun (compact_name, expected_value) input ->
        if not (String.equal input.Model.compact_name compact_name) then
          failwith
            (Printf.sprintf "%s scenario %s expected input %s, got %s" label
               name compact_name input.Model.compact_name);
        if input.declaration.privacy_role <> Model.Public_entry_input
        then
          failwith
            (Printf.sprintf "%s scenario %s input %s is not an entry argument"
               label name input.Model.compact_name);
        (match (expected_value, input.value) with
        | `Integer expected, Model.Scenario_integer { value; _ } ->
            if value <> expected then
              failwith
                (Printf.sprintf "%s scenario %s expected integer %d, got %d"
                   label name expected value)
        | `Integer_text expected,
          Model.Scenario_integer_text { integer_text; _ } ->
            if not (String.equal integer_text expected) then
              failwith
                (Printf.sprintf "%s scenario %s expected integer text %s, got %s"
                   label name expected integer_text)
        | `Field_text expected,
          Model.Scenario_field_integer_text { integer_text; _ } ->
            if not (String.equal integer_text expected) then
              failwith
                (Printf.sprintf "%s scenario %s expected Field text %s, got %s"
                   label name expected integer_text)
        | `Boolean expected, Model.Scenario_boolean { value; _ } ->
            if value <> expected then
              failwith
                (Printf.sprintf "%s scenario %s expected Boolean %b, got %b"
                   label name expected value)
        | `Bytes expected_bytes,
          Model.Scenario_bytes_hex
            { bytes_hex; semantic_domain; private_payload; _ } ->
            if semantic_domain <> Model.Domain_byte_vector then
              failwith
                (Printf.sprintf
                   "%s scenario %s expected byte-vector payload" label name);
            if private_payload then
              failwith
                (Printf.sprintf
                   "%s scenario %s must not use a private payload" label name);
            let actual_bytes =
              Option.value (Model.byte_length_of_hex bytes_hex) ~default:(-1)
            in
            if actual_bytes <> expected_bytes then
              failwith
                (Printf.sprintf "%s scenario %s expected %d bytes, got %d"
                   label name expected_bytes actual_bytes)
        | `Bytes_hex expected_hex,
          Model.Scenario_bytes_hex
            { bytes_hex; semantic_domain; private_payload; _ } ->
            if semantic_domain <> Model.Domain_byte_vector then
              failwith
                (Printf.sprintf
                   "%s scenario %s expected byte-vector payload" label name);
            if private_payload then
              failwith
                (Printf.sprintf
                   "%s scenario %s must not use a private payload" label name);
            if
              not
                (String.equal (String.lowercase_ascii bytes_hex)
                   (String.lowercase_ascii expected_hex))
            then
              failwith
                (Printf.sprintf "%s scenario %s expected bytes %s, got %s"
                   label name expected_hex bytes_hex)
        | `Vector_count expected_count,
          Model.Scenario_vector_elements
            { elements; element_semantic_domain; private_payload; _ } ->
            if element_semantic_domain <> Model.Domain_byte_vector then
              failwith
                (Printf.sprintf
                   "%s scenario %s expected byte-vector vector elements" label
                   name);
            if private_payload then
              failwith
                (Printf.sprintf
                   "%s scenario %s must not use a private vector payload" label
                   name);
            let actual_count = List.length elements in
            if actual_count <> expected_count then
              failwith
                (Printf.sprintf "%s scenario %s expected vector count %d, got %d"
                   label name expected_count actual_count)
        | _ ->
            failwith
              (Printf.sprintf "%s scenario %s has unexpected value shape"
                 label name))
      )
      expected_inputs scenario.inputs
  in
  let assert_single_entry_scenario label program name compact_name
      expected_value =
    assert_entry_scenario_inputs label program name
      [ (compact_name, expected_value) ]
  in
  let cardano = Model.cardano_scalar_program () in
  assert_model_ids_nonempty "cardano scalar model" cardano;
  assert_target "cardano scalar model" "CARDANO-UPLC-V3" cardano;
  assert_backend "cardano scalar model" "<none>" cardano;
  (match cardano.declarations with
  | [ declaration ] ->
      if declaration.semantic_domain <> Model.Domain_integer then
        failwith "cardano scalar declaration must preserve integer domain";
      if declaration.privacy_role <> Model.Public_entry_input then
        failwith "cardano scalar declaration must be a public entry input"
  | _ -> failwith "cardano scalar model must contain one declaration");
  let midnight = Model.midnight_pure_hash_program () in
  assert_model_ids_nonempty "midnight pure-hash model" midnight;
  assert_target "midnight pure-hash model" "MIDNIGHT-ZKIR-V1" midnight;
  assert_backend "midnight pure-hash model" "official-direct-zkir" midnight;
  if not (program_contains_intrinsic "PERSISTENT-HASH" midnight) then
    failwith "midnight pure-hash model must preserve intrinsic hash intent";
  let pure_hash_replay_scenarios =
    [
      "successful-replay";
      "verified-success";
      "overwide-public-input";
    ]
  in
  assert_model_scenario_names "midnight pure-hash scenarios"
    pure_hash_replay_scenarios midnight;
  List.iter
    (fun name ->
      let expected_hex =
        if String.equal name "overwide-public-input" then
          base_secret_hex ^ "20"
        else base_secret_hex
      in
      assert_single_entry_scenario "midnight pure-hash scenarios" midnight
        name "passing_secret" (`Bytes_hex expected_hex))
    pure_hash_replay_scenarios;
  let disclosed_write = Model.midnight_disclosed_ledger_write_program () in
  assert_model_ids_nonempty "midnight disclosed ledger write model"
    disclosed_write;
  assert_target "midnight disclosed ledger write model" "MIDNIGHT-ZKIR-V1"
    disclosed_write;
  assert_backend "midnight disclosed ledger write model" "official-direct-zkir"
    disclosed_write;
  if program_contains_intrinsic "PERSISTENT-HASH" disclosed_write then
    failwith
      "midnight disclosed ledger write model must not contain hash intent";
  (match disclosed_write.declarations with
  | [ ledger_output; entry_input ] ->
      if ledger_output.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight disclosed ledger write output must preserve integer domain";
      if ledger_output.privacy_role <> Model.Public_ledger_output then
        failwith
          "midnight disclosed ledger write output must be a public ledger output";
      if entry_input.privacy_role <> Model.Public_entry_input then
        failwith
          "midnight disclosed ledger write input must be a public entry input"
  | _ ->
      failwith
        "midnight disclosed ledger write model must contain two declarations");
  assert_single_entry_scenario "midnight disclosed ledger write model"
    disclosed_write "verified-disclosed-write-success" "passing_value"
    (`Integer 7);
  let disclosed_bytes = Model.midnight_disclosed_ledger_bytes_program () in
  assert_model_ids_nonempty "midnight disclosed byte ledger write model"
    disclosed_bytes;
  assert_target "midnight disclosed byte ledger write model" "MIDNIGHT-ZKIR-V1"
    disclosed_bytes;
  assert_backend "midnight disclosed byte ledger write model"
    "official-direct-zkir" disclosed_bytes;
  if program_contains_intrinsic "PERSISTENT-HASH" disclosed_bytes then
    failwith
      "midnight disclosed byte ledger write model must not contain hash intent";
  (match disclosed_bytes.declarations with
  | [ ledger_output; entry_input ] ->
      if ledger_output.semantic_domain <> Model.Domain_byte_vector then
        failwith
          "midnight disclosed byte ledger write output must preserve byte-vector domain";
      if ledger_output.privacy_role <> Model.Public_ledger_output then
        failwith
          "midnight disclosed byte ledger write output must be a public ledger output";
      if entry_input.semantic_domain <> Model.Domain_byte_vector then
        failwith
          "midnight disclosed byte ledger write input must preserve byte-vector domain";
      if entry_input.privacy_role <> Model.Public_entry_input then
        failwith
          "midnight disclosed byte ledger write input must be a public entry input"
  | _ ->
      failwith
        "midnight disclosed byte ledger write model must contain two declarations");
  assert_single_entry_scenario "midnight disclosed byte ledger write model"
    disclosed_bytes "verified-disclosed-bytes-success" "passing_key"
    (`Bytes_hex base_secret_hex);
  let disclosed_field = Model.midnight_disclosed_ledger_field_program () in
  assert_model_ids_nonempty "midnight disclosed Field ledger write model"
    disclosed_field;
  assert_target "midnight disclosed Field ledger write model" "MIDNIGHT-ZKIR-V1"
    disclosed_field;
  assert_backend "midnight disclosed Field ledger write model"
    "official-direct-zkir" disclosed_field;
  if program_contains_intrinsic "PERSISTENT-HASH" disclosed_field then
    failwith
      "midnight disclosed Field ledger write model must not contain hash intent";
  (match disclosed_field.declarations with
  | [ ledger_output; entry_input ] ->
      if ledger_output.semantic_domain <> Model.Domain_field then
        failwith
          "midnight disclosed Field ledger write output must preserve Field domain";
      if ledger_output.privacy_role <> Model.Public_ledger_output then
        failwith
          "midnight disclosed Field ledger write output must be a public ledger output";
      if entry_input.semantic_domain <> Model.Domain_field then
        failwith
          "midnight disclosed Field ledger write input must preserve Field domain";
        if entry_input.privacy_role <> Model.Public_entry_input then
          failwith
            "midnight disclosed Field ledger write input must be a public entry input"
    | _ ->
        failwith
          "midnight disclosed Field ledger write model must contain two declarations");
  assert_single_entry_scenario "midnight disclosed Field ledger write model"
    disclosed_field "verified-disclosed-field-success" "passing_field"
    (`Field_text "42");
  let branch_field =
    Model.midnight_branch_same_target_ledger_field_program ()
  in
  assert_model_ids_nonempty "midnight branch Field ledger write model"
    branch_field;
  assert_target "midnight branch Field ledger write model" "MIDNIGHT-ZKIR-V1"
    branch_field;
  assert_backend "midnight branch Field ledger write model"
    "official-direct-zkir" branch_field;
  if program_contains_intrinsic "PERSISTENT-HASH" branch_field then
    failwith
      "midnight branch Field ledger write model must not contain hash intent";
  (match branch_field.declarations with
  | [ ledger_output; selector; then_field; else_field ] ->
      if ledger_output.semantic_domain <> Model.Domain_field then
        failwith
          "midnight branch Field ledger write output must preserve Field domain";
      if ledger_output.privacy_role <> Model.Public_ledger_output then
        failwith
          "midnight branch Field ledger write output must be a public ledger output";
      if selector.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight branch Field ledger write selector must preserve integer domain";
      if selector.privacy_role <> Model.Public_entry_input then
        failwith
          "midnight branch Field ledger write selector must be a public entry input";
      if then_field.semantic_domain <> Model.Domain_field then
        failwith
          "midnight branch Field ledger write THEN-FIELD must preserve Field domain";
      if else_field.semantic_domain <> Model.Domain_field then
        failwith
          "midnight branch Field ledger write ELSE-FIELD must preserve Field domain";
      if then_field.privacy_role <> Model.Public_entry_input then
        failwith
          "midnight branch Field ledger write THEN-FIELD must be a public entry input";
      if else_field.privacy_role <> Model.Public_entry_input then
        failwith
          "midnight branch Field ledger write ELSE-FIELD must be a public entry input"
  | _ ->
      failwith
        "midnight branch Field ledger write model must contain four declarations");
  (match branch_field.entry_points with
  | [
   {
     public_arguments =
       [
         { compact_name = "selector"; _ };
         { compact_name = "then_field"; _ };
         { compact_name = "else_field"; _ };
       ];
     statements =
       [
         Model.Stmt_if
           {
             condition =
               Model.Expr_intrinsic_call
                 {
                   intrinsic_name = "EQUAL";
                   semantic_domain = Model.Domain_boolean;
                   arguments =
                     [
                       Model.Expr_variable { compact_name = "selector"; _ };
                       Model.Expr_integer { value = 1; _ };
                     ];
                   _;
                 };
             then_statements =
               [
                 Model.Stmt_disclose
                   {
                     source =
                       Model.Expr_variable { compact_name = "then_field"; _ };
                     target =
                       Model.Expr_variable { compact_name = "current_field"; _ };
                     _;
                   };
               ];
             else_statements =
               [
                 Model.Stmt_disclose
                   {
                     source =
                       Model.Expr_variable { compact_name = "else_field"; _ };
                     target =
                       Model.Expr_variable { compact_name = "current_field"; _ };
                     _;
                   };
               ];
             _;
           };
         Model.Stmt_exit_circuit _;
       ];
     _;
   };
  ] ->
      ()
  | _ ->
      failwith
        "midnight branch Field ledger write model must branch selector=1 and disclose both arms to CURRENT-FIELD");
  assert_model_scenario_names "midnight branch Field ledger write scenarios"
    [ "verified-branch-field-ledger-write-success" ] branch_field;
  assert_entry_scenario_inputs "midnight branch Field ledger write scenarios"
    branch_field "verified-branch-field-ledger-write-success"
    [
      ("selector", `Integer 1);
      ("then_field", `Field_text "42");
      ("else_field", `Field_text "77");
    ];
  let branch_boolean =
    Model.midnight_branch_same_target_ledger_boolean_program ()
  in
  assert_model_ids_nonempty "midnight branch Boolean ledger write model"
    branch_boolean;
  assert_target "midnight branch Boolean ledger write model"
    "MIDNIGHT-ZKIR-V1" branch_boolean;
  assert_backend "midnight branch Boolean ledger write model"
    "official-direct-zkir" branch_boolean;
  (match branch_boolean.declarations with
  | [ ledger_output; selector; then_flag; else_flag ] ->
      if ledger_output.semantic_domain <> Model.Domain_boolean then
        failwith
          "midnight branch Boolean ledger write output must preserve Boolean domain";
      if ledger_output.privacy_role <> Model.Public_ledger_output then
        failwith
          "midnight branch Boolean ledger write output must be a public ledger output";
      if selector.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight branch Boolean ledger write selector must preserve integer domain";
      if then_flag.semantic_domain <> Model.Domain_boolean then
        failwith
          "midnight branch Boolean ledger write THEN-FLAG must preserve Boolean domain";
      if else_flag.semantic_domain <> Model.Domain_boolean then
        failwith
          "midnight branch Boolean ledger write ELSE-FLAG must preserve Boolean domain"
  | _ ->
      failwith
        "midnight branch Boolean ledger write model must contain four declarations");
  assert_model_scenario_names "midnight branch Boolean ledger write scenarios"
    [ "verified-branch-boolean-ledger-write-success" ] branch_boolean;
  assert_entry_scenario_inputs "midnight branch Boolean ledger write scenarios"
    branch_boolean "verified-branch-boolean-ledger-write-success"
    [
      ("selector", `Integer 1);
      ("then_flag", `Boolean true);
      ("else_flag", `Boolean false);
    ];
  let branch_bytes =
    Model.midnight_branch_same_target_ledger_bytes_program ()
  in
  assert_model_ids_nonempty "midnight branch bytes ledger write model"
    branch_bytes;
  assert_target "midnight branch bytes ledger write model" "MIDNIGHT-ZKIR-V1"
    branch_bytes;
  assert_backend "midnight branch bytes ledger write model"
    "official-direct-zkir" branch_bytes;
  (match branch_bytes.declarations with
  | [ ledger_output; selector; then_key; else_key ] ->
      if ledger_output.semantic_domain <> Model.Domain_byte_vector then
        failwith
          "midnight branch bytes ledger write output must preserve byte-vector domain";
      if ledger_output.privacy_role <> Model.Public_ledger_output then
        failwith
          "midnight branch bytes ledger write output must be a public ledger output";
      if selector.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight branch bytes ledger write selector must preserve integer domain";
      if then_key.semantic_domain <> Model.Domain_byte_vector then
        failwith
          "midnight branch bytes ledger write THEN-KEY must preserve byte-vector domain";
      if else_key.semantic_domain <> Model.Domain_byte_vector then
        failwith
          "midnight branch bytes ledger write ELSE-KEY must preserve byte-vector domain"
  | _ ->
      failwith
        "midnight branch bytes ledger write model must contain four declarations");
  assert_model_scenario_names "midnight branch bytes ledger write scenarios"
    [ "verified-branch-bytes-ledger-write-success" ] branch_bytes;
  assert_entry_scenario_inputs "midnight branch bytes ledger write scenarios"
    branch_bytes "verified-branch-bytes-ledger-write-success"
    [
      ("selector", `Integer 1);
      ("then_key", `Bytes_hex Model.midnight_branch_then_key_hex);
      ("else_key", `Bytes_hex Model.midnight_branch_else_key_hex);
    ];
  let byte_identity = Model.midnight_byte_identity_program () in
  assert_model_ids_nonempty "midnight byte identity model" byte_identity;
    assert_target "midnight byte identity model" "MIDNIGHT-ZKIR-V1"
      byte_identity;
    assert_backend "midnight byte identity model" "official-direct-zkir"
      byte_identity;
    if not (program_contains_intrinsic "IDENTITY" byte_identity) then
      failwith "midnight byte identity model must preserve identity intent";
    if program_contains_intrinsic "PERSISTENT-HASH" byte_identity then
      failwith "midnight byte identity model must not contain hash intent";
    (match byte_identity.declarations with
    | [ local_output; entry_input ] ->
        if local_output.semantic_domain <> Model.Domain_byte_vector then
          failwith
            "midnight byte identity output must preserve byte-vector domain";
        if local_output.privacy_role <> Model.Local_scratch then
          failwith "midnight byte identity output must be local scratch";
        if entry_input.semantic_domain <> Model.Domain_byte_vector then
          failwith
            "midnight byte identity input must preserve byte-vector domain";
        if entry_input.privacy_role <> Model.Public_entry_input then
          failwith "midnight byte identity input must be a public entry input"
    | _ ->
        failwith "midnight byte identity model must contain two declarations");
    assert_model_scenario_names "midnight byte identity scenarios"
      [ "verified-byte-identity-success"; "byte-identity-short-input" ]
      byte_identity;
    assert_single_entry_scenario "midnight byte identity scenarios"
      byte_identity "verified-byte-identity-success" "source_value"
      (`Bytes 32);
    assert_single_entry_scenario "midnight byte identity scenarios"
      byte_identity "byte-identity-short-input" "source_value" (`Bytes 31);
    let byte5_identity = Model.midnight_byte5_identity_program () in
    assert_model_ids_nonempty "midnight Bytes<5> identity model"
      byte5_identity;
    assert_target "midnight Bytes<5> identity model" "MIDNIGHT-ZKIR-V1"
      byte5_identity;
    assert_backend "midnight Bytes<5> identity model" "official-direct-zkir"
      byte5_identity;
    if not (program_contains_intrinsic "IDENTITY" byte5_identity) then
      failwith "midnight Bytes<5> identity model must preserve identity intent";
    if program_contains_intrinsic "PERSISTENT-HASH" byte5_identity then
      failwith "midnight Bytes<5> identity model must not contain hash intent";
    (match byte5_identity.declarations with
    | [ local_output; entry_input ] ->
        if local_output.semantic_domain <> Model.Domain_byte_vector then
          failwith
            "midnight Bytes<5> identity output must preserve byte-vector domain";
        if local_output.canonical_pic <> Some "PIC X(5)" then
          failwith "midnight Bytes<5> identity output must preserve PIC X(5)";
        if local_output.privacy_role <> Model.Local_scratch then
          failwith "midnight Bytes<5> identity output must be local scratch";
        if entry_input.semantic_domain <> Model.Domain_byte_vector then
          failwith
            "midnight Bytes<5> identity input must preserve byte-vector domain";
        if entry_input.canonical_pic <> Some "PIC X(5)" then
          failwith "midnight Bytes<5> identity input must preserve PIC X(5)";
        if entry_input.privacy_role <> Model.Public_entry_input then
          failwith
            "midnight Bytes<5> identity input must be a public entry input"
    | _ ->
        failwith
          "midnight Bytes<5> identity model must contain two declarations");
    assert_model_scenario_names "midnight Bytes<5> identity scenarios"
      [ "verified-byte5-identity-success" ] byte5_identity;
    assert_single_entry_scenario "midnight Bytes<5> identity scenarios"
      byte5_identity "verified-byte5-identity-success" "source_value"
      (`Bytes 5);
    let uint64_identity = Model.midnight_uint64_identity_program () in
    assert_model_ids_nonempty "midnight Uint64 identity model" uint64_identity;
    assert_target "midnight Uint64 identity model" "MIDNIGHT-ZKIR-V1"
      uint64_identity;
    assert_backend "midnight Uint64 identity model" "official-direct-zkir"
      uint64_identity;
    if not (program_contains_intrinsic "IDENTITY" uint64_identity) then
      failwith "midnight Uint64 identity model must preserve identity intent";
    if program_contains_intrinsic "PERSISTENT-HASH" uint64_identity then
      failwith "midnight Uint64 identity model must not contain hash intent";
    (match uint64_identity.declarations with
    | [ local_output; entry_input ] ->
        if local_output.semantic_domain <> Model.Domain_integer then
          failwith
            "midnight Uint64 identity output must preserve integer domain";
        if local_output.privacy_role <> Model.Local_scratch then
          failwith "midnight Uint64 identity output must be local scratch";
        if entry_input.semantic_domain <> Model.Domain_integer then
          failwith
            "midnight Uint64 identity input must preserve integer domain";
        if entry_input.privacy_role <> Model.Public_entry_input then
          failwith "midnight Uint64 identity input must be a public entry input"
    | _ ->
        failwith
          "midnight Uint64 identity model must contain two declarations");
    assert_model_scenario_names "midnight Uint64 identity scenarios"
      [
        "verified-uint64-identity-success";
        "uint64-identity-negative";
        "uint64-identity-overflow";
      ]
      uint64_identity;
    assert_single_entry_scenario "midnight Uint64 identity scenarios"
      uint64_identity "verified-uint64-identity-success" "source_value"
      (`Integer 42);
    assert_single_entry_scenario "midnight Uint64 identity scenarios"
      uint64_identity "uint64-identity-negative" "source_value" (`Integer (-1));
    assert_single_entry_scenario "midnight Uint64 identity scenarios"
      uint64_identity "uint64-identity-overflow" "source_value"
      (`Integer_text "18446744073709551616");
    let field_identity = Model.midnight_field_identity_program () in
    assert_model_ids_nonempty "midnight Field identity model" field_identity;
    assert_target "midnight Field identity model" "MIDNIGHT-ZKIR-V1"
      field_identity;
    assert_backend "midnight Field identity model" "official-direct-zkir"
      field_identity;
    if not (program_contains_intrinsic "IDENTITY" field_identity) then
      failwith "midnight Field identity model must preserve identity intent";
    if program_contains_intrinsic "PERSISTENT-HASH" field_identity then
      failwith "midnight Field identity model must not contain hash intent";
    (match field_identity.declarations with
    | [ local_output; entry_input ] ->
        if local_output.semantic_domain <> Model.Domain_field then
          failwith "midnight Field identity output must preserve Field domain";
        if local_output.privacy_role <> Model.Local_scratch then
          failwith "midnight Field identity output must be local scratch";
        if entry_input.semantic_domain <> Model.Domain_field then
          failwith "midnight Field identity input must preserve Field domain";
        if entry_input.privacy_role <> Model.Public_entry_input then
          failwith
            "midnight Field identity input must be a public entry input"
    | _ ->
        failwith "midnight Field identity model must contain two declarations");
    assert_model_scenario_names "midnight Field identity scenarios"
      [
        "verified-field-identity-success";
        "field-identity-over-modulus";
        "field-identity-wrong-domain";
      ]
      field_identity;
    assert_single_entry_scenario "midnight Field identity scenarios"
      field_identity "verified-field-identity-success" "source_field"
      (`Field_text "42");
    assert_single_entry_scenario "midnight Field identity scenarios"
      field_identity "field-identity-over-modulus" "source_field"
      (`Field_text (Cabol_midnight.Field_policy.modulus ^ "0"));
    assert_single_entry_scenario "midnight Field identity scenarios"
      field_identity "field-identity-wrong-domain" "source_field"
      (`Bytes_hex "00");
    let boolean_identity = Model.midnight_boolean_identity_program () in
    assert_model_ids_nonempty "midnight Boolean identity model" boolean_identity;
    assert_target "midnight Boolean identity model" "MIDNIGHT-ZKIR-V1"
      boolean_identity;
    assert_backend "midnight Boolean identity model" "official-direct-zkir"
      boolean_identity;
    if not (program_contains_intrinsic "IDENTITY" boolean_identity) then
      failwith "midnight Boolean identity model must preserve identity intent";
    if program_contains_intrinsic "PERSISTENT-HASH" boolean_identity then
      failwith "midnight Boolean identity model must not contain hash intent";
    (match boolean_identity.declarations with
    | [ local_output; entry_input ] ->
        if local_output.semantic_domain <> Model.Domain_boolean then
          failwith
            "midnight Boolean identity output must preserve Boolean domain";
        if local_output.privacy_role <> Model.Local_scratch then
          failwith "midnight Boolean identity output must be local scratch";
        if entry_input.semantic_domain <> Model.Domain_boolean then
          failwith "midnight Boolean identity input must preserve Boolean domain";
        if entry_input.privacy_role <> Model.Public_entry_input then
          failwith
            "midnight Boolean identity input must be a public entry input"
    | _ ->
        failwith
          "midnight Boolean identity model must contain two declarations");
    assert_model_scenario_names "midnight Boolean identity scenarios"
      [
        "verified-boolean-identity-success";
        "verified-boolean-identity-false-success";
        "boolean-identity-wrong-domain";
      ]
      boolean_identity;
    assert_single_entry_scenario "midnight Boolean identity scenarios"
      boolean_identity "verified-boolean-identity-success" "flag"
      (`Boolean true);
    assert_single_entry_scenario "midnight Boolean identity scenarios"
      boolean_identity "verified-boolean-identity-false-success" "flag"
      (`Boolean false);
    assert_single_entry_scenario "midnight Boolean identity scenarios"
      boolean_identity "boolean-identity-wrong-domain" "flag" (`Integer 1);
    let witness_hash = Model.midnight_witness_hash_disclosure_program () in
    assert_model_ids_nonempty "midnight witness hash disclosure model"
      witness_hash;
  assert_target "midnight witness hash disclosure model" "MIDNIGHT-ZKIR-V1"
    witness_hash;
  assert_backend "midnight witness hash disclosure model"
    "official-direct-zkir" witness_hash;
  if not (program_contains_intrinsic "PERSISTENT-HASH" witness_hash) then
    failwith
      "midnight witness hash disclosure model must preserve intrinsic hash intent";
  (match witness_hash.declarations with
  | [ domain; derived; ledger_output; witness_secret ] ->
      if domain.privacy_role <> Model.Source_only then
        failwith
          "midnight witness hash domain separator must be source-only working storage";
      if derived.privacy_role <> Model.Local_scratch then
        failwith "midnight witness hash derived key must be local scratch";
      if ledger_output.privacy_role <> Model.Public_ledger_output then
        failwith
          "midnight witness hash author key must be a public ledger output";
      if witness_secret.privacy_role <> Model.Private_witness_input then
        failwith
          "midnight witness hash secret key must be a private witness input"
  | _ ->
      failwith
        "midnight witness hash disclosure model must contain four declarations");
  let bulletin = Model.midnight_privacy_bulletin_board_program () in
  assert_model_ids_nonempty "midnight privacy bulletin board model" bulletin;
  assert_target "midnight privacy bulletin board model" "MIDNIGHT-ZKIR-V1"
    bulletin;
  assert_backend "midnight privacy bulletin board model" "official-direct-zkir"
    bulletin;
  if not (program_contains_intrinsic "PERSISTENT-HASH" bulletin) then
    failwith
      "midnight privacy bulletin board model must preserve intrinsic hash intent";
  (match bulletin.entry_points with
  | [ post; clear ] ->
      assert_string_equal "midnight privacy bulletin board post compact"
        "post_message" post.compact_name;
      assert_string_equal "midnight privacy bulletin board clear compact"
        "clear_message" clear.compact_name;
      (match post.expected_outcome with
      | Model.Expect_success { ledger_writes; _ } ->
          assert_string_list_equal
            "midnight privacy bulletin board post ledger writes"
            [ "board_status"; "current_message"; "author_public_key" ]
            ledger_writes
      | Model.Expect_failure _ ->
          failwith "midnight privacy bulletin board post must be successful");
      (match clear.expected_outcome with
      | Model.Expect_success { ledger_writes; _ } ->
          assert_string_list_equal
            "midnight privacy bulletin board clear ledger writes"
            [ "board_status"; "current_message"; "author_public_key" ]
            ledger_writes
      | Model.Expect_failure _ ->
          failwith "midnight privacy bulletin board clear must be successful")
  | entries ->
      failwith
        (Printf.sprintf
           "midnight privacy bulletin board model must contain two entries, got %d"
           (List.length entries)));
  (match bulletin.declarations with
  | [
   domain;
   derived;
   board_status;
   current_message;
   author_public_key;
   witness_secret;
   passing_message;
  ] ->
      if domain.privacy_role <> Model.Source_only then
        failwith
          "midnight privacy bulletin board domain separator must be source-only";
      if derived.privacy_role <> Model.Local_scratch then
        failwith
          "midnight privacy bulletin board derived key must be local scratch";
      if board_status.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight privacy bulletin board status must preserve integer domain";
      if board_status.privacy_role <> Model.Public_ledger_output then
        failwith
          "midnight privacy bulletin board status must be a public ledger output";
      if current_message.semantic_domain <> Model.Domain_bytes then
        failwith
          "midnight privacy bulletin board message must preserve PIC X bytes domain";
      if current_message.privacy_role <> Model.Public_ledger_output then
        failwith
          "midnight privacy bulletin board message must be a public ledger output";
      if author_public_key.semantic_domain <> Model.Domain_byte_vector then
        failwith
          "midnight privacy bulletin board author key must preserve byte-vector domain";
      if author_public_key.privacy_role <> Model.Public_ledger_output then
        failwith
          "midnight privacy bulletin board author key must be a public ledger output";
      if witness_secret.privacy_role <> Model.Private_witness_input then
        failwith
          "midnight privacy bulletin board secret must be a private witness input";
      if passing_message.privacy_role <> Model.Public_entry_input then
        failwith
          "midnight privacy bulletin board message argument must be a public entry input"
  | _ ->
      failwith
        "midnight privacy bulletin board model must contain seven declarations");
  let bulletin_replay_scenarios =
    [
      "verified-incomplete-replay-coverage:post_message-entry-arguments";
      "verified-incomplete-replay-coverage:post_message-ledger-snapshots";
      "verified-incomplete-replay-coverage:post_message-witness-return";
      "verified-bulletin-bundle-success:post_message-entry-arguments";
      "verified-bulletin-bundle-success:post_message-ledger-snapshots";
      "verified-bulletin-bundle-success:post_message-witness-return";
      "verified-bulletin-bundle-success:clear_message-entry-arguments";
      "verified-bulletin-bundle-success:clear_message-ledger-snapshots";
      "verified-bulletin-bundle-success:clear_message-witness-return";
    ]
  in
  assert_model_scenario_names "midnight privacy bulletin board scenarios"
    bulletin_replay_scenarios bulletin;
  let assert_bulletin_scenario label name boundary expected =
    let scenario = find_program_scenario label bulletin name in
    if
      not
        (String.equal
           (Model.scenario_boundary_kind_name scenario.Model.boundary)
           boundary)
    then
      failwith
        (Printf.sprintf "%s scenario %s expected boundary %s, got %s" label
           name boundary
           (Model.scenario_boundary_kind_name scenario.Model.boundary));
    if List.length scenario.inputs <> List.length expected then
      failwith
        (Printf.sprintf "%s scenario %s expected %d inputs, got %d" label name
           (List.length expected) (List.length scenario.inputs));
    List.iter2
      (fun (compact_name, privacy_role, domain, private_payload, value_check)
           input ->
        if not (String.equal input.Model.compact_name compact_name) then
          failwith
            (Printf.sprintf "%s scenario %s expected input %s, got %s" label
               name compact_name input.Model.compact_name);
        if input.declaration.privacy_role <> privacy_role then
          failwith
            (Printf.sprintf
               "%s scenario %s input %s has unexpected privacy role" label
               name compact_name);
        if input.declaration.semantic_domain <> domain then
          failwith
            (Printf.sprintf
               "%s scenario %s input %s declaration/domain drifted" label
               name compact_name);
        if Model.scenario_value_domain input.value <> domain then
          failwith
            (Printf.sprintf
               "%s scenario %s input %s value/domain drifted" label name
               compact_name);
        if Model.scenario_value_private_payload input.value <> private_payload
        then
          failwith
            (Printf.sprintf
               "%s scenario %s input %s private payload flag drifted" label
               name compact_name);
        value_check input.value)
      expected scenario.inputs
  in
  let bytes_hex_equals label expected value =
    match value with
    | Model.Scenario_bytes_hex { bytes_hex; _ }
      when String.equal (String.lowercase_ascii bytes_hex)
             (String.lowercase_ascii expected) ->
        ()
    | Model.Scenario_bytes_hex { bytes_hex; _ } ->
        failwith
          (Printf.sprintf "%s expected bytes %s, got %s" label expected
             bytes_hex)
    | _ -> failwith (label ^ " expected bytes payload")
  in
  let integer_equals label expected value =
    match value with
    | Model.Scenario_integer { value; _ } when value = expected -> ()
    | Model.Scenario_integer { value; _ } ->
        failwith
          (Printf.sprintf "%s expected integer %d, got %d" label expected value)
    | _ -> failwith (label ^ " expected integer payload")
  in
  let assert_post_rows scenario_name =
    let label = "midnight privacy bulletin board " ^ scenario_name in
    assert_bulletin_scenario label
      (scenario_name ^ ":post_message-entry-arguments")
      "entry-arguments"
      [
        ( "passing_message",
          Model.Public_entry_input,
          Model.Domain_bytes,
          false,
          bytes_hex_equals (label ^ " passing_message")
            Model.midnight_bulletin_message_hex );
      ];
    assert_bulletin_scenario label
      (scenario_name ^ ":post_message-ledger-snapshots")
      "ledger-snapshots"
      [
        ( "board_status",
          Model.Public_ledger_snapshot,
          Model.Domain_integer,
          false,
          integer_equals (label ^ " board_status") 0 );
      ];
    assert_bulletin_scenario label
      (scenario_name ^ ":post_message-witness-return")
      "witness-return"
      [
        ( "get_local_witness",
          Model.Private_witness_input,
          Model.Domain_byte_vector,
          true,
          bytes_hex_equals (label ^ " witness")
            Model.midnight_bulletin_secret_hex );
      ]
  in
  assert_post_rows "verified-incomplete-replay-coverage";
  assert_post_rows "verified-bulletin-bundle-success";
  assert_bulletin_scenario
    "midnight privacy bulletin board verified-bulletin-bundle-success"
    "verified-bulletin-bundle-success:clear_message-entry-arguments"
    "entry-arguments" [];
  assert_bulletin_scenario
    "midnight privacy bulletin board verified-bulletin-bundle-success"
    "verified-bulletin-bundle-success:clear_message-ledger-snapshots"
    "ledger-snapshots"
    [
      ( "board_status",
        Model.Public_ledger_snapshot,
        Model.Domain_integer,
        false,
        integer_equals
          "midnight privacy bulletin board clear board_status" 1 );
      ( "author_public_key",
        Model.Public_ledger_snapshot,
        Model.Domain_byte_vector,
        false,
        bytes_hex_equals
          "midnight privacy bulletin board clear author_public_key"
          Model.midnight_bulletin_author_hex );
    ];
  assert_bulletin_scenario
    "midnight privacy bulletin board verified-bulletin-bundle-success"
    "verified-bulletin-bundle-success:clear_message-witness-return"
    "witness-return"
    [
      ( "get_local_witness",
        Model.Private_witness_input,
        Model.Domain_byte_vector,
        true,
        bytes_hex_equals "midnight privacy bulletin board clear witness"
          Model.midnight_bulletin_secret_hex );
    ];
  let read_only = Model.midnight_read_only_ledger_program () in
  assert_model_ids_nonempty "midnight read-only ledger model" read_only;
  assert_target "midnight read-only ledger model" "MIDNIGHT-ZKIR-V1"
    read_only;
  assert_backend "midnight read-only ledger model" "official-direct-zkir"
    read_only;
  if program_contains_intrinsic "PERSISTENT-HASH" read_only then
    failwith "midnight read-only ledger model must not contain hash intent";
  (match read_only.declarations with
  | [ declaration ] ->
      if declaration.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight read-only ledger declaration must preserve integer domain";
      if declaration.privacy_role <> Model.Public_ledger_snapshot then
        failwith
          "midnight read-only ledger declaration must be a ledger snapshot"
  | _ -> failwith "midnight read-only ledger model must contain one declaration");
  assert_model_scenario_names "midnight read-only ledger scenarios"
    [ "verified-ledger-success"; "ledger-snapshot-overflow" ]
    read_only;
  assert_single_ledger_scenario "midnight read-only ledger scenarios"
    read_only "verified-ledger-success" "current_value" (`Integer 7);
  assert_single_ledger_scenario "midnight read-only ledger scenarios"
    read_only "ledger-snapshot-overflow" "current_value"
    (`Integer_text "18446744073709551616");
  let read_only_bytes = Model.midnight_read_only_ledger_bytes_program () in
  assert_model_ids_nonempty "midnight byte read-only ledger model"
    read_only_bytes;
  assert_target "midnight byte read-only ledger model" "MIDNIGHT-ZKIR-V1"
    read_only_bytes;
  assert_backend "midnight byte read-only ledger model" "official-direct-zkir"
    read_only_bytes;
  if program_contains_intrinsic "PERSISTENT-HASH" read_only_bytes then
    failwith "midnight byte read-only ledger model must not contain hash intent";
  (match read_only_bytes.declarations with
  | [ declaration ] ->
      if declaration.semantic_domain <> Model.Domain_byte_vector then
        failwith
          "midnight byte read-only ledger declaration must preserve \
           byte-vector domain";
      if declaration.privacy_role <> Model.Public_ledger_snapshot then
        failwith
          "midnight byte read-only ledger declaration must be a ledger \
           snapshot"
  | _ ->
      failwith
        "midnight byte read-only ledger model must contain one declaration");
  assert_model_scenario_names "midnight byte read-only ledger scenarios"
    [ "verified-ledger-bytes-success"; "ledger-bytes-short-snapshot" ]
    read_only_bytes;
  assert_single_ledger_scenario "midnight byte read-only ledger scenarios"
    read_only_bytes "verified-ledger-bytes-success" "ledger_key"
    (`Bytes 32);
  assert_single_ledger_scenario "midnight byte read-only ledger scenarios"
    read_only_bytes "ledger-bytes-short-snapshot" "ledger_key"
    (`Bytes 31);
  let read_only_group_leaf =
    Model.midnight_read_only_ledger_group_leaf_program ()
  in
  assert_model_ids_nonempty
    "midnight group-leaf read-only ledger model" read_only_group_leaf;
  assert_target "midnight group-leaf read-only ledger model"
    "MIDNIGHT-ZKIR-V1" read_only_group_leaf;
  assert_backend "midnight group-leaf read-only ledger model"
    "official-direct-zkir" read_only_group_leaf;
  if program_contains_intrinsic "PERSISTENT-HASH" read_only_group_leaf then
    failwith
      "midnight group-leaf read-only ledger model must not contain hash intent";
  (match read_only_group_leaf.declarations with
  | [ account_nonce; account_key ] ->
      if account_nonce.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight group-leaf nonce declaration must preserve integer domain";
      if account_nonce.privacy_role <> Model.Public_ledger_snapshot then
        failwith "midnight group-leaf nonce must be a ledger snapshot";
      if account_key.semantic_domain <> Model.Domain_byte_vector then
        failwith
          "midnight group-leaf key declaration must preserve byte-vector domain";
      if account_key.privacy_role <> Model.Public_ledger_snapshot then
        failwith "midnight group-leaf key must be a ledger snapshot"
  | _ ->
      failwith
        "midnight group-leaf read-only ledger model must contain two \
         declarations");
  assert_model_scenario_names "midnight group-leaf read-only ledger scenarios"
    [ "verified-ledger-group-leaf-success" ]
    read_only_group_leaf;
  assert_single_ledger_scenario
    "midnight group-leaf read-only ledger scenarios" read_only_group_leaf
    "verified-ledger-group-leaf-success" "account_nonce" (`Integer 42);
  let byte_constant = Model.midnight_fixed_byte_constant_program () in
  assert_model_ids_nonempty "midnight fixed-byte constant model" byte_constant;
  assert_target "midnight fixed-byte constant model" "MIDNIGHT-ZKIR-V1"
    byte_constant;
  assert_backend "midnight fixed-byte constant model" "official-direct-zkir"
    byte_constant;
  if program_contains_intrinsic "PERSISTENT-HASH" byte_constant then
    failwith "midnight fixed-byte constant model must not contain hash intent";
  (match byte_constant.declarations with
  | [ declaration ] ->
      if declaration.semantic_domain <> Model.Domain_byte_vector then
        failwith
          "midnight fixed-byte constant declaration must preserve byte-vector \
           domain";
      if declaration.privacy_role <> Model.Local_scratch then
        failwith
          "midnight fixed-byte constant declaration must be local scratch"
  | _ ->
      failwith "midnight fixed-byte constant model must contain one declaration");
  assert_model_scenario_names "midnight fixed-byte constant scenarios"
    [ "verified-byte-constant-success" ] byte_constant;
  assert_entry_scenario_inputs "midnight fixed-byte constant scenarios"
    byte_constant "verified-byte-constant-success" [];
  let string_concat = Model.midnight_string_fixed_byte_concat_program () in
  assert_model_ids_nonempty "midnight STRING fixed-byte concat model"
    string_concat;
  assert_target "midnight STRING fixed-byte concat model" "MIDNIGHT-ZKIR-V1"
    string_concat;
  assert_backend "midnight STRING fixed-byte concat model"
    "official-direct-zkir" string_concat;
  if program_contains_intrinsic "PERSISTENT-HASH" string_concat then
    failwith
      "midnight STRING fixed-byte concat model must not contain hash intent";
  (match string_concat.declarations with
  | [ joined; part_a; part_b ] ->
      if joined.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight STRING concat result must preserve byte-vector domain";
      if joined.privacy_role <> Model.Local_scratch then
        failwith "midnight STRING concat result must be local scratch";
      if part_a.privacy_role <> Model.Public_entry_input then
        failwith "midnight STRING concat part A must be a public entry input";
      if part_b.privacy_role <> Model.Public_entry_input then
        failwith "midnight STRING concat part B must be a public entry input";
      if part_a.canonical_pic <> Some "PIC X(2)" then
        failwith "midnight STRING concat part A must preserve Bytes<2>";
      if part_b.canonical_pic <> Some "PIC X(3)" then
        failwith "midnight STRING concat part B must preserve Bytes<3>"
  | _ ->
      failwith
        "midnight STRING fixed-byte concat model must contain three declarations");
  assert_model_scenario_names "midnight STRING fixed-byte concat scenarios"
    [ "verified-string-fixed-byte-concat-success" ]
    string_concat;
  assert_entry_scenario_inputs
    "midnight STRING fixed-byte concat scenarios" string_concat
    "verified-string-fixed-byte-concat-success"
    [ ("part_a", `Bytes_hex "4142"); ("part_b", `Bytes_hex "434445") ];
  let constant_concat = Model.midnight_constant_bytes_concat_program () in
  assert_model_ids_nonempty "midnight constant byte concat model"
    constant_concat;
  assert_target "midnight constant byte concat model" "MIDNIGHT-ZKIR-V1"
    constant_concat;
  assert_backend "midnight constant byte concat model" "official-direct-zkir"
    constant_concat;
  if program_contains_intrinsic "PERSISTENT-HASH" constant_concat then
    failwith
      "midnight constant byte concat model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" constant_concat then
    failwith
      "midnight constant byte concat model must not contain identity intent";
  (match constant_concat.declarations with
  | [ joined; part_a; part_b ] ->
      List.iter
        (fun (label, declaration) ->
          if declaration.Model.semantic_domain <> Model.Domain_byte_vector then
            failwith
              (Printf.sprintf
                 "midnight constant byte concat %s must be byte-vector" label);
          if declaration.privacy_role <> Model.Local_scratch then
            failwith
              (Printf.sprintf
                 "midnight constant byte concat %s must be local scratch"
                 label))
        [ ("joined", joined); ("part A", part_a); ("part B", part_b) ];
      if joined.canonical_pic <> Some "PIC X(5)" then
        failwith "midnight constant byte concat result must preserve Bytes<5>";
      if part_a.canonical_pic <> Some "PIC X(2)" then
        failwith "midnight constant byte concat part A must preserve Bytes<2>";
      if part_b.canonical_pic <> Some "PIC X(3)" then
        failwith "midnight constant byte concat part B must preserve Bytes<3>"
  | _ ->
      failwith
        "midnight constant byte concat model must contain three declarations");
  assert_model_scenario_names "midnight constant byte concat scenarios"
    [ "verified-constant-bytes-concat-success" ]
    constant_concat;
  assert_entry_scenario_inputs "midnight constant byte concat scenarios"
    constant_concat "verified-constant-bytes-concat-success" [];
  let runtime_string = Model.midnight_runtime_string_delimiter_program () in
  assert_model_ids_nonempty "midnight runtime STRING delimiter model"
    runtime_string;
  assert_target "midnight runtime STRING delimiter model" "MIDNIGHT-ZKIR-V1"
    runtime_string;
  assert_backend "midnight runtime STRING delimiter model"
    "official-direct-zkir" runtime_string;
  if program_contains_intrinsic "PERSISTENT-HASH" runtime_string then
    failwith
      "midnight runtime STRING delimiter model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" runtime_string then
    failwith
      "midnight runtime STRING delimiter model must not contain identity intent";
  (match runtime_string.declarations with
  | [ source_value; joined; delim ] ->
      if source_value.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight runtime STRING source must be byte-vector";
      if source_value.privacy_role <> Model.Local_scratch then
        failwith "midnight runtime STRING source must be local scratch";
      if source_value.canonical_pic <> Some "PIC X(5)" then
        failwith "midnight runtime STRING source must preserve Bytes<5>";
      if joined.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight runtime STRING result must be byte-vector";
      if joined.privacy_role <> Model.Local_scratch then
        failwith "midnight runtime STRING result must be local scratch";
      if joined.canonical_pic <> Some "PIC X(2)" then
        failwith "midnight runtime STRING result must preserve Bytes<2>";
      if delim.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight runtime STRING delimiter must be byte-vector";
      if delim.privacy_role <> Model.Public_entry_input then
        failwith "midnight runtime STRING delimiter must be public";
      if delim.canonical_pic <> Some "PIC X(1)" then
        failwith "midnight runtime STRING delimiter must preserve Bytes<1>"
  | _ ->
      failwith
        "midnight runtime STRING delimiter model must contain three declarations");
  assert_model_scenario_names "midnight runtime STRING delimiter scenarios"
    [ "verified-runtime-string-delimiter-success" ]
    runtime_string;
  assert_single_entry_scenario "midnight runtime STRING delimiter scenarios"
    runtime_string "verified-runtime-string-delimiter-success" "delim"
    (`Bytes_hex "2d");
  let runtime_unstring = Model.midnight_runtime_unstring_delimiter_program () in
  assert_model_ids_nonempty "midnight runtime UNSTRING delimiter model"
    runtime_unstring;
  assert_target "midnight runtime UNSTRING delimiter model" "MIDNIGHT-ZKIR-V1"
    runtime_unstring;
  assert_backend "midnight runtime UNSTRING delimiter model"
    "official-direct-zkir" runtime_unstring;
  if program_contains_intrinsic "PERSISTENT-HASH" runtime_unstring then
    failwith
      "midnight runtime UNSTRING delimiter model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" runtime_unstring then
    failwith
      "midnight runtime UNSTRING delimiter model must not contain identity intent";
  (match runtime_unstring.declarations with
  | [ left_part; right_part; joined; source_value; delim ] ->
      List.iter
        (fun (label, declaration) ->
          if declaration.Model.semantic_domain <> Model.Domain_byte_vector then
            failwith
              (Printf.sprintf
                 "midnight runtime UNSTRING %s must be byte-vector" label))
        [
          ("left target", left_part);
          ("right target", right_part);
          ("joined result", joined);
          ("source", source_value);
          ("delimiter", delim);
        ];
      if left_part.privacy_role <> Model.Local_scratch then
        failwith "midnight runtime UNSTRING left target must be local scratch";
      if right_part.privacy_role <> Model.Local_scratch then
        failwith "midnight runtime UNSTRING right target must be local scratch";
      if joined.privacy_role <> Model.Local_scratch then
        failwith "midnight runtime UNSTRING joined result must be local scratch";
      if source_value.privacy_role <> Model.Public_entry_input then
        failwith "midnight runtime UNSTRING source must be public";
      if delim.privacy_role <> Model.Public_entry_input then
        failwith "midnight runtime UNSTRING delimiter must be public";
      if left_part.canonical_pic <> Some "PIC X(2)" then
        failwith "midnight runtime UNSTRING left target must preserve Bytes<2>";
      if right_part.canonical_pic <> Some "PIC X(2)" then
        failwith "midnight runtime UNSTRING right target must preserve Bytes<2>";
      if joined.canonical_pic <> Some "PIC X(4)" then
        failwith "midnight runtime UNSTRING joined result must preserve Bytes<4>";
      if source_value.canonical_pic <> Some "PIC X(5)" then
        failwith "midnight runtime UNSTRING source must preserve Bytes<5>";
      if delim.canonical_pic <> Some "PIC X(1)" then
        failwith "midnight runtime UNSTRING delimiter must preserve Bytes<1>"
  | _ ->
      failwith
        "midnight runtime UNSTRING delimiter model must contain five declarations");
  assert_model_scenario_names "midnight runtime UNSTRING delimiter scenarios"
    [ "verified-runtime-unstring-delimiter-success" ]
    runtime_unstring;
  assert_entry_scenario_inputs
    "midnight runtime UNSTRING delimiter scenarios" runtime_unstring
    "verified-runtime-unstring-delimiter-success"
    [
      ("source_value", `Bytes_hex "41427c4344");
      ("delim", `Bytes_hex "7c");
    ];
  let runtime_string_pointer =
    Model.midnight_runtime_string_pointer_program ()
  in
  assert_model_ids_nonempty "midnight runtime STRING pointer model"
    runtime_string_pointer;
  assert_target "midnight runtime STRING pointer model" "MIDNIGHT-ZKIR-V1"
    runtime_string_pointer;
  assert_backend "midnight runtime STRING pointer model"
    "official-direct-zkir" runtime_string_pointer;
  if program_contains_intrinsic "PERSISTENT-HASH" runtime_string_pointer then
    failwith
      "midnight runtime STRING pointer model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" runtime_string_pointer then
    failwith
      "midnight runtime STRING pointer model must not contain identity intent";
  (match runtime_string_pointer.declarations with
  | [ source_value; joined; ptr; delim; input_ptr ] ->
      if source_value.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight runtime STRING pointer source must be byte-vector";
      if source_value.privacy_role <> Model.Local_scratch then
        failwith "midnight runtime STRING pointer source must be local";
      if source_value.canonical_pic <> Some "PIC X(5)" then
        failwith "midnight runtime STRING pointer source must preserve Bytes<5>";
      if joined.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight runtime STRING pointer result must be byte-vector";
      if joined.privacy_role <> Model.Local_scratch then
        failwith "midnight runtime STRING pointer result must be local";
      if joined.canonical_pic <> Some "PIC X(5)" then
        failwith "midnight runtime STRING pointer result must preserve Bytes<5>";
      if ptr.semantic_domain <> Model.Domain_integer then
        failwith "midnight runtime STRING pointer cell must be integer";
      if ptr.privacy_role <> Model.Local_scratch then
        failwith "midnight runtime STRING pointer cell must be local";
      if input_ptr.semantic_domain <> Model.Domain_integer then
        failwith "midnight runtime STRING pointer input must be integer";
      if input_ptr.privacy_role <> Model.Public_entry_input then
        failwith "midnight runtime STRING pointer input must be public";
      if delim.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight runtime STRING pointer delimiter must be byte-vector";
      if delim.privacy_role <> Model.Public_entry_input then
        failwith "midnight runtime STRING pointer delimiter must be public"
  | _ ->
      failwith
        "midnight runtime STRING pointer model must contain five declarations");
  assert_model_scenario_names "midnight runtime STRING pointer scenarios"
    [ "verified-runtime-string-pointer-success" ]
    runtime_string_pointer;
  assert_entry_scenario_inputs
    "midnight runtime STRING pointer scenarios" runtime_string_pointer
    "verified-runtime-string-pointer-success"
    [ ("delim", `Bytes_hex "2d"); ("input_ptr", `Integer 3) ];
  let runtime_unstring_pointer =
    Model.midnight_runtime_unstring_pointer_program ()
  in
  assert_model_ids_nonempty "midnight runtime UNSTRING pointer model"
    runtime_unstring_pointer;
  assert_target "midnight runtime UNSTRING pointer model" "MIDNIGHT-ZKIR-V1"
    runtime_unstring_pointer;
  assert_backend "midnight runtime UNSTRING pointer model"
    "official-direct-zkir" runtime_unstring_pointer;
  if program_contains_intrinsic "PERSISTENT-HASH" runtime_unstring_pointer then
    failwith
      "midnight runtime UNSTRING pointer model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" runtime_unstring_pointer then
    failwith
      "midnight runtime UNSTRING pointer model must not contain identity intent";
  (match runtime_unstring_pointer.declarations with
  | [ source_value; scan_ptr; left_part; right_part; joined; input_ptr ] ->
      List.iter
        (fun (label, declaration, width) ->
          if declaration.Model.semantic_domain <> Model.Domain_byte_vector then
            failwith
              (Printf.sprintf
                 "midnight runtime UNSTRING pointer %s must be byte-vector"
                 label);
          if declaration.canonical_pic <> Some (Printf.sprintf "PIC X(%d)" width)
          then
            failwith
              (Printf.sprintf
                 "midnight runtime UNSTRING pointer %s must preserve Bytes<%d>"
                 label width))
        [
          ("source", source_value, 5);
          ("left target", left_part, 1);
          ("right target", right_part, 2);
          ("joined result", joined, 3);
        ];
      if source_value.privacy_role <> Model.Local_scratch then
        failwith "midnight runtime UNSTRING pointer source must be local";
      if scan_ptr.semantic_domain <> Model.Domain_integer then
        failwith "midnight runtime UNSTRING pointer cell must be integer";
      if scan_ptr.privacy_role <> Model.Local_scratch then
        failwith "midnight runtime UNSTRING pointer cell must be local";
      if input_ptr.semantic_domain <> Model.Domain_integer then
        failwith "midnight runtime UNSTRING pointer input must be integer";
      if input_ptr.privacy_role <> Model.Public_entry_input then
        failwith "midnight runtime UNSTRING pointer input must be public"
  | _ ->
      failwith
        "midnight runtime UNSTRING pointer model must contain six declarations");
  assert_model_scenario_names "midnight runtime UNSTRING pointer scenarios"
    [ "verified-runtime-unstring-pointer-success" ]
    runtime_unstring_pointer;
  assert_single_entry_scenario "midnight runtime UNSTRING pointer scenarios"
    runtime_unstring_pointer "verified-runtime-unstring-pointer-success"
    "input_ptr" (`Integer 2);
  let fixed_byte_length = Model.midnight_fixed_byte_length_program () in
  assert_model_ids_nonempty "midnight fixed-byte LENGTH OF model"
    fixed_byte_length;
  assert_target "midnight fixed-byte LENGTH OF model" "MIDNIGHT-ZKIR-V1"
    fixed_byte_length;
  assert_backend "midnight fixed-byte LENGTH OF model"
    "official-direct-zkir" fixed_byte_length;
  if program_contains_intrinsic "PERSISTENT-HASH" fixed_byte_length then
    failwith
      "midnight fixed-byte LENGTH OF model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" fixed_byte_length then
    failwith
      "midnight fixed-byte LENGTH OF model must not contain identity intent";
  (match fixed_byte_length.declarations with
  | [ out_length; source_value ] ->
      if out_length.semantic_domain <> Model.Domain_integer then
        failwith "midnight fixed-byte LENGTH OF output must be integer";
      if out_length.privacy_role <> Model.Local_scratch then
        failwith "midnight fixed-byte LENGTH OF output must be local scratch";
      if source_value.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight fixed-byte LENGTH OF input must be byte-vector";
      if source_value.privacy_role <> Model.Public_entry_input then
        failwith "midnight fixed-byte LENGTH OF input must be public";
      if source_value.canonical_pic <> Some "PIC X(32)" then
        failwith "midnight fixed-byte LENGTH OF input must preserve Bytes<32>"
  | _ ->
      failwith
        "midnight fixed-byte LENGTH OF model must contain two declarations");
  assert_model_scenario_names "midnight fixed-byte LENGTH OF scenarios"
    [ "verified-fixed-byte-length-success" ]
    fixed_byte_length;
  assert_single_entry_scenario "midnight fixed-byte LENGTH OF scenarios"
    fixed_byte_length "verified-fixed-byte-length-success" "source_value"
    (`Bytes_hex base_secret_hex);
  let vector_length = Model.midnight_vector_length_program () in
  assert_model_ids_nonempty "midnight vector LENGTH OF model" vector_length;
  assert_target "midnight vector LENGTH OF model" "MIDNIGHT-ZKIR-V1"
    vector_length;
  assert_backend "midnight vector LENGTH OF model" "official-direct-zkir"
    vector_length;
  (match vector_length.declarations with
  | [ out_length; allowed_keys ] ->
      if out_length.semantic_domain <> Model.Domain_integer then
        failwith "midnight vector LENGTH OF output must be integer";
      if out_length.privacy_role <> Model.Local_scratch then
        failwith "midnight vector LENGTH OF output must be local scratch";
      if allowed_keys.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight vector LENGTH OF element domain must be byte-vector";
      if allowed_keys.privacy_role <> Model.Public_entry_input then
        failwith "midnight vector LENGTH OF input must be public";
      if allowed_keys.canonical_pic <> Some "PIC X(32)" then
        failwith "midnight vector LENGTH OF input must preserve Bytes<32>";
      if not (Model.source_mentions allowed_keys "OCCURS 3 TIMES") then
        failwith "midnight vector LENGTH OF input must preserve OCCURS 3 TIMES"
  | _ -> failwith "midnight vector LENGTH OF model must contain two declarations");
  assert_model_scenario_names "midnight vector LENGTH OF scenarios"
    [ "verified-vector-length-success" ] vector_length;
  assert_entry_scenario_inputs "midnight vector LENGTH OF scenarios"
    vector_length "verified-vector-length-success"
    [ ("allowed_keys", `Vector_count 3) ];
  let fixed_byte_slice = Model.midnight_fixed_byte_slice_program () in
  assert_model_ids_nonempty "midnight fixed-byte SLICE-BYTES model"
    fixed_byte_slice;
  assert_target "midnight fixed-byte SLICE-BYTES model" "MIDNIGHT-ZKIR-V1"
    fixed_byte_slice;
  assert_backend "midnight fixed-byte SLICE-BYTES model"
    "official-direct-zkir" fixed_byte_slice;
  if program_contains_intrinsic "PERSISTENT-HASH" fixed_byte_slice then
    failwith
      "midnight fixed-byte SLICE-BYTES model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" fixed_byte_slice then
    failwith
      "midnight fixed-byte SLICE-BYTES model must not contain identity intent";
  if not (program_contains_intrinsic "SLICE-BYTES" fixed_byte_slice) then
    failwith "midnight fixed-byte SLICE-BYTES model must contain slice intent";
  (match fixed_byte_slice.declarations with
  | [ tail_value; source_value ] ->
      if tail_value.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight fixed-byte SLICE-BYTES output must be byte-vector";
      if tail_value.privacy_role <> Model.Local_scratch then
        failwith
          "midnight fixed-byte SLICE-BYTES output must be local scratch";
      if tail_value.canonical_pic <> Some "PIC X(31)" then
        failwith "midnight fixed-byte SLICE-BYTES output must preserve Bytes<31>";
      if source_value.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight fixed-byte SLICE-BYTES input must be byte-vector";
      if source_value.privacy_role <> Model.Public_entry_input then
        failwith "midnight fixed-byte SLICE-BYTES input must be public";
      if source_value.canonical_pic <> Some "PIC X(32)" then
        failwith "midnight fixed-byte SLICE-BYTES input must preserve Bytes<32>"
  | _ ->
      failwith
        "midnight fixed-byte SLICE-BYTES model must contain two declarations");
  assert_model_scenario_names "midnight fixed-byte SLICE-BYTES scenarios"
    [ "verified-fixed-byte-slice-success" ]
    fixed_byte_slice;
  assert_single_entry_scenario "midnight fixed-byte SLICE-BYTES scenarios"
    fixed_byte_slice "verified-fixed-byte-slice-success" "source_value"
    (`Bytes_hex base_secret_hex);
  let fixed_byte_index = Model.midnight_fixed_byte_index_program () in
  assert_model_ids_nonempty "midnight fixed-byte indexed-read model"
    fixed_byte_index;
  assert_target "midnight fixed-byte indexed-read model" "MIDNIGHT-ZKIR-V1"
    fixed_byte_index;
  assert_backend "midnight fixed-byte indexed-read model" "official-direct-zkir"
    fixed_byte_index;
  if program_contains_intrinsic "PERSISTENT-HASH" fixed_byte_index then
    failwith
      "midnight fixed-byte indexed-read model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" fixed_byte_index then
    failwith
      "midnight fixed-byte indexed-read model must not contain identity intent";
  (match fixed_byte_index.declarations with
  | [ selected_byte; source_bytes; input_idx ] ->
      if selected_byte.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight fixed-byte indexed-read output must be byte-vector";
      if selected_byte.privacy_role <> Model.Local_scratch then
        failwith
          "midnight fixed-byte indexed-read output must be local scratch";
      if selected_byte.canonical_pic <> Some "PIC X(1)" then
        failwith "midnight fixed-byte indexed-read output must preserve Bytes<1>";
      if source_bytes.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight fixed-byte indexed-read input must be byte-vector";
      if source_bytes.privacy_role <> Model.Public_entry_input then
        failwith "midnight fixed-byte indexed-read input must be public";
      if source_bytes.canonical_pic <> Some "PIC X(5)" then
        failwith "midnight fixed-byte indexed-read input must preserve Bytes<5>";
      if input_idx.semantic_domain <> Model.Domain_integer then
        failwith "midnight fixed-byte indexed-read index must be integer";
      if input_idx.privacy_role <> Model.Public_entry_input then
        failwith "midnight fixed-byte indexed-read index must be public"
  | _ ->
      failwith
        "midnight fixed-byte indexed-read model must contain three declarations");
  assert_model_scenario_names "midnight fixed-byte indexed-read scenarios"
    [ "verified-fixed-byte-index-success" ]
    fixed_byte_index;
  assert_entry_scenario_inputs "midnight fixed-byte indexed-read scenarios"
    fixed_byte_index "verified-fixed-byte-index-success"
    [ ("source_bytes", `Bytes_hex "0001020304"); ("input_idx", `Integer 3) ];
  let vector_index = Model.midnight_vector_index_program () in
  assert_model_ids_nonempty "midnight vector indexed-read model" vector_index;
  assert_target "midnight vector indexed-read model" "MIDNIGHT-ZKIR-V1"
    vector_index;
  assert_backend "midnight vector indexed-read model" "official-direct-zkir"
    vector_index;
  if program_contains_intrinsic "PERSISTENT-HASH" vector_index then
    failwith "midnight vector indexed-read model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" vector_index then
    failwith
      "midnight vector indexed-read model must not contain identity intent";
  (match vector_index.declarations with
  | [ selected_key; allowed_keys; input_idx ] ->
      if selected_key.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight vector indexed-read output must be byte-vector";
      if selected_key.privacy_role <> Model.Local_scratch then
        failwith "midnight vector indexed-read output must be local scratch";
      if selected_key.canonical_pic <> Some "PIC X(32)" then
        failwith "midnight vector indexed-read output must preserve Bytes<32>";
      if allowed_keys.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight vector indexed-read input must be byte-vector";
      if allowed_keys.privacy_role <> Model.Public_entry_input then
        failwith "midnight vector indexed-read input must be public";
      if allowed_keys.canonical_pic <> Some "PIC X(32)" then
        failwith
          "midnight vector indexed-read input elements must preserve Bytes<32>";
      if input_idx.semantic_domain <> Model.Domain_integer then
        failwith "midnight vector indexed-read index must be integer";
      if input_idx.privacy_role <> Model.Public_entry_input then
        failwith "midnight vector indexed-read index must be public"
  | _ ->
      failwith
        "midnight vector indexed-read model must contain three declarations");
  assert_model_scenario_names "midnight vector indexed-read scenarios"
    [ "verified-vector-index-success" ] vector_index;
  assert_entry_scenario_inputs "midnight vector indexed-read scenarios"
    vector_index "verified-vector-index-success"
    [ ("allowed_keys", `Vector_count 3); ("input_idx", `Integer 2) ];
  let inspect_replacing = Model.midnight_inspect_replacing_program () in
  assert_model_ids_nonempty "midnight INSPECT REPLACING model"
    inspect_replacing;
  assert_target "midnight INSPECT REPLACING model" "MIDNIGHT-ZKIR-V1"
    inspect_replacing;
  assert_backend "midnight INSPECT REPLACING model" "official-direct-zkir"
    inspect_replacing;
  if program_contains_intrinsic "PERSISTENT-HASH" inspect_replacing then
    failwith "midnight INSPECT REPLACING model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" inspect_replacing then
    failwith
      "midnight INSPECT REPLACING model must not contain identity intent";
  (match inspect_replacing.declarations with
  | [ text_data; passing_text; search_byte; replacement_byte ] ->
      List.iter
        (fun (label, declaration) ->
          if declaration.Model.semantic_domain <> Model.Domain_byte_vector then
            failwith
              (Printf.sprintf
                 "midnight INSPECT REPLACING %s must be byte-vector" label))
        [
          ("target", text_data);
          ("input", passing_text);
          ("search", search_byte);
          ("replacement", replacement_byte);
        ];
      if text_data.privacy_role <> Model.Local_scratch then
        failwith "midnight INSPECT REPLACING target must be local scratch";
      if passing_text.privacy_role <> Model.Public_entry_input then
        failwith "midnight INSPECT REPLACING input must be public";
      if search_byte.privacy_role <> Model.Public_entry_input then
        failwith "midnight INSPECT REPLACING search must be public";
      if replacement_byte.privacy_role <> Model.Public_entry_input then
        failwith "midnight INSPECT REPLACING replacement must be public";
      if text_data.canonical_pic <> Some "PIC X(5)" then
        failwith "midnight INSPECT REPLACING target must preserve Bytes<5>";
      if passing_text.canonical_pic <> Some "PIC X(5)" then
        failwith "midnight INSPECT REPLACING input must preserve Bytes<5>";
      if search_byte.canonical_pic <> Some "PIC X(1)" then
        failwith "midnight INSPECT REPLACING search must preserve Bytes<1>";
      if replacement_byte.canonical_pic <> Some "PIC X(1)" then
        failwith
          "midnight INSPECT REPLACING replacement must preserve Bytes<1>"
  | _ ->
      failwith
        "midnight INSPECT REPLACING model must contain four declarations");
  assert_model_scenario_names "midnight INSPECT REPLACING scenarios"
    [ "verified-inspect-replacing-success" ]
    inspect_replacing;
  assert_entry_scenario_inputs "midnight INSPECT REPLACING scenarios"
    inspect_replacing "verified-inspect-replacing-success"
    [
      ("passing_text", `Bytes_hex "4142414241");
      ("search_byte", `Bytes_hex "41");
      ("replacement_byte", `Bytes_hex "5a");
    ];
  List.iter
    (fun (label, scenario_name, passing_text_hex, program) ->
      assert_model_ids_nonempty label program;
      assert_target label "MIDNIGHT-ZKIR-V1" program;
      assert_backend label "official-direct-zkir" program;
      if program_contains_intrinsic "PERSISTENT-HASH" program then
        failwith (label ^ " must not contain hash intent");
      if program_contains_intrinsic "IDENTITY" program then
        failwith (label ^ " must not contain identity intent");
      (match program.declarations with
      | [ text_data; passing_text; search_byte; replacement_byte ] ->
          List.iter
            (fun (role_label, declaration) ->
              if declaration.Model.semantic_domain <> Model.Domain_byte_vector
              then failwith (label ^ " " ^ role_label ^ " must be byte-vector"))
            [
              ("target", text_data);
              ("input", passing_text);
              ("search", search_byte);
              ("replacement", replacement_byte);
            ];
          if text_data.privacy_role <> Model.Local_scratch then
            failwith (label ^ " target must be local scratch");
          if passing_text.privacy_role <> Model.Public_entry_input then
            failwith (label ^ " input must be public");
          if search_byte.privacy_role <> Model.Public_entry_input then
            failwith (label ^ " search must be public");
          if replacement_byte.privacy_role <> Model.Public_entry_input then
            failwith (label ^ " replacement must be public");
          if text_data.canonical_pic <> Some "PIC X(5)" then
            failwith (label ^ " target must preserve Bytes<5>");
          if passing_text.canonical_pic <> Some "PIC X(5)" then
            failwith (label ^ " input must preserve Bytes<5>");
          if search_byte.canonical_pic <> Some "PIC X(1)" then
            failwith (label ^ " search must preserve Bytes<1>");
          if replacement_byte.canonical_pic <> Some "PIC X(1)" then
            failwith (label ^ " replacement must preserve Bytes<1>")
      | _ -> failwith (label ^ " must contain four declarations"));
      assert_model_scenario_names (label ^ " scenarios") [ scenario_name ]
        program;
      assert_entry_scenario_inputs (label ^ " scenarios") program
        scenario_name
        [
          ("passing_text", `Bytes_hex passing_text_hex);
          ("search_byte", `Bytes_hex "41");
          ("replacement_byte", `Bytes_hex "5a");
        ])
    [
      ( "midnight INSPECT REPLACING FIRST model",
        "verified-inspect-replacing-first-success",
        "4141414241",
        Model.midnight_inspect_replacing_first_program () );
      ( "midnight INSPECT REPLACING LEADING model",
        "verified-inspect-replacing-leading-success",
        "4141414241",
        Model.midnight_inspect_replacing_leading_program () );
    ];
  let inspect_tallying = Model.midnight_inspect_tallying_program () in
  assert_model_ids_nonempty "midnight INSPECT TALLYING model"
    inspect_tallying;
  assert_target "midnight INSPECT TALLYING model" "MIDNIGHT-ZKIR-V1"
    inspect_tallying;
  assert_backend "midnight INSPECT TALLYING model" "official-direct-zkir"
    inspect_tallying;
  if program_contains_intrinsic "PERSISTENT-HASH" inspect_tallying then
    failwith "midnight INSPECT TALLYING model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" inspect_tallying then
    failwith "midnight INSPECT TALLYING model must not contain identity intent";
  (match inspect_tallying.declarations with
  | [ char_count; passing_text; needle ] ->
      if char_count.semantic_domain <> Model.Domain_integer then
        failwith "midnight INSPECT TALLYING counter must be integer";
      if char_count.privacy_role <> Model.Local_scratch then
        failwith "midnight INSPECT TALLYING counter must be local scratch";
      if passing_text.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight INSPECT TALLYING input must be byte-vector";
      if passing_text.privacy_role <> Model.Public_entry_input then
        failwith "midnight INSPECT TALLYING input must be public";
      if needle.semantic_domain <> Model.Domain_byte_vector then
        failwith "midnight INSPECT TALLYING needle must be byte-vector";
      if needle.privacy_role <> Model.Public_entry_input then
        failwith "midnight INSPECT TALLYING needle must be public";
      if char_count.canonical_pic <> Some "PIC 9" then
        failwith "midnight INSPECT TALLYING counter must preserve PIC 9";
      if passing_text.canonical_pic <> Some "PIC X(5)" then
        failwith "midnight INSPECT TALLYING input must preserve Bytes<5>";
      if needle.canonical_pic <> Some "PIC X(1)" then
        failwith "midnight INSPECT TALLYING needle must preserve Bytes<1>"
  | _ ->
      failwith
        "midnight INSPECT TALLYING model must contain three declarations");
  assert_model_scenario_names "midnight INSPECT TALLYING scenarios"
    [ "verified-inspect-tallying-success" ]
    inspect_tallying;
  assert_entry_scenario_inputs "midnight INSPECT TALLYING scenarios"
    inspect_tallying "verified-inspect-tallying-success"
    [ ("passing_text", `Bytes_hex "4142414241"); ("needle", `Bytes_hex "41") ];
  let boolean_value_constant =
    Model.midnight_boolean_value_constant_program ()
  in
  assert_model_ids_nonempty "midnight Boolean value constant model"
    boolean_value_constant;
  assert_target "midnight Boolean value constant model" "MIDNIGHT-ZKIR-V1"
    boolean_value_constant;
  assert_backend "midnight Boolean value constant model" "official-direct-zkir"
    boolean_value_constant;
  if program_contains_intrinsic "PERSISTENT-HASH" boolean_value_constant then
    failwith
      "midnight Boolean value constant model must not contain hash intent";
  (match boolean_value_constant.declarations with
  | [ declaration ] ->
      if declaration.semantic_domain <> Model.Domain_boolean then
        failwith
          "midnight Boolean value constant declaration must preserve Boolean \
           domain";
      if declaration.privacy_role <> Model.Local_scratch then
        failwith
          "midnight Boolean value constant declaration must be local scratch"
  | _ ->
      failwith
        "midnight Boolean value constant model must contain one declaration");
  assert_model_scenario_names "midnight Boolean value constant scenarios"
    [ "verified-boolean-value-constant-success" ] boolean_value_constant;
  assert_entry_scenario_inputs "midnight Boolean value constant scenarios"
    boolean_value_constant "verified-boolean-value-constant-success" [];
  let field_constant = Model.midnight_field_constant_program () in
  assert_model_ids_nonempty "midnight Field constant model" field_constant;
  assert_target "midnight Field constant model" "MIDNIGHT-ZKIR-V1"
    field_constant;
  assert_backend "midnight Field constant model" "official-direct-zkir"
    field_constant;
  if program_contains_intrinsic "PERSISTENT-HASH" field_constant then
    failwith "midnight Field constant model must not contain hash intent";
  (match field_constant.declarations with
  | [ declaration ] ->
      if declaration.semantic_domain <> Model.Domain_field then
        failwith
          "midnight Field constant declaration must preserve Field domain";
      if declaration.privacy_role <> Model.Local_scratch then
        failwith "midnight Field constant declaration must be local scratch"
  | _ ->
      failwith "midnight Field constant model must contain one declaration");
  assert_model_scenario_names "midnight Field constant scenarios"
    [ "verified-field-constant-success" ] field_constant;
  assert_entry_scenario_inputs "midnight Field constant scenarios"
    field_constant "verified-field-constant-success" [];
  let uint64_constant_arithmetic =
    Model.midnight_uint64_constant_arithmetic_program ()
  in
  assert_model_ids_nonempty "midnight Uint64 constant arithmetic model"
    uint64_constant_arithmetic;
  assert_target "midnight Uint64 constant arithmetic model"
    "MIDNIGHT-ZKIR-V1" uint64_constant_arithmetic;
  assert_backend "midnight Uint64 constant arithmetic model"
    "official-direct-zkir" uint64_constant_arithmetic;
  if program_contains_intrinsic "PERSISTENT-HASH" uint64_constant_arithmetic
  then
    failwith
      "midnight Uint64 constant arithmetic model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" uint64_constant_arithmetic then
    failwith
      "midnight Uint64 constant arithmetic model must not contain identity \
       intent";
  (match uint64_constant_arithmetic.declarations with
  | [ declaration ] ->
      if declaration.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight Uint64 constant arithmetic declaration must preserve \
           integer domain";
      if declaration.privacy_role <> Model.Local_scratch then
        failwith
          "midnight Uint64 constant arithmetic declaration must be local \
           scratch"
  | _ ->
      failwith
        "midnight Uint64 constant arithmetic model must contain one declaration");
  (match uint64_constant_arithmetic.entry_points with
  | [
   {
     statements =
       [
         Model.Stmt_assign
           {
             source =
               Model.Expr_binary_operation
                 {
                   operator = Model.Binary_add;
                   semantic_domain = Model.Domain_integer;
                   _;
                 };
             _;
           };
         Model.Stmt_return _;
       ];
     _;
   };
  ] ->
      ()
  | _ ->
      failwith
        "midnight Uint64 constant arithmetic model must assign a binary \
         integer expression and return the result");
  assert_model_scenario_names "midnight Uint64 constant arithmetic scenarios"
    [ "verified-uint64-constant-arithmetic-success" ]
    uint64_constant_arithmetic;
  assert_entry_scenario_inputs
    "midnight Uint64 constant arithmetic scenarios"
    uint64_constant_arithmetic "verified-uint64-constant-arithmetic-success"
    [];
  let uint64_guarded_increment =
    Model.midnight_uint64_guarded_increment_program ()
  in
  assert_model_ids_nonempty "midnight Uint64 guarded increment model"
    uint64_guarded_increment;
  assert_target "midnight Uint64 guarded increment model" "MIDNIGHT-ZKIR-V1"
    uint64_guarded_increment;
  assert_backend "midnight Uint64 guarded increment model"
    "official-direct-zkir" uint64_guarded_increment;
  if program_contains_intrinsic "PERSISTENT-HASH" uint64_guarded_increment
  then
    failwith
      "midnight Uint64 guarded increment model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" uint64_guarded_increment then
    failwith
      "midnight Uint64 guarded increment model must not contain identity intent";
  (match uint64_guarded_increment.declarations with
  | [ next_idx; idx ] ->
      if next_idx.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight Uint64 guarded increment NEXT-IDX must preserve integer \
           domain";
      if next_idx.privacy_role <> Model.Local_scratch then
        failwith
          "midnight Uint64 guarded increment NEXT-IDX must be local scratch";
      if idx.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight Uint64 guarded increment IDX must preserve integer domain";
      if idx.privacy_role <> Model.Public_entry_input then
        failwith "midnight Uint64 guarded increment IDX must be public"
  | _ ->
      failwith
        "midnight Uint64 guarded increment model must contain NEXT-IDX and IDX");
  (match uint64_guarded_increment.entry_points with
  | [
   {
     public_arguments = [ { compact_name = "idx"; _ } ];
     statements =
       [
         Model.Stmt_reject
           { failure = { diagnostic_code = "IDX-RANGE"; _ }; _ };
         Model.Stmt_assign
           {
             target = Model.Expr_variable { compact_name = "next_idx"; _ };
             source =
               Model.Expr_binary_operation
                 {
                   operator = Model.Binary_add;
                   left = Model.Expr_variable { compact_name = "idx"; _ };
                   right = Model.Expr_integer { value = 1; _ };
                   semantic_domain = Model.Domain_integer;
                   _;
                 };
             _;
           };
         Model.Stmt_return
           { value = Model.Expr_variable { compact_name = "next_idx"; _ }; _ };
       ];
     _;
   };
  ] ->
      ()
  | _ ->
      failwith
        "midnight Uint64 guarded increment model must guard IDX, compute \
         NEXT-IDX = IDX + 1, and return NEXT-IDX");
  assert_model_scenario_names "midnight Uint64 guarded increment scenarios"
    [ "verified-uint64-guarded-increment-success" ]
    uint64_guarded_increment;
  assert_entry_scenario_inputs
    "midnight Uint64 guarded increment scenarios"
    uint64_guarded_increment "verified-uint64-guarded-increment-success"
    [ ("idx", `Integer 2) ];
  let uint64_guarded_decrement =
    Model.midnight_uint64_guarded_decrement_program ()
  in
  assert_model_ids_nonempty "midnight Uint64 guarded decrement model"
    uint64_guarded_decrement;
  assert_target "midnight Uint64 guarded decrement model" "MIDNIGHT-ZKIR-V1"
    uint64_guarded_decrement;
  assert_backend "midnight Uint64 guarded decrement model"
    "official-direct-zkir" uint64_guarded_decrement;
  if program_contains_intrinsic "PERSISTENT-HASH" uint64_guarded_decrement
  then
    failwith
      "midnight Uint64 guarded decrement model must not contain hash intent";
  if program_contains_intrinsic "IDENTITY" uint64_guarded_decrement then
    failwith
      "midnight Uint64 guarded decrement model must not contain identity intent";
  (match uint64_guarded_decrement.declarations with
  | [ prev_idx; idx ] ->
      if prev_idx.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight Uint64 guarded decrement PREV-IDX must preserve integer \
           domain";
      if prev_idx.privacy_role <> Model.Local_scratch then
        failwith
          "midnight Uint64 guarded decrement PREV-IDX must be local scratch";
      if idx.semantic_domain <> Model.Domain_integer then
        failwith
          "midnight Uint64 guarded decrement IDX must preserve integer domain";
      if idx.privacy_role <> Model.Public_entry_input then
        failwith "midnight Uint64 guarded decrement IDX must be public"
  | _ ->
      failwith
        "midnight Uint64 guarded decrement model must contain PREV-IDX and IDX");
  (match uint64_guarded_decrement.entry_points with
  | [
   {
     public_arguments = [ { compact_name = "idx"; _ } ];
     statements =
       [
         Model.Stmt_reject
           { failure = { diagnostic_code = "IDX-RANGE"; _ }; _ };
         Model.Stmt_assign
           {
             target = Model.Expr_variable { compact_name = "prev_idx"; _ };
             source =
               Model.Expr_binary_operation
                 {
                   operator = Model.Binary_subtract;
                   left = Model.Expr_variable { compact_name = "idx"; _ };
                   right = Model.Expr_integer { value = 1; _ };
                   semantic_domain = Model.Domain_integer;
                   _;
                 };
             _;
           };
         Model.Stmt_return
           { value = Model.Expr_variable { compact_name = "prev_idx"; _ }; _ };
       ];
     _;
   };
  ] ->
      ()
  | _ ->
      failwith
        "midnight Uint64 guarded decrement model must guard IDX, compute \
         PREV-IDX = IDX - 1, and return PREV-IDX");
  assert_model_scenario_names "midnight Uint64 guarded decrement scenarios"
    [ "verified-uint64-guarded-decrement-success" ]
    uint64_guarded_decrement;
  assert_entry_scenario_inputs
    "midnight Uint64 guarded decrement scenarios"
    uint64_guarded_decrement "verified-uint64-guarded-decrement-success"
    [ ("idx", `Integer 2) ];
  let assert_uint64_guarded_delta_model label program ~scenario_name
      ~result_compact ~result_source ~operator ~left_is_delta ~delta
      ~scenario_idx =
    assert_model_ids_nonempty label program;
    assert_target label "MIDNIGHT-ZKIR-V1" program;
    assert_backend label "official-direct-zkir" program;
    if program_contains_intrinsic "PERSISTENT-HASH" program then
      failwith (label ^ " must not contain hash intent");
    if program_contains_intrinsic "IDENTITY" program then
      failwith (label ^ " must not contain identity intent");
    (match program.declarations with
    | [ result; idx ] ->
        if result.compact_name <> result_compact then
          failwith (label ^ " result compact name drifted");
        if result.source_name <> result_source then
          failwith (label ^ " result source name drifted");
        if result.semantic_domain <> Model.Domain_integer then
          failwith (label ^ " result must preserve integer domain");
        if result.privacy_role <> Model.Local_scratch then
          failwith (label ^ " result must be local scratch");
        if idx.compact_name <> "idx" then
          failwith (label ^ " IDX compact name drifted");
        if idx.semantic_domain <> Model.Domain_integer then
          failwith (label ^ " IDX must preserve integer domain");
        if idx.privacy_role <> Model.Public_entry_input then
          failwith (label ^ " IDX must be public")
    | _ -> failwith (label ^ " must contain result and IDX declarations"));
    (match program.entry_points with
    | [
     {
       public_arguments = [ { compact_name = "idx"; _ } ];
       statements =
         [
           Model.Stmt_reject
             { failure = { diagnostic_code = "IDX-RANGE"; _ }; _ };
           Model.Stmt_assign
             {
               target =
                 Model.Expr_variable { compact_name = target_compact; _ };
               source =
                 Model.Expr_binary_operation
                   {
                     operator = actual_operator;
                     left;
                     right;
                     semantic_domain = Model.Domain_integer;
                     _;
                   };
               _;
             };
           Model.Stmt_return
             {
               value =
                 Model.Expr_variable { compact_name = return_compact; _ };
               _;
             };
         ];
       _;
     };
    ] ->
        if actual_operator <> operator then
          failwith (label ^ " arithmetic operator drifted");
        if target_compact <> result_compact || return_compact <> result_compact
        then
          failwith (label ^ " must assign and return the result field");
        let check_operand_shape () =
          match (left_is_delta, left, right) with
          | ( false,
              Model.Expr_variable { compact_name = "idx"; _ },
              Model.Expr_integer { value; _ } )
            when value = delta ->
              ()
          | ( true,
              Model.Expr_integer { value; _ },
              Model.Expr_variable { compact_name = "idx"; _ } )
            when value = delta ->
              ()
          | _ -> failwith (label ^ " arithmetic operands drifted")
        in
        check_operand_shape ()
    | _ ->
        failwith
          (label ^ " must guard IDX, compute the delta expression, and return"))
    ;
    assert_model_scenario_names (label ^ " scenarios") [ scenario_name ] program;
    assert_entry_scenario_inputs (label ^ " scenarios") program scenario_name
      [ ("idx", `Integer scenario_idx) ]
  in
  assert_uint64_guarded_delta_model
    "midnight Uint64 guarded add-delta model"
    (Model.midnight_uint64_guarded_add_delta_program ())
    ~scenario_name:"verified-uint64-guarded-add-delta-success"
    ~result_compact:"next_idx" ~result_source:"NEXT-IDX"
    ~operator:Model.Binary_add ~left_is_delta:false ~delta:2 ~scenario_idx:4;
  assert_uint64_guarded_delta_model
    "midnight Uint64 guarded reversed add-delta model"
    (Model.midnight_uint64_guarded_reversed_add_delta_program ())
    ~scenario_name:"verified-uint64-guarded-reversed-add-delta-success"
    ~result_compact:"next_idx" ~result_source:"NEXT-IDX"
    ~operator:Model.Binary_add ~left_is_delta:true ~delta:2 ~scenario_idx:4;
  assert_uint64_guarded_delta_model
    "midnight Uint64 guarded subtract-delta model"
    (Model.midnight_uint64_guarded_subtract_delta_program ())
    ~scenario_name:"verified-uint64-guarded-subtract-delta-success"
    ~result_compact:"prev_idx" ~result_source:"PREV-IDX"
    ~operator:Model.Binary_subtract ~left_is_delta:false ~delta:2
    ~scenario_idx:2;
  let unit_exit = Model.midnight_unit_exit_program () in
  assert_model_ids_nonempty "midnight unit EXIT-CIRCUIT model" unit_exit;
  assert_target "midnight unit EXIT-CIRCUIT model" "MIDNIGHT-ZKIR-V1"
    unit_exit;
  assert_backend "midnight unit EXIT-CIRCUIT model" "official-direct-zkir"
    unit_exit;
  if unit_exit.declarations <> [] then
    failwith "midnight unit EXIT-CIRCUIT model must not declare data";
  (match unit_exit.entry_points with
  | [
   {
     source_name = "RUN";
     compact_name = "run";
     public_arguments = [];
     statements = [ Model.Stmt_exit_circuit _ ];
     _;
   };
  ] ->
      ()
  | _ ->
      failwith
        "midnight unit EXIT-CIRCUIT model must contain one no-argument RUN \
         entry");
  assert_model_scenario_names "midnight unit EXIT-CIRCUIT scenarios"
    [ "verified-unit-exit-success" ] unit_exit;
  assert_entry_scenario_inputs "midnight unit EXIT-CIRCUIT scenarios"
    unit_exit "verified-unit-exit-success" [];
  let unit_goback = Model.midnight_unit_goback_program () in
  assert_model_ids_nonempty "midnight unit GOBACK model" unit_goback;
  assert_target "midnight unit GOBACK model" "MIDNIGHT-ZKIR-V1"
    unit_goback;
  assert_backend "midnight unit GOBACK model" "official-direct-zkir"
    unit_goback;
  if unit_goback.declarations <> [] then
    failwith "midnight unit GOBACK model must not declare data";
  (match unit_goback.entry_points with
  | [
   {
     source_name = "RUN";
     compact_name = "run";
     public_arguments = [];
     statements = [ Model.Stmt_goback _ ];
     _;
   };
  ] ->
      ()
  | _ ->
      failwith
        "midnight unit GOBACK model must contain one no-argument RUN entry");
  assert_model_scenario_names "midnight unit GOBACK scenarios"
    [ "verified-unit-goback-success" ] unit_goback;
  assert_entry_scenario_inputs "midnight unit GOBACK scenarios"
    unit_goback "verified-unit-goback-success" [];
  let boolean_binary = Model.midnight_boolean_binary_program () in
  assert_model_ids_nonempty "midnight Boolean binary branch-return model"
    boolean_binary;
  assert_target "midnight Boolean binary branch-return model"
    "MIDNIGHT-ZKIR-V1" boolean_binary;
  assert_backend "midnight Boolean binary branch-return model"
    "official-direct-zkir" boolean_binary;
  if
    not
      (String.equal boolean_binary.contract_name
         "PURE-BOOLEAN-BINARY-OFFICIAL")
  then
    failwith
      "midnight Boolean binary branch-return model contract name drifted";
  (match boolean_binary.entry_points with
  | [
   {
     source_name = "CHOOSE-LOGIC";
     compact_name = "choose_logic";
     public_arguments =
       [
         { compact_name = "left_value"; _ };
         { compact_name = "right_value"; _ };
         { compact_name = "check_value"; _ };
         { compact_name = "floor_value"; _ };
         { compact_name = "backup_value"; _ };
         { compact_name = "backup_match"; _ };
       ];
     statements =
       [
         Model.Stmt_if
           {
             then_statements = [ Model.Stmt_return _ ];
             else_statements = [ Model.Stmt_return _ ];
             _;
           };
       ];
     _;
   };
  ] ->
      ()
  | _ ->
      failwith
        "midnight Boolean binary branch-return model must contain one \
         six-argument CHOOSE-LOGIC branch-return entry");
  assert_model_scenario_names "midnight Boolean binary branch-return scenarios"
    [ "verified-boolean-binary-success" ] boolean_binary;
  assert_entry_scenario_inputs "midnight Boolean binary branch-return scenarios"
    boolean_binary "verified-boolean-binary-success"
    [
      ("left_value", `Integer 7);
      ("right_value", `Integer 7);
      ("check_value", `Integer 1);
      ("floor_value", `Integer 4);
      ("backup_value", `Integer 9);
      ("backup_match", `Integer 9);
    ];
  let field_equality = Model.midnight_field_equality_program () in
  assert_model_ids_nonempty "midnight Field equality branch-return model"
    field_equality;
  assert_target "midnight Field equality branch-return model"
    "MIDNIGHT-ZKIR-V1" field_equality;
  assert_backend "midnight Field equality branch-return model"
    "official-direct-zkir" field_equality;
  if
    not
      (String.equal field_equality.contract_name
         "PURE-FIELD-EQUALITY-OFFICIAL")
  then
    failwith
      "midnight Field equality branch-return model contract name drifted";
  (match field_equality.entry_points with
  | [
   {
     source_name = "RUN";
     compact_name = "run";
     public_arguments =
       [
         {
           compact_name = "left_field";
           semantic_domain = Model.Domain_field;
           _;
         };
         {
           compact_name = "right_field";
           semantic_domain = Model.Domain_field;
           _;
         };
       ];
     statements =
       [
         Model.Stmt_if
           {
             condition =
               Model.Expr_intrinsic_call
                 {
                   intrinsic_name = "EQUAL";
                   arguments =
                     [
                       Model.Expr_variable { compact_name = "left_field"; _ };
                       Model.Expr_variable { compact_name = "right_field"; _ };
                     ];
                   semantic_domain = Model.Domain_boolean;
                   _;
                 };
             then_statements =
               [
                 Model.Stmt_return
                   {
                     value =
                       Model.Expr_variable { compact_name = "left_field"; _ };
                     _;
                   };
               ];
             else_statements =
               [
                 Model.Stmt_return
                   {
                     value =
                       Model.Expr_variable { compact_name = "right_field"; _ };
                     _;
                   };
               ];
             _;
           };
       ];
     _;
   };
  ] ->
      ()
  | _ ->
      failwith
        "midnight Field equality branch-return model must contain one \
         two-argument RUN branch-return entry");
  assert_model_scenario_names "midnight Field equality branch-return scenarios"
    [ "verified-field-equality-success" ] field_equality;
  assert_entry_scenario_inputs "midnight Field equality branch-return scenarios"
    field_equality "verified-field-equality-success"
    [ ("left_field", `Field_text "42"); ("right_field", `Field_text "42") ];
  let invalid = Model.invalid_target_program () in
  assert_model_ids_nonempty "invalid target model" invalid;
  assert_target "invalid target model" "PLUTUS-UPLC-V3" invalid;
  assert_expected_failure "invalid target model" "compile"
    "CABOL-TARGET-UNSUPPORTED" invalid.expected_outcome;
  assert_expected_failure "missing target model" "compile"
    "CABOL-TARGET-MISSING"
    (Model.invalid_missing_target_program ()).expected_outcome;
  assert_expected_failure "unknown target model" "compile"
    "CABOL-TARGET-UNKNOWN"
    (Model.invalid_unknown_target_program ()).expected_outcome;
  let scenario = Model.overwide_boundary_scenario () in
  assert_expected_failure "overwide scenario" "input-adapter"
    "MIDNIGHT-SIZE-001" scenario.expected_outcome;
  (match scenario.inputs with
  | [ input ] -> (
      if input.declaration.canonical_pic <> Some "PIC X(64)" then
        failwith "overwide scenario must preserve PIC X(64) boundary";
      match input.value with
      | Model.Scenario_bytes_hex { bytes_hex; private_payload; _ } ->
          if String.length bytes_hex <> 130 then
            failwith "overwide scenario must keep a 65-byte value";
          if private_payload then
            failwith "overwide public input must not be private payload"
      | Model.Scenario_integer _ | Model.Scenario_integer_text _
      | Model.Scenario_boolean _ | Model.Scenario_field_integer_text _
      | Model.Scenario_vector_elements _ | Model.Scenario_map_entries _ ->
          failwith "overwide scenario must preserve byte payload")
  | _ -> failwith "overwide scenario must contain one input");
  let malformed = Model.malformed_direct_emitter_fixtures () in
  if List.length malformed <> 20 then
    failwith "malformed direct-emitter fixture family must contain 20 cases";
  malformed
  |> List.iter (fun fixture ->
         assert_malformed_direct_emitter_fixture_valid
           ("malformed direct-emitter fixture " ^ fixture.Model.case_name)
           fixture);
  assert_unsupported_direct_function_call_fixture_valid
    "unsupported direct function-call fixture"
    (Model.unsupported_direct_function_call_fixture ());
  assert_unsupported_direct_compact_expression_fixture_valid
    "unsupported direct compact-expression fixture"
    (Model.unsupported_direct_compact_expression_fixture ());
  assert_structured_blocked_map_lookup_fixture_valid
    "structured blocked map-lookup fixture"
    (Model.structured_blocked_map_lookup_fixture ());
  assert_generated_map_write_proof_output_model_cases "generated model skeleton";
  assert_generated_map_boundary_model_cases "generated model skeleton"

let assert_generated_model_invariants () =
  assert_program_valid "cardano scalar model" (Model.cardano_scalar_program ());
  assert_program_valid "midnight pure-hash model"
    (Model.midnight_pure_hash_program ());
    assert_program_valid "midnight disclosed ledger write model"
      (Model.midnight_disclosed_ledger_write_program ());
    assert_program_valid "midnight disclosed byte ledger write model"
      (Model.midnight_disclosed_ledger_bytes_program ());
    assert_program_valid "midnight disclosed Field ledger write model"
      (Model.midnight_disclosed_ledger_field_program ());
    assert_program_valid "midnight branch Field ledger write model"
      (Model.midnight_branch_same_target_ledger_field_program ());
    assert_program_valid "midnight branch Boolean ledger write model"
      (Model.midnight_branch_same_target_ledger_boolean_program ());
    assert_program_valid "midnight branch bytes ledger write model"
      (Model.midnight_branch_same_target_ledger_bytes_program ());
    assert_program_valid "midnight Boolean binary branch-return model"
      (Model.midnight_boolean_binary_program ());
    assert_program_valid "midnight Field identity model"
      (Model.midnight_field_identity_program ());
    assert_program_valid "midnight byte identity model"
      (Model.midnight_byte_identity_program ());
    assert_program_valid "midnight Bytes<5> identity model"
      (Model.midnight_byte5_identity_program ());
    assert_program_valid "midnight Uint64 identity model"
      (Model.midnight_uint64_identity_program ());
    assert_program_valid "midnight Boolean identity model"
      (Model.midnight_boolean_identity_program ());
    assert_program_valid "midnight witness hash disclosure model"
      (Model.midnight_witness_hash_disclosure_program ());
    assert_program_valid "midnight privacy bulletin board model"
      (Model.midnight_privacy_bulletin_board_program ());
  assert_program_valid "midnight read-only ledger model"
    (Model.midnight_read_only_ledger_program ());
  assert_program_valid "midnight byte read-only ledger model"
    (Model.midnight_read_only_ledger_bytes_program ());
  assert_program_valid "midnight group-leaf read-only ledger model"
    (Model.midnight_read_only_ledger_group_leaf_program ());
  assert_program_valid "midnight fixed-byte constant model"
    (Model.midnight_fixed_byte_constant_program ());
  assert_program_valid "midnight STRING fixed-byte concat model"
    (Model.midnight_string_fixed_byte_concat_program ());
  assert_program_valid "midnight constant byte concat model"
    (Model.midnight_constant_bytes_concat_program ());
  assert_program_valid "midnight runtime STRING delimiter model"
    (Model.midnight_runtime_string_delimiter_program ());
  assert_program_valid "midnight runtime UNSTRING delimiter model"
    (Model.midnight_runtime_unstring_delimiter_program ());
  assert_program_valid "midnight runtime STRING pointer model"
    (Model.midnight_runtime_string_pointer_program ());
  assert_program_valid "midnight runtime UNSTRING pointer model"
    (Model.midnight_runtime_unstring_pointer_program ());
  assert_program_valid "midnight fixed-byte LENGTH OF model"
    (Model.midnight_fixed_byte_length_program ());
  assert_program_valid "midnight vector LENGTH OF model"
    (Model.midnight_vector_length_program ());
  assert_program_valid "midnight fixed-byte SLICE-BYTES model"
    (Model.midnight_fixed_byte_slice_program ());
  assert_program_valid "midnight fixed-byte indexed-read model"
    (Model.midnight_fixed_byte_index_program ());
  assert_program_valid "midnight vector indexed-read model"
    (Model.midnight_vector_index_program ());
  assert_program_valid "midnight INSPECT REPLACING model"
    (Model.midnight_inspect_replacing_program ());
  assert_program_valid "midnight INSPECT REPLACING FIRST model"
    (Model.midnight_inspect_replacing_first_program ());
  assert_program_valid "midnight INSPECT REPLACING LEADING model"
    (Model.midnight_inspect_replacing_leading_program ());
  assert_program_valid "midnight INSPECT TALLYING model"
    (Model.midnight_inspect_tallying_program ());
  assert_program_valid "midnight Boolean value constant model"
    (Model.midnight_boolean_value_constant_program ());
  assert_program_valid "midnight Field constant model"
    (Model.midnight_field_constant_program ());
  assert_program_valid "midnight Uint64 guarded increment model"
    (Model.midnight_uint64_guarded_increment_program ());
  assert_program_valid "midnight Uint64 guarded decrement model"
    (Model.midnight_uint64_guarded_decrement_program ());
  assert_program_valid "midnight Uint64 guarded add-delta model"
    (Model.midnight_uint64_guarded_add_delta_program ());
  assert_program_valid "midnight Uint64 guarded reversed add-delta model"
    (Model.midnight_uint64_guarded_reversed_add_delta_program ());
  assert_program_valid "midnight Uint64 guarded subtract-delta model"
    (Model.midnight_uint64_guarded_subtract_delta_program ());
  assert_program_valid "midnight Uint64 constant arithmetic model"
    (Model.midnight_uint64_constant_arithmetic_program ());
  assert_program_valid "midnight unit EXIT-CIRCUIT model"
    (Model.midnight_unit_exit_program ());
  assert_program_valid "midnight unit GOBACK model"
    (Model.midnight_unit_goback_program ());
  assert_program_valid "invalid target fixture"
    (Model.invalid_target_program ());
  assert_program_valid "missing target fixture"
    (Model.invalid_missing_target_program ());
  assert_program_valid "unknown target fixture"
    (Model.invalid_unknown_target_program ());
  assert_program_valid "old hash CALL fixture"
    (Model.invalid_old_hash_call_program ());
  assert_program_valid "witness USING fixture"
    (Model.invalid_witness_using_program ());
  assert_program_valid "reversed disclosure fixture"
    (Model.invalid_reversed_disclosure_program ());
  assert_program_valid "mixed ZK storage sugar fixture"
    (Model.invalid_mixed_zk_storage_sugar_fixture_program ());
  assert_scenario_valid "overwide boundary fixture"
    (Model.overwide_boundary_scenario ());
  assert_scenario_valid "overwide ledger snapshot fixture"
    (Model.overwide_ledger_snapshot_scenario ());
  assert_scenario_valid "overwide witness return fixture"
    (Model.overwide_witness_return_scenario ());
  Model.malformed_direct_emitter_fixtures ()
  |> List.iter (fun fixture ->
         assert_malformed_direct_emitter_fixture_valid
           ("malformed direct-emitter fixture " ^ fixture.Model.case_name)
           fixture);
  assert_unsupported_direct_function_call_fixture_valid
    "unsupported direct function-call fixture"
    (Model.unsupported_direct_function_call_fixture ());
  assert_unsupported_direct_compact_expression_fixture_valid
    "unsupported direct compact-expression fixture"
    (Model.unsupported_direct_compact_expression_fixture ());
  assert_structured_blocked_map_lookup_fixture_valid
    "structured blocked map-lookup fixture"
    (Model.structured_blocked_map_lookup_fixture ());
  assert_generated_map_write_proof_output_model_cases
    "generated model invariants";
  assert_generated_map_boundary_model_cases "generated model invariants";
  assert_program_violation "octet-vector-as-field model"
    "CABOL-MODEL-SUGAR-CANONICALIZATION"
    (Model.invalid_octet_vector_reinterpreted_as_field_program ());
  assert_program_violation "zk-field-as-bytes model"
    "CABOL-MODEL-SUGAR-CANONICALIZATION"
    (Model.invalid_zk_field_reinterpreted_as_byte_vector_program ());
  assert_program_violation "mixed byte/scalar model"
    "CABOL-MODEL-MIXED-BYTE-SCALAR"
    (Model.invalid_mixed_byte_scalar_usage_program ());
  assert_program_violation "unsupported target success model"
    "CABOL-MODEL-TARGET-UNSUPPORTED"
    (Model.unsupported_target_success_program ());
  assert_program_violation "invalid-profile missing diagnostic model"
    "CABOL-MODEL-INVALID-PROFILE-DIAGNOSTIC"
    (Model.invalid_profile_without_diagnostic_program ());
  assert_scenario_violation "overwide boundary success scenario"
    "CABOL-MODEL-SIZE-DIAGNOSTIC"
    (Model.overwide_boundary_success_scenario ())

let assert_generated_model_positive_renderers () =
  let cardano_model = Model.cardano_scalar_program () in
  let cardano =
    render_positive_or_fail "cardano scalar model" cardano_model
  in
  assert_contains_text "cardano scalar renderer"
    "COMPILER-TARGET. CARDANO-UPLC-V3." cardano.source;
  assert_contains_text "cardano scalar renderer" "05  AMOUNT PIC 9(10)."
    cardano.source;
  assert_rendered_target "cardano scalar renderer" "CARDANO-UPLC-V3" cardano;
  assert_positive_parser_intent "cardano scalar renderer" cardano_model
    cardano;
  let midnight_model = Model.midnight_pure_hash_program () in
  let midnight =
    render_positive_or_fail "midnight pure-hash model" midnight_model
  in
  assert_contains_text "midnight pure-hash renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." midnight.source;
  assert_contains_text "midnight pure-hash renderer"
    "MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, PASSING-SECRET)"
    midnight.source;
  assert_contains_text "midnight pure-hash renderer"
    "TO COMMITMENT WITH DISCLOSURE." midnight.source;
  assert_rendered_target "midnight pure-hash renderer" "MIDNIGHT-ZKIR-V1"
    midnight;
  assert_positive_parser_intent "midnight pure-hash renderer" midnight_model
    midnight;
  let disclosed_write_model = Model.midnight_disclosed_ledger_write_program () in
  let disclosed_write =
    render_positive_or_fail "midnight disclosed ledger write model"
      disclosed_write_model
  in
  assert_contains_text "midnight disclosed ledger write renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." disclosed_write.source;
  assert_contains_text "midnight disclosed ledger write renderer"
    "LEDGER-STORAGE SECTION." disclosed_write.source;
  assert_contains_text "midnight disclosed ledger write renderer"
    "01  CURRENT-VALUE PIC 9." disclosed_write.source;
  assert_contains_text "midnight disclosed ledger write renderer"
    "05  PASSING-VALUE PIC 9." disclosed_write.source;
  assert_contains_text "midnight disclosed ledger write renderer"
    "ENTRY-POINT SET-VALUE USING PASSING-VALUE." disclosed_write.source;
  assert_contains_text "midnight disclosed ledger write renderer"
    "MOVE PASSING-VALUE TO CURRENT-VALUE WITH DISCLOSURE."
    disclosed_write.source;
  assert_rendered_target "midnight disclosed ledger write renderer"
    "MIDNIGHT-ZKIR-V1" disclosed_write;
  assert_positive_parser_intent "midnight disclosed ledger write renderer"
    disclosed_write_model disclosed_write;
  let disclosed_bytes_model =
    Model.midnight_disclosed_ledger_bytes_program ()
  in
  let disclosed_bytes =
    render_positive_or_fail "midnight disclosed byte ledger write model"
      disclosed_bytes_model
  in
  assert_contains_text "midnight disclosed byte ledger write renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." disclosed_bytes.source;
  assert_contains_text "midnight disclosed byte ledger write renderer"
    "LEDGER-STORAGE SECTION." disclosed_bytes.source;
  assert_contains_text "midnight disclosed byte ledger write renderer"
    "01  LEDGER-KEY OCTET-VECTOR LENGTH 32." disclosed_bytes.source;
  assert_contains_text "midnight disclosed byte ledger write renderer"
    "05  PASSING-KEY OCTET-VECTOR LENGTH 32." disclosed_bytes.source;
  assert_contains_text "midnight disclosed byte ledger write renderer"
    "ENTRY-POINT SET-KEY USING PASSING-KEY." disclosed_bytes.source;
  assert_contains_text "midnight disclosed byte ledger write renderer"
    "MOVE PASSING-KEY TO LEDGER-KEY WITH DISCLOSURE."
    disclosed_bytes.source;
  assert_rendered_target "midnight disclosed byte ledger write renderer"
    "MIDNIGHT-ZKIR-V1" disclosed_bytes;
  assert_positive_parser_intent "midnight disclosed byte ledger write renderer"
    disclosed_bytes_model disclosed_bytes;
  let disclosed_field_model =
    Model.midnight_disclosed_ledger_field_program ()
  in
  let disclosed_field =
    render_positive_or_fail "midnight disclosed Field ledger write model"
      disclosed_field_model
  in
  assert_contains_text "midnight disclosed Field ledger write renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." disclosed_field.source;
  assert_contains_text "midnight disclosed Field ledger write renderer"
    "LEDGER-STORAGE SECTION." disclosed_field.source;
  assert_contains_text "midnight disclosed Field ledger write renderer"
    "01  CURRENT-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
    disclosed_field.source;
  assert_contains_text "midnight disclosed Field ledger write renderer"
    "05  PASSING-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
    disclosed_field.source;
  assert_contains_text "midnight disclosed Field ledger write renderer"
    "ENTRY-POINT SET-FIELD USING PASSING-FIELD." disclosed_field.source;
    assert_contains_text "midnight disclosed Field ledger write renderer"
      "MOVE PASSING-FIELD TO CURRENT-FIELD WITH DISCLOSURE."
      disclosed_field.source;
    assert_rendered_target "midnight disclosed Field ledger write renderer"
      "MIDNIGHT-ZKIR-V1" disclosed_field;
    assert_positive_parser_intent "midnight disclosed Field ledger write renderer"
      disclosed_field_model disclosed_field;
    let branch_field_model =
      Model.midnight_branch_same_target_ledger_field_program ()
    in
    let branch_field =
      render_positive_or_fail "midnight branch Field ledger write model"
        branch_field_model
    in
    assert_contains_text "midnight branch Field ledger write renderer"
      "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." branch_field.source;
    assert_contains_text "midnight branch Field ledger write renderer"
      "LEDGER-STORAGE SECTION." branch_field.source;
    assert_contains_text "midnight branch Field ledger write renderer"
      "01  CURRENT-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
      branch_field.source;
    assert_contains_text "midnight branch Field ledger write renderer"
      "05  SELECTOR PIC 9." branch_field.source;
    assert_contains_text "midnight branch Field ledger write renderer"
      "05  THEN-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
      branch_field.source;
    assert_contains_text "midnight branch Field ledger write renderer"
      "05  ELSE-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
      branch_field.source;
    assert_contains_text "midnight branch Field ledger write renderer"
      "ENTRY-POINT SET-FIELD-SELECTED USING SELECTOR THEN-FIELD ELSE-FIELD."
      branch_field.source;
    assert_contains_text "midnight branch Field ledger write renderer"
      "IF SELECTOR EQUAL 1" branch_field.source;
    assert_contains_text "midnight branch Field ledger write renderer"
      "MOVE THEN-FIELD TO CURRENT-FIELD WITH DISCLOSURE" branch_field.source;
    assert_contains_text "midnight branch Field ledger write renderer"
      "MOVE ELSE-FIELD TO CURRENT-FIELD WITH DISCLOSURE" branch_field.source;
    assert_rendered_target "midnight branch Field ledger write renderer"
      "MIDNIGHT-ZKIR-V1" branch_field;
    assert_positive_parser_intent "midnight branch Field ledger write renderer"
      branch_field_model branch_field;
    let branch_boolean_model =
      Model.midnight_branch_same_target_ledger_boolean_program ()
    in
    let branch_boolean =
      render_positive_or_fail "midnight branch Boolean ledger write model"
        branch_boolean_model
    in
    assert_contains_text "midnight branch Boolean ledger write renderer"
      "01  CURRENT-FLAG PIC BOOLEAN." branch_boolean.source;
    assert_contains_text "midnight branch Boolean ledger write renderer"
      "05  THEN-FLAG PIC BOOLEAN." branch_boolean.source;
    assert_contains_text "midnight branch Boolean ledger write renderer"
      "05  ELSE-FLAG PIC BOOLEAN." branch_boolean.source;
    assert_contains_text "midnight branch Boolean ledger write renderer"
      "ENTRY-POINT SET-FLAG-SELECTED USING SELECTOR THEN-FLAG ELSE-FLAG."
      branch_boolean.source;
    assert_contains_text "midnight branch Boolean ledger write renderer"
      "MOVE THEN-FLAG TO CURRENT-FLAG WITH DISCLOSURE" branch_boolean.source;
    assert_contains_text "midnight branch Boolean ledger write renderer"
      "MOVE ELSE-FLAG TO CURRENT-FLAG WITH DISCLOSURE" branch_boolean.source;
    assert_rendered_target "midnight branch Boolean ledger write renderer"
      "MIDNIGHT-ZKIR-V1" branch_boolean;
    assert_positive_parser_intent "midnight branch Boolean ledger write renderer"
      branch_boolean_model branch_boolean;
    let branch_bytes_model =
      Model.midnight_branch_same_target_ledger_bytes_program ()
    in
    let branch_bytes =
      render_positive_or_fail "midnight branch bytes ledger write model"
        branch_bytes_model
    in
    assert_contains_text "midnight branch bytes ledger write renderer"
      "01  CURRENT-KEY OCTET-VECTOR LENGTH 32." branch_bytes.source;
    assert_contains_text "midnight branch bytes ledger write renderer"
      "05  THEN-KEY OCTET-VECTOR LENGTH 32." branch_bytes.source;
    assert_contains_text "midnight branch bytes ledger write renderer"
      "05  ELSE-KEY OCTET-VECTOR LENGTH 32." branch_bytes.source;
    assert_contains_text "midnight branch bytes ledger write renderer"
      "ENTRY-POINT SET-KEY-SELECTED USING SELECTOR THEN-KEY ELSE-KEY."
      branch_bytes.source;
    assert_contains_text "midnight branch bytes ledger write renderer"
      "MOVE THEN-KEY TO CURRENT-KEY WITH DISCLOSURE" branch_bytes.source;
    assert_contains_text "midnight branch bytes ledger write renderer"
      "MOVE ELSE-KEY TO CURRENT-KEY WITH DISCLOSURE" branch_bytes.source;
    assert_rendered_target "midnight branch bytes ledger write renderer"
      "MIDNIGHT-ZKIR-V1" branch_bytes;
    assert_positive_parser_intent "midnight branch bytes ledger write renderer"
      branch_bytes_model branch_bytes;
    let boolean_binary_model = Model.midnight_boolean_binary_program () in
    let boolean_binary =
      render_positive_or_fail "midnight Boolean binary branch-return model"
        boolean_binary_model
    in
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "LINKAGE SECTION." boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "05  LEFT-VALUE PIC 9." boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "05  RIGHT-VALUE PIC 9." boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "05  CHECK-VALUE PIC 9." boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "05  FLOOR-VALUE PIC 9." boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "05  BACKUP-VALUE PIC 9." boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "05  BACKUP-MATCH PIC 9." boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "ENTRY-POINT CHOOSE-LOGIC USING LEFT-VALUE RIGHT-VALUE CHECK-VALUE FLOOR-VALUE BACKUP-VALUE BACKUP-MATCH."
      boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "LEFT-VALUE EQUAL RIGHT-VALUE" boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "CHECK-VALUE IS GREATER THAN FLOOR-VALUE" boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "BACKUP-VALUE EQUAL BACKUP-MATCH" boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "GOBACK RETURNING LEFT-VALUE" boolean_binary.source;
    assert_contains_text "midnight Boolean binary branch-return renderer"
      "GOBACK RETURNING FLOOR-VALUE" boolean_binary.source;
    assert_rendered_target "midnight Boolean binary branch-return renderer"
      "MIDNIGHT-ZKIR-V1" boolean_binary;
    assert_positive_parser_intent
      "midnight Boolean binary branch-return renderer" boolean_binary_model
      boolean_binary;
    let field_equality_model = Model.midnight_field_equality_program () in
    let field_equality =
      render_positive_or_fail "midnight Field equality branch-return model"
        field_equality_model
    in
    assert_contains_text "midnight Field equality branch-return renderer"
      "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." field_equality.source;
    assert_contains_text "midnight Field equality branch-return renderer"
      "LINKAGE SECTION." field_equality.source;
    assert_contains_text "midnight Field equality branch-return renderer"
      "05  LEFT-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
      field_equality.source;
    assert_contains_text "midnight Field equality branch-return renderer"
      "05  RIGHT-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
      field_equality.source;
    assert_contains_text "midnight Field equality branch-return renderer"
      "ENTRY-POINT RUN USING LEFT-FIELD RIGHT-FIELD." field_equality.source;
    assert_contains_text "midnight Field equality branch-return renderer"
      "IF LEFT-FIELD EQUAL RIGHT-FIELD" field_equality.source;
    assert_contains_text "midnight Field equality branch-return renderer"
      "GOBACK RETURNING LEFT-FIELD" field_equality.source;
    assert_contains_text "midnight Field equality branch-return renderer"
      "GOBACK RETURNING RIGHT-FIELD" field_equality.source;
    assert_rendered_target "midnight Field equality branch-return renderer"
      "MIDNIGHT-ZKIR-V1" field_equality;
    assert_positive_parser_intent
      "midnight Field equality branch-return renderer" field_equality_model
      field_equality;
    let byte_identity_model = Model.midnight_byte_identity_program () in
    let byte_identity =
      render_positive_or_fail "midnight byte identity model"
        byte_identity_model
    in
    assert_contains_text "midnight byte identity renderer"
      "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." byte_identity.source;
    assert_contains_text "midnight byte identity renderer"
      "WORKING-STORAGE SECTION." byte_identity.source;
    assert_contains_text "midnight byte identity renderer"
      "01  OUTPUT-VALUE OCTET-VECTOR LENGTH 32." byte_identity.source;
    assert_contains_text "midnight byte identity renderer"
      "05  SOURCE-VALUE OCTET-VECTOR LENGTH 32." byte_identity.source;
    assert_contains_text "midnight byte identity renderer"
      "ENTRY-POINT RUN USING SOURCE-VALUE." byte_identity.source;
    assert_contains_text "midnight byte identity renderer"
      "MOVE FUNCTION IDENTITY(SOURCE-VALUE)" byte_identity.source;
    assert_contains_text "midnight byte identity renderer" "TO OUTPUT-VALUE."
      byte_identity.source;
    assert_contains_text "midnight byte identity renderer"
      "GOBACK RETURNING OUTPUT-VALUE." byte_identity.source;
    assert_not_contains_text "midnight byte identity renderer"
      "PERSISTENT-HASH" byte_identity.source;
    assert_rendered_target "midnight byte identity renderer"
      "MIDNIGHT-ZKIR-V1" byte_identity;
    assert_positive_parser_intent "midnight byte identity renderer"
      byte_identity_model byte_identity;
    let byte5_identity_model = Model.midnight_byte5_identity_program () in
    let byte5_identity =
      render_positive_or_fail "midnight Bytes<5> identity model"
        byte5_identity_model
    in
    assert_contains_text "midnight Bytes<5> identity renderer"
      "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." byte5_identity.source;
    assert_contains_text "midnight Bytes<5> identity renderer"
      "WORKING-STORAGE SECTION." byte5_identity.source;
    assert_contains_text "midnight Bytes<5> identity renderer"
      "01  OUTPUT-VALUE OCTET-VECTOR LENGTH 5." byte5_identity.source;
    assert_contains_text "midnight Bytes<5> identity renderer"
      "05  SOURCE-VALUE OCTET-VECTOR LENGTH 5." byte5_identity.source;
    assert_contains_text "midnight Bytes<5> identity renderer"
      "ENTRY-POINT RUN USING SOURCE-VALUE." byte5_identity.source;
    assert_contains_text "midnight Bytes<5> identity renderer"
      "MOVE FUNCTION IDENTITY(SOURCE-VALUE)" byte5_identity.source;
    assert_contains_text "midnight Bytes<5> identity renderer"
      "TO OUTPUT-VALUE." byte5_identity.source;
    assert_contains_text "midnight Bytes<5> identity renderer"
      "GOBACK RETURNING OUTPUT-VALUE." byte5_identity.source;
    assert_not_contains_text "midnight Bytes<5> identity renderer"
      "PERSISTENT-HASH" byte5_identity.source;
    assert_rendered_target "midnight Bytes<5> identity renderer"
      "MIDNIGHT-ZKIR-V1" byte5_identity;
    assert_positive_parser_intent "midnight Bytes<5> identity renderer"
      byte5_identity_model byte5_identity;
    let uint64_identity_model = Model.midnight_uint64_identity_program () in
    let uint64_identity =
      render_positive_or_fail "midnight Uint64 identity model"
        uint64_identity_model
    in
    assert_contains_text "midnight Uint64 identity renderer"
      "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." uint64_identity.source;
    assert_contains_text "midnight Uint64 identity renderer"
      "WORKING-STORAGE SECTION." uint64_identity.source;
    assert_contains_text "midnight Uint64 identity renderer"
      "01  OUTPUT-VALUE PIC 9." uint64_identity.source;
    assert_contains_text "midnight Uint64 identity renderer"
      "05  SOURCE-VALUE PIC 9." uint64_identity.source;
    assert_contains_text "midnight Uint64 identity renderer"
      "ENTRY-POINT RUN USING SOURCE-VALUE." uint64_identity.source;
    assert_contains_text "midnight Uint64 identity renderer"
      "MOVE FUNCTION IDENTITY(SOURCE-VALUE)" uint64_identity.source;
    assert_contains_text "midnight Uint64 identity renderer"
      "TO OUTPUT-VALUE." uint64_identity.source;
    assert_contains_text "midnight Uint64 identity renderer"
      "GOBACK RETURNING OUTPUT-VALUE." uint64_identity.source;
    assert_not_contains_text "midnight Uint64 identity renderer"
      "PERSISTENT-HASH" uint64_identity.source;
    assert_rendered_target "midnight Uint64 identity renderer"
      "MIDNIGHT-ZKIR-V1" uint64_identity;
    assert_positive_parser_intent "midnight Uint64 identity renderer"
      uint64_identity_model uint64_identity;
    let field_identity_model = Model.midnight_field_identity_program () in
    let field_identity =
      render_positive_or_fail "midnight Field identity model"
        field_identity_model
    in
    assert_contains_text "midnight Field identity renderer"
      "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." field_identity.source;
    assert_contains_text "midnight Field identity renderer"
      "WORKING-STORAGE SECTION." field_identity.source;
    assert_contains_text "midnight Field identity renderer"
      "01  OUTPUT-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
      field_identity.source;
    assert_contains_text "midnight Field identity renderer"
      "05  SOURCE-FIELD PIC 9(78) USAGE IS COMPUTATIONAL-X."
      field_identity.source;
    assert_contains_text "midnight Field identity renderer"
      "ENTRY-POINT RUN USING SOURCE-FIELD." field_identity.source;
    assert_contains_text "midnight Field identity renderer"
      "MOVE FUNCTION IDENTITY(SOURCE-FIELD)" field_identity.source;
    assert_contains_text "midnight Field identity renderer" "TO OUTPUT-FIELD."
      field_identity.source;
    assert_contains_text "midnight Field identity renderer"
      "GOBACK RETURNING OUTPUT-FIELD." field_identity.source;
    assert_not_contains_text "midnight Field identity renderer"
      "PERSISTENT-HASH" field_identity.source;
    assert_rendered_target "midnight Field identity renderer"
      "MIDNIGHT-ZKIR-V1" field_identity;
    assert_positive_parser_intent "midnight Field identity renderer"
      field_identity_model field_identity;
    let boolean_identity_model = Model.midnight_boolean_identity_program () in
    let boolean_identity =
      render_positive_or_fail "midnight Boolean identity model"
        boolean_identity_model
    in
    assert_contains_text "midnight Boolean identity renderer"
      "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." boolean_identity.source;
    assert_contains_text "midnight Boolean identity renderer"
      "WORKING-STORAGE SECTION." boolean_identity.source;
    assert_contains_text "midnight Boolean identity renderer"
      "01  OUT-FLAG PIC BOOLEAN." boolean_identity.source;
    assert_contains_text "midnight Boolean identity renderer"
      "05  FLAG PIC BOOLEAN." boolean_identity.source;
    assert_contains_text "midnight Boolean identity renderer"
      "ENTRY-POINT RUN USING FLAG." boolean_identity.source;
    assert_contains_text "midnight Boolean identity renderer"
      "MOVE FUNCTION IDENTITY(FLAG)" boolean_identity.source;
    assert_contains_text "midnight Boolean identity renderer" "TO OUT-FLAG."
      boolean_identity.source;
    assert_contains_text "midnight Boolean identity renderer"
      "GOBACK RETURNING OUT-FLAG." boolean_identity.source;
    assert_not_contains_text "midnight Boolean identity renderer"
      "PERSISTENT-HASH" boolean_identity.source;
    assert_rendered_target "midnight Boolean identity renderer"
      "MIDNIGHT-ZKIR-V1" boolean_identity;
    assert_positive_parser_intent "midnight Boolean identity renderer"
      boolean_identity_model boolean_identity;
    let witness_hash_model = Model.midnight_witness_hash_disclosure_program () in
    let witness_hash =
      render_positive_or_fail "midnight witness hash disclosure model"
        witness_hash_model
    in
  assert_contains_text "midnight witness hash renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." witness_hash.source;
  assert_contains_text "midnight witness hash renderer"
    "WITNESS-STORAGE SECTION." witness_hash.source;
  assert_contains_text "midnight witness hash renderer"
    "CALL \"GET-LOCAL-WITNESS\"" witness_hash.source;
  assert_contains_text "midnight witness hash renderer"
    "RETURNING SECRET-KEY." witness_hash.source;
  assert_contains_text "midnight witness hash renderer"
    "MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)"
    witness_hash.source;
  assert_contains_text "midnight witness hash renderer"
    "TO DERIVED-KEY." witness_hash.source;
  assert_contains_text "midnight witness hash renderer"
    "MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE."
    witness_hash.source;
  assert_not_contains_text "midnight witness hash renderer"
    "CALL \"PERSISTENT-HASH\"" witness_hash.source;
  assert_not_contains_text "midnight witness hash renderer"
    "USING SECRET-KEY" witness_hash.source;
  assert_rendered_target "midnight witness hash renderer" "MIDNIGHT-ZKIR-V1"
    witness_hash;
  assert_positive_parser_intent "midnight witness hash renderer"
    witness_hash_model witness_hash;
  let bulletin_model = Model.midnight_privacy_bulletin_board_program () in
  let bulletin =
    render_positive_or_fail "midnight privacy bulletin board model"
      bulletin_model
  in
  assert_contains_text "midnight privacy bulletin board renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE." bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "ENTRY-POINT CLEAR-MESSAGE." bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "IF NOT STATUS-VACANT" bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "IF NOT STATUS-OCCUPIED" bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "IF DERIVED-KEY NOT EQUAL AUTHOR-PUBLIC-KEY" bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "CALL \"GET-LOCAL-WITNESS\"" bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "RETURNING SECRET-KEY." bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)"
    bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "MOVE 1 TO BOARD-STATUS WITH DISCLOSURE." bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE."
    bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE."
    bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "MOVE 0 TO BOARD-STATUS WITH DISCLOSURE." bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "MOVE SPACES TO CURRENT-MESSAGE WITH DISCLOSURE." bulletin.source;
  assert_contains_text "midnight privacy bulletin board renderer"
    "MOVE LOW-VALUES TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE."
    bulletin.source;
  assert_not_contains_text "midnight privacy bulletin board renderer"
    "CALL \"PERSISTENT-HASH\"" bulletin.source;
  assert_not_contains_text "midnight privacy bulletin board renderer"
    "USING SECRET-KEY" bulletin.source;
  assert_not_contains_text "midnight privacy bulletin board renderer"
    "DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE" bulletin.source;
  assert_rendered_target "midnight privacy bulletin board renderer"
    "MIDNIGHT-ZKIR-V1" bulletin;
  assert_positive_parser_intent "midnight privacy bulletin board renderer"
    bulletin_model bulletin;
  let read_only_model = Model.midnight_read_only_ledger_program () in
  let read_only =
    render_positive_or_fail "midnight read-only ledger model" read_only_model
  in
  assert_contains_text "midnight read-only ledger renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." read_only.source;
  assert_contains_text "midnight read-only ledger renderer"
    "LEDGER-STORAGE SECTION." read_only.source;
  assert_contains_text "midnight read-only ledger renderer"
    "01  CURRENT-VALUE PIC 9." read_only.source;
  assert_contains_text "midnight read-only ledger renderer"
    "ENTRY-POINT READ-VALUE." read_only.source;
  assert_contains_text "midnight read-only ledger renderer"
    "GOBACK RETURNING CURRENT-VALUE." read_only.source;
  assert_rendered_target "midnight read-only ledger renderer" "MIDNIGHT-ZKIR-V1"
    read_only;
  assert_positive_parser_intent "midnight read-only ledger renderer"
    read_only_model read_only;
  let read_only_bytes_model = Model.midnight_read_only_ledger_bytes_program () in
  let read_only_bytes =
    render_positive_or_fail "midnight byte read-only ledger model"
      read_only_bytes_model
  in
  assert_contains_text "midnight byte read-only ledger renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." read_only_bytes.source;
  assert_contains_text "midnight byte read-only ledger renderer"
    "LEDGER-STORAGE SECTION." read_only_bytes.source;
  assert_contains_text "midnight byte read-only ledger renderer"
    "01  LEDGER-KEY OCTET-VECTOR LENGTH 32." read_only_bytes.source;
  assert_contains_text "midnight byte read-only ledger renderer"
    "ENTRY-POINT READ-KEY." read_only_bytes.source;
  assert_contains_text "midnight byte read-only ledger renderer"
    "GOBACK RETURNING LEDGER-KEY." read_only_bytes.source;
  assert_rendered_target "midnight byte read-only ledger renderer"
    "MIDNIGHT-ZKIR-V1" read_only_bytes;
  assert_positive_parser_intent "midnight byte read-only ledger renderer"
    read_only_bytes_model read_only_bytes;
  let read_only_group_leaf_model =
    Model.midnight_read_only_ledger_group_leaf_program ()
  in
  let read_only_group_leaf =
    render_positive_or_fail "midnight group-leaf read-only ledger model"
      read_only_group_leaf_model
  in
  assert_contains_text "midnight group-leaf read-only ledger renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." read_only_group_leaf.source;
  assert_contains_text "midnight group-leaf read-only ledger renderer"
    "LEDGER-STORAGE SECTION." read_only_group_leaf.source;
  assert_contains_text "midnight group-leaf read-only ledger renderer"
    "01 ACCOUNT-STATE." read_only_group_leaf.source;
  assert_contains_text "midnight group-leaf read-only ledger renderer"
    "05 ACCOUNT-NONCE PIC 9 VALUE 0." read_only_group_leaf.source;
  assert_contains_text "midnight group-leaf read-only ledger renderer"
    "05 ACCOUNT-KEY OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES."
    read_only_group_leaf.source;
  assert_contains_text "midnight group-leaf read-only ledger renderer"
    "ENTRY-POINT READ-NONCE." read_only_group_leaf.source;
  assert_contains_text "midnight group-leaf read-only ledger renderer"
    "GOBACK RETURNING ACCOUNT-NONCE OF ACCOUNT-STATE."
    read_only_group_leaf.source;
  assert_rendered_target "midnight group-leaf read-only ledger renderer"
    "MIDNIGHT-ZKIR-V1" read_only_group_leaf;
  assert_positive_parser_intent
    "midnight group-leaf read-only ledger renderer" read_only_group_leaf_model
    read_only_group_leaf;
  let byte_constant_model = Model.midnight_fixed_byte_constant_program () in
  let byte_constant =
    render_positive_or_fail "midnight fixed-byte constant model"
      byte_constant_model
  in
  assert_contains_text "midnight fixed-byte constant renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." byte_constant.source;
  assert_contains_text "midnight fixed-byte constant renderer"
    "WORKING-STORAGE SECTION." byte_constant.source;
  assert_contains_text "midnight fixed-byte constant renderer"
    "01 RESULT-BYTES OCTET-VECTOR LENGTH 5 VALUE \"HELLO\"."
    byte_constant.source;
  assert_contains_text "midnight fixed-byte constant renderer"
    "ENTRY-POINT RUN." byte_constant.source;
  assert_contains_text "midnight fixed-byte constant renderer"
    "GOBACK RETURNING RESULT-BYTES." byte_constant.source;
  assert_rendered_target "midnight fixed-byte constant renderer"
    "MIDNIGHT-ZKIR-V1" byte_constant;
  assert_positive_parser_intent "midnight fixed-byte constant renderer"
    byte_constant_model byte_constant;
  let string_concat_model = Model.midnight_string_fixed_byte_concat_program () in
  let string_concat =
    render_positive_or_fail "midnight STRING fixed-byte concat model"
      string_concat_model
  in
  assert_contains_text "midnight STRING fixed-byte concat renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." string_concat.source;
  assert_contains_text "midnight STRING fixed-byte concat renderer"
    "WORKING-STORAGE SECTION." string_concat.source;
  assert_contains_text "midnight STRING fixed-byte concat renderer"
    "01  JOINED OCTET-VECTOR LENGTH 5." string_concat.source;
  assert_contains_text "midnight STRING fixed-byte concat renderer"
    "05  PART-A OCTET-VECTOR LENGTH 2." string_concat.source;
  assert_contains_text "midnight STRING fixed-byte concat renderer"
    "05  PART-B OCTET-VECTOR LENGTH 3." string_concat.source;
  assert_contains_text "midnight STRING fixed-byte concat renderer"
    "ENTRY-POINT JOIN-BYTES USING PART-A PART-B." string_concat.source;
  assert_contains_text "midnight STRING fixed-byte concat renderer"
    "STRING PART-A DELIMITED BY SIZE" string_concat.source;
  assert_contains_text "midnight STRING fixed-byte concat renderer"
    "PART-B DELIMITED BY SIZE" string_concat.source;
  assert_contains_text "midnight STRING fixed-byte concat renderer"
    "INTO JOINED" string_concat.source;
  assert_contains_text "midnight STRING fixed-byte concat renderer"
    "GOBACK RETURNING JOINED." string_concat.source;
  assert_rendered_target "midnight STRING fixed-byte concat renderer"
    "MIDNIGHT-ZKIR-V1" string_concat;
  assert_positive_parser_intent "midnight STRING fixed-byte concat renderer"
    string_concat_model string_concat;
  let constant_concat_model = Model.midnight_constant_bytes_concat_program () in
  let constant_concat =
    render_positive_or_fail "midnight constant byte concat model"
      constant_concat_model
  in
  assert_contains_text "midnight constant byte concat renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." constant_concat.source;
  assert_contains_text "midnight constant byte concat renderer"
    "WORKING-STORAGE SECTION." constant_concat.source;
  assert_contains_text "midnight constant byte concat renderer"
    "01  JOINED OCTET-VECTOR LENGTH 5." constant_concat.source;
  assert_contains_text "midnight constant byte concat renderer"
    "01 PART-A OCTET-VECTOR LENGTH 2 VALUE \"AB\"."
    constant_concat.source;
  assert_contains_text "midnight constant byte concat renderer"
    "01 PART-B OCTET-VECTOR LENGTH 3 VALUE \"CDE\"."
    constant_concat.source;
  assert_contains_text "midnight constant byte concat renderer"
    "ENTRY-POINT JOIN-VALUES." constant_concat.source;
  assert_contains_text "midnight constant byte concat renderer"
    "STRING PART-A DELIMITED BY SIZE" constant_concat.source;
  assert_contains_text "midnight constant byte concat renderer"
    "PART-B DELIMITED BY SIZE" constant_concat.source;
  assert_contains_text "midnight constant byte concat renderer"
    "INTO JOINED" constant_concat.source;
  assert_contains_text "midnight constant byte concat renderer"
    "GOBACK RETURNING JOINED." constant_concat.source;
  assert_rendered_target "midnight constant byte concat renderer"
    "MIDNIGHT-ZKIR-V1" constant_concat;
  assert_positive_parser_intent "midnight constant byte concat renderer"
    constant_concat_model constant_concat;
  let runtime_string_model =
    Model.midnight_runtime_string_delimiter_program ()
  in
  let runtime_string =
    render_positive_or_fail "midnight runtime STRING delimiter model"
      runtime_string_model
  in
  assert_contains_text "midnight runtime STRING delimiter renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." runtime_string.source;
  assert_contains_text "midnight runtime STRING delimiter renderer"
    "WORKING-STORAGE SECTION." runtime_string.source;
  assert_contains_text "midnight runtime STRING delimiter renderer"
    "01 SOURCE-VALUE OCTET-VECTOR LENGTH 5 VALUE \"AB-CD\"."
    runtime_string.source;
  assert_contains_text "midnight runtime STRING delimiter renderer"
    "01  JOINED OCTET-VECTOR LENGTH 2." runtime_string.source;
  assert_contains_text "midnight runtime STRING delimiter renderer"
    "LINKAGE SECTION." runtime_string.source;
  assert_contains_text "midnight runtime STRING delimiter renderer"
    "05  DELIM OCTET-VECTOR LENGTH 1." runtime_string.source;
  assert_contains_text "midnight runtime STRING delimiter renderer"
    "ENTRY-POINT RUN USING DELIM." runtime_string.source;
  assert_contains_text "midnight runtime STRING delimiter renderer"
    "STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED"
    runtime_string.source;
  assert_contains_text "midnight runtime STRING delimiter renderer"
    "GOBACK RETURNING JOINED." runtime_string.source;
  assert_rendered_target "midnight runtime STRING delimiter renderer"
    "MIDNIGHT-ZKIR-V1" runtime_string;
  assert_positive_parser_intent "midnight runtime STRING delimiter renderer"
    runtime_string_model runtime_string;
  let runtime_unstring_model =
    Model.midnight_runtime_unstring_delimiter_program ()
  in
  let runtime_unstring =
    render_positive_or_fail "midnight runtime UNSTRING delimiter model"
      runtime_unstring_model
  in
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "WORKING-STORAGE SECTION." runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "01  LEFT-PART OCTET-VECTOR LENGTH 2." runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "01  RIGHT-PART OCTET-VECTOR LENGTH 2." runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "01  JOINED OCTET-VECTOR LENGTH 4." runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "LINKAGE SECTION." runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "05  SOURCE-VALUE OCTET-VECTOR LENGTH 5." runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "05  DELIM OCTET-VECTOR LENGTH 1." runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "ENTRY-POINT RUN USING SOURCE-VALUE DELIM." runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "UNSTRING SOURCE-VALUE" runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "DELIMITED BY DELIM" runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "INTO LEFT-PART RIGHT-PART" runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "STRING LEFT-PART DELIMITED BY SIZE" runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "RIGHT-PART DELIMITED BY SIZE" runtime_unstring.source;
  assert_contains_text "midnight runtime UNSTRING delimiter renderer"
    "GOBACK RETURNING JOINED." runtime_unstring.source;
  assert_rendered_target "midnight runtime UNSTRING delimiter renderer"
    "MIDNIGHT-ZKIR-V1" runtime_unstring;
  assert_positive_parser_intent "midnight runtime UNSTRING delimiter renderer"
    runtime_unstring_model runtime_unstring;
  let runtime_string_pointer_model =
    Model.midnight_runtime_string_pointer_program ()
  in
  let runtime_string_pointer =
    render_positive_or_fail "midnight runtime STRING pointer model"
      runtime_string_pointer_model
  in
  assert_contains_text "midnight runtime STRING pointer renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." runtime_string_pointer.source;
  assert_contains_text "midnight runtime STRING pointer renderer"
    "01 SOURCE-VALUE OCTET-VECTOR LENGTH 5 VALUE \"AB-CD\"."
    runtime_string_pointer.source;
  assert_contains_text "midnight runtime STRING pointer renderer"
    "01 JOINED OCTET-VECTOR LENGTH 5 VALUE \"WXYZQ\"."
    runtime_string_pointer.source;
  assert_contains_text "midnight runtime STRING pointer renderer"
    "01 PTR PIC 9 VALUE 1." runtime_string_pointer.source;
  assert_contains_text "midnight runtime STRING pointer renderer"
    "05  DELIM OCTET-VECTOR LENGTH 1." runtime_string_pointer.source;
  assert_contains_text "midnight runtime STRING pointer renderer"
    "05  INPUT-PTR PIC 9." runtime_string_pointer.source;
  assert_contains_text "midnight runtime STRING pointer renderer"
    "ENTRY-POINT RUN USING DELIM INPUT-PTR." runtime_string_pointer.source;
  assert_contains_text "midnight runtime STRING pointer renderer"
    "MOVE INPUT-PTR TO PTR." runtime_string_pointer.source;
  assert_contains_text "midnight runtime STRING pointer renderer"
    "STRING SOURCE-VALUE DELIMITED BY DELIM INTO JOINED"
    runtime_string_pointer.source;
  assert_contains_text "midnight runtime STRING pointer renderer"
    "WITH POINTER PTR" runtime_string_pointer.source;
  assert_contains_text "midnight runtime STRING pointer renderer"
    "GOBACK RETURNING JOINED." runtime_string_pointer.source;
  assert_rendered_target "midnight runtime STRING pointer renderer"
    "MIDNIGHT-ZKIR-V1" runtime_string_pointer;
  assert_positive_parser_intent "midnight runtime STRING pointer renderer"
    runtime_string_pointer_model runtime_string_pointer;
  let runtime_unstring_pointer_model =
    Model.midnight_runtime_unstring_pointer_program ()
  in
  let runtime_unstring_pointer =
    render_positive_or_fail "midnight runtime UNSTRING pointer model"
      runtime_unstring_pointer_model
  in
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "01 SOURCE-VALUE OCTET-VECTOR LENGTH 5 VALUE \"AB|CD\"."
    runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "01 SCAN-PTR PIC 9 VALUE 1." runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "01 LEFT-PART OCTET-VECTOR LENGTH 1." runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "01 RIGHT-PART OCTET-VECTOR LENGTH 2." runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "01 JOINED OCTET-VECTOR LENGTH 3." runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "05  INPUT-PTR PIC 9." runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "ENTRY-POINT RUN USING INPUT-PTR." runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "MOVE INPUT-PTR TO SCAN-PTR." runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "UNSTRING SOURCE-VALUE" runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "DELIMITED BY \"|\"" runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "WITH POINTER SCAN-PTR" runtime_unstring_pointer.source;
  assert_contains_text "midnight runtime UNSTRING pointer renderer"
    "GOBACK RETURNING JOINED." runtime_unstring_pointer.source;
  assert_rendered_target "midnight runtime UNSTRING pointer renderer"
    "MIDNIGHT-ZKIR-V1" runtime_unstring_pointer;
  assert_positive_parser_intent "midnight runtime UNSTRING pointer renderer"
    runtime_unstring_pointer_model runtime_unstring_pointer;
  let fixed_byte_length_model = Model.midnight_fixed_byte_length_program () in
  let fixed_byte_length =
    render_positive_or_fail "midnight fixed-byte LENGTH OF model"
      fixed_byte_length_model
  in
  assert_contains_text "midnight fixed-byte LENGTH OF renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." fixed_byte_length.source;
  assert_contains_text "midnight fixed-byte LENGTH OF renderer"
    "WORKING-STORAGE SECTION." fixed_byte_length.source;
  assert_contains_text "midnight fixed-byte LENGTH OF renderer"
    "01  OUT-LENGTH PIC 9." fixed_byte_length.source;
  assert_contains_text "midnight fixed-byte LENGTH OF renderer"
    "LINKAGE SECTION." fixed_byte_length.source;
  assert_contains_text "midnight fixed-byte LENGTH OF renderer"
    "05  SOURCE-VALUE OCTET-VECTOR LENGTH 32." fixed_byte_length.source;
  assert_contains_text "midnight fixed-byte LENGTH OF renderer"
    "ENTRY-POINT RUN USING SOURCE-VALUE." fixed_byte_length.source;
  assert_contains_text "midnight fixed-byte LENGTH OF renderer"
    "COMPUTE OUT-LENGTH = LENGTH OF SOURCE-VALUE." fixed_byte_length.source;
  assert_contains_text "midnight fixed-byte LENGTH OF renderer"
    "GOBACK RETURNING OUT-LENGTH." fixed_byte_length.source;
  assert_rendered_target "midnight fixed-byte LENGTH OF renderer"
    "MIDNIGHT-ZKIR-V1" fixed_byte_length;
  assert_positive_parser_intent "midnight fixed-byte LENGTH OF renderer"
    fixed_byte_length_model fixed_byte_length;
  let vector_length_model = Model.midnight_vector_length_program () in
  let vector_length =
    render_positive_or_fail "midnight vector LENGTH OF model"
      vector_length_model
  in
  assert_contains_text "midnight vector LENGTH OF renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." vector_length.source;
  assert_contains_text "midnight vector LENGTH OF renderer"
    "01  OUT-LENGTH PIC 9." vector_length.source;
  assert_contains_text "midnight vector LENGTH OF renderer"
    "LINKAGE SECTION." vector_length.source;
  assert_contains_text "midnight vector LENGTH OF renderer"
    "05 ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES."
    vector_length.source;
  assert_contains_text "midnight vector LENGTH OF renderer"
    "ENTRY-POINT RUN USING ALLOWED-KEYS." vector_length.source;
  assert_contains_text "midnight vector LENGTH OF renderer"
    "COMPUTE OUT-LENGTH = LENGTH OF ALLOWED-KEYS." vector_length.source;
  assert_contains_text "midnight vector LENGTH OF renderer"
    "GOBACK RETURNING OUT-LENGTH." vector_length.source;
  assert_rendered_target "midnight vector LENGTH OF renderer"
    "MIDNIGHT-ZKIR-V1" vector_length;
  assert_positive_parser_intent "midnight vector LENGTH OF renderer"
    vector_length_model vector_length;
  let fixed_byte_slice_model = Model.midnight_fixed_byte_slice_program () in
  let fixed_byte_slice =
    render_positive_or_fail "midnight fixed-byte SLICE-BYTES model"
      fixed_byte_slice_model
  in
  assert_contains_text "midnight fixed-byte SLICE-BYTES renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." fixed_byte_slice.source;
  assert_contains_text "midnight fixed-byte SLICE-BYTES renderer"
    "WORKING-STORAGE SECTION." fixed_byte_slice.source;
  assert_contains_text "midnight fixed-byte SLICE-BYTES renderer"
    "01  TAIL-VALUE OCTET-VECTOR LENGTH 31." fixed_byte_slice.source;
  assert_contains_text "midnight fixed-byte SLICE-BYTES renderer"
    "LINKAGE SECTION." fixed_byte_slice.source;
  assert_contains_text "midnight fixed-byte SLICE-BYTES renderer"
    "05  SOURCE-VALUE OCTET-VECTOR LENGTH 32." fixed_byte_slice.source;
  assert_contains_text "midnight fixed-byte SLICE-BYTES renderer"
    "ENTRY-POINT TAKE-TAIL USING SOURCE-VALUE." fixed_byte_slice.source;
  assert_contains_text "midnight fixed-byte SLICE-BYTES renderer"
    "MOVE FUNCTION SLICE-BYTES(1, 31, SOURCE-VALUE)"
    fixed_byte_slice.source;
  assert_contains_text "midnight fixed-byte SLICE-BYTES renderer"
    "TO TAIL-VALUE." fixed_byte_slice.source;
  assert_contains_text "midnight fixed-byte SLICE-BYTES renderer"
    "GOBACK RETURNING TAIL-VALUE." fixed_byte_slice.source;
  assert_rendered_target "midnight fixed-byte SLICE-BYTES renderer"
    "MIDNIGHT-ZKIR-V1" fixed_byte_slice;
  assert_positive_parser_intent "midnight fixed-byte SLICE-BYTES renderer"
    fixed_byte_slice_model fixed_byte_slice;
  let fixed_byte_index_model = Model.midnight_fixed_byte_index_program () in
  let fixed_byte_index =
    render_positive_or_fail "midnight fixed-byte indexed-read model"
      fixed_byte_index_model
  in
  assert_contains_text "midnight fixed-byte indexed-read renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." fixed_byte_index.source;
  assert_contains_text "midnight fixed-byte indexed-read renderer"
    "WORKING-STORAGE SECTION." fixed_byte_index.source;
  assert_contains_text "midnight fixed-byte indexed-read renderer"
    "01  SELECTED-BYTE OCTET-VECTOR LENGTH 1." fixed_byte_index.source;
  assert_contains_text "midnight fixed-byte indexed-read renderer"
    "LINKAGE SECTION." fixed_byte_index.source;
  assert_contains_text "midnight fixed-byte indexed-read renderer"
    "05  SOURCE-BYTES OCTET-VECTOR LENGTH 5." fixed_byte_index.source;
  assert_contains_text "midnight fixed-byte indexed-read renderer"
    "05  INPUT-IDX PIC 9." fixed_byte_index.source;
  assert_contains_text "midnight fixed-byte indexed-read renderer"
    "ENTRY-POINT RUN USING SOURCE-BYTES INPUT-IDX." fixed_byte_index.source;
  assert_contains_text "midnight fixed-byte indexed-read renderer"
    "MOVE SOURCE-BYTES(INPUT-IDX) TO SELECTED-BYTE." fixed_byte_index.source;
  assert_contains_text "midnight fixed-byte indexed-read renderer"
    "GOBACK RETURNING SELECTED-BYTE." fixed_byte_index.source;
  assert_rendered_target "midnight fixed-byte indexed-read renderer"
    "MIDNIGHT-ZKIR-V1" fixed_byte_index;
  assert_positive_parser_intent "midnight fixed-byte indexed-read renderer"
    fixed_byte_index_model fixed_byte_index;
  let vector_index_model = Model.midnight_vector_index_program () in
  let vector_index =
    render_positive_or_fail "midnight vector indexed-read model"
      vector_index_model
  in
  assert_contains_text "midnight vector indexed-read renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." vector_index.source;
  assert_contains_text "midnight vector indexed-read renderer"
    "WORKING-STORAGE SECTION." vector_index.source;
  assert_contains_text "midnight vector indexed-read renderer"
    "01  SELECTED-KEY OCTET-VECTOR LENGTH 32." vector_index.source;
  assert_contains_text "midnight vector indexed-read renderer"
    "LINKAGE SECTION." vector_index.source;
  assert_contains_text "midnight vector indexed-read renderer"
    "05 ALLOWED-KEYS PIC X(32) USAGE IS OCTET-VECTOR OCCURS 3 TIMES."
    vector_index.source;
  assert_contains_text "midnight vector indexed-read renderer"
    "05  INPUT-IDX PIC 9." vector_index.source;
  assert_contains_text "midnight vector indexed-read renderer"
    "ENTRY-POINT RUN USING ALLOWED-KEYS INPUT-IDX." vector_index.source;
  assert_contains_text "midnight vector indexed-read renderer"
    "MOVE ALLOWED-KEYS(INPUT-IDX) TO SELECTED-KEY." vector_index.source;
  assert_contains_text "midnight vector indexed-read renderer"
    "GOBACK RETURNING SELECTED-KEY." vector_index.source;
  assert_rendered_target "midnight vector indexed-read renderer"
    "MIDNIGHT-ZKIR-V1" vector_index;
  assert_positive_parser_intent "midnight vector indexed-read renderer"
    vector_index_model vector_index;
  let inspect_replacing_model = Model.midnight_inspect_replacing_program () in
  let inspect_replacing =
    render_positive_or_fail "midnight INSPECT REPLACING model"
      inspect_replacing_model
  in
  assert_contains_text "midnight INSPECT REPLACING renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." inspect_replacing.source;
  assert_contains_text "midnight INSPECT REPLACING renderer"
    "WORKING-STORAGE SECTION." inspect_replacing.source;
  assert_contains_text "midnight INSPECT REPLACING renderer"
    "01  TEXT-DATA OCTET-VECTOR LENGTH 5." inspect_replacing.source;
  assert_contains_text "midnight INSPECT REPLACING renderer"
    "LINKAGE SECTION." inspect_replacing.source;
  assert_contains_text "midnight INSPECT REPLACING renderer"
    "05  PASSING-TEXT OCTET-VECTOR LENGTH 5." inspect_replacing.source;
  assert_contains_text "midnight INSPECT REPLACING renderer"
    "05  SEARCH-BYTE OCTET-VECTOR LENGTH 1." inspect_replacing.source;
  assert_contains_text "midnight INSPECT REPLACING renderer"
    "05  REPLACEMENT-BYTE OCTET-VECTOR LENGTH 1."
    inspect_replacing.source;
  assert_contains_text "midnight INSPECT REPLACING renderer"
    "ENTRY-POINT RUN USING PASSING-TEXT SEARCH-BYTE REPLACEMENT-BYTE."
    inspect_replacing.source;
  assert_contains_text "midnight INSPECT REPLACING renderer"
    "MOVE PASSING-TEXT TO TEXT-DATA." inspect_replacing.source;
  assert_contains_text "midnight INSPECT REPLACING renderer"
    "INSPECT TEXT-DATA REPLACING ALL SEARCH-BYTE BY REPLACEMENT-BYTE."
    inspect_replacing.source;
  assert_contains_text "midnight INSPECT REPLACING renderer"
    "GOBACK RETURNING TEXT-DATA." inspect_replacing.source;
  assert_rendered_target "midnight INSPECT REPLACING renderer"
    "MIDNIGHT-ZKIR-V1" inspect_replacing;
  assert_positive_parser_intent "midnight INSPECT REPLACING renderer"
    inspect_replacing_model inspect_replacing;
  List.iter
    (fun (label, model, inspect_line) ->
      let rendered = render_positive_or_fail label model in
      assert_contains_text label "COMPILER-TARGET. MIDNIGHT-ZKIR-V1."
        rendered.source;
      assert_contains_text label "WORKING-STORAGE SECTION." rendered.source;
      assert_contains_text label "01  TEXT-DATA OCTET-VECTOR LENGTH 5."
        rendered.source;
      assert_contains_text label "LINKAGE SECTION." rendered.source;
      assert_contains_text label "05  PASSING-TEXT OCTET-VECTOR LENGTH 5."
        rendered.source;
      assert_contains_text label "05  SEARCH-BYTE OCTET-VECTOR LENGTH 1."
        rendered.source;
      assert_contains_text label
        "05  REPLACEMENT-BYTE OCTET-VECTOR LENGTH 1." rendered.source;
      assert_contains_text label
        "ENTRY-POINT RUN USING PASSING-TEXT SEARCH-BYTE REPLACEMENT-BYTE."
        rendered.source;
      assert_contains_text label "MOVE PASSING-TEXT TO TEXT-DATA."
        rendered.source;
      assert_contains_text label inspect_line rendered.source;
      assert_contains_text label "GOBACK RETURNING TEXT-DATA."
        rendered.source;
      assert_rendered_target label "MIDNIGHT-ZKIR-V1" rendered;
      assert_positive_parser_intent label model rendered)
    [
      ( "midnight INSPECT REPLACING FIRST renderer",
        Model.midnight_inspect_replacing_first_program (),
        "INSPECT TEXT-DATA REPLACING FIRST SEARCH-BYTE BY REPLACEMENT-BYTE." );
      ( "midnight INSPECT REPLACING LEADING renderer",
        Model.midnight_inspect_replacing_leading_program (),
        "INSPECT TEXT-DATA REPLACING LEADING SEARCH-BYTE BY \
         REPLACEMENT-BYTE." );
    ];
  let inspect_tallying_model = Model.midnight_inspect_tallying_program () in
  let inspect_tallying =
    render_positive_or_fail "midnight INSPECT TALLYING model"
      inspect_tallying_model
  in
  assert_contains_text "midnight INSPECT TALLYING renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." inspect_tallying.source;
  assert_contains_text "midnight INSPECT TALLYING renderer"
    "WORKING-STORAGE SECTION." inspect_tallying.source;
  assert_contains_text "midnight INSPECT TALLYING renderer"
    "01  CHAR-COUNT PIC 9 VALUE 0." inspect_tallying.source;
  assert_contains_text "midnight INSPECT TALLYING renderer"
    "LINKAGE SECTION." inspect_tallying.source;
  assert_contains_text "midnight INSPECT TALLYING renderer"
    "05  PASSING-TEXT OCTET-VECTOR LENGTH 5." inspect_tallying.source;
  assert_contains_text "midnight INSPECT TALLYING renderer"
    "05  NEEDLE OCTET-VECTOR LENGTH 1." inspect_tallying.source;
  assert_contains_text "midnight INSPECT TALLYING renderer"
    "ENTRY-POINT RUN USING PASSING-TEXT NEEDLE." inspect_tallying.source;
  assert_contains_text "midnight INSPECT TALLYING renderer"
    "INSPECT PASSING-TEXT TALLYING CHAR-COUNT FOR ALL NEEDLE."
    inspect_tallying.source;
  assert_contains_text "midnight INSPECT TALLYING renderer"
    "GOBACK RETURNING CHAR-COUNT." inspect_tallying.source;
  assert_rendered_target "midnight INSPECT TALLYING renderer"
    "MIDNIGHT-ZKIR-V1" inspect_tallying;
  assert_positive_parser_intent "midnight INSPECT TALLYING renderer"
    inspect_tallying_model inspect_tallying;
  let boolean_value_constant_model =
    Model.midnight_boolean_value_constant_program ()
  in
  let boolean_value_constant =
    render_positive_or_fail "midnight Boolean value constant model"
      boolean_value_constant_model
  in
  assert_contains_text "midnight Boolean value constant renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." boolean_value_constant.source;
  assert_contains_text "midnight Boolean value constant renderer"
    "WORKING-STORAGE SECTION." boolean_value_constant.source;
  assert_contains_text "midnight Boolean value constant renderer"
    "01 SOURCE-FLAG PIC BOOLEAN VALUE TRUE." boolean_value_constant.source;
  assert_contains_text "midnight Boolean value constant renderer"
    "ENTRY-POINT RUN." boolean_value_constant.source;
  assert_contains_text "midnight Boolean value constant renderer"
    "GOBACK RETURNING SOURCE-FLAG." boolean_value_constant.source;
  assert_rendered_target "midnight Boolean value constant renderer"
    "MIDNIGHT-ZKIR-V1" boolean_value_constant;
  assert_positive_parser_intent "midnight Boolean value constant renderer"
    boolean_value_constant_model boolean_value_constant;
  let field_constant_model = Model.midnight_field_constant_program () in
  let field_constant =
    render_positive_or_fail "midnight Field constant model"
      field_constant_model
  in
  assert_contains_text "midnight Field constant renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." field_constant.source;
  assert_contains_text "midnight Field constant renderer"
    "WORKING-STORAGE SECTION." field_constant.source;
  assert_contains_text "midnight Field constant renderer"
    "01 RESULT-FIELD PIC 9(78) USAGE IS ZK-FIELD-ELEMENT VALUE 42."
    field_constant.source;
  assert_contains_text "midnight Field constant renderer"
    "ENTRY-POINT RUN." field_constant.source;
  assert_contains_text "midnight Field constant renderer"
    "GOBACK RETURNING RESULT-FIELD." field_constant.source;
  assert_rendered_target "midnight Field constant renderer"
    "MIDNIGHT-ZKIR-V1" field_constant;
  assert_positive_parser_intent "midnight Field constant renderer"
    field_constant_model field_constant;
  let uint64_constant_arithmetic_model =
    Model.midnight_uint64_constant_arithmetic_program ()
  in
  let uint64_constant_arithmetic =
    render_positive_or_fail "midnight Uint64 constant arithmetic model"
      uint64_constant_arithmetic_model
  in
  assert_contains_text "midnight Uint64 constant arithmetic renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." uint64_constant_arithmetic.source;
  assert_contains_text "midnight Uint64 constant arithmetic renderer"
    "WORKING-STORAGE SECTION." uint64_constant_arithmetic.source;
  assert_contains_text "midnight Uint64 constant arithmetic renderer"
    "01  RESULT-VALUE PIC 9." uint64_constant_arithmetic.source;
  assert_contains_text "midnight Uint64 constant arithmetic renderer"
    "ENTRY-POINT CONSTANT-ARITHMETIC." uint64_constant_arithmetic.source;
  assert_contains_text "midnight Uint64 constant arithmetic renderer"
    "COMPUTE RESULT-VALUE = 1 + 2." uint64_constant_arithmetic.source;
  assert_contains_text "midnight Uint64 constant arithmetic renderer"
    "GOBACK RETURNING RESULT-VALUE." uint64_constant_arithmetic.source;
  assert_not_contains_text "midnight Uint64 constant arithmetic renderer"
    "ON SIZE ERROR" uint64_constant_arithmetic.source;
  assert_not_contains_text "midnight Uint64 constant arithmetic renderer"
    "PERSISTENT-HASH" uint64_constant_arithmetic.source;
  assert_rendered_target "midnight Uint64 constant arithmetic renderer"
    "MIDNIGHT-ZKIR-V1" uint64_constant_arithmetic;
  assert_positive_parser_intent "midnight Uint64 constant arithmetic renderer"
    uint64_constant_arithmetic_model uint64_constant_arithmetic;
  let uint64_guarded_increment_model =
    Model.midnight_uint64_guarded_increment_program ()
  in
  let uint64_guarded_increment =
    render_positive_or_fail "midnight Uint64 guarded increment model"
      uint64_guarded_increment_model
  in
  assert_contains_text "midnight Uint64 guarded increment renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." uint64_guarded_increment.source;
  assert_contains_text "midnight Uint64 guarded increment renderer"
    "WORKING-STORAGE SECTION." uint64_guarded_increment.source;
  assert_contains_text "midnight Uint64 guarded increment renderer"
    "01  NEXT-IDX PIC 9." uint64_guarded_increment.source;
  assert_contains_text "midnight Uint64 guarded increment renderer"
    "LINKAGE SECTION." uint64_guarded_increment.source;
  assert_contains_text "midnight Uint64 guarded increment renderer"
    "05  IDX PIC 9." uint64_guarded_increment.source;
  assert_contains_text "midnight Uint64 guarded increment renderer"
    "ENTRY-POINT RUN USING IDX." uint64_guarded_increment.source;
  assert_contains_text "midnight Uint64 guarded increment renderer"
    "IF IDX IS LESS THAN 1 OR IDX IS GREATER THAN 3"
    uint64_guarded_increment.source;
  assert_contains_text "midnight Uint64 guarded increment renderer"
    "CODE \"IDX-RANGE\"" uint64_guarded_increment.source;
  assert_contains_text "midnight Uint64 guarded increment renderer"
    "COMPUTE NEXT-IDX = IDX + 1." uint64_guarded_increment.source;
  assert_contains_text "midnight Uint64 guarded increment renderer"
    "GOBACK RETURNING NEXT-IDX." uint64_guarded_increment.source;
  assert_not_contains_text "midnight Uint64 guarded increment renderer"
    "ON SIZE ERROR" uint64_guarded_increment.source;
  assert_not_contains_text "midnight Uint64 guarded increment renderer"
    "PERSISTENT-HASH" uint64_guarded_increment.source;
  assert_rendered_target "midnight Uint64 guarded increment renderer"
    "MIDNIGHT-ZKIR-V1" uint64_guarded_increment;
  assert_positive_parser_intent "midnight Uint64 guarded increment renderer"
    uint64_guarded_increment_model uint64_guarded_increment;
  let uint64_guarded_decrement_model =
    Model.midnight_uint64_guarded_decrement_program ()
  in
  let uint64_guarded_decrement =
    render_positive_or_fail "midnight Uint64 guarded decrement model"
      uint64_guarded_decrement_model
  in
  assert_contains_text "midnight Uint64 guarded decrement renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." uint64_guarded_decrement.source;
  assert_contains_text "midnight Uint64 guarded decrement renderer"
    "WORKING-STORAGE SECTION." uint64_guarded_decrement.source;
  assert_contains_text "midnight Uint64 guarded decrement renderer"
    "01  PREV-IDX PIC 9." uint64_guarded_decrement.source;
  assert_contains_text "midnight Uint64 guarded decrement renderer"
    "LINKAGE SECTION." uint64_guarded_decrement.source;
  assert_contains_text "midnight Uint64 guarded decrement renderer"
    "05  IDX PIC 9." uint64_guarded_decrement.source;
  assert_contains_text "midnight Uint64 guarded decrement renderer"
    "ENTRY-POINT RUN USING IDX." uint64_guarded_decrement.source;
  assert_contains_text "midnight Uint64 guarded decrement renderer"
    "IF IDX IS LESS THAN 1 OR IDX IS GREATER THAN 3"
    uint64_guarded_decrement.source;
  assert_contains_text "midnight Uint64 guarded decrement renderer"
    "CODE \"IDX-RANGE\"" uint64_guarded_decrement.source;
  assert_contains_text "midnight Uint64 guarded decrement renderer"
    "COMPUTE PREV-IDX = IDX - 1." uint64_guarded_decrement.source;
  assert_contains_text "midnight Uint64 guarded decrement renderer"
    "GOBACK RETURNING PREV-IDX." uint64_guarded_decrement.source;
  assert_not_contains_text "midnight Uint64 guarded decrement renderer"
    "ON SIZE ERROR" uint64_guarded_decrement.source;
  assert_not_contains_text "midnight Uint64 guarded decrement renderer"
    "PERSISTENT-HASH" uint64_guarded_decrement.source;
  assert_rendered_target "midnight Uint64 guarded decrement renderer"
    "MIDNIGHT-ZKIR-V1" uint64_guarded_decrement;
  assert_positive_parser_intent "midnight Uint64 guarded decrement renderer"
    uint64_guarded_decrement_model uint64_guarded_decrement;
  let assert_uint64_guarded_delta_renderer label model ~result_line
      ~compute_line ~return_line =
    let rendered = render_positive_or_fail label model in
    assert_contains_text label "COMPILER-TARGET. MIDNIGHT-ZKIR-V1."
      rendered.source;
    assert_contains_text label "WORKING-STORAGE SECTION." rendered.source;
    assert_contains_text label result_line rendered.source;
    assert_contains_text label "LINKAGE SECTION." rendered.source;
    assert_contains_text label "05  IDX PIC 9." rendered.source;
    assert_contains_text label "ENTRY-POINT RUN USING IDX." rendered.source;
    assert_contains_text label
      "IF IDX IS LESS THAN 2 OR IDX IS GREATER THAN 4" rendered.source;
    assert_contains_text label "CODE \"IDX-RANGE\"" rendered.source;
    assert_contains_text label compute_line rendered.source;
    assert_contains_text label return_line rendered.source;
    assert_not_contains_text label "ON SIZE ERROR" rendered.source;
    assert_not_contains_text label "PERSISTENT-HASH" rendered.source;
    assert_rendered_target label "MIDNIGHT-ZKIR-V1" rendered;
    assert_positive_parser_intent label model rendered
  in
  assert_uint64_guarded_delta_renderer
    "midnight Uint64 guarded add-delta renderer"
    (Model.midnight_uint64_guarded_add_delta_program ())
    ~result_line:"01  NEXT-IDX PIC 9."
    ~compute_line:"COMPUTE NEXT-IDX = IDX + 2."
    ~return_line:"GOBACK RETURNING NEXT-IDX.";
  assert_uint64_guarded_delta_renderer
    "midnight Uint64 guarded reversed add-delta renderer"
    (Model.midnight_uint64_guarded_reversed_add_delta_program ())
    ~result_line:"01  NEXT-IDX PIC 9."
    ~compute_line:"COMPUTE NEXT-IDX = 2 + IDX."
    ~return_line:"GOBACK RETURNING NEXT-IDX.";
  assert_uint64_guarded_delta_renderer
    "midnight Uint64 guarded subtract-delta renderer"
    (Model.midnight_uint64_guarded_subtract_delta_program ())
    ~result_line:"01  PREV-IDX PIC 9."
    ~compute_line:"COMPUTE PREV-IDX = IDX - 2."
    ~return_line:"GOBACK RETURNING PREV-IDX.";
  let unit_exit_model = Model.midnight_unit_exit_program () in
  let unit_exit =
    render_positive_or_fail "midnight unit EXIT-CIRCUIT model"
      unit_exit_model
  in
  assert_contains_text "midnight unit EXIT-CIRCUIT renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." unit_exit.source;
  assert_contains_text "midnight unit EXIT-CIRCUIT renderer" "DATA DIVISION."
    unit_exit.source;
  assert_contains_text "midnight unit EXIT-CIRCUIT renderer"
    "ENTRY-POINT RUN." unit_exit.source;
  assert_contains_text "midnight unit EXIT-CIRCUIT renderer" "EXIT-CIRCUIT."
    unit_exit.source;
  assert_not_contains_text "midnight unit EXIT-CIRCUIT renderer"
    "GOBACK RETURNING" unit_exit.source;
  assert_not_contains_text "midnight unit EXIT-CIRCUIT renderer"
    "PERSISTENT-HASH" unit_exit.source;
  assert_rendered_target "midnight unit EXIT-CIRCUIT renderer"
    "MIDNIGHT-ZKIR-V1" unit_exit;
  assert_positive_parser_intent "midnight unit EXIT-CIRCUIT renderer"
    unit_exit_model unit_exit;
  let unit_goback_model = Model.midnight_unit_goback_program () in
  let unit_goback =
    render_positive_or_fail "midnight unit GOBACK model" unit_goback_model
  in
  assert_contains_text "midnight unit GOBACK renderer"
    "COMPILER-TARGET. MIDNIGHT-ZKIR-V1." unit_goback.source;
  assert_contains_text "midnight unit GOBACK renderer" "DATA DIVISION."
    unit_goback.source;
  assert_contains_text "midnight unit GOBACK renderer" "ENTRY-POINT RUN."
    unit_goback.source;
  assert_contains_text "midnight unit GOBACK renderer" "GOBACK."
    unit_goback.source;
  assert_not_contains_text "midnight unit GOBACK renderer"
    "EXIT-CIRCUIT." unit_goback.source;
  assert_not_contains_text "midnight unit GOBACK renderer"
    "GOBACK RETURNING" unit_goback.source;
  assert_not_contains_text "midnight unit GOBACK renderer" "PERSISTENT-HASH"
    unit_goback.source;
  assert_rendered_target "midnight unit GOBACK renderer"
    "MIDNIGHT-ZKIR-V1" unit_goback;
  assert_positive_parser_intent "midnight unit GOBACK renderer"
    unit_goback_model unit_goback;
  assert_render_error "invalid target renderer" "CABOL-RENDER-NOT-POSITIVE"
    (Model.invalid_target_program ());
  assert_render_error "invalid octet-vector-as-field renderer"
    "CABOL-MODEL-SUGAR-CANONICALIZATION"
    (Model.invalid_octet_vector_reinterpreted_as_field_program ())

let assert_invalid_rendered_source label program =
  assert_program_valid label program;
  assert_render_error (label ^ " through positive renderer")
    "CABOL-RENDER-NOT-POSITIVE" program;
  let rendered = render_invalid_or_fail label program in
  let failure = rendered.Renderer.expected_failure in
  assert_expected_failure label (Model.failure_phase_name failure.phase)
    failure.diagnostic_code program.Model.expected_outcome;
  if rendered.renderer_id <> Renderer.invalid_renderer_id then
    failwith
      (Printf.sprintf "%s expected invalid renderer id %s, got %s" label
         Renderer.invalid_renderer_id rendered.renderer_id);
  let diagnostics = invalid_source_machine_diagnostics label rendered in
  let expected_codes =
    match rendered.expected_parse_diagnostic_code with
    | Some code -> [ code ]
    | None -> (
        match rendered.expected_lowerer_diagnostic_codes with
        | [] -> [ failure.diagnostic_code ]
        | codes -> codes)
  in
  assert_source_machine_diagnostics label failure expected_codes diagnostics

let assert_overwide_scenario_payload label expected_bytes expected_private
    scenario =
  match scenario.Model.inputs with
  | [ input ] -> (
      match input.value with
      | Model.Scenario_bytes_hex { bytes_hex; private_payload; _ } ->
          let actual_bytes = String.length bytes_hex / 2 in
          if actual_bytes <> expected_bytes then
            failwith
              (Printf.sprintf "%s expected %d payload bytes, got %d" label
                 expected_bytes actual_bytes);
          if private_payload <> expected_private then
            failwith
              (Printf.sprintf "%s expected private_payload=%b" label
                 expected_private)
      | Model.Scenario_integer _ | Model.Scenario_integer_text _
      | Model.Scenario_boolean _ | Model.Scenario_field_integer_text _
      | Model.Scenario_vector_elements _ | Model.Scenario_map_entries _ ->
          failwith (label ^ " expected bytes payload"))
  | _ -> failwith (label ^ " expected one scenario input")

let assert_generated_invalid_boundary_scenarios () =
  let bulletin_abi = midnight_abi_json (parse_privacy_bulletin_board ()) in
  let bytes width char =
    Cabol_midnight.Input_adapter.Bytes (String.make width char)
  in
  let entry = Model.overwide_boundary_scenario () in
  assert_scenario_valid "overwide entry argument fixture" entry;
  assert_expected_failure "overwide entry argument fixture" "input-adapter"
    "MIDNIGHT-SIZE-001" entry.expected_outcome;
  assert_overwide_scenario_payload "overwide entry argument fixture" 65
    false entry;
  let entry_diagnostics =
    Cabol_midnight.Input_adapter.validate_entry_arguments_from_abi_with_phase
      bulletin_abi ~entry_name:"POST-MESSAGE"
      [ ("PASSING-MESSAGE", bytes 65 'A') ]
  in
  assert_has_phased_diagnostic "overwide entry argument fixture"
    Cabol_midnight.Input_adapter.Input_adapter "MIDNIGHT-SIZE-001"
    entry_diagnostics;
  let ledger = Model.overwide_ledger_snapshot_scenario () in
  assert_scenario_valid "overwide ledger snapshot fixture" ledger;
  assert_expected_failure "overwide ledger snapshot fixture" "input-adapter"
    "MIDNIGHT-SIZE-001" ledger.expected_outcome;
  assert_overwide_scenario_payload "overwide ledger snapshot fixture" 33
    false ledger;
  let ledger_diagnostics =
    Cabol_midnight.Input_adapter.validate_ledger_snapshots_from_abi_with_phase
      bulletin_abi ~entry_name:"CLEAR-MESSAGE"
      [
        ("BOARD-STATUS", Cabol_midnight.Input_adapter.Integer 1);
        ("AUTHOR-PUBLIC-KEY", bytes 33 'B');
      ]
  in
  assert_has_phased_diagnostic "overwide ledger snapshot fixture"
    Cabol_midnight.Input_adapter.Input_adapter "MIDNIGHT-SIZE-001"
    ledger_diagnostics;
  let witness = Model.overwide_witness_return_scenario () in
  assert_scenario_valid "overwide witness return fixture" witness;
  assert_expected_failure "overwide witness return fixture" "proof-setup"
    "MIDNIGHT-SIZE-001" witness.expected_outcome;
  assert_overwide_scenario_payload "overwide witness return fixture" 33
    true witness;
  let witness_diagnostics =
    Cabol_midnight.Input_adapter.validate_witness_return_from_abi_with_phase
      bulletin_abi ~callback_name:"GET-LOCAL-WITNESS" (bytes 33 's')
  in
  assert_has_phased_diagnostic "overwide witness return fixture"
    Cabol_midnight.Input_adapter.Proof_setup "MIDNIGHT-SIZE-001"
    witness_diagnostics

let byte_of_hex_pair high low =
  let nibble = function
    | '0' .. '9' as c -> Char.code c - Char.code '0'
    | 'a' .. 'f' as c -> 10 + Char.code c - Char.code 'a'
    | 'A' .. 'F' as c -> 10 + Char.code c - Char.code 'A'
    | c -> failwith (Printf.sprintf "invalid hex character %C" c)
  in
  Char.chr ((nibble high lsl 4) + nibble low)

let bytes_of_hex hex =
  if String.length hex mod 2 <> 0 then
    failwith "generated hex payload has odd length";
  String.init (String.length hex / 2) (fun index ->
      byte_of_hex_pair hex.[index * 2] hex.[(index * 2) + 1])

let rec input_adapter_value_of_scenario_value = function
  | Model.Scenario_integer { value; _ } ->
      Cabol_midnight.Input_adapter.Integer value
  | Model.Scenario_integer_text { integer_text; _ } ->
      failwith
        ("decimal-text integer scenario value cannot be losslessly adapted to \
          the host Input_adapter.Integer representation: "
       ^ integer_text)
  | Model.Scenario_boolean { value; _ } -> Cabol_midnight.Input_adapter.Bool value
  | Model.Scenario_field_integer_text { integer_text; _ } ->
      Cabol_midnight.Input_adapter.Field (String.trim integer_text)
  | Model.Scenario_bytes_hex { bytes_hex; semantic_domain; _ } -> (
      match semantic_domain with
      | Model.Domain_field | Model.Domain_data ->
          Cabol_midnight.Input_adapter.Field bytes_hex
      | Model.Domain_bytes | Model.Domain_byte_vector ->
          Cabol_midnight.Input_adapter.Bytes (bytes_of_hex bytes_hex)
      | Model.Domain_integer | Model.Domain_boolean | Model.Domain_map
      | Model.Domain_invalid_profile ->
          failwith
            (Printf.sprintf "cannot adapt generated scenario domain %s"
               (Model.semantic_domain_name semantic_domain)))
  | Model.Scenario_map_entries { entries; _ } ->
      Cabol_midnight.Input_adapter.MapEntries
        (List.map
           (fun entry ->
             ( input_adapter_value_of_scenario_value entry.Model.key,
               input_adapter_value_of_scenario_value entry.Model.value ))
           entries)
  | Model.Scenario_vector_elements { elements; _ } ->
      Cabol_midnight.Input_adapter.Vector
        (List.map input_adapter_value_of_scenario_value elements)

let assert_duplicate_boundary_scenario () =
  let bulletin_abi = midnight_abi_json (parse_privacy_bulletin_board ()) in
  let scenario = Model.duplicate_boundary_entry_scenario () in
  assert_scenario_valid "duplicate boundary generated scenario" scenario;
  assert_expected_failure "duplicate boundary generated scenario"
    "input-adapter" "MIDNIGHT-INPUT-004" scenario.expected_outcome;
  let inputs =
    scenario.inputs
    |> List.map (fun (input : Model.scenario_input) ->
           ( input.compact_name,
             input_adapter_value_of_scenario_value input.value ))
  in
  let diagnostics =
    Cabol_midnight.Input_adapter.validate_entry_arguments_from_abi_with_phase
      bulletin_abi ~entry_name:"POST-MESSAGE" inputs
  in
  assert_has_phased_diagnostic "duplicate boundary generated scenario"
    Cabol_midnight.Input_adapter.Input_adapter "MIDNIGHT-INPUT-004"
    diagnostics

let assert_duplicate_map_key_scenario () =
  let map_abi = midnight_abi_json (parse_ledger_map_lookup_program ()) in
  let scenario = Model.duplicate_map_key_scenario () in
  assert_scenario_valid "duplicate map key generated scenario" scenario;
  assert_expected_failure "duplicate map key generated scenario"
    "input-adapter" "MIDNIGHT-INPUT-004" scenario.expected_outcome;
  let inputs =
    scenario.inputs
    |> List.map (fun (input : Model.scenario_input) ->
           ( input.compact_name,
             input_adapter_value_of_scenario_value input.value ))
  in
  let diagnostics =
    Cabol_midnight.Input_adapter.validate_ledger_snapshots_from_abi_with_phase
      map_abi ~entry_name:"LOOKUP-BALANCE" inputs
  in
  assert_has_phased_diagnostic "duplicate map key generated scenario"
    Cabol_midnight.Input_adapter.Input_adapter "MIDNIGHT-INPUT-004"
    diagnostics

let string_list values = `List (List.map (fun value -> `String value) values)

let replace_json_field name value = function
  | `Assoc fields -> `Assoc ((name, value) :: List.remove_assoc name fields)
  | _ -> failwith ("cannot replace JSON field " ^ name ^ " on non-object")

let add_json_string_list_member value = function
  | `List values as json
    when List.exists
           (function
             | `String existing -> String.equal existing value
             | _ -> false)
           values ->
      json
  | `List values -> `List (values @ [ `String value ])
  | _ -> failwith ("cannot add member to non-string-list JSON field")

let direct_emitter_source_ref
    (fixture : Model.malformed_direct_emitter_fixture) instruction_id =
  `Assoc
    [
      ("sourceArtifact", `String fixture.Model.source_encoder_input);
      ("circuit", `String fixture.circuit_name);
      ("instructionId", `String instruction_id);
      ("sourceFingerprint", `String fixture.malformed_fixture_id);
    ]

let direct_emitter_wire ?(source_kind = "value") ?(role = "working")
    ?(typ = "Bytes<32>") ?expression_id wire_id =
  let optional field = function
    | None -> []
    | Some value -> [ (field, `String value) ]
  in
  `Assoc
    ([
       ("wireId", `String wire_id);
       ("sourceKind", `String source_kind);
       ("role", `String role);
       ("type", `String typ);
     ]
    @ optional "expressionId" expression_id)

let direct_emitter_return_payload input_wire =
  `Assoc
    [
      ("returnExpressionInputWireId", `String input_wire);
      ("returnType", `String "Bytes<32>");
    ]

let direct_emitter_bytes_literal_payload output_wire =
  `Assoc
    [
      ("literalValue", `String "00000000000000000000000000000000");
      ("expressionType", `String "Bytes<32>");
      ("outputExpressionWireId", `String output_wire);
    ]

let direct_emitter_instruction ?(phase = "operation")
    ?(wire_opcode = "wire.return") ?(input_wire_ids = [ "wire-ret" ])
    ?(output_wire_ids = []) ?expression_id ?encoder_payload
    ?source_instruction_ref instruction_id =
  let optional field = function
    | None -> []
    | Some value -> [ (field, value) ]
  in
  let optional_string field = function
    | None -> []
    | Some value -> [ (field, `String value) ]
  in
  `Assoc
    ([
       ("instructionId", `String instruction_id);
       ("phase", `String phase);
       ("wireOpcode", `String wire_opcode);
       ("inputWireIds", string_list input_wire_ids);
       ("outputWireIds", string_list output_wire_ids);
     ]
    @ optional_string "expressionId" expression_id
    @ optional "encoderPayload" encoder_payload
    @ optional "sourceInstructionRef" source_instruction_ref)

let direct_emitter_return_instruction ?input_wire ?encoder_payload
    ?source_instruction_ref (fixture : Model.malformed_direct_emitter_fixture) =
  let input_wire = Option.value input_wire ~default:"wire-ret" in
  let encoder_payload =
    match encoder_payload with
    | Some payload -> Some payload
    | None -> Some (direct_emitter_return_payload input_wire)
  in
  let source_instruction_ref =
    match source_instruction_ref with
    | Some value -> Some value
    | None -> Some (direct_emitter_source_ref fixture "instr-return")
  in
  direct_emitter_instruction "instr-return" ~input_wire_ids:[ input_wire ]
    ?encoder_payload ?source_instruction_ref

let direct_emitter_bytes_literal_instruction
    (fixture : Model.malformed_direct_emitter_fixture) instruction_id output_wire =
  direct_emitter_instruction instruction_id ~phase:"expression"
    ~wire_opcode:"wire.expr.bytes-literal" ~input_wire_ids:[]
    ~output_wire_ids:[ output_wire ] ~expression_id:("expr-" ^ instruction_id)
    ~encoder_payload:(direct_emitter_bytes_literal_payload output_wire)
    ~source_instruction_ref:(direct_emitter_source_ref fixture instruction_id)

let direct_emitter_base_wires =
  [
    direct_emitter_wire "wire-arg" ~role:"public-input";
    direct_emitter_wire "wire-ret" ~role:"working";
  ]

let direct_emitter_base_circuit
    (fixture : Model.malformed_direct_emitter_fixture) =
  `Assoc
    [
      ("sourceName", `String "GENERATED-BAD");
      ("compactName", `String fixture.Model.circuit_name);
      ("returnType", `String "Bytes<32>");
      ( "encoderInputValidation",
        `Assoc [ ("readyForRawEncoder", `Bool true) ] );
      ("publicInputWireIds", string_list [ "wire-arg" ]);
      ("ledgerReadWireIds", string_list []);
      ("ledgerWriteWireIds", string_list []);
      ("witnessCallbackArgumentWireIds", string_list []);
      ("witnessCallbackReturnWireIds", string_list []);
      ("witnessStorageWires", `List []);
      ("returnWireIds", string_list [ "wire-ret" ]);
      ("wires", `List direct_emitter_base_wires);
      ("instructions", `List [ direct_emitter_return_instruction fixture ]);
    ]

let direct_emitter_encoder_input
    (fixture : Model.malformed_direct_emitter_fixture) =
  let with_circuit field value =
    direct_emitter_base_circuit fixture |> replace_json_field field value
  in
  let circuit =
    match fixture.Model.malformed_case with
    | Model.Malformed_duplicate_wire_id ->
        with_circuit "wires"
          (`List
            (direct_emitter_base_wires
            @ [ direct_emitter_wire "wire-arg" ~role:"working" ]))
    | Model.Malformed_duplicate_instruction_id ->
        with_circuit "instructions"
          (`List
            [
              direct_emitter_return_instruction fixture;
              direct_emitter_return_instruction fixture;
            ])
    | Model.Malformed_duplicate_output_wire ->
        with_circuit "instructions"
          (`List
            [
              direct_emitter_bytes_literal_instruction fixture "instr-a"
                "wire-ret";
              direct_emitter_bytes_literal_instruction fixture "instr-b"
                "wire-ret";
              direct_emitter_return_instruction fixture;
            ])
    | Model.Malformed_unresolved_instruction_wire ->
        with_circuit "instructions"
          (`List
            [
              direct_emitter_return_instruction fixture
                ~input_wire:"wire-missing";
            ])
    | Model.Malformed_unbound_input_wire ->
        let wires =
          direct_emitter_base_wires
          @ [
              direct_emitter_wire "wire-late" ~source_kind:"expression"
                ~role:"ledger-write";
            ]
        in
        with_circuit "wires" (`List wires)
        |> replace_json_field "instructions"
             (`List
               [
                 direct_emitter_return_instruction fixture
                   ~input_wire:"wire-late";
               ])
    | Model.Malformed_public_input_wire_unresolved ->
        with_circuit "publicInputWireIds"
          (string_list [ "wire-public-missing" ])
    | Model.Malformed_public_input_role_mismatch ->
        with_circuit "publicInputWireIds" (string_list [ "wire-ret" ])
    | Model.Malformed_ledger_read_wire_unresolved ->
        with_circuit "ledgerReadWireIds"
          (string_list [ "wire-ledger-read-missing" ])
    | Model.Malformed_ledger_write_wire_unresolved ->
        with_circuit "ledgerWriteWireIds"
          (string_list [ "wire-ledger-write-missing" ])
    | Model.Malformed_witness_callback_argument_wire_unresolved ->
        with_circuit "witnessCallbackArgumentWireIds"
          (string_list [ "wire-witness-arg-missing" ])
    | Model.Malformed_witness_callback_return_wire_unresolved ->
        with_circuit "witnessCallbackReturnWireIds"
          (string_list [ "wire-witness-return-missing" ])
    | Model.Malformed_witness_storage_wire_unresolved ->
        with_circuit "witnessStorageWires"
          (`List
            [ `Assoc [ ("wireId", `String "wire-witness-storage-missing") ] ])
    | Model.Malformed_return_wire_unresolved ->
        with_circuit "returnWireIds" (string_list [ "wire-return-missing" ])
    | Model.Malformed_unknown_source_kind ->
        with_circuit "wires"
          (`List
            (direct_emitter_base_wires
            @ [
                direct_emitter_wire "wire-unknown-source"
                  ~source_kind:"strange-source-kind" ~role:"working";
              ]))
    | Model.Malformed_unknown_role ->
        with_circuit "wires"
          (`List
            (direct_emitter_base_wires
            @ [
                direct_emitter_wire "wire-unknown-role" ~source_kind:"value"
                  ~role:"not-a-wire-role";
              ]))
    | Model.Malformed_unknown_opcode ->
        with_circuit "instructions"
          (`List
            [
              direct_emitter_instruction "instr-unknown"
                ~wire_opcode:"wire.expr.future-unknown" ~input_wire_ids:[]
                ~output_wire_ids:[] ~encoder_payload:(`Assoc [])
                ~source_instruction_ref:
                  (direct_emitter_source_ref fixture "instr-unknown");
              direct_emitter_return_instruction fixture;
            ])
    | Model.Malformed_encoder_payload_missing ->
        with_circuit "instructions"
          (`List
            [
              direct_emitter_instruction "instr-return"
                ~input_wire_ids:[ "wire-ret" ]
                ~source_instruction_ref:
                  (direct_emitter_source_ref fixture "instr-return");
            ])
    | Model.Malformed_payload_field_missing ->
        with_circuit "instructions"
          (`List
            [
              direct_emitter_return_instruction fixture
                ~encoder_payload:
                  (`Assoc [ ("returnExpressionInputWireId", `String "wire-ret") ]);
            ])
    | Model.Malformed_source_instruction_ref_missing ->
        with_circuit "instructions"
          (`List
            [
              direct_emitter_instruction "instr-return"
                ~input_wire_ids:[ "wire-ret" ]
                ~encoder_payload:(direct_emitter_return_payload "wire-ret");
            ])
    | Model.Malformed_private_return_wire ->
        let wires =
          direct_emitter_base_wires
          @ [ direct_emitter_wire "wire-secret" ~role:"witness" ]
        in
        with_circuit "wires" (`List wires)
        |> replace_json_field "returnWireIds" (string_list [ "wire-secret" ])
  in
  `Assoc
    [
      ("contract", `String fixture.Model.contract_name);
      ("circuits", `List [ circuit ]);
    ]

let assert_generated_malformed_direct_emitter_fixture fixture =
  let label = "malformed direct-emitter fixture " ^ fixture.Model.case_name in
  assert_malformed_direct_emitter_fixture_valid label fixture;
  let failure = fixture.Model.expected_failure in
  assert_expected_failure label "artifact-lifecycle" failure.diagnostic_code
    (Model.Expect_failure failure);
  if failure.private_data_must_be_redacted then
    failwith (label ^ " should not require private payload disclosure");
  let emitter =
    Cabol_midnight.Direct_zkir_emit.to_yojson_from_encoder_input
      ~source_encoder_input:fixture.source_encoder_input
      (direct_emitter_encoder_input fixture)
  in
  assert_string [ "format" ] "cabol-direct-zkir-official-emitter" emitter;
  assert_string [ "target" ] target_name emitter;
  assert_string [ "status" ] fixture.expected_status emitter;
  assert_string [ "artifactKind" ] "cabol-official-direct-emitter-model"
    emitter;
  assert_string [ "sourceEncoderInput" ] fixture.source_encoder_input emitter;
  assert_string [ "contract" ] fixture.contract_name emitter;
  assert_bool [ "officialZkir" ] fixture.expected_official_zkir emitter;
  assert_bool [ "rawZkirEmitted" ] fixture.expected_raw_zkir_emitted emitter;
  assert_bool [ "typedModelBuilt" ] true emitter;
  assert_int [ "typedCircuitCount" ] 1 emitter;
  assert_int [ "phaseScopeCandidateCircuitCount" ]
    fixture.expected_phase_scope_candidate_count emitter;
  assert_string_list [ "scopeBlockedCircuits" ]
    fixture.expected_scope_blocked_circuits emitter;
  assert_string [ "officialEmitterValidationStatus" ]
    fixture.expected_validation_status emitter;
  assert_string [ "officialEmitterValidation"; "format" ]
    "cabol-official-direct-emitter-validation" emitter;
  assert_string [ "officialEmitterValidation"; "status" ]
    fixture.expected_validation_status emitter;
  assert_bool [ "officialEmitterValidation"; "typedModelValid" ] false emitter;
  assert_bool [ "officialEmitterValidation"; "readyForOfficialTextEmission" ]
    false emitter;
  assert_string_list [ "officialEmitterValidation"; "issueReasons" ]
    fixture.expected_issue_reasons emitter

let assert_generated_malformed_direct_emitter_fixtures () =
  Model.malformed_direct_emitter_fixtures ()
  |> List.iter assert_generated_malformed_direct_emitter_fixture

let unsupported_direct_function_call_ir
    (fixture : Model.unsupported_direct_function_call_fixture) =
  let module M = Cabol_midnight.Midnight_ir in
  let loc =
    {
      Ast.filename = "generated/unsupported_direct_function_call.cabol";
      line_start = 17;
      line_end = 17;
      col_start = 9;
      col_end = 45;
    }
  in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    {
      M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc;
    }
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
    M.Assign
      { target = expr target; source = expr source; disclosure = false; loc }
  in
  {
    M.contract_name = fixture.contract_name;
    compact_name = "generated_unsupported_function_call";
    synthetic_values = [];
    declarations = [ source_value; digest ];
    conditions = [];
    circuits =
      [
        {
          M.source_name = fixture.circuit_source_name;
          compact_name = fixture.circuit_name;
          public_args = [ source_value ];
          return_type = fixture.expression_type;
          body =
            [
              assign "digest" fixture.compact_expression;
              M.Return
                { value = expr "digest"; value_type = fixture.expression_type; loc };
            ];
          loc;
        };
      ];
    diagnostics = [];
  }

let unsupported_direct_compact_expression_ir
    (fixture : Model.unsupported_direct_compact_expression_fixture) =
  let module M = Cabol_midnight.Midnight_ir in
  let loc =
    {
      Ast.filename = "generated/unsupported_direct_compact_expression.cabol";
      line_start = 17;
      line_end = 17;
      col_start = 9;
      col_end = 45;
    }
  in
  let value_type ?picture ?usage compact_type =
    { M.picture; usage; compact_type }
  in
  let decl storage source_name compact_name value_type =
    {
      M.source_name;
      compact_name;
      group_path = [];
      storage;
      value_type;
      map_of = None;
      occurs = None;
      value = None;
      loc;
    }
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
    M.Assign
      { target = expr target; source = expr source; disclosure = false; loc }
  in
  {
    M.contract_name = fixture.contract_name;
    compact_name = "generated_unsupported_compact_expression";
    synthetic_values = [];
    declarations = [ source_value; digest ];
    conditions = [];
    circuits =
      [
        {
          M.source_name = fixture.circuit_source_name;
          compact_name = fixture.circuit_name;
          public_args = [ source_value ];
          return_type = fixture.expression_type;
          body =
            [
              assign "digest" fixture.compact_expression;
              M.Return
                {
                  value = expr "digest";
                  value_type = fixture.expression_type;
                  loc;
                };
            ];
          loc;
        };
      ];
    diagnostics = [];
  }

let assert_generated_unsupported_direct_function_call_fixture () =
  let fixture = Model.unsupported_direct_function_call_fixture () in
  let label = "unsupported direct function-call fixture" in
  assert_unsupported_direct_function_call_fixture_valid label fixture;
  let failure = fixture.Model.expected_failure in
  assert_expected_failure label "emitter-unsupported" failure.diagnostic_code
    (Model.Expect_failure failure);
  if failure.private_data_must_be_redacted then
    failwith (label ^ " should not require private payload disclosure");
  let ir = unsupported_direct_function_call_ir fixture in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains_text label {|"eligibleCircuits": [ "hash_once" ]|} direct_plan;
  assert_contains_text label {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains_text label {|"emitterBlockedCircuits": [ "hash_once" ]|}
    direct_plan;
  assert_contains_text label {|"kind": "function-call"|} direct_plan;
  assert_contains_text label
    (Printf.sprintf {|"functionName": "%s"|} fixture.function_name)
    direct_plan;
  assert_contains_text label
    (Printf.sprintf {|"compact": "%s"|} fixture.compact_expression)
    direct_plan;
  assert_contains_text label
    (Printf.sprintf {|"resultType": "%s"|} fixture.expression_type)
    direct_plan;
  assert_contains_text label
    (Printf.sprintf {|"argumentExpressionIds": [ "%s" ]|}
       (List.hd fixture.argument_expression_ids))
    direct_plan;
  assert_contains_text label fixture.expected_blocker direct_plan;
  assert_contains_text label fixture.expected_diagnostic_code direct_plan;
  assert_contains_text label {|"failurePhases": [ "emitter-unsupported" ]|}
    direct_plan;
  assert_contains_text label {|"allExpressionsSupported": false|} direct_plan;
  assert_contains_text label {|"rawZkirEmitted": false|} direct_plan;
  assert_not_contains_text label "compact-expression-fallback" direct_plan;
  let encoder_input = Cabol_midnight.Direct_zkir_encoder_input.render ir in
  assert_contains_text label {|"status": "no-encoder-input-circuits"|}
    encoder_input;
  assert_contains_text label {|"blockedEncoderInputAvailable": true|}
    encoder_input;
  assert_contains_text label {|"wireOpcode": "wire.expr.function-call"|}
    encoder_input;
  assert_contains_text label
    (Printf.sprintf {|"functionName": "%s"|} fixture.function_name)
    encoder_input;
  assert_contains_text label
    (Printf.sprintf {|"argumentExpressionIds": [ "%s" ]|}
       (List.hd fixture.argument_expression_ids))
    encoder_input;
  assert_contains_text label
    (Printf.sprintf {|"argumentExpressionInputWireIds": [ "%s" ]|}
       (List.hd fixture.argument_input_wire_ids))
    encoder_input;
  assert_contains_text label
    (Printf.sprintf {|"outputExpressionWireId": "%s"|} fixture.output_wire_id)
    encoder_input;
  assert_contains_text label
    (Printf.sprintf {|"expressionType": "%s"|} fixture.expression_type)
    encoder_input;
  assert_contains_text label fixture.expected_blocker encoder_input;
  assert_contains_text label fixture.expected_diagnostic_code encoder_input;
  assert_contains_text label {|"failurePhase": "emitter-unsupported"|}
    encoder_input;
  assert_contains_text label {|"backendMode": "experimental-direct-handoff"|}
    encoder_input;
  assert_contains_text label {|"rawZkirEmitted": false|} encoder_input;
  assert_not_contains_text label "compact-expression-fallback" encoder_input

let assert_generated_unsupported_direct_compact_expression_fixture () =
  let fixture = Model.unsupported_direct_compact_expression_fixture () in
  let label = "unsupported direct compact-expression fixture" in
  assert_unsupported_direct_compact_expression_fixture_valid label fixture;
  let failure = fixture.Model.expected_failure in
  assert_expected_failure label "emitter-unsupported" failure.diagnostic_code
    (Model.Expect_failure failure);
  if failure.private_data_must_be_redacted then
    failwith (label ^ " should not require private payload disclosure");
  let ir = unsupported_direct_compact_expression_ir fixture in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_contains_text label
    {|"eligibleCircuits": [ "opaque_expression" ]|} direct_plan;
  assert_contains_text label {|"emitterReadyCircuits": []|} direct_plan;
  assert_contains_text label
    {|"emitterBlockedCircuits": [ "opaque_expression" ]|} direct_plan;
  assert_contains_text label {|"kind": "compact-expression"|} direct_plan;
  assert_contains_text label
    (Printf.sprintf {|"compact": "%s"|} fixture.compact_expression)
    direct_plan;
  assert_contains_text label fixture.expected_blocker direct_plan;
  assert_contains_text label fixture.expected_diagnostic_code direct_plan;
  assert_contains_text label {|"failurePhases": [ "emitter-unsupported" ]|}
    direct_plan;
  assert_contains_text label {|"allExpressionsSupported": false|} direct_plan;
  assert_contains_text label {|"rawZkirEmitted": false|} direct_plan;
  assert_not_contains_text label "compact-expression-fallback" direct_plan;
  let encoder_input = Cabol_midnight.Direct_zkir_encoder_input.render ir in
  assert_contains_text label {|"status": "no-encoder-input-circuits"|}
    encoder_input;
  assert_contains_text label {|"blockedEncoderInputAvailable": true|}
    encoder_input;
  assert_contains_text label fixture.expected_blocker encoder_input;
  assert_contains_text label fixture.expected_diagnostic_code encoder_input;
  assert_contains_text label {|"failurePhase": "emitter-unsupported"|}
    encoder_input;
  assert_contains_text label {|"backendMode": "experimental-direct-handoff"|}
    encoder_input;
  assert_contains_text label {|"rawZkirEmitted": false|} encoder_input;
  assert_not_contains_text label "compact-expression-fallback" encoder_input

let structured_blocked_map_lookup_ir label
    (fixture : Model.structured_blocked_map_lookup_fixture) =
  let ir =
    parse_ledger_map_lookup_program ()
    |> Cabol_midnight.Midnight_ir.lower_program
  in
  if ir.Cabol_midnight.Midnight_ir.diagnostics <> [] then
    failwith
      (Printf.sprintf "%s lowered with diagnostics: %s" label
         (ir.diagnostics
         |> List.map
              (fun (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) ->
                diagnostic.code)
         |> String.concat ", "));
  if not (String.equal ir.contract_name fixture.contract_name) then
    failwith
      (Printf.sprintf "%s expected contract %s, got %s" label
         fixture.contract_name ir.contract_name);
  ir

let assert_generated_structured_blocked_map_lookup_fixture () =
  let fixture = Model.structured_blocked_map_lookup_fixture () in
  let label = "structured blocked map-lookup fixture" in
  assert_structured_blocked_map_lookup_fixture_valid label fixture;
  let ir = structured_blocked_map_lookup_ir label fixture in
  let direct_plan = Cabol_midnight.Direct_zkir_plan.to_yojson ir in
  assert_string [ "status" ] fixture.expected_plan_status direct_plan;
  assert_bool [ "rawZkirEmitted" ] fixture.expected_raw_zkir_emitted direct_plan;
  assert_string_list [ "eligibleCircuits" ] [ fixture.circuit_name ]
    direct_plan;
  assert_string_list [ "emitterReadyCircuits" ] [ fixture.circuit_name ]
    direct_plan;
  assert_string_list [ "emitterBlockedCircuits" ] [] direct_plan;
  let direct_circuit =
    find_single_json_row label [ "circuits" ]
      (fun row ->
        json_string_path row [ "compactName" ] = Some fixture.circuit_name)
      direct_plan
  in
  assert_bool [ "eligible" ] true direct_circuit;
  assert_bool [ "emitterReadiness"; "allExpressionsSupported" ] true
    direct_circuit;
  assert_bool [ "emitterReadiness"; "allOperationsSupported" ] true
    direct_circuit;
  assert_string_list [ "emitterReadiness"; "unsupportedExpressions" ] []
    direct_circuit;
  assert_string_list [ "emitterReadiness"; "unsupportedOperations" ] []
    direct_circuit;
  let map_expression =
    find_single_json_row label [ "expressions" ]
      (fun row ->
        json_string_path row [ "node"; "kind" ] = Some "map-lookup"
        && json_string_path row [ "compact" ] = Some fixture.compact_expression)
      direct_circuit
  in
  assert_string [ "source" ] fixture.direct_source_expression map_expression;
  assert_string [ "compact" ] fixture.compact_expression map_expression;
  assert_string [ "type" ] fixture.value_type map_expression;
  assert_string [ "emitterSupport"; "emitterKind" ] "map-lookup"
    map_expression;
  assert_bool [ "emitterSupport"; "supported" ] true map_expression;
  assert_string_list [ "emitterSupport"; "unsupportedReasons" ] []
    map_expression;
  assert_string [ "node"; "kind" ] "map-lookup" map_expression;
  assert_string [ "node"; "resultType" ] fixture.value_type map_expression;
  assert_string [ "node"; "mapType" ] fixture.map_type map_expression;
  assert_string [ "node"; "keyType" ] fixture.key_type map_expression;
  assert_non_null [ "node"; "mapExpressionId" ] map_expression;
  assert_non_null [ "node"; "keyExpressionId" ] map_expression;
  assert_string [ "node"; "map"; "compact" ] fixture.map_name map_expression;
  assert_string [ "node"; "key"; "compact" ] fixture.key_compact_name
    map_expression;
  let encoder_input =
    Cabol_midnight.Direct_zkir_encoder_input.to_yojson ir
  in
  assert_string [ "status" ] fixture.expected_encoder_status encoder_input;
  assert_bool [ "officialZkir" ] fixture.expected_official_zkir encoder_input;
  assert_bool [ "rawZkirEmitted" ] fixture.expected_raw_zkir_emitted
    encoder_input;
  assert_bool [ "readyForRawEncoder" ] true encoder_input;
  assert_string_list [ "encoderInputCircuits" ] [ fixture.circuit_name ]
    encoder_input;
  let encoder_circuit =
    find_single_json_row label [ "circuits" ]
      (fun row ->
        json_string_path row [ "compactName" ] = Some fixture.circuit_name)
      encoder_input
  in
  assert_bool [ "readyForEncoder" ] true encoder_circuit;
  assert_bool [ "encoderInputValidation"; "readyForRawEncoder" ] true
    encoder_circuit;
  assert_bool [ "encoderInputValidation"; "payloadsComplete" ] true
    encoder_circuit;
  let map_instruction =
    find_single_json_row label [ "instructions" ]
      (fun row ->
        json_string_path row [ "wireOpcode" ] = Some "wire.expr.map-lookup")
      encoder_circuit
  in
  assert_string [ "expressionKind" ] "map-lookup" map_instruction;
  assert_string [ "encoderPayload"; "mapType" ] fixture.map_type
    map_instruction;
  assert_string [ "encoderPayload"; "keyType" ] fixture.key_type
    map_instruction;
  assert_string [ "encoderPayload"; "expressionType" ] fixture.value_type
    map_instruction;
  assert_non_null [ "encoderPayload"; "mapExpressionId" ] map_instruction;
  assert_non_null [ "encoderPayload"; "mapInputWireId" ] map_instruction;
  assert_non_null [ "encoderPayload"; "keyExpressionId" ] map_instruction;
  assert_non_null [ "encoderPayload"; "keyInputWireId" ] map_instruction;
  assert_non_null [ "encoderPayload"; "outputExpressionWireId" ]
    map_instruction;
  let official_text = Cabol_midnight.Direct_zkir_emit.official_text_json ir in
  assert_string [ "status" ] fixture.expected_official_text_status
    official_text;
  assert_bool [ "officialZkir" ] fixture.expected_official_zkir official_text;
  assert_bool [ "rawZkirEmitted" ] fixture.expected_raw_zkir_emitted
    official_text;
  assert_string_list [ "officialTextCandidateCircuits" ]
    [ fixture.circuit_name ] official_text;
  assert_string_list [ "officialIrSourceJsonCandidateCircuits" ] []
    official_text;
  let official_circuit =
    find_single_json_row label [ "circuits" ]
      (fun row ->
        json_string_path row [ "compactName" ] = Some fixture.circuit_name)
      official_text
  in
  assert_bool [ "officialTextCandidateReady" ] true official_circuit;
  assert_bool [ "officialZkir" ] fixture.expected_official_zkir
    official_circuit;
  assert_bool [ "rawZkirEmitted" ] fixture.expected_raw_zkir_emitted
    official_circuit;
  assert_bool [ "officialIrSourceJsonCandidateReady" ]
    fixture.expected_official_ir_source_ready official_circuit;
  assert_bool
    [ "officialTextCandidateValidation"; "readyForOfficialTextCandidate" ]
    true official_circuit;
  assert_bool [ "officialTextCandidateValidation"; "supportedOfficialTextOpcodes" ]
    true official_circuit;
  assert_string_list
    [ "officialTextCandidateValidation"; "unsupportedOfficialTextOpcodes" ]
    [] official_circuit;
  let evidence_row =
    find_single_json_row label
      [ "officialIrSourceJsonCandidateValidation"; "mapLookupEvidenceLowering" ]
      (fun row ->
        json_string_path row [ "loweringKind" ]
        = Some "map-lookup-evidence")
      official_circuit
  in
  assert_string [ "wireOpcode" ] "wire.expr.map-lookup" evidence_row;
  assert_string [ "loweringStatus" ] fixture.expected_lowering_status
    evidence_row;
  assert_bool [ "scalarMapInput" ] false evidence_row;
  assert_string [ "proofInputPolicy" ] "map-boundary-is-non-scalar-evidence"
    evidence_row;
  assert_string [ "mapType" ] fixture.map_type evidence_row;
  assert_string [ "declaredKeyType" ] fixture.key_type evidence_row;
  assert_string [ "declaredValueType" ] fixture.value_type evidence_row;
  assert_string [ "keyType" ] fixture.key_type evidence_row;
  assert_string [ "valueType" ] fixture.value_type evidence_row;
  assert_non_null [ "mapInputWireId" ] evidence_row;
  assert_non_null [ "keyInputWireId" ] evidence_row;
  assert_non_null [ "outputExpressionWireId" ] evidence_row;
  assert_bool [ "selectedValueProofInputBound" ] true evidence_row;
  assert_bool [ "mapSnapshotCommitmentProofInputBound" ] true evidence_row;
  assert_bool [ "selectedEntryCommitmentProofInputBound" ] true evidence_row;
  assert_bool [ "selectedEntryCommitmentAssertionBound" ] true evidence_row;
  assert_bool [ "duplicateKeyPolicyBound" ] true evidence_row;
  assert_bool [ "membershipProofInputBound" ] true evidence_row;
  assert_bool [ "membershipProofWitnessInputMaterialized" ] true evidence_row;
  assert_bool [ "membershipProofBound" ] false evidence_row;
  assert_string [ "membershipProofStatus" ]
    fixture.expected_membership_proof_status evidence_row;
  assert_string [ "membershipProofSemanticBindingStatus" ]
    fixture.expected_membership_proof_semantic_binding_status evidence_row;
  assert_bool [ "selectedValueMembershipBindingInputBound" ] true
    evidence_row;
  assert_bool [ "selectedValueMembershipBindingWitnessInputMaterialized" ] true
    evidence_row;
  assert_bool [ "selectedValueMembershipBindingBound" ] false evidence_row;
  assert_bool [ "selectedValueMembershipBindingHashAssertionBound" ] true
    evidence_row;
  assert_string [ "selectedValueMembershipBindingStatus" ]
    fixture.expected_selected_value_membership_binding_status evidence_row;
  assert_string [ "selectedValueMembershipBindingSemanticBindingStatus" ]
    fixture.expected_selected_value_membership_binding_semantic_binding_status
    evidence_row;
  fixture.expected_ir_source_blockers
  |> List.iter (fun blocker ->
         assert_string_list_contains [ "candidateBlockers" ] blocker
           evidence_row);
  let rendered_artifacts =
    [
      Yojson.Safe.to_string direct_plan;
      Yojson.Safe.to_string encoder_input;
      Yojson.Safe.to_string official_text;
    ]
    |> String.concat "\n"
  in
  fixture.forbidden_status_fragments
  |> List.iter (fun fragment ->
         assert_not_contains_text label fragment rendered_artifacts)

let assert_generated_map_abi_contract_fixtures () =
  let fixtures = Model.map_abi_contract_fixtures () in
  if List.length fixtures <> 12 then
    failwith "generated map ABI contract fixture matrix must have 12 cases";
  let pairs =
    fixtures
    |> List.map (fun fixture ->
           Model.map_abi_contract_field fixture.Model.map_abi_field ^ "/"
           ^ Model.map_abi_contract_shape_name fixture.map_abi_shape)
  in
  if List.length (List.sort_uniq String.compare pairs) <> 12 then
    failwith "generated map ABI contract fixture matrix lost a field/shape pair";
  fixtures
  |> List.iter (fun fixture ->
         assert_no_model_violations
           ("generated map ABI contract fixture "
           ^ fixture.Model.map_abi_fixture_id)
           (Model.validate_map_abi_contract_fixture fixture))

let assert_generated_map_proof_spoof_fixtures () =
  let fixtures = Model.map_proof_spoof_fixtures () in
  if List.length fixtures <> 4 then
    failwith "generated map proof spoof fixture matrix must have 4 cases";
  let cases =
    fixtures |> List.map (fun fixture -> fixture.Model.map_spoof_case_name)
  in
  if List.length (List.sort_uniq String.compare cases) <> 4 then
    failwith "generated map proof spoof fixture matrix lost a case";
  fixtures
  |> List.iter (fun fixture ->
         assert_no_model_violations
           ("generated map proof spoof fixture "
           ^ fixture.Model.map_spoof_fixture_id)
           (Model.validate_map_proof_spoof_fixture fixture))

let assert_generated_map_lookup_fail_closed_fixtures () =
  let fixtures = Model.map_lookup_fail_closed_fixtures () in
  if List.length fixtures <> 14 then
    failwith "generated map lookup fail-closed fixture matrix must have 14 cases";
  fixtures
  |> List.iter (fun fixture ->
         assert_no_model_violations
           ("generated map lookup fail-closed fixture "
           ^ fixture.Model.map_lookup_fixture_id)
           (Model.validate_map_lookup_fail_closed_fixture fixture))

let assert_generated_map_proof_output_fixtures () =
  let fixtures = Model.map_proof_output_fixtures () in
  if List.length fixtures <> 8 then
    failwith "generated map proof-output fixture matrix must have 8 cases";
  fixtures
  |> List.iter (fun fixture ->
         assert_no_model_violations
           ("generated map proof-output fixture "
           ^ fixture.Model.map_proof_output_fixture_id)
           (Model.validate_map_proof_output_fixture fixture))

let assert_generated_model_invalid_renderers () =
  [
    ("missing target fixture", Model.invalid_missing_target_program ());
    ("unknown target fixture", Model.invalid_unknown_target_program ());
    ("PLUTUS target fixture", Model.invalid_target_program ());
    ("old hash CALL fixture", Model.invalid_old_hash_call_program ());
    ("witness USING fixture", Model.invalid_witness_using_program ());
    ("reversed disclosure fixture", Model.invalid_reversed_disclosure_program ());
    ( "duplicate entry argument fixture",
      Model.invalid_duplicate_entry_argument_program () );
    ( "mixed ZK storage sugar fixture",
      Model.invalid_mixed_zk_storage_sugar_fixture_program () );
  ]
  |> List.iter (fun (label, program) ->
         assert_invalid_rendered_source label program);
  assert_generated_invalid_boundary_scenarios ();
  assert_generated_map_abi_contract_fixtures ();
  assert_generated_map_proof_spoof_fixtures ();
  assert_generated_map_lookup_fail_closed_fixtures ();
  assert_generated_map_proof_output_fixtures ();
  assert_generated_malformed_direct_emitter_fixtures ();
  assert_generated_unsupported_direct_function_call_fixture ();
  assert_generated_unsupported_direct_compact_expression_fixture ();
  assert_generated_structured_blocked_map_lookup_fixture ()

let assert_invalid_profile_family_case case =
  assert_no_model_violations
    ("generated invalid-profile family case " ^ case.Model.invalid_case_id)
    (Model.validate_invalid_profile_case case);
  assert_expected_failure
    ("generated invalid-profile family case " ^ case.invalid_case_id)
    (Model.failure_phase_name case.expected_failure.phase)
    case.expected_failure.diagnostic_code
    (Model.Expect_failure case.expected_failure);
  match case.payload with
  | Model.Invalid_program_payload program ->
      assert_invalid_rendered_source
        ("generated invalid-profile program " ^ program.program_id)
        program
  | Model.Invalid_scenario_payload scenario ->
      assert_scenario_valid
        ("generated invalid-profile scenario " ^ scenario.scenario_id)
        scenario
  | Model.Invalid_map_abi_contract_payload fixture ->
      assert_no_model_violations
        ("generated map ABI contract fixture " ^ fixture.map_abi_fixture_id)
        (Model.validate_map_abi_contract_fixture fixture)
  | Model.Invalid_map_proof_spoof_payload fixture ->
      assert_no_model_violations
        ("generated map proof spoof fixture " ^ fixture.map_spoof_fixture_id)
        (Model.validate_map_proof_spoof_fixture fixture)
  | Model.Invalid_map_lookup_fail_closed_payload fixture ->
      assert_no_model_violations
        ("generated map lookup fail-closed fixture "
        ^ fixture.map_lookup_fixture_id)
        (Model.validate_map_lookup_fail_closed_fixture fixture)
  | Model.Invalid_map_proof_output_payload fixture ->
      assert_no_model_violations
        ("generated map proof-output fixture "
        ^ fixture.map_proof_output_fixture_id)
        (Model.validate_map_proof_output_fixture fixture)
  | Model.Invalid_direct_emitter_payload fixture ->
      assert_generated_malformed_direct_emitter_fixture fixture

let assert_invalid_profile_family_coverage cases =
  let has_family family =
    List.exists (fun case -> case.Model.family = family) cases
  in
  let required =
    [
      Model.Invalid_family_target;
      Model.Invalid_family_old_midnight_syntax;
      Model.Invalid_family_byte_scalar_type;
      Model.Invalid_family_overwide_boundary;
      Model.Invalid_family_duplicate_entry_point;
      Model.Invalid_family_duplicate_entry_argument;
      Model.Invalid_family_duplicate_boundary;
      Model.Invalid_family_malformed_map_payload;
      Model.Invalid_family_map_abi_contract;
      Model.Invalid_family_map_proof_spoof;
      Model.Invalid_family_map_lookup_fail_closed;
      Model.Invalid_family_map_proof_output;
      Model.Invalid_family_malformed_direct_emitter;
    ]
  in
  required
  |> List.iter (fun family ->
         if not (has_family family) then
           failwith
             (Printf.sprintf
                "generated invalid-profile family did not cover %s"
                (Model.invalid_profile_family_name family)))

let assert_generated_model_invalid_families cfg =
  let cases =
    Model.generated_invalid_profile_cases ~seed:cfg.seed ~count:cfg.count
  in
  if cases = [] then failwith "generated invalid-profile family is empty";
  cases |> List.iter assert_invalid_profile_family_case;
  if cfg.count >= 13 then assert_invalid_profile_family_coverage cases;
  assert_generated_invalid_boundary_scenarios ();
  assert_duplicate_boundary_scenario ();
  assert_duplicate_map_key_scenario ();
  assert_generated_map_abi_contract_fixtures ();
  assert_generated_map_proof_spoof_fixtures ();
  assert_generated_map_lookup_fail_closed_fixtures ();
  assert_generated_map_proof_output_fixtures ()

let invalid_case ~family ?(seed = 0xCAB0) ?(iteration = 0) payload =
  Model.invalid_profile_case ~seed ~iteration ~family payload

let assert_invalid_shrink_result label result =
  assert_no_model_violations label
    (Model.validate_invalid_profile_shrink_result result)

let shrink_case label case =
  let result = Model.shrink_invalid_profile_case case in
  assert_invalid_shrink_result label result;
  result.Model.minimized_case

let bad_minimized_case ?target ?backend_mode ?expected_failure original payload
    =
  {
    original with
    Model.invalid_case_id = original.Model.invalid_case_id ^ ":bad-minimized";
    target = Option.value target ~default:original.Model.target;
    backend_mode =
      Option.value backend_mode ~default:original.Model.backend_mode;
    expected_failure =
      Option.value expected_failure ~default:original.Model.expected_failure;
    payload;
  }

let bad_shrink_result action original minimized =
  {
    Model.original_case = original;
    minimized_case = minimized;
    shrink_path = [ Model.invalid_profile_shrink_step original action ];
  }

let assert_bad_shrink_result label expected_code result =
  assert_model_violation label expected_code
    (Model.validate_invalid_profile_shrink_result result)

let program_failure label (program : Model.program) =
  match program.expected_outcome with
  | Model.Expect_failure failure -> failure
  | Model.Expect_success _ -> failwith (label ^ " expected failure program")

let program_with_failure_source_construct label source_construct
    (program : Model.program) =
  let failure =
    { (program_failure label program) with source_construct }
  in
  ({ program with Model.expected_outcome = Model.Expect_failure failure }, failure)

let program_with_expected_failure failure (program : Model.program) =
  { program with Model.expected_outcome = Model.Expect_failure failure }

let bytes_hex byte count = String.concat "" (List.init count (fun _ -> byte))

let inflate_single_bytes_scenario scenario byte count =
  match scenario.Model.inputs with
  | [ input ] -> (
      match input.value with
      | Model.Scenario_bytes_hex fields ->
          {
            scenario with
            inputs =
              [
                {
                  input with
                  value =
                    Model.Scenario_bytes_hex
                      { fields with bytes_hex = bytes_hex byte count };
                };
              ];
          }
      | Model.Scenario_integer _ | Model.Scenario_integer_text _
      | Model.Scenario_boolean _ | Model.Scenario_field_integer_text _
      | Model.Scenario_vector_elements _ | Model.Scenario_map_entries _ ->
          failwith "expected a byte-valued generated scenario")
  | _ -> failwith "expected one generated scenario input"

let scenario_single_bytes_len label scenario =
  match scenario.Model.inputs with
  | [ input ] -> (
      match input.value with
      | Model.Scenario_bytes_hex { bytes_hex; _ } -> String.length bytes_hex / 2
      | Model.Scenario_integer _ | Model.Scenario_integer_text _
      | Model.Scenario_boolean _ | Model.Scenario_field_integer_text _
      | Model.Scenario_vector_elements _ | Model.Scenario_map_entries _ ->
          failwith (label ^ " expected byte-valued scenario"))
  | _ -> failwith (label ^ " expected one scenario input")

let duplicate_boundary_with_extra_input () =
  let scenario = Model.duplicate_boundary_entry_scenario () in
  match scenario.inputs with
  | first :: second :: _ ->
      {
        scenario with
        inputs =
          [
            first;
            second;
            {
              second with
              input_id = second.input_id ^ ":extra";
              value =
                Model.Scenario_bytes_hex
                  {
                    value_id = "model:value:midnight:duplicate-entry:extra";
                    bytes_hex = bytes_hex "43" 64;
                    semantic_domain = Model.Domain_bytes;
                    private_payload = false;
                  };
            };
          ];
      }
  | _ -> failwith "duplicate boundary fixture expected at least two inputs"

let duplicate_map_with_extra_entry () =
  let scenario = Model.duplicate_map_key_scenario () in
  match scenario.inputs with
  | [ input ] -> (
      match input.value with
      | Model.Scenario_map_entries fields ->
          let extra =
            {
              Model.map_entry_id =
                "model:map-entry:midnight:duplicate-map:extra";
              key =
                Model.Scenario_bytes_hex
                  {
                    value_id = "model:value:midnight:duplicate-map:key:extra";
                    bytes_hex = bytes_hex "7a" 32;
                    semantic_domain = Model.Domain_byte_vector;
                    private_payload = false;
                  };
              value =
                Model.Scenario_integer
                  {
                    value_id =
                      "model:value:midnight:duplicate-map:value:extra";
                    value = 12;
                  };
            }
          in
          {
            scenario with
            inputs =
              [
                {
                  input with
                  value =
                    Model.Scenario_map_entries
                      { fields with entries = fields.entries @ [ extra ] };
                };
              ];
          }
      | Model.Scenario_integer _ | Model.Scenario_integer_text _
      | Model.Scenario_boolean _ | Model.Scenario_field_integer_text _
      | Model.Scenario_bytes_hex _ | Model.Scenario_vector_elements _ ->
          failwith "duplicate map fixture expected map entries")
  | _ -> failwith "duplicate map fixture expected one input"

let repair_duplicate_boundary_scenario scenario =
  match scenario.Model.inputs with
  | first :: _ -> { scenario with inputs = [ first ] }
  | [] -> failwith "duplicate boundary repair expected scenario inputs"

let repair_duplicate_map_scenario scenario =
  match scenario.Model.inputs with
  | [ input ] -> (
      match input.value with
      | Model.Scenario_map_entries fields -> (
          match fields.entries with
          | first :: _ ->
              {
                scenario with
                inputs =
                  [
                    {
                      input with
                      value =
                        Model.Scenario_map_entries
                          { fields with entries = [ first ] };
                    };
                  ];
              }
          | [] -> failwith "duplicate map repair expected map entries")
      | Model.Scenario_integer _ | Model.Scenario_integer_text _
      | Model.Scenario_boolean _ | Model.Scenario_field_integer_text _
      | Model.Scenario_bytes_hex _ | Model.Scenario_vector_elements _ ->
          failwith "duplicate map repair expected map entries")
  | _ -> failwith "duplicate map repair expected one input"

let scenario_input_count scenario = List.length scenario.Model.inputs

let scenario_map_entry_count label scenario =
  match scenario.Model.inputs with
  | [ input ] -> (
      match input.value with
      | Model.Scenario_map_entries { entries; _ } -> List.length entries
      | Model.Scenario_integer _ | Model.Scenario_integer_text _
      | Model.Scenario_boolean _ | Model.Scenario_field_integer_text _
      | Model.Scenario_bytes_hex _ | Model.Scenario_vector_elements _ ->
          failwith (label ^ " expected map entries"))
  | _ -> failwith (label ^ " expected one input")

let assert_invalid_shrinker_locks_manual_cases () =
  let plutus =
    shrink_case "PLUTUS target shrink"
      (invalid_case ~family:Model.Invalid_family_target
         (Model.Invalid_program_payload (Model.invalid_target_program ())))
  in
  (match plutus.payload with
  | Model.Invalid_program_payload program ->
      assert_target "PLUTUS target shrink" "PLUTUS-UPLC-V3" program;
      assert_invalid_rendered_source "PLUTUS target shrink" program
  | _ -> failwith "PLUTUS target shrink expected program payload");
  let old_hash =
    shrink_case "old hash CALL shrink"
      (invalid_case ~family:Model.Invalid_family_old_midnight_syntax
         (Model.Invalid_program_payload
            (Model.invalid_old_hash_call_program ())))
  in
  (match old_hash.payload with
  | Model.Invalid_program_payload program ->
      let rendered = render_invalid_or_fail "old hash CALL shrink" program in
      assert_contains_text "old hash CALL shrink" "CALL \"PERSISTENT-HASH\""
        rendered.source;
      assert_not_contains_text "old hash CALL shrink"
        "FUNCTION PERSISTENT-HASH" rendered.source;
      assert_invalid_rendered_source "old hash CALL shrink" program
  | _ -> failwith "old hash CALL shrink expected program payload");
  let disclosure =
    shrink_case "reversed disclosure shrink"
      (invalid_case ~family:Model.Invalid_family_old_midnight_syntax
         (Model.Invalid_program_payload
            (Model.invalid_reversed_disclosure_program ())))
  in
  (match disclosure.payload with
  | Model.Invalid_program_payload program ->
      let rendered =
        render_invalid_or_fail "reversed disclosure shrink" program
      in
      assert_contains_text "reversed disclosure shrink"
        "DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE." rendered.source;
      assert_not_contains_text "reversed disclosure shrink"
        "DISCLOSE PASSING-MESSAGE TO CURRENT-MESSAGE." rendered.source;
      assert_invalid_rendered_source "reversed disclosure shrink" program
  | _ -> failwith "reversed disclosure shrink expected program payload");
  let mixed =
    shrink_case "byte scalar shrink"
      (invalid_case ~family:Model.Invalid_family_byte_scalar_type
         (Model.Invalid_program_payload
            (Model.invalid_mixed_zk_storage_sugar_fixture_program ())))
  in
  (match mixed.payload with
  | Model.Invalid_program_payload program ->
      let rendered = render_invalid_or_fail "byte scalar shrink" program in
      assert_contains_text "byte scalar shrink"
        "OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT" rendered.source;
      assert_contains_text "byte scalar shrink"
        "ZK-FIELD-ELEMENT USAGE IS OCTET-VECTOR" rendered.source;
      assert_invalid_rendered_source "byte scalar shrink" program
  | _ -> failwith "byte scalar shrink expected program payload");
  let overwide =
    let scenario =
      inflate_single_bytes_scenario (Model.overwide_boundary_scenario ())
        "41" 100
    in
    shrink_case "overwide public shrink"
      (invalid_case ~family:Model.Invalid_family_overwide_boundary
         (Model.Invalid_scenario_payload scenario))
  in
  (match overwide.payload with
  | Model.Invalid_scenario_payload scenario ->
      if scenario_single_bytes_len "overwide public shrink" scenario <> 65
      then failwith "overwide public shrink did not keep shortest overwide";
      assert_scenario_valid "overwide public shrink" scenario
  | _ -> failwith "overwide public shrink expected scenario payload");
  let witness =
    let scenario =
      inflate_single_bytes_scenario
        (Model.overwide_witness_return_scenario ()) "73" 80
    in
    shrink_case "overwide witness shrink"
      (invalid_case ~family:Model.Invalid_family_overwide_boundary
         (Model.Invalid_scenario_payload scenario))
  in
  (match witness.payload with
  | Model.Invalid_scenario_payload scenario ->
      if scenario_single_bytes_len "overwide witness shrink" scenario <> 33
      then failwith "overwide witness shrink did not keep shortest overwide";
      assert_scenario_valid "overwide witness shrink" scenario
  | _ -> failwith "overwide witness shrink expected scenario payload");
  let duplicate_boundary =
    let scenario = duplicate_boundary_with_extra_input () in
    shrink_case "duplicate boundary shrink"
      (invalid_case ~family:Model.Invalid_family_duplicate_boundary
         (Model.Invalid_scenario_payload scenario))
  in
  (match duplicate_boundary.payload with
  | Model.Invalid_scenario_payload scenario ->
      if scenario_input_count scenario <> 2 then
        failwith "duplicate boundary shrink removed the duplicate pair";
      assert_scenario_valid "duplicate boundary shrink" scenario
  | _ -> failwith "duplicate boundary shrink expected scenario payload");
  let duplicate_map =
    let scenario = duplicate_map_with_extra_entry () in
    shrink_case "duplicate map shrink"
      (invalid_case ~family:Model.Invalid_family_malformed_map_payload
         (Model.Invalid_scenario_payload scenario))
  in
  (match duplicate_map.payload with
  | Model.Invalid_scenario_payload scenario ->
      if scenario_map_entry_count "duplicate map shrink" scenario <> 2 then
        failwith "duplicate map shrink removed the duplicate key pair";
      assert_scenario_valid "duplicate map shrink" scenario
  | _ -> failwith "duplicate map shrink expected scenario payload");
  let map_abi_fixture =
    Model.map_abi_contract_fixture Model.Map_abi_selected_value_membership_binding
      Model.Map_abi_contract_malformed_non_object
  in
  let map_abi =
    shrink_case "map ABI contract shrink"
      (invalid_case ~family:Model.Invalid_family_map_abi_contract
         (Model.Invalid_map_abi_contract_payload map_abi_fixture))
  in
  (match map_abi.payload with
  | Model.Invalid_map_abi_contract_payload fixture ->
      if
        fixture.map_abi_field
        <> Model.Map_abi_selected_value_membership_binding
        || fixture.map_abi_shape <> Model.Map_abi_contract_malformed_non_object
      then failwith "map ABI contract shrink changed the field or shape";
      assert_no_model_violations "map ABI contract shrink"
        (Model.validate_map_abi_contract_fixture fixture)
  | _ -> failwith "map ABI contract shrink expected map ABI payload");
  let bad_plutus =
    let original =
      invalid_case ~family:Model.Invalid_family_target
        (Model.Invalid_program_payload (Model.invalid_target_program ()))
    in
    let repaired = Model.cardano_scalar_program () in
    let minimized =
      bad_minimized_case original
        ~target:repaired.Model.target
        (Model.Invalid_program_payload repaired)
    in
    bad_shrink_result "bad-accepted-target" original minimized
  in
  assert_bad_shrink_result "bad PLUTUS target shrink"
    "CABOL-MODEL-SHRINK-TARGET" bad_plutus;
  let bad_hash_call =
    let original =
      invalid_case ~family:Model.Invalid_family_old_midnight_syntax
        (Model.Invalid_program_payload (Model.invalid_old_hash_call_program ()))
    in
    let repaired, repaired_failure =
      program_with_failure_source_construct "bad old hash CALL shrink"
        "FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)"
        (Model.invalid_old_hash_call_program ())
    in
    bad_shrink_result "bad-hash-call-rewrite" original
      (bad_minimized_case original ~expected_failure:repaired_failure
         (Model.Invalid_program_payload repaired))
  in
  assert_bad_shrink_result "bad old hash CALL shrink"
    "CABOL-MODEL-SHRINK-SOURCE-CONSTRUCT" bad_hash_call;
  let bad_disclosure =
    let original =
      invalid_case ~family:Model.Invalid_family_old_midnight_syntax
        (Model.Invalid_program_payload
           (Model.invalid_reversed_disclosure_program ()))
    in
    let repaired, repaired_failure =
      program_with_failure_source_construct "bad reversed disclosure shrink"
        "DISCLOSE PASSING-MESSAGE TO CURRENT-MESSAGE"
        (Model.invalid_reversed_disclosure_program ())
    in
    bad_shrink_result "bad-disclosure-rewrite" original
      (bad_minimized_case original ~expected_failure:repaired_failure
         (Model.Invalid_program_payload repaired))
  in
  assert_bad_shrink_result "bad reversed disclosure shrink"
    "CABOL-MODEL-SHRINK-SOURCE-CONSTRUCT" bad_disclosure;
  let bad_octet_as_field =
    let original =
      invalid_case ~family:Model.Invalid_family_byte_scalar_type
        (Model.Invalid_program_payload
           (Model.invalid_mixed_zk_storage_sugar_fixture_program ()))
    in
    let reinterpreted =
      Model.invalid_octet_vector_reinterpreted_as_field_program ()
      |> program_with_expected_failure original.Model.expected_failure
    in
    bad_shrink_result "bad-byte-scalar-reinterpretation" original
      (bad_minimized_case original
         (Model.Invalid_program_payload reinterpreted))
  in
  assert_bad_shrink_result "bad OCTET-VECTOR-to-field shrink"
    "CABOL-MODEL-SHRINK-REPAIRED-BYTE-SCALAR" bad_octet_as_field;
  let bad_field_as_octet =
    let original =
      invalid_case ~family:Model.Invalid_family_byte_scalar_type
        (Model.Invalid_program_payload
           (Model.invalid_mixed_zk_storage_sugar_fixture_program ()))
    in
    let reinterpreted =
      Model.invalid_zk_field_reinterpreted_as_byte_vector_program ()
      |> program_with_expected_failure original.Model.expected_failure
    in
    bad_shrink_result "bad-field-byte-reinterpretation" original
      (bad_minimized_case original
         (Model.Invalid_program_payload reinterpreted))
  in
  assert_bad_shrink_result "bad ZK-FIELD-ELEMENT-to-bytes shrink"
    "CABOL-MODEL-SHRINK-REPAIRED-BYTE-SCALAR" bad_field_as_octet;
  let bad_overwide =
    let original =
      invalid_case ~family:Model.Invalid_family_overwide_boundary
        (Model.Invalid_scenario_payload (Model.overwide_boundary_scenario ()))
    in
    let repaired =
      inflate_single_bytes_scenario (Model.overwide_boundary_scenario ())
        "41" 64
    in
    bad_shrink_result "bad-overwide-truncation" original
      (bad_minimized_case original (Model.Invalid_scenario_payload repaired))
  in
  assert_bad_shrink_result "bad overwide shrink"
    "CABOL-MODEL-SHRINK-REPAIRED-OVERWIDE" bad_overwide;
  let bad_duplicate_boundary =
    let source = duplicate_boundary_with_extra_input () in
    let original =
      invalid_case ~family:Model.Invalid_family_duplicate_boundary
        (Model.Invalid_scenario_payload source)
    in
    let repaired = repair_duplicate_boundary_scenario source in
    bad_shrink_result "bad-duplicate-boundary-removal" original
      (bad_minimized_case original (Model.Invalid_scenario_payload repaired))
  in
  assert_bad_shrink_result "bad duplicate boundary shrink"
    "CABOL-MODEL-SHRINK-REPAIRED-DUPLICATE-BOUNDARY"
    bad_duplicate_boundary;
  let bad_duplicate_map =
    let source = duplicate_map_with_extra_entry () in
    let original =
      invalid_case ~family:Model.Invalid_family_malformed_map_payload
        (Model.Invalid_scenario_payload source)
    in
    let repaired = repair_duplicate_map_scenario source in
    bad_shrink_result "bad-duplicate-map-removal" original
      (bad_minimized_case original (Model.Invalid_scenario_payload repaired))
  in
  assert_bad_shrink_result "bad duplicate map shrink"
    "CABOL-MODEL-SHRINK-REPAIRED-DUPLICATE-MAP-KEY"
    bad_duplicate_map;
  let bad_map_abi =
    let original_fixture =
      Model.map_abi_contract_fixture Model.Map_abi_membership_proof
        Model.Map_abi_contract_missing
    in
    let repaired_fixture =
      Model.map_abi_contract_fixture Model.Map_abi_membership_proof
        Model.Map_abi_contract_malformed_non_object
    in
    let original =
      invalid_case ~family:Model.Invalid_family_map_abi_contract
        (Model.Invalid_map_abi_contract_payload original_fixture)
    in
    bad_shrink_result "bad-map-abi-shape-rewrite" original
      (bad_minimized_case original
         (Model.Invalid_map_abi_contract_payload repaired_fixture))
  in
  assert_bad_shrink_result "bad map ABI contract shrink"
    "CABOL-MODEL-SHRINK-REPAIRED-MAP-ABI-CONTRACT"
    bad_map_abi

let assert_generated_model_invalid_shrinkers cfg =
  let cases =
    Model.generated_invalid_profile_cases ~seed:cfg.seed ~count:cfg.count
  in
  if cases = [] then failwith "generated invalid-profile shrink family is empty";
  cases
  |> List.iteri (fun index case ->
         let minimized =
           shrink_case
             (Printf.sprintf "generated invalid shrink iteration %d" index)
             case
         in
         assert_invalid_profile_family_case minimized);
  assert_invalid_shrinker_locks_manual_cases ()

type invalid_replay_payload_record = {
  replay_payload_kind : string;
  replay_kind : string;
  replay_payload_json : Yojson.Safe.t;
  replay_model_ids : string list;
  replay_declarations : Model.declaration list;
  replay_boundary_payloads : Yojson.Safe.t list;
  replay_source_spans : Yojson.Safe.t list;
  replay_machine_diagnostics : Yojson.Safe.t list;
  replay_artifact_digests : (string * Yojson.Safe.t) list;
}

let option_string_json = function
  | Some value -> `String value
  | None -> `Null

let sha256_status_json ~name content =
  `Assoc
    [
      ("name", `String name);
      ("byteLength", `Int (String.length content));
      ("nonEmpty", `Bool (String.length content > 0));
      ("contentDigest", `String (Cabol_midnight.Backend.sha256_hex content));
      ("digestAlgorithm", `String "sha256");
    ]

let json_sha256_status_json ~name json =
  sha256_status_json ~name (Yojson.Safe.to_string json)

let sanitize_filename text =
  String.map
    (function
      | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '-' | '_' as ch -> ch
      | _ -> '-')
    text

let expected_failure_json (failure : Model.expected_failure) =
  `Assoc
    [
      ("failureId", `String failure.failure_id);
      ("phase", `String (Model.failure_phase_name failure.phase));
      ("code", `String failure.diagnostic_code);
      ("sourceConstruct", `String failure.source_construct);
      ( "privateDataMustBeRedacted",
        `Bool failure.private_data_must_be_redacted );
    ]

let declaration_replay_json (declaration : Model.declaration) =
  `Assoc
    [
      ("modelId", `String declaration.declaration_id);
      ("sourceName", `String declaration.source_name);
      ("compactName", `String declaration.compact_name);
      ("sourceSpelling", `String declaration.spelling.source_text);
      ("canonicalPic", option_string_json declaration.canonical_pic);
      ( "canonicalUsage",
        `String (Model.canonical_usage_name declaration.canonical_usage) );
      ( "semanticDomain",
        `String (Model.semantic_domain_name declaration.semantic_domain) );
      ( "privacyRole",
        `String
          (match declaration.privacy_role with
          | Model.Source_only -> "source-only"
          | Model.Public_entry_input -> "public-entry-input"
          | Model.Public_ledger_snapshot -> "public-ledger-snapshot"
          | Model.Public_ledger_output -> "public-ledger-output"
          | Model.Private_witness_input -> "private-witness-input"
          | Model.Local_scratch -> "local-scratch"
          | Model.Invalid_profile_fixture -> "invalid-profile-fixture") );
      ( "boundaryPhase",
        `String (Model.failure_phase_name declaration.boundary_phase) );
    ]

let rec scenario_value_replay_json = function
  | Model.Scenario_integer { value_id; value } ->
      let fingerprint = "integer:" ^ string_of_int value in
      `Assoc
        [
          ("valueId", `String value_id);
          ("kind", `String "integer");
          ("value", `Int value);
          ("privatePayload", `Bool false);
          ("payloadShape", `String "integer");
          ( "payloadDigest",
            `String (Cabol_midnight.Backend.sha256_hex fingerprint) );
          ("payloadDigestAlgorithm", `String "sha256");
        ]
  | Model.Scenario_integer_text { value_id; integer_text } ->
      let integer_text = String.trim integer_text in
      let fingerprint = "integer:" ^ integer_text in
      `Assoc
        [
          ("valueId", `String value_id);
          ("kind", `String "integer");
          ("valueText", `String integer_text);
          ("privatePayload", `Bool false);
          ("payloadShape", `String "decimalIntegerString");
          ( "payloadDigest",
            `String (Cabol_midnight.Backend.sha256_hex fingerprint) );
          ("payloadDigestAlgorithm", `String "sha256");
        ]
  | Model.Scenario_boolean { value_id; value } ->
      let fingerprint = "boolean:" ^ string_of_bool value in
      `Assoc
        [
          ("valueId", `String value_id);
          ("kind", `String "boolean");
          ("value", `Bool value);
          ("privatePayload", `Bool false);
          ("payloadShape", `String "boolean");
          ( "payloadDigest",
            `String (Cabol_midnight.Backend.sha256_hex fingerprint) );
          ("payloadDigestAlgorithm", `String "sha256");
        ]
  | Model.Scenario_field_integer_text { value_id; integer_text } ->
      let integer_text = String.trim integer_text in
      let fingerprint = "field:" ^ integer_text in
      `Assoc
        [
          ("valueId", `String value_id);
          ("kind", `String "fieldInteger");
          ("valueText", `String integer_text);
          ("privatePayload", `Bool false);
          ("payloadShape", `String "decimalIntegerString");
          ( "payloadDigest",
            `String (Cabol_midnight.Backend.sha256_hex fingerprint) );
          ("payloadDigestAlgorithm", `String "sha256");
        ]
  | Model.Scenario_bytes_hex
      { value_id; bytes_hex; semantic_domain; private_payload } ->
      let byte_length =
        Option.value (Model.byte_length_of_hex bytes_hex) ~default:0
      in
      let raw_bytes =
        if String.length bytes_hex mod 2 = 0 then bytes_of_hex bytes_hex
        else bytes_hex
      in
      `Assoc
        [
          ("valueId", `String value_id);
          ("kind", `String "bytesHex");
          ( "semanticDomain",
            `String (Model.semantic_domain_name semantic_domain) );
          ("privatePayload", `Bool private_payload);
          ("payloadShape", `String "bytesHex");
          ("byteLength", `Int byte_length);
          ( "bytesHex",
            if private_payload then `Null else `String bytes_hex );
          ("bytesHexRedacted", `Bool private_payload);
          ( "payloadDigest",
            `String (Cabol_midnight.Backend.sha256_hex raw_bytes) );
          ("payloadDigestAlgorithm", `String "sha256");
        ]
  | Model.Scenario_vector_elements
      { value_id; elements; element_semantic_domain; private_payload } ->
      let elements_json = List.map scenario_value_replay_json elements in
      let canonical = Yojson.Safe.to_string (`List elements_json) in
      `Assoc
        [
          ("valueId", `String value_id);
          ("kind", `String "vectorElements");
          ( "elementSemanticDomain",
            `String (Model.semantic_domain_name element_semantic_domain) );
          ("privatePayload", `Bool private_payload);
          ("payloadShape", `String "vectorElements");
          ("vectorElementCount", `Int (List.length elements));
          ("elements", `List elements_json);
          ( "payloadDigest",
            `String (Cabol_midnight.Backend.sha256_hex canonical) );
          ("payloadDigestAlgorithm", `String "sha256");
        ]
  | Model.Scenario_map_entries { value_id; entries; private_payload } ->
      let entries_json =
        entries
        |> List.map (fun entry ->
               `Assoc
                 [
                   ("mapEntryId", `String entry.Model.map_entry_id);
                   ("key", scenario_value_replay_json entry.key);
                   ("value", scenario_value_replay_json entry.value);
                 ])
      in
      let canonical = Yojson.Safe.to_string (`List entries_json) in
      `Assoc
        [
          ("valueId", `String value_id);
          ("kind", `String "mapEntries");
          ("privatePayload", `Bool private_payload);
          ("payloadShape", `String "mapEntries");
          ("mapEntryCount", `Int (List.length entries));
          ("entries", `List entries_json);
          ( "payloadDigest",
            `String (Cabol_midnight.Backend.sha256_hex canonical) );
          ("payloadDigestAlgorithm", `String "sha256");
        ]

let replay_abi_json label = function
  | "privacy-bulletin-board" -> midnight_abi_json (parse_privacy_bulletin_board ())
  | "vector-length" ->
      midnight_abi_json
        (parse_rendered_source "vector-length ABI fixture"
           (render_positive_or_fail "vector-length ABI fixture"
              (Model.midnight_vector_length_program ())))
  | "ledger-map-lookup" -> midnight_abi_json (parse_ledger_map_lookup_program ())
  | "ledger-map-proof-output" ->
      midnight_abi_json (parse_map_proof_output_duplicate_program ())
  | fixture
    when String.starts_with ~prefix:"generated-map-write-proof-output:" fixture -> (
      let prefix = "generated-map-write-proof-output:" in
      let case_id =
        String.sub fixture (String.length prefix)
          (String.length fixture - String.length prefix)
      in
      match
        generated_map_write_cases
        |> List.find_opt (fun map_case ->
               String.equal map_case.Model.case_id case_id)
      with
      | Some map_case ->
          midnight_abi_json (parse_map_ledger_write_program map_case)
      | None -> failwith (label ^ " unknown generated ABI fixture " ^ fixture))
  | fixture
    when String.starts_with ~prefix:"generated-map-boundary-replay:" fixture -> (
      let prefix = "generated-map-boundary-replay:" in
      let replay_case_id =
        String.sub fixture (String.length prefix)
          (String.length fixture - String.length prefix)
      in
      match
        generated_map_replay_cases
        |> List.find_opt (fun replay_case ->
               String.equal replay_case.Model.replay_case_id replay_case_id)
      with
      | Some replay_case ->
          midnight_abi_json (parse_map_replay_lookup_program replay_case)
      | None -> failwith (label ^ " unknown generated ABI fixture " ^ fixture))
  | fixture -> failwith (label ^ " unsupported ABI fixture " ^ fixture)

let ledger_map_lookup_ir label =
  let ir =
    parse_ledger_map_lookup_program ()
    |> Cabol_midnight.Midnight_ir.lower_program
  in
  if ir.diagnostics <> [] then
    failwith
      (Printf.sprintf "%s ledger map lookup lowered with diagnostics: %s" label
         (ir.diagnostics
         |> List.map
              (fun (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) ->
                diagnostic.code)
         |> String.concat ", "));
  ir

let ledger_map_lookup_official_text label =
  ledger_map_lookup_ir label
  |> Cabol_midnight.Direct_zkir_emit.render_official_text

let ledger_map_lookup_artifact_digests label =
  let ir = ledger_map_lookup_ir label in
  let midnight_abi =
    Cabol_midnight.Backend.midnight_abi_json
      ~backend_mode:Cabol_midnight.Backend.Official_direct_zkir ir
  in
  let official_text =
    Cabol_midnight.Direct_zkir_emit.render_official_text ir
  in
  [
    ( "midnightAbi",
      json_sha256_status_json ~name:"ledger-map-lookup.midnight-abi.json"
        midnight_abi );
    ( "officialDirectMapLookupEvidence",
      sha256_status_json
        ~name:"ledger-map-lookup.official-direct-map-evidence.json"
        official_text );
  ]

let scenario_replay_adapter scenario =
  let boundary = scenario.Model.boundary in
  ( Model.scenario_boundary_abi_fixture_name boundary,
    Model.scenario_boundary_kind_name boundary,
    Model.scenario_boundary_entry_name boundary,
    Model.scenario_boundary_callback_name boundary )

let json_string_field_or fallback field json =
  Option.value (json_string_path json [ field ]) ~default:fallback

let abi_row_compact_name ~adapter_kind fallback row =
  match adapter_kind with
  | "witness-return" ->
      json_string_field_or fallback "callbackCompactName" row
  | _ -> json_string_field_or fallback "compactName" row

let abi_row_source_name ~adapter_kind fallback row =
  match adapter_kind with
  | "witness-return" ->
      json_string_field_or fallback "callbackSourceName" row
  | _ -> json_string_field_or fallback "sourceName" row

let abi_row_boundary_kind ~adapter_kind row =
  match adapter_kind with
  | "witness-return" -> json_string_path row [ "returnBoundaryKind" ]
  | _ -> json_string_path row [ "boundaryKind" ]

let abi_row_compact_type ~adapter_kind row =
  match adapter_kind with
  | "witness-return" -> json_string_path row [ "returnType" ]
  | _ -> json_string_path row [ "compactType" ]

let abi_row_exact_byte_length ~adapter_kind row =
  match adapter_kind with
  | "witness-return" -> json_int_path row [ "returnExactByteLength" ]
  | _ -> json_int_path row [ "exactByteLength" ]

let abi_row_byte_length_policy ~adapter_kind row =
  match adapter_kind with
  | "witness-return" -> json_string_path row [ "returnByteLengthPolicy" ]
  | _ -> json_string_path row [ "byteLengthPolicy" ]

let semantic_domain_name_of_abi_row ~adapter_kind ~fallback row =
  match abi_row_boundary_kind ~adapter_kind row with
  | Some "bytes" -> (
      match abi_row_byte_length_policy ~adapter_kind row with
      | Some "exact" -> "byte-vector"
      | Some "max" | None -> fallback
      | Some _ -> fallback)
  | Some "field" -> "field"
  | Some "uint" -> "integer"
  | Some "boolean" -> "boolean"
  | Some "map" -> "map"
  | Some _ | None -> fallback

let usage_name_of_abi_row ~adapter_kind ~fallback row =
  match adapter_kind with
  | "witness-return" -> (
      match json_string_path row [ "returnByteLengthPolicy" ] with
      | Some "exact" -> "OCTET-VECTOR"
      | _ -> fallback)
  | _ -> (
      match json_string_path row [ "usage" ] with
      | Some usage -> usage
      | None -> fallback)

let model_value_fill_byte = function
  | Model.Scenario_bytes_hex { bytes_hex; _ } when String.length bytes_hex >= 2 ->
      String.sub bytes_hex 0 2
  | _ -> "00"

let repeated_hex byte count =
  String.concat "" (List.init count (fun _ -> byte))

let abi_derived_bytes_value_json ~label ~adapter_kind ~expected_code input row =
  let fallback =
    Model.semantic_domain_name (Model.scenario_value_domain input.Model.value)
  in
  let semantic_domain = semantic_domain_name_of_abi_row ~adapter_kind ~fallback row in
  let exact =
    match abi_row_exact_byte_length ~adapter_kind row with
    | Some n -> n
    | None -> failwith (label ^ " ABI bytes row missing exact byte length")
  in
  let byte_length =
    match (expected_code, input.value) with
    | ( "MIDNIGHT-SIZE-001",
        Model.Scenario_bytes_hex { bytes_hex; _ } ) -> (
        match Model.byte_length_of_hex bytes_hex with
        | Some length -> length
        | None -> exact + 1)
    | "MIDNIGHT-SIZE-001", _ -> exact + 1
    | _ -> exact
  in
  let private_payload = String.equal adapter_kind "witness-return" in
  let bytes_hex = repeated_hex (model_value_fill_byte input.value) byte_length in
  scenario_value_replay_json
    (Model.Scenario_bytes_hex
       {
         value_id = Model.scenario_value_id input.value;
         bytes_hex;
         semantic_domain =
           (match semantic_domain with
           | "field" -> Model.Domain_field
           | "byte-vector" -> Model.Domain_byte_vector
           | _ -> Model.Domain_bytes);
         private_payload;
       })

let abi_derived_field_value_json ~label value =
  match value with
  | Model.Scenario_bytes_hex
      { value_id; bytes_hex; private_payload; semantic_domain = _ } ->
      let bytes_hex = if String.trim bytes_hex = "" then "01" else bytes_hex in
      let byte_length =
        Option.value (Model.byte_length_of_hex bytes_hex) ~default:0
      in
      let raw_bytes =
        if String.length bytes_hex mod 2 = 0 then bytes_of_hex bytes_hex
        else bytes_hex
      in
      `Assoc
        [
          ("valueId", `String value_id);
          ("kind", `String "bytesHex");
          ("semanticDomain", `String "field");
          ("privatePayload", `Bool private_payload);
          ("payloadShape", `String "field");
          ("byteLength", `Int byte_length);
          ( "bytesHex",
            if private_payload then `Null else `String bytes_hex );
          ("bytesHexRedacted", `Bool private_payload);
          ( "payloadDigest",
            `String (Cabol_midnight.Backend.sha256_hex raw_bytes) );
          ("payloadDigestAlgorithm", `String "sha256");
        ]
  | _ ->
      failwith
        (label ^ " ABI field map component expected a bytes-backed value")

let abi_derived_map_entry_value_json ~label ~expected_code boundary value =
  match json_string_path boundary [ "boundaryKind" ], value with
  | Some "bytes", Model.Scenario_bytes_hex _ ->
      abi_derived_bytes_value_json ~label ~adapter_kind:"ledger-snapshots"
        ~expected_code
        {
          Model.input_id = "model:input:abi-derived-map-component";
          compact_name = "abi-derived-map-component";
          value;
          declaration = Model.map_balances_declaration;
        }
        boundary
  | Some "bytes", _
    when String.equal expected_code "MIDNIGHT-INPUT-002" ->
      scenario_value_replay_json value
  | Some "uint", (Model.Scenario_integer _ | Model.Scenario_integer_text _) ->
      scenario_value_replay_json value
  | Some "uint", _
    when String.equal expected_code "MIDNIGHT-INPUT-002" ->
      scenario_value_replay_json value
  | Some "field", Model.Scenario_bytes_hex { semantic_domain; _ }
    when String.equal expected_code "MIDNIGHT-INPUT-002"
         && semantic_domain <> Model.Domain_field ->
      scenario_value_replay_json value
  | Some "field", Model.Scenario_bytes_hex { bytes_hex; _ }
    when String.equal expected_code "MIDNIGHT-INPUT-003"
         && String.trim bytes_hex = "" ->
      scenario_value_replay_json value
  | Some "field", Model.Scenario_bytes_hex _ ->
      abi_derived_field_value_json ~label value
  | Some "field", Model.Scenario_field_integer_text _ ->
      scenario_value_replay_json value
  | Some "field", _
    when String.equal expected_code "MIDNIGHT-INPUT-002" ->
      scenario_value_replay_json value
  | Some kind, _ ->
      failwith
        (Printf.sprintf "%s unsupported ABI map component kind %s" label kind)
  | None, _ -> failwith (label ^ " ABI map component missing boundaryKind")

let abi_derived_map_entries_value_json ~label ~expected_code input row =
  match input.Model.value with
  | Model.Scenario_map_entries { value_id; entries; private_payload } ->
      let map_boundary =
        match json_path row [ "mapBoundary" ] with
        | Some boundary -> boundary
        | None -> failwith (label ^ " ABI map row missing mapBoundary")
      in
      let key_boundary =
        match json_path map_boundary [ "key" ] with
        | Some boundary -> boundary
        | None -> failwith (label ^ " ABI map row missing key boundary")
      in
      let value_boundary =
        match json_path map_boundary [ "value" ] with
        | Some boundary -> boundary
        | None -> failwith (label ^ " ABI map row missing value boundary")
      in
      let entries_json =
        entries
        |> List.map (fun entry ->
               `Assoc
                 [
                   ("mapEntryId", `String entry.Model.map_entry_id);
                   ( "key",
                     abi_derived_map_entry_value_json ~label ~expected_code
                       key_boundary entry.key );
                   ( "value",
                     abi_derived_map_entry_value_json ~label ~expected_code
                       value_boundary entry.value );
                 ])
      in
      let canonical = Yojson.Safe.to_string (`List entries_json) in
      `Assoc
        [
          ("valueId", `String value_id);
          ("kind", `String "mapEntries");
          ("privatePayload", `Bool private_payload);
          ("payloadShape", `String "mapEntries");
          ("mapEntryCount", `Int (List.length entries));
          ("entries", `List entries_json);
          ( "payloadDigest",
            `String (Cabol_midnight.Backend.sha256_hex canonical) );
          ("payloadDigestAlgorithm", `String "sha256");
        ]
  | _ -> failwith (label ^ " expected generated map entries value")

let abi_derived_value_json ~label ~adapter_kind ~expected_code input row =
  match input.Model.value with
  | Model.Scenario_bytes_hex _ ->
      abi_derived_bytes_value_json ~label ~adapter_kind ~expected_code input row
  | Model.Scenario_integer _ | Model.Scenario_integer_text _
  | Model.Scenario_boolean _ | Model.Scenario_field_integer_text _ ->
      scenario_value_replay_json input.value
  | Model.Scenario_vector_elements _ -> scenario_value_replay_json input.value
  | Model.Scenario_map_entries _ ->
      abi_derived_map_entries_value_json ~label ~expected_code input row

let abi_declaration_replay_json ~adapter_kind input row =
  let fallback = input.Model.declaration in
  let source_name =
    abi_row_source_name ~adapter_kind fallback.source_name row
  in
  let compact_name =
    abi_row_compact_name ~adapter_kind fallback.compact_name row
  in
  `Assoc
    [
      ("modelId", `String fallback.declaration_id);
      ("sourceName", `String source_name);
      ("compactName", `String compact_name);
      ("sourceSpelling", `String ("inputAdapterContract:" ^ source_name));
      ( "canonicalPic",
        match json_string_path row [ "picture" ] with
        | Some picture -> `String picture
        | None -> option_string_json fallback.canonical_pic );
      ( "canonicalUsage",
        `String
          (usage_name_of_abi_row ~adapter_kind
             ~fallback:(Model.canonical_usage_name fallback.canonical_usage)
             row) );
      ( "semanticDomain",
        `String
          (semantic_domain_name_of_abi_row ~adapter_kind
             ~fallback:(Model.semantic_domain_name fallback.semantic_domain)
             row) );
      ( "privacyRole",
        `String
          (match adapter_kind with
          | "entry-arguments" -> "public-entry-input"
          | "ledger-snapshots" -> "public-ledger-snapshot"
          | "witness-return" -> "private-witness-input"
          | _ -> "invalid-profile-fixture") );
      ( "boundaryPhase",
        `String
          (if String.equal adapter_kind "witness-return" then "proof-setup"
           else "input-adapter") );
      ( "abiContract",
        `Assoc
          [
            ( "compactType",
              match abi_row_compact_type ~adapter_kind row with
              | Some compact_type -> `String compact_type
              | None -> `Null );
            ( "boundaryKind",
              match abi_row_boundary_kind ~adapter_kind row with
              | Some boundary_kind -> `String boundary_kind
              | None -> `Null );
          ] );
    ]

let scenario_input_row_matches (input : Model.scenario_input) row =
  let source =
    Option.value (json_string_path row [ "sourceName" ]) ~default:""
  in
  let compact =
    Option.value (json_string_path row [ "compactName" ]) ~default:source
  in
  Cabol_midnight.Input_adapter.name_matches input.compact_name source compact

let find_scenario_abi_row label rows input =
  let matches = rows |> List.filter (scenario_input_row_matches input) in
  match matches with
  | [ row ] -> row
  | [] ->
      failwith
        (Printf.sprintf
           "%s could not derive scenario input %s from inputAdapterContract"
           label input.Model.compact_name)
  | _ :: _ :: _ ->
      failwith
        (Printf.sprintf
           "%s ambiguous inputAdapterContract rows for scenario input %s"
           label input.Model.compact_name)

let scenario_abi_rows label abi ~adapter_kind ~entry_name ~callback_name
    scenario =
  match adapter_kind with
  | "entry-arguments" | "ledger-snapshots" ->
      let section =
        if String.equal adapter_kind "entry-arguments" then "entryArguments"
        else "ledgerSnapshots"
      in
      let entry =
        match entry_name with
        | Some entry -> entry
        | None -> failwith (label ^ " entry scenario missing entryName")
      in
      let rows =
        Cabol_midnight.Input_adapter.adapter_boundary_rows abi ~entry_name:entry
          ~section
      in
      scenario.Model.inputs
      |> List.map (fun input ->
             (input, find_scenario_abi_row label rows input))
  | "witness-return" ->
      let callback =
        match callback_name with
        | Some callback -> callback
        | None -> failwith (label ^ " witness scenario missing callbackName")
      in
      let row =
        match
          Cabol_midnight.Input_adapter.witness_return_boundary_row abi
            ~callback_name:callback
        with
        | Some row -> row
        | None ->
            failwith
              (label
             ^ " could not derive witness return from inputAdapterContract")
      in
      List.map (fun input -> (input, row)) scenario.inputs
  | other -> failwith (label ^ " unsupported scenario adapter " ^ other)

let scenario_input_replay_json_from_abi label ~adapter_kind ~expected_code
    (input, row) =
  let compact_name =
    abi_row_compact_name ~adapter_kind input.Model.compact_name row
  in
  let value_json =
    abi_derived_value_json ~label ~adapter_kind ~expected_code input row
  in
  `Assoc
    [
      ("inputId", `String input.input_id);
      ("compactName", `String compact_name);
      ("declaration", abi_declaration_replay_json ~adapter_kind input row);
      ("value", value_json);
      ("boundaryContractSource", `String "inputAdapterContract");
      ("payloadProfileSource", `String "generatedModel");
    ]

let replay_json_string label path json =
  match json_string_path json path with
  | Some value -> value
  | None ->
      failwith
        (Printf.sprintf "%s expected JSON string at %s" label
           (String.concat "." path))

let replay_json_list label path json =
  match json_list_path json path with
  | Some values -> values
  | None ->
      failwith
        (Printf.sprintf "%s expected JSON list at %s" label
           (String.concat "." path))

let boundary_payload_replay_json_from_input_json label input =
  match json_path input [ "value" ] with
  | Some (`Assoc value_fields) ->
      let declaration_id =
        replay_json_string label [ "declaration"; "modelId" ] input
      in
      `Assoc
        ([
           ("inputId", `String (replay_json_string label [ "inputId" ] input));
           ( "compactName",
             `String (replay_json_string label [ "compactName" ] input) );
           ("declarationId", `String declaration_id);
         ]
        @ value_fields)
  | Some _ | None ->
      failwith (label ^ " scenario input value JSON must be an object")

let non_source_machine_diagnostic_json ~phase ~layer ~code ~location_kind
    ~location ~source_construct =
  `Assoc
    [
      ("phase", `String phase);
      ("layer", `String layer);
      ("code", `String code);
      ("locationKind", `String location_kind);
      ("location", location);
      ("sourceConstruct", `String source_construct);
      ("sourceConstructPresent", `Bool false);
    ]

let scenario_machine_diagnostics_from_payload_json label failure payload_json =
  let adapter =
    match json_path payload_json [ "adapter" ] with
    | Some adapter -> adapter
    | None -> failwith (label ^ " scenario replay payload missing adapter")
  in
  let adapter_kind = replay_json_string label [ "adapterKind" ] adapter in
  let abi_fixture = replay_json_string label [ "abiFixture" ] adapter in
  let entry_name = json_string_path adapter [ "entryName" ] in
  let callback_name = json_string_path adapter [ "callbackName" ] in
  let input_names =
    replay_json_list label [ "inputs" ] payload_json
    |> List.map (fun input -> replay_json_string label [ "compactName" ] input)
  in
  let scenario_id = replay_json_string label [ "scenarioId" ] payload_json in
  [
    non_source_machine_diagnostic_json
      ~phase:(Model.failure_phase_name failure.Model.phase)
      ~layer:(Model.failure_phase_name failure.Model.phase)
      ~code:failure.diagnostic_code
      ~location_kind:"abi-boundary"
      ~location:
        (`Assoc
          [
            ("kind", `String "abi-boundary");
            ("scenarioId", `String scenario_id);
            ("adapterKind", `String adapter_kind);
            ("abiFixture", `String abi_fixture);
            ("entryName", option_string_json entry_name);
            ("callbackName", option_string_json callback_name);
            ("inputCompactNames", string_list input_names);
          ])
      ~source_construct:failure.source_construct;
  ]

let scenario_replay_payload_json scenario =
  let abi_fixture, adapter_kind, entry_name, callback_name =
    scenario_replay_adapter scenario
  in
  let expected_code =
    match scenario.Model.expected_outcome with
    | Model.Expect_failure failure -> failure.diagnostic_code
    | Model.Expect_success _ -> "success"
  in
  let abi = replay_abi_json scenario.Model.scenario_name abi_fixture in
  let inputs =
    scenario_abi_rows scenario.scenario_name abi ~adapter_kind ~entry_name
      ~callback_name scenario
    |> List.map
         (scenario_input_replay_json_from_abi scenario.scenario_name
            ~adapter_kind ~expected_code)
  in
  `Assoc
    [
      ("scenarioId", `String scenario.scenario_id);
      ("scenarioName", `String scenario.scenario_name);
      ("entryPoint", `String scenario.entry_point);
      ( "adapter",
        `Assoc
          [
            ("abiFixture", `String abi_fixture);
            ("adapterKind", `String adapter_kind);
            ("entryName", option_string_json entry_name);
            ("callbackName", option_string_json callback_name);
          ] );
      ("inputs", `List inputs);
    ]

let program_replay_payload label program =
  let rendered = render_invalid_or_fail label program in
  let machine_diagnostics =
    invalid_source_machine_diagnostics label rendered
  in
  let replay_kind =
    match machine_diagnostics with
    | diagnostic :: _ -> diagnostic.diagnostic_layer
    | [] -> (
        match rendered.expected_parse_diagnostic_code with
        | Some _ -> "parser"
        | None -> "lowerer")
  in
  let payload_json =
    `Assoc
      [
        ("programId", `String program.Model.program_id);
        ("contractName", `String program.contract_name);
        ("rendererId", `String rendered.renderer_id);
        ("source", `String rendered.source);
        ( "sourceArtifact",
          sha256_status_json
            ~name:(rendered.contract_name ^ ".invalid.generated.cabol")
            rendered.source );
        ( "expectedParseDiagnosticCode",
          option_string_json rendered.expected_parse_diagnostic_code );
        ( "expectedParseMessageFragment",
          option_string_json rendered.expected_parse_message_fragment );
        ( "expectedLowererDiagnosticCodes",
          string_list rendered.expected_lowerer_diagnostic_codes );
      ]
  in
  {
    replay_payload_kind = "source";
    replay_kind;
    replay_payload_json = payload_json;
    replay_model_ids = rendered.source_model_ids;
    replay_declarations = Model.program_declarations program;
    replay_boundary_payloads = [];
    replay_source_spans =
      List.map
        (fun diagnostic -> diagnostic.diagnostic_source_span)
        machine_diagnostics;
    replay_machine_diagnostics =
      List.map source_machine_diagnostic_json machine_diagnostics;
    replay_artifact_digests =
      [
        ( "source",
          sha256_status_json
            ~name:(rendered.contract_name ^ ".invalid.generated.cabol")
            rendered.source );
      ];
  }

let scenario_replay_payload scenario =
  let payload_json = scenario_replay_payload_json scenario in
  let payload_inputs =
    replay_json_list scenario.Model.scenario_name [ "inputs" ] payload_json
  in
  let failure =
    match scenario.Model.expected_outcome with
    | Model.Expect_failure failure -> failure
    | Model.Expect_success _ ->
        failwith
          (scenario.scenario_name
         ^ " invalid replay scenario must carry an expected failure")
  in
  let replay_kind =
    match scenario.Model.expected_outcome with
    | Model.Expect_failure failure -> Model.failure_phase_name failure.phase
    | Model.Expect_success _ -> "scenario-success"
  in
  {
    replay_payload_kind = "scenario";
    replay_kind;
    replay_payload_json = payload_json;
    replay_model_ids = Model.scenario_ids scenario;
    replay_declarations = List.map (fun input -> input.Model.declaration) scenario.inputs;
    replay_boundary_payloads =
      List.map
        (boundary_payload_replay_json_from_input_json scenario.Model.scenario_name)
        payload_inputs;
    replay_source_spans = [];
    replay_machine_diagnostics =
      scenario_machine_diagnostics_from_payload_json scenario.scenario_name
        failure payload_json;
    replay_artifact_digests =
      [ ("scenarioPayload", json_sha256_status_json ~name:"scenario" payload_json) ];
  }

let direct_emitter_replay_payload fixture =
  let encoder_input = direct_emitter_encoder_input fixture in
  let payload_json =
    `Assoc
      [
        ("fixtureId", `String fixture.Model.malformed_fixture_id);
        ("caseName", `String fixture.case_name);
        ("contractName", `String fixture.contract_name);
        ("circuitName", `String fixture.circuit_name);
        ("sourceEncoderInput", `String fixture.source_encoder_input);
        ("encoderInput", encoder_input);
        ("expectedStatus", `String fixture.expected_status);
        ("expectedValidationStatus", `String fixture.expected_validation_status);
        ("expectedIssueReasons", string_list fixture.expected_issue_reasons);
      ]
  in
  let machine_diagnostics =
    [
      non_source_machine_diagnostic_json
        ~phase:(Model.failure_phase_name fixture.expected_failure.phase)
        ~layer:"direct-emitter"
        ~code:fixture.expected_failure.diagnostic_code
        ~location_kind:"artifact-json"
        ~location:
          (`Assoc
            [
              ("kind", `String "artifact-json");
              ("artifact", `String fixture.source_encoder_input);
              ("contractName", `String fixture.contract_name);
              ("circuitName", `String fixture.circuit_name);
              ("caseName", `String fixture.case_name);
              ( "jsonPointer",
                `String "/officialEmitterValidation/issueReasons" );
            ])
        ~source_construct:fixture.expected_failure.source_construct;
    ]
  in
  {
    replay_payload_kind = "direct-emitter";
    replay_kind = "direct-emitter";
    replay_payload_json = payload_json;
    replay_model_ids = [ fixture.malformed_fixture_id ];
    replay_declarations = [];
    replay_boundary_payloads = [];
    replay_source_spans = [];
    replay_machine_diagnostics = machine_diagnostics;
    replay_artifact_digests =
      [
        ( "directEmitterEncoderInput",
          json_sha256_status_json ~name:fixture.source_encoder_input
            encoder_input );
      ];
  }

let map_lookup_selected_key_hex =
  "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"

let map_lookup_missing_selected_key_hex =
  String.concat "" (List.init 32 (fun _index -> "ff"))

let map_lookup_extra_key_hex =
  String.concat "" (List.init 32 (fun _index -> "7f"))

let map_lookup_wrong_selected_entry_material_digest =
  String.concat "" (List.init 32 (fun _index -> "ee"))

let map_lookup_selected_entry_material_mismatch_extra_fields map_name =
  Printf.sprintf
    ",\n\
    \  \"derivedProofInputs\": [\n\
    \    { \"derivationKind\": \"map-lookup-selected-entry-commitment\", \"mapName\": \"%s\", \"selectedEntryCommitmentMaterialDigest\": \"%s\", \"selectedEntryCommitmentMaterialDigestAlgorithm\": \"sha256-adapter-selected-entry-material-v1\" }\n\
    \  ]"
    map_name map_lookup_wrong_selected_entry_material_digest

let replay_input_extra_fields label extra_top_level_fields =
  let trimmed = String.trim extra_top_level_fields in
  if String.equal trimmed "" then []
  else
    let body =
      if trimmed.[0] = ',' then
        String.sub trimmed 1 (String.length trimmed - 1)
      else trimmed
    in
    match Yojson.Safe.from_string ("{" ^ body ^ "}") with
    | `Assoc fields -> fields
    | _ -> failwith (label ^ " replay input extra fields must be a JSON object")

let replay_row_normalized_name row =
  match json_string_path row [ "compactName" ] with
  | Some name -> Some (Cabol_midnight.Input_adapter.normalized_name name)
  | None -> None

let replay_find_circuit_row label abi circuit_name =
  match json_list_path abi [ "inputAdapterContract"; "circuits" ] with
  | None ->
      failwith (label ^ " ABI missing inputAdapterContract.circuits")
  | Some circuits -> (
      let wanted = Cabol_midnight.Input_adapter.normalized_name circuit_name in
      match
        circuits
        |> List.filter (fun row ->
               match replay_row_normalized_name row with
               | Some name -> String.equal name wanted
               | None -> false)
      with
      | [ row ] -> row
      | [] -> failwith (label ^ " ABI circuit row not found: " ^ circuit_name)
      | _ :: _ :: _ ->
          failwith (label ^ " ABI circuit row is ambiguous: " ^ circuit_name))

let replay_find_section_row label section name circuit =
  match json_list_path circuit [ section ] with
  | None -> failwith (label ^ " ABI circuit missing section " ^ section)
  | Some rows -> (
      let wanted = Cabol_midnight.Input_adapter.normalized_name name in
      match
        rows
        |> List.filter (fun row ->
               match replay_row_normalized_name row with
               | Some row_name -> String.equal row_name wanted
               | None -> false)
      with
      | [ row ] -> row
      | [] ->
          failwith
            (Printf.sprintf "%s ABI %s row not found: %s" label section name)
      | _ :: _ :: _ ->
          failwith
            (Printf.sprintf "%s ABI %s row is ambiguous: %s" label section name))

let replay_map_lookup_selected_key_name label circuit =
  match json_list_path circuit [ "mapLookupEvidence" ] with
  | Some [ evidence ] -> (
      match json_string_path evidence [ "selectedKey"; "compact" ] with
      | Some name -> name
      | None ->
          failwith (label ^ " mapLookupEvidence row missing selectedKey.compact"))
  | Some [] -> failwith (label ^ " mapLookupEvidence row missing")
  | Some _ -> failwith (label ^ " mapLookupEvidence row is ambiguous")
  | None -> failwith (label ^ " ABI circuit missing mapLookupEvidence")

let replay_boundary_kind_value label boundary =
  match json_string_path boundary [ "boundaryKind" ] with
  | Some kind -> kind
  | None -> failwith (label ^ " ABI boundary missing boundaryKind")

let replay_exact_bytes_for_boundary boundary bytes_hex =
  let exact =
    match json_int_path boundary [ "exactByteLength" ] with
    | Some width -> width
    | None -> String.length bytes_hex / 2
  in
  if String.length bytes_hex = exact * 2 then bytes_hex
  else
    let fill =
      if String.length bytes_hex >= 2 then String.sub bytes_hex 0 2
      else "00"
    in
    map_replay_hex fill exact

let replay_wrong_domain_value_for_abi_boundary label boundary =
  match replay_boundary_kind_value label boundary with
  | "bytes" -> replay_value_integer "10"
  | "uint" | "field" ->
      replay_value_bytes_hex (map_replay_hex "75" 32)
  | "boolean" -> replay_value_integer "1"
  | kind -> failwith (label ^ " unsupported ABI boundary kind " ^ kind)

let rec replay_value_for_abi_boundary label ?bytes_hex ?(integer = "10")
    ?(duplicate_map_key = false) ?(selected_map_value_wrong_domain = false)
    ?(omit_selected_map_value = false) boundary =
  match replay_boundary_kind_value label boundary with
  | "bytes" ->
      let bytes_hex =
        replay_exact_bytes_for_boundary boundary
          (Option.value bytes_hex ~default:(map_replay_hex "41" 32))
      in
      replay_value_bytes_hex bytes_hex
  | "uint" -> replay_value_integer integer
  | "field" -> replay_value_integer integer
  | "map" ->
      let map_boundary =
        match json_path boundary [ "mapBoundary" ] with
        | Some boundary -> boundary
        | None -> failwith (label ^ " ABI map boundary missing mapBoundary")
      in
      let key_boundary =
        match json_path map_boundary [ "key" ] with
        | Some boundary -> boundary
        | None -> failwith (label ^ " ABI map boundary missing key")
      in
      let value_boundary =
        match json_path map_boundary [ "value" ] with
        | Some boundary -> boundary
        | None -> failwith (label ^ " ABI map boundary missing value")
      in
      let selected_key_hex =
        Option.value bytes_hex ~default:map_lookup_selected_key_hex
      in
      let other_key_hex =
        if duplicate_map_key then String.uppercase_ascii selected_key_hex
        else if String.equal selected_key_hex map_lookup_extra_key_hex then
          map_replay_hex "8f" 32
        else map_lookup_extra_key_hex
      in
      let selected_entry =
        [
          Some
            ( "key",
              replay_value_for_abi_boundary label ~bytes_hex:selected_key_hex
                ~integer:"7" key_boundary );
          (if omit_selected_map_value then None
           else
             Some
               ( "value",
                 if selected_map_value_wrong_domain then
                   replay_wrong_domain_value_for_abi_boundary label
                     value_boundary
                 else
                   replay_value_for_abi_boundary label
                     ~bytes_hex:(map_replay_hex "41" 32) ~integer:"10"
                     value_boundary ));
        ]
        |> List.filter_map Fun.id
      in
      `Assoc
        [
          ( "mapEntries",
            `List
              [
                `Assoc selected_entry;
                `Assoc
                  [
                    ( "key",
                      replay_value_for_abi_boundary label ~bytes_hex:other_key_hex
                        ~integer:"8" key_boundary );
                    ( "value",
                      replay_value_for_abi_boundary label
                        ~bytes_hex:(map_replay_hex "42" 32) ~integer:"11"
                        value_boundary );
                  ];
              ] );
        ]
  | kind -> failwith (label ^ " unsupported ABI boundary kind " ^ kind)

let map_abi_contract_replay_input_for ?(extra_top_level_fields = "")
    ?(selected_key_hex = map_lookup_selected_key_hex) ?map_key_hex
    ?(duplicate_map_key = false)
    ?(selected_map_value_wrong_domain = false)
    ?(omit_selected_map_value = false)
    ?(include_selected_key = true) ?(include_ledger_snapshot = true)
    ~contract_name ~circuit_name ~map_name () =
  let map_key_hex = Option.value map_key_hex ~default:selected_key_hex in
  let label = "map ABI replay input " ^ circuit_name in
  let abi = replay_abi_json label "ledger-map-lookup" in
  let circuit = replay_find_circuit_row label abi circuit_name in
  let selected_key_name = replay_map_lookup_selected_key_name label circuit in
  let selected_key_boundary =
    replay_find_section_row label "entryArguments" selected_key_name circuit
  in
  let map_boundary =
    replay_find_section_row label "ledgerSnapshots" map_name circuit
  in
  let replay_json =
    `Assoc
      ([
         ("format", `String "cabol-midnight-replay-input");
         ("version", `Int 1);
         ("target", `String "MIDNIGHT-ZKIR-V1");
         ("contract", `String contract_name);
         ("backendMode", `String "official-direct-zkir");
         ("circuit", `String circuit_name);
         ( "entryArguments",
           if include_selected_key then
             `List
               [
                 `Assoc
                   [
                     ("compactName", `String selected_key_name);
                     ( "value",
                       replay_value_for_abi_boundary label
                         ~bytes_hex:selected_key_hex ~integer:"7"
                         selected_key_boundary );
                   ];
               ]
           else `List [] );
         ( "ledgerSnapshots",
           if include_ledger_snapshot then
             `List
               [
                 `Assoc
                   [
                     ("compactName", `String map_name);
                     ( "value",
                       replay_value_for_abi_boundary label ~bytes_hex:map_key_hex
                         ~integer:"10" ~duplicate_map_key
                         ~selected_map_value_wrong_domain
                         ~omit_selected_map_value map_boundary );
                   ];
               ]
           else `List [] );
         ("witnessReturns", `List []);
       ]
      @ replay_input_extra_fields label extra_top_level_fields)
  in
  Yojson.Safe.pretty_to_string replay_json ^ "\n"

let map_abi_contract_replay_input
    (fixture : Model.map_abi_contract_fixture) =
  map_abi_contract_replay_input_for ~contract_name:fixture.Model.contract_name
    ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name ()

let map_abi_contract_replay_payload
    (fixture : Model.map_abi_contract_fixture) =
  let replay_input = map_abi_contract_replay_input fixture in
  let payload_json =
    `Assoc
      [
        ("fixtureId", `String fixture.Model.map_abi_fixture_id);
        ("caseName", `String fixture.map_abi_case_name);
        ("abiFixture", `String fixture.abi_fixture_name);
        ("contractName", `String fixture.contract_name);
        ("circuitName", `String fixture.circuit_name);
        ("mapName", `String fixture.map_name);
        ("contractField", `String fixture.contract_field);
        ( "nestedField",
          match fixture.nested_field with
          | Some nested -> `String nested
          | None -> `String "" );
        ( "mutationKind",
          `String (Model.map_abi_contract_shape_name fixture.map_abi_shape) );
        ( "validReplayInputArtifact",
          sha256_status_json
            ~name:"map-proof-abi-valid-replay-input-template"
            replay_input );
        ( "expectedRedactedStatusField",
          `String fixture.expected_redacted_status_field );
        ("expectedRedactedStatus", `String fixture.expected_redacted_status);
      ]
  in
  let machine_diagnostics =
    [
      non_source_machine_diagnostic_json
        ~phase:(Model.failure_phase_name fixture.expected_failure.phase)
        ~layer:"input-adapter"
        ~code:fixture.expected_failure.diagnostic_code
        ~location_kind:"map-abi-contract"
        ~location:
          (`Assoc
            [
              ("kind", `String "map-abi-contract");
              ("abiFixture", `String fixture.abi_fixture_name);
              ("contractName", `String fixture.contract_name);
              ("circuitName", `String fixture.circuit_name);
              ("mapName", `String fixture.map_name);
              ("contractField", `String fixture.contract_field);
              ( "nestedField",
                match fixture.nested_field with
                | Some nested -> `String nested
                | None -> `String "" );
              ( "mutationKind",
                `String
                  (Model.map_abi_contract_shape_name fixture.map_abi_shape) );
            ])
        ~source_construct:fixture.expected_failure.source_construct;
    ]
  in
  {
    replay_payload_kind = "map-abi-contract";
    replay_kind = "input-adapter";
    replay_payload_json = payload_json;
    replay_model_ids = [ fixture.map_abi_fixture_id ];
    replay_declarations = [ Model.map_balances_declaration ];
    replay_boundary_payloads = [];
    replay_source_spans = [];
    replay_machine_diagnostics = machine_diagnostics;
    replay_artifact_digests =
      ledger_map_lookup_artifact_digests fixture.map_abi_case_name
      @ [
        ( "validReplayInputTemplate",
          sha256_status_json
            ~name:"map-proof-abi-valid-replay-input-template"
            replay_input );
      ];
  }

let map_proof_output_duplicate_key_hex = map_lookup_selected_key_hex

let map_proof_output_duplicate_key_variant_hex =
  "0x" ^ String.uppercase_ascii map_proof_output_duplicate_key_hex

let map_proof_output_distinct_key_hex =
  "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e20"

let map_proof_output_text proof_output =
  Yojson.Safe.to_string proof_output ^ "\n"

let map_proof_output_contract_circuit_row label circuit_name output_contract =
  let rows = replay_json_list label [ "circuits" ] output_contract in
  let wanted = Cabol_midnight.Input_adapter.normalized_name circuit_name in
  match
    rows
    |> List.filter (fun row ->
           match json_string_path row [ "compactName" ] with
           | Some name ->
               String.equal (Cabol_midnight.Input_adapter.normalized_name name)
                 wanted
           | None -> false)
  with
  | [ row ] -> row
  | [] ->
      failwith
        (Printf.sprintf "%s proof-output contract row not found for %s" label
           circuit_name)
  | _ :: _ :: _ ->
      failwith
        (Printf.sprintf "%s proof-output contract row ambiguous for %s" label
           circuit_name)

let map_proof_output_contract_map_rows label
    (fixture : Model.map_proof_output_fixture) output_contract =
  let circuit =
    map_proof_output_contract_circuit_row label fixture.Model.circuit_name
      output_contract
  in
  let rows = replay_json_list label [ "mapLedgerWrites" ] circuit in
  let wanted = Cabol_midnight.Input_adapter.normalized_name fixture.Model.map_name in
  let rows =
    rows
    |> List.filter (fun row ->
           let row_name =
             match json_string_path row [ "mapName" ] with
             | Some name -> Some name
             | None -> json_string_path row [ "compactName" ]
           in
           match row_name with
           | Some name ->
               String.equal (Cabol_midnight.Input_adapter.normalized_name name)
                 wanted
           | None -> false)
  in
  match rows with
  | [ _; _ ] -> rows
  | rows ->
      failwith
        (Printf.sprintf
           "%s expected two proof-output map ledger write rows for %s, got %d"
           label fixture.map_name (List.length rows))

let map_proof_output_row_json label ?write_event_id ?(include_key = true)
    ?(include_value = true) ?(numeric_value = false) ?key_hex ?value row =
  let write_event_id =
    match write_event_id with
    | Some None -> None
    | Some (Some value) -> Some value
    | None -> Some (replay_json_string label [ "writeEventId" ] row)
  in
  let compact_name =
    match json_string_path row [ "compactName" ] with
    | Some name -> name
    | None -> replay_json_string label [ "mapName" ] row
  in
  let map_name =
    match json_string_path row [ "mapName" ] with
    | Some name -> name
    | None -> compact_name
  in
  let key_hex = Option.value key_hex ~default:map_proof_output_duplicate_key_hex in
  let value = Option.value value ~default:"7" in
  let value_json =
    if numeric_value then `Assoc [ ("integer", `Int (int_of_string value)) ]
    else replay_value_integer value
  in
  let fields =
    [
      Some ("compactName", `String compact_name);
      Some ("mapName", `String map_name);
      (match write_event_id with
      | Some value -> Some ("writeEventId", `String value)
      | None -> None);
      (if include_key then Some ("key", replay_value_bytes_hex key_hex)
       else None);
      (if include_value then Some ("value", value_json) else None);
    ]
    |> List.filter_map (fun field -> field)
  in
  `Assoc fields

let map_proof_output_json label fixture output_contract =
  let rows = map_proof_output_contract_map_rows label fixture output_contract in
  let first = List.nth rows 0 in
  let second = List.nth rows 1 in
  let valid_first () =
    map_proof_output_row_json label ~key_hex:map_proof_output_duplicate_key_hex
      ~value:"7" first
  in
  let valid_second () =
    map_proof_output_row_json label ~key_hex:map_proof_output_distinct_key_hex
      ~value:"9" second
  in
  let map_rows =
    match fixture.Model.map_proof_output_case with
    | Model.Map_proof_output_missing_section -> None
    | Model.Map_proof_output_missing_event -> Some [ valid_first () ]
    | Model.Map_proof_output_missing_write_event_id ->
        Some
          [
            map_proof_output_row_json label ~write_event_id:None
              ~key_hex:map_proof_output_duplicate_key_hex ~value:"7" first;
            valid_second ();
          ]
    | Model.Map_proof_output_duplicate_write_event_id ->
        let event_id = replay_json_string label [ "writeEventId" ] first in
        Some
          [
            valid_first ();
            map_proof_output_row_json label
              ~write_event_id:(Some event_id)
              ~key_hex:map_proof_output_distinct_key_hex ~value:"9" second;
          ]
    | Model.Map_proof_output_missing_key ->
        Some
          [
            map_proof_output_row_json label ~include_key:false ~value:"7"
              first;
            valid_second ();
          ]
    | Model.Map_proof_output_missing_value ->
        Some
          [
            map_proof_output_row_json label
              ~key_hex:map_proof_output_duplicate_key_hex ~include_value:false
              first;
            valid_second ();
          ]
    | Model.Map_proof_output_numeric_value ->
        Some
          [
            map_proof_output_row_json label ~numeric_value:true
              ~key_hex:map_proof_output_duplicate_key_hex ~value:"7" first;
            valid_second ();
          ]
    | Model.Map_proof_output_duplicate_normalized_key ->
        Some
          [
            valid_first ();
            map_proof_output_row_json label
              ~key_hex:map_proof_output_duplicate_key_variant_hex ~value:"9"
              second;
          ]
  in
  let fields =
    [
      Some ("circuit", `String fixture.Model.circuit_name);
      Some ("proof", `String "fake-proof");
      (match map_rows with
      | Some rows -> Some ("mapLedgerWrites", `List rows)
      | None -> None);
    ]
    |> List.filter_map (fun field -> field)
  in
  `Assoc fields

let map_proof_output_artifacts label fixture =
  let abi = replay_abi_json label fixture.Model.abi_fixture_name in
  let required_count, ledger_count, map_count, return_count, output_contract =
    Cabol_midnight.Backend.official_proof_runner_output_contract_json abi
  in
  if
    required_count <> 2 || ledger_count <> 0 || map_count <> 2
    || return_count <> 0
  then
    failwith
      (Printf.sprintf
         "%s expected proof-output counts required/scalar/map/return 2/0/2/0, got %d/%d/%d/%d"
         label required_count ledger_count map_count return_count);
  let proof_output = map_proof_output_json label fixture output_contract in
  (abi, output_contract, proof_output, map_proof_output_text proof_output)

let map_proof_output_replay_payload
    (fixture : Model.map_proof_output_fixture) =
  let label = "map proof-output replay payload " ^ fixture.map_proof_output_case_name in
  let abi, output_contract, _proof_output, proof_output_text =
    map_proof_output_artifacts label fixture
  in
  let payload_json =
    `Assoc
      [
        ("fixtureId", `String fixture.Model.map_proof_output_fixture_id);
        ("caseName", `String fixture.map_proof_output_case_name);
        ("abiFixture", `String fixture.abi_fixture_name);
        ("contractName", `String fixture.contract_name);
        ("circuitName", `String fixture.circuit_name);
        ("mapName", `String fixture.map_name);
        ("proofOutputPayloadRedacted", `Bool true);
        ( "duplicateKeyDigest",
          `String
            (Cabol_midnight.Backend.sha256_hex
               map_proof_output_duplicate_key_hex) );
        ( "duplicateKeyDigestAlgorithm",
          `String fixture.duplicate_key_digest_algorithm );
        ( "proofOutputArtifact",
          sha256_status_json
            ~name:
              ("map-proof-output-" ^ fixture.map_proof_output_case_name
             ^ ".proof.json")
            proof_output_text );
        ( "proofRunnerOutputContractArtifact",
          json_sha256_status_json
            ~name:"map-proof-output.proof-runner-output-contract.json"
            output_contract );
      ]
  in
  let machine_diagnostics =
    [
      non_source_machine_diagnostic_json
        ~phase:(Model.failure_phase_name fixture.expected_failure.phase)
        ~layer:"proof-output"
        ~code:fixture.expected_failure.diagnostic_code
        ~location_kind:"map-proof-output"
        ~location:
          (`Assoc
            [
              ("kind", `String "map-proof-output");
              ("abiFixture", `String fixture.abi_fixture_name);
              ("contractName", `String fixture.contract_name);
              ("circuitName", `String fixture.circuit_name);
              ("mapName", `String fixture.map_name);
              ("caseName", `String fixture.map_proof_output_case_name);
            ])
        ~source_construct:fixture.expected_failure.source_construct;
    ]
  in
  {
    replay_payload_kind = "map-proof-output";
    replay_kind = "proof-output";
    replay_payload_json = payload_json;
    replay_model_ids = [ fixture.map_proof_output_fixture_id ];
    replay_declarations = [ Model.map_balances_declaration ];
    replay_boundary_payloads = [];
    replay_source_spans = [];
    replay_machine_diagnostics = machine_diagnostics;
    replay_artifact_digests =
      [
        ( "midnightAbi",
          json_sha256_status_json
            ~name:"map-proof-output.midnight-abi.json" abi );
        ( "proofRunnerOutputContract",
          json_sha256_status_json
            ~name:"map-proof-output.proof-runner-output-contract.json"
            output_contract );
        ( "proofOutput",
          sha256_status_json
            ~name:
              ("map-proof-output-" ^ fixture.map_proof_output_case_name
             ^ ".proof.json")
            proof_output_text );
      ];
  }

let map_proof_spoof_replay_payload
    (fixture : Model.map_proof_spoof_fixture) =
  let replay_input =
    map_abi_contract_replay_input_for ~contract_name:fixture.Model.contract_name
      ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name ()
  in
  let payload_json =
    `Assoc
      [
        ("fixtureId", `String fixture.Model.map_spoof_fixture_id);
        ("caseName", `String fixture.map_spoof_case_name);
        ("abiFixture", `String fixture.abi_fixture_name);
        ("contractName", `String fixture.contract_name);
        ("circuitName", `String fixture.circuit_name);
        ("mapName", `String fixture.map_name);
        ("expectedSection", `String fixture.expected_section);
        ( "expectedField",
          match fixture.expected_field with
          | Some field -> `String field
          | None -> `String "" );
        ( "validReplayInputArtifact",
          sha256_status_json
            ~name:"map-proof-spoof-valid-replay-input-template"
            replay_input );
      ]
  in
  let machine_diagnostics =
    [
      non_source_machine_diagnostic_json
        ~phase:(Model.failure_phase_name fixture.expected_failure.phase)
        ~layer:"input-adapter"
        ~code:fixture.expected_failure.diagnostic_code
        ~location_kind:"map-proof-spoof"
        ~location:
          (`Assoc
            [
              ("kind", `String "map-proof-spoof");
              ("abiFixture", `String fixture.abi_fixture_name);
              ("contractName", `String fixture.contract_name);
              ("circuitName", `String fixture.circuit_name);
              ("mapName", `String fixture.map_name);
              ("expectedSection", `String fixture.expected_section);
              ( "expectedField",
                match fixture.expected_field with
                | Some field -> `String field
                | None -> `String "" );
              ("caseName", `String fixture.map_spoof_case_name);
            ])
        ~source_construct:fixture.expected_failure.source_construct;
    ]
  in
  {
    replay_payload_kind = "map-proof-spoof";
    replay_kind = "input-adapter";
    replay_payload_json = payload_json;
    replay_model_ids = [ fixture.map_spoof_fixture_id ];
    replay_declarations = [ Model.map_balances_declaration ];
    replay_boundary_payloads = [];
    replay_source_spans = [];
    replay_machine_diagnostics = machine_diagnostics;
    replay_artifact_digests =
      ledger_map_lookup_artifact_digests fixture.map_spoof_case_name
      @ [
        ( "validReplayInputTemplate",
          sha256_status_json
            ~name:"map-proof-spoof-valid-replay-input-template"
            replay_input );
      ];
  }

let map_lookup_fail_closed_replay_input
    (fixture : Model.map_lookup_fail_closed_fixture) =
  match fixture.map_lookup_case with
  | Model.Map_lookup_missing_selected_key ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name
        ~map_key_hex:map_lookup_missing_selected_key_hex ()
  | Model.Map_lookup_missing_selected_key_row ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name
        ~include_selected_key:false ()
  | Model.Map_lookup_missing_selected_key_boundary ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name ()
  | Model.Map_lookup_missing_map_boundary ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name ()
  | Model.Map_lookup_missing_snapshot ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name
        ~include_ledger_snapshot:false ()
  | Model.Map_lookup_duplicate_normalized_key ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name
        ~duplicate_map_key:true ()
  | Model.Map_lookup_selected_key_unfingerprintable ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name ()
  | Model.Map_lookup_missing_map_value ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name
        ~omit_selected_map_value:true ()
  | Model.Map_lookup_missing_selected_value_boundary ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name ()
  | Model.Map_lookup_selected_value_boundary_mismatch ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name ()
  | Model.Map_lookup_selected_value_wrong_domain ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name
        ~selected_map_value_wrong_domain:true ()
  | Model.Map_lookup_selected_entry_material_mismatch ->
      map_abi_contract_replay_input_for
        ~extra_top_level_fields:
          (map_lookup_selected_entry_material_mismatch_extra_fields
             fixture.map_name)
        ~contract_name:fixture.contract_name ~circuit_name:fixture.circuit_name
        ~map_name:fixture.map_name ()
  | Model.Map_lookup_malformed_membership_proof_contract ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name ()
  | Model.Map_lookup_malformed_selected_value_membership_binding_contract ->
      map_abi_contract_replay_input_for ~contract_name:fixture.contract_name
        ~circuit_name:fixture.circuit_name ~map_name:fixture.map_name ()

let map_lookup_fail_closed_replay_payload
    (fixture : Model.map_lookup_fail_closed_fixture) =
  let replay_input = map_lookup_fail_closed_replay_input fixture in
  let ( selected_key_row_present,
        ledger_snapshot_row_present,
        supplied_map_key_redacted,
        supplied_key_digest ) =
    match fixture.map_lookup_case with
    | Model.Map_lookup_missing_selected_key ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex
               map_lookup_missing_selected_key_hex) )
    | Model.Map_lookup_missing_selected_key_row ->
        ( false,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
    | Model.Map_lookup_missing_selected_key_boundary ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
    | Model.Map_lookup_missing_map_boundary ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
    | Model.Map_lookup_missing_snapshot -> (true, false, false, `Null)
    | Model.Map_lookup_duplicate_normalized_key ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
    | Model.Map_lookup_selected_key_unfingerprintable ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
    | Model.Map_lookup_missing_map_value ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
    | Model.Map_lookup_missing_selected_value_boundary ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
    | Model.Map_lookup_selected_value_boundary_mismatch ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
    | Model.Map_lookup_selected_value_wrong_domain ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
    | Model.Map_lookup_selected_entry_material_mismatch ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
    | Model.Map_lookup_malformed_membership_proof_contract ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
    | Model.Map_lookup_malformed_selected_value_membership_binding_contract ->
        ( true,
          true,
          true,
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) )
  in
  let payload_json =
    `Assoc
      [
        ("fixtureId", `String fixture.Model.map_lookup_fixture_id);
        ("caseName", `String fixture.map_lookup_case_name);
        ("abiFixture", `String fixture.abi_fixture_name);
        ("contractName", `String fixture.contract_name);
        ("circuitName", `String fixture.circuit_name);
        ("mapName", `String fixture.map_name);
        ("selectedKeyCompactName", `String fixture.selected_key_compact_name);
        ("selectedKeyRedacted", `Bool true);
        ("selectedKeyRowPresent", `Bool selected_key_row_present);
        ("ledgerSnapshotRowPresent", `Bool ledger_snapshot_row_present);
        ("suppliedMapKeyRedacted", `Bool supplied_map_key_redacted);
        ( "selectedKeyDigest",
          `String
            (Cabol_midnight.Backend.sha256_hex map_lookup_selected_key_hex) );
        ("suppliedMapKeyDigest", supplied_key_digest);
        ( "failClosedReplayInputArtifact",
          sha256_status_json
            ~name:
              ("map-lookup-" ^ fixture.map_lookup_case_name
             ^ "-replay-input")
            replay_input );
      ]
  in
  let machine_diagnostics =
    [
      non_source_machine_diagnostic_json
        ~phase:(Model.failure_phase_name fixture.expected_failure.phase)
        ~layer:"input-adapter"
        ~code:fixture.expected_failure.diagnostic_code
        ~location_kind:"map-lookup-fail-closed"
        ~location:
          (`Assoc
            [
              ("kind", `String "map-lookup-fail-closed");
              ("abiFixture", `String fixture.abi_fixture_name);
              ("contractName", `String fixture.contract_name);
              ("circuitName", `String fixture.circuit_name);
              ("mapName", `String fixture.map_name);
              ( "selectedKeyCompactName",
                `String fixture.selected_key_compact_name );
              ("caseName", `String fixture.map_lookup_case_name);
            ])
        ~source_construct:fixture.expected_failure.source_construct;
    ]
  in
  {
    replay_payload_kind = "map-lookup-fail-closed";
    replay_kind = "input-adapter";
    replay_payload_json = payload_json;
    replay_model_ids = [ fixture.map_lookup_fixture_id ];
    replay_declarations = [ Model.map_balances_declaration ];
    replay_boundary_payloads = [];
    replay_source_spans = [];
    replay_machine_diagnostics = machine_diagnostics;
    replay_artifact_digests =
      ledger_map_lookup_artifact_digests fixture.map_lookup_case_name
      @ [
          ( "failClosedReplayInput",
            sha256_status_json
              ~name:
                ("map-lookup-" ^ fixture.map_lookup_case_name
               ^ "-replay-input")
              replay_input );
        ];
  }

let invalid_replay_payload label case =
  match case.Model.payload with
  | Model.Invalid_program_payload program -> program_replay_payload label program
  | Model.Invalid_scenario_payload scenario -> scenario_replay_payload scenario
  | Model.Invalid_map_abi_contract_payload fixture ->
      map_abi_contract_replay_payload fixture
  | Model.Invalid_map_proof_spoof_payload fixture ->
      map_proof_spoof_replay_payload fixture
  | Model.Invalid_map_lookup_fail_closed_payload fixture ->
      map_lookup_fail_closed_replay_payload fixture
  | Model.Invalid_map_proof_output_payload fixture ->
      map_proof_output_replay_payload fixture
  | Model.Invalid_direct_emitter_payload fixture ->
      direct_emitter_replay_payload fixture

let shrink_step_replay_json (step : Model.invalid_profile_shrink_step) =
  `Assoc
    [
      ("stepId", `String step.shrink_step_id);
      ("action", `String step.action);
      ( "preservedFamily",
        `String (Model.invalid_profile_family_name step.preserved_family) );
      ("preservedPhase", `String (Model.failure_phase_name step.preserved_phase));
      ("preservedCode", `String step.preserved_code);
      ("preservedSourceConstruct", `String step.preserved_source_construct);
    ]

let invalid_replay_json cfg ~property ~replay_index result =
  assert_invalid_shrink_result
    (Printf.sprintf "invalid replay result %d" replay_index)
    result;
  let original = result.Model.original_case in
  let minimized = result.minimized_case in
  let payload =
    invalid_replay_payload
      (Printf.sprintf "invalid replay %d" replay_index)
      minimized
  in
  let payload_digest =
    json_sha256_status_json ~name:"invalid-replay-payload"
      payload.replay_payload_json
  in
  let machine_diagnostic_count =
    List.length payload.replay_machine_diagnostics
  in
  `Assoc
    [
      ("format", `String "cabol-generated-invalid-profile-replay");
      ("version", `Int 1);
      ("property", `String property);
      ("seed", `Int cfg.seed);
      ("iteration", `Int minimized.iteration);
      ("replayIndex", `Int replay_index);
      ("shrinkLimit", `Int cfg.shrink_limit);
      ("requiresRandomGenerator", `Bool false);
      ("target", `String (Model.target_name minimized.target));
      ("backendMode", `String (Model.backend_mode_name minimized.backend_mode));
      ("family", `String (Model.invalid_profile_family_name minimized.family));
      ("originalCaseId", `String original.invalid_case_id);
      ("minimizedCaseId", `String minimized.invalid_case_id);
      ("payloadKind", `String payload.replay_payload_kind);
      ("replayKind", `String payload.replay_kind);
      ("expectedFailure", expected_failure_json minimized.expected_failure);
      ( "diagnosticRoundtrip",
        `Assoc
          [
            ("schema", `String "stable-machine-diagnostic-v1");
            ( "status",
              `String
                (if machine_diagnostic_count = 0 then
                   "not-captured-for-payload-kind"
                 else "captured") );
            ("assertionSurface", `String "phase-code-location");
            ("humanMessageAsserted", `Bool false);
            ("observedDiagnosticCount", `Int machine_diagnostic_count);
          ] );
      ( "redaction",
        `Assoc
          [
            ( "privateDataMustBeRedacted",
              `Bool minimized.expected_failure.private_data_must_be_redacted );
            ("privatePayloadsRedacted", `Bool true);
          ] );
      ("modelIds", string_list payload.replay_model_ids);
      ( "canonicalDeclarations",
        `List (List.map declaration_replay_json payload.replay_declarations) );
      ("boundaryPayloads", `List payload.replay_boundary_payloads);
      ("sourceSpans", `List payload.replay_source_spans);
      ("machineDiagnostics", `List payload.replay_machine_diagnostics);
      ("shrinkPath", `List (List.map shrink_step_replay_json result.shrink_path));
      ("payload", payload.replay_payload_json);
      ( "artifactDigests",
        `Assoc (("replayPayload", payload_digest) :: payload.replay_artifact_digests) );
    ]

let generated_invalid_replay_output_dir cfg =
  match cfg.replay_output_dir with
  | Some dir ->
      ensure_dir dir;
      dir
  | None -> make_temp_dir "cabol_generated_invalid_profile_replays"

let write_invalid_replay_file cfg ~property ~output_dir ~replay_index result =
  let json = invalid_replay_json cfg ~property ~replay_index result in
  let minimized = result.Model.minimized_case in
  let filename =
    Printf.sprintf "%03d-%s-%s.json" replay_index
      (sanitize_filename (Model.invalid_profile_family_name minimized.family))
      (sanitize_filename minimized.invalid_case_id)
  in
  let path = Filename.concat output_dir filename in
  write_text_file path (Yojson.Safe.pretty_to_string json ^ "\n");
  (path, json)

let require_json_string label path json =
  match json_string_path json path with
  | Some value -> value
  | None -> failwith (label ^ " expected string at " ^ String.concat "." path)

let require_json_int label path json =
  match json_int_path json path with
  | Some value -> value
  | None -> failwith (label ^ " expected int at " ^ String.concat "." path)

let require_json_list label path json =
  match json_list_path json path with
  | Some value -> value
  | None -> failwith (label ^ " expected list at " ^ String.concat "." path)

let require_json_value label path json =
  match json_path json path with
  | Some value -> value
  | None -> failwith (label ^ " expected value at " ^ String.concat "." path)

let rec assert_private_values_redacted label (json : Yojson.Safe.t) =
  match json with
  | `Assoc fields ->
      let private_payload =
        match List.assoc_opt "privatePayload" fields with
        | Some (`Bool value) -> value
        | _ -> false
      in
      if private_payload then (
        match List.assoc_opt "bytesHex" fields with
        | Some `Null | None -> ()
        | Some _ -> failwith (label ^ " leaked private bytesHex"));
      fields
      |> List.iter (fun (_name, value) -> assert_private_values_redacted label value)
  | `List values -> List.iter (assert_private_values_redacted label) values
  | `Tuple values -> List.iter (assert_private_values_redacted label) values
  | `Variant (_tag, None) -> ()
  | `Variant (_tag, Some value) -> assert_private_values_redacted label value
  | `Null | `Bool _ | `Int _ | `Intlit _ | `Float _ | `String _ -> ()

let replay_phase_of_name = function
  | "input-adapter" -> Cabol_midnight.Input_adapter.Input_adapter
  | "proof-setup" -> Cabol_midnight.Input_adapter.Proof_setup
  | other -> failwith ("not an input-adapter replay phase: " ^ other)

let rec replay_boundary_value_of_json label json =
  match require_json_string label [ "kind" ] json with
  | "integer" ->
      Cabol_midnight.Input_adapter.Integer
        (require_json_int label [ "value" ] json)
  | "bytesHex" ->
      let semantic_domain =
        require_json_string label [ "semanticDomain" ] json
      in
      let byte_length = require_json_int label [ "byteLength" ] json in
      let bytes_hex =
        match json_string_path json [ "bytesHex" ] with
        | Some value -> value
        | None -> bytes_hex "00" byte_length
      in
      if String.equal semantic_domain "field" then
        Cabol_midnight.Input_adapter.Field bytes_hex
      else Cabol_midnight.Input_adapter.Bytes (bytes_of_hex bytes_hex)
  | "mapEntries" ->
      let entries =
        require_json_list label [ "entries" ] json
        |> List.map (fun entry ->
               ( replay_boundary_value_of_json label
                   (require_json_value label [ "key" ] entry),
                 replay_boundary_value_of_json label
                   (require_json_value label [ "value" ] entry) ))
      in
      Cabol_midnight.Input_adapter.MapEntries entries
  | kind -> failwith (label ^ " unsupported replay value kind " ^ kind)

let replay_normalized_name name =
  Cabol_midnight.Input_adapter.normalized_name name

let replay_name_matches supplied source compact =
  Cabol_midnight.Input_adapter.name_matches supplied source compact

let missing_abi_contract label message =
  failwith
    (label ^ " CABOL-GENERATED-REPLAY-MISSING-ABI-CONTRACT: " ^ message)

let find_input_adapter_circuit label abi entry_name =
  match
    Cabol_midnight.Input_adapter.find_adapter_circuit_row abi ~entry_name
  with
  | Some circuit -> circuit
  | None ->
      missing_abi_contract label
        ("inputAdapterContract circuit not found for entry " ^ entry_name)

let require_adapter_section_rows label section circuit =
  match json_list_path circuit [ section ] with
  | Some rows -> rows
  | None ->
      missing_abi_contract label
        ("inputAdapterContract section not found: " ^ section)

let contract_row_matches_name supplied row =
  let source =
    Option.value (json_string_path row [ "sourceName" ]) ~default:""
  in
  let compact =
    Option.value (json_string_path row [ "compactName" ]) ~default:source
  in
  replay_name_matches supplied source compact

let find_named_contract_row label section name rows =
  match List.filter (contract_row_matches_name name) rows with
  | [ row ] -> row
  | [] ->
      missing_abi_contract label
        (Printf.sprintf "inputAdapterContract.%s row not found for %s" section
           name)
  | _ :: _ :: _ ->
      missing_abi_contract label
        (Printf.sprintf "inputAdapterContract.%s row is ambiguous for %s"
           section name)

let find_witness_return_contract_row label abi callback_name =
  match
    Cabol_midnight.Input_adapter.witness_return_boundary_row abi
      ~callback_name
  with
  | Some row -> row
  | None ->
      missing_abi_contract label
        ("inputAdapterContract witness return row not found for callback "
       ^ callback_name)

let generated_replay_input_json ~contract ~circuit ~entry_arguments
    ~ledger_snapshots ~witness_returns =
  `Assoc
    [
      ("format", `String "cabol-midnight-replay-input");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("contract", `String contract);
      ("backendMode", `String "official-direct-zkir");
      ("circuit", `String circuit);
      ("entryArguments", `List entry_arguments);
      ("ledgerSnapshots", `List ledger_snapshots);
      ("witnessReturns", `List witness_returns);
    ]

let generated_replay_input_string json =
  Cabol_midnight.Midnight_ir.pp_json json ^ "\n"

let missing_proof_output_contract label message =
  failwith
    (label ^ " CABOL-GENERATED-PROOF-OUTPUT-MISSING-CONTRACT: " ^ message)

let proof_plan_circuit_rows label abi =
  match json_list_path abi [ "proofPlan"; "circuits" ] with
  | Some rows -> rows
  | None -> missing_proof_output_contract label "proofPlan.circuits missing"

let find_proof_plan_circuit label abi circuit =
  let normalized_circuit = replay_normalized_name circuit in
  match
    proof_plan_circuit_rows label abi
    |> List.filter (fun row ->
           match json_string_path row [ "compactName" ] with
           | Some name ->
               String.equal (replay_normalized_name name) normalized_circuit
           | None -> false)
  with
  | [ row ] -> row
  | [] ->
      missing_proof_output_contract label
        ("proofPlan circuit not found for " ^ circuit)
  | _ :: _ :: _ ->
      missing_proof_output_contract label
        ("proofPlan circuit is ambiguous for " ^ circuit)

let proof_output_local_outputs label circuit_row =
  match json_path circuit_row [ "localProofOutputs" ] with
  | Some (`Assoc _ as outputs) -> outputs
  | Some _ | None ->
      missing_proof_output_contract label "localProofOutputs missing"

let proof_output_boundary_value label row =
  match json_path row [ "boundary" ] with
  | Some (`Assoc _ as boundary) -> boundary
  | Some _ ->
      missing_proof_output_contract label "boundary field is not an object"
  | None -> row

let proof_output_boundary_kind label row =
  match json_string_path row [ "boundaryKind" ] with
  | Some value -> value
  | None -> (
      match json_string_path row [ "returnBoundaryKind" ] with
      | Some value -> value
      | None ->
          let boundary = proof_output_boundary_value label row in
          match json_string_path boundary [ "boundaryKind" ] with
          | Some value -> value
          | None -> (
              match json_string_path boundary [ "returnBoundaryKind" ] with
              | Some value -> value
              | None ->
                  missing_proof_output_contract label
                    "proof output boundary kind missing"))

let proof_output_exact_byte_length row =
  match json_int_path row [ "exactByteLength" ] with
  | Some value -> Some value
  | None -> (
      match json_int_path row [ "returnExactByteLength" ] with
      | Some value -> Some value
      | None -> (
          match json_path row [ "boundary" ] with
          | Some boundary -> (
              match json_int_path boundary [ "exactByteLength" ] with
              | Some value -> Some value
              | None -> json_int_path boundary [ "returnExactByteLength" ])
          | None -> None))

let proof_output_row_is_map row =
  match json_string_path row [ "boundaryKind" ] with
  | Some "map" -> true
  | Some _ | None -> (
      match json_path row [ "mapBoundary" ] with
      | Some `Null | None -> (
          match json_path row [ "boundary" ] with
          | Some boundary -> (
              match json_string_path boundary [ "boundaryKind" ] with
              | Some "map" -> true
              | Some _ | None -> (
                  match json_path boundary [ "mapBoundary" ] with
                  | Some `Null | None -> false
                  | Some _ -> true))
          | None -> false)
      | Some _ -> true)

let proof_output_map_ledger_writes_from_local_outputs local_outputs =
  match json_list_path local_outputs [ "mapLedgerWrites" ] with
  | Some rows -> rows
  | None -> (
      match json_list_path local_outputs [ "ledgerWriteEvents" ] with
      | Some rows ->
          rows
          |> List.filter (fun row ->
                 json_string_path row [ "writeKind" ] = Some "map-insert")
      | None -> [])

let generated_proof_output_circuit_key circuit =
  circuit |> String.lowercase_ascii
  |> String.map (function '-' -> '_' | ch -> ch)

let generated_proof_output_value label scenario ~section ~circuit ~index row =
  let boundary_kind = proof_output_boundary_kind label row in
  let exact_byte_length = proof_output_exact_byte_length row in
  let bytes_by_length ~default =
    match exact_byte_length with
    | Some 64 -> bulletin_message_hex
    | Some 32 -> default
    | Some 5 -> "48454C4C4F"
    | Some _ | None -> default
  in
  match (section, generated_proof_output_circuit_key circuit, boundary_kind) with
  | "returnValue", "commit", "bytes" -> replay_value_bytes_hex base_secret_hex
  | "returnValue", "read_value", "uint" -> replay_value_integer "7"
  | "returnValue", "read_key", "bytes" -> replay_value_bytes_hex base_secret_hex
  | "returnValue", "read_nonce", "uint" -> replay_value_integer "42"
  | "returnValue", "constant_arithmetic", "uint" -> replay_value_integer "3"
  | "returnValue", "choose_logic", "uint" -> replay_value_integer "7"
  | "returnValue", "join_bytes", "bytes" -> replay_value_bytes_hex "4142434445"
  | "returnValue", "join_values", "bytes" ->
      replay_value_bytes_hex "4142434445"
  | "returnValue", "take_tail", "bytes" ->
      replay_value_bytes_hex
        "0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
  | "returnValue", "run", "uint"
    when scenario = Verified_fixed_byte_length_success ->
      replay_value_integer "32"
  | "returnValue", "run", "uint"
    when scenario = Verified_vector_length_success ->
      replay_value_integer "3"
  | "returnValue", "run", "bytes"
    when scenario = Verified_fixed_byte_index_success ->
      replay_value_bytes_hex "02"
  | "returnValue", "run", "bytes"
    when scenario = Verified_vector_index_success ->
      replay_value_bytes_hex
        "202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f"
  | "returnValue", "run", "bytes"
    when scenario = Verified_runtime_string_delimiter_success ->
      replay_value_bytes_hex "4142"
  | "returnValue", "run", "bytes"
    when scenario = Verified_runtime_unstring_delimiter_success ->
      replay_value_bytes_hex "41424344"
  | "returnValue", "run", "bytes"
    when scenario = Verified_runtime_string_pointer_success ->
      replay_value_bytes_hex "5758414251"
  | "returnValue", "run", "bytes"
    when scenario = Verified_runtime_unstring_pointer_success ->
      replay_value_bytes_hex "424344"
  | "returnValue", "run", "bytes"
    when scenario = Verified_inspect_replacing_success ->
      replay_value_bytes_hex "5a425a425a"
  | "returnValue", "run", "bytes"
    when scenario = Verified_inspect_replacing_first_success ->
      replay_value_bytes_hex "5a41414241"
  | "returnValue", "run", "bytes"
    when scenario = Verified_inspect_replacing_leading_success ->
      replay_value_bytes_hex "5a5a5a4241"
  | "returnValue", "run", "uint"
    when scenario = Verified_inspect_tallying_success ->
      replay_value_integer "3"
  | "returnValue", "run", "uint"
    when scenario = Verified_uint64_guarded_increment_success ->
      replay_value_integer "3"
  | "returnValue", "run", "uint"
    when scenario = Verified_uint64_guarded_decrement_success ->
      replay_value_integer "1"
  | "returnValue", "run", "uint"
    when scenario = Verified_uint64_guarded_add_delta_success
         || scenario = Verified_uint64_guarded_reversed_add_delta_success ->
      replay_value_integer "6"
  | "returnValue", "run", "uint"
    when scenario = Verified_uint64_guarded_subtract_delta_success ->
      replay_value_integer "0"
  | "returnValue", "run", ("field" | "uint") -> replay_value_integer "42"
  | "returnValue", "run", "bytes" ->
      replay_value_bytes_hex (bytes_by_length ~default:base_secret_hex)
  | "returnValue", "run", "boolean" ->
      replay_value_boolean
        (match scenario with
        | Verified_boolean_identity_false_success -> false
        | _ -> true)
  | "ledgerWrites", "set_value", "uint" -> replay_value_integer "7"
  | "ledgerWrites", "set_key", "bytes" ->
      replay_value_bytes_hex base_secret_hex
  | "ledgerWrites", ("set_field" | "set_field_selected"), "field" ->
      replay_value_integer "42"
  | "ledgerWrites", "set_flag_selected", "boolean" ->
      replay_value_boolean true
  | "ledgerWrites", "set_key_selected", "bytes" ->
      replay_value_bytes_hex Model.midnight_branch_then_key_hex
  | "ledgerWrites", "post", "bytes" ->
      replay_value_bytes_hex bulletin_author_hex
  | "ledgerWrites", "post_message", "uint" -> replay_value_integer "1"
  | "ledgerWrites", "post_message", "bytes" ->
      replay_value_bytes_hex (bytes_by_length ~default:bulletin_author_hex)
  | "ledgerWrites", "clear_message", "uint" -> replay_value_integer "0"
  | "ledgerWrites", "clear_message", "bytes" ->
      let bytes_hex =
        match exact_byte_length with
        | Some 64 -> bulletin_zero_message_hex
        | Some 32 -> bulletin_zero_author_hex
        | Some n -> repeated_hex "00" n
        | None -> bulletin_zero_author_hex
      in
      replay_value_bytes_hex bytes_hex
  | "mapLedgerWrites.key", "run", "bytes" ->
      replay_value_bytes_hex (bytes_by_length ~default:base_secret_hex)
  | "mapLedgerWrites.key", "run", ("uint" | "field") ->
      replay_value_integer "3"
  | "mapLedgerWrites.value", "run", ("uint" | "field") ->
      replay_value_integer "1"
  | "mapLedgerWrites.value", "run", "bytes" ->
      replay_value_bytes_hex (bytes_by_length ~default:base_secret_hex)
  | _ ->
      missing_proof_output_contract label
        (Printf.sprintf
           "no generated proof-output value for circuit %s section %s row %d kind %s"
           circuit section index boundary_kind)

let generated_ledger_write_output_row label scenario circuit index row =
  let compact_name = require_json_string label [ "compactName" ] row in
  `Assoc
    [
      ("compactName", `String compact_name);
      ( "value",
        generated_proof_output_value label scenario ~section:"ledgerWrites"
          ~circuit ~index row );
    ]

let generated_map_ledger_write_output_row label scenario circuit index row =
  let write_event_id =
    require_json_string label [ "writeEventId" ] row
  in
  let compact_name =
    match json_string_path row [ "compactName" ] with
    | Some value -> value
    | None -> require_json_string label [ "mapName" ] row
  in
  let map_name =
    match json_string_path row [ "mapName" ] with
    | Some value -> value
    | None -> compact_name
  in
  let key_boundary = require_json_value label [ "key" ] row in
  let value_boundary = require_json_value label [ "value" ] row in
  `Assoc
    [
      ("writeEventId", `String write_event_id);
      ("compactName", `String compact_name);
      ("mapName", `String map_name);
      ( "key",
        generated_proof_output_value label scenario
          ~section:"mapLedgerWrites.key" ~circuit ~index key_boundary );
      ( "value",
        generated_proof_output_value label scenario
          ~section:"mapLedgerWrites.value" ~circuit ~index value_boundary );
    ]

let generated_return_value_output label scenario circuit return_value =
  match json_bool_path return_value [ "present" ] with
  | Some true ->
      Some
        (`Assoc
          [
            ( "value",
              generated_proof_output_value label scenario
                ~section:"returnValue" ~circuit ~index:0 return_value );
          ])
  | Some false | None -> None

let generated_proof_output_json_from_abi label scenario abi circuit =
  let circuit_row = find_proof_plan_circuit label abi circuit in
  let local_outputs = proof_output_local_outputs label circuit_row in
  let ledger_writes =
    match json_list_path local_outputs [ "ledgerWrites" ] with
    | Some rows ->
        rows |> List.filter (fun row -> not (proof_output_row_is_map row))
    | None -> []
  in
  let map_ledger_writes =
    proof_output_map_ledger_writes_from_local_outputs local_outputs
  in
  let return_value =
    match json_path local_outputs [ "returnValue" ] with
    | Some (`Assoc _ as row) -> row
    | Some _ | None ->
        missing_proof_output_contract label "returnValue contract missing"
  in
  let ledger_output_rows =
    ledger_writes
    |> List.mapi
         (fun index row ->
           generated_ledger_write_output_row label scenario circuit index row)
  in
  let map_output_rows =
    map_ledger_writes
    |> List.mapi
         (fun index row ->
           generated_map_ledger_write_output_row label scenario circuit index
             row)
  in
  let return_output =
    generated_return_value_output label scenario circuit return_value
  in
  let optional_ledger_writes =
    if ledger_output_rows = [] then []
    else [ ("ledgerWrites", `List ledger_output_rows) ]
  in
  let optional_map_ledger_writes =
    if map_output_rows = [] then []
    else [ ("mapLedgerWrites", `List map_output_rows) ]
  in
  let optional_return =
    match return_output with
    | Some output -> [ ("returnValue", output) ]
    | None -> []
  in
  `Assoc
    ([
       ("circuit", `String circuit);
       ("proof", `String "fake-proof");
     ]
    @ optional_ledger_writes @ optional_map_ledger_writes @ optional_return)

let generated_proof_runner_circuits_for_scenario = function
  | Successful_replay | Verified_success -> [ "commit" ]
  | Verified_disclosed_write_success -> [ "set_value" ]
  | Verified_disclosed_bytes_success -> [ "set_key" ]
  | Verified_disclosed_field_success -> [ "set_field" ]
  | Verified_branch_field_ledger_write_success -> [ "set_field_selected" ]
  | Verified_branch_boolean_ledger_write_success -> [ "set_flag_selected" ]
  | Verified_branch_bytes_ledger_write_success -> [ "set_key_selected" ]
  | Verified_witness_hash_disclose_success -> [ "post" ]
  | Verified_ledger_success -> [ "read_value" ]
  | Verified_ledger_bytes_success -> [ "read_key" ]
  | Verified_ledger_group_leaf_success -> [ "read_nonce" ]
  | Verified_uint64_constant_arithmetic_success -> [ "constant_arithmetic" ]
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success ->
      [ "run" ]
  | Verified_unit_exit_success | Verified_unit_goback_success -> [ "run" ]
  | Verified_string_fixed_byte_concat_success -> [ "join_bytes" ]
  | Verified_constant_bytes_concat_success -> [ "join_values" ]
  | Verified_fixed_byte_slice_success -> [ "take_tail" ]
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success ->
      [ "run" ]
  | Verified_field_identity_success | Verified_byte_identity_success
  | Verified_byte5_identity_success
  | Verified_uint64_identity_success | Verified_byte_constant_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success
  | Verified_map_insert_success ->
      [ "run" ]
  | Verified_boolean_binary_success -> [ "choose_logic" ]
  | Verified_field_equality_success -> [ "run" ]
  | Verified_incomplete_replay_coverage -> [ "post_message" ]
  | Verified_bulletin_bundle_success -> [ "post_message"; "clear_message" ]
  | scenario ->
      failwith
        ("scenario " ^ scenario_name scenario
       ^ " does not use generated proof-output rows")

let proof_runner_emit_json_lines ~proof_output ~verification_output =
  Printf.sprintf
    "  printf '%%s\\n' %s > \"$5\"\n\
     \  printf '%%s\\n' %s > \"$6\"\n\
     \  printf 'proved %%s verified %%s\\n' \"$5\" \"$6\"\n\
     \  exit 0\n"
    (Filename.quote (Yojson.Safe.to_string proof_output))
    (Filename.quote (Yojson.Safe.to_string verification_output))

let proof_runner_case_lines circuit proof_output verification_output =
  Printf.sprintf
    "  if grep -q '\"circuit\"[[:space:]]*:[[:space:]]*\"%s\"' \"$4\"; then\n%s  fi\n"
    circuit
    (proof_runner_emit_json_lines ~proof_output ~verification_output)

let generated_proof_runner_script scenario abi =
  let label = "ABI-derived proof output " ^ scenario_name scenario in
  let outputs =
    generated_proof_runner_circuits_for_scenario scenario
    |> List.map (fun circuit ->
           let proof_output =
             generated_proof_output_json_from_abi label scenario abi circuit
           in
           let verification_output =
             `Assoc [ ("circuit", `String circuit); ("verified", `Bool true) ]
           in
           (circuit, proof_output, verification_output))
  in
  let body =
    match outputs with
    | [ (_circuit, proof_output, verification_output) ] ->
        proof_runner_emit_json_lines ~proof_output ~verification_output
    | _ ->
        outputs
        |> List.map (fun (circuit, proof_output, verification_output) ->
               proof_runner_case_lines circuit proof_output verification_output)
        |> String.concat ""
  in
  "#!/bin/sh\n\
   if [ \"$1\" = \"--fake-version\" ]; then\n\
   \  printf 'fake-midnight-proof-runner 1.0\\n'\n\
   \  exit 0\n\
   fi\n\
   if [ \"$1\" = \"prove-and-verify\" ] && [ -s \"$2\" ] && [ -s \"$3\" ] && [ -s \"$4\" ]; then\n\
   \  mkdir -p \"$(dirname \"$5\")\" \"$(dirname \"$6\")\"\n"
  ^ body
  ^ "fi\n\
     printf 'proof runner replay should not run\\n' >&2\n\
     exit 41\n"

let proof_output_contract_circuit_row label circuit artifact =
  let rows =
    require_json_list label
      [ "officialDirectProofRunner"; "proofRunnerOutputContract"; "circuits" ]
      artifact
  in
  let normalized_circuit = replay_normalized_name circuit in
  match
    rows
    |> List.filter (fun row ->
           match json_string_path row [ "compactName" ] with
           | Some name ->
               String.equal (replay_normalized_name name) normalized_circuit
           | None -> false)
  with
  | [ row ] -> row
  | [] ->
      failwith
        (Printf.sprintf
           "%s expected proofRunnerOutputContract circuit row for %s" label
           circuit)
  | _ :: _ :: _ ->
      failwith
        (Printf.sprintf "%s ambiguous proofRunnerOutputContract rows for %s"
           label circuit)

let proof_output_contract_compact_type label row =
  match json_string_path row [ "compactType" ] with
  | Some value -> value
  | None -> (
      match json_string_path row [ "returnType" ] with
      | Some value -> value
      | None ->
          let boundary = proof_output_boundary_value label row in
          match json_string_path boundary [ "compactType" ] with
          | Some value -> value
          | None -> (
              match json_string_path boundary [ "returnType" ] with
              | Some value -> value
              | None ->
                  failwith
                    (label ^ " proof output contract row missing compact type")))

let proof_output_payload_shape_for_boundary_kind = function
  | "bytes" -> "bytesHex"
  | "uint" | "field" -> "integer"
  | "boolean" -> "boolean"
  | kind -> failwith ("unsupported proof output boundary kind " ^ kind)

let find_redacted_proof_output_row label ~section ~compact_name rows =
  let normalized_name = replay_normalized_name compact_name in
  match
    rows
    |> List.filter (fun row ->
           json_string_path row [ "section" ] = Some section
           &&
           match json_string_path row [ "compactName" ] with
           | Some actual ->
               String.equal (replay_normalized_name actual) normalized_name
           | None -> false)
  with
  | [ row ] -> row
  | [] ->
      failwith
        (Printf.sprintf "%s missing redacted proof-output row %s/%s" label
           section compact_name)
  | _ :: _ :: _ ->
      failwith
        (Printf.sprintf "%s duplicate redacted proof-output row %s/%s" label
           section compact_name)

let assert_redacted_proof_output_row_matches_contract label artifact ~section
    ~compact_name contract_row row =
  let boundary_kind = proof_output_boundary_kind label contract_row in
  let compact_type = proof_output_contract_compact_type label contract_row in
  let payload_shape =
    proof_output_payload_shape_for_boundary_kind boundary_kind
  in
  assert_string [ "section" ] section row;
  assert_string [ "compactName" ] compact_name row;
  assert_string [ "failurePhase" ] "proof-output" row;
  assert_string [ "boundaryKind" ] boundary_kind row;
  assert_string [ "compactType" ] compact_type row;
  assert_string [ "payloadShape" ] payload_shape row;
  assert_bool [ "semanticValueDigestPresent" ] true row;
  assert_bool [ "semanticValueDigestRedacted" ] true row;
  assert_bool [ "payloadRedacted" ] true row;
  if String.equal boundary_kind "field" then
    assert_scalar_field_boundary_metadata
      (section ^ "/" ^ compact_name ^ " proof output artifact")
      artifact

let find_redacted_map_proof_output_row label ~write_event_id rows =
  match
    rows
    |> List.filter (fun row ->
           json_string_path row [ "section" ] = Some "mapLedgerWrites"
           && json_string_path row [ "writeEventId" ] = Some write_event_id)
  with
  | [ row ] -> row
  | [] ->
      failwith
        (Printf.sprintf "%s missing redacted map proof-output row %s" label
           write_event_id)
  | _ :: _ :: _ ->
      failwith
        (Printf.sprintf "%s duplicate redacted map proof-output row %s" label
           write_event_id)

let assert_redacted_map_proof_output_row_matches_contract label contract_row
    row =
  let write_event_id =
    require_json_string label [ "writeEventId" ] contract_row
  in
  let compact_name =
    require_json_string label [ "compactName" ] contract_row
  in
  let map_name = require_json_string label [ "mapName" ] contract_row in
  let assert_digest_match_status path row =
    match json_string_path row path with
    | Some ("matched" | "not-required") -> ()
    | Some actual ->
        failwith
          (Printf.sprintf "%s expected matched or not-required, got %S"
             (String.concat "." path) actual)
    | None ->
        failwith
          (Printf.sprintf "%s expected digest match status"
             (String.concat "." path))
  in
  let key_boundary = require_json_value label [ "key" ] contract_row in
  let value_boundary = require_json_value label [ "value" ] contract_row in
  let key_payload_shape =
    proof_output_payload_shape_for_boundary_kind
      (proof_output_boundary_kind label key_boundary)
  in
  let value_payload_shape =
    proof_output_payload_shape_for_boundary_kind
      (proof_output_boundary_kind label value_boundary)
  in
  assert_string [ "section" ] "mapLedgerWrites" row;
  assert_string [ "writeEventId" ] write_event_id row;
  assert_string [ "compactName" ] compact_name row;
  assert_string [ "mapName" ] map_name row;
  assert_string [ "failurePhase" ] "proof-output" row;
  assert_string [ "proofOutputKind" ] "map-ledger-write" row;
  assert_string [ "outputKind" ] "ledger-write" row;
  assert_string [ "mapWriteOperation" ]
    (require_json_string label [ "mapWriteOperation" ] contract_row)
    row;
  assert_string [ "mapWriteSourceOperation" ]
    (require_json_string label [ "mapWriteSourceOperation" ] contract_row)
    row;
  assert_string [ "mapWriteSemantics" ]
    (require_json_string label [ "mapWriteSemantics" ] contract_row)
    row;
  (match json_bool_path contract_row [ "mapReadModifyWrite" ] with
  | Some expected -> assert_bool [ "mapReadModifyWrite" ] expected row
  | None -> assert_null [ "mapReadModifyWrite" ] row);
  (match json_string_path contract_row [ "mapReadModifyOperator" ] with
  | Some expected -> assert_string [ "mapReadModifyOperator" ] expected row
  | None -> assert_null [ "mapReadModifyOperator" ] row);
  assert_string [ "mapOutputSemanticsStatus" ]
    (require_json_string label [ "mapOutputSemanticsStatus" ] contract_row)
    row;
  assert_string [ "mapLedgerWriteDuplicateKeyPolicy" ]
    "reject-duplicate-normalized-map-output-keys-v1" row;
  assert_bool [ "keyPresent" ] true row;
  assert_bool [ "valuePresent" ] true row;
  assert_bool [ "keyPayloadPresent" ] true row;
  assert_bool [ "valuePayloadPresent" ] true row;
  assert_string [ "keyPayloadShape" ] key_payload_shape row;
  assert_string [ "valuePayloadShape" ] value_payload_shape row;
  assert_bool [ "keySemanticValueDigestPresent" ] true row;
  assert_bool [ "keySemanticValueDigestRedacted" ] true row;
  assert_bool [ "valueSemanticValueDigestPresent" ] true row;
  assert_bool [ "valueSemanticValueDigestRedacted" ] true row;
  assert_digest_match_status [ "keySemanticValueDigestMatchStatus" ] row;
  assert_digest_match_status [ "valueSemanticValueDigestMatchStatus" ] row;
  assert_bool [ "payloadRedacted" ] true row

let assert_map_write_case_metadata label
    (map_case : Generated_model.map_write_proof_output_case) contract_row row =
  let assert_contract_boundary_kind field expected =
    let boundary = require_json_value label [ field ] contract_row in
    let actual = proof_output_boundary_kind label boundary in
    if not (String.equal actual expected) then
      failwith
        (Printf.sprintf "%s expected %s boundary kind %S, got %S" label
           field expected actual)
  in
  assert_string [ "mapWriteOperation" ] map_case.expected_operation
    contract_row;
  assert_string [ "mapWriteOperation" ] map_case.expected_operation row;
  assert_string [ "mapWriteSourceOperation" ]
    map_case.expected_source_operation contract_row;
  assert_string [ "mapWriteSourceOperation" ]
    map_case.expected_source_operation row;
  assert_string [ "mapWriteSemantics" ] map_case.expected_semantics
    contract_row;
  assert_string [ "mapWriteSemantics" ] map_case.expected_semantics row;
  assert_bool [ "mapReadModifyWrite" ] map_case.expected_read_modify
    contract_row;
  assert_bool [ "mapReadModifyWrite" ] map_case.expected_read_modify row;
  assert_string [ "mapOutputSemanticsStatus" ]
    (expected_map_output_semantics_status map_case)
    contract_row;
  assert_string [ "mapOutputSemanticsStatus" ]
    (expected_map_output_semantics_status map_case)
    row;
  (match map_case.expected_operator with
  | Some expected ->
      assert_string [ "mapReadModifyOperator" ] expected contract_row;
      assert_string [ "mapReadModifyOperator" ] expected row;
      assert_string [ "mapReadModifyEvidenceStatus" ]
        "blocked-map-read-modify-evidence-bound-awaiting-official-semantics"
        contract_row;
      assert_string [ "mapReadModifyEvidenceStatus" ]
        "blocked-map-read-modify-evidence-bound-awaiting-official-semantics"
        row;
      assert_string [ "mapReadModifyOldValueStatus" ]
        "blocked-map-read-modify-old-value-bound-to-selected-value-proof-input"
        contract_row;
      assert_string [ "mapReadModifyOldValueStatus" ]
        "blocked-map-read-modify-old-value-bound-to-selected-value-proof-input"
        row;
      assert_string_list [ "mapReadModifyRequiredEvidence" ]
        [
          "mapLookupEvidence";
          "map-lookup-selected-value-proof-input";
          "map-lookup-membership-proof";
          "map-lookup-selected-value-membership-binding";
        ]
        contract_row;
      assert_string_list [ "mapReadModifyRequiredEvidence" ]
        [
          "mapLookupEvidence";
          "map-lookup-selected-value-proof-input";
          "map-lookup-membership-proof";
          "map-lookup-selected-value-membership-binding";
        ]
        row;
      assert_string [ "mapReadModifyEvidenceBindingVersion" ]
        "map-read-modify-lookup-evidence-binding-v1" contract_row;
      assert_string [ "mapReadModifyEvidenceBindingVersion" ]
        "map-read-modify-lookup-evidence-binding-v1" row;
      assert_string [ "mapReadModifyLookupEvidenceStatus" ]
        "synthesized-from-read-modify-map-write-v1" contract_row;
      assert_string [ "mapReadModifyLookupEvidenceStatus" ]
        "synthesized-from-read-modify-map-write-v1" row;
      assert_string [ "mapReadModifyLookupEvidenceKind" ] "ledger-map-lookup"
        contract_row;
      assert_string [ "mapReadModifyLookupEvidenceKind" ] "ledger-map-lookup"
        row;
      assert_string [ "mapReadModifyLookupEvidenceMapName" ]
        (require_json_string label [ "mapName" ] contract_row)
        contract_row;
      assert_string [ "mapReadModifyLookupEvidenceMapName" ]
        (require_json_string label [ "mapName" ] contract_row)
        row;
      assert_non_null [ "mapReadModifyLookupEvidenceSelectedKey" ]
        contract_row;
      assert_non_null [ "mapReadModifyLookupEvidenceSelectedKey" ] row;
      assert_string [ "mapReadModifyOldValueBindingKind" ]
        "map-lookup-selected-value-proof-input" contract_row;
      assert_string [ "mapReadModifyOldValueBindingKind" ]
        "map-lookup-selected-value-proof-input" row;
      assert_string [ "mapReadModifyOldValueSource" ]
        "mapLookupEvidence.selectedValue" contract_row;
      assert_string [ "mapReadModifyOldValueSource" ]
        "mapLookupEvidence.selectedValue" row;
      assert_string [ "mapReadModifyMembershipProofBindingKind" ]
        "map-lookup-membership-proof" contract_row;
      assert_string [ "mapReadModifyMembershipProofBindingKind" ]
        "map-lookup-membership-proof" row;
      assert_string [ "mapReadModifySelectedValueMembershipBindingKind" ]
        "map-lookup-selected-value-membership-binding" contract_row;
      assert_string [ "mapReadModifySelectedValueMembershipBindingKind" ]
        "map-lookup-selected-value-membership-binding" row;
      assert_string [ "mapReadModifyPromotionBlocker" ]
        "blocked-map-output-semantics-not-lowered" contract_row;
      assert_string [ "mapReadModifyPromotionBlocker" ]
        "blocked-map-output-semantics-not-lowered" row;
      assert_string [ "mapReadModifyIrSourceBlocker" ]
        "official-irsource-map-insert-read-modify-semantics-not-lowered"
        contract_row;
      assert_string [ "mapReadModifyIrSourceBlocker" ]
        "official-irsource-map-insert-read-modify-semantics-not-lowered" row
  | None ->
      assert_null_or_absent [ "mapReadModifyOperator" ] contract_row;
      assert_null [ "mapReadModifyOperator" ] row;
      assert_string [ "mapReadModifyEvidenceStatus" ] "not-required"
        contract_row;
      assert_string [ "mapReadModifyEvidenceStatus" ] "not-required" row;
      assert_string [ "mapReadModifyOldValueStatus" ] "not-required"
        contract_row;
      assert_string [ "mapReadModifyOldValueStatus" ] "not-required" row;
      assert_string_list [ "mapReadModifyRequiredEvidence" ] [] contract_row;
      assert_string_list [ "mapReadModifyRequiredEvidence" ] [] row;
      assert_null_or_absent [ "mapReadModifyEvidenceBindingVersion" ]
        contract_row;
      assert_null [ "mapReadModifyEvidenceBindingVersion" ] row;
      assert_string [ "mapReadModifyLookupEvidenceStatus" ] "not-required"
        contract_row;
      assert_string [ "mapReadModifyLookupEvidenceStatus" ] "not-required"
        row;
      assert_null_or_absent [ "mapReadModifyLookupEvidenceKind" ]
        contract_row;
      assert_null [ "mapReadModifyLookupEvidenceKind" ] row;
      assert_null_or_absent [ "mapReadModifyLookupEvidenceMapName" ]
        contract_row;
      assert_null [ "mapReadModifyLookupEvidenceMapName" ] row;
      assert_null_or_absent [ "mapReadModifyLookupEvidenceSelectedKey" ]
        contract_row;
      assert_null [ "mapReadModifyLookupEvidenceSelectedKey" ] row;
      assert_null_or_absent [ "mapReadModifyOldValueBindingKind" ]
        contract_row;
      assert_null [ "mapReadModifyOldValueBindingKind" ] row;
      assert_null_or_absent [ "mapReadModifyOldValueSource" ] contract_row;
      assert_null [ "mapReadModifyOldValueSource" ] row;
      assert_null_or_absent [ "mapReadModifyMembershipProofBindingKind" ]
        contract_row;
      assert_null [ "mapReadModifyMembershipProofBindingKind" ] row;
      assert_null_or_absent
        [ "mapReadModifySelectedValueMembershipBindingKind" ]
        contract_row;
      assert_null [ "mapReadModifySelectedValueMembershipBindingKind" ] row;
      assert_null_or_absent [ "mapReadModifyPromotionBlocker" ] contract_row;
      assert_null [ "mapReadModifyPromotionBlocker" ] row;
      assert_null_or_absent [ "mapReadModifyIrSourceBlocker" ] contract_row;
      assert_null [ "mapReadModifyIrSourceBlocker" ] row);
  assert_contract_boundary_kind "key" map_case.expected_key_boundary_kind;
  assert_contract_boundary_kind "value" map_case.expected_value_boundary_kind;
  assert_string [ "keyPayloadShape" ] map_case.expected_key_payload_shape row;
  assert_string [ "valuePayloadShape" ] map_case.expected_value_payload_shape
    row

let find_top_level_contract_circuit label contract entry_name =
  let rows = require_json_list label [ "circuits" ] contract in
  let wanted = replay_normalized_name entry_name in
  match
    rows
    |> List.filter (fun row ->
           match json_string_path row [ "compactName" ] with
           | Some name -> String.equal (replay_normalized_name name) wanted
           | None -> false)
  with
  | [ row ] -> row
  | [] -> failwith (label ^ " contract circuit not found: " ^ entry_name)
  | _ :: _ :: _ ->
      failwith (label ^ " contract circuit is ambiguous: " ^ entry_name)

let assert_map_write_lookup_evidence_contract label
    (map_case : Generated_model.map_write_proof_output_case) abi
    map_contract_row =
  let assert_no_map_lookup_evidence surface row =
    match json_list_path row [ "mapLookupEvidence" ] with
    | None | Some [] -> ()
    | Some rows ->
        failwith
          (Printf.sprintf "%s %s expected no mapLookupEvidence, got %d" label
             surface (List.length rows))
  in
  let map_name = require_json_string label [ "mapName" ] map_contract_row in
  let selected_key =
    require_json_string label [ "key"; "compact" ] map_contract_row
  in
  let assert_single_evidence_row surface row =
    match json_list_path row [ "mapLookupEvidence" ] with
    | Some [ evidence ] ->
        assert_string [ "mapName" ] map_name evidence;
        assert_string [ "selectedKey"; "compact" ] selected_key evidence;
        assert_string [ "evidenceKind" ] "ledger-map-lookup" evidence;
        assert_string [ "selectedValueVisibility" ] "public-proof-input"
          evidence
    | Some rows ->
        failwith
          (Printf.sprintf "%s %s expected one mapLookupEvidence row, got %d"
             label surface (List.length rows))
    | None -> failwith (label ^ " " ^ surface ^ " missing mapLookupEvidence")
  in
  let adapter_circuit =
    find_input_adapter_circuit label abi map_case.entry_name
  in
  let _required_input_count, proof_runner_input_contract =
    Cabol_midnight.Backend.official_proof_runner_input_contract_json abi
  in
  let input_contract_circuit =
    find_top_level_contract_circuit label proof_runner_input_contract
      map_case.entry_name
  in
  if map_case.expected_read_modify then (
    assert_single_evidence_row "ABI input adapter" adapter_circuit;
    assert_single_evidence_row "proof-runner input contract"
      input_contract_circuit;
    assert_int [ "mapLookupEvidenceCount" ] 1 input_contract_circuit;
    assert_int [ "derivedProofInputCount" ] 5 input_contract_circuit;
    assert_int [ "adapterDerivedProofInputCount" ] 5
      input_contract_circuit)
  else (
    assert_no_map_lookup_evidence "ABI input adapter" adapter_circuit;
    assert_no_map_lookup_evidence "proof-runner input contract"
      input_contract_circuit)

let assert_generated_map_proof_output_case
    (map_case : Generated_model.map_write_proof_output_case) =
  let label = "generated map proof-output rows/" ^ map_case.case_id in
  assert_map_write_proof_output_case_valid label map_case;
  let abi = midnight_abi_json (parse_map_ledger_write_program map_case) in
  let _required_count, ledger_count, map_count, return_count, output_contract =
    Cabol_midnight.Backend.official_proof_runner_output_contract_json abi
  in
  if ledger_count <> 0 || map_count <> 1 || return_count <> 0 then
    failwith
      (Printf.sprintf
         "%s expected scalar/map/return output counts 0/1/0, got %d/%d/%d"
         label ledger_count map_count return_count);
  let proof_output =
    generated_proof_output_json_from_abi label Verified_success abi "run"
  in
  let dir = make_temp_dir "cabol_generated_map_proof_output_rows" in
  let proof_output_path = Filename.concat dir "run.proof.json" in
  write_text_file proof_output_path
    (Yojson.Safe.to_string proof_output ^ "\n");
  let validation, failures =
    Cabol_midnight.Backend.proof_output_validation_json
      ~expected_circuit:"run" ~output_contract ~proof_output:proof_output_path
      ~proof_output_file_failures:[]
  in
  if failures <> [] then
    failwith
      (Printf.sprintf "%s validator failures: %s\n%s" label
         (String.concat ", " failures)
         (Yojson.Safe.pretty_to_string validation));
  assert_string [ "status" ] "proof-output-valid" validation;
  assert_bool [ "structuredLedgerWriteOutputsRequired" ] false validation;
  assert_bool [ "structuredMapLedgerWriteOutputsRequired" ] true validation;
  assert_int [ "expectedLedgerWriteOutputCount" ] 0 validation;
  assert_int [ "observedLedgerWriteOutputCount" ] 0 validation;
  assert_int [ "expectedMapLedgerWriteOutputCount" ] 1 validation;
  assert_int [ "observedMapLedgerWriteOutputCount" ] 1 validation;
  assert_int [ "expectedReturnOutputCount" ] 0 validation;
  assert_int [ "observedReturnOutputCount" ] 0 validation;
  assert_string [ "mapLedgerWriteOutputPolicy" ]
    (expected_map_ledger_write_output_policy map_case)
    validation;
  assert_string [ "mapLedgerWriteDuplicateKeyPolicy" ]
    "reject-duplicate-normalized-map-output-keys-v1" validation;
  assert_int [ "duplicateMapLedgerWriteKeyMapCount" ] 0 validation;
  assert_list_length [ "ledgerWrites" ] 0 validation;
  assert_list_length [ "mapLedgerWrites" ] 1 validation;
  assert_null [ "returnValue" ] validation;
  let circuit_row =
    let rows = require_json_list label [ "circuits" ] output_contract in
    match
      rows
      |> List.filter (fun row ->
             match json_string_path row [ "compactName" ] with
             | Some name ->
                 String.equal (replay_normalized_name name)
                   (replay_normalized_name "run")
             | None -> false)
    with
    | [ row ] -> row
    | [] -> failwith (label ^ " expected proof-output contract row for run")
    | _ :: _ :: _ ->
        failwith (label ^ " ambiguous proof-output contract row for run")
  in
  let map_contract_rows =
    require_json_list label [ "mapLedgerWrites" ] circuit_row
  in
  let map_contract_row =
    match map_contract_rows with
    | [ row ] -> row
    | rows ->
        failwith
          (Printf.sprintf "%s expected one map contract row, got %d" label
             (List.length rows))
  in
  let write_event_id =
    require_json_string label [ "writeEventId" ] map_contract_row
  in
  let redacted_rows =
    require_json_list label [ "mapLedgerWrites" ] validation
  in
  let redacted_row =
    find_redacted_map_proof_output_row label ~write_event_id redacted_rows
  in
  assert_map_write_lookup_evidence_contract label map_case abi map_contract_row;
  assert_redacted_map_proof_output_row_matches_contract label map_contract_row
    redacted_row;
  assert_map_write_case_metadata label map_case map_contract_row redacted_row

let assert_generated_map_proof_output_rows () =
  List.iter assert_generated_map_proof_output_case generated_map_write_cases

let assert_proof_output_validation_matches_contract
    ?(path = [ "proofRunnerOutputValidation" ]) label artifact circuit
    validation_owner =
  let contract_row = proof_output_contract_circuit_row label circuit artifact in
  let _validation = require_json_value label path validation_owner in
  let ledger_writes =
    require_json_list label [ "ledgerWrites" ] contract_row
  in
  let expected_ledger_count =
    require_json_int label [ "ledgerWriteOutputCount" ] contract_row
  in
  let expected_map_count =
    require_json_int label [ "mapLedgerWriteOutputCount" ] contract_row
  in
  let expected_return_count =
    require_json_int label [ "returnOutputCount" ] contract_row
  in
  assert_string (path @ [ "status" ]) "proof-output-valid" validation_owner;
  assert_bool (path @ [ "structuredLedgerWriteOutputsRequired" ])
    (expected_ledger_count > 0) validation_owner;
  assert_bool (path @ [ "structuredMapLedgerWriteOutputsRequired" ])
    (expected_map_count > 0) validation_owner;
  assert_bool (path @ [ "structuredReturnOutputRequired" ])
    (expected_return_count > 0) validation_owner;
  assert_int (path @ [ "expectedLedgerWriteOutputCount" ])
    expected_ledger_count validation_owner;
  assert_int (path @ [ "observedLedgerWriteOutputCount" ])
    expected_ledger_count validation_owner;
  assert_int (path @ [ "expectedMapLedgerWriteOutputCount" ])
    expected_map_count validation_owner;
  assert_int (path @ [ "observedMapLedgerWriteOutputCount" ])
    expected_map_count validation_owner;
  assert_int (path @ [ "expectedReturnOutputCount" ])
    expected_return_count validation_owner;
  assert_int (path @ [ "observedReturnOutputCount" ])
    expected_return_count validation_owner;
  let map_ledger_writes =
    match json_list_path contract_row [ "mapLedgerWrites" ] with
    | Some rows -> rows
    | None when expected_map_count = 0 -> []
    | None ->
        failwith
          (label
         ^ " proof output contract mapLedgerWrites missing despite positive count")
  in
  let redacted_ledger_rows =
    require_json_list label (path @ [ "ledgerWrites" ]) validation_owner
  in
  if List.length ledger_writes <> expected_ledger_count then
    failwith
      (Printf.sprintf
         "%s proof output contract ledgerWrites length %d did not match count %d"
         label (List.length ledger_writes) expected_ledger_count);
  List.iter
    (fun contract_row ->
      let compact_name =
        require_json_string label [ "compactName" ] contract_row
      in
      let row =
        find_redacted_proof_output_row label ~section:"ledgerWrites"
          ~compact_name redacted_ledger_rows
      in
      assert_redacted_proof_output_row_matches_contract label artifact
        ~section:"ledgerWrites" ~compact_name contract_row row)
    ledger_writes;
  if List.length map_ledger_writes <> expected_map_count then
    failwith
      (Printf.sprintf
         "%s proof output contract mapLedgerWrites length %d did not match \
          count %d"
         label (List.length map_ledger_writes) expected_map_count);
  let redacted_map_rows =
    match json_list_path validation_owner (path @ [ "mapLedgerWrites" ]) with
    | Some rows -> rows
    | None when expected_map_count = 0 -> []
    | None ->
        failwith
          (label
         ^ " proof output validation mapLedgerWrites missing despite positive count")
  in
  List.iter
    (fun contract_row ->
      let write_event_id =
        require_json_string label [ "writeEventId" ] contract_row
      in
      let row =
        find_redacted_map_proof_output_row label ~write_event_id
          redacted_map_rows
      in
      assert_redacted_map_proof_output_row_matches_contract label contract_row
        row)
    map_ledger_writes;
  let return_contract =
    require_json_value label [ "returnValue" ] contract_row
  in
  if expected_return_count = 0 then
    assert_null (path @ [ "returnValue" ]) validation_owner
  else
    let return_row =
      require_json_value label (path @ [ "returnValue" ]) validation_owner
    in
    assert_redacted_proof_output_row_matches_contract label artifact
      ~section:"returnValue" ~compact_name:"returnValue" return_contract
      return_row

type abi_boundary_fields = {
  boundary_kind_field : string;
  exact_byte_length_field : string;
  byte_length_policy_field : string;
  minimum_integer_field : string;
}

let ordinary_boundary_fields =
  {
    boundary_kind_field = "boundaryKind";
    exact_byte_length_field = "exactByteLength";
    byte_length_policy_field = "byteLengthPolicy";
    minimum_integer_field = "minimumInteger";
  }

let witness_return_boundary_fields =
  {
    boundary_kind_field = "returnBoundaryKind";
    exact_byte_length_field = "returnExactByteLength";
    byte_length_policy_field = "returnByteLengthPolicy";
    minimum_integer_field = "returnMinimumInteger";
  }

let scenario_input_contract_rows label abi adapter input_rows =
  let adapter_kind = require_json_string label [ "adapterKind" ] adapter in
  match adapter_kind with
  | "entry-arguments" ->
      let entry_name = require_json_string label [ "entryName" ] adapter in
      let circuit = find_input_adapter_circuit label abi entry_name in
      let rows = require_adapter_section_rows label "entryArguments" circuit in
      input_rows
      |> List.map (fun input ->
             let compact_name =
               require_json_string label [ "compactName" ] input
             in
             ( input,
               find_named_contract_row label "entryArguments" compact_name
                 rows ))
  | "ledger-snapshots" ->
      let entry_name = require_json_string label [ "entryName" ] adapter in
      let circuit = find_input_adapter_circuit label abi entry_name in
      let rows = require_adapter_section_rows label "ledgerSnapshots" circuit in
      input_rows
      |> List.map (fun input ->
             let compact_name =
               require_json_string label [ "compactName" ] input
             in
             ( input,
               find_named_contract_row label "ledgerSnapshots" compact_name
                 rows ))
  | "witness-return" ->
      let callback_name =
        require_json_string label [ "callbackName" ] adapter
      in
      let row = find_witness_return_contract_row label abi callback_name in
      assert_bool [ "required" ] true row;
      List.map (fun input -> (input, row)) input_rows
  | other -> failwith (label ^ " unsupported scenario adapter " ^ other)

let assert_abi_value_failure label message =
  failwith
    (label ^ " CABOL-GENERATED-REPLAY-ABI-VALUE-CONTRACT: " ^ message)

let require_boundary_kind label fields row =
  require_json_string label [ fields.boundary_kind_field ] row

let require_exact_byte_length label fields row =
  require_json_int label [ fields.exact_byte_length_field ] row

let optional_byte_length_policy fields row =
  json_string_path row [ fields.byte_length_policy_field ]

let optional_minimum_integer fields row =
  json_int_path row [ fields.minimum_integer_field ]

let assert_bytes_semantic_domain label boundary_kind value =
  let semantic_domain =
    require_json_string label [ "semanticDomain" ] value
  in
  match (boundary_kind, semantic_domain) with
  | "bytes", ("bytes" | "byte-vector") -> ()
  | "field", "field" -> ()
  | _ ->
      assert_abi_value_failure label
        (Printf.sprintf "value domain %s does not match ABI boundary kind %s"
           semantic_domain boundary_kind)

let assert_bytes_length_matches_abi label fields row value expected_code =
  let boundary_kind = require_boundary_kind label fields row in
  assert_bytes_semantic_domain label boundary_kind value;
  let byte_length = require_json_int label [ "byteLength" ] value in
  if String.equal boundary_kind "field" then (
    if byte_length <= 0 then
      assert_abi_value_failure label "field payload must be non-empty")
  else
  let exact = require_exact_byte_length label fields row in
  let policy =
    Option.value (optional_byte_length_policy fields row) ~default:"exact"
  in
  match (expected_code, policy) with
  | "MIDNIGHT-SIZE-001", "exact" ->
      if byte_length = exact then
        assert_abi_value_failure label
          (Printf.sprintf
             "size-failing exact byte payload should differ from ABI length %d"
             exact)
  | "MIDNIGHT-SIZE-001", "max" ->
      if byte_length <= exact then
        assert_abi_value_failure label
          (Printf.sprintf
             "size-failing max byte payload should be wider than ABI maximum %d"
             exact)
  | "MIDNIGHT-SIZE-001", other ->
      assert_abi_value_failure label
        ("unsupported ABI byte length policy " ^ other)
  | _, "exact" ->
      if byte_length <> exact then
        assert_abi_value_failure label
          (Printf.sprintf
             "exact byte payload should use ABI length %d, got %d" exact
             byte_length)
  | _, "max" ->
      if byte_length > exact then
        assert_abi_value_failure label
          (Printf.sprintf "max byte payload should be <= %d, got %d" exact
             byte_length)
  | _, other ->
      assert_abi_value_failure label
        ("unsupported ABI byte length policy " ^ other)

let assert_integer_value_matches_abi label fields row value =
  let boundary_kind = require_boundary_kind label fields row in
  if not (String.equal boundary_kind "uint") then
    assert_abi_value_failure label
      ("integer value does not match ABI boundary kind " ^ boundary_kind);
  let value = require_json_int label [ "value" ] value in
  match optional_minimum_integer fields row with
  | Some minimum when value < minimum ->
      assert_abi_value_failure label
        (Printf.sprintf "integer payload %d below ABI minimum %d" value minimum)
  | Some _ | None -> ()

let abi_value_matches_boundary label fields row value =
  let boundary_kind = require_boundary_kind label fields row in
  match (boundary_kind, require_json_string label [ "kind" ] value) with
  | "bytes", "bytesHex" -> (
      match require_json_string label [ "semanticDomain" ] value with
      | "bytes" | "byte-vector" -> true
      | _ -> false)
  | "field", "bytesHex" ->
      String.equal (require_json_string label [ "semanticDomain" ] value)
        "field"
  | "uint", "integer" -> true
  | "boolean", "boolean" -> true
  | _ -> false

let abi_value_has_size_failure label fields row value =
  match (require_boundary_kind label fields row, json_string_path value [ "kind" ]) with
  | "bytes", Some "bytesHex" ->
      let byte_length = require_json_int label [ "byteLength" ] value in
      let exact = require_exact_byte_length label fields row in
      let policy =
        Option.value (optional_byte_length_policy fields row) ~default:"exact"
      in
      if String.equal policy "exact" then byte_length <> exact
      else if String.equal policy "max" then byte_length > exact
      else false
  | _ -> false

let abi_value_has_range_failure label fields row value =
  match (require_boundary_kind label fields row, json_string_path value [ "kind" ]) with
  | "uint", Some "integer" -> (
      match optional_minimum_integer fields row with
      | Some minimum -> require_json_int label [ "value" ] value < minimum
      | None -> false)
  | "field", Some "bytesHex" -> require_json_int label [ "byteLength" ] value <= 0
  | _ -> false

let abi_value_has_expected_component_failure label fields row value
    expected_code =
  match expected_code with
  | "MIDNIGHT-INPUT-002" ->
      not (abi_value_matches_boundary label fields row value)
  | "MIDNIGHT-SIZE-001" ->
      abi_value_has_size_failure label fields row value
  | "MIDNIGHT-INPUT-003" ->
      abi_value_has_range_failure label fields row value
  | _ -> false

let rec replay_value_fingerprint label value =
  match require_json_string label [ "kind" ] value with
  | "integer" -> "integer:" ^ string_of_int (require_json_int label [ "value" ] value)
  | "bytesHex" -> (
      match json_string_path value [ "bytesHex" ] with
      | Some bytes_hex -> "bytes:" ^ String.lowercase_ascii bytes_hex
      | None ->
          "bytes-digest:"
          ^ require_json_string label [ "payloadDigest" ] value)
  | "mapEntries" ->
      let entries =
        require_json_list label [ "entries" ] value
        |> List.map (fun entry ->
               replay_value_fingerprint label
                 (require_json_value label [ "key" ] entry)
               ^ "=>"
               ^ replay_value_fingerprint label
                   (require_json_value label [ "value" ] entry))
      in
      "map:" ^ String.concat "," entries
  | "vectorElements" ->
      let elements =
        require_json_list label [ "elements" ] value
        |> List.map (replay_value_fingerprint label)
      in
      "vector:" ^ String.concat "," elements
  | kind -> assert_abi_value_failure label ("unsupported value kind " ^ kind)

let has_duplicate_fingerprints values =
  let seen = Hashtbl.create 16 in
  values
  |> List.exists (fun value ->
         if Hashtbl.mem seen value then true
         else (
           Hashtbl.add seen value ();
           false))

let rec assert_value_matches_abi_boundary label fields row value expected_code =
  match require_json_string label [ "kind" ] value with
  | "bytesHex" ->
      assert_bytes_length_matches_abi label fields row value expected_code
  | "integer" -> assert_integer_value_matches_abi label fields row value
  | "mapEntries" ->
      let boundary_kind = require_boundary_kind label fields row in
      if not (String.equal boundary_kind "map") then
        assert_abi_value_failure label
          ("map value does not match ABI boundary kind " ^ boundary_kind);
      let map_boundary = require_json_value label [ "mapBoundary" ] row in
      let key_boundary = require_json_value label [ "key" ] map_boundary in
      let value_boundary = require_json_value label [ "value" ] map_boundary in
      let entries = require_json_list label [ "entries" ] value in
      let key_fingerprints =
        entries
        |> List.map (fun entry ->
               let key = require_json_value label [ "key" ] entry in
               let value = require_json_value label [ "value" ] entry in
               if
                 List.mem expected_code
                   [
                     "MIDNIGHT-INPUT-002";
                     "MIDNIGHT-SIZE-001";
                     "MIDNIGHT-INPUT-003";
                   ]
               then ()
               else (
                 assert_value_matches_abi_boundary label ordinary_boundary_fields
                   key_boundary key expected_code;
                 assert_value_matches_abi_boundary label ordinary_boundary_fields
                   value_boundary value expected_code);
               replay_value_fingerprint label key)
      in
      if
        List.mem expected_code
          [ "MIDNIGHT-INPUT-002"; "MIDNIGHT-SIZE-001"; "MIDNIGHT-INPUT-003" ]
      then
        let has_component_failure =
          entries
          |> List.exists (fun entry ->
                 let key = require_json_value label [ "key" ] entry in
                 let value = require_json_value label [ "value" ] entry in
                 abi_value_has_expected_component_failure label
                   ordinary_boundary_fields key_boundary key expected_code
                 || abi_value_has_expected_component_failure label
                      ordinary_boundary_fields value_boundary value
                      expected_code)
        in
        if not has_component_failure then
          assert_abi_value_failure label
            ("mapEntries scenario did not preserve expected " ^ expected_code
           ^ " component failure");
      if
        String.equal expected_code "MIDNIGHT-INPUT-004"
        && not (has_duplicate_fingerprints key_fingerprints)
      then
        assert_abi_value_failure label
          "duplicate-map-key scenario did not preserve duplicate ABI keys"
  | "vectorElements" ->
      let boundary_kind = require_boundary_kind label fields row in
      if not (String.equal boundary_kind "vector") then
        assert_abi_value_failure label
          ("vector value does not match ABI boundary kind " ^ boundary_kind);
      let expected_count = require_json_int label [ "occursCount" ] row in
      let elements = require_json_list label [ "elements" ] value in
      if List.length elements <> expected_count then
        assert_abi_value_failure label
          (Printf.sprintf
             "vectorElements expected %d elements from ABI, got %d"
             expected_count (List.length elements));
      let element_kind =
        require_json_string label [ "vectorElementKind" ] row
      in
      let element_type =
        require_json_string label [ "vectorElementType" ] row
      in
      begin
        match (element_kind, element_type) with
        | "bytes", "Bytes<32>" ->
            List.iter
              (fun element ->
                if
                  not
                    (String.equal
                       (require_json_string label [ "kind" ] element)
                       "bytesHex")
                then
                  assert_abi_value_failure label
                    "Vector<Bytes<32>> element must be bytesHex";
                let byte_length =
                  require_json_int label [ "byteLength" ] element
                in
                if byte_length <> 32 then
                  assert_abi_value_failure label
                    (Printf.sprintf
                       "Vector<Bytes<32>> element expected 32 bytes, got %d"
                       byte_length))
              elements
        | _ ->
            assert_abi_value_failure label
              (Printf.sprintf
                 "unsupported generated vector element ABI %s/%s"
                 element_kind element_type)
      end
  | kind -> assert_abi_value_failure label ("unsupported value kind " ^ kind)

let assert_scenario_values_follow_abi label adapter_kind expected_code
    contract_rows =
  contract_rows
  |> List.iter (fun (input, row) ->
         let value = require_json_value label [ "value" ] input in
         let fields =
           if String.equal adapter_kind "witness-return" then (
             assert_bool [ "privatePayload" ] true value;
             assert_bool [ "bytesHexRedacted" ] true value;
             witness_return_boundary_fields)
           else ordinary_boundary_fields
         in
         assert_value_matches_abi_boundary label fields row value expected_code);
  if
    String.equal expected_code "MIDNIGHT-INPUT-004"
    && not (String.equal adapter_kind "witness-return")
  then
    let normalized_names =
      contract_rows
      |> List.map (fun (input, _row) ->
             require_json_string label [ "compactName" ] input
             |> replay_normalized_name)
    in
    let duplicate_names = has_duplicate_fingerprints normalized_names in
    let duplicate_maps =
      contract_rows
      |> List.exists (fun (input, _row) ->
             let value = require_json_value label [ "value" ] input in
             match json_string_path value [ "kind" ] with
             | Some "mapEntries" ->
                 let entries = require_json_list label [ "entries" ] value in
                 entries
                 |> List.map (fun entry ->
                        replay_value_fingerprint label
                          (require_json_value label [ "key" ] entry))
                 |> has_duplicate_fingerprints
             | _ -> false)
    in
    if not (duplicate_names || duplicate_maps) then
      assert_abi_value_failure label
        "duplicate-boundary scenario did not preserve an ABI duplicate"

let generated_map_replay_input ?entries replay_case =
  Model.map_boundary_replay_input ?entries replay_case

let generated_map_replay_scenario ?expected_outcome replay_case input =
  Model.map_boundary_replay_scenario ?expected_outcome replay_case input

let duplicate_entries_for_map_replay replay_case =
  match replay_case.Model.replay_entries with
  | first :: second :: _ ->
      [
        first;
        {
          second with
          Model.map_entry_id =
            "model:map-entry:midnight:map-replay:"
            ^ replay_case.Model.replay_case_id ^ ":duplicate";
          key = first.Model.key;
        };
      ]
  | _ ->
      failwith
        ("generated map replay case needs at least two entries: "
       ^ replay_case.Model.replay_case_id)

let assert_no_phased_diagnostics label diagnostics =
  match diagnostics with
  | [] -> ()
  | _ :: _ ->
      let codes =
        diagnostics
        |> List.map (fun { Cabol_midnight.Input_adapter.diagnostic; _ } ->
               diagnostic.Cabol_midnight.Midnight_ir.code)
        |> String.concat ", "
      in
      failwith (label ^ " expected no input-adapter diagnostics, got " ^ codes)

let map_component_wrong_domain_model_value replay_case component kind =
  let value_id =
    "model:value:midnight:map-replay:" ^ replay_case.Model.replay_case_id
    ^ ":" ^ component ^ ":wrong-domain"
  in
  match kind with
  | "bytes" -> Model.Scenario_integer { value_id; value = 7 }
  | "uint" ->
      Model.Scenario_bytes_hex
        {
          value_id;
          bytes_hex = map_replay_hex "75" 32;
          semantic_domain = Model.Domain_byte_vector;
          private_payload = false;
        }
  | "field" ->
      Model.Scenario_bytes_hex
        {
          value_id;
          bytes_hex = map_replay_hex "66" 32;
          semantic_domain = Model.Domain_byte_vector;
          private_payload = false;
        }
  | kind -> failwith ("unsupported map component boundary kind " ^ kind)

let map_component_short_bytes_model_value label replay_case component boundary
    =
  match require_boundary_kind label ordinary_boundary_fields boundary with
  | "bytes" ->
      let exact =
        require_exact_byte_length label ordinary_boundary_fields boundary
      in
      Some
        (Model.Scenario_bytes_hex
           {
             value_id =
               "model:value:midnight:map-replay:"
               ^ replay_case.Model.replay_case_id ^ ":" ^ component
               ^ ":short-bytes";
             bytes_hex = map_replay_hex "73" (max 0 (exact - 1));
             semantic_domain = Model.Domain_byte_vector;
             private_payload = false;
           })
  | "uint" | "field" -> None
  | kind -> failwith ("unsupported map component boundary kind " ^ kind)

let map_component_range_model_value replay_case component kind =
  let value_id =
    "model:value:midnight:map-replay:" ^ replay_case.Model.replay_case_id
    ^ ":" ^ component ^ ":bad-range"
  in
  match kind with
  | "uint" -> Some (Model.Scenario_integer { value_id; value = -1 })
  | "field" ->
      Some
        (Model.Scenario_bytes_hex
           {
             value_id;
             bytes_hex = "";
             semantic_domain = Model.Domain_field;
             private_payload = false;
           })
  | "bytes" -> None
  | kind -> failwith ("unsupported map component boundary kind " ^ kind)

let generated_map_boundary_failure_scenario ~replay_case ~case_name
    ~expected_code entries =
  let failure =
    {
      Model.failure_id =
        "model:failure:midnight:map-replay:"
        ^ replay_case.Model.replay_case_id
        ^ ":" ^ case_name;
      phase = Model.Phase_input_adapter;
      diagnostic_code = expected_code;
      source_construct =
        "generated map replay " ^ case_name ^ " for "
        ^ replay_case.Model.replay_map_source_name;
      private_data_must_be_redacted = false;
    }
  in
  let input = generated_map_replay_input replay_case ~entries in
  generated_map_replay_scenario replay_case input
    ~expected_outcome:(Model.Expect_failure failure)

let assert_generated_map_boundary_scenario_failure ~label ~abi ~entry_name
    ~map_name ~replay_case ~case_name ~expected_code entries =
  let scenario =
    generated_map_boundary_failure_scenario ~replay_case ~case_name
      ~expected_code entries
  in
  let input =
    match scenario.inputs with
    | [ input ] -> input
    | _ -> failwith (label ^ " generated map failure expected one input")
  in
  let scenario_label = label ^ " " ^ case_name in
  assert_scenario_valid scenario_label scenario;
  assert_expected_failure scenario_label "input-adapter" expected_code
    scenario.expected_outcome;
  let replay_value = scenario_value_replay_json input.value in
  assert_string [ "kind" ] "mapEntries" replay_value;
  assert_int [ "mapEntryCount" ] (List.length entries) replay_value;
  let supplied =
    [ (map_name, replay_boundary_value_of_json scenario_label replay_value) ]
  in
  let diagnostics =
    Cabol_midnight.Input_adapter.validate_ledger_snapshots_from_abi_with_phase
      abi ~entry_name supplied
  in
  assert_has_phased_diagnostic scenario_label
    Cabol_midnight.Input_adapter.Input_adapter expected_code diagnostics

let assert_generated_map_boundary_invalid_components ~label ~abi ~entry_name
    ~map_name ~replay_case ~key_boundary ~value_boundary =
  match replay_case.Model.replay_entries with
  | [] -> failwith (label ^ " expected at least one generated map entry")
  | first :: remaining ->
      let key_kind =
        require_boundary_kind label ordinary_boundary_fields key_boundary
      in
      let value_kind =
        require_boundary_kind label ordinary_boundary_fields value_boundary
      in
      let invalid_key_entries invalid_key =
        { first with key = invalid_key } :: remaining
      in
      let invalid_value_entries invalid_value =
        { first with value = invalid_value } :: remaining
      in
      assert_generated_map_boundary_scenario_failure ~label ~abi ~entry_name
        ~map_name ~replay_case ~case_name:"wrong-key-domain"
        ~expected_code:"MIDNIGHT-INPUT-002"
        (invalid_key_entries
           (map_component_wrong_domain_model_value replay_case "key" key_kind));
      assert_generated_map_boundary_scenario_failure ~label ~abi ~entry_name
        ~map_name ~replay_case ~case_name:"wrong-value-domain"
        ~expected_code:"MIDNIGHT-INPUT-002"
        (invalid_value_entries
           (map_component_wrong_domain_model_value replay_case "value"
              value_kind));
      (match
         map_component_short_bytes_model_value label replay_case "key"
           key_boundary
       with
      | Some invalid_key ->
          assert_generated_map_boundary_scenario_failure ~label ~abi
            ~entry_name ~map_name ~replay_case ~case_name:"short-key-bytes"
            ~expected_code:"MIDNIGHT-SIZE-001"
            (invalid_key_entries invalid_key)
      | None -> ());
      (match
         map_component_short_bytes_model_value label replay_case "value"
           value_boundary
       with
      | Some invalid_value ->
          assert_generated_map_boundary_scenario_failure ~label ~abi
            ~entry_name ~map_name ~replay_case ~case_name:"short-value-bytes"
            ~expected_code:"MIDNIGHT-SIZE-001"
            (invalid_value_entries invalid_value)
      | None -> ());
      (match map_component_range_model_value replay_case "key" key_kind with
      | Some invalid_key ->
          assert_generated_map_boundary_scenario_failure ~label ~abi
            ~entry_name ~map_name ~replay_case ~case_name:"bad-key-range"
            ~expected_code:"MIDNIGHT-INPUT-003"
            (invalid_key_entries invalid_key)
      | None -> ());
      (match map_component_range_model_value replay_case "value" value_kind with
      | Some invalid_value ->
          assert_generated_map_boundary_scenario_failure ~label ~abi
            ~entry_name ~map_name ~replay_case ~case_name:"bad-value-range"
            ~expected_code:"MIDNIGHT-INPUT-003"
            (invalid_value_entries invalid_value)
      | None -> ())

let generated_map_boundary_invalid_scenarios replay_case =
  let label =
    "generated map boundary replay " ^ replay_case.Model.replay_case_id
  in
  let abi = midnight_abi_json (parse_map_replay_lookup_program replay_case) in
  let circuit =
    find_input_adapter_circuit label abi replay_case.Model.replay_entry_name
  in
  let ledger_rows = require_adapter_section_rows label "ledgerSnapshots" circuit in
  let row =
    find_named_contract_row label "ledgerSnapshots"
      replay_case.Model.replay_map_compact_name ledger_rows
  in
  let map_boundary = require_json_value label [ "mapBoundary" ] row in
  let key_boundary = require_json_value label [ "key" ] map_boundary in
  let value_boundary = require_json_value label [ "value" ] map_boundary in
  match replay_case.Model.replay_entries with
  | [] -> failwith (label ^ " expected at least one generated map entry")
  | first :: remaining ->
      let key_kind =
        require_boundary_kind label ordinary_boundary_fields key_boundary
      in
      let value_kind =
        require_boundary_kind label ordinary_boundary_fields value_boundary
      in
      let invalid_key_entries invalid_key =
        { first with key = invalid_key } :: remaining
      in
      let invalid_value_entries invalid_value =
        { first with value = invalid_value } :: remaining
      in
      let scenario case_name expected_code entries =
        generated_map_boundary_failure_scenario ~replay_case ~case_name
          ~expected_code entries
      in
      let required =
        [
          scenario "wrong-key-domain" "MIDNIGHT-INPUT-002"
            (invalid_key_entries
               (map_component_wrong_domain_model_value replay_case "key"
                  key_kind));
          scenario "wrong-value-domain" "MIDNIGHT-INPUT-002"
            (invalid_value_entries
               (map_component_wrong_domain_model_value replay_case "value"
                  value_kind));
          scenario "duplicate-key" "MIDNIGHT-INPUT-004"
            (duplicate_entries_for_map_replay replay_case);
        ]
      in
      let optional =
        [
          (match
             map_component_short_bytes_model_value label replay_case "key"
               key_boundary
           with
          | Some invalid_key ->
              Some
                (invalid_key_entries invalid_key, "short-key-bytes",
                 "MIDNIGHT-SIZE-001")
          | None -> None);
          (match
             map_component_short_bytes_model_value label replay_case "value"
               value_boundary
           with
          | Some invalid_value ->
              Some
                (invalid_value_entries invalid_value, "short-value-bytes",
                 "MIDNIGHT-SIZE-001")
          | None -> None);
          (match map_component_range_model_value replay_case "key" key_kind with
          | Some invalid_key ->
              Some
                (invalid_key_entries invalid_key, "bad-key-range",
                 "MIDNIGHT-INPUT-003")
          | None -> None);
          (match
             map_component_range_model_value replay_case "value" value_kind
           with
          | Some invalid_value ->
              Some
                (invalid_value_entries invalid_value, "bad-value-range",
                 "MIDNIGHT-INPUT-003")
          | None -> None);
        ]
        |> List.filter_map (fun item ->
               match item with
               | None -> None
               | Some (entries, case_name, expected_code) ->
                   Some (scenario case_name expected_code entries))
      in
      required @ optional

let assert_generated_map_boundary_replay_case replay_case =
  let label =
    "generated map boundary replay " ^ replay_case.Model.replay_case_id
  in
  let abi = midnight_abi_json (parse_map_replay_lookup_program replay_case) in
  let circuit =
    find_input_adapter_circuit label abi replay_case.Model.replay_entry_name
  in
  let ledger_rows = require_adapter_section_rows label "ledgerSnapshots" circuit in
  let row =
    find_named_contract_row label "ledgerSnapshots"
      replay_case.Model.replay_map_compact_name ledger_rows
  in
  if not (String.equal (require_boundary_kind label ordinary_boundary_fields row) "map")
  then assert_abi_value_failure label "ledger snapshot row is not a map boundary";
  let map_boundary = require_json_value label [ "mapBoundary" ] row in
  let key_boundary = require_json_value label [ "key" ] map_boundary in
  let value_boundary = require_json_value label [ "value" ] map_boundary in
  if
    not
      (String.equal
         (require_boundary_kind label ordinary_boundary_fields key_boundary)
         replay_case.Model.expected_key_boundary_kind)
  then
    assert_abi_value_failure label "ABI map key boundary kind changed";
  if
    not
      (String.equal
         (require_boundary_kind label ordinary_boundary_fields value_boundary)
         replay_case.Model.expected_value_boundary_kind)
  then
    assert_abi_value_failure label "ABI map value boundary kind changed";
  let input = generated_map_replay_input replay_case in
  assert_scenario_valid label
    (generated_map_replay_scenario replay_case input);
  let value =
    abi_derived_map_entries_value_json ~label ~expected_code:"" input row
  in
  assert_value_matches_abi_boundary label ordinary_boundary_fields row value "";
  if require_json_int label [ "mapEntryCount" ] value <> 2 then
    failwith (label ^ " expected a two-entry generated map replay value");
  let supplied =
    [
      ( replay_case.Model.replay_map_compact_name,
        replay_boundary_value_of_json label value );
    ]
  in
  Cabol_midnight.Input_adapter.validate_ledger_snapshots_from_abi_with_phase
    abi ~entry_name:replay_case.Model.replay_entry_name supplied
  |> assert_no_phased_diagnostics label;
  assert_generated_map_boundary_invalid_components ~label ~abi
    ~entry_name:replay_case.Model.replay_entry_name
    ~map_name:replay_case.Model.replay_map_compact_name ~replay_case
    ~key_boundary ~value_boundary;
  assert_generated_map_boundary_scenario_failure ~label ~abi
    ~entry_name:replay_case.Model.replay_entry_name
    ~map_name:replay_case.Model.replay_map_compact_name ~replay_case
    ~case_name:"duplicate-key" ~expected_code:"MIDNIGHT-INPUT-004"
    (duplicate_entries_for_map_replay replay_case)

let assert_generated_map_boundary_replay_cases () =
  List.iter assert_generated_map_boundary_replay_case generated_map_replay_cases

let assert_machine_diagnostic_row_shape label ~expected_phase
    ~expected_code diagnostic =
  assert_string [ "phase" ] expected_phase diagnostic;
  let code = require_json_string label [ "code" ] diagnostic in
  if String.trim code = "" then
    failwith (label ^ " machine diagnostic code must be non-empty");
  assert_non_null [ "location" ] diagnostic;
  let location_kind =
    require_json_string label [ "locationKind" ] diagnostic
  in
  if String.trim location_kind = "" then
    failwith (label ^ " machine diagnostic locationKind must be non-empty");
  if String.equal code expected_code then ()
  else
    failwith
      (Printf.sprintf "%s expected machine diagnostic code %s, got %s"
         label expected_code code)

let assert_machine_diagnostic_roundtrip label json regenerated =
  assert_string [ "diagnosticRoundtrip"; "status" ] "captured" json;
  let persisted = require_json_list label [ "machineDiagnostics" ] json in
  if persisted = [] then
    failwith (label ^ " replay must persist machine diagnostics");
  let expected_phase =
    require_json_string label [ "expectedFailure"; "phase" ] json
  in
  let expected_code =
    require_json_string label [ "expectedFailure"; "code" ] json
  in
  persisted
  |> List.iter
       (assert_machine_diagnostic_row_shape label ~expected_phase
          ~expected_code);
  if persisted <> regenerated then
    failwith
      (Printf.sprintf
         "%s machine diagnostics changed on replay:\nexpected %s\n\
          got %s"
         label (Yojson.Safe.pretty_to_string (`List persisted))
         (Yojson.Safe.pretty_to_string (`List regenerated)))

let scenario_machine_diagnostics_from_replay_json label json payload =
  let failure =
    {
      Model.failure_id = "replay:" ^ label ^ ":expected-failure";
      phase =
        (match require_json_string label [ "expectedFailure"; "phase" ] json with
        | "input-adapter" -> Model.Phase_input_adapter
        | "proof-setup" -> Model.Phase_proof_setup
        | "proof-output" -> Model.Phase_proof_output
        | "compile" -> Model.Phase_compile
        | "artifact-lifecycle" -> Model.Phase_artifact_lifecycle
        | other -> failwith (label ^ " unsupported expected phase " ^ other));
      diagnostic_code =
        require_json_string label [ "expectedFailure"; "code" ] json;
      source_construct =
        require_json_string label [ "expectedFailure"; "sourceConstruct" ] json;
      private_data_must_be_redacted =
        Option.value
          (json_bool_path json [ "expectedFailure"; "privateDataMustBeRedacted" ])
          ~default:false;
    }
  in
  scenario_machine_diagnostics_from_payload_json label failure payload

let direct_emitter_machine_diagnostics_from_replay_json label json payload =
  let phase = require_json_string label [ "expectedFailure"; "phase" ] json in
  let code = require_json_string label [ "expectedFailure"; "code" ] json in
  let source_construct =
    require_json_string label [ "expectedFailure"; "sourceConstruct" ] json
  in
  let source_encoder_input =
    require_json_string label [ "sourceEncoderInput" ] payload
  in
  [
    non_source_machine_diagnostic_json ~phase ~layer:"direct-emitter" ~code
      ~location_kind:"artifact-json"
      ~location:
        (`Assoc
          [
            ("kind", `String "artifact-json");
            ("artifact", `String source_encoder_input);
            ( "contractName",
              `String (require_json_string label [ "contractName" ] payload) );
            ( "circuitName",
              `String (require_json_string label [ "circuitName" ] payload) );
            ( "caseName",
              `String (require_json_string label [ "caseName" ] payload) );
            ( "jsonPointer",
              `String "/officialEmitterValidation/issueReasons" );
          ])
      ~source_construct;
  ]

let map_abi_contract_machine_diagnostics_from_replay_json label json payload =
  let phase = require_json_string label [ "expectedFailure"; "phase" ] json in
  let code = require_json_string label [ "expectedFailure"; "code" ] json in
  let source_construct =
    require_json_string label [ "expectedFailure"; "sourceConstruct" ] json
  in
  [
    non_source_machine_diagnostic_json ~phase ~layer:"input-adapter" ~code
      ~location_kind:"map-abi-contract"
      ~location:
        (`Assoc
          [
            ("kind", `String "map-abi-contract");
            ( "abiFixture",
              `String (require_json_string label [ "abiFixture" ] payload) );
            ( "contractName",
              `String (require_json_string label [ "contractName" ] payload) );
            ( "circuitName",
              `String (require_json_string label [ "circuitName" ] payload) );
            ( "mapName",
              `String (require_json_string label [ "mapName" ] payload) );
            ( "contractField",
              `String (require_json_string label [ "contractField" ] payload) );
            ( "nestedField",
              `String (require_json_string label [ "nestedField" ] payload) );
            ( "mutationKind",
              `String (require_json_string label [ "mutationKind" ] payload) );
          ])
      ~source_construct;
  ]

let map_proof_spoof_machine_diagnostics_from_replay_json label json payload =
  let phase = require_json_string label [ "expectedFailure"; "phase" ] json in
  let code = require_json_string label [ "expectedFailure"; "code" ] json in
  let source_construct =
    require_json_string label [ "expectedFailure"; "sourceConstruct" ] json
  in
  [
    non_source_machine_diagnostic_json ~phase ~layer:"input-adapter" ~code
      ~location_kind:"map-proof-spoof"
      ~location:
        (`Assoc
          [
            ("kind", `String "map-proof-spoof");
            ( "abiFixture",
              `String (require_json_string label [ "abiFixture" ] payload) );
            ( "contractName",
              `String (require_json_string label [ "contractName" ] payload) );
            ( "circuitName",
              `String (require_json_string label [ "circuitName" ] payload) );
            ( "mapName",
              `String (require_json_string label [ "mapName" ] payload) );
            ( "expectedSection",
              `String (require_json_string label [ "expectedSection" ] payload) );
            ( "expectedField",
              `String (require_json_string label [ "expectedField" ] payload) );
            ( "caseName",
              `String (require_json_string label [ "caseName" ] payload) );
          ])
      ~source_construct;
  ]

let map_lookup_fail_closed_machine_diagnostics_from_replay_json label json
    payload =
  let phase = require_json_string label [ "expectedFailure"; "phase" ] json in
  let code = require_json_string label [ "expectedFailure"; "code" ] json in
  let source_construct =
    require_json_string label [ "expectedFailure"; "sourceConstruct" ] json
  in
  [
    non_source_machine_diagnostic_json ~phase ~layer:"input-adapter" ~code
      ~location_kind:"map-lookup-fail-closed"
      ~location:
        (`Assoc
          [
            ("kind", `String "map-lookup-fail-closed");
            ( "abiFixture",
              `String (require_json_string label [ "abiFixture" ] payload) );
            ( "contractName",
              `String (require_json_string label [ "contractName" ] payload) );
            ( "circuitName",
              `String (require_json_string label [ "circuitName" ] payload) );
            ( "mapName",
              `String (require_json_string label [ "mapName" ] payload) );
            ( "selectedKeyCompactName",
              `String
                (require_json_string label [ "selectedKeyCompactName" ] payload)
            );
            ( "caseName",
              `String (require_json_string label [ "caseName" ] payload) );
          ])
      ~source_construct;
  ]

let map_proof_output_machine_diagnostics_from_replay_json label json payload =
  let phase = require_json_string label [ "expectedFailure"; "phase" ] json in
  let code = require_json_string label [ "expectedFailure"; "code" ] json in
  let source_construct =
    require_json_string label [ "expectedFailure"; "sourceConstruct" ] json
  in
  [
    non_source_machine_diagnostic_json ~phase ~layer:"proof-output" ~code
      ~location_kind:"map-proof-output"
      ~location:
        (`Assoc
          [
            ("kind", `String "map-proof-output");
            ( "abiFixture",
              `String (require_json_string label [ "abiFixture" ] payload) );
            ( "contractName",
              `String (require_json_string label [ "contractName" ] payload) );
            ( "circuitName",
              `String (require_json_string label [ "circuitName" ] payload) );
            ( "mapName",
              `String (require_json_string label [ "mapName" ] payload) );
            ( "caseName",
              `String (require_json_string label [ "caseName" ] payload) );
          ])
      ~source_construct;
  ]

let map_proof_output_expected_failure_fragment fixture expected_code =
  let suffix =
    match fixture.Model.map_proof_output_case with
    | Model.Map_proof_output_missing_section -> "mapLedgerWrites"
    | Model.Map_proof_output_missing_event ->
        "mapLedgerWrites:ledger-write-event:balances:2"
    | Model.Map_proof_output_missing_write_event_id ->
        "mapLedgerWrites:balances"
    | Model.Map_proof_output_duplicate_write_event_id ->
        "mapLedgerWrites:ledger_write_event:balances:1"
    | Model.Map_proof_output_missing_key ->
        "mapLedgerWrites:ledger-write-event:balances:1.key"
    | Model.Map_proof_output_missing_value ->
        "mapLedgerWrites:ledger-write-event:balances:1.value"
    | Model.Map_proof_output_numeric_value ->
        "mapLedgerWrites:ledger-write-event:balances:1.value"
    | Model.Map_proof_output_duplicate_normalized_key ->
        "mapLedgerWrites:" ^ fixture.Model.map_name
  in
  expected_code ^ ":proof-output:" ^ suffix

let map_proof_output_expected_observed_count fixture =
  match fixture.Model.map_proof_output_case with
  | Model.Map_proof_output_missing_section -> 0
  | Model.Map_proof_output_missing_event -> 1
  | Model.Map_proof_output_missing_write_event_id
  | Model.Map_proof_output_duplicate_write_event_id
  | Model.Map_proof_output_missing_key
  | Model.Map_proof_output_missing_value
  | Model.Map_proof_output_numeric_value
  | Model.Map_proof_output_duplicate_normalized_key ->
      2

let map_proof_output_expected_duplicate_key_count fixture =
  match fixture.Model.map_proof_output_case with
  | Model.Map_proof_output_duplicate_normalized_key -> 1
  | Model.Map_proof_output_missing_section
  | Model.Map_proof_output_missing_event
  | Model.Map_proof_output_missing_write_event_id
  | Model.Map_proof_output_duplicate_write_event_id
  | Model.Map_proof_output_missing_key
  | Model.Map_proof_output_missing_value
  | Model.Map_proof_output_numeric_value ->
      0

let source_replay_filename label payload =
  require_json_string label [ "contractName" ] payload
  ^ ".invalid.generated.cabol"

let source_machine_diagnostic_json_for_parse_error ~phase ~source
    ~source_construct error =
  let code =
    match error.Cabol_parser.Parse.diagnostic_code with
    | Some code -> code
    | None -> "<missing-parser-code>"
  in
  source_machine_diagnostic_json_from_fields ~phase ~layer:"parser" ~code
    ~source_span:(source_span_of_parse_error error)
    ~source_construct
    ~source_construct_present:
      (source_construct_present source source_construct)

let source_machine_diagnostic_json_for_midnight_diagnostic ~phase ~source
    ~source_construct (diagnostic : Cabol_midnight.Midnight_ir.diagnostic) =
  source_machine_diagnostic_json_from_fields ~phase ~layer:"lowerer"
    ~code:diagnostic.code
    ~source_span:(source_span_of_midnight_diagnostic diagnostic)
    ~source_construct
    ~source_construct_present:
      (source_construct_present source source_construct)

let source_machine_diagnostic_json_for_validation_error ~phase ~source
    ~source_construct (error : Cabol_validation.Validator.validation_error) =
  source_machine_diagnostic_json_from_fields ~phase ~layer:"validation"
    ~code:error.code
    ~source_span:(source_span_of_validation_error error)
    ~source_construct
    ~source_construct_present:
      (source_construct_present source source_construct)

let rerun_source_machine_diagnostics label payload ~expected_phase
    ~expected_code ~source_construct ~replay_kind source =
  let filename = source_replay_filename label payload in
  match Cabol_parser.Parse.parse_string ~filename source with
  | Cabol_parser.Parse.Error error ->
      if not (String.equal replay_kind "parser") then
        failwith
          (Printf.sprintf
             "%s source replay failed in parser, expected %s" label
             replay_kind);
      assert_parse_diagnostic_code label expected_code error;
      [
        source_machine_diagnostic_json_for_parse_error ~phase:expected_phase
          ~source ~source_construct error;
      ]
  | Cabol_parser.Parse.Ok parsed ->
      if
        (not (String.equal replay_kind "lowerer"))
        && not (String.equal replay_kind "validation")
      then
        failwith (label ^ " source replay parsed, expected parser failure");
      if String.equal replay_kind "validation" then
        match Cabol_validation.Validator.validate_program parsed with
        | Cabol_validation.Validator.Valid ->
            failwith (label ^ " source replay passed validation")
        | Cabol_validation.Validator.Invalid errors ->
            [
              find_validation_error label expected_code errors
              |> source_machine_diagnostic_json_for_validation_error
                   ~phase:expected_phase ~source ~source_construct;
            ]
      else
        let ir = Cabol_midnight.Midnight_ir.lower_program parsed in
        let expected_lowerer_codes =
          match json_string_list_path payload [ "expectedLowererDiagnosticCodes" ] with
          | Some [] | None -> [ expected_code ]
          | Some values -> values
        in
        expected_lowerer_codes
        |> List.map (fun code ->
               find_midnight_diagnostic label code ir.diagnostics
               |> source_machine_diagnostic_json_for_midnight_diagnostic
                    ~phase:expected_phase ~source ~source_construct)

let assert_source_machine_diagnostic_json label ~expected_phase
    ~expected_code ~expected_layer ~source_construct diagnostic =
  assert_string [ "phase" ] expected_phase diagnostic;
  assert_string [ "layer" ] expected_layer diagnostic;
  let code = require_json_string label [ "code" ] diagnostic in
  if String.trim code = "" then
    failwith (label ^ " machine diagnostic code must be non-empty");
  let source_span = require_json_value label [ "sourceSpan" ] diagnostic in
  if not (source_span_has_location source_span) then
    failwith (label ^ " machine diagnostic JSON is missing source location");
  assert_string [ "locationKind" ] "source-span" diagnostic;
  let location = require_json_value label [ "location" ] diagnostic in
  if location <> source_span then
    failwith (label ^ " source diagnostic location must match sourceSpan");
  assert_string [ "sourceConstruct" ] source_construct diagnostic;
  if
    source_construct_should_be_present source_construct
    && not
         (Option.value
            (json_bool_path diagnostic [ "sourceConstructPresent" ])
            ~default:false)
  then
    failwith
      (Printf.sprintf "%s machine diagnostic lost source construct %s" label
         source_construct);
  if String.equal code expected_code then ()
  else if String.equal expected_layer "lowerer" then ()
  else
    failwith
      (Printf.sprintf "%s expected parser machine code %s, got %s" label
         expected_code code)

let assert_source_machine_diagnostic_roundtrip label json payload =
  let expected_phase =
    require_json_string label [ "expectedFailure"; "phase" ] json
  in
  let expected_code =
    require_json_string label [ "expectedFailure"; "code" ] json
  in
  let source_construct =
    require_json_string label [ "expectedFailure"; "sourceConstruct" ] json
  in
  let replay_kind = require_json_string label [ "replayKind" ] json in
  let source = require_json_string label [ "source" ] payload in
  let persisted = require_json_list label [ "machineDiagnostics" ] json in
  if persisted = [] then
    failwith (label ^ " source replay must persist machine diagnostics");
  let expected_layer =
    match replay_kind with
    | "parser" -> "parser"
    | "validation" -> "validation"
    | "lowerer" -> "lowerer"
    | other -> failwith (label ^ " unsupported source replay kind " ^ other)
  in
  persisted
  |> List.iter
       (assert_source_machine_diagnostic_json label ~expected_phase
          ~expected_code ~expected_layer ~source_construct);
  if
    not
      (List.exists
         (fun diagnostic ->
           String.equal expected_code
             (require_json_string label [ "code" ] diagnostic))
         persisted)
  then
    failwith
      (Printf.sprintf "%s persisted diagnostics missing expected code %s"
         label expected_code);
  let rerun =
    rerun_source_machine_diagnostics label payload ~expected_phase
      ~expected_code ~source_construct ~replay_kind source
  in
  if rerun <> persisted then
    failwith
      (Printf.sprintf
         "%s source machine diagnostics changed on replay:\nexpected %s\n\
          got %s"
         label (Yojson.Safe.pretty_to_string (`List persisted))
         (Yojson.Safe.pretty_to_string (`List rerun)))

let assert_source_invalid_replay label (json : Yojson.Safe.t) =
  let payload = require_json_value label [ "payload" ] json in
  let source = require_json_string label [ "source" ] payload in
  let expected_code =
    require_json_string label [ "expectedFailure"; "code" ] json
  in
  let replay_kind = require_json_string label [ "replayKind" ] json in
  assert_string [ "diagnosticRoundtrip"; "status" ] "captured" json;
  if
    replay_kind = "parser"
    && require_json_list label [ "sourceSpans" ] json = []
  then failwith (label ^ " parser replay must persist a source span");
  if
    replay_kind = "lowerer"
    && require_json_list label [ "sourceSpans" ] json = []
  then failwith (label ^ " lowerer replay must persist diagnostic spans");
  if
    replay_kind = "validation"
    && require_json_list label [ "sourceSpans" ] json = []
  then failwith (label ^ " validation replay must persist diagnostic spans");
  assert_source_machine_diagnostic_roundtrip label json payload;
  match
    Cabol_parser.Parse.parse_string
      ~filename:(source_replay_filename label payload)
      source
  with
  | Cabol_parser.Parse.Error error ->
      if not (String.equal replay_kind "parser") then
        failwith
          (Printf.sprintf "%s source replay failed in parser, expected %s"
             label replay_kind);
      assert_parse_diagnostic_code label expected_code error
  | Cabol_parser.Parse.Ok parsed ->
      if
        (not (String.equal replay_kind "lowerer"))
        && not (String.equal replay_kind "validation")
      then
        failwith (label ^ " source replay parsed, expected parser failure");
      if String.equal replay_kind "validation" then
        match Cabol_validation.Validator.validate_program parsed with
        | Cabol_validation.Validator.Valid ->
            failwith (label ^ " source replay passed validation")
        | Cabol_validation.Validator.Invalid errors ->
            ignore (find_validation_error label expected_code errors)
      else
        let ir = Cabol_midnight.Midnight_ir.lower_program parsed in
        assert_has_diagnostic label expected_code ir.diagnostics;
        let expected_lowerer_codes =
          match
            json_string_list_path payload [ "expectedLowererDiagnosticCodes" ]
          with
          | Some values -> values
          | None -> []
        in
        List.iter
          (fun code -> assert_has_diagnostic label code ir.diagnostics)
          expected_lowerer_codes

let assert_scenario_invalid_replay label (json : Yojson.Safe.t) =
  let payload = require_json_value label [ "payload" ] json in
  let adapter = require_json_value label [ "adapter" ] payload in
  let abi_fixture = require_json_string label [ "abiFixture" ] adapter in
  let adapter_kind = require_json_string label [ "adapterKind" ] adapter in
  let expected_phase =
    require_json_string label [ "expectedFailure"; "phase" ] json
  in
  let expected_code =
    require_json_string label [ "expectedFailure"; "code" ] json
  in
  let abi = replay_abi_json label abi_fixture in
  let input_rows = require_json_list label [ "inputs" ] payload in
  let contract_rows = scenario_input_contract_rows label abi adapter input_rows in
  assert_scenario_values_follow_abi label adapter_kind expected_code
    contract_rows;
  let supplied =
    input_rows
    |> List.map (fun row ->
           let compact_name = require_json_string label [ "compactName" ] row in
           let value =
             replay_boundary_value_of_json label
               (require_json_value label [ "value" ] row)
           in
           (compact_name, value))
  in
  if require_json_list label [ "boundaryPayloads" ] json = [] then
    failwith (label ^ " scenario replay must persist boundary payloads");
  assert_private_values_redacted label (require_json_value label [ "payload" ] json);
  let diagnostics =
    match adapter_kind with
    | "entry-arguments" ->
        let entry_name = require_json_string label [ "entryName" ] adapter in
        Cabol_midnight.Input_adapter.validate_entry_arguments_from_abi_with_phase
          abi ~entry_name supplied
    | "ledger-snapshots" ->
        let entry_name = require_json_string label [ "entryName" ] adapter in
        Cabol_midnight.Input_adapter.validate_ledger_snapshots_from_abi_with_phase
          abi ~entry_name supplied
    | "witness-return" -> (
        let callback_name =
          require_json_string label [ "callbackName" ] adapter
        in
        match supplied with
        | [ (_name, value) ] ->
            Cabol_midnight.Input_adapter
            .validate_witness_return_from_abi_with_phase abi ~callback_name
              value
        | _ -> failwith (label ^ " witness replay expected one value"))
    | other -> failwith (label ^ " unsupported scenario adapter " ^ other)
  in
  assert_has_phased_diagnostic label (replay_phase_of_name expected_phase)
    expected_code diagnostics;
  assert_machine_diagnostic_roundtrip label json
    (scenario_machine_diagnostics_from_replay_json label json payload)

let assert_direct_emitter_invalid_replay label (json : Yojson.Safe.t) =
  let payload = require_json_value label [ "payload" ] json in
  let source_encoder_input =
    require_json_string label [ "sourceEncoderInput" ] payload
  in
  let encoder_input = require_json_value label [ "encoderInput" ] payload in
  let expected_code =
    require_json_string label [ "expectedFailure"; "code" ] json
  in
  let emitter =
    Cabol_midnight.Direct_zkir_emit.to_yojson_from_encoder_input
      ~source_encoder_input encoder_input
  in
  assert_string [ "status" ] "blocked-by-malformed-typed-model" emitter;
  assert_string [ "officialEmitterValidation"; "status" ]
    "blocked-by-malformed-typed-model" emitter;
  assert_string_list_contains [ "officialEmitterValidation"; "issueReasons" ]
    expected_code emitter;
  assert_machine_diagnostic_roundtrip label json
    (direct_emitter_machine_diagnostics_from_replay_json label json payload)

let assert_map_lookup_evidence_artifacts label json =
  ignore label;
  assert_string [ "artifactDigests"; "midnightAbi"; "digestAlgorithm" ]
    "sha256" json;
  assert_non_null [ "artifactDigests"; "midnightAbi"; "contentDigest" ] json;
  assert_string
    [ "artifactDigests"; "officialDirectMapLookupEvidence"; "digestAlgorithm" ]
    "sha256" json;
  assert_non_null
    [ "artifactDigests"; "officialDirectMapLookupEvidence"; "contentDigest" ]
    json

let assert_ledger_map_lookup_evidence_replay label ~contract_name ~circuit_name
    ~map_name =
  let abi = replay_abi_json label "ledger-map-lookup" in
  let replay_input =
    map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name ()
  in
  let dir = make_temp_dir "cabol_generated_map_lookup_evidence_replay" in
  let proof_artifacts_file = Filename.concat dir "contract.proof-artifacts.json" in
  let replay_input_path =
    Filename.concat dir "contract.midnight-map-lookup-evidence-replay-input.json"
  in
  write_text_file proof_artifacts_file "{}\n";
  write_text_file replay_input_path replay_input;
  let validation =
    Cabol_midnight.Backend.official_replay_input_validation_json
      ~requested_official:true ~output_dir:dir ~midnight_abi:abi
      ~proof_artifacts_file ~replay_input_path:(Some replay_input_path)
  in
  if not validation.Cabol_midnight.Backend.replay_input_valid then
    failwith
      (Printf.sprintf "%s expected valid map lookup evidence replay: %s" label
         (String.concat "\n"
            validation.Cabol_midnight.Backend.replay_input_failures));
  let validation_json =
    Yojson.Safe.to_string validation.Cabol_midnight.Backend.replay_input_json
  in
  let input_rows =
    require_json_list label [ "replayInputPayload"; "inputRows" ]
      validation.Cabol_midnight.Backend.replay_input_json
  in
  let find_input_row section predicate =
    match
      input_rows
      |> List.filter (fun row ->
             json_string_path row [ "section" ] = Some section
             && predicate row)
    with
    | [ row ] -> row
    | [] ->
        failwith
          (Printf.sprintf "%s expected redacted %s replay row" label section)
    | _ :: _ :: _ ->
        failwith
          (Printf.sprintf "%s ambiguous redacted %s replay rows" label section)
  in
  let ledger_row =
    find_input_row "ledgerSnapshots" (fun row ->
        json_string_path row [ "compactName" ] = Some map_name)
  in
  assert_string [ "boundaryKind" ] "map" ledger_row;
  assert_string [ "payloadShape" ] "mapEntries" ledger_row;
  assert_string [ "payloadShapeStatus" ] "payload-single-value" ledger_row;
  assert_string_list [ "payloadValueFields" ] [ "mapEntries" ] ledger_row;
  assert_int [ "payloadValueFieldCount" ] 1 ledger_row;
  assert_bool [ "payloadRedacted" ] true ledger_row;
  let map_boundary = require_json_value label [ "mapBoundary" ] ledger_row in
  assert_string [ "key"; "boundaryKind" ] "bytes" map_boundary;
  assert_string [ "value"; "boundaryKind" ] "uint" map_boundary;
  let evidence_row =
    find_input_row "mapLookupEvidence" (fun row ->
        json_string_path row [ "mapName" ] = Some map_name)
  in
  assert_int [ "mapSnapshotEntryCount" ] 2 evidence_row;
  assert_string [ "membershipProofStatus" ]
    "adapter-membership-proof-witness-input-materialized" evidence_row;
  assert_bool [ "membershipProofMaterialized" ] true evidence_row;
  assert_string [ "selectedValueMembershipBindingStatus" ]
    "adapter-selected-value-membership-binding-witness-input-materialized"
    evidence_row;
  assert_bool [ "selectedValueMembershipBindingMaterialized" ] true
    evidence_row;
  assert_bool [ "selectedValueMembershipBindingBound" ] false evidence_row;
  assert_bool [ "readOnlyLookupEvidenceComplete" ] true evidence_row;
  assert_string [ "readOnlyLookupEvidenceStatus" ]
    "adapter-read-only-map-lookup-evidence-complete" evidence_row;
  assert_string [ "readOnlyLookupEvidencePromotionStatus" ]
    "blocked-official-map-membership-proof-not-lowered" evidence_row;
  assert_bool [ "payloadRedacted" ] true evidence_row;
  let selected_value_row =
    find_input_row "derivedProofInputs" (fun row ->
        json_string_path row [ "derivationKind" ]
        = Some "map-lookup-selected-value")
  in
  assert_string [ "inputKind" ] "map-selected-value" selected_value_row;
  assert_string [ "bindingKind" ] "map-lookup-selected-value-proof-input"
    selected_value_row;
  assert_string [ "compactType" ] "Uint<64>" selected_value_row;
  assert_string [ "boundaryKind" ] "uint" selected_value_row;
  assert_bool [ "adapterDerived" ] true selected_value_row;
  assert_bool [ "replaySupplied" ] false selected_value_row;
  assert_bool [ "proofRequired" ] true selected_value_row;
  assert_bool [ "selectedValueDigestPresent" ] true selected_value_row;
  assert_string [ "selectedValueDigestAlgorithm" ]
    "sha256-normalized-proof-output-value-fingerprint-v1" selected_value_row;
  assert_bool [ "selectedValueDigestRedacted" ] true selected_value_row;
  assert_string [ "derivedProofInputStatus" ]
    "adapter-selected-value-bound-as-redacted-proof-input" selected_value_row;
  assert_bool [ "payloadRedacted" ] true selected_value_row;
  let membership_row =
    find_input_row "derivedProofInputs" (fun row ->
        json_string_path row [ "derivationKind" ]
        = Some "map-lookup-membership-proof")
  in
  assert_string [ "inputKind" ] "map-membership-proof" membership_row;
  assert_string [ "bindingKind" ] "map-lookup-membership-proof" membership_row;
  assert_string [ "rootBindingKind" ]
    "map-lookup-snapshot-commitment-proof-input" membership_row;
  assert_string [ "selectedEntryBindingKind" ]
    "map-lookup-selected-entry-commitment-proof-input" membership_row;
  assert_string [ "visibility" ] "proof-witness" membership_row;
  assert_bool [ "adapterDerived" ] true membership_row;
  assert_bool [ "replaySupplied" ] false membership_row;
  assert_bool [ "proofRequired" ] true membership_row;
  assert_bool [ "snapshotCommitmentBound" ] true membership_row;
  assert_bool [ "selectedEntryCommitmentBound" ] true membership_row;
  assert_string [ "derivedProofInputStatus" ]
    "adapter-membership-proof-witness-input-materialized" membership_row;
  assert_bool [ "payloadRedacted" ] true membership_row;
  let selected_value_membership_row =
    find_input_row "derivedProofInputs" (fun row ->
        json_string_path row [ "derivationKind" ]
        = Some "map-lookup-selected-value-membership-binding")
  in
  assert_string [ "inputKind" ] "map-selected-value-membership-binding"
    selected_value_membership_row;
  assert_string [ "bindingKind" ]
    "map-lookup-selected-value-membership-binding"
    selected_value_membership_row;
  assert_string [ "selectedValueBindingKind" ]
    "map-lookup-selected-value-proof-input" selected_value_membership_row;
  assert_string [ "selectedEntryBindingKind" ]
    "map-lookup-selected-entry-commitment-proof-input"
    selected_value_membership_row;
  assert_string [ "membershipProofBindingKind" ]
    "map-lookup-membership-proof" selected_value_membership_row;
  assert_string [ "compactType" ] "Bytes<32>" selected_value_membership_row;
  assert_string [ "visibility" ] "proof-witness" selected_value_membership_row;
  assert_bool [ "adapterDerived" ] true selected_value_membership_row;
  assert_bool [ "replaySupplied" ] false selected_value_membership_row;
  assert_bool [ "proofRequired" ] true selected_value_membership_row;
  assert_bool [ "selectedValueProofInputBound" ] true
    selected_value_membership_row;
  assert_bool [ "selectedEntryCommitmentBound" ] true
    selected_value_membership_row;
  assert_bool [ "membershipProofInputBound" ] true
    selected_value_membership_row;
  assert_string [ "derivedProofInputStatus" ]
    "adapter-selected-value-membership-binding-witness-input-materialized"
    selected_value_membership_row;
  assert_bool [ "payloadRedacted" ] true selected_value_membership_row;
  assert_contains_text label {|"section":"mapLookupEvidence"|} validation_json;
  assert_contains_text label
    (Printf.sprintf {|"mapName":"%s"|} map_name)
    validation_json;
  assert_contains_text label
    {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
    validation_json;
  assert_contains_text label
    {|"derivedProofInputStatus":"adapter-map-snapshot-commitment-bound-as-redacted-proof-input"|}
    validation_json;
  assert_contains_text label
    {|"selectedEntryCommitmentStatus":"adapter-selected-entry-material-bound-as-redacted-proof-input"|}
    validation_json;
  assert_contains_text label
    {|"derivedProofInputStatus":"adapter-selected-value-bound-as-redacted-proof-input"|}
    validation_json;
  assert_contains_text label
    {|"membershipProofStatus":"adapter-membership-proof-witness-input-materialized"|}
    validation_json;
  assert_contains_text label
    {|"selectedValueMembershipBindingStatus":"adapter-selected-value-membership-binding-witness-input-materialized"|}
    validation_json;
  assert_contains_text label {|"adapterDerived":true|} validation_json;
  assert_contains_text label {|"replaySupplied":false|} validation_json;
  assert_not_contains_text label
    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
    validation_json;
  let official_text = ledger_map_lookup_official_text label in
  assert_contains_text label {|"mapLookupEvidenceLowering": [|} official_text;
  assert_contains_text label {|"scalarMapInput": false|} official_text;
  assert_contains_text label {|"mapType": "Map<Bytes<32>, Uint<64>>"|}
    official_text;
  assert_contains_text label {|"selectedValueProofInputBound": true|}
    official_text;
  assert_contains_text label {|"mapSnapshotCommitmentProofInputBound": true|}
    official_text;
  assert_contains_text label {|"selectedEntryCommitmentProofInputBound": true|}
    official_text;
  assert_contains_text label {|"selectedEntryCommitmentAssertionBound": true|}
    official_text;
  assert_contains_text label {|"duplicateKeyPolicyBound": true|} official_text;
  assert_contains_text label {|"membershipProofInputBound": true|}
    official_text;
  assert_contains_text label {|"membershipProofWitnessInputMaterialized": true|}
    official_text;
  assert_contains_text label {|"membershipProofBound": false|} official_text;
  assert_contains_text label
    {|"membershipProofStatus": "adapter-membership-proof-witness-input-materialized"|}
    official_text;
  assert_contains_text label
    {|"membershipProofSemanticBindingStatus": "blocked-official-map-membership-proof-constraints-not-lowered"|}
    official_text;
  assert_contains_text label
    {|"selectedValueMembershipBindingStatus": "adapter-selected-value-membership-binding-witness-input-materialized"|}
    official_text;
  assert_contains_text label
    {|"selectedValueMembershipBindingInputBound": true|}
    official_text;
  assert_contains_text label
    {|"selectedValueMembershipBindingWitnessInputMaterialized": true|}
    official_text;
  assert_contains_text label
    {|"selectedValueMembershipBindingBound": false|}
    official_text;
  assert_contains_text label
    {|"selectedValueMembershipBindingHashAssertionBound": true|}
    official_text;
  assert_contains_text label
    {|"selectedValueMembershipBindingHashAssertionOpcode": "assert"|}
    official_text;
  assert_contains_text label
    {|"selectedValueMembershipBindingHashAlgorithm": "persistent-hash-selected-value-entry-membership-v1"|}
    official_text;
  assert_contains_text label
    {|"selectedValueMembershipBindingHashBindingStatus": "selected-value-entry-membership-hash-asserted-against-binding-witness"|}
    official_text;
  assert_contains_text label
    {|"selectedValueMembershipBindingSemanticBindingStatus": "blocked-official-selected-value-membership-binding-constraints-not-lowered"|}
    official_text;
  assert_not_contains_text label
    "official-irsource-map-lookup-membership-proof-missing"
    official_text;
  assert_contains_text label
    "official-irsource-map-lookup-membership-proof-constraints-not-lowered"
    official_text;
  assert_contains_text label
    "official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered"
    official_text;
  assert_not_contains_text label "official-irsource-map-lookup-output-unbound"
    official_text

let assert_structured_blocked_map_lookup_replay_guard () =
  let fixture = Model.structured_blocked_map_lookup_fixture () in
  let label = "structured blocked map-lookup replay guard" in
  assert_structured_blocked_map_lookup_fixture_valid label fixture;
  assert_ledger_map_lookup_evidence_replay label
    ~contract_name:fixture.contract_name ~circuit_name:fixture.circuit_name
    ~map_name:fixture.map_name

let map_abi_nested_replacement label field nested_field =
  match (field, nested_field) with
  | "selectedKey", "boundaryKind" -> `String "opaque-selected-key"
  | "mapSnapshotCommitment", "digestAlgorithm" ->
      `String "wrong-map-digest"
  | "selectedEntryCommitment", "fieldByteWidths" -> `List [ `Int 32 ]
  | "selectedValueBoundary", "compactType" -> `String "Uint<32>"
  | "membershipProof", "bindingKind" ->
      `String "wrong-membership-binding-kind"
  | "selectedValueMembershipBinding", "status" ->
      `String "pretend-promoted"
  | _ ->
      failwith
        (Printf.sprintf "%s unsupported map ABI nested mutation %s.%s" label
           field nested_field)

let mutate_map_lookup_evidence_contract_field label field nested_field
    mutation_kind abi =
  let replacement =
    match mutation_kind with
    | "missing" -> None
    | "malformed-non-object" ->
        Some (`String ("malformed-map-proof-abi-contract:" ^ field))
    | "malformed-nested-field" -> None
    | other -> failwith (label ^ " unsupported map ABI mutation " ^ other)
  in
  let mutated = ref false in
  let rewrite_nested_contract value =
    match value with
    | `Assoc contract_fields ->
        let nested_seen = ref false in
        let contract_fields =
          contract_fields
          |> List.map (fun (name, value) ->
                 if String.equal name nested_field then (
                   nested_seen := true;
                   mutated := true;
                   (name, map_abi_nested_replacement label field nested_field))
                 else (name, value))
        in
        if not !nested_seen then
          failwith
            (Printf.sprintf "%s map ABI nested field not found: %s.%s" label
               field nested_field);
        `Assoc contract_fields
    | _ ->
        failwith
          (Printf.sprintf "%s map ABI contract field is not an object: %s"
             label field)
  in
  let rewrite_evidence_row = function
    | `Assoc fields ->
        let fields =
          match mutation_kind with
          | "malformed-nested-field" ->
              fields
              |> List.map (fun (name, value) ->
                     if String.equal name field then
                       (name, rewrite_nested_contract value)
                     else (name, value))
          | _ ->
              fields
              |> List.filter_map (fun (name, value) ->
                     if String.equal name field then (
                       mutated := true;
                       match replacement with
                       | None -> None
                       | Some replacement -> Some (name, replacement))
                     else Some (name, value))
        in
        `Assoc fields
    | row -> row
  in
  let rewrite_circuit = function
    | `Assoc fields ->
        `Assoc
          (fields
          |> List.map (fun (name, value) ->
                 if String.equal name "mapLookupEvidence" then
                   match value with
                   | `List rows ->
                       (name, `List (List.map rewrite_evidence_row rows))
                   | _ -> (name, value)
                 else (name, value)))
    | row -> row
  in
  let rewrite_input_adapter = function
    | `Assoc fields ->
        `Assoc
          (fields
          |> List.map (fun (name, value) ->
                 if String.equal name "circuits" then
                   match value with
                   | `List rows -> (name, `List (List.map rewrite_circuit rows))
                   | _ -> (name, value)
                 else (name, value)))
    | row -> row
  in
  let rewritten =
    match abi with
    | `Assoc fields ->
        `Assoc
          (fields
          |> List.map (fun (name, value) ->
                 if String.equal name "inputAdapterContract" then
                   (name, rewrite_input_adapter value)
                 else (name, value)))
    | _ -> failwith (label ^ " Midnight ABI JSON is not an object")
  in
  if not !mutated then
    failwith (label ^ " mapLookupEvidence contract field not found: " ^ field);
  rewritten

let mutate_ledger_snapshot_map_boundary label map_name mutation_kind abi =
  (match mutation_kind with
  | "missing" -> ()
  | other -> failwith (label ^ " unsupported map boundary mutation " ^ other));
  let mutated = ref false in
  let row_matches fields =
    match List.assoc_opt "compactName" fields with
    | Some (`String compact_name) -> String.equal compact_name map_name
    | _ -> false
  in
  let rewrite_ledger_row = function
    | `Assoc fields when row_matches fields ->
        mutated := true;
        None
    | row -> Some row
  in
  let rewrite_circuit = function
    | `Assoc fields ->
        `Assoc
          (fields
          |> List.map (fun (name, value) ->
                 if String.equal name "ledgerSnapshots" then
                   match value with
                   | `List rows ->
                       (name, `List (List.filter_map rewrite_ledger_row rows))
                   | _ -> (name, value)
                 else (name, value)))
    | row -> row
  in
  let rewrite_input_adapter = function
    | `Assoc fields ->
        `Assoc
          (fields
          |> List.map (fun (name, value) ->
                 if String.equal name "circuits" then
                   match value with
                   | `List rows -> (name, `List (List.map rewrite_circuit rows))
                   | _ -> (name, value)
                 else (name, value)))
    | row -> row
  in
  let rewritten =
    match abi with
    | `Assoc fields ->
        `Assoc
          (fields
          |> List.map (fun (name, value) ->
                 if String.equal name "inputAdapterContract" then
                   (name, rewrite_input_adapter value)
                 else (name, value)))
    | _ -> failwith (label ^ " Midnight ABI JSON is not an object")
  in
  if not !mutated then
    failwith (label ^ " ledgerSnapshots mapBoundary not found: " ^ map_name);
  rewritten

let assert_map_abi_contract_invalid_replay label (json : Yojson.Safe.t) =
  let payload = require_json_value label [ "payload" ] json in
  let _fixture_id = require_json_string label [ "fixtureId" ] payload in
  let _case_name = require_json_string label [ "caseName" ] payload in
  let abi_fixture = require_json_string label [ "abiFixture" ] payload in
  let contract_name = require_json_string label [ "contractName" ] payload in
  let circuit_name = require_json_string label [ "circuitName" ] payload in
  let map_name = require_json_string label [ "mapName" ] payload in
  let field = require_json_string label [ "contractField" ] payload in
  let nested_field = require_json_string label [ "nestedField" ] payload in
  let mutation_kind = require_json_string label [ "mutationKind" ] payload in
  let expected_phase =
    require_json_string label [ "expectedFailure"; "phase" ] json
  in
  let expected_code =
    require_json_string label [ "expectedFailure"; "code" ] json
  in
  if not (String.equal expected_phase "input-adapter") then
    failwith (label ^ " expected map ABI replay to fail in input-adapter");
  assert_map_lookup_evidence_artifacts label json;
  assert_ledger_map_lookup_evidence_replay label ~contract_name ~circuit_name
    ~map_name;
  assert_non_null [ "payload"; "validReplayInputArtifact"; "contentDigest" ]
    json;
  assert_private_values_redacted label payload;
  let replay_input =
    map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name ()
  in
  let abi =
    replay_abi_json label abi_fixture
    |> mutate_map_lookup_evidence_contract_field label field nested_field
         mutation_kind
  in
  let dir = make_temp_dir "cabol_generated_map_abi_contract_replay" in
  let proof_artifacts_file = Filename.concat dir "contract.proof-artifacts.json" in
  let replay_input_path =
    Filename.concat dir "contract.midnight-map-abi-replay-input.json"
  in
  write_text_file proof_artifacts_file "{}\n";
  write_text_file replay_input_path replay_input;
  let validation =
    Cabol_midnight.Backend.official_replay_input_validation_json
      ~requested_official:true ~output_dir:dir ~midnight_abi:abi
      ~proof_artifacts_file ~replay_input_path:(Some replay_input_path)
  in
  if validation.Cabol_midnight.Backend.replay_input_valid then
    failwith (label ^ " map ABI contract replay unexpectedly validated");
  let failures =
    String.concat "\n"
      validation.Cabol_midnight.Backend.replay_input_failures
  in
  assert_contains_text label
    (expected_code ^ ":input-adapter:mapLookupEvidence:" ^ map_name)
    failures;
  let validation_json =
    Yojson.Safe.to_string validation.Cabol_midnight.Backend.replay_input_json
  in
  let status_field =
    require_json_string label [ "expectedRedactedStatusField" ] payload
  in
  let status = require_json_string label [ "expectedRedactedStatus" ] payload in
  assert_contains_text label {|"payloadRedacted":true|} validation_json;
  assert_contains_text label
    (Printf.sprintf {|"%s":"%s"|} status_field status)
    validation_json;
  assert_not_contains_text label
    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
    validation_json;
  assert_not_contains_text label ("malformed-map-proof-abi-contract:" ^ field)
    validation_json;
  if String.equal mutation_kind "malformed-nested-field" then (
    assert_contains_text label
      (Printf.sprintf {|"nestedField":"%s"|} nested_field)
      (Yojson.Safe.to_string payload);
    match (field, nested_field) with
    | "mapSnapshotCommitment", "digestAlgorithm" ->
        assert_not_contains_text label "wrong-map-digest" validation_json
    | "membershipProof", "bindingKind" ->
        assert_not_contains_text label "wrong-membership-binding-kind"
          validation_json
    | "selectedValueMembershipBinding", "status" ->
        assert_not_contains_text label "pretend-promoted" validation_json
    | _ -> ());
  assert_machine_diagnostic_roundtrip label json
    (map_abi_contract_machine_diagnostics_from_replay_json label json payload)

let map_proof_spoof_extra_top_level_fields label case_name =
  match case_name with
  | "derived-proof-inputs-section" ->
      ",\n\
      \  \"derivedProofInputs\": [\n\
      \    { \"derivationKind\": \"map-lookup-snapshot-commitment\", \"mapName\": \"balances\", \"value\": { \"bytesHex\": \"0000000000000000000000000000000000000000000000000000000000000000\" } }\n\
      \  ]"
  | "map-lookup-evidence-section" ->
      ",\n\
      \  \"mapLookupEvidence\": [\n\
      \    { \"mapName\": \"balances\", \"membershipProof\": { \"value\": { \"bytesHex\": \"ffff\" } } }\n\
      \  ]"
  | "membership-proof-field" ->
      ",\n\
      \  \"membershipProof\": { \"mapName\": \"balances\", \"value\": { \"bytesHex\": \"ffff\" } }"
  | "selected-value-membership-binding-field" ->
      ",\n\
      \  \"selectedValueMembershipBinding\": { \"mapName\": \"balances\", \"value\": { \"integer\": \"10\" } }"
  | _ -> failwith (label ^ " unsupported map proof spoof case " ^ case_name)

let assert_map_proof_spoof_invalid_replay label (json : Yojson.Safe.t) =
  let payload = require_json_value label [ "payload" ] json in
  let _fixture_id = require_json_string label [ "fixtureId" ] payload in
  let case_name = require_json_string label [ "caseName" ] payload in
  let abi_fixture = require_json_string label [ "abiFixture" ] payload in
  let contract_name = require_json_string label [ "contractName" ] payload in
  let circuit_name = require_json_string label [ "circuitName" ] payload in
  let map_name = require_json_string label [ "mapName" ] payload in
  let expected_section =
    require_json_string label [ "expectedSection" ] payload
  in
  let expected_field = require_json_string label [ "expectedField" ] payload in
  let expected_phase =
    require_json_string label [ "expectedFailure"; "phase" ] json
  in
  let expected_code =
    require_json_string label [ "expectedFailure"; "code" ] json
  in
  if not (String.equal expected_phase "input-adapter") then
    failwith (label ^ " expected map proof spoof replay to fail in input-adapter");
  assert_map_lookup_evidence_artifacts label json;
  assert_ledger_map_lookup_evidence_replay label ~contract_name ~circuit_name
    ~map_name;
  assert_non_null [ "payload"; "validReplayInputArtifact"; "contentDigest" ]
    json;
  assert_private_values_redacted label payload;
  let replay_input =
    map_abi_contract_replay_input_for
      ~extra_top_level_fields:
        (map_proof_spoof_extra_top_level_fields label case_name)
      ~contract_name ~circuit_name ~map_name ()
  in
  let abi = replay_abi_json label abi_fixture in
  let dir = make_temp_dir "cabol_generated_map_proof_spoof_replay" in
  let proof_artifacts_file = Filename.concat dir "contract.proof-artifacts.json" in
  let replay_input_path =
    Filename.concat dir "contract.midnight-map-proof-spoof-replay-input.json"
  in
  write_text_file proof_artifacts_file "{}\n";
  write_text_file replay_input_path replay_input;
  let validation =
    Cabol_midnight.Backend.official_replay_input_validation_json
      ~requested_official:true ~output_dir:dir ~midnight_abi:abi
      ~proof_artifacts_file ~replay_input_path:(Some replay_input_path)
  in
  if validation.Cabol_midnight.Backend.replay_input_valid then
    failwith (label ^ " map proof spoof replay unexpectedly validated");
  let failures =
    String.concat "\n"
      validation.Cabol_midnight.Backend.replay_input_failures
  in
  let expected_failure_fragment =
    if String.equal expected_field "" then
      expected_code ^ ":input-adapter:" ^ expected_section
    else
      expected_code ^ ":input-adapter:mapLookupEvidence:" ^ expected_field
  in
  assert_contains_text label expected_failure_fragment failures;
  let validation_json =
    Yojson.Safe.to_string validation.Cabol_midnight.Backend.replay_input_json
  in
  assert_contains_text label {|"payloadRedacted":true|} validation_json;
  assert_contains_text label {|"replayPayloadAccepted":false|} validation_json;
  assert_contains_text label {|"adapterDerived":false|} validation_json;
  assert_contains_text label {|"spoofRejected":true|} validation_json;
  assert_not_contains_text label {|"replaySupplied":true|} validation_json;
  assert_not_contains_text label
    "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
    validation_json;
  assert_not_contains_text label "ffff" validation_json;
  assert_machine_diagnostic_roundtrip label json
    (map_proof_spoof_machine_diagnostics_from_replay_json label json payload)

let assert_map_lookup_fail_closed_invalid_replay label (json : Yojson.Safe.t) =
  let payload = require_json_value label [ "payload" ] json in
  let _fixture_id = require_json_string label [ "fixtureId" ] payload in
  let case_name = require_json_string label [ "caseName" ] payload in
  let abi_fixture = require_json_string label [ "abiFixture" ] payload in
  let contract_name = require_json_string label [ "contractName" ] payload in
  let circuit_name = require_json_string label [ "circuitName" ] payload in
  let map_name = require_json_string label [ "mapName" ] payload in
  let selected_key_name =
    require_json_string label [ "selectedKeyCompactName" ] payload
  in
  let expected_phase =
    require_json_string label [ "expectedFailure"; "phase" ] json
  in
  let expected_code =
    require_json_string label [ "expectedFailure"; "code" ] json
  in
  let replay_input =
    match case_name with
    | "missing-selected-key" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ~map_key_hex:map_lookup_missing_selected_key_hex ()
    | "missing-selected-key-row" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ~include_selected_key:false ()
    | "missing-selected-key-boundary" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ()
    | "missing-map-boundary" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ()
    | "missing-snapshot" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ~include_ledger_snapshot:false ()
    | "duplicate-normalized-key" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ~duplicate_map_key:true ()
    | "selected-key-unfingerprintable" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ()
    | "missing-map-value" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ~omit_selected_map_value:true ()
    | "missing-selected-value-boundary" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ()
    | "selected-value-boundary-mismatch" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ()
    | "selected-value-wrong-domain" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ~selected_map_value_wrong_domain:true ()
    | "selected-entry-material-mismatch" ->
        map_abi_contract_replay_input_for
          ~extra_top_level_fields:
            (map_lookup_selected_entry_material_mismatch_extra_fields map_name)
          ~contract_name ~circuit_name ~map_name ()
    | "malformed-membership-proof-contract" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ()
    | "malformed-selected-value-membership-binding-contract" ->
        map_abi_contract_replay_input_for ~contract_name ~circuit_name ~map_name
          ()
    | _ ->
        failwith (label ^ " unsupported map lookup fail-closed case " ^ case_name)
  in
  if not (String.equal selected_key_name "account_key") then
    failwith
      (label ^ " map lookup fail-closed selected key changed: "
     ^ selected_key_name);
  if not (String.equal expected_phase "input-adapter") then
    failwith
      (label ^ " expected map lookup fail-closed replay to fail in input-adapter");
  assert_map_lookup_evidence_artifacts label json;
  assert_non_null
    [ "payload"; "failClosedReplayInputArtifact"; "contentDigest" ]
    json;
  assert_bool [ "payload"; "selectedKeyRedacted" ] true json;
  assert_bool [ "payload"; "selectedKeyRowPresent" ]
    (not (String.equal case_name "missing-selected-key-row"))
    json;
  assert_bool [ "payload"; "ledgerSnapshotRowPresent" ]
    (not (String.equal case_name "missing-snapshot"))
    json;
  assert_bool [ "payload"; "suppliedMapKeyRedacted" ]
    (not (String.equal case_name "missing-snapshot"))
    json;
  assert_private_values_redacted label payload;
  let abi = replay_abi_json label abi_fixture in
  let abi =
    if String.equal case_name "missing-selected-key-boundary" then
      mutate_map_lookup_evidence_contract_field label "selectedKey" ""
        "missing" abi
    else if String.equal case_name "missing-map-boundary" then
      mutate_ledger_snapshot_map_boundary label map_name "missing" abi
    else if String.equal case_name "selected-key-unfingerprintable" then
      mutate_map_lookup_evidence_contract_field label "selectedKey"
        "boundaryKind" "malformed-nested-field" abi
    else if String.equal case_name "missing-selected-value-boundary" then
      mutate_map_lookup_evidence_contract_field label "selectedValueBoundary" ""
        "missing" abi
    else if String.equal case_name "selected-value-boundary-mismatch" then
      mutate_map_lookup_evidence_contract_field label "selectedValueBoundary"
        "compactType" "malformed-nested-field" abi
    else if String.equal case_name "malformed-membership-proof-contract" then
      mutate_map_lookup_evidence_contract_field label "membershipProof"
        "bindingKind" "malformed-nested-field" abi
    else if
      String.equal case_name
        "malformed-selected-value-membership-binding-contract"
    then
      mutate_map_lookup_evidence_contract_field label
        "selectedValueMembershipBinding" "status" "malformed-nested-field" abi
    else abi
  in
  let dir = make_temp_dir "cabol_generated_map_lookup_fail_closed_replay" in
  let proof_artifacts_file = Filename.concat dir "contract.proof-artifacts.json" in
  let replay_input_path =
    Filename.concat dir "contract.midnight-map-lookup-fail-closed-input.json"
  in
  write_text_file proof_artifacts_file "{}\n";
  write_text_file replay_input_path replay_input;
  let validation =
    Cabol_midnight.Backend.official_replay_input_validation_json
      ~requested_official:true ~output_dir:dir ~midnight_abi:abi
      ~proof_artifacts_file ~replay_input_path:(Some replay_input_path)
  in
  if validation.Cabol_midnight.Backend.replay_input_valid then
    failwith
      (label ^ " map lookup fail-closed replay unexpectedly validated");
  let failures =
    String.concat "\n"
      validation.Cabol_midnight.Backend.replay_input_failures
  in
  let duplicate_key_case =
    String.equal case_name "duplicate-normalized-key"
  in
  let selected_value_boundary_case =
    String.equal case_name "missing-selected-value-boundary"
    || String.equal case_name "selected-value-boundary-mismatch"
  in
  let selected_value_wrong_domain_case =
    String.equal case_name "selected-value-wrong-domain"
  in
  let missing_map_value_case = String.equal case_name "missing-map-value" in
  let selected_entry_material_mismatch_case =
    String.equal case_name "selected-entry-material-mismatch"
  in
  let membership_proof_contract_case =
    String.equal case_name "malformed-membership-proof-contract"
  in
  let selected_value_membership_contract_case =
    String.equal case_name
      "malformed-selected-value-membership-binding-contract"
  in
  let expected_failure_fragment =
    if duplicate_key_case then
      expected_code ^ ":input-adapter:ledgerSnapshots:" ^ map_name
    else if missing_map_value_case then
      expected_code ^ ":input-adapter:ledgerSnapshots:" ^ map_name ^ ".entry1"
    else if selected_value_wrong_domain_case then
      expected_code ^ ":input-adapter:ledgerSnapshots:" ^ map_name ^ ".value1"
    else if selected_value_boundary_case then
      expected_code ^ ":input-adapter:mapLookupEvidence:" ^ map_name
      ^ ".selectedValue"
    else if selected_entry_material_mismatch_case then
      expected_code ^ ":input-adapter:derivedProofInputs:" ^ map_name
      ^ ".selectedEntryCommitment"
    else expected_code ^ ":input-adapter:mapLookupEvidence:" ^ map_name
  in
  assert_contains_text label expected_failure_fragment failures;
  let validation_json =
    Yojson.Safe.to_string validation.Cabol_midnight.Backend.replay_input_json
  in
  if not duplicate_key_case then (
    assert_contains_text label {|"section":"mapLookupEvidence"|} validation_json;
    assert_contains_text label
      (if
         selected_value_boundary_case || selected_entry_material_mismatch_case
         || membership_proof_contract_case
         || selected_value_membership_contract_case
       then {|"membershipMatched":true|}
       else {|"membershipMatched":false|})
      validation_json);
  (match case_name with
  | "missing-selected-key" ->
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":true|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":false|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":true|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":false|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_not_contains_text label map_lookup_missing_selected_key_hex
        validation_json
  | "missing-selected-key-row" ->
      assert_contains_text label
        "official-proof-runner-replay-map-lookup-selected-key-not-materialized:input-adapter:mapLookupEvidence:account_key"
        failures;
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":false|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":true|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":true|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":false|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json
  | "missing-selected-key-boundary" ->
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyCompact":null|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":false|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":true|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":true|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":false|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-value"|} validation_json
  | "missing-map-boundary" ->
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":true|}
        validation_json;
      assert_contains_text label {|"membershipMatched":false|} validation_json;
      assert_contains_text label {|"selectedValuePresent":false|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":false|}
        validation_json;
      assert_contains_text label {|"blockedByMapValidation":false|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":false|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"blocked-map-snapshot-commitment-unavailable"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":false|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
        validation_json;
      assert_contains_text label
        {|"selectedValueBoundaryStatus":"blocked-map-value-boundary-unavailable"|}
        validation_json;
      assert_contains_text label
        ("official-proof-runner-replay-map-lookup-selected-value-boundary-mismatch:input-adapter:mapLookupEvidence:"
        ^ map_name ^ ".selectedValue")
        failures;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-value"|} validation_json
  | "missing-snapshot" ->
      assert_contains_text label {|"mapSnapshotPresent":false|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":true|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":false|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":false|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"blocked-map-snapshot-commitment-unavailable"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":false|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json
  | "duplicate-normalized-key" ->
      assert_contains_text label {|"section":"ledgerSnapshots"|} validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-value"|} validation_json
  | "selected-key-unfingerprintable" ->
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":true|}
        validation_json;
      assert_contains_text label {|"membershipMatched":false|} validation_json;
      assert_contains_text label {|"selectedValuePresent":false|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":false|}
        validation_json;
      assert_contains_text label {|"blockedByMapValidation":false|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":true|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":false|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
        validation_json;
      assert_contains_text label
        {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-value"|} validation_json
  | "missing-map-value" ->
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":true|}
        validation_json;
      assert_contains_text label {|"membershipMatched":false|} validation_json;
      assert_contains_text label {|"selectedValuePresent":false|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":false|}
        validation_json;
      assert_contains_text label {|"blockedByMapValidation":true|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":false|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"blocked-map-snapshot-commitment-unavailable"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":false|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
        validation_json;
      assert_contains_text label
        {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-value"|} validation_json
  | "missing-selected-value-boundary" ->
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":true|}
        validation_json;
      assert_contains_text label {|"membershipMatched":true|} validation_json;
      assert_contains_text label {|"selectedValuePresent":true|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":false|}
        validation_json;
      assert_contains_text label {|"blockedByMapValidation":false|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":true|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":false|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"blocked-selected-entry-commitment-material-unavailable"|}
        validation_json;
      assert_contains_text label
        {|"selectedValueBoundaryStatus":"blocked-selected-value-boundary-missing"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-value"|} validation_json
  | "selected-value-boundary-mismatch" ->
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":true|}
        validation_json;
      assert_contains_text label {|"membershipMatched":true|} validation_json;
      assert_contains_text label {|"selectedValuePresent":true|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":false|}
        validation_json;
      assert_contains_text label {|"blockedByMapValidation":false|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":true|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":false|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"blocked-selected-entry-commitment-material-unavailable"|}
        validation_json;
      assert_contains_text label
        {|"selectedValueBoundaryStatus":"blocked-selected-value-boundary-mismatch"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-value"|} validation_json
  | "selected-value-wrong-domain" ->
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":true|}
        validation_json;
      assert_contains_text label {|"membershipMatched":false|} validation_json;
      assert_contains_text label {|"selectedValuePresent":false|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":false|}
        validation_json;
      assert_contains_text label {|"blockedByMapValidation":true|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":false|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"blocked-map-snapshot-commitment-unavailable"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":false|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"blocked-selected-entry-membership-not-matched"|}
        validation_json;
      assert_contains_text label
        {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-value"|} validation_json
  | "selected-entry-material-mismatch" ->
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":true|}
        validation_json;
      assert_contains_text label {|"membershipMatched":true|} validation_json;
      assert_contains_text label {|"selectedValuePresent":true|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":false|}
        validation_json;
      assert_contains_text label {|"blockedByMapValidation":false|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":true|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
        validation_json;
      assert_contains_text label
        {|"proofSemanticSpoofed":true|} validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentContractPresent":true|} validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":true|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"adapter-selected-entry-material-bound-as-redacted-proof-input"|}
        validation_json;
      assert_contains_text label
        {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-selected-value"|} validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-membership-proof"|} validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-selected-value-membership-binding"|}
        validation_json;
      assert_contains_text label
        "official-proof-runner-replay-map-lookup-proof-semantic-section-not-allowed:input-adapter:derivedProofInputs"
        failures;
      assert_not_contains_text label
        map_lookup_wrong_selected_entry_material_digest validation_json
  | "malformed-membership-proof-contract" ->
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":true|}
        validation_json;
      assert_contains_text label {|"membershipMatched":true|} validation_json;
      assert_contains_text label {|"selectedValuePresent":true|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":false|}
        validation_json;
      assert_contains_text label {|"blockedByMapValidation":false|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":true|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentContractPresent":true|} validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":true|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"adapter-selected-entry-material-bound-as-redacted-proof-input"|}
        validation_json;
      assert_contains_text label {|"membershipProofRequired":false|}
        validation_json;
      assert_contains_text label {|"membershipProofMaterialized":false|}
        validation_json;
      assert_contains_text label
        {|"membershipProofStatus":"blocked-map-membership-proof-contract-missing"|}
        validation_json;
      assert_contains_text label
        {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-selected-value"|} validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-membership-proof"|} validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-value-membership-binding"|}
        validation_json
  | "malformed-selected-value-membership-binding-contract" ->
      assert_contains_text label {|"mapSnapshotPresent":true|} validation_json;
      assert_contains_text label {|"selectedKeyValuePresent":true|}
        validation_json;
      assert_contains_text label {|"membershipMatched":true|} validation_json;
      assert_contains_text label {|"selectedValuePresent":true|}
        validation_json;
      assert_contains_text label {|"blockedBySelectedKeyValidation":false|}
        validation_json;
      assert_contains_text label {|"blockedByMapValidation":false|}
        validation_json;
      assert_contains_text label {|"mapSnapshotCommitmentPresent":true|}
        validation_json;
      assert_contains_text label
        {|"mapSnapshotCommitmentStatus":"adapter-snapshot-commitment-computed"|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentContractPresent":true|} validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentMaterialPresent":true|}
        validation_json;
      assert_contains_text label
        {|"selectedEntryCommitmentStatus":"adapter-selected-entry-material-bound-as-redacted-proof-input"|}
        validation_json;
      assert_contains_text label {|"membershipProofRequired":true|}
        validation_json;
      assert_contains_text label {|"membershipProofMaterialized":true|}
        validation_json;
      assert_contains_text label
        {|"membershipProofStatus":"adapter-membership-proof-witness-input-materialized"|}
        validation_json;
      assert_contains_text label
        {|"selectedValueMembershipBindingRequired":false|} validation_json;
      assert_contains_text label
        {|"selectedValueMembershipBindingMaterialized":false|} validation_json;
      assert_contains_text label
        {|"selectedValueMembershipBindingStatus":"blocked-map-selected-value-membership-contract-missing"|}
        validation_json;
      assert_contains_text label
        {|"selectedValueBoundaryStatus":"selected-value-boundary-matches-map-value"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-snapshot-commitment"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-selected-entry-commitment"|}
        validation_json;
      assert_contains_text label
        {|"derivationKind":"map-lookup-membership-proof"|} validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-value"|} validation_json;
      assert_not_contains_text label
        {|"derivationKind":"map-lookup-selected-value-membership-binding"|}
        validation_json;
      assert_not_contains_text label "pretend-promoted" validation_json
  | _ ->
      failwith (label ^ " unsupported map lookup fail-closed case " ^ case_name));
  if not duplicate_key_case then (
    let expected_membership_status =
      match case_name with
      | "missing-map-boundary" | "missing-snapshot"
      | "missing-map-value"
      | "selected-value-wrong-domain" ->
          "blocked-map-membership-proof-root-unavailable"
      | "selected-entry-material-mismatch" ->
          "adapter-membership-proof-witness-input-materialized"
      | "malformed-membership-proof-contract" ->
          "blocked-map-membership-proof-contract-missing"
      | "malformed-selected-value-membership-binding-contract" ->
          "adapter-membership-proof-witness-input-materialized"
      | _ -> "blocked-map-membership-proof-selected-entry-unavailable"
    in
    assert_contains_text label
      (if membership_proof_contract_case then
         {|"membershipProofRequired":false|}
       else {|"membershipProofRequired":true|})
      validation_json;
    assert_contains_text label
      (Printf.sprintf {|"membershipProofStatus":"%s"|}
         expected_membership_status)
      validation_json;
    assert_contains_text label
      (if selected_entry_material_mismatch_case then
         {|"selectedValueMembershipBindingStatus":"adapter-selected-value-membership-binding-witness-input-materialized"|}
       else if selected_value_membership_contract_case then
         {|"selectedValueMembershipBindingStatus":"blocked-map-selected-value-membership-contract-missing"|}
       else
         {|"selectedValueMembershipBindingStatus":"blocked-map-membership-proof-not-lowered"|}
      )
      validation_json);
  assert_not_contains_text label
    "adapter-read-only-map-lookup-evidence-complete" validation_json;
  if selected_entry_material_mismatch_case then
    assert_contains_text label
      {|"derivationKind":"map-lookup-selected-value-membership-binding"|}
      validation_json
  else
    assert_not_contains_text label
      {|"derivationKind":"map-lookup-selected-value-membership-binding"|}
      validation_json;
  assert_contains_text label {|"payloadRedacted":true|} validation_json;
  assert_not_contains_text label map_lookup_selected_key_hex validation_json;
  assert_machine_diagnostic_roundtrip label json
    (map_lookup_fail_closed_machine_diagnostics_from_replay_json label json
       payload)

let assert_map_proof_output_invalid_replay label (json : Yojson.Safe.t) =
  let payload = require_json_value label [ "payload" ] json in
  let fixture_id = require_json_string label [ "fixtureId" ] payload in
  let case_name = require_json_string label [ "caseName" ] payload in
  let abi_fixture = require_json_string label [ "abiFixture" ] payload in
  let contract_name = require_json_string label [ "contractName" ] payload in
  let circuit_name = require_json_string label [ "circuitName" ] payload in
  let map_name = require_json_string label [ "mapName" ] payload in
  let expected_phase =
    require_json_string label [ "expectedFailure"; "phase" ] json
  in
  let expected_code =
    require_json_string label [ "expectedFailure"; "code" ] json
  in
  if not (String.equal expected_phase "proof-output") then
    failwith (label ^ " expected map proof-output replay to fail in proof-output");
  let fixture =
    match
      Model.map_proof_output_fixtures ()
      |> List.find_opt (fun fixture ->
             String.equal fixture.Model.map_proof_output_fixture_id fixture_id)
    with
    | Some fixture -> fixture
    | None -> failwith (label ^ " unknown map proof-output fixture " ^ fixture_id)
  in
  if
    not
      (String.equal case_name fixture.Model.map_proof_output_case_name
      && String.equal abi_fixture fixture.abi_fixture_name
      && String.equal contract_name fixture.contract_name
      && String.equal circuit_name fixture.circuit_name
      && String.equal map_name fixture.map_name)
  then failwith (label ^ " map proof-output fixture payload metadata changed");
  let _abi, output_contract, _proof_output, proof_output_text =
    map_proof_output_artifacts label fixture
  in
  let expected_proof_output_artifact =
    sha256_status_json
      ~name:
        ("map-proof-output-" ^ fixture.Model.map_proof_output_case_name
       ^ ".proof.json")
      proof_output_text
  in
  if
    require_json_value label [ "proofOutputArtifact" ] payload
    <> expected_proof_output_artifact
  then failwith (label ^ " map proof-output artifact digest changed");
  assert_non_null
    [ "payload"; "proofRunnerOutputContractArtifact"; "contentDigest" ]
    json;
  assert_non_null [ "artifactDigests"; "proofOutput"; "contentDigest" ] json;
  assert_bool [ "payload"; "proofOutputPayloadRedacted" ] true json;
  assert_string [ "payload"; "duplicateKeyDigestAlgorithm" ]
    fixture.duplicate_key_digest_algorithm json;
  assert_private_values_redacted label payload;
  let wrapper_text = Yojson.Safe.to_string json in
  let lower_unprefixed = map_proof_output_duplicate_key_hex in
  let upper_unprefixed = String.uppercase_ascii lower_unprefixed in
  let lower_prefixed = "0x" ^ lower_unprefixed in
  let upper_prefixed = "0x" ^ upper_unprefixed in
  let distinct_unprefixed = map_proof_output_distinct_key_hex in
  let distinct_upper_unprefixed = String.uppercase_ascii distinct_unprefixed in
  let distinct_prefixed = "0x" ^ distinct_unprefixed in
  let distinct_upper_prefixed = "0x" ^ distinct_upper_unprefixed in
  assert_not_contains_text label lower_prefixed wrapper_text;
  assert_not_contains_text label upper_prefixed wrapper_text;
  assert_not_contains_text label lower_unprefixed wrapper_text;
  assert_not_contains_text label upper_unprefixed wrapper_text;
  assert_not_contains_text label distinct_prefixed wrapper_text;
  assert_not_contains_text label distinct_upper_prefixed wrapper_text;
  assert_not_contains_text label distinct_unprefixed wrapper_text;
  assert_not_contains_text label distinct_upper_unprefixed wrapper_text;
  let dir = make_temp_dir "cabol_generated_map_proof_output_replay" in
  let proof_output_path = Filename.concat dir "map-proof-output.proof.json" in
  write_text_file proof_output_path proof_output_text;
  let validation, failures =
    Cabol_midnight.Backend.proof_output_validation_json
      ~expected_circuit:circuit_name ~output_contract
      ~proof_output:proof_output_path ~proof_output_file_failures:[]
  in
  if failures = [] then
    failwith (label ^ " map proof-output replay unexpectedly validated");
  let expected_failure_fragment =
    map_proof_output_expected_failure_fragment fixture expected_code
  in
  assert_contains_text label expected_failure_fragment
    (String.concat "\n" failures);
  assert_string [ "status" ] "proof-output-schema-invalid" validation;
  assert_bool [ "structuredMapLedgerWriteOutputsRequired" ] true validation;
  assert_int [ "expectedMapLedgerWriteOutputCount" ] 2 validation;
  assert_int [ "observedMapLedgerWriteOutputCount" ]
    (map_proof_output_expected_observed_count fixture)
    validation;
  assert_string [ "mapLedgerWriteDuplicateKeyPolicy" ]
    "reject-duplicate-normalized-map-output-keys-v1" validation;
  assert_string [ "mapLedgerWriteDuplicateKeyPolicyPhase" ] "proof-output"
    validation;
  assert_string [ "mapLedgerWriteDuplicateKeyPolicyStatus" ]
    "proof-output-rejects-duplicate-normalized-map-keys-before-verifier"
    validation;
  assert_string [ "mapLedgerWriteDuplicateKeyFailureCode" ]
    "official-proof-runner-output-duplicate-map-key" validation;
  let duplicate_key_count =
    map_proof_output_expected_duplicate_key_count fixture
  in
  assert_int [ "duplicateMapLedgerWriteKeyMapCount" ] duplicate_key_count
    validation;
  (match
     ( duplicate_key_count,
       require_json_list label [ "duplicateMapLedgerWriteKeyMaps" ] validation
     )
   with
  | 0, [] -> ()
  | 1, [ `String actual ] when String.equal actual map_name -> ()
  | _, maps ->
      failwith
        (Printf.sprintf "%s expected duplicate map count %d, got %s" label
           duplicate_key_count (Yojson.Safe.to_string (`List maps))));
  assert_bool [ "payloadRedacted" ] true validation;
  let validation_text = Yojson.Safe.to_string validation in
  assert_not_contains_text label lower_prefixed validation_text;
  assert_not_contains_text label upper_prefixed validation_text;
  assert_not_contains_text label lower_unprefixed validation_text;
  assert_not_contains_text label upper_unprefixed validation_text;
  assert_not_contains_text label distinct_prefixed validation_text;
  assert_not_contains_text label distinct_upper_prefixed validation_text;
  assert_not_contains_text label distinct_unprefixed validation_text;
  assert_not_contains_text label distinct_upper_unprefixed validation_text;
  assert_machine_diagnostic_roundtrip label json
    (map_proof_output_machine_diagnostics_from_replay_json label json payload)

let assert_invalid_replay_json label (json : Yojson.Safe.t) =
  assert_string [ "format" ] "cabol-generated-invalid-profile-replay" json;
  assert_int [ "version" ] 1 json;
  assert_bool [ "requiresRandomGenerator" ] false json;
  assert_bool [ "redaction"; "privatePayloadsRedacted" ] true json;
  assert_string [ "diagnosticRoundtrip"; "schema" ]
    "stable-machine-diagnostic-v1" json;
  assert_string [ "diagnosticRoundtrip"; "assertionSurface" ]
    "phase-code-location" json;
  assert_bool [ "diagnosticRoundtrip"; "humanMessageAsserted" ] false json;
  assert_string [ "diagnosticRoundtrip"; "status" ] "captured" json;
  let observed_count =
    require_json_int label [ "diagnosticRoundtrip"; "observedDiagnosticCount" ]
      json
  in
  let machine_diagnostic_count =
    require_json_list label [ "machineDiagnostics" ] json |> List.length
  in
  if observed_count <> machine_diagnostic_count then
    failwith
      (Printf.sprintf
         "%s observedDiagnosticCount %d did not match %d machineDiagnostics \
          rows"
         label observed_count machine_diagnostic_count);
  if observed_count < 1 then
    failwith (label ^ " replay must record at least one machine diagnostic");
  assert_string [ "artifactDigests"; "replayPayload"; "digestAlgorithm" ]
    "sha256" json;
  let expected_digest =
    require_json_string label
      [ "artifactDigests"; "replayPayload"; "contentDigest" ]
      json
  in
  let payload = require_json_value label [ "payload" ] json in
  let actual_digest =
    Cabol_midnight.Backend.sha256_hex (Yojson.Safe.to_string payload)
  in
  if not (String.equal expected_digest actual_digest) then
    failwith
      (Printf.sprintf
         "%s replay payload digest changed: expected %s got %s" label
         expected_digest actual_digest);
  (match require_json_string label [ "payloadKind" ] json with
  | "source" -> assert_source_invalid_replay label json
  | "scenario" -> assert_scenario_invalid_replay label json
  | "map-abi-contract" -> assert_map_abi_contract_invalid_replay label json
  | "map-proof-spoof" -> assert_map_proof_spoof_invalid_replay label json
  | "map-lookup-fail-closed" ->
      assert_map_lookup_fail_closed_invalid_replay label json
  | "map-proof-output" -> assert_map_proof_output_invalid_replay label json
  | "direct-emitter" -> assert_direct_emitter_invalid_replay label json
  | kind -> failwith (label ^ " unsupported invalid replay payload " ^ kind))

let invalid_replay_coverage_cases cfg =
  let case ?(iteration = -1) family payload =
    invalid_case ~seed:cfg.seed ~iteration ~family payload
  in
  let base_cases =
    [
      case ~iteration:(-101) Model.Invalid_family_target
        (Model.Invalid_program_payload (Model.invalid_target_program ()));
      case ~iteration:(-102) Model.Invalid_family_old_midnight_syntax
        (Model.Invalid_program_payload (Model.invalid_old_hash_call_program ()));
      case ~iteration:(-103) Model.Invalid_family_byte_scalar_type
        (Model.Invalid_program_payload
           (Model.invalid_mixed_zk_storage_sugar_fixture_program ()));
      case ~iteration:(-104) Model.Invalid_family_duplicate_entry_point
        (Model.Invalid_program_payload
           (Model.invalid_duplicate_entry_point_program ()));
      case ~iteration:(-105) Model.Invalid_family_duplicate_entry_argument
        (Model.Invalid_program_payload
           (Model.invalid_duplicate_entry_argument_program ()));
      case ~iteration:(-106) Model.Invalid_family_overwide_boundary
        (Model.Invalid_scenario_payload (Model.overwide_boundary_scenario ()));
      case ~iteration:(-107) Model.Invalid_family_overwide_boundary
        (Model.Invalid_scenario_payload
           (Model.overwide_witness_return_scenario ()));
      case ~iteration:(-108) Model.Invalid_family_malformed_direct_emitter
        (Model.Invalid_direct_emitter_payload
           (List.hd (Model.malformed_direct_emitter_fixtures ())));
    ]
  in
  let map_abi_cases =
    Model.map_abi_contract_fixtures ()
    |> List.mapi (fun index fixture ->
           case ~iteration:(-200 - index) Model.Invalid_family_map_abi_contract
             (Model.Invalid_map_abi_contract_payload fixture))
  in
  let map_spoof_cases =
    Model.map_proof_spoof_fixtures ()
    |> List.mapi (fun index fixture ->
           case ~iteration:(-300 - index) Model.Invalid_family_map_proof_spoof
             (Model.Invalid_map_proof_spoof_payload fixture))
  in
  let map_lookup_fail_closed_cases =
    Model.map_lookup_fail_closed_fixtures ()
    |> List.mapi (fun index fixture ->
           case ~iteration:(-400 - index)
             Model.Invalid_family_map_lookup_fail_closed
             (Model.Invalid_map_lookup_fail_closed_payload fixture))
  in
  let map_proof_output_cases =
    Model.map_proof_output_fixtures ()
    |> List.mapi (fun index fixture ->
           case ~iteration:(-450 - index)
             Model.Invalid_family_map_proof_output
             (Model.Invalid_map_proof_output_payload fixture))
  in
  let map_boundary_replay_cases =
    generated_map_replay_cases
    |> List.mapi (fun case_index replay_case ->
           generated_map_boundary_invalid_scenarios replay_case
           |> List.mapi (fun scenario_index scenario ->
                  case
                    ~iteration:(-500 - (case_index * 100) - scenario_index)
                    Model.Invalid_family_malformed_map_payload
                    (Model.Invalid_scenario_payload scenario)))
    |> List.concat
  in
  base_cases @ map_abi_cases @ map_spoof_cases
  @ map_lookup_fail_closed_cases @ map_proof_output_cases
  @ map_boundary_replay_cases

let assert_replay_coverage labels =
  let has replay_kind =
    List.exists
      (fun (_path, json) ->
        json_string_path json [ "replayKind" ] = Some replay_kind)
      labels
  in
  [
    "parser";
    "validation";
    "lowerer";
    "input-adapter";
    "proof-setup";
    "proof-output";
    "direct-emitter";
  ]
  |> List.iter (fun replay_kind ->
         if not (has replay_kind) then
           failwith
             ("generated invalid replay property did not cover "
            ^ replay_kind))

let invalid_replay_file_exact_count result =
  result.Cabol_midnight.Replay_file.files
  |> List.fold_left
       (fun count file ->
         if file.Cabol_midnight.Replay_file.exact_replay then count + 1
         else count)
       0

let assert_payload_kind_production_exact label payload_kind
    (result : Cabol_midnight.Replay_file.result) =
  let matched_files =
    result.files
    |> List.filter_map (fun file ->
           match
             Yojson.Safe.from_file file.Cabol_midnight.Replay_file.path
           with
           | json when json_string_path json [ "payloadKind" ] = Some payload_kind ->
               Some file
           | _ -> None)
  in
  if matched_files = [] then
    failwith
      (Printf.sprintf "%s production replay should include %s files" label
         payload_kind);
  matched_files
  |> List.iter (fun file ->
         if not file.Cabol_midnight.Replay_file.exact_replay then
           failwith
             (Printf.sprintf
                "%s production replay did not exact-check %s file %s" label
                payload_kind file.Cabol_midnight.Replay_file.path))

let assert_production_replay_summary_fields label result ~supported ~valid
    ~invalid ~skipped ~exact ~generic =
  let summary = Cabol_midnight.Replay_file.to_yojson result in
  assert_int [ "supportedCount" ] supported summary;
  assert_int [ "supportedFileCount" ] supported summary;
  assert_int [ "validCount" ] valid summary;
  assert_int [ "validFileCount" ] valid summary;
  assert_int [ "invalidCount" ] invalid summary;
  assert_int [ "invalidFileCount" ] invalid summary;
  assert_int [ "skippedJsonCount" ] skipped summary;
  assert_int [ "skippedFileCount" ] skipped summary;
  assert_int [ "unsupportedFileCount" ] skipped summary;
  assert_int [ "totalFileCount" ]
    (List.length result.Cabol_midnight.Replay_file.files)
    summary;
  assert_int [ "exactReplayCount" ] exact summary;
  assert_int [ "genericReplayCount" ] generic summary;
  assert_int [ "exactReplayCount" ]
    (Cabol_midnight.Replay_file.exact_replay_count result)
    summary;
  assert_int [ "genericReplayCount" ]
    (Cabol_midnight.Replay_file.generic_replay_count result)
    summary;
  assert_string [ "status" ]
    (if Cabol_midnight.Replay_file.has_errors result then "failed" else "ok")
    summary;
  match json_list_path summary [ "files" ] with
  | Some files
    when List.length files
         = List.length result.Cabol_midnight.Replay_file.files ->
      ()
  | Some files ->
      failwith
        (Printf.sprintf
           "%s replay summary files length %d, expected %d" label
           (List.length files)
           (List.length result.Cabol_midnight.Replay_file.files))
  | None -> failwith (label ^ " replay summary missing files array")

let assert_production_generated_invalid_replay_summary label output_dir
    expected_count =
  let result = Cabol_midnight.Replay_file.replay_path output_dir in
  if Cabol_midnight.Replay_file.has_errors result then
    failwith
      (Printf.sprintf "%s production replay failed: %s" label
         (Cabol_midnight.Replay_file.human_summary result));
  if result.supported_count <> expected_count then
    failwith
      (Printf.sprintf "%s production replay supported %d files, expected %d"
         label result.supported_count expected_count);
  if result.valid_count <> expected_count || result.invalid_count <> 0 then
    failwith
      (Printf.sprintf
         "%s production replay validity mismatch: valid=%d invalid=%d expected valid=%d"
         label result.valid_count result.invalid_count expected_count);
  if invalid_replay_file_exact_count result = 0 then
    failwith
      (label ^ " production replay should exact-rerun generated source files");
  [
    "direct-emitter";
    "map-abi-contract";
    "map-proof-spoof";
    "map-lookup-fail-closed";
    "map-proof-output";
  ]
  |> List.iter (fun payload_kind ->
         assert_payload_kind_production_exact label payload_kind result);
  let exact_count = invalid_replay_file_exact_count result in
  assert_production_replay_summary_fields label result ~supported:expected_count
    ~valid:expected_count ~invalid:0 ~skipped:0
    ~exact:exact_count ~generic:(expected_count - exact_count)

let tamper_invalid_replay_payload_digest label json =
  let artifact_digests =
    require_json_value label [ "artifactDigests" ] json
  in
  let replay_payload =
    require_json_value label
      [ "artifactDigests"; "replayPayload" ]
      json
  in
  let tampered_replay_payload =
    replace_json_field "contentDigest"
      (`String
        "0000000000000000000000000000000000000000000000000000000000000000")
      replay_payload
  in
  let tampered_artifact_digests =
    replace_json_field "replayPayload" tampered_replay_payload
      artifact_digests
  in
  replace_json_field "artifactDigests" tampered_artifact_digests json

let assert_production_generated_invalid_replay_tamper label replay_files =
  match replay_files with
  | [] -> failwith (label ^ " expected at least one replay file to tamper")
  | (path, json) :: _ ->
      let dir = make_temp_dir "cabol_generated_invalid_replay_tamper" in
      let tampered_path =
        Filename.concat dir
          ("tampered-" ^ sanitize_filename (Filename.basename path))
      in
      let tampered = tamper_invalid_replay_payload_digest label json in
      write_text_file tampered_path (Yojson.Safe.pretty_to_string tampered ^ "\n");
      let result = Cabol_midnight.Replay_file.replay_path tampered_path in
      if result.invalid_count <> 1 || not (Cabol_midnight.Replay_file.has_errors result)
      then
        failwith
          (Printf.sprintf
             "%s tampered replay digest unexpectedly passed: %s" label
             (Cabol_midnight.Replay_file.human_summary result));
      let errors =
        result.files
        |> List.concat_map (fun file -> file.Cabol_midnight.Replay_file.errors)
        |> String.concat "\n"
      in
      assert_contains_text label
        "artifactDigests.replayPayload.contentDigest" errors

let assert_generated_model_invalid_replays cfg =
  let generated_cases =
    Model.generated_invalid_profile_cases ~seed:cfg.seed ~count:cfg.count
  in
  if generated_cases = [] then failwith "generated invalid replay family is empty";
  let output_dir = generated_invalid_replay_output_dir cfg in
  let cases = generated_cases @ invalid_replay_coverage_cases cfg in
  let replay_files =
    cases
    |> List.mapi (fun index case ->
           let result = Model.shrink_invalid_profile_case case in
           let path, _json =
             write_invalid_replay_file cfg
               ~property:property_generated_model_invalid_replays
               ~output_dir ~replay_index:index result
           in
           let json = Yojson.Safe.from_file path in
           assert_invalid_replay_json
             (Printf.sprintf "invalid replay %d" index)
             json;
           (path, json))
  in
  assert_replay_coverage replay_files;
  assert_production_generated_invalid_replay_summary
    "generated invalid replay production validator" output_dir
    (List.length replay_files);
  assert_production_generated_invalid_replay_tamper
    "generated invalid replay production validator" replay_files;
  output_dir

let generated_invalid_replay_input_files cfg =
  let replay_input =
    match cfg.replay_input_path with
    | Some path -> path
    | None ->
        failwith
          ("--replay-input PATH is required for "
         ^ property_generated_model_invalid_replay_file)
  in
  if not (Sys.file_exists replay_input) then
    failwith ("generated invalid replay input not found: " ^ replay_input)
  else if Sys.is_directory replay_input then
    let files =
      Sys.readdir replay_input
      |> Array.to_list
      |> List.filter (String.ends_with ~suffix:".json")
      |> List.sort String.compare
      |> List.map (Filename.concat replay_input)
    in
    if files = [] then
      failwith
        ("generated invalid replay input directory has no JSON files: "
       ^ replay_input)
    else files
  else [ replay_input ]

let assert_generated_model_invalid_replay_file cfg =
  let replay_files = generated_invalid_replay_input_files cfg in
  replay_files
  |> List.iteri (fun index path ->
         let json =
           try Yojson.Safe.from_file path
           with exn ->
             failwith
               (Printf.sprintf "invalid replay file %s failed to parse: %s"
                  path (Printexc.to_string exn))
         in
         assert_invalid_replay_json
           (Printf.sprintf "invalid replay file %d %s" index
              (Filename.basename path))
           json);
  List.length replay_files

let replay_directory_snapshot ?(normalize = fun content -> content) dir =
  Sys.readdir dir |> Array.to_list |> List.sort String.compare
  |> List.map (fun name ->
         (name, normalize (read_file (Filename.concat dir name))))

let rec assert_replay_directory_snapshots_equal ?(label = "generated replay")
    left right =
  match (left, right) with
  | [], [] -> ()
  | (left_name, left_content) :: left_rest,
    (right_name, right_content) :: right_rest ->
      if not (String.equal left_name right_name) then
        failwith
          (Printf.sprintf
             "%s determinism changed filename: %S vs %S" label left_name
             right_name);
      if not (String.equal left_content right_content) then
        failwith
          (Printf.sprintf "%s determinism changed content for %s" label
             left_name);
      assert_replay_directory_snapshots_equal ~label left_rest right_rest
  | [], (right_name, _) :: _ ->
      failwith
        (Printf.sprintf "%s determinism produced extra right file %s" label
           right_name)
  | (left_name, _) :: _, [] ->
      failwith
        (Printf.sprintf "%s determinism dropped left file %s" label left_name)

let assert_generated_model_invalid_replay_determinism cfg =
  let left_dir = make_temp_dir "cabol_generated_invalid_replay_determinism_left" in
  let right_dir =
    make_temp_dir "cabol_generated_invalid_replay_determinism_right"
  in
  let left_cfg = { cfg with replay_output_dir = Some left_dir } in
  let right_cfg = { cfg with replay_output_dir = Some right_dir } in
  let left_output = assert_generated_model_invalid_replays left_cfg in
  let right_output = assert_generated_model_invalid_replays right_cfg in
  let left_snapshot = replay_directory_snapshot left_output in
  let right_snapshot = replay_directory_snapshot right_output in
  if left_snapshot = [] then
    failwith "generated invalid replay determinism produced no replay files";
  assert_replay_directory_snapshots_equal
    ~label:"generated invalid replay" left_snapshot right_snapshot;
  (left_output, right_output, List.length left_snapshot)

let object_string_field name fields =
  match List.assoc_opt name fields with Some (`String value) -> Some value | _ -> None

let object_bool_field name fields =
  match List.assoc_opt name fields with Some (`Bool value) -> Some value | _ -> None

let generated_replay_temp_string text =
  contains_substring "cabol_generated_property_" text
  || contains_substring "cabol_midnight_replay_determinism_" text

let generated_path_string text =
  generated_replay_temp_string text
  || contains_substring "/direct-zkir/official/" text
  || contains_substring "\\direct-zkir\\official\\" text

let path_derived_artifact_digest fields =
  match object_string_field "path" fields with
  | Some path ->
      generated_path_string path
      || List.exists
           (fun suffix -> String.ends_with ~suffix path)
           [
             ".bzkir";
             ".prover";
             ".verifier";
             "contract.midnight-replay-input.json";
             "contract.midnight-proof-runner-replay.json";
             "contract.direct-zkir-comparison.json";
             "contract.proof-artifacts.json";
             "run.proof.json";
             "run.verification.json";
           ]
  | None -> false

let generated_replay_path_field = function
  | "path" | "replayInputPath" | "runnerCommand" | "toolCommand"
  | "toolName" | "command" ->
      true
  | _ -> false

let generated_replay_path_digest_field = function
  | "planDigest" | "commandDigest" | "stdoutDigest"
  | "stderrDigest" | "replayInputDigest" | "proofOutputDigest"
  | "verificationOutputDigest" ->
      true
  | _ -> false

let generated_replay_digest_field ~path_derived_digest
    ~redacted_stream_digest name value =
  match value with
  | `String _ ->
      (path_derived_digest
      && (String.equal name "contentDigest"
          || String.equal name "expectedContentDigest"))
      || generated_replay_path_digest_field name
      || String.equal name "preReplayProofArtifactIndex"
      || (redacted_stream_digest && String.equal name "digest")
  | _ -> false

let rec normalize_generated_positive_replay_json = function
  | `Assoc fields ->
      let path_derived_digest = path_derived_artifact_digest fields in
      let redacted_stream_digest =
        match object_bool_field "redacted" fields with Some true -> true | _ -> false
      in
      `Assoc
        (List.map
           (fun (name, value) ->
             if generated_replay_path_field name then
               (name, `String "<generated-path>")
             else if
               generated_replay_digest_field ~path_derived_digest
                 ~redacted_stream_digest name value
             then (name, `String "<path-derived-digest>")
             else (name, normalize_generated_positive_replay_json value))
           fields)
  | `List values ->
      `List (List.map normalize_generated_positive_replay_json values)
  | `String text when generated_path_string text ->
      `String "<generated-path>"
  | json -> json

let normalize_generated_positive_replay_content content =
  try
    content |> Yojson.Safe.from_string
    |> normalize_generated_positive_replay_json
    |> Yojson.Safe.pretty_to_string
  with _ -> content

let replay_program_for_scenario = function
  | Verified_ledger_success | Ledger_snapshot_overflow ->
      parse_rendered_source "verified read-only ledger model"
        (render_positive_or_fail "verified read-only ledger model"
           (Model.midnight_read_only_ledger_program ()))
  | Verified_disclosed_write_success ->
      parse_rendered_source "verified disclosed ledger write model"
        (render_positive_or_fail "verified disclosed ledger write model"
           (Model.midnight_disclosed_ledger_write_program ()))
  | Verified_disclosed_bytes_success ->
      parse_rendered_source "verified disclosed byte ledger write model"
        (render_positive_or_fail "verified disclosed byte ledger write model"
           (Model.midnight_disclosed_ledger_bytes_program ()))
  | Verified_disclosed_field_success ->
      parse_rendered_source "verified disclosed Field ledger write model"
        (render_positive_or_fail "verified disclosed Field ledger write model"
           (Model.midnight_disclosed_ledger_field_program ()))
  | Verified_branch_field_ledger_write_success ->
      parse_rendered_source "verified branch Field ledger write model"
        (render_positive_or_fail "verified branch Field ledger write model"
           (Model.midnight_branch_same_target_ledger_field_program ()))
  | Verified_branch_boolean_ledger_write_success ->
      parse_rendered_source "verified branch Boolean ledger write model"
        (render_positive_or_fail "verified branch Boolean ledger write model"
           (Model.midnight_branch_same_target_ledger_boolean_program ()))
  | Verified_branch_bytes_ledger_write_success ->
      parse_rendered_source "verified branch bytes ledger write model"
        (render_positive_or_fail "verified branch bytes ledger write model"
           (Model.midnight_branch_same_target_ledger_bytes_program ()))
  | Verified_boolean_binary_success ->
      parse_rendered_source "verified Boolean binary branch-return model"
        (render_positive_or_fail "verified Boolean binary branch-return model"
           (Model.midnight_boolean_binary_program ()))
  | Verified_field_equality_success ->
      parse_rendered_source "verified Field equality branch-return model"
        (render_positive_or_fail "verified Field equality branch-return model"
           (Model.midnight_field_equality_program ()))
  | Verified_witness_hash_disclose_success | Witness_hash_short_return ->
      parse_rendered_source "verified witness hash disclosure model"
        (render_positive_or_fail "verified witness hash disclosure model"
           (Model.midnight_witness_hash_disclosure_program ()))
  | Verified_ledger_bytes_success | Ledger_bytes_short_snapshot ->
      parse_rendered_source "verified byte ledger model"
        (render_positive_or_fail "verified byte ledger model"
           (Model.midnight_read_only_ledger_bytes_program ()))
  | Verified_ledger_group_leaf_success ->
      parse_rendered_source "verified group-leaf ledger model"
        (render_positive_or_fail "verified group-leaf ledger model"
           (Model.midnight_read_only_ledger_group_leaf_program ()))
  | Verified_field_identity_success | Field_identity_over_modulus
  | Field_identity_wrong_domain ->
      parse_rendered_source "verified Field identity model"
        (render_positive_or_fail "verified Field identity model"
           (Model.midnight_field_identity_program ()))
  | Verified_boolean_identity_success | Verified_boolean_identity_false_success
  | Boolean_identity_wrong_domain ->
      parse_rendered_source "verified Boolean identity model"
        (render_positive_or_fail "verified Boolean identity model"
           (Model.midnight_boolean_identity_program ()))
  | Verified_byte_identity_success | Byte_identity_short_input ->
      parse_rendered_source "verified byte identity model"
        (render_positive_or_fail "verified byte identity model"
           (Model.midnight_byte_identity_program ()))
  | Verified_byte5_identity_success ->
      parse_rendered_source "verified Bytes<5> identity model"
        (render_positive_or_fail "verified Bytes<5> identity model"
           (Model.midnight_byte5_identity_program ()))
  | Verified_uint64_identity_success | Uint64_identity_negative
  | Uint64_identity_overflow ->
      parse_rendered_source "verified Uint64 identity model"
        (render_positive_or_fail "verified Uint64 identity model"
           (Model.midnight_uint64_identity_program ()))
  | Verified_byte_constant_success ->
      parse_rendered_source "verified byte constant model"
        (render_positive_or_fail "verified byte constant model"
           (Model.midnight_fixed_byte_constant_program ()))
  | Verified_string_fixed_byte_concat_success ->
      parse_rendered_source "verified STRING fixed-byte concat model"
        (render_positive_or_fail "verified STRING fixed-byte concat model"
           (Model.midnight_string_fixed_byte_concat_program ()))
  | Verified_constant_bytes_concat_success ->
      parse_rendered_source "verified constant byte concat model"
        (render_positive_or_fail "verified constant byte concat model"
           (Model.midnight_constant_bytes_concat_program ()))
  | Verified_runtime_string_delimiter_success ->
      parse_rendered_source "verified runtime STRING delimiter model"
        (render_positive_or_fail "verified runtime STRING delimiter model"
           (Model.midnight_runtime_string_delimiter_program ()))
  | Verified_runtime_unstring_delimiter_success ->
      parse_rendered_source "verified runtime UNSTRING delimiter model"
        (render_positive_or_fail "verified runtime UNSTRING delimiter model"
           (Model.midnight_runtime_unstring_delimiter_program ()))
  | Verified_runtime_string_pointer_success ->
      parse_rendered_source "verified runtime STRING pointer model"
        (render_positive_or_fail "verified runtime STRING pointer model"
           (Model.midnight_runtime_string_pointer_program ()))
  | Verified_runtime_unstring_pointer_success ->
      parse_rendered_source "verified runtime UNSTRING pointer model"
        (render_positive_or_fail "verified runtime UNSTRING pointer model"
           (Model.midnight_runtime_unstring_pointer_program ()))
  | Verified_fixed_byte_length_success ->
      parse_rendered_source "verified fixed-byte LENGTH OF model"
        (render_positive_or_fail "verified fixed-byte LENGTH OF model"
           (Model.midnight_fixed_byte_length_program ()))
  | Verified_vector_length_success ->
      parse_rendered_source "verified vector LENGTH OF model"
        (render_positive_or_fail "verified vector LENGTH OF model"
           (Model.midnight_vector_length_program ()))
  | Verified_vector_index_success ->
      parse_rendered_source "verified vector indexed-read model"
        (render_positive_or_fail "verified vector indexed-read model"
           (Model.midnight_vector_index_program ()))
  | Verified_fixed_byte_slice_success ->
      parse_rendered_source "verified fixed-byte SLICE-BYTES model"
        (render_positive_or_fail "verified fixed-byte SLICE-BYTES model"
           (Model.midnight_fixed_byte_slice_program ()))
  | Verified_fixed_byte_index_success ->
      parse_rendered_source "verified fixed-byte indexed-read model"
        (render_positive_or_fail "verified fixed-byte indexed-read model"
           (Model.midnight_fixed_byte_index_program ()))
  | Verified_inspect_replacing_success ->
      parse_rendered_source "verified INSPECT REPLACING model"
        (render_positive_or_fail "verified INSPECT REPLACING model"
           (Model.midnight_inspect_replacing_program ()))
  | Verified_inspect_replacing_first_success ->
      parse_rendered_source "verified INSPECT REPLACING FIRST model"
        (render_positive_or_fail "verified INSPECT REPLACING FIRST model"
           (Model.midnight_inspect_replacing_first_program ()))
  | Verified_inspect_replacing_leading_success ->
      parse_rendered_source "verified INSPECT REPLACING LEADING model"
        (render_positive_or_fail "verified INSPECT REPLACING LEADING model"
           (Model.midnight_inspect_replacing_leading_program ()))
  | Verified_inspect_tallying_success ->
      parse_rendered_source "verified INSPECT TALLYING model"
        (render_positive_or_fail "verified INSPECT TALLYING model"
           (Model.midnight_inspect_tallying_program ()))
  | Verified_boolean_value_constant_success ->
      parse_rendered_source "verified Boolean value constant model"
        (render_positive_or_fail "verified Boolean value constant model"
           (Model.midnight_boolean_value_constant_program ()))
  | Verified_field_constant_success ->
      parse_rendered_source "verified Field constant model"
        (render_positive_or_fail "verified Field constant model"
           (Model.midnight_field_constant_program ()))
  | Verified_uint64_constant_arithmetic_success ->
      parse_rendered_source "verified Uint64 constant arithmetic model"
        (render_positive_or_fail "verified Uint64 constant arithmetic model"
           (Model.midnight_uint64_constant_arithmetic_program ()))
  | Verified_uint64_guarded_increment_success ->
      parse_rendered_source "verified Uint64 guarded increment model"
        (render_positive_or_fail "verified Uint64 guarded increment model"
           (Model.midnight_uint64_guarded_increment_program ()))
  | Verified_uint64_guarded_decrement_success ->
      parse_rendered_source "verified Uint64 guarded decrement model"
        (render_positive_or_fail "verified Uint64 guarded decrement model"
           (Model.midnight_uint64_guarded_decrement_program ()))
  | Verified_uint64_guarded_add_delta_success ->
      parse_rendered_source "verified Uint64 guarded add-delta model"
        (render_positive_or_fail "verified Uint64 guarded add-delta model"
           (Model.midnight_uint64_guarded_add_delta_program ()))
  | Verified_uint64_guarded_reversed_add_delta_success ->
      parse_rendered_source "verified Uint64 guarded reversed add-delta model"
        (render_positive_or_fail
           "verified Uint64 guarded reversed add-delta model"
           (Model.midnight_uint64_guarded_reversed_add_delta_program ()))
  | Verified_uint64_guarded_subtract_delta_success ->
      parse_rendered_source "verified Uint64 guarded subtract-delta model"
        (render_positive_or_fail
           "verified Uint64 guarded subtract-delta model"
           (Model.midnight_uint64_guarded_subtract_delta_program ()))
  | Verified_unit_exit_success ->
      parse_rendered_source "verified unit EXIT-CIRCUIT model"
        (render_positive_or_fail "verified unit EXIT-CIRCUIT model"
           (Model.midnight_unit_exit_program ()))
  | Verified_unit_goback_success ->
      parse_rendered_source "verified unit GOBACK model"
        (render_positive_or_fail "verified unit GOBACK model"
           (Model.midnight_unit_goback_program ()))
  | Verified_map_insert_success ->
      parse_map_ledger_write_program generated_map_insert_case
  | Verified_incomplete_replay_coverage | Verified_bulletin_bundle_success ->
      parse_rendered_source "verified privacy bulletin board model"
        (render_positive_or_fail "verified privacy bulletin board model"
           (Model.midnight_privacy_bulletin_board_program ()))
  | Static_readiness | Successful_replay | Verified_success | Overwide_public_input
  | Replay_invalid_json | Replay_top_level_array
  | Replay_missing_entry_arguments_section | Proof_output_circuit_mismatch
  | Proof_output_not_object | Verification_circuit_mismatch
  | Verification_output_not_object | Verification_success_conflict
  | Verification_success_not_boolean | Verifier_reject | Contract_reject ->
      parse_pure_hash_commitment ()

let rec replay_value_of_model_scenario_value label = function
  | Model.Scenario_integer { value; _ } ->
      replay_value_integer (string_of_int value)
  | Model.Scenario_integer_text { integer_text; _ } ->
      let integer_text = String.trim integer_text in
      if String.equal integer_text "" then
        failwith (label ^ " decimal-text integer replay input is empty");
      replay_value_integer integer_text
  | Model.Scenario_boolean { value; _ } -> replay_value_boolean value
  | Model.Scenario_field_integer_text { integer_text; _ } ->
      let integer_text = String.trim integer_text in
      if String.equal integer_text "" then
        failwith (label ^ " decimal-text Field replay input is empty");
      replay_value_integer integer_text
  | Model.Scenario_bytes_hex { bytes_hex; _ } -> replay_value_bytes_hex bytes_hex
  | Model.Scenario_vector_elements { elements; _ } ->
      `Assoc
        [
          ( "vectorElements",
            `List (List.map (replay_value_of_model_scenario_value label) elements)
          );
        ]
  | Model.Scenario_map_entries _ ->
      failwith
        (label
       ^ " map scenario values are not supported by the single replay input \
          adapter")

let replay_value_of_model_scenario_input label input =
  replay_value_of_model_scenario_value label input.Model.value

let model_replay_input_row_from_abi label ~adapter_kind (input, row) =
  let compact_name =
    abi_row_compact_name ~adapter_kind input.Model.compact_name row
  in
  `Assoc
    [
      ("compactName", `String compact_name);
      ("value", replay_value_of_model_scenario_input label input);
    ]

let abi_generated_replay_rows_from_model_scenario label abi model_scenario =
  let _abi_fixture, adapter_kind, entry_name, callback_name =
    scenario_replay_adapter model_scenario
  in
  let rows =
    scenario_abi_rows label abi ~adapter_kind ~entry_name ~callback_name
      model_scenario
    |> List.map (model_replay_input_row_from_abi label ~adapter_kind)
  in
  (adapter_kind, entry_name, rows)

let abi_generated_replay_input_from_model_scenario harness_scenario abi
    model_scenario =
  let label =
    "ABI/model-derived replay input " ^ scenario_name harness_scenario
  in
  let adapter_kind, entry_name, rows =
    abi_generated_replay_rows_from_model_scenario label abi model_scenario
  in
  let circuit =
    match entry_name with
    | Some entry_name -> entry_name
    | None -> model_scenario.entry_point
  in
  match adapter_kind with
  | "entry-arguments" ->
      generated_replay_input_json ~contract:(scenario_contract harness_scenario)
        ~circuit ~entry_arguments:rows ~ledger_snapshots:[]
        ~witness_returns:[]
  | "ledger-snapshots" ->
      generated_replay_input_json ~contract:(scenario_contract harness_scenario)
        ~circuit ~entry_arguments:[] ~ledger_snapshots:rows
        ~witness_returns:[]
  | "witness-return" ->
      generated_replay_input_json ~contract:(scenario_contract harness_scenario)
        ~circuit ~entry_arguments:[] ~ledger_snapshots:[]
        ~witness_returns:rows
  | other -> failwith (label ^ " unsupported model replay adapter " ^ other)

let bulletin_model_replay_scenario harness_scenario ~entry_point
    ~adapter_kind =
  let expected_name =
    Printf.sprintf "%s:%s-%s" (scenario_name harness_scenario) entry_point
      adapter_kind
  in
  let program = Model.midnight_privacy_bulletin_board_program () in
  match
    List.filter
      (fun scenario -> String.equal scenario.Model.scenario_name expected_name)
      program.Model.scenarios
  with
  | [ scenario ] -> scenario
  | [] ->
      failwith
        (Printf.sprintf
           "bulletin replay payload scenario %s is not owned by generated \
            model program %s"
           expected_name program.contract_name)
  | _ :: _ :: _ ->
      failwith
        (Printf.sprintf
           "bulletin replay payload scenario %s is ambiguous in generated \
            model program %s"
           expected_name program.contract_name)

let bulletin_model_replay_rows harness_scenario abi ~entry_point
    ~adapter_kind =
  let model_scenario =
    bulletin_model_replay_scenario harness_scenario ~entry_point
      ~adapter_kind
  in
  let label =
    Printf.sprintf "ABI/model-derived replay input %s/%s/%s"
      (scenario_name harness_scenario) entry_point adapter_kind
  in
  let actual_adapter_kind, _entry_name, rows =
    abi_generated_replay_rows_from_model_scenario label abi model_scenario
  in
  if not (String.equal actual_adapter_kind adapter_kind) then
    failwith
      (Printf.sprintf
         "bulletin replay payload scenario %s expected adapter %s, got %s"
         model_scenario.scenario_name adapter_kind actual_adapter_kind);
  rows

let abi_generated_bulletin_replay_input scenario abi ~circuit =
  let contract = scenario_contract scenario in
  let entry_arguments =
    bulletin_model_replay_rows scenario abi ~entry_point:circuit
      ~adapter_kind:"entry-arguments"
  in
  let ledger_snapshots =
    bulletin_model_replay_rows scenario abi ~entry_point:circuit
      ~adapter_kind:"ledger-snapshots"
  in
  let witness_returns =
    bulletin_model_replay_rows scenario abi ~entry_point:circuit
      ~adapter_kind:"witness-return"
  in
  generated_replay_input_json ~contract ~circuit ~entry_arguments
    ~ledger_snapshots ~witness_returns

let abi_generated_single_replay_input scenario abi =
  match model_scenario_for_replay scenario with
  | Some model_scenario ->
      abi_generated_replay_input_from_model_scenario scenario abi
        model_scenario
  | None -> (
  match scenario with
  | Successful_replay | Verified_success | Overwide_public_input
  | Proof_output_circuit_mismatch | Proof_output_not_object
  | Verification_circuit_mismatch | Verification_output_not_object
  | Verification_success_conflict | Verification_success_not_boolean
  | Verifier_reject | Contract_reject ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_disclosed_write_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_disclosed_bytes_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_disclosed_field_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_branch_field_ledger_write_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_branch_boolean_ledger_write_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_branch_bytes_ledger_write_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_witness_hash_disclose_success | Witness_hash_short_return ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_ledger_success | Ledger_snapshot_overflow
  | Verified_ledger_bytes_success | Ledger_bytes_short_snapshot
  | Verified_ledger_group_leaf_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_field_identity_success | Field_identity_over_modulus
  | Field_identity_wrong_domain | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Boolean_identity_wrong_domain ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Byte_identity_short_input
  | Verified_uint64_identity_success | Uint64_identity_negative
  | Uint64_identity_overflow ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_byte_constant_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_string_fixed_byte_concat_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_constant_bytes_concat_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_fixed_byte_length_success | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_boolean_value_constant_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_map_insert_success | Verified_boolean_binary_success
  | Verified_field_equality_success ->
      failwith
        (scenario_name scenario
       ^ " must be routed through a generated model replay scenario")
  | Verified_incomplete_replay_coverage ->
      abi_generated_bulletin_replay_input scenario abi
        ~circuit:"post_message"
  | Static_readiness | Replay_invalid_json | Replay_top_level_array
  | Replay_missing_entry_arguments_section | Verified_bulletin_bundle_success ->
      failwith
        ("scenario " ^ scenario_name scenario
       ^ " does not use a single ABI-generated replay input")
  )

let abi_generated_bulletin_bundle_replay_input abi =
  let scenario = Verified_bulletin_bundle_success in
  let contract = scenario_contract scenario in
  let post =
    abi_generated_bulletin_replay_input scenario abi ~circuit:"post_message"
  in
  let clear =
    abi_generated_bulletin_replay_input scenario abi ~circuit:"clear_message"
  in
  `Assoc
    [
      ("format", `String "cabol-midnight-replay-input-bundle");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("contract", `String contract);
      ("backendMode", `String "official-direct-zkir");
      ("replays", `List [ post; clear ]);
    ]

let abi_generated_replay_input_string scenario abi =
  match scenario with
  | Verified_bulletin_bundle_success ->
      generated_replay_input_string
        (abi_generated_bulletin_bundle_replay_input abi)
  | _ ->
      generated_replay_input_string
        (abi_generated_single_replay_input scenario abi)

let compile_midnight_replay_scenario scenario iteration =
  let dir =
    make_temp_dir
      (Printf.sprintf "cabol_generated_property_%s_%d"
         (scenario_name scenario) iteration)
  in
  let serializer = Filename.concat dir "fake-midnight-zkir-serializer" in
  let proof_tool = Filename.concat dir "fake-midnight-proof-tool" in
  let proof_runner = Filename.concat dir "fake-midnight-proof-runner" in
  write_executable serializer serializer_script;
  write_executable proof_tool proof_tool_script;
  let program = replay_program_for_scenario scenario in
  let abi = midnight_abi_json program in
  write_executable proof_runner
    (match scenario with
    | Verifier_reject -> verifier_reject_proof_runner_script
    | Contract_reject -> contract_reject_proof_runner_script
    | Proof_output_circuit_mismatch ->
        proof_output_circuit_mismatch_proof_runner_script
    | Proof_output_not_object -> proof_output_not_object_proof_runner_script
    | Verification_circuit_mismatch ->
        verification_circuit_mismatch_proof_runner_script
    | Verification_output_not_object ->
        verification_output_not_object_proof_runner_script
    | Verification_success_conflict ->
        verification_success_conflict_proof_runner_script
    | Verification_success_not_boolean ->
        verification_success_not_boolean_proof_runner_script
    | Verified_incomplete_replay_coverage ->
        generated_proof_runner_script scenario abi
    | Verified_bulletin_bundle_success ->
        generated_proof_runner_script scenario abi
    | Verified_disclosed_write_success ->
        generated_proof_runner_script scenario abi
    | Verified_disclosed_bytes_success ->
        generated_proof_runner_script scenario abi
    | Verified_disclosed_field_success ->
        generated_proof_runner_script scenario abi
    | Verified_branch_field_ledger_write_success ->
        generated_proof_runner_script scenario abi
    | Verified_branch_boolean_ledger_write_success ->
        generated_proof_runner_script scenario abi
    | Verified_branch_bytes_ledger_write_success ->
        generated_proof_runner_script scenario abi
    | Verified_witness_hash_disclose_success ->
        generated_proof_runner_script scenario abi
    | Verified_ledger_success -> generated_proof_runner_script scenario abi
    | Verified_ledger_bytes_success -> generated_proof_runner_script scenario abi
    | Verified_ledger_group_leaf_success ->
        generated_proof_runner_script scenario abi
    | Verified_field_identity_success ->
        generated_proof_runner_script scenario abi
    | Verified_boolean_identity_success ->
        generated_proof_runner_script scenario abi
    | Verified_boolean_identity_false_success ->
        generated_proof_runner_script scenario abi
    | Verified_byte_constant_success ->
        generated_proof_runner_script scenario abi
    | Verified_string_fixed_byte_concat_success ->
        generated_proof_runner_script scenario abi
    | Verified_constant_bytes_concat_success ->
        generated_proof_runner_script scenario abi
    | Verified_runtime_string_delimiter_success ->
        generated_proof_runner_script scenario abi
    | Verified_runtime_unstring_delimiter_success ->
        generated_proof_runner_script scenario abi
    | Verified_runtime_string_pointer_success ->
        generated_proof_runner_script scenario abi
    | Verified_runtime_unstring_pointer_success ->
        generated_proof_runner_script scenario abi
    | Verified_fixed_byte_length_success ->
        generated_proof_runner_script scenario abi
    | Verified_vector_length_success ->
        generated_proof_runner_script scenario abi
    | Verified_vector_index_success ->
        generated_proof_runner_script scenario abi
    | Verified_fixed_byte_slice_success ->
        generated_proof_runner_script scenario abi
    | Verified_fixed_byte_index_success ->
        generated_proof_runner_script scenario abi
    | Verified_inspect_replacing_success ->
        generated_proof_runner_script scenario abi
    | Verified_inspect_replacing_first_success ->
        generated_proof_runner_script scenario abi
    | Verified_inspect_replacing_leading_success ->
        generated_proof_runner_script scenario abi
    | Verified_inspect_tallying_success ->
        generated_proof_runner_script scenario abi
    | Verified_boolean_value_constant_success ->
        generated_proof_runner_script scenario abi
    | Verified_field_constant_success ->
        generated_proof_runner_script scenario abi
    | Verified_uint64_constant_arithmetic_success ->
        generated_proof_runner_script scenario abi
    | Verified_uint64_guarded_increment_success ->
        generated_proof_runner_script scenario abi
    | Verified_uint64_guarded_decrement_success ->
        generated_proof_runner_script scenario abi
    | Verified_uint64_guarded_add_delta_success ->
        generated_proof_runner_script scenario abi
    | Verified_uint64_guarded_reversed_add_delta_success ->
        generated_proof_runner_script scenario abi
    | Verified_uint64_guarded_subtract_delta_success ->
        generated_proof_runner_script scenario abi
    | Verified_unit_exit_success ->
        generated_proof_runner_script scenario abi
    | Verified_unit_goback_success ->
        generated_proof_runner_script scenario abi
    | Verified_map_insert_success ->
        generated_proof_runner_script scenario abi
    | Verified_boolean_binary_success ->
        generated_proof_runner_script scenario abi
    | Verified_field_equality_success ->
        generated_proof_runner_script scenario abi
    | Verified_byte_identity_success ->
        generated_proof_runner_script scenario abi
    | Verified_byte5_identity_success ->
        generated_proof_runner_script scenario abi
    | Verified_uint64_identity_success ->
        generated_proof_runner_script scenario abi
    | Successful_replay | Verified_success ->
        generated_proof_runner_script scenario abi
    | Ledger_snapshot_overflow | Ledger_bytes_short_snapshot
    | Field_identity_over_modulus | Field_identity_wrong_domain
    | Boolean_identity_wrong_domain | Witness_hash_short_return
    | Byte_identity_short_input
    | Uint64_identity_negative | Uint64_identity_overflow
    | Replay_invalid_json | Replay_top_level_array
    | Replay_missing_entry_arguments_section ->
        validation_failure_runner_script
    | Static_readiness | Overwide_public_input ->
        proof_runner_script);
  let replay_input_path =
    match scenario with
    | Static_readiness -> None
    | Replay_invalid_json ->
        let path = Filename.concat dir "contract.midnight-replay-input.json" in
        write_text_file path invalid_json_replay_input;
        Some path
    | Replay_top_level_array ->
        let path = Filename.concat dir "contract.midnight-replay-input.json" in
        write_text_file path top_level_array_replay_input;
        Some path
    | Replay_missing_entry_arguments_section ->
        let path = Filename.concat dir "contract.midnight-replay-input.json" in
        write_text_file path missing_entry_arguments_replay_input;
        Some path
    | Successful_replay | Verified_success | Overwide_public_input
    | Proof_output_circuit_mismatch | Proof_output_not_object
    | Verification_circuit_mismatch | Verification_output_not_object
    | Verification_success_conflict | Verification_success_not_boolean
    | Verifier_reject | Contract_reject | Verified_incomplete_replay_coverage
    | Verified_bulletin_bundle_success | Verified_disclosed_write_success
    | Verified_disclosed_bytes_success | Verified_disclosed_field_success
    | Verified_branch_field_ledger_write_success
    | Verified_branch_boolean_ledger_write_success
    | Verified_branch_bytes_ledger_write_success
    | Verified_witness_hash_disclose_success | Witness_hash_short_return
    | Verified_ledger_success
    | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
    | Verified_field_identity_success | Verified_boolean_identity_success
    | Verified_boolean_identity_false_success | Verified_byte_constant_success
    | Verified_string_fixed_byte_concat_success
    | Verified_constant_bytes_concat_success
    | Verified_runtime_string_delimiter_success
    | Verified_runtime_unstring_delimiter_success
    | Verified_runtime_string_pointer_success
    | Verified_runtime_unstring_pointer_success
    | Verified_fixed_byte_length_success
    | Verified_vector_length_success
    | Verified_vector_index_success
    | Verified_fixed_byte_slice_success
    | Verified_fixed_byte_index_success
    | Verified_inspect_replacing_success
    | Verified_inspect_replacing_first_success
    | Verified_inspect_replacing_leading_success
    | Verified_inspect_tallying_success
    | Verified_boolean_value_constant_success
    | Verified_field_constant_success
    | Verified_uint64_constant_arithmetic_success
    | Verified_uint64_guarded_increment_success
    | Verified_uint64_guarded_decrement_success
    | Verified_uint64_guarded_add_delta_success
    | Verified_uint64_guarded_reversed_add_delta_success
    | Verified_uint64_guarded_subtract_delta_success
    | Verified_unit_exit_success | Verified_unit_goback_success
    | Verified_byte_identity_success | Verified_byte5_identity_success
    | Verified_uint64_identity_success
    | Verified_map_insert_success
    | Verified_boolean_binary_success
    | Verified_field_equality_success
    | Byte_identity_short_input | Uint64_identity_negative
    | Uint64_identity_overflow
    | Ledger_snapshot_overflow
    | Ledger_bytes_short_snapshot | Field_identity_over_modulus
    | Field_identity_wrong_domain | Boolean_identity_wrong_domain ->
        let path = Filename.concat dir "contract.midnight-replay-input.json" in
        write_text_file path (abi_generated_replay_input_string scenario abi);
        Some path
  in
  let serializer_config =
    Cabol_midnight.Backend.make_official_serializer_tool_config
      ~command:serializer ~version_arg:"--fake-version" ()
  in
    let proof_config =
      let contract_pin = Some (verified_official_proof_tool_pin ()) in
      Cabol_midnight.Backend.make_official_proof_tool_config
        ~command:proof_tool ~version_arg:"--fake-version" ?contract_pin ()
    in
    let runner_config =
      let contract_pin =
        if scenario_trusted_success scenario then
          Some (verified_official_proof_runner_pin ())
        else None
      in
      match replay_input_path with
      | None ->
          Cabol_midnight.Backend.make_official_proof_runner_config
            ~command:proof_runner ~version_arg:"--fake-version"
            ?contract_pin ()
      | Some replay_input_path ->
          Cabol_midnight.Backend.make_official_proof_runner_config
            ~command:proof_runner ~version_arg:"--fake-version" ~replay_input_path
            ?contract_pin ()
    in
  let result =
    Cabol_midnight.Backend.compile_to_directory
      ~backend_mode:Cabol_midnight.Backend.Official_direct_zkir
      ~official_serializer_pin:(verified_official_serializer_pin ())
      ~official_serializer_tool_config:serializer_config
      ~official_proof_tool_config:proof_config
      ~official_proof_runner_config:runner_config
      ~output_dir:dir program
  in
  let has_errors = Cabol_midnight.Backend.has_errors result in
  if has_errors = scenario_official_success scenario then
    failwith
      (Printf.sprintf
         "compileResult.hasErrors expected %b for scenario %s but got %b"
         (not (scenario_official_success scenario))
         (scenario_name scenario) has_errors);
  let artifact_path =
    Filename.concat dir "contract.midnight-proof-runner-replay.json"
  in
  let manifest_path =
    Filename.concat dir "contract.midnight-artifacts.json"
  in
  let proof_index_path =
    Filename.concat dir "contract.proof-artifacts.json"
  in
  ( dir,
    artifact_path,
    Yojson.Safe.from_file artifact_path,
    Yojson.Safe.from_file manifest_path,
    Yojson.Safe.from_file proof_index_path )

let assert_optional_string path expected json =
  match expected with
  | Some value -> assert_string path value json
  | None -> assert_null path json

let assert_replay_machine_diagnostic_row scenario ~status ~outcome expected
    row =
  assert_string [ "target" ] target_name row;
  assert_string [ "backendMode" ] backend_mode_name row;
  assert_string [ "phase" ] expected.expected_diagnostic_phase row;
  assert_string [ "layer" ] "official-proof-runner-replay" row;
  assert_string [ "code" ] expected.expected_diagnostic_code row;
  assert_string [ "locationKind" ] "official-proof-runner-replay-artifact" row;
  assert_string [ "redactionStatus" ]
    "replay-input-payloads-and-runner-stdout-stderr-redacted" row;
  assert_string [ "location"; "kind" ]
    "official-proof-runner-replay-artifact" row;
  assert_string [ "location"; "artifact" ]
    "contract.midnight-proof-runner-replay.json" row;
  assert_string [ "location"; "contract" ] (scenario_contract scenario) row;
  assert_string [ "location"; "status" ] status row;
  assert_string [ "location"; "outcome" ] outcome row;
  let failure =
    require_json_string (scenario_name scenario) [ "location"; "failure" ] row
  in
  if
    not
      (String.equal (stable_failure_code failure)
         expected.expected_diagnostic_code)
  then
    failwith
      (Printf.sprintf
         "scenario %s expected machine diagnostic failure %S to normalize to %S"
         (scenario_name scenario) failure expected.expected_diagnostic_code);
  assert_optional_string [ "location"; "section" ]
    expected.expected_diagnostic_section row;
  assert_optional_string [ "location"; "name" ]
    expected.expected_diagnostic_name row

let assert_replay_machine_diagnostics scenario json =
  let _status, _phase, _code, _outcome, _proof_outputs_expected =
    scenario_expectation scenario
  in
  let expected = scenario_expected_machine_diagnostics scenario in
  let rows =
    require_json_list (scenario_name scenario) [ "machineDiagnostics" ] json
  in
  assert_int [ "machineDiagnosticCount" ] (List.length expected) json;
  if List.length rows <> List.length expected then
    failwith
      (Printf.sprintf
         "scenario %s expected %d machine diagnostic rows, got %d"
         (scenario_name scenario) (List.length expected) (List.length rows));
  let status = require_json_string (scenario_name scenario) [ "status" ] json in
  let outcome =
    require_json_string (scenario_name scenario) [ "machineStatus"; "outcome" ]
      json
  in
  List.iter2
    (assert_replay_machine_diagnostic_row scenario ~status ~outcome)
    expected rows

let assert_bulletin_bundle_replay_run artifact expected_circuit row =
  assert_string [ "circuit" ] expected_circuit row;
  assert_string [ "replayInputValidation"; "status" ] "replay-input-valid"
    row;
  assert_string [ "replayInputValidation"; "replayInputCircuit" ]
    expected_circuit row;
  assert_string
    [ "replayInputValidation"; "replayInputPayload"; "topLevelShapeStatus" ]
    "replay-top-level-valid" row;
  assert_string
    [ "replayInputValidation"; "replayInputPayload"; "sectionShapeStatus" ]
    "replay-sections-valid" row;
  assert_list_length
    [ "replayInputValidation"; "replayInputPayload"; "inputRows" ]
    3 row;
  assert_string [ "proofRunnerInvocation"; "status" ] "succeeded" row;
  assert_int [ "proofRunnerInvocation"; "exitCode" ] 0 row;
  assert_string [ "proofRunnerInvocation"; "stdout"; "digestAlgorithm" ] "md5"
    row;
  assert_string [ "proofRunnerInvocation"; "stderr"; "digestAlgorithm" ] "md5"
    row;
  assert_bool [ "proofOutput"; "present" ] true row;
  assert_string [ "proofOutput"; "digestAlgorithm" ] "sha256" row;
  assert_bool [ "verificationOutput"; "present" ] true row;
  assert_string [ "verificationOutput"; "digestAlgorithm" ] "sha256" row;
  assert_string [ "verifierResult"; "status" ] "accepted" row;
  assert_string [ "verifierResult"; "expectedCircuit" ] expected_circuit row;
  assert_string [ "verifierResult"; "actualCircuit" ] expected_circuit row;
  assert_bool [ "verifierResult"; "circuitMatches" ] true row;
  assert_bool [ "verifierResult"; "verified" ] true row;
  assert_string [ "verifierResult"; "successField" ] "verified" row;
  assert_proof_output_validation_matches_contract
    ("bulletin bundle " ^ expected_circuit)
    artifact expected_circuit row

let assert_bulletin_bundle_replay_artifact json =
  assert_null [ "replayInputTopLevelShapeStatus" ] json;
  assert_null [ "replayInputSectionShapeStatus" ] json;
  assert_bool [ "officialDirectProofRunner"; "proofRunnerReplayBundleInput" ]
    true json;
  assert_int [ "officialDirectProofRunner"; "proofRunnerReplayRunCount" ] 2
    json;
  assert_string
    [
      "officialDirectProofRunner";
      "replayInputValidation";
      "replayInputExpansion";
      "status";
    ]
    "replay-bundle-expanded" json;
  assert_bool
    [
      "officialDirectProofRunner";
      "replayInputValidation";
      "replayInputExpansion";
      "bundleInput";
    ]
    true json;
  assert_int
    [
      "officialDirectProofRunner";
      "replayInputValidation";
      "replayInputExpansion";
      "expandedReplayInputCount";
    ]
    2 json;
  assert_list_length
    [
      "officialDirectProofRunner";
      "replayInputValidation";
      "replayInputValidations";
    ]
    2 json;
  assert_string_list
    [ "officialDirectProofRunner"; "requiredReplayCircuitNames" ]
    [ "post_message"; "clear_message" ]
    json;
  assert_string_list
    [ "officialDirectProofRunner"; "coveredReplayCircuitNames" ]
    [ "post_message"; "clear_message" ]
    json;
  assert_string_list [ "officialDirectProofRunner"; "missingReplayCircuitNames" ]
    [] json;
  assert_string [ "officialDirectProofRunner"; "proofRunnerReplayCoverageStatus" ]
    "complete-proof-circuit-coverage" json;
  assert_bool
    [ "officialDirectProofRunner"; "proofRunnerReplayCoverageComplete" ]
    true json;
  assert_int [ "officialDirectProofRunner"; "requiredReplayCircuitCount" ] 2
    json;
  assert_int [ "officialDirectProofRunner"; "coveredReplayCircuitCount" ] 2
    json;
  assert_int [ "officialDirectProofRunner"; "missingReplayCircuitCount" ] 0
    json;
  assert_string_list [ "officialDirectProofRunner"; "failures" ] [] json;
  assert_list_length [ "officialDirectProofRunner"; "proofRunnerInvocations" ] 2
    json;
  assert_list_items_string [ "officialDirectProofRunner"; "proofRunnerInvocations" ]
    "status" "succeeded" json;
  assert_list_length [ "officialDirectProofRunner"; "proofRunnerReplayRuns" ] 2
    json;
  let replay_runs =
    require_json_list "bulletin bundle replay runs"
      [ "officialDirectProofRunner"; "proofRunnerReplayRuns" ]
      json
  in
  (match replay_runs with
  | [ post_run; clear_run ] ->
      assert_bulletin_bundle_replay_run json "post_message" post_run;
      assert_bulletin_bundle_replay_run json "clear_message" clear_run
  | runs ->
      failwith
        (Printf.sprintf
           "bulletin bundle expected two proofRunnerReplayRuns, got %d"
           (List.length runs)));
  assert_list_length [ "proofOutput" ] 2 json;
  assert_list_length [ "verificationOutput" ] 2 json;
  assert_list_length [ "proofOutputs" ] 2 json;
  assert_list_length [ "verificationOutputs" ] 2 json;
  assert_list_items_string [ "proofOutput" ] "digestAlgorithm" "sha256" json;
  assert_list_items_string [ "verificationOutput" ] "digestAlgorithm" "sha256"
    json;
  assert_list_items_string [ "proofOutputs" ] "digestAlgorithm" "sha256" json;
  assert_list_items_string [ "verificationOutputs" ] "digestAlgorithm" "sha256"
    json;
  assert_list_length [ "verifierResult" ] 2 json;
  assert_list_items_string [ "verifierResult" ] "status" "accepted" json;
  assert_list_items_string [ "verifierResult" ] "successField" "verified" json;
  assert_list_items_bool [ "verifierResult" ] "verified" true json;
  assert_list_length
    [ "officialDirectProofRunner"; "proofRunnerOutputValidations" ]
    2 json;
  assert_list_items_string
    [ "officialDirectProofRunner"; "proofRunnerOutputValidations" ]
    "status" "proof-output-valid" json;
  assert_string [ "commandSummaries"; "proofRunnerInvocation"; "status" ]
    "not-run" json;
  assert_bool [ "commandSummaries"; "proofRunnerInvocation"; "executed" ]
    false json;
  assert_bool
    [ "commandSummaries"; "proofRunnerInvocation"; "executionResultPresent" ]
    false json;
  assert_bool [ "machineStatus"; "proofRunnerSucceeded" ] true json

let require_external_contract_evidence_row label json contract_kind =
  let rows =
    require_json_list label
      [ "externalContractDecision"; "selectedContractEvidence" ]
      json
  in
  match
    List.find_opt
      (fun row ->
        json_string_path row [ "contractKind" ] = Some contract_kind)
      rows
  with
  | Some row -> row
  | None ->
      failwith
        (Printf.sprintf
           "%s expected selectedContractEvidence row with contractKind %S"
           label contract_kind)

let assert_external_contract_decision_evidence label json =
  let module Official = Cabol_midnight.Official_external_contract in
  assert_string [ "externalContractDecision"; "selectedContractEvidenceStatus" ]
    "selected-public-contracts-structured-audited-execution-pending" json;
  assert_list_length [ "externalContractDecision"; "selectedContractEvidence" ]
    4 json;
  let ledger =
    require_external_contract_evidence_row label json "ledger-package"
  in
  assert_string [ "evidenceKind" ] "selected-ledger-package" ledger;
  assert_string [ "evidenceSourceStatus" ] "public-source-backed" ledger;
  assert_string [ "ledgerPackage" ] Official.selected_ledger_package ledger;
  assert_string [ "ledgerPackageVersion" ]
    Official.selected_ledger_package_version ledger;
  let serializer =
    require_external_contract_evidence_row label json "zkir-ir-serializer"
  in
  assert_string [ "evidenceKind" ] "selected-zkir-serializer-contract"
    serializer;
  assert_string [ "evidenceSourceStatus" ] "public-source-backed" serializer;
  assert_string [ "contractName" ] Official.selected_serializer_contract
    serializer;
  assert_string [ "binaryToolName" ]
    Official.selected_serializer_binary_tool_name serializer;
  let proof_tool =
    require_external_contract_evidence_row label json
      "proof-artifact-compiler"
  in
  assert_string [ "evidenceKind" ] "selected-proof-tool-contract" proof_tool;
  assert_string [ "evidenceSourceStatus" ] "public-source-backed" proof_tool;
  assert_string [ "contractName" ] Official.selected_proof_tool_contract
    proof_tool;
  assert_string [ "binaryToolName" ]
    Official.selected_proof_tool_binary_tool_name proof_tool;
  let proof_runner =
    require_external_contract_evidence_row label json "proof-runner-replay"
  in
  assert_string [ "evidenceKind" ] "selected-proof-runner-contract"
    proof_runner;
  assert_string [ "evidenceSourceStatus" ]
    "public-runner-contract-evidence-unavailable" proof_runner;
  assert_string [ "contractName" ] Official.selected_proof_runner_contract
    proof_runner;
  assert_string [ "binaryToolName" ]
    Official.selected_proof_runner_binary_tool_name proof_runner;
  assert_string [ "trustBoundary" ]
    "pin-validation-only-until-audited-runner-evidence" proof_runner;
  assert_string [ "releaseEligibility" ]
    "not-release-eligible-without-audited-runner-evidence" proof_runner;
  assert_string [ "currentHarnessStatus" ] "test-harness-only" proof_runner;
  assert_list_length
    [ "externalContractDecision"; "observedNotSelectedEvidence" ]
    1 json;
  assert_list_items_string
    [ "externalContractDecision"; "observedNotSelectedEvidence" ]
    "selectionStatus" Official.pre_release_selection_status json

let assert_external_contract_decision_stable_fields json =
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidenceStatus" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.selectionStatus" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.channel" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.ledger" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.authority" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.sourceRepository" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.sourceUri" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.sourceRepositoryRef"
    json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.contentDigest" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.publicExecutionEvidenceStatus"
    json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.contractKind" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.evidenceKind" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.evidenceSourceStatus"
    json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.contractName" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.contractVersion" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.binaryToolName" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.trustBoundary" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.releaseEligibility" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedContractEvidence.currentHarnessStatus"
    json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.observedNotSelectedEvidence.selectionStatus"
    json

let assert_replay_artifact scenario json =
  let status, phase, code, outcome, proof_outputs_expected =
    scenario_expectation scenario
  in
  assert_string [ "format" ] "cabol-official-proof-runner-replay-artifact" json;
  assert_int [ "version" ] 1 json;
  assert_string [ "target" ] target_name json;
  assert_string [ "schemaContract"; "digestAlgorithm" ] "sha256" json;
  assert_string [ "contract" ] (scenario_contract scenario) json;
  assert_string [ "backendMode" ] backend_mode_name json;
  assert_bool [ "officialZkir" ] (scenario_official_success scenario) json;
  assert_bool [ "rawZkirEmitted" ] (scenario_official_success scenario) json;
  assert_string [ "externalContractDecision"; "decisionStatus" ]
    Cabol_midnight.Official_external_contract.decision_status json;
  assert_string [ "externalContractDecision"; "selectedLedger" ]
    Cabol_midnight.Official_external_contract.selected_ledger json;
  assert_string [ "externalContractDecision"; "selectedLedgerPackageVersion" ]
    Cabol_midnight.Official_external_contract.selected_ledger_package_version
    json;
  assert_string [ "externalContractDecision"; "selectedZkirCrateVersion" ]
    Cabol_midnight.Official_external_contract.selected_zkir_crate_version json;
  assert_string [ "externalContractDecision"; "selectedProofToolContract" ]
    Cabol_midnight.Official_external_contract.selected_proof_tool_contract json;
  assert_string [ "externalContractDecision"; "selectedProofRunnerContract" ]
    Cabol_midnight.Official_external_contract.selected_proof_runner_contract
    json;
  assert_external_contract_decision_evidence (scenario_name scenario) json;
  assert_string
    [ "externalContractDecision"; "preReleaseCandidate"; "selectionStatus" ]
    Cabol_midnight.Official_external_contract.pre_release_selection_status json;
  assert_string [ "schemaContract"; "stability" ] "stable-for-property-replay-v1" json;
  assert_string [ "status" ] status json;
  assert_string [ "machineStatus"; "phase" ] phase json;
  assert_string [ "machineStatus"; "code" ] code json;
  assert_string [ "machineStatus"; "status" ] status json;
  assert_string [ "machineStatus"; "outcome" ] outcome json;
  assert_bool [ "machineStatus"; "proofRunnerSuccessTrusted" ]
    (scenario_trusted_success scenario) json;
  assert_string [ "machineStatus"; "officialSuccessGateStatus" ]
    (scenario_gate_status scenario) json;
  assert_string [ "machineStatus"; "officialSuccessPromotionStatus" ]
    (scenario_promotion_status scenario) json;
  assert_bool [ "machineStatus"; "officialSuccessAllowed" ]
    (scenario_official_success scenario) json;
  assert_replay_machine_diagnostics scenario json;
  assert_bool [ "proofRunnerSuccessTrusted" ]
    (scenario_trusted_success scenario) json;
  assert_string [ "officialSuccessGateStatus" ] (scenario_gate_status scenario)
    json;
  assert_string [ "officialSuccessPromotionStatus" ]
    (scenario_promotion_status scenario) json;
  assert_string [ "propertyReplay"; "assertPhase" ] phase json;
  assert_string [ "propertyReplay"; "assertCode" ] code json;
  assert_string [ "propertyReplay"; "assertStatus" ] status json;
  assert_string [ "propertyReplay"; "assertOutcome" ] outcome json;
  assert_bool [ "propertyReplay"; "requiresRandomGenerator" ] false json;
  assert_bool [ "propertyReplay"; "privatePayloadsRedacted" ] true json;
  (match json_string_path json [ "propertyReplay"; "scenario" ] with
  | Some replay_scenario when String.equal replay_scenario (scenario_name scenario) ->
      assert_string_list_contains [ "propertyReplay"; "stableFields" ]
        "propertyReplay.scenario" json
  | Some replay_scenario ->
      failwith
        (Printf.sprintf "scenario %s replay artifact scenario expected %S, got %S"
           (scenario_name scenario) (scenario_name scenario) replay_scenario)
  | None -> ());
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.decisionStatus" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedLedger" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedProofToolContract" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedProofRunnerContract" json;
  assert_external_contract_decision_stable_fields json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "digestBinding.complete" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "digestBinding.missingDigestFields" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "digestBinding.digestAlgorithm" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "replayInputTopLevelShapeStatus" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.versionProbe.kind" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.versionProbe.present" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.versionProbe.planPresent" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.versionProbe.executionResultPresent" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.versionProbe.executed" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.versionProbe.status" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.proofRunnerInvocation.kind" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.proofRunnerInvocation.present" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.proofRunnerInvocation.planPresent" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.proofRunnerInvocation.executionResultPresent" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.proofRunnerInvocation.executed" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.proofRunnerInvocation.status" json;
  assert_string_list_not_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.versionProbe.commandDigest" json;
  assert_string_list_not_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.versionProbe.stdoutDigest" json;
  assert_string_list_not_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.proofRunnerInvocation.commandDigest" json;
  assert_string_list_not_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.proofRunnerInvocation.stdoutByteLength" json;
  (match scenario_replay_input_validation_status scenario with
  | Some status ->
      assert_string [ "replayInputValidationStatus" ] status json
  | None -> ());
  (match scenario_replay_input_top_level_shape_status scenario with
  | Some status ->
      assert_string [ "replayInputTopLevelShapeStatus" ] status json
  | None -> assert_null [ "replayInputTopLevelShapeStatus" ] json);
  (match scenario_replay_input_section_shape_status scenario with
  | Some status ->
      assert_string [ "replayInputSectionShapeStatus" ] status json;
      assert_list_length [ "replayInputSectionShapes" ] 3 json
  | None -> ());
  (match scenario with
  | Verified_ledger_success | Verified_ledger_bytes_success
  | Verified_ledger_group_leaf_success | Ledger_snapshot_overflow
  | Ledger_bytes_short_snapshot ->
      assert_ledger_replay_input_row scenario json
  | Verified_disclosed_write_success | Verified_disclosed_bytes_success
  | Verified_disclosed_field_success | Verified_byte_identity_success
  | Verified_byte5_identity_success | Verified_uint64_identity_success
  | Byte_identity_short_input
  | Uint64_identity_negative | Uint64_identity_overflow
  | Verified_fixed_byte_length_success | Verified_vector_length_success
  | Verified_fixed_byte_slice_success
  | Verified_map_insert_success
  | Successful_replay | Verified_success | Overwide_public_input
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Proof_output_circuit_mismatch | Proof_output_not_object
  | Verification_circuit_mismatch | Verification_output_not_object
  | Verification_success_conflict | Verification_success_not_boolean
  | Verifier_reject | Contract_reject ->
      assert_entry_argument_replay_input_row scenario json
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success ->
      assert_branch_ledger_write_replay_input_rows scenario json
  | Verified_boolean_binary_success ->
      assert_boolean_binary_replay_input_rows scenario json
  | Verified_field_equality_success ->
      assert_field_equality_replay_input_rows scenario json
  | Verified_string_fixed_byte_concat_success ->
      assert_string_concat_replay_input_rows scenario json
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success ->
      assert_runtime_string_delimiter_replay_input_rows scenario json
  | Verified_fixed_byte_index_success | Verified_vector_index_success ->
      assert_fixed_byte_index_replay_input_rows scenario json
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success ->
      assert_inspect_replacing_replay_input_rows scenario json
  | Verified_inspect_tallying_success ->
      assert_inspect_tallying_replay_input_rows scenario json
  | Verified_witness_hash_disclose_success | Witness_hash_short_return ->
      assert_witness_replay_input_row scenario json
  | Verified_byte_constant_success | Verified_boolean_value_constant_success
  | Verified_constant_bytes_concat_success | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_unit_exit_success | Verified_unit_goback_success ->
      assert_no_replay_input_rows scenario json
  | Verified_field_identity_success | Field_identity_over_modulus
  | Field_identity_wrong_domain ->
      assert_field_identity_replay_input_row scenario json
  | Verified_boolean_identity_success | Verified_boolean_identity_false_success
  | Boolean_identity_wrong_domain ->
      assert_boolean_identity_replay_input_row scenario json
  | _ -> ());
  (match scenario with
  | Successful_replay | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_boolean_identity_success
  | Verified_boolean_identity_false_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_value_constant_success
  | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Verified_incomplete_replay_coverage ->
      let circuit =
        match generated_proof_runner_circuits_for_scenario scenario with
        | [ circuit ] -> circuit
        | _ ->
            failwith
              ("scenario " ^ scenario_name scenario
             ^ " expected one generated proof-output circuit")
      in
      assert_proof_output_validation_matches_contract
        ("scenario " ^ scenario_name scenario) json circuit json
  | _ -> ());
  assert_non_null [ "artifactDigests"; "midnightAbi" ] json;
  assert_string [ "sourceArtifactStatuses"; "midnightAbi"; "digestAlgorithm" ]
    "sha256" json;
  assert_bool [ "digestBinding"; "complete" ]
    (scenario_missing_digest_fields scenario = [])
    json;
  assert_string_list [ "digestBinding"; "missingDigestFields" ]
    (scenario_missing_digest_fields scenario) json;
  assert_string [ "digestBinding"; "digestAlgorithm" ] "sha256" json;
  (match scenario with
  | Verified_incomplete_replay_coverage ->
      assert_string
        [ "officialDirectProofRunner"; "proofRunnerReplayCoverageStatus" ]
        "incomplete-proof-circuit-coverage" json;
      assert_int [ "officialDirectProofRunner"; "requiredReplayCircuitCount" ]
        2 json;
      assert_int [ "officialDirectProofRunner"; "coveredReplayCircuitCount" ]
        1 json;
      assert_int [ "officialDirectProofRunner"; "missingReplayCircuitCount" ]
        1 json;
      assert_bool
        [ "officialDirectProofRunner"; "proofRunnerReplayCoverageComplete" ]
        false json;
      assert_string_list [ "officialDirectProofRunner"; "failures" ]
        [
          "official-proof-runner-replay-incomplete-proof-circuit-coverage";
        ]
        json
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success ->
      assert_branch_ledger_write_replay_artifact scenario json
  | Verified_bulletin_bundle_success ->
      assert_bulletin_bundle_replay_artifact json
  | _ -> ());
  assert_string [ "commandSummaries"; "versionProbe"; "format" ]
    "cabol-command-summary" json;
  assert_int [ "commandSummaries"; "versionProbe"; "version" ] 1 json;
  assert_string [ "commandSummaries"; "versionProbe"; "kind" ]
    "version-probe" json;
  assert_bool [ "commandSummaries"; "versionProbe"; "present" ] true json;
  assert_bool [ "commandSummaries"; "versionProbe"; "planPresent" ] true json;
  assert_bool
    [ "commandSummaries"; "versionProbe"; "executionResultPresent" ]
    true json;
  assert_bool [ "commandSummaries"; "versionProbe"; "executed" ] true json;
  assert_string [ "commandSummaries"; "versionProbe"; "status" ]
    "succeeded" json;
  assert_non_null [ "commandSummaries"; "versionProbe"; "exitCode" ] json;
  assert_bool [ "commandSummaries"; "versionProbe"; "commandPresent" ] true json;
  assert_non_null [ "commandSummaries"; "versionProbe"; "commandDigest" ] json;
  assert_string [ "commandSummaries"; "versionProbe"; "commandDigestAlgorithm" ]
    "md5" json;
  assert_bool [ "commandSummaries"; "versionProbe"; "stdoutPresent" ] true json;
  assert_non_null [ "commandSummaries"; "versionProbe"; "stdoutDigest" ] json;
  assert_string [ "commandSummaries"; "versionProbe"; "stdoutDigestAlgorithm" ]
    "md5" json;
  assert_bool [ "commandSummaries"; "versionProbe"; "stderrPresent" ] true
    json;
  assert_non_null [ "commandSummaries"; "versionProbe"; "stderrDigest" ]
    json;
  assert_string [ "commandSummaries"; "versionProbe"; "stderrDigestAlgorithm" ]
    "md5" json;
  assert_string [ "commandSummaries"; "versionProbe"; "summaryRedaction" ]
    "stdout-stderr-length-and-digest-only-v1" json;
  (match scenario with
  | Static_readiness ->
      assert_bool [ "sourceArtifactStatuses"; "preReplayProofArtifactIndex"; "present" ] false json
  | Successful_replay | Verified_success | Verified_disclosed_write_success
  | Verified_disclosed_bytes_success | Verified_disclosed_field_success
  | Verified_branch_field_ledger_write_success
  | Verified_branch_boolean_ledger_write_success
  | Verified_branch_bytes_ledger_write_success
  | Verified_witness_hash_disclose_success | Verified_ledger_success
  | Verified_ledger_bytes_success | Verified_ledger_group_leaf_success
  | Verified_field_identity_success | Verified_byte_constant_success
  | Verified_string_fixed_byte_concat_success
  | Verified_constant_bytes_concat_success
  | Verified_runtime_string_delimiter_success
  | Verified_runtime_unstring_delimiter_success
  | Verified_runtime_string_pointer_success
  | Verified_runtime_unstring_pointer_success
  | Verified_fixed_byte_length_success
  | Verified_vector_length_success
  | Verified_vector_index_success
  | Verified_fixed_byte_slice_success
  | Verified_fixed_byte_index_success
  | Verified_inspect_replacing_success
  | Verified_inspect_replacing_first_success
  | Verified_inspect_replacing_leading_success
  | Verified_inspect_tallying_success
  | Verified_boolean_identity_success | Verified_boolean_identity_false_success
  | Verified_boolean_value_constant_success
  | Verified_field_constant_success
  | Verified_uint64_constant_arithmetic_success
  | Verified_uint64_guarded_increment_success
  | Verified_uint64_guarded_decrement_success
  | Verified_uint64_guarded_add_delta_success
  | Verified_uint64_guarded_reversed_add_delta_success
  | Verified_uint64_guarded_subtract_delta_success
  | Verified_unit_exit_success | Verified_unit_goback_success
  | Verified_byte_identity_success | Verified_byte5_identity_success
  | Verified_uint64_identity_success
  | Verified_map_insert_success
  | Verified_boolean_binary_success
  | Verified_field_equality_success
  | Byte_identity_short_input | Uint64_identity_negative
  | Uint64_identity_overflow
  | Witness_hash_short_return
  | Ledger_snapshot_overflow
  | Ledger_bytes_short_snapshot
  | Field_identity_over_modulus | Field_identity_wrong_domain
  | Boolean_identity_wrong_domain
  | Overwide_public_input | Replay_invalid_json | Replay_top_level_array
  | Replay_missing_entry_arguments_section
  | Proof_output_circuit_mismatch | Proof_output_not_object
  | Verification_circuit_mismatch | Verification_output_not_object
  | Verification_success_conflict | Verification_success_not_boolean
  | Verifier_reject | Contract_reject | Verified_incomplete_replay_coverage
  | Verified_bulletin_bundle_success ->
      assert_non_null [ "artifactDigests"; "preReplayProofArtifactIndex" ] json;
      assert_non_null [ "artifactDigests"; "replayInput" ] json;
      assert_string [ "replayInputFile"; "digestAlgorithm" ] "sha256" json;
      assert_string
        [ "sourceArtifactStatuses"; "preReplayProofArtifactIndex"; "digestAlgorithm" ]
        "sha256" json);
  if scenario = Verified_bulletin_bundle_success then (
    assert_non_null [ "artifactDigests"; "proofOutput" ] json;
    assert_non_null [ "artifactDigests"; "verificationOutput" ] json;
    assert_string [ "digestBinding"; "status" ]
      "trusted-proof-artifact-digests-recorded" json;
    assert_non_null [ "digestBinding"; "replayInputDigest" ] json;
    assert_non_null [ "digestBinding"; "proofOutputDigest" ] json;
    assert_non_null [ "digestBinding"; "verificationOutputDigest" ] json;
    let trusted_proof_artifact_count =
      scenario_trusted_proof_artifact_count scenario
    in
    assert_int [ "digestBinding"; "trustedOfficialProofArtifactCount" ]
      trusted_proof_artifact_count json;
    assert_int [ "digestBinding"; "trustedOfficialProofArtifactDigestCount" ]
      trusted_proof_artifact_count json;
    assert_list_length [ "digestBinding"; "trustedOfficialProofArtifacts" ]
      trusted_proof_artifact_count json;
    assert_list_length [ "artifactDigests"; "trustedOfficialProofArtifacts" ]
      trusted_proof_artifact_count json;
    assert_list_items_string
      [ "digestBinding"; "trustedOfficialProofArtifacts" ]
      "digestAlgorithm" "sha256" json;
    assert_list_items_string
      [ "artifactDigests"; "trustedOfficialProofArtifacts" ]
      "digestAlgorithm" "sha256" json)
  else if proof_outputs_expected then (
    assert_string [ "commandSummaries"; "proofRunnerInvocation"; "format" ]
      "cabol-command-summary" json;
    assert_int [ "commandSummaries"; "proofRunnerInvocation"; "version" ] 1 json;
    assert_string [ "commandSummaries"; "proofRunnerInvocation"; "kind" ]
      "proof-runner-invocation" json;
    assert_bool [ "commandSummaries"; "proofRunnerInvocation"; "present" ]
      true json;
    assert_bool [ "commandSummaries"; "proofRunnerInvocation"; "planPresent" ]
      true json;
    assert_bool
      [ "commandSummaries"; "proofRunnerInvocation"; "executionResultPresent" ]
      true json;
    assert_bool [ "commandSummaries"; "proofRunnerInvocation"; "executed" ]
      true json;
    assert_string [ "commandSummaries"; "proofRunnerInvocation"; "status" ]
      "succeeded" json;
    assert_bool
      [ "commandSummaries"; "proofRunnerInvocation"; "commandPresent" ]
      true json;
    assert_non_null
      [ "commandSummaries"; "proofRunnerInvocation"; "commandDigest" ]
      json;
    assert_string
      [ "commandSummaries"; "proofRunnerInvocation"; "commandDigestAlgorithm" ]
      "md5" json;
    assert_bool
      [ "commandSummaries"; "proofRunnerInvocation"; "stdoutPresent" ]
      true json;
    assert_non_null
      [ "commandSummaries"; "proofRunnerInvocation"; "stdoutDigest" ]
      json;
    assert_string
      [ "commandSummaries"; "proofRunnerInvocation"; "stdoutDigestAlgorithm" ]
      "md5" json;
    assert_bool
      [ "commandSummaries"; "proofRunnerInvocation"; "stderrPresent" ]
      true json;
    assert_non_null
      [ "commandSummaries"; "proofRunnerInvocation"; "stderrDigest" ]
      json;
    assert_string
      [ "commandSummaries"; "proofRunnerInvocation"; "stderrDigestAlgorithm" ]
      "md5" json;
    assert_string
      [ "commandSummaries"; "proofRunnerInvocation"; "summaryRedaction" ]
      "stdout-stderr-length-and-digest-only-v1" json;
    assert_bool [ "machineStatus"; "proofRunnerSucceeded" ]
      (scenario_proof_runner_succeeded scenario) json;
    assert_string [ "verifierResult"; "status" ]
      (scenario_verifier_status scenario) json;
    (match scenario_verifier_success scenario with
    | Some expected -> assert_bool [ "verifierResult"; "verified" ] expected json
    | None -> assert_null [ "verifierResult"; "verified" ] json);
    (match scenario_verifier_success_field scenario with
    | Some expected ->
        assert_string [ "verifierResult"; "successField" ] expected json
    | None -> assert_null [ "verifierResult"; "successField" ] json);
    (match scenario_verifier_circuit_matches scenario with
    | Some expected ->
        assert_bool [ "verifierResult"; "circuitMatches" ] expected json
    | None -> assert_null [ "verifierResult"; "circuitMatches" ] json);
    (match scenario with
    | Verification_circuit_mismatch ->
        assert_string [ "verifierResult"; "failureCode" ]
          "official-proof-runner-verification-circuit-mismatch" json
    | Verification_output_not_object ->
        assert_string [ "verifierResult"; "failureCode" ]
          "official-proof-runner-verification-output-not-object" json
    | Verification_success_conflict ->
        assert_string [ "verifierResult"; "failureCode" ]
          "official-proof-runner-verification-success-flag-conflict" json
    | Verification_success_not_boolean ->
        assert_string [ "verifierResult"; "failureCode" ]
          "official-proof-runner-verification-success-flag-not-boolean" json
    | Verifier_reject ->
        assert_string [ "verifierResult"; "failureCode" ]
          "official-proof-runner-verifier-rejected" json
    | Contract_reject ->
        assert_string [ "verifierResult"; "failureCode" ]
          "MIDNIGHT-CONTRACT-REJECT:contract-reject:rejections:COMMIT-REJECT-001"
          json;
        assert_string [ "verifierResult"; "failurePhase" ]
          "contract-reject" json;
        assert_string [ "verifierResult"; "contractRejectCode" ]
          "COMMIT-REJECT-001" json
    | _ -> ());
    assert_non_null [ "artifactDigests"; "proofOutput" ] json;
    assert_non_null [ "artifactDigests"; "verificationOutput" ] json;
    assert_string [ "digestBinding"; "status" ]
      "trusted-proof-artifact-digests-recorded" json;
    assert_non_null [ "digestBinding"; "replayInputDigest" ] json;
    assert_non_null [ "digestBinding"; "proofOutputDigest" ] json;
    assert_non_null [ "digestBinding"; "verificationOutputDigest" ] json;
    assert_string [ "proofOutput"; "digestAlgorithm" ] "sha256" json;
    assert_string [ "verificationOutput"; "digestAlgorithm" ] "sha256" json;
    let trusted_proof_artifact_count =
      scenario_trusted_proof_artifact_count scenario
    in
    assert_int [ "digestBinding"; "trustedOfficialProofArtifactCount" ]
      trusted_proof_artifact_count json;
    assert_int [ "digestBinding"; "trustedOfficialProofArtifactDigestCount" ]
      trusted_proof_artifact_count json;
    assert_list_length [ "digestBinding"; "trustedOfficialProofArtifacts" ]
      trusted_proof_artifact_count json;
    assert_list_length [ "artifactDigests"; "trustedOfficialProofArtifacts" ]
      trusted_proof_artifact_count json;
    assert_list_items_string
      [ "digestBinding"; "trustedOfficialProofArtifacts" ]
      "digestAlgorithm" "sha256" json;
    assert_list_items_string
      [ "artifactDigests"; "trustedOfficialProofArtifacts" ]
      "digestAlgorithm" "sha256" json)
  else (
    assert_string [ "commandSummaries"; "proofRunnerInvocation"; "format" ]
      "cabol-command-summary" json;
    assert_int [ "commandSummaries"; "proofRunnerInvocation"; "version" ] 1 json;
    assert_string [ "commandSummaries"; "proofRunnerInvocation"; "kind" ]
      "proof-runner-invocation" json;
    assert_bool [ "commandSummaries"; "proofRunnerInvocation"; "present" ]
      true json;
    assert_bool [ "commandSummaries"; "proofRunnerInvocation"; "planPresent" ]
      true json;
    assert_bool
      [ "commandSummaries"; "proofRunnerInvocation"; "executionResultPresent" ]
      false json;
    assert_bool [ "commandSummaries"; "proofRunnerInvocation"; "executed" ]
      false json;
    assert_string [ "commandSummaries"; "proofRunnerInvocation"; "status" ]
      "not-run" json;
    assert_null [ "commandSummaries"; "proofRunnerInvocation"; "commandDigest" ]
      json;
    assert_bool [ "machineStatus"; "proofRunnerSucceeded" ] false json;
    assert_string [ "verifierResult"; "status" ] "not-run" json)

let assert_runner_machine_projection scenario replay_json manifest_json
    proof_index_json =
  let status, phase, code, outcome, _proof_outputs_expected =
    scenario_expectation scenario
  in
  let diagnostic_count =
    require_json_int (scenario_name scenario) [ "machineDiagnosticCount" ]
      replay_json
  in
  let replay_rows =
    require_json_list (scenario_name scenario) [ "machineDiagnostics" ]
      replay_json
  in
  let assert_projection label json =
    assert_string [ "officialDirectProofRunnerMachine"; "format" ]
      "cabol-official-proof-runner-machine-summary" json;
    assert_int [ "officialDirectProofRunnerMachine"; "version" ] 1 json;
    assert_string [ "officialDirectProofRunnerMachine"; "target" ]
      target_name json;
    assert_string [ "officialDirectProofRunnerMachine"; "backendMode" ]
      backend_mode_name json;
    assert_string [ "officialDirectProofRunnerMachine"; "artifact" ]
      "contract.midnight-proof-runner-replay.json" json;
    assert_string
      [ "officialDirectProofRunnerMachine"; "machineStatus"; "phase" ]
      phase json;
    assert_string
      [ "officialDirectProofRunnerMachine"; "machineStatus"; "code" ]
      code json;
    assert_string
      [ "officialDirectProofRunnerMachine"; "machineStatus"; "status" ]
      status json;
    assert_string
      [ "officialDirectProofRunnerMachine"; "machineStatus"; "outcome" ]
      outcome json;
    assert_int [ "officialDirectProofRunnerMachine"; "machineDiagnosticCount" ]
      diagnostic_count json;
    let projected_rows =
      require_json_list label
        [ "officialDirectProofRunnerMachine"; "machineDiagnostics" ]
        json
    in
    if List.length projected_rows <> diagnostic_count then
      failwith
        (Printf.sprintf
           "%s projected %d machine diagnostic rows, expected %d" label
           (List.length projected_rows) diagnostic_count);
    if projected_rows <> replay_rows then
      failwith
        (Printf.sprintf
           "%s machine diagnostic rows differ from replay artifact:\n\
            replay %s\nprojection %s"
           label
           (Yojson.Safe.pretty_to_string (`List replay_rows))
           (Yojson.Safe.pretty_to_string (`List projected_rows)));
    if String.equal phase "contract-reject" then
      match projected_rows with
      | [ row ] ->
          assert_string [ "diagnosticKind" ] "observed-contract-reject" row;
          assert_bool [ "observedFailure" ] true row;
          assert_string [ "contractRejectCode" ] "COMMIT-REJECT-001" row
      | _ ->
          failwith
            (label
           ^ " contract-reject projection expected one observed diagnostic row")
  in
  assert_projection "manifest proof-runner machine projection" manifest_json;
  assert_projection "proof-index proof-runner machine projection" proof_index_json

let assert_bulletin_bundle_manifest_and_proof_index scenario manifest_json
    proof_index_json =
  match scenario with
  | Verified_bulletin_bundle_success ->
      assert_bool [ "officialZkir" ] true manifest_json;
      assert_bool [ "rawZkirEmitted" ] true manifest_json;
      assert_bool [ "officialZkir" ] true proof_index_json;
      assert_bool [ "rawZkirEmitted" ] true proof_index_json;
      assert_string [ "officialDirectComparisonGate"; "status" ]
        "blocked-release-ineligible-comparison-evidence" manifest_json;
      assert_string
        [ "officialDirectComparisonGate"; "byteComparisonStatus" ]
        "compact-direct-byte-comparison-passed" manifest_json;
      assert_string
        [ "officialDirectComparisonGate"; "managedReferenceProvenance" ]
        "official-direct-promoted-output" manifest_json;
      assert_string
        [ "officialDirectComparisonGate"; "managedReferenceTrustStatus" ]
        "official-direct-self-reference-release-ineligible" manifest_json;
      assert_bool
        [ "officialDirectComparisonGate"; "managedReferenceReleaseEligible" ]
        false manifest_json;
      assert_bool [ "officialDirectComparisonGate"; "releaseGateSatisfied" ]
        false manifest_json;
      assert_bool
        [ "officialDirectComparisonGate"; "enforcedForOfficialSuccess" ]
        false manifest_json;
      assert_string_list [ "officialDirectComparisonGate"; "proofCircuits" ]
        [ "post_message"; "clear_message" ]
        manifest_json;
      assert_int [ "officialDirectComparisonGate"; "proofCircuitCount" ] 2
        manifest_json;
      assert_int
        [ "officialDirectComparisonGate"; "byteComparisonAvailableCount" ]
        2 manifest_json;
      assert_int [ "officialDirectComparisonGate"; "byteComparisonMatchCount" ]
        2 manifest_json;
      assert_int
        [ "officialDirectComparisonGate"; "byteComparisonMismatchCount" ]
        0 manifest_json;
      assert_int
        [
          "officialDirectComparisonGate";
          "releaseEligibleByteComparisonMatchCount";
        ]
        0 manifest_json;
      assert_int
        [
          "officialDirectComparisonGate";
          "releaseIneligibleByteComparisonMatchCount";
        ]
        2 manifest_json;
      assert_int
        [ "officialDirectComparisonGate"; "officialDirectReferenceByteMatchCount" ]
        2 manifest_json;
      assert_string_list [ "officialDirectComparisonGate"; "failures" ]
        [
          "official-direct-comparison-release-provenance-ineligible";
        ]
        manifest_json
  | _ -> ()

type proof_runner_replay_file_result =
  | Proof_runner_replay_exact
  | Proof_runner_replay_generic
  | Proof_runner_replay_unsupported

type proof_runner_replay_file_counts = {
  replay_file_count : int;
  exact_replay_file_count : int;
  generic_replay_file_count : int;
  skipped_replay_file_count : int;
}

let empty_proof_runner_replay_file_counts =
  {
    replay_file_count = 0;
    exact_replay_file_count = 0;
    generic_replay_file_count = 0;
    skipped_replay_file_count = 0;
  }

let add_proof_runner_replay_file_result counts = function
  | Proof_runner_replay_exact ->
      {
        counts with
        replay_file_count = counts.replay_file_count + 1;
        exact_replay_file_count = counts.exact_replay_file_count + 1;
      }
  | Proof_runner_replay_generic ->
      {
        counts with
        replay_file_count = counts.replay_file_count + 1;
        generic_replay_file_count = counts.generic_replay_file_count + 1;
      }
  | Proof_runner_replay_unsupported ->
      {
        counts with
        skipped_replay_file_count = counts.skipped_replay_file_count + 1;
      }

let scenario_matches_replay_artifact json scenario =
  let status, phase, code, outcome, _proof_outputs_expected =
    scenario_expectation scenario
  in
  (match json_string_path json [ "propertyReplay"; "scenario" ] with
  | Some replay_scenario -> String.equal replay_scenario (scenario_name scenario)
  | None -> true)
  && json_string_path json [ "contract" ] = Some (scenario_contract scenario)
  && json_string_path json [ "status" ] = Some status
  && json_string_path json [ "machineStatus"; "phase" ] = Some phase
  && json_string_path json [ "machineStatus"; "code" ] = Some code
  && json_string_path json [ "machineStatus"; "status" ] = Some status
  && json_string_path json [ "machineStatus"; "outcome" ] = Some outcome
  && json_bool_path json [ "officialZkir" ]
     = Some (scenario_official_success scenario)
  && json_bool_path json [ "rawZkirEmitted" ]
     = Some (scenario_official_success scenario)
  && json_bool_path json [ "proofRunnerSuccessTrusted" ]
     = Some (scenario_trusted_success scenario)
  && json_string_path json [ "officialSuccessGateStatus" ]
     = Some (scenario_gate_status scenario)
  && json_string_path json [ "officialSuccessPromotionStatus" ]
     = Some (scenario_promotion_status scenario)
  &&
  match scenario_replay_input_validation_status scenario with
  | Some expected ->
      json_string_path json [ "replayInputValidationStatus" ] = Some expected
  | None -> true

let replay_artifact_scenario_candidates json =
  all_scenarios
  |> List.filter (scenario_matches_replay_artifact json)

let assert_replay_artifact_self_consistency label json =
  assert_string [ "format" ] "cabol-official-proof-runner-replay-artifact" json;
  assert_int [ "version" ] 1 json;
  assert_string [ "target" ] target_name json;
  assert_string [ "backendMode" ] backend_mode_name json;
  assert_string [ "schemaContract"; "digestAlgorithm" ] "sha256" json;
  assert_string [ "schemaContract"; "stability" ]
    "stable-for-property-replay-v1" json;
  let status = require_json_string label [ "status" ] json in
  let phase = require_json_string label [ "machineStatus"; "phase" ] json in
  let code = require_json_string label [ "machineStatus"; "code" ] json in
  let outcome =
    require_json_string label [ "machineStatus"; "outcome" ] json
  in
  assert_string [ "machineStatus"; "status" ] status json;
  assert_string [ "propertyReplay"; "assertPhase" ] phase json;
  assert_string [ "propertyReplay"; "assertCode" ] code json;
  assert_string [ "propertyReplay"; "assertStatus" ] status json;
  assert_string [ "propertyReplay"; "assertOutcome" ] outcome json;
  assert_bool [ "propertyReplay"; "requiresRandomGenerator" ] false json;
  assert_bool [ "propertyReplay"; "privatePayloadsRedacted" ] true json;
  (match json_string_path json [ "propertyReplay"; "scenario" ] with
  | Some _ ->
      assert_string_list_contains [ "propertyReplay"; "stableFields" ]
        "propertyReplay.scenario" json
  | None -> ());
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.decisionStatus" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedLedger" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedProofToolContract" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "externalContractDecision.selectedProofRunnerContract" json;
  assert_external_contract_decision_evidence label json;
  assert_external_contract_decision_stable_fields json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "digestBinding.complete" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "digestBinding.missingDigestFields" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "digestBinding.digestAlgorithm" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.versionProbe.kind" json;
  assert_string_list_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.proofRunnerInvocation.kind" json;
  assert_string_list_not_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.versionProbe.commandDigest" json;
  assert_string_list_not_contains [ "propertyReplay"; "stableFields" ]
    "commandSummaries.proofRunnerInvocation.stdoutByteLength" json;
  assert_string [ "digestBinding"; "digestAlgorithm" ] "sha256" json;
  let missing_digest_fields =
    require_json_list label [ "digestBinding"; "missingDigestFields" ] json
  in
  assert_bool [ "digestBinding"; "complete" ]
    (missing_digest_fields = []) json;
  let rows = require_json_list label [ "machineDiagnostics" ] json in
  assert_int [ "machineDiagnosticCount" ] (List.length rows) json;
  rows
  |> List.iter (fun row ->
         assert_string [ "target" ] target_name row;
         assert_string [ "backendMode" ] backend_mode_name row;
         assert_string [ "layer" ] "official-proof-runner-replay" row;
         assert_string [ "locationKind" ]
           "official-proof-runner-replay-artifact" row;
         assert_string [ "location"; "kind" ]
           "official-proof-runner-replay-artifact" row;
         assert_string [ "location"; "artifact" ]
           "contract.midnight-proof-runner-replay.json" row;
         assert_string [ "redactionStatus" ]
           "replay-input-payloads-and-runner-stdout-stderr-redacted" row);
  assert_private_values_redacted label json

let assert_raw_proof_runner_replay_file label json =
  assert_replay_artifact_self_consistency label json;
  match replay_artifact_scenario_candidates json with
  | [ scenario ] ->
      assert_replay_artifact scenario json;
      Proof_runner_replay_exact
  | [] -> Proof_runner_replay_generic
  | _ambiguous -> Proof_runner_replay_generic

let assert_wrapped_proof_runner_replay_file label json =
  assert_string [ "format" ] "cabol-generated-proof-runner-replay-file" json;
  assert_int [ "version" ] 1 json;
  assert_string [ "sourceProperty" ] property_midnight_replay_schema json;
  assert_string [ "target" ] target_name json;
  assert_string [ "backendMode" ] backend_mode_name json;
  let scenario_name = require_json_string label [ "scenario" ] json in
  let scenario =
    match scenario_of_name scenario_name with
    | Some scenario -> scenario
    | None ->
        failwith
          (Printf.sprintf "%s unknown proof-runner scenario %S" label
             scenario_name)
  in
  let artifact = require_json_value label [ "artifact" ] json in
  let manifest = require_json_value label [ "manifest" ] json in
  let proof_index = require_json_value label [ "proofIndex" ] json in
  assert_replay_artifact_self_consistency label artifact;
  assert_replay_artifact scenario artifact;
  assert_runner_machine_projection scenario artifact manifest proof_index;
  assert_bulletin_bundle_manifest_and_proof_index scenario manifest proof_index;
  Proof_runner_replay_exact

let assert_proof_runner_replay_file_json label json =
  match json_string_path json [ "format" ] with
  | Some "cabol-generated-proof-runner-replay-file" ->
      assert_wrapped_proof_runner_replay_file label json
  | Some "cabol-official-proof-runner-replay-artifact" ->
      assert_raw_proof_runner_replay_file label json
  | _ -> Proof_runner_replay_unsupported

let proof_runner_replay_input_files cfg =
  let replay_input =
    match cfg.replay_input_path with
    | Some path -> path
    | None ->
        failwith
          ("--replay-input PATH is required for " ^ property_midnight_replay_file)
  in
  if not (Sys.file_exists replay_input) then
    failwith ("proof-runner replay input not found: " ^ replay_input)
  else if Sys.is_directory replay_input then
    let files =
      Sys.readdir replay_input
      |> Array.to_list
      |> List.filter (String.ends_with ~suffix:".json")
      |> List.sort String.compare
      |> List.map (Filename.concat replay_input)
    in
    if files = [] then
      failwith
        ("proof-runner replay input directory has no JSON files: "
       ^ replay_input)
    else files
  else [ replay_input ]

let assert_production_proof_runner_replay_summary cfg counts =
  match cfg.replay_input_path with
  | None -> ()
  | Some replay_input ->
      let result = Cabol_midnight.Replay_file.replay_path replay_input in
      if Cabol_midnight.Replay_file.has_errors result then
        failwith
          (Printf.sprintf
             "production proof-runner replay validator failed: %s"
             (Cabol_midnight.Replay_file.human_summary result));
      if result.supported_count <> counts.replay_file_count then
        failwith
          (Printf.sprintf
             "production proof-runner replay supported %d files, expected %d"
             result.supported_count counts.replay_file_count);
      if result.valid_count <> counts.replay_file_count || result.invalid_count <> 0
      then
        failwith
          (Printf.sprintf
             "production proof-runner replay validity mismatch: valid=%d invalid=%d expected valid=%d"
             result.valid_count result.invalid_count counts.replay_file_count);
      if result.skipped_count <> counts.skipped_replay_file_count then
        failwith
          (Printf.sprintf
             "production proof-runner replay skipped %d files, expected %d"
             result.skipped_count counts.skipped_replay_file_count);
      let exact_count =
        result.files
        |> List.fold_left
             (fun count file ->
               if file.Cabol_midnight.Replay_file.exact_replay then count + 1
               else count)
             0
      in
      if exact_count <> counts.exact_replay_file_count then
        failwith
          (Printf.sprintf
             "production proof-runner replay exact-checked %d files, expected %d"
             exact_count counts.exact_replay_file_count);
      assert_production_replay_summary_fields
        "production proof-runner replay" result
        ~supported:counts.replay_file_count ~valid:counts.replay_file_count
        ~invalid:0 ~skipped:counts.skipped_replay_file_count
        ~exact:counts.exact_replay_file_count
        ~generic:counts.generic_replay_file_count;
      let wrapper_count, exact_wrapper_count =
        result.files
        |> List.fold_left
             (fun (wrappers, exact_wrappers) file ->
               match file.Cabol_midnight.Replay_file.artifact_kind with
               | Cabol_midnight.Replay_file.Proof_runner_wrapper ->
                   ( wrappers + 1,
                     if file.Cabol_midnight.Replay_file.exact_replay then
                       exact_wrappers + 1
                     else exact_wrappers )
               | _ -> (wrappers, exact_wrappers))
             (0, 0)
      in
      if wrapper_count > 0 && exact_wrapper_count <> wrapper_count then
        failwith
          (Printf.sprintf
             "production proof-runner replay exact-checked %d wrapper files, expected %d"
             exact_wrapper_count wrapper_count)

let rec first_wrapped_proof_runner_replay_file = function
  | [] -> None
  | path :: rest -> (
      try
        let json = Yojson.Safe.from_file path in
        match json_string_path json [ "format" ] with
        | Some "cabol-generated-proof-runner-replay-file" -> Some (path, json)
        | _ -> first_wrapped_proof_runner_replay_file rest
      with _exn -> first_wrapped_proof_runner_replay_file rest)

let rec first_raw_proof_runner_replay_file = function
  | [] -> None
  | path :: rest -> (
      try
        let json = Yojson.Safe.from_file path in
        match json_string_path json [ "format" ] with
        | Some "cabol-official-proof-runner-replay-artifact" ->
            Some (path, json)
        | _ -> first_raw_proof_runner_replay_file rest
      with _exn -> first_raw_proof_runner_replay_file rest)

let tamper_proof_runner_manifest_projection label json =
  let manifest = require_json_value label [ "manifest" ] json in
  let machine =
    require_json_value label
      [ "manifest"; "officialDirectProofRunnerMachine" ]
      json
  in
  let machine_status =
    require_json_value label
      [
        "manifest";
        "officialDirectProofRunnerMachine";
        "machineStatus";
      ]
      json
  in
  let tampered_status =
    replace_json_field "code"
      (`String "tampered-production-replay-code")
      machine_status
  in
  let tampered_machine =
    replace_json_field "machineStatus" tampered_status machine
  in
  let tampered_manifest =
    replace_json_field "officialDirectProofRunnerMachine" tampered_machine
      manifest
  in
  replace_json_field "manifest" tampered_manifest json

let alternate_proof_runner_scenario_name current =
  if String.equal current "verified-success" then "successful-replay"
  else "verified-success"

let tamper_proof_runner_wrapper_scenario label json =
  let current = require_json_string label [ "scenario" ] json in
  replace_json_field "scenario"
    (`String (alternate_proof_runner_scenario_name current))
    json

let tamper_proof_runner_raw_scenario label json =
  let property_replay =
    require_json_value label [ "propertyReplay" ] json
  in
  let current =
    require_json_string label [ "propertyReplay"; "scenario" ] json
  in
  let tampered_property_replay =
    replace_json_field "scenario"
      (`String (alternate_proof_runner_scenario_name current))
      property_replay
  in
  replace_json_field "propertyReplay" tampered_property_replay json

let tamper_proof_runner_raw_machine_status label json =
  let machine_status = require_json_value label [ "machineStatus" ] json in
  let official_success_allowed =
    match json_bool_path json [ "machineStatus"; "officialSuccessAllowed" ] with
    | Some value -> value
    | None ->
        failwith
          (label ^ " machineStatus.officialSuccessAllowed expected boolean")
  in
  let tampered_status =
    replace_json_field "officialSuccessAllowed"
      (`Bool (not official_success_allowed))
      machine_status
  in
  replace_json_field "machineStatus" tampered_status json

let assert_production_proof_runner_replay_tamper files =
  match first_wrapped_proof_runner_replay_file files with
  | None -> ()
  | Some (path, json) ->
      let label = "production proof-runner replay tamper" in
      let dir = make_temp_dir "cabol_proof_runner_replay_tamper" in
      let tampered_path =
        Filename.concat dir
          ("tampered-" ^ sanitize_filename (Filename.basename path))
      in
      let tampered = tamper_proof_runner_manifest_projection label json in
      write_text_file tampered_path (Yojson.Safe.pretty_to_string tampered ^ "\n");
      let result = Cabol_midnight.Replay_file.replay_path tampered_path in
      if result.invalid_count <> 1 || not (Cabol_midnight.Replay_file.has_errors result)
      then
        failwith
          (Printf.sprintf
             "production proof-runner replay tampered manifest unexpectedly passed: %s"
             (Cabol_midnight.Replay_file.human_summary result));
      let errors =
        result.files
        |> List.concat_map (fun file -> file.Cabol_midnight.Replay_file.errors)
        |> String.concat "\n"
      in
      assert_contains_text label
        "manifest.officialDirectProofRunnerMachine.machineStatus.code" errors;
      let scenario_label = "production proof-runner replay scenario tamper" in
      let scenario_tampered_path =
        Filename.concat dir
          ("tampered-scenario-" ^ sanitize_filename (Filename.basename path))
      in
      let scenario_tampered =
        tamper_proof_runner_wrapper_scenario scenario_label json
      in
      write_text_file scenario_tampered_path
        (Yojson.Safe.pretty_to_string scenario_tampered ^ "\n");
      let scenario_result =
        Cabol_midnight.Replay_file.replay_path scenario_tampered_path
      in
      if
        scenario_result.invalid_count <> 1
        || not (Cabol_midnight.Replay_file.has_errors scenario_result)
      then
        failwith
          (Printf.sprintf
             "production proof-runner replay tampered scenario unexpectedly passed: %s"
             (Cabol_midnight.Replay_file.human_summary scenario_result));
      let scenario_errors =
        scenario_result.files
        |> List.concat_map (fun file -> file.Cabol_midnight.Replay_file.errors)
        |> String.concat "\n"
      in
      assert_contains_text scenario_label "propertyReplay.scenario"
        scenario_errors

let assert_production_proof_runner_raw_replay_tamper files =
  match first_raw_proof_runner_replay_file files with
  | None -> ()
  | Some (path, json) ->
      let label = "production proof-runner raw replay tamper" in
      let dir = make_temp_dir "cabol_proof_runner_raw_replay_tamper" in
      let tampered_path =
        Filename.concat dir
          ("tampered-" ^ sanitize_filename (Filename.basename path))
      in
      let tampered = tamper_proof_runner_raw_machine_status label json in
      write_text_file tampered_path (Yojson.Safe.pretty_to_string tampered ^ "\n");
      let result = Cabol_midnight.Replay_file.replay_path tampered_path in
      if result.invalid_count <> 1 || not (Cabol_midnight.Replay_file.has_errors result)
      then
        failwith
          (Printf.sprintf
             "production proof-runner raw replay tampered machine status unexpectedly passed: %s"
             (Cabol_midnight.Replay_file.human_summary result));
      let errors =
        result.files
        |> List.concat_map (fun file -> file.Cabol_midnight.Replay_file.errors)
        |> String.concat "\n"
      in
      assert_contains_text label "machineStatus.officialSuccessAllowed" errors;
      let scenario_label = "production proof-runner raw replay scenario tamper" in
      let scenario_tampered_path =
        Filename.concat dir
          ("tampered-scenario-" ^ sanitize_filename (Filename.basename path))
      in
      let scenario_tampered =
        tamper_proof_runner_raw_scenario scenario_label json
      in
      write_text_file scenario_tampered_path
        (Yojson.Safe.pretty_to_string scenario_tampered ^ "\n");
      let scenario_result =
        Cabol_midnight.Replay_file.replay_path scenario_tampered_path
      in
      if
        scenario_result.invalid_count <> 1
        || not (Cabol_midnight.Replay_file.has_errors scenario_result)
      then
        failwith
          (Printf.sprintf
             "production proof-runner raw replay tampered scenario unexpectedly passed: %s"
             (Cabol_midnight.Replay_file.human_summary scenario_result));
      let scenario_errors =
        scenario_result.files
        |> List.concat_map (fun file -> file.Cabol_midnight.Replay_file.errors)
        |> String.concat "\n"
      in
      assert_contains_text scenario_label "propertyReplay.scenario"
        scenario_errors

let assert_proof_runner_replay_files cfg =
  let files = proof_runner_replay_input_files cfg in
  let counts =
    files
    |> List.fold_left
         (fun counts path ->
           let json =
             try Yojson.Safe.from_file path
             with exn ->
               failwith
                 (Printf.sprintf
                    "proof-runner replay file %s failed to parse: %s" path
                    (Printexc.to_string exn))
           in
           let result =
             assert_proof_runner_replay_file_json
               ("proof-runner replay file " ^ path)
               json
           in
           add_proof_runner_replay_file_result counts result)
         empty_proof_runner_replay_file_counts
  in
  if counts.replay_file_count = 0 then
    failwith
      (Printf.sprintf
         "proof-runner replay input contained no supported replay files: %s"
         (Option.value cfg.replay_input_path ~default:"<missing>"));
  assert_production_proof_runner_replay_summary cfg counts;
  assert_production_proof_runner_replay_tamper files;
  assert_production_proof_runner_raw_replay_tamper files;
  counts

let add_generated_proof_runner_replay_scenario scenario artifact_json =
  let replay_scenario = scenario_name scenario in
  let property_replay =
    match json_path artifact_json [ "propertyReplay" ] with
    | Some (`Assoc fields) ->
        let stable_fields =
          match List.assoc_opt "stableFields" fields with
          | Some stable_fields ->
              add_json_string_list_member "propertyReplay.scenario"
                stable_fields
          | None -> `List [ `String "propertyReplay.scenario" ]
        in
        `Assoc
          (("scenario", `String replay_scenario)
          :: ("stableFields", stable_fields)
          :: (fields |> List.remove_assoc "scenario"
             |> List.remove_assoc "stableFields"))
    | Some _ ->
        failwith "cannot add generated proof-runner scenario to non-object propertyReplay"
    | None ->
        failwith "cannot add generated proof-runner scenario without propertyReplay"
  in
  replace_json_field "propertyReplay" property_replay artifact_json

let write_proof_runner_replay_file cfg ~iteration ~scenario ~artifact_json
    ~manifest_json ~proof_index_json =
  match cfg.replay_output_dir with
  | None -> None
  | Some output_dir ->
      ensure_dir output_dir;
      let filename =
        Printf.sprintf "%03d-%s-proof-runner-replay.json" iteration
          (sanitize_filename (scenario_name scenario))
      in
      let path = Filename.concat output_dir filename in
      let raw_filename =
        Printf.sprintf "%03d-%s-contract.midnight-proof-runner-replay.json"
          iteration (sanitize_filename (scenario_name scenario))
      in
      let raw_path = Filename.concat output_dir raw_filename in
      let artifact_json =
        add_generated_proof_runner_replay_scenario scenario artifact_json
      in
      let json =
        `Assoc
          [
            ("format", `String "cabol-generated-proof-runner-replay-file");
            ("version", `Int 1);
            ("sourceProperty", `String property_midnight_replay_schema);
            ("seed", `Int cfg.seed);
            ("iteration", `Int iteration);
            ("shrinkLimit", `Int cfg.shrink_limit);
            ("target", `String target_name);
            ("backendMode", `String backend_mode_name);
            ("scenario", `String (scenario_name scenario));
            ( "artifactName",
              `String "contract.midnight-proof-runner-replay.json" );
            ("artifact", artifact_json);
            ("manifestName", `String "contract.midnight-artifacts.json");
            ("manifest", manifest_json);
            ("proofIndexName", `String "contract.proof-artifacts.json");
            ("proofIndex", proof_index_json);
          ]
      in
      write_text_file raw_path (Yojson.Safe.pretty_to_string artifact_json ^ "\n");
      write_text_file path (Yojson.Safe.pretty_to_string json ^ "\n");
      Some path

type direct_comparison_fixture =
  | Direct_comparison_disclosed_scalar
  | Direct_comparison_disclosed_bytes
  | Direct_comparison_disclosed_field

type direct_comparison_outcome =
  | Direct_comparison_missing_reference
  | Direct_comparison_byte_mismatch
  | Direct_comparison_byte_match

type direct_comparison_scenario = {
  direct_comparison_fixture : direct_comparison_fixture;
  direct_comparison_outcome : direct_comparison_outcome;
}

let all_direct_comparison_fixtures =
  [
    Direct_comparison_disclosed_scalar;
    Direct_comparison_disclosed_bytes;
    Direct_comparison_disclosed_field;
  ]

let all_direct_comparison_outcomes =
  [
    Direct_comparison_missing_reference;
    Direct_comparison_byte_mismatch;
    Direct_comparison_byte_match;
  ]

let direct_comparison_fixture_slug = function
  | Direct_comparison_disclosed_scalar -> "disclosed-scalar"
  | Direct_comparison_disclosed_bytes -> "disclosed-bytes"
  | Direct_comparison_disclosed_field -> "disclosed-field"

let direct_comparison_fixture_circuit = function
  | Direct_comparison_disclosed_scalar -> "set_value"
  | Direct_comparison_disclosed_bytes -> "set_key"
  | Direct_comparison_disclosed_field -> "set_field"

let direct_comparison_fixture_ledger = function
  | Direct_comparison_disclosed_scalar -> "current_value"
  | Direct_comparison_disclosed_bytes -> "ledger_key"
  | Direct_comparison_disclosed_field -> "current_field"

let direct_comparison_fixture_program = function
  | Direct_comparison_disclosed_scalar ->
      Model.midnight_disclosed_ledger_write_program ()
  | Direct_comparison_disclosed_bytes ->
      Model.midnight_disclosed_ledger_bytes_program ()
  | Direct_comparison_disclosed_field ->
      Model.midnight_disclosed_ledger_field_program ()

let direct_comparison_outcome_name = function
  | Direct_comparison_missing_reference -> "missing-managed-proof-reference"
  | Direct_comparison_byte_mismatch -> "managed-proof-byte-mismatch"
  | Direct_comparison_byte_match -> "managed-proof-byte-match"

let all_direct_comparison_scenarios =
  all_direct_comparison_fixtures
  |> List.concat_map (fun fixture ->
         all_direct_comparison_outcomes
         |> List.map (fun outcome ->
                {
                  direct_comparison_fixture = fixture;
                  direct_comparison_outcome = outcome;
                }))

let direct_comparison_scenario_for_iteration seed iteration =
  let index =
    (seed + iteration) mod List.length all_direct_comparison_scenarios
  in
  List.nth all_direct_comparison_scenarios index

let direct_comparison_scenario_name scenario =
  let outcome_name =
    direct_comparison_outcome_name scenario.direct_comparison_outcome
  in
  match scenario.direct_comparison_fixture with
  | Direct_comparison_disclosed_scalar -> outcome_name
  | fixture -> direct_comparison_fixture_slug fixture ^ "-" ^ outcome_name

let direct_comparison_scenario_of_name name =
  all_direct_comparison_scenarios
  |> List.find_opt (fun scenario ->
         String.equal (direct_comparison_scenario_name scenario) name)

let direct_comparison_expected scenario =
  match scenario.direct_comparison_outcome with
  | Direct_comparison_missing_reference ->
      ( "waiting-for-managed-zkir-reference",
        "byte-comparison-unavailable",
        "managed-reference-unavailable-or-untrusted",
        "managed-reference-release-ineligible",
        Some "MIDNIGHT-COMPARISON-MANAGED-ZKIR-REFERENCE-MISSING",
        "comparison-evidence-unavailable",
        "comparison-evidence-unavailable",
        0,
        0,
        0,
        0,
        0,
        [ "byte-comparison-unavailable-for-release-gate" ] )
  | Direct_comparison_byte_mismatch ->
      ( "ready-for-byte-comparison",
        "byte-mismatch",
        "compact-managed-toolchain-output",
        "compact-managed-reference-unaudited",
        Some "MIDNIGHT-COMPARISON-BYTE-MISMATCH",
        "blocked-compact-direct-byte-mismatch",
        "blocked-compact-direct-byte-mismatch",
        1,
        0,
        1,
        0,
        0,
        [ "compact-managed-reference-audit-missing" ] )
  | Direct_comparison_byte_match ->
      ( "ready-for-byte-comparison",
        "byte-match",
        "compact-managed-toolchain-output",
        "compact-managed-reference-unaudited",
        None,
        "blocked-release-ineligible-comparison-evidence",
        "compact-direct-byte-comparison-passed",
        1,
        1,
        0,
        0,
        1,
        [ "compact-managed-reference-audit-missing" ] )

let direct_comparison_program scenario =
  let label =
    "direct comparison "
    ^ direct_comparison_fixture_slug scenario.direct_comparison_fixture
    ^ " model"
  in
  parse_rendered_source label
    (render_positive_or_fail label
       (direct_comparison_fixture_program scenario.direct_comparison_fixture))

let direct_comparison_fake_compact_script scenario =
  let circuit =
    direct_comparison_fixture_circuit scenario.direct_comparison_fixture
  in
  let ledger =
    direct_comparison_fixture_ledger scenario.direct_comparison_fixture
  in
  let managed_zkir_command =
    match scenario.direct_comparison_outcome with
    | Direct_comparison_byte_match ->
        Printf.sprintf
          "cp \"$out/direct-zkir/raw-artifact/%s.zkir.experimental\" \
           \"$out/zkir/%s.zkir\""
          circuit circuit
    | Direct_comparison_byte_mismatch ->
        Printf.sprintf
          "printf 'different-managed-zkir\\n' > \"$out/zkir/%s.zkir\""
          circuit
    | Direct_comparison_missing_reference ->
        "printf 'unexpected missing-reference tool invocation\\n' >&2; exit 42"
  in
  Printf.sprintf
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
  "circuits": ["%s"],
  "witnesses": [],
  "ledger": ["%s"]
}
JSON
printf 'export {}\n' > "$out/contract/index.js"
printf 'export {}\n' > "$out/contract/index.d.ts"
printf '{}\n' > "$out/contract/index.js.map"
if [ ! -s "$out/direct-zkir/raw-artifact/%s.zkir.experimental" ]; then
  exit 41
fi
%s
printf 'fake-bzkir\n' > "$out/zkir/%s.bzkir"
printf 'fake-prover-key\n' > "$out/keys/%s.prover"
printf 'fake-verifier-key\n' > "$out/keys/%s.verifier"
exit 0
|}
    circuit ledger circuit managed_zkir_command circuit circuit circuit

let compile_direct_comparison_scenario scenario iteration =
  let dir =
    make_temp_dir
      (Printf.sprintf "cabol_generated_direct_comparison_%s_%d"
         (direct_comparison_scenario_name scenario)
         iteration)
  in
  let program = direct_comparison_program scenario in
  let result =
    match scenario.direct_comparison_outcome with
    | Direct_comparison_missing_reference ->
        Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:false
          ~output_dir:dir program
    | Direct_comparison_byte_mismatch | Direct_comparison_byte_match ->
        let tool = Filename.concat dir "fake-compact" in
        write_executable tool (direct_comparison_fake_compact_script scenario);
        Cabol_midnight.Backend.compile_to_directory ~invoke_toolchain:true
          ~compact_tool:tool ~output_dir:dir program
  in
  if Cabol_midnight.Backend.has_errors result then
    failwith
      (Printf.sprintf "direct comparison scenario %s compiled with errors"
         (direct_comparison_scenario_name scenario));
  ( dir,
    Yojson.Safe.from_file
      (Filename.concat dir "contract.direct-zkir-comparison.json"),
    Yojson.Safe.from_file
      (Filename.concat dir "contract.midnight-artifacts.json") )

let assert_direct_comparison_machine_projection label comparison manifest =
  let rows = require_json_list label [ "machineDiagnostics" ] comparison in
  let projected =
    require_json_list label
      [ "directZkirComparisonStatus"; "machineDiagnostics" ]
      manifest
  in
  if rows <> projected then
    failwith
      (Printf.sprintf
         "%s direct comparison machine rows differ from manifest projection:\n\
          comparison %s\nmanifest %s"
         label (Yojson.Safe.pretty_to_string (`List rows))
         (Yojson.Safe.pretty_to_string (`List projected)));
  assert_int [ "directZkirComparisonStatus"; "machineDiagnosticCount" ]
    (List.length rows) manifest

let assert_direct_comparison_machine_schema scenario comparison manifest =
  let label = direct_comparison_scenario_name scenario in
  let expected_compact_name =
    direct_comparison_fixture_circuit scenario.direct_comparison_fixture
  in
  let comparison_state, comparison_result, provenance, trust_status,
      expected_code, gate_status, byte_gate_status, byte_available_count,
      byte_match_count, byte_mismatch_count, release_match_count,
      release_ineligible_match_count, release_blockers =
    direct_comparison_expected scenario
  in
  assert_string [ "format" ] "cabol-direct-zkir-comparison" comparison;
  assert_string [ "target" ] target_name comparison;
  assert_string [ "managedReferenceProvenance" ] provenance comparison;
  assert_string [ "managedReferenceTrustStatus" ] trust_status comparison;
  assert_bool [ "managedReferenceReleaseEligible" ] false comparison;
  assert_string [ "directZkirComparisonStatus"; "managedReferenceProvenance" ]
    provenance manifest;
  assert_string [ "directZkirComparisonStatus"; "managedReferenceTrustStatus" ]
    trust_status manifest;
  assert_bool [ "directZkirComparisonStatus"; "managedReferenceReleaseEligible" ]
    false manifest;
  let circuits = require_json_list label [ "circuits" ] comparison in
  let circuit =
    match circuits with
    | [ circuit ] -> circuit
    | rows ->
        failwith
          (Printf.sprintf "%s expected one comparison circuit row, got %d"
             label (List.length rows))
  in
  assert_string [ "compactName" ] expected_compact_name circuit;
  assert_string [ "comparisonState" ] comparison_state circuit;
  assert_string [ "comparisonResult" ] comparison_result circuit;
  assert_string [ "comparisonKind" ] "proof-zkir-byte-reference" circuit;
  assert_string [ "managedReferenceKind" ] "proof-zkir" circuit;
  assert_string [ "managedReferenceProvenance" ] provenance circuit;
  assert_string [ "managedReferenceTrustStatus" ] trust_status circuit;
  assert_bool [ "requiredForProof" ] true circuit;
  assert_bool [ "managedReferenceReleaseEligible" ] false circuit;
  assert_bool [ "releaseComparisonEligible" ] false circuit;
  assert_string_list [ "releaseComparisonBlockers" ] release_blockers circuit;
  assert_int [ "comparisonSummary"; "byteComparisonAvailableCount" ]
    byte_available_count comparison;
  assert_int [ "comparisonSummary"; "byteComparisonMatchCount" ]
    byte_match_count comparison;
  assert_int [ "comparisonSummary"; "byteComparisonMismatchCount" ]
    byte_mismatch_count comparison;
  assert_int [ "comparisonSummary"; "releaseEligibleByteComparisonMatchCount" ]
    release_match_count comparison;
  assert_int [ "comparisonSummary"; "releaseIneligibleByteComparisonMatchCount" ]
    release_ineligible_match_count comparison;
  assert_int [ "comparisonSummary"; "compactManagedReferenceByteMatchCount" ]
    (match scenario.direct_comparison_outcome with
    | Direct_comparison_byte_match -> 1
    | _ -> 0)
    comparison;
  assert_string [ "officialDirectComparisonGate"; "status" ] gate_status
    manifest;
  assert_string [ "officialDirectComparisonGate"; "byteComparisonStatus" ]
    byte_gate_status manifest;
  assert_bool [ "officialDirectComparisonGate"; "releaseGateSatisfied" ] false
    manifest;
  assert_direct_comparison_machine_projection label comparison manifest;
  let rows = require_json_list label [ "machineDiagnostics" ] comparison in
  match expected_code with
  | None ->
      if rows <> [] then
        failwith
          (Printf.sprintf "%s expected no machine diagnostics, got %s" label
             (Yojson.Safe.pretty_to_string (`List rows)));
      assert_int [ "machineDiagnosticCount" ] 0 comparison
  | Some code -> (
      assert_int [ "machineDiagnosticCount" ] 1 comparison;
      match rows with
      | [ row ] ->
          assert_string [ "target" ] target_name row;
          assert_string [ "backendMode" ] backend_mode_name row;
          assert_string [ "phase" ] "comparison" row;
          assert_string [ "layer" ] "direct-zkir-comparison" row;
          assert_string [ "code" ] code row;
          assert_string [ "locationKind" ] "direct-zkir-comparison-circuit" row;
          assert_string [ "redactionStatus" ] "public-artifact-metadata-only" row;
          assert_string [ "location"; "kind" ] "direct-zkir-comparison-circuit"
            row;
          assert_string [ "location"; "artifact" ]
            "contract.direct-zkir-comparison.json" row;
          assert_string [ "location"; "compactName" ] expected_compact_name row;
          assert_string [ "location"; "comparisonState" ] comparison_state row;
          assert_string [ "location"; "comparisonResult" ] comparison_result row;
          assert_bool [ "location"; "requiredForProof" ] true row
      | _ ->
          failwith
            (Printf.sprintf "%s expected one diagnostic row, got %d" label
               (List.length rows)))

type direct_comparison_replay_file_result =
  | Direct_comparison_replay_exact
  | Direct_comparison_replay_generic
  | Direct_comparison_replay_unsupported

type direct_comparison_replay_file_counts = {
  direct_replay_file_count : int;
  direct_exact_replay_file_count : int;
  direct_generic_replay_file_count : int;
  direct_skipped_replay_file_count : int;
}

let empty_direct_comparison_replay_file_counts =
  {
    direct_replay_file_count = 0;
    direct_exact_replay_file_count = 0;
    direct_generic_replay_file_count = 0;
    direct_skipped_replay_file_count = 0;
  }

let add_direct_comparison_replay_file_result counts = function
  | Direct_comparison_replay_exact ->
      {
        counts with
        direct_replay_file_count = counts.direct_replay_file_count + 1;
        direct_exact_replay_file_count =
          counts.direct_exact_replay_file_count + 1;
      }
  | Direct_comparison_replay_generic ->
      {
        counts with
        direct_replay_file_count = counts.direct_replay_file_count + 1;
        direct_generic_replay_file_count =
          counts.direct_generic_replay_file_count + 1;
      }
  | Direct_comparison_replay_unsupported ->
      {
        counts with
        direct_skipped_replay_file_count =
          counts.direct_skipped_replay_file_count + 1;
      }

let assert_direct_comparison_artifact_self_consistency ?expected_compact_name
    label comparison =
  assert_string [ "format" ] "cabol-direct-zkir-comparison" comparison;
  assert_string [ "target" ] target_name comparison;
  let rows = require_json_list label [ "machineDiagnostics" ] comparison in
  assert_int [ "machineDiagnosticCount" ] (List.length rows) comparison;
  assert_int [ "comparisonSummary"; "machineDiagnosticCount" ]
    (List.length rows) comparison;
  let circuits = require_json_list label [ "circuits" ] comparison in
  assert_list_length [ "circuits" ] 1 comparison;
  let compact_name =
    match circuits with
  | [ circuit ] ->
      let compact_name = require_json_string label [ "compactName" ] circuit in
      Option.iter
        (fun expected ->
          if not (String.equal compact_name expected) then
            failwith
              (Printf.sprintf "%s expected compactName %S, got %S" label
                 expected compact_name))
        expected_compact_name;
      assert_string [ "comparisonKind" ] "proof-zkir-byte-reference" circuit;
      assert_string [ "managedReferenceKind" ] "proof-zkir" circuit;
      assert_bool [ "requiredForProof" ] true circuit;
      assert_bool [ "managedReferenceReleaseEligible" ] false circuit;
      assert_bool [ "releaseComparisonEligible" ] false circuit;
      let circuit_rows =
        require_json_list label [ "machineDiagnostics" ] circuit
      in
      assert_int [ "machineDiagnosticCount" ] (List.length circuit_rows)
        circuit;
      compact_name
  | _ -> failwith (label ^ " expected one direct comparison circuit")
  in
  rows
  |> List.iter (fun row ->
         assert_string [ "target" ] target_name row;
         assert_string [ "backendMode" ] backend_mode_name row;
         assert_string [ "phase" ] "comparison" row;
         assert_string [ "layer" ] "direct-zkir-comparison" row;
         assert_string [ "locationKind" ] "direct-zkir-comparison-circuit"
           row;
         assert_string [ "redactionStatus" ] "public-artifact-metadata-only"
           row;
         assert_string [ "location"; "kind" ]
           "direct-zkir-comparison-circuit" row;
         assert_string [ "location"; "artifact" ]
           "contract.direct-zkir-comparison.json" row;
         assert_string [ "location"; "compactName" ] compact_name row;
         assert_bool [ "location"; "requiredForProof" ] true row)

let assert_direct_comparison_artifact_schema scenario comparison =
  let label = direct_comparison_scenario_name scenario in
  let expected_compact_name =
    direct_comparison_fixture_circuit scenario.direct_comparison_fixture
  in
  let comparison_state, comparison_result, provenance, trust_status,
      expected_code, _gate_status, _byte_gate_status, byte_available_count,
      byte_match_count, byte_mismatch_count, release_match_count,
      release_ineligible_match_count, release_blockers =
    direct_comparison_expected scenario
  in
  assert_direct_comparison_artifact_self_consistency
    ~expected_compact_name label comparison;
  assert_string [ "managedReferenceProvenance" ] provenance comparison;
  assert_string [ "managedReferenceTrustStatus" ] trust_status comparison;
  assert_bool [ "managedReferenceReleaseEligible" ] false comparison;
  let circuits = require_json_list label [ "circuits" ] comparison in
  let circuit =
    match circuits with
    | [ circuit ] -> circuit
    | rows ->
        failwith
          (Printf.sprintf "%s expected one comparison circuit row, got %d"
             label (List.length rows))
  in
  assert_string [ "comparisonState" ] comparison_state circuit;
  assert_string [ "comparisonResult" ] comparison_result circuit;
  assert_string [ "managedReferenceProvenance" ] provenance circuit;
  assert_string [ "managedReferenceTrustStatus" ] trust_status circuit;
  assert_string_list [ "releaseComparisonBlockers" ] release_blockers
    circuit;
  assert_int [ "comparisonSummary"; "byteComparisonAvailableCount" ]
    byte_available_count comparison;
  assert_int [ "comparisonSummary"; "byteComparisonMatchCount" ]
    byte_match_count comparison;
  assert_int [ "comparisonSummary"; "byteComparisonMismatchCount" ]
    byte_mismatch_count comparison;
  assert_int [ "comparisonSummary"; "releaseEligibleByteComparisonMatchCount" ]
    release_match_count comparison;
  assert_int [ "comparisonSummary"; "releaseIneligibleByteComparisonMatchCount" ]
    release_ineligible_match_count comparison;
  assert_int [ "comparisonSummary"; "compactManagedReferenceByteMatchCount" ]
    (match scenario.direct_comparison_outcome with
    | Direct_comparison_byte_match -> 1
    | _ -> 0)
    comparison;
  let rows = require_json_list label [ "machineDiagnostics" ] comparison in
  match expected_code with
  | None ->
      if rows <> [] then
        failwith
          (Printf.sprintf "%s expected no machine diagnostics, got %s" label
             (Yojson.Safe.pretty_to_string (`List rows)));
      assert_int [ "machineDiagnosticCount" ] 0 comparison
  | Some code -> (
      assert_int [ "machineDiagnosticCount" ] 1 comparison;
      match rows with
      | [ row ] ->
          assert_string [ "code" ] code row;
          assert_string [ "location"; "compactName" ] expected_compact_name row;
          assert_string [ "location"; "comparisonState" ] comparison_state row;
          assert_string [ "location"; "comparisonResult" ] comparison_result
            row
      | _ ->
          failwith
            (Printf.sprintf "%s expected one diagnostic row, got %d" label
               (List.length rows)))

let direct_comparison_scenario_matches_artifact comparison scenario =
  let expected_compact_name =
    direct_comparison_fixture_circuit scenario.direct_comparison_fixture
  in
  let comparison_state, comparison_result, provenance, trust_status,
      expected_code, _gate_status, _byte_gate_status, byte_available_count,
      byte_match_count, byte_mismatch_count, release_match_count,
      release_ineligible_match_count, _release_blockers =
    direct_comparison_expected scenario
  in
  let machine_code_matches =
    match expected_code with
    | None -> json_int_path comparison [ "machineDiagnosticCount" ] = Some 0
    | Some code -> (
        match json_list_path comparison [ "machineDiagnostics" ] with
        | Some [ row ] -> json_string_path row [ "code" ] = Some code
        | _ -> false)
  in
  json_string_path comparison [ "format" ]
  = Some "cabol-direct-zkir-comparison"
  && json_string_path comparison [ "target" ] = Some target_name
  && json_string_path comparison [ "managedReferenceProvenance" ]
     = Some provenance
  && json_string_path comparison [ "managedReferenceTrustStatus" ]
     = Some trust_status
  && json_bool_path comparison [ "managedReferenceReleaseEligible" ]
     = Some false
  && json_int_path comparison
       [ "comparisonSummary"; "byteComparisonAvailableCount" ]
     = Some byte_available_count
  && json_int_path comparison [ "comparisonSummary"; "byteComparisonMatchCount" ]
     = Some byte_match_count
  && json_int_path comparison
       [ "comparisonSummary"; "byteComparisonMismatchCount" ]
     = Some byte_mismatch_count
  && json_int_path comparison
       [ "comparisonSummary"; "releaseEligibleByteComparisonMatchCount" ]
     = Some release_match_count
  && json_int_path comparison
       [ "comparisonSummary"; "releaseIneligibleByteComparisonMatchCount" ]
     = Some release_ineligible_match_count
  && machine_code_matches
  &&
  match json_list_path comparison [ "circuits" ] with
  | Some [ circuit ] ->
      json_string_path circuit [ "compactName" ] = Some expected_compact_name
      && json_string_path circuit [ "comparisonState" ] = Some comparison_state
      && json_string_path circuit [ "comparisonResult" ]
         = Some comparison_result
  | _ -> false

let direct_comparison_artifact_scenario_candidates comparison =
  all_direct_comparison_scenarios
  |> List.filter (direct_comparison_scenario_matches_artifact comparison)

let assert_raw_direct_comparison_replay_file label comparison =
  assert_direct_comparison_artifact_self_consistency label comparison;
  match direct_comparison_artifact_scenario_candidates comparison with
  | [ scenario ] ->
      assert_direct_comparison_artifact_schema scenario comparison;
      Direct_comparison_replay_exact
  | [] -> Direct_comparison_replay_generic
  | _ambiguous -> Direct_comparison_replay_generic

let assert_wrapped_direct_comparison_replay_file label json =
  assert_string [ "format" ] "cabol-generated-direct-comparison-replay-file"
    json;
  assert_int [ "version" ] 1 json;
  assert_string [ "sourceProperty" ]
    property_midnight_direct_comparison_machine_schema json;
  assert_string [ "target" ] target_name json;
  assert_string [ "backendMode" ] backend_mode_name json;
  let scenario_name = require_json_string label [ "scenario" ] json in
  let scenario =
    match direct_comparison_scenario_of_name scenario_name with
    | Some scenario -> scenario
    | None ->
        failwith
          (Printf.sprintf "%s unknown direct-comparison scenario %S" label
             scenario_name)
  in
  let comparison = require_json_value label [ "comparison" ] json in
  let manifest = require_json_value label [ "manifest" ] json in
  assert_direct_comparison_artifact_schema scenario comparison;
  assert_direct_comparison_machine_schema scenario comparison manifest;
  Direct_comparison_replay_exact

let assert_direct_comparison_replay_file_json label json =
  match json_string_path json [ "format" ] with
  | Some "cabol-generated-direct-comparison-replay-file" ->
      assert_wrapped_direct_comparison_replay_file label json
  | Some "cabol-direct-zkir-comparison" ->
      assert_raw_direct_comparison_replay_file label json
  | _ -> Direct_comparison_replay_unsupported

let direct_comparison_replay_input_files cfg =
  let replay_input =
    match cfg.replay_input_path with
    | Some path -> path
    | None ->
        failwith
          ("--replay-input PATH is required for "
         ^ property_midnight_direct_comparison_replay_file)
  in
  if not (Sys.file_exists replay_input) then
    failwith ("direct-comparison replay input not found: " ^ replay_input)
  else if Sys.is_directory replay_input then
    let files =
      Sys.readdir replay_input
      |> Array.to_list
      |> List.filter (String.ends_with ~suffix:".json")
      |> List.sort String.compare
      |> List.map (Filename.concat replay_input)
    in
    if files = [] then
      failwith
        ("direct-comparison replay input directory has no JSON files: "
       ^ replay_input)
    else files
  else [ replay_input ]

let assert_production_direct_comparison_replay_summary cfg counts =
  match cfg.replay_input_path with
  | None -> ()
  | Some replay_input ->
      let result = Cabol_midnight.Replay_file.replay_path replay_input in
      if Cabol_midnight.Replay_file.has_errors result then
        failwith
          (Printf.sprintf
             "production direct-comparison replay validator failed: %s"
             (Cabol_midnight.Replay_file.human_summary result));
      if result.supported_count <> counts.direct_replay_file_count then
        failwith
          (Printf.sprintf
             "production direct-comparison replay supported %d files, expected %d"
             result.supported_count counts.direct_replay_file_count);
      if
        result.valid_count <> counts.direct_replay_file_count
        || result.invalid_count <> 0
      then
        failwith
          (Printf.sprintf
             "production direct-comparison replay validity mismatch: valid=%d invalid=%d expected valid=%d"
             result.valid_count result.invalid_count counts.direct_replay_file_count);
      if result.skipped_count <> counts.direct_skipped_replay_file_count then
        failwith
          (Printf.sprintf
             "production direct-comparison replay skipped %d files, expected %d"
             result.skipped_count counts.direct_skipped_replay_file_count);
      let exact_count =
        result.files
        |> List.fold_left
             (fun count file ->
               if file.Cabol_midnight.Replay_file.exact_replay then count + 1
               else count)
             0
      in
      if exact_count <> counts.direct_exact_replay_file_count then
        failwith
          (Printf.sprintf
             "production direct-comparison replay exact-checked %d files, expected %d"
             exact_count counts.direct_exact_replay_file_count);
      assert_production_replay_summary_fields
        "production direct-comparison replay" result
        ~supported:counts.direct_replay_file_count
        ~valid:counts.direct_replay_file_count ~invalid:0
        ~skipped:counts.direct_skipped_replay_file_count
        ~exact:counts.direct_exact_replay_file_count
        ~generic:counts.direct_generic_replay_file_count;
      let wrapper_count, exact_wrapper_count =
        result.files
        |> List.fold_left
             (fun (wrappers, exact_wrappers) file ->
               match file.Cabol_midnight.Replay_file.artifact_kind with
               | Cabol_midnight.Replay_file.Direct_comparison_wrapper ->
                   ( wrappers + 1,
                     if file.Cabol_midnight.Replay_file.exact_replay then
                       exact_wrappers + 1
                     else exact_wrappers )
               | _ -> (wrappers, exact_wrappers))
             (0, 0)
      in
      if wrapper_count > 0 && exact_wrapper_count <> wrapper_count then
        failwith
          (Printf.sprintf
             "production direct-comparison replay exact-checked %d wrapper files, expected %d"
             exact_wrapper_count wrapper_count)
      else
        let raw_count, exact_raw_count =
          result.files
          |> List.fold_left
               (fun (raw, exact_raw) file ->
                 match file.Cabol_midnight.Replay_file.artifact_kind with
                 | Cabol_midnight.Replay_file.Direct_comparison_raw ->
                     ( raw + 1,
                       if file.Cabol_midnight.Replay_file.exact_replay then
                         exact_raw + 1
                       else exact_raw )
                 | _ -> (raw, exact_raw))
               (0, 0)
        in
        if raw_count > 0 && exact_raw_count <> raw_count then
          failwith
            (Printf.sprintf
               "production direct-comparison replay exact-checked %d raw files, expected %d"
               exact_raw_count raw_count)

let rec first_wrapped_direct_comparison_replay_file = function
  | [] -> None
  | path :: rest -> (
      try
        let json = Yojson.Safe.from_file path in
        match json_string_path json [ "format" ] with
        | Some "cabol-generated-direct-comparison-replay-file" ->
            Some (path, json)
        | _ -> first_wrapped_direct_comparison_replay_file rest
      with _exn -> first_wrapped_direct_comparison_replay_file rest)

let tamper_direct_comparison_manifest_projection label json =
  let manifest = require_json_value label [ "manifest" ] json in
  let comparison_status =
    require_json_value label
      [ "manifest"; "directZkirComparisonStatus" ]
      json
  in
  let tampered_status =
    replace_json_field "machineDiagnosticCount" (`Int 999)
      comparison_status
  in
  let tampered_manifest =
    replace_json_field "directZkirComparisonStatus" tampered_status
      manifest
  in
  replace_json_field "manifest" tampered_manifest json

let tamper_direct_comparison_gate_projection label json =
  let manifest = require_json_value label [ "manifest" ] json in
  let comparison_gate =
    require_json_value label
      [ "manifest"; "officialDirectComparisonGate" ]
      json
  in
  let tampered_gate =
    replace_json_field "status"
      (`String "tampered-direct-comparison-gate-status")
      comparison_gate
  in
  let tampered_manifest =
    replace_json_field "officialDirectComparisonGate" tampered_gate
      manifest
  in
  replace_json_field "manifest" tampered_manifest json

let tamper_direct_comparison_scenario label json =
  let scenario = require_json_string label [ "scenario" ] json in
  let replacement =
    if String.equal scenario "managed-proof-byte-match" then
      "managed-proof-byte-mismatch"
    else "managed-proof-byte-match"
  in
  replace_json_field "scenario" (`String replacement) json

let assert_production_direct_comparison_tampered_file label path json
    expected_error =
  let dir = make_temp_dir "cabol_direct_comparison_replay_tamper" in
  let tampered_path =
    Filename.concat dir ("tampered-" ^ sanitize_filename (Filename.basename path))
  in
  write_text_file tampered_path (Yojson.Safe.pretty_to_string json ^ "\n");
  let result = Cabol_midnight.Replay_file.replay_path tampered_path in
  if result.invalid_count <> 1 || not (Cabol_midnight.Replay_file.has_errors result)
  then
    failwith
      (Printf.sprintf
         "%s tampered direct-comparison replay unexpectedly passed: %s" label
         (Cabol_midnight.Replay_file.human_summary result));
  let errors =
    result.files
    |> List.concat_map (fun file -> file.Cabol_midnight.Replay_file.errors)
    |> String.concat "\n"
  in
  assert_contains_text label expected_error errors

let assert_production_direct_comparison_replay_tamper files =
  match first_wrapped_direct_comparison_replay_file files with
  | None -> ()
  | Some (path, json) ->
      let label = "production direct-comparison replay tamper" in
      assert_production_direct_comparison_tampered_file
        (label ^ " manifest status") path
        (tamper_direct_comparison_manifest_projection label json)
        "manifest.directZkirComparisonStatus.machineDiagnosticCount";
      assert_production_direct_comparison_tampered_file
        (label ^ " comparison gate") path
        (tamper_direct_comparison_gate_projection label json)
        "manifest.officialDirectComparisonGate";
      assert_production_direct_comparison_tampered_file
        (label ^ " scenario") path
        (tamper_direct_comparison_scenario label json)
        "wrapper.scenario"

let assert_direct_comparison_replay_files cfg =
  let files = direct_comparison_replay_input_files cfg in
  let counts =
    files
    |> List.fold_left
         (fun counts path ->
           let json =
             try Yojson.Safe.from_file path
             with exn ->
               failwith
                 (Printf.sprintf
                    "direct-comparison replay file %s failed to parse: %s"
                    path (Printexc.to_string exn))
           in
           let result =
             assert_direct_comparison_replay_file_json
               ("direct-comparison replay file " ^ path)
               json
           in
           add_direct_comparison_replay_file_result counts result)
         empty_direct_comparison_replay_file_counts
  in
  if counts.direct_replay_file_count = 0 then
    failwith
      (Printf.sprintf
         "direct-comparison replay input contained no supported replay files: %s"
         (Option.value cfg.replay_input_path ~default:"<missing>"));
  assert_production_direct_comparison_replay_summary cfg counts;
  assert_production_direct_comparison_replay_tamper files;
  counts

let write_direct_comparison_replay_file cfg ~iteration ~scenario
    ~comparison_json ~manifest_json =
  match cfg.replay_output_dir with
  | None -> None
  | Some output_dir ->
      ensure_dir output_dir;
      let filename =
        Printf.sprintf "%03d-%s-direct-comparison-replay.json" iteration
          (sanitize_filename (direct_comparison_scenario_name scenario))
      in
      let path = Filename.concat output_dir filename in
      let raw_filename =
        Printf.sprintf "%03d-%s-contract.direct-zkir-comparison.json"
          iteration
          (sanitize_filename (direct_comparison_scenario_name scenario))
      in
      let raw_path = Filename.concat output_dir raw_filename in
      let json =
        `Assoc
          [
            ("format", `String "cabol-generated-direct-comparison-replay-file");
            ("version", `Int 1);
            ( "sourceProperty",
              `String property_midnight_direct_comparison_machine_schema );
            ("seed", `Int cfg.seed);
            ("iteration", `Int iteration);
            ("shrinkLimit", `Int cfg.shrink_limit);
            ("target", `String target_name);
            ("backendMode", `String backend_mode_name);
            ("scenario", `String (direct_comparison_scenario_name scenario));
            ("comparisonName", `String "contract.direct-zkir-comparison.json");
            ("comparison", comparison_json);
            ("manifestName", `String "contract.midnight-artifacts.json");
            ("manifest", manifest_json);
          ]
      in
      write_text_file raw_path (Yojson.Safe.pretty_to_string comparison_json ^ "\n");
      write_text_file path (Yojson.Safe.pretty_to_string json ^ "\n");
      Some path

let write_failure_replay cfg ~property ~iteration ~scenario ~phase ~code
    ~artifact_path ~message =
  match cfg.replay_output_dir with
  | None -> None
  | Some dir ->
      ensure_dir dir;
      let path =
        Filename.concat dir
          (Printf.sprintf "%s-seed-%d-iteration-%d.json" property cfg.seed
             iteration)
      in
      let json =
        `Assoc
          [
            ("format", `String "cabol-generated-property-failure-replay");
            ("version", `Int 1);
            ("property", `String property);
            ("seed", `Int cfg.seed);
            ("iteration", `Int iteration);
            ("shrinkLimit", `Int cfg.shrink_limit);
            ("scenario", `String (scenario_name scenario));
            ("target", `String target_name);
            ("backendMode", `String backend_mode_name);
            ("phase", `String phase);
            ("code", `String code);
            ("artifactPath", `String artifact_path);
            ("message", `String message);
          ]
      in
      write_text_file path (Yojson.Safe.pretty_to_string json ^ "\n");
      Some path

let report_failure cfg ~property ~iteration ~scenario ~artifact_path ~message =
  let _status, phase, code, _outcome, _proof_outputs_expected =
    scenario_expectation scenario
  in
  let replay_path =
    write_failure_replay cfg ~property ~iteration ~scenario ~phase ~code
      ~artifact_path ~message
  in
  Printf.eprintf
    "GENERATED-PROPERTY-FAILED property=%s seed=%d iteration=%d " property
    cfg.seed iteration;
  Printf.eprintf "target=%s backend=%s phase=%s code=%s replay=%s\n"
    target_name backend_mode_name phase code
    (Option.value replay_path ~default:"<none>");
  Printf.eprintf "%s\n" message

let report_model_failure cfg ~property ~code ~message =
  let replay_path =
    match cfg.replay_output_dir with
    | None -> None
    | Some dir ->
        ensure_dir dir;
        let path =
          Filename.concat dir
            (Printf.sprintf "%s-seed-%d.json" property cfg.seed)
        in
        let json =
          `Assoc
            [
              ("format", `String "cabol-generated-property-failure-replay");
              ("version", `Int 1);
              ("property", `String property);
              ("seed", `Int cfg.seed);
              ("shrinkLimit", `Int cfg.shrink_limit);
              ("target", `String "<model-skeleton-mixed-targets>");
              ("backendMode", `String "<model-skeleton-mixed-backends>");
              ("phase", `String "source-only");
              ("code", `String code);
              ("message", `String message);
            ]
        in
        write_text_file path (Yojson.Safe.pretty_to_string json ^ "\n");
        Some path
  in
  Printf.eprintf
    "GENERATED-PROPERTY-FAILED property=%s seed=%d iteration=0 "
    property cfg.seed;
  Printf.eprintf
    "target=%s backend=%s phase=source-only code=%s replay=%s\n"
    "<model-skeleton-mixed-targets>" "<model-skeleton-mixed-backends>" code
    (Option.value replay_path ~default:"<none>");
  Printf.eprintf "%s\n" message

let run_midnight_replay_schema_property cfg =
  let target_matches =
    match cfg.target_filter with
    | None -> true
    | Some value -> String.equal value target_name
  in
  let backend_matches =
    match cfg.backend_mode_filter with
    | None -> true
    | Some value -> String.equal value backend_mode_name
  in
  if (not target_matches) || not backend_matches then
    Printf.printf
      "generated-property-skip property=%s seed=%d target=%s backend=%s reason=filter-mismatch\n%!"
      property_midnight_replay_schema cfg.seed target_name backend_mode_name
  else (
    (try assert_generated_map_proof_output_rows ()
     with exn ->
       report_model_failure cfg ~property:property_midnight_replay_schema
         ~code:"midnight-generated-map-proof-output-invalid"
         ~message:(Printexc.to_string exn);
       exit 1);
    (try assert_generated_map_boundary_replay_cases ()
     with exn ->
       report_model_failure cfg ~property:property_midnight_replay_schema
         ~code:"midnight-generated-map-boundary-replay-invalid"
         ~message:(Printexc.to_string exn);
       exit 1);
    (try assert_structured_blocked_map_lookup_replay_guard ()
     with exn ->
       report_model_failure cfg ~property:property_midnight_replay_schema
         ~code:"midnight-structured-blocked-map-lookup-replay-invalid"
         ~message:(Printexc.to_string exn);
       exit 1);
    for iteration = 0 to cfg.count - 1 do
      let scenario = scenario_for_iteration cfg.seed iteration in
      let artifact_path = ref "<not-written>" in
      try
        let _dir, path, json, manifest_json, proof_index_json =
          compile_midnight_replay_scenario scenario iteration
        in
        artifact_path := path;
        assert_replay_artifact scenario json;
        assert_runner_machine_projection scenario json manifest_json
          proof_index_json;
        assert_bulletin_bundle_manifest_and_proof_index scenario manifest_json
          proof_index_json;
        let replay_file_path =
          write_proof_runner_replay_file cfg ~iteration ~scenario
            ~artifact_json:json ~manifest_json ~proof_index_json
        in
        Printf.printf
          "generated-property-ok property=%s seed=%d iteration=%d "
          property_midnight_replay_schema cfg.seed iteration;
        Printf.printf "scenario=%s target=%s backend=%s shrinkLimit=%d"
          (scenario_name scenario) target_name backend_mode_name cfg.shrink_limit;
        Option.iter
          (fun path -> Printf.printf " replayOutput=%s" path)
          replay_file_path;
        Printf.printf "\n%!"
      with exn ->
        let message = Printexc.to_string exn in
        report_failure cfg ~property:property_midnight_replay_schema ~iteration
          ~scenario ~artifact_path:!artifact_path ~message;
        exit 1
    done)

let assert_midnight_replay_determinism cfg =
  let left_dir = make_temp_dir "cabol_midnight_replay_determinism_left" in
  let right_dir = make_temp_dir "cabol_midnight_replay_determinism_right" in
  let left_cfg = { cfg with replay_output_dir = Some left_dir } in
  let right_cfg = { cfg with replay_output_dir = Some right_dir } in
  run_midnight_replay_schema_property left_cfg;
  run_midnight_replay_schema_property right_cfg;
  let normalize = normalize_generated_positive_replay_content in
  let left_snapshot = replay_directory_snapshot ~normalize left_dir in
  let right_snapshot = replay_directory_snapshot ~normalize right_dir in
  if left_snapshot = [] then
    failwith "Midnight proof-runner replay determinism produced no replay files";
  assert_replay_directory_snapshots_equal
    ~label:"Midnight proof-runner replay" left_snapshot right_snapshot;
  (left_dir, right_dir, List.length left_snapshot)

let run_midnight_replay_determinism_property cfg =
  let target_matches =
    match cfg.target_filter with
    | None -> true
    | Some value -> String.equal value target_name
  in
  let backend_matches =
    match cfg.backend_mode_filter with
    | None -> true
    | Some value -> String.equal value backend_mode_name
  in
  if (not target_matches) || not backend_matches then
    Printf.printf
      "generated-property-skip property=%s seed=%d target=%s backend=%s reason=filter-mismatch\n%!"
      property_midnight_replay_determinism cfg.seed target_name
      backend_mode_name
  else
    try
      let left_output, right_output, replay_count =
        assert_midnight_replay_determinism cfg
      in
      Printf.printf "generated-property-ok property=%s seed=%d iteration=0 "
        property_midnight_replay_determinism cfg.seed;
      Printf.printf "scenario=positive-proof-runner-replay-determinism ";
      Printf.printf "target=%s backend=%s shrinkLimit=%d count=%d "
        target_name backend_mode_name cfg.shrink_limit cfg.count;
      Printf.printf
        "replayCount=%d leftReplayOutput=%s rightReplayOutput=%s\n%!"
        replay_count left_output right_output
    with exn ->
      report_model_failure cfg ~property:property_midnight_replay_determinism
        ~code:"midnight-proof-runner-replay-nondeterministic"
        ~message:(Printexc.to_string exn);
      exit 1

let run_midnight_replay_file_property cfg =
  let target_matches =
    match cfg.target_filter with
    | None -> true
    | Some value -> String.equal value target_name
  in
  let backend_matches =
    match cfg.backend_mode_filter with
    | None -> true
    | Some value -> String.equal value backend_mode_name
  in
  if (not target_matches) || not backend_matches then
    Printf.printf
      "generated-property-skip property=%s seed=%d target=%s backend=%s reason=filter-mismatch\n%!"
      property_midnight_replay_file cfg.seed target_name backend_mode_name
  else
    try
      let counts = assert_proof_runner_replay_files cfg in
      let replay_input =
        Option.value cfg.replay_input_path ~default:"<missing>"
      in
      Printf.printf "generated-property-ok property=%s seed=%d iteration=0 "
        property_midnight_replay_file cfg.seed;
      Printf.printf "scenario=proof-runner-replay-file ";
      Printf.printf "target=%s backend=%s shrinkLimit=%d "
        target_name backend_mode_name cfg.shrink_limit;
      Printf.printf
        "replayCount=%d exactReplayCount=%d genericReplayCount=%d skippedJsonCount=%d replayInput=%s\n%!"
        counts.replay_file_count counts.exact_replay_file_count
        counts.generic_replay_file_count counts.skipped_replay_file_count
        replay_input
    with exn ->
      report_model_failure cfg ~property:property_midnight_replay_file
        ~code:"midnight-proof-runner-replay-file-invalid"
        ~message:(Printexc.to_string exn);
      exit 1

let run_midnight_direct_comparison_machine_schema_property cfg =
  let target_matches =
    match cfg.target_filter with
    | None -> true
    | Some value -> String.equal value target_name
  in
  let backend_matches =
    match cfg.backend_mode_filter with
    | None -> true
    | Some value -> String.equal value backend_mode_name
  in
  if (not target_matches) || not backend_matches then
    Printf.printf
      "generated-property-skip property=%s seed=%d target=%s backend=%s reason=filter-mismatch\n%!"
      property_midnight_direct_comparison_machine_schema cfg.seed target_name
      backend_mode_name
  else
    for iteration = 0 to cfg.count - 1 do
      let scenario =
        direct_comparison_scenario_for_iteration cfg.seed iteration
      in
      try
        let _dir, comparison, manifest =
          compile_direct_comparison_scenario scenario iteration
        in
        assert_direct_comparison_machine_schema scenario comparison manifest;
        let replay_file_path =
          write_direct_comparison_replay_file cfg ~iteration ~scenario
            ~comparison_json:comparison ~manifest_json:manifest
        in
        Printf.printf
          "generated-property-ok property=%s seed=%d iteration=%d "
          property_midnight_direct_comparison_machine_schema cfg.seed iteration;
        Printf.printf "scenario=%s target=%s backend=%s shrinkLimit=%d"
          (direct_comparison_scenario_name scenario)
          target_name backend_mode_name cfg.shrink_limit;
        Option.iter
          (fun path -> Printf.printf " replayOutput=%s" path)
          replay_file_path;
        Printf.printf "\n%!"
      with exn ->
        report_model_failure cfg
          ~property:property_midnight_direct_comparison_machine_schema
          ~code:"midnight-direct-comparison-machine-schema-invalid"
          ~message:(Printexc.to_string exn);
        exit 1
    done

let run_midnight_direct_comparison_replay_file_property cfg =
  let target_matches =
    match cfg.target_filter with
    | None -> true
    | Some value -> String.equal value target_name
  in
  let backend_matches =
    match cfg.backend_mode_filter with
    | None -> true
    | Some value -> String.equal value backend_mode_name
  in
  if (not target_matches) || not backend_matches then
    Printf.printf
      "generated-property-skip property=%s seed=%d target=%s backend=%s reason=filter-mismatch\n%!"
      property_midnight_direct_comparison_replay_file cfg.seed target_name
      backend_mode_name
  else
    try
      let counts = assert_direct_comparison_replay_files cfg in
      let replay_input =
        Option.value cfg.replay_input_path ~default:"<missing>"
      in
      Printf.printf "generated-property-ok property=%s seed=%d iteration=0 "
        property_midnight_direct_comparison_replay_file cfg.seed;
      Printf.printf "scenario=direct-comparison-replay-file ";
      Printf.printf "target=%s backend=%s shrinkLimit=%d "
        target_name backend_mode_name cfg.shrink_limit;
      Printf.printf
        "replayCount=%d exactReplayCount=%d genericReplayCount=%d skippedJsonCount=%d replayInput=%s\n%!"
        counts.direct_replay_file_count
        counts.direct_exact_replay_file_count
        counts.direct_generic_replay_file_count
        counts.direct_skipped_replay_file_count replay_input
    with exn ->
      report_model_failure cfg
        ~property:property_midnight_direct_comparison_replay_file
        ~code:"midnight-direct-comparison-replay-file-invalid"
        ~message:(Printexc.to_string exn);
      exit 1

let run_generated_model_skeleton_property cfg =
  try
    assert_generated_model_skeleton ();
    Printf.printf
      "generated-property-ok property=%s seed=%d iteration=0 "
      property_generated_model_skeleton cfg.seed;
    Printf.printf
      "scenario=typed-model-skeleton target=mixed backend=mixed shrinkLimit=%d\n%!"
      cfg.shrink_limit
  with exn ->
    report_model_failure cfg ~property:property_generated_model_skeleton
      ~code:"generated-model-skeleton-invalid"
      ~message:(Printexc.to_string exn);
    exit 1

let run_generated_model_invariants_property cfg =
  try
    assert_generated_model_invariants ();
    Printf.printf
      "generated-property-ok property=%s seed=%d iteration=0 "
      property_generated_model_invariants cfg.seed;
    Printf.printf
      "scenario=typed-model-invariants target=mixed backend=mixed shrinkLimit=%d\n%!"
      cfg.shrink_limit
  with exn ->
    report_model_failure cfg ~property:property_generated_model_invariants
      ~code:"generated-model-invariant-invalid"
      ~message:(Printexc.to_string exn);
    exit 1

let run_generated_model_positive_renderers_property cfg =
  try
    assert_generated_model_positive_renderers ();
    Printf.printf
      "generated-property-ok property=%s seed=%d iteration=0 "
      property_generated_model_positive_renderers cfg.seed;
    Printf.printf
      "scenario=typed-model-positive-renderers target=mixed backend=mixed shrinkLimit=%d\n%!"
      cfg.shrink_limit
  with exn ->
    report_model_failure cfg
      ~property:property_generated_model_positive_renderers
      ~code:"generated-model-positive-renderer-invalid"
      ~message:(Printexc.to_string exn);
    exit 1

let run_generated_model_invalid_renderers_property cfg =
  try
    assert_generated_model_invalid_renderers ();
    Printf.printf
      "generated-property-ok property=%s seed=%d iteration=0 "
      property_generated_model_invalid_renderers cfg.seed;
    Printf.printf "scenario=typed-model-invalid-renderers ";
    Printf.printf "target=mixed backend=mixed shrinkLimit=%d\n%!"
      cfg.shrink_limit
  with exn ->
    report_model_failure cfg
      ~property:property_generated_model_invalid_renderers
      ~code:"generated-model-invalid-renderer-invalid"
      ~message:(Printexc.to_string exn);
    exit 1

let run_generated_model_invalid_families_property cfg =
  try
    assert_generated_model_invalid_families cfg;
    Printf.printf "generated-property-ok property=%s seed=%d iteration=0 "
      property_generated_model_invalid_families cfg.seed;
    Printf.printf "scenario=typed-model-invalid-families ";
    Printf.printf "target=mixed backend=mixed shrinkLimit=%d count=%d\n%!"
      cfg.shrink_limit cfg.count
  with exn ->
    report_model_failure cfg
      ~property:property_generated_model_invalid_families
      ~code:"generated-model-invalid-family-invalid"
      ~message:(Printexc.to_string exn);
    exit 1

let run_generated_model_invalid_shrinkers_property cfg =
  try
    assert_generated_model_invalid_shrinkers cfg;
    Printf.printf "generated-property-ok property=%s seed=%d iteration=0 "
      property_generated_model_invalid_shrinkers cfg.seed;
    Printf.printf "scenario=typed-model-invalid-shrinkers ";
    Printf.printf "target=mixed backend=mixed shrinkLimit=%d count=%d\n%!"
      cfg.shrink_limit cfg.count
  with exn ->
    report_model_failure cfg
      ~property:property_generated_model_invalid_shrinkers
      ~code:"generated-model-invalid-shrinker-invalid"
      ~message:(Printexc.to_string exn);
    exit 1

let run_generated_model_invalid_replays_property cfg =
  try
    let replay_output = assert_generated_model_invalid_replays cfg in
    Printf.printf "generated-property-ok property=%s seed=%d iteration=0 "
      property_generated_model_invalid_replays cfg.seed;
    Printf.printf "scenario=typed-model-invalid-replays ";
    Printf.printf "target=mixed backend=mixed shrinkLimit=%d count=%d "
      cfg.shrink_limit cfg.count;
    Printf.printf "replayOutput=%s\n%!" replay_output
  with exn ->
    report_model_failure cfg
      ~property:property_generated_model_invalid_replays
      ~code:"generated-model-invalid-replay-invalid"
      ~message:(Printexc.to_string exn);
    exit 1

let run_generated_model_invalid_replay_file_property cfg =
  try
    let replay_count = assert_generated_model_invalid_replay_file cfg in
    let replay_input =
      Option.value cfg.replay_input_path ~default:"<missing>"
    in
    Printf.printf "generated-property-ok property=%s seed=%d iteration=0 "
      property_generated_model_invalid_replay_file cfg.seed;
    Printf.printf "scenario=typed-model-invalid-replay-file ";
    Printf.printf "target=mixed backend=mixed shrinkLimit=%d "
      cfg.shrink_limit;
    Printf.printf "replayCount=%d replayInput=%s\n%!" replay_count replay_input
  with exn ->
    report_model_failure cfg
      ~property:property_generated_model_invalid_replay_file
      ~code:"generated-model-invalid-replay-file-invalid"
      ~message:(Printexc.to_string exn);
    exit 1

let run_generated_model_invalid_replay_determinism_property cfg =
  try
    let left_output, right_output, replay_count =
      assert_generated_model_invalid_replay_determinism cfg
    in
    Printf.printf "generated-property-ok property=%s seed=%d iteration=0 "
      property_generated_model_invalid_replay_determinism cfg.seed;
    Printf.printf "scenario=typed-model-invalid-replay-determinism ";
    Printf.printf "target=mixed backend=mixed shrinkLimit=%d count=%d "
      cfg.shrink_limit cfg.count;
    Printf.printf "replayCount=%d leftReplayOutput=%s rightReplayOutput=%s\n%!"
      replay_count left_output right_output
  with exn ->
    report_model_failure cfg
      ~property:property_generated_model_invalid_replay_determinism
      ~code:"generated-model-invalid-replay-nondeterministic"
      ~message:(Printexc.to_string exn);
    exit 1

let selected_properties cfg =
  match cfg.property_filter with
  | None | Some "all" ->
      [
        property_generated_model_skeleton;
        property_generated_model_invariants;
        property_generated_model_positive_renderers;
        property_generated_model_invalid_renderers;
        property_generated_model_invalid_families;
        property_generated_model_invalid_shrinkers;
        property_generated_model_invalid_replays;
        property_generated_model_invalid_replay_determinism;
        property_midnight_direct_comparison_machine_schema;
        property_midnight_replay_schema;
      ]
  | Some name when String.equal name property_midnight_replay_schema ->
      [ property_midnight_replay_schema ]
  | Some name when String.equal name property_midnight_replay_file ->
      [ property_midnight_replay_file ]
  | Some name when String.equal name property_midnight_replay_determinism ->
      [ property_midnight_replay_determinism ]
  | Some name
    when String.equal name property_midnight_direct_comparison_machine_schema ->
      [ property_midnight_direct_comparison_machine_schema ]
  | Some name
    when String.equal name property_midnight_direct_comparison_replay_file ->
      [ property_midnight_direct_comparison_replay_file ]
  | Some name when String.equal name property_generated_model_skeleton ->
      [ property_generated_model_skeleton ]
  | Some name when String.equal name property_generated_model_invariants ->
      [ property_generated_model_invariants ]
  | Some name
    when String.equal name property_generated_model_positive_renderers ->
      [ property_generated_model_positive_renderers ]
  | Some name
    when String.equal name property_generated_model_invalid_renderers ->
      [ property_generated_model_invalid_renderers ]
  | Some name
    when String.equal name property_generated_model_invalid_families ->
      [ property_generated_model_invalid_families ]
  | Some name
    when String.equal name property_generated_model_invalid_shrinkers ->
      [ property_generated_model_invalid_shrinkers ]
  | Some name
    when String.equal name property_generated_model_invalid_replays ->
      [ property_generated_model_invalid_replays ]
  | Some name
    when String.equal name property_generated_model_invalid_replay_file ->
      [ property_generated_model_invalid_replay_file ]
  | Some name
    when String.equal name property_generated_model_invalid_replay_determinism
    ->
      [ property_generated_model_invalid_replay_determinism ]
  | Some name ->
      failwith ("unknown generated property: " ^ name)

let () =
  let cfg = parse_args Sys.argv in
  selected_properties cfg
  |> List.iter (function
       | property when String.equal property property_midnight_replay_schema ->
           run_midnight_replay_schema_property cfg
       | property when String.equal property property_midnight_replay_file ->
           run_midnight_replay_file_property cfg
       | property
         when String.equal property property_midnight_replay_determinism ->
           run_midnight_replay_determinism_property cfg
       | property
         when String.equal property
                property_midnight_direct_comparison_machine_schema ->
           run_midnight_direct_comparison_machine_schema_property cfg
       | property
         when String.equal property
                property_midnight_direct_comparison_replay_file ->
           run_midnight_direct_comparison_replay_file_property cfg
       | property when String.equal property property_generated_model_skeleton ->
           run_generated_model_skeleton_property cfg
       | property when String.equal property property_generated_model_invariants ->
           run_generated_model_invariants_property cfg
       | property
         when String.equal property property_generated_model_positive_renderers
         ->
           run_generated_model_positive_renderers_property cfg
       | property
         when String.equal property property_generated_model_invalid_renderers
         ->
           run_generated_model_invalid_renderers_property cfg
       | property
         when String.equal property property_generated_model_invalid_families
         ->
           run_generated_model_invalid_families_property cfg
       | property
         when String.equal property property_generated_model_invalid_shrinkers
         ->
           run_generated_model_invalid_shrinkers_property cfg
       | property
         when String.equal property property_generated_model_invalid_replays
         ->
           run_generated_model_invalid_replays_property cfg
       | property
         when String.equal property property_generated_model_invalid_replay_file
         ->
           run_generated_model_invalid_replay_file_property cfg
       | property
         when String.equal property
                property_generated_model_invalid_replay_determinism ->
           run_generated_model_invalid_replay_determinism_property cfg
       | property -> failwith ("unhandled generated property: " ^ property))

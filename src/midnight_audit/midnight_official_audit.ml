(* Midnight official-direct audit driver.

   Drives Backend.compile_to_directory in official-direct-zkir mode against
   configured external tools (default: the pinned upstream `zkir` CLI). The
   CLI entry point refuses this mode outright (MIDNIGHT-BACKEND-MODE-UNAVAILABLE)
   because availability must be proven per compile; this driver exists so the
   audit can exercise the real gate chain outside the test suite.

   Fail-closed posture is unchanged: without every gate green (serializer
   validation, proof-tool lifecycle, proof-runner prove-and-verify) the
   compile reports errors and keeps officialZkir/rawZkirEmitted false.

   usage: midnight_official_audit <contract.cabol> <output-dir>
                                  <tool-binary> [version-arg]
*)

let ledger_v8_rev = "b3551952593f44e82308ca4802bfb849453ea199"

let source_uri = "https://github.com/midnightntwrk/midnight-ledger/tree/" ^ ledger_v8_rev ^ "/zkir"

let content_digest = "git:" ^ ledger_v8_rev

let source_repository_ref = "ledger-8:" ^ ledger_v8_rev

let () =
  match Array.to_list Sys.argv with
  | _ :: src :: out_dir :: tool :: rest ->
      let version_arg = match rest with v :: _ -> v | [] -> "--version" in
      let program = Cabol_parser.Parse.parse_file_exn src in
      let serializer_config =
        Cabol_midnight.Backend.make_official_serializer_tool_config
          ~command:tool ~version_arg ()
      in
      let serializer_pin =
        Cabol_midnight.Direct_zkir_emit.make_official_serializer_pin
          ~pin_kind:"official-serializer-command-contract"
          ~contract_name:"midnight-zkir-ir-json-v2"
          ~contract_version:"midnight-zkir-2.1.0-ledger-8-b355195"
          ~authority:"midnight-official" ~source_uri ~content_digest
          ~source_repository_ref ~crate_name:"midnight-zkir"
          ~crate_version:"2.1.0" ~ir_format:"serde-json-ir-source-v2-generic"
          ~instruction_set_version:"ir-source-v2.1" ~binary_tool_name:"zkir"
          ~validation_command:"zkir mock-compile <candidate>"
          ~supported_cli_subcommands:
            [ "mock-compile"; "mock-compile-many"; "compile"; "compile-many" ]
          ~accepted_input_extensions:[ ".zkir"; ".zkir.map.json"; ".json" ]
          ~generated_output_extensions:[ ".zkir"; ".zkir.map.json" ]
          ~verified_official:true ()
      in
      let proof_tool_pin =
        Cabol_midnight.Backend.make_official_proof_tool_pin
          ~pin_kind:"official-proof-tool-command-contract"
          ~contract_name:"midnight-zkir-proof-artifact-compile-v1"
          ~contract_version:"ledger-v8-8.0.3-zkir-2.1.0"
          ~authority:"midnight-official" ~source_uri ~content_digest
          ~source_repository_ref ~binary_tool_name:"zkir"
          ~version_probe_command:"zkir --version"
          ~compile_command:
            "zkir compile <official-zkir-text> <official-zkir-source-map> \
             <contract.midnight-abi.json> <binary-zkir-output> \
             <prover-key-output> <verifier-key-output>"
          ~supported_cli_subcommands:[ "compile" ]
          ~accepted_input_extensions:[ ".zkir"; ".zkir.map.json"; ".json" ]
          ~generated_output_extensions:[ ".bzkir"; ".prover"; ".verifier" ]
          ~verified_official:true ()
      in
      let proof_config =
        Cabol_midnight.Backend.make_official_proof_tool_config ~command:tool
          ~version_arg ~contract_pin:proof_tool_pin ()
      in
      let runner_config =
        match Sys.getenv_opt "CABOL_MIDNIGHT_OFFICIAL_PROOF_RUNNER" with
        | Some runner ->
            let replay_input_path =
              match Sys.getenv_opt "CABOL_MIDNIGHT_OFFICIAL_REPLAY_INPUT" with
              | Some path -> path
              | None ->
                  Filename.concat out_dir
                    "contract.midnight-replay-input.json"
            in
            Cabol_midnight.Backend.make_official_proof_runner_config
              ~command:runner ~version_arg ~replay_input_path
              ~contract_pin:
                (Cabol_midnight.Backend.make_official_proof_runner_pin
                   ~pin_kind:"official-proof-runner-command-contract"
                   ~contract_name:"midnight-zkir-proof-runner-replay-v1"
                   ~contract_version:"ledger-v8-8.0.3-zkir-2.1.0"
                   ~authority:"midnight-official" ~source_uri ~content_digest
                   ~source_repository_ref
                   ~binary_tool_name:"midnight-proof-runner"
                   ~version_probe_command:"midnight-proof-runner --version"
                   ~prove_and_verify_command:
                     "midnight-proof-runner prove-and-verify \
                      <contract.midnight-abi.json> \
                      <contract.proof-artifacts.json> <replay-input.json> \
                      <proof-output.json> <verification-output.json>"
                   ~supported_cli_subcommands:[ "prove-and-verify" ]
                   ~accepted_input_extensions:
                     [ ".json"; ".bzkir"; ".prover"; ".verifier" ]
                   ~generated_output_extensions:
                     [ ".proof.json"; ".verification.json" ]
                   ~verified_official:true ())
              ()
        | None -> Cabol_midnight.Backend.make_official_proof_runner_config ()
      in
      let result =
        Cabol_midnight.Backend.compile_to_directory
          ~backend_mode:Cabol_midnight.Backend.Official_direct_zkir
          ~official_serializer_pin:serializer_pin
          ~official_serializer_tool_config:serializer_config
          ~official_proof_tool_config:proof_config
          ~official_proof_runner_config:runner_config ~output_dir:out_dir
          program
      in
      List.iter
        (fun d ->
          let json =
            Cabol_midnight.Midnight_ir.diagnostic_to_yojson d
          in
          print_endline ("DIAGNOSTIC: " ^ Yojson.Safe.to_string json))
        result.diagnostics;
      if Cabol_midnight.Backend.has_errors result then begin
        print_endline "AUDIT RESULT: errors (fail-closed)";
        exit 1
      end
      else begin
        print_endline "AUDIT RESULT: success";
        exit 0
      end
  | _ ->
      prerr_endline
        "usage: midnight_official_audit <contract.cabol> <output-dir> \
         <tool-binary> [version-arg]";
      exit 2

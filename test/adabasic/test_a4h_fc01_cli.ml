open OUnit2

module A = Cabol_adabasic
module F = A.Basic_fc01_residual
module E = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast

let resolve_dependency path =
  let path = String.trim path in
  if Filename.is_relative path then
    Filename.concat (Filename.dirname Sys.executable_name) path
  else path

let source_path =
  match Sys.getenv_opt "ADABASIC_A4H_FC01_SOURCE" with
  | Some path -> path
  | None -> resolve_dependency A4h_fc01_test_paths.source

let cli_path =
  match Sys.getenv_opt "ADABASIC_A4H_FC01_CLI" with
  | Some path -> path
  | None -> resolve_dependency A4h_fc01_test_paths.cli

let source = In_channel.with_open_bin source_path In_channel.input_all
let beneficiary_hex = "01010101010101010101010101010101010101010101010101010101"
let beneficiary = Bytes.init 28 (fun _ -> Char.chr 1)

let read_all channel =
  let buffer = Buffer.create 256 in
  (try
     while true do
       Buffer.add_string buffer (input_line channel);
       Buffer.add_char buffer '\n'
     done
   with End_of_file -> ());
  Buffer.contents buffer

let run args =
  let command = String.concat " " (List.map Filename.quote (cli_path :: args)) ^ " 2>&1" in
  let channel = Unix.open_process_in command in
  let output = read_all channel in
  let status = Unix.close_process_in channel in
  let code = match status with Unix.WEXITED value -> value | _ -> -1 in
  code, output

let output_path () =
  let path = Filename.temp_file "adabasic-a4h-fc01-" ".uplc" in
  Sys.remove path;
  path

let outputs ?(emit_flat = false) path =
  let stem = Filename.chop_suffix path ".uplc" in
  let base = [path; stem ^ ".compact.uplc"; path ^ ".map"] in
  if emit_flat then base @ [stem ^ ".flat"; stem ^ ".double-cbor.hex"] else base

let cleanup ?(emit_flat = false) path =
  List.iter (fun file -> try Sys.remove file with Sys_error _ -> ())
    (outputs ~emit_flat path)

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

let full path =
  ["compile-contract"; source_path; "--validator"; "Vesting";
   "--beneficiary-hex"; beneficiary_hex; "--deadline"; "100"; "-o"; path]

let compiled_and_artifacts () =
  match F.compile_source ~filename:source_path ~source ~beneficiary
          ~deadline:(Z.of_int 100) with
  | Error error -> assert_failure (F.error_to_string error)
  | Ok compiled ->
      (match F.output_artifacts ~emit_flat:true compiled with
       | Error message -> assert_failure message
       | Ok artifacts -> compiled, artifacts)

let read path = In_channel.with_open_bin path In_channel.input_all

let run_cli args =
  let stdout_path = Filename.temp_file "adabasic-a4h-fc01-" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-a4h-fc01-" ".stderr" in
  let command =
    String.concat " " (List.map Filename.quote (cli_path :: args))
    ^ " >" ^ Filename.quote stdout_path ^ " 2>" ^ Filename.quote stderr_path
  in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove stdout_path with Sys_error _ -> ());
      (try Sys.remove stderr_path with Sys_error _ -> ()))
    (fun () ->
      let status = Sys.command command in
      let stdout = read stdout_path in
      let stderr = read stderr_path in
      status, stdout, stderr)

let summary_field name summary =
  let prefix = name ^ "=" in
  let fields = String.split_on_char ' ' (String.trim summary) in
  match
    List.find_opt
      (fun field ->
        String.length field >= String.length prefix
        && String.sub field 0 (String.length prefix) = prefix)
      fields
  with
  | Some field ->
      String.sub field (String.length prefix)
        (String.length field - String.length prefix)
  | None -> assert_failure ("summary missing " ^ name)

let normalized_path path =
  let path =
    if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
    else path
  in
  try Unix.realpath path with Unix.Unix_error _ -> path

let context ?(signers = [Bytes.to_string beneficiary]) ?(validity_lower = 100) () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~signatories:signers ~validity_lower
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "fc01-cli"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 1; lovelace_need = 1;
         datum_beneficiary = Bytes.to_string beneficiary })

let accepted compiled data =
  match F.evaluate_data compiled data with
  | Ok (E.Success (E.VConst U.Unit)) -> true
  | Ok _ | Error _ -> false

let test_compile_contract _ =
  let output = output_path () in
  let compiled, expected = compiled_and_artifacts () in
  Fun.protect ~finally:(fun () -> cleanup ~emit_flat:true output) (fun () ->
    let code, text = run (full output @ ["--emit-flat"]) in
    assert_equal ~msg:text 0 code;
    assert_bool "Vesting routes to live residual" (contains text "validator=Claim");
    assert_bool "summary has Residual stamp" (contains text "residual_stamp=[RESIDUAL-SC]");
    let expected_contents =
      [expected.F.pretty_uplc; expected.F.compact_uplc; expected.F.source_map]
      @ (match expected.F.flat, expected.F.double_cbor_hex with
         | Some flat, Some double -> [Bytes.to_string flat; double]
         | _ -> assert_failure "expected complete FC01 flat artifacts")
    in
    List.iter2
      (fun file contents ->
        assert_bool ("missing or empty artifact " ^ file)
          (Sys.file_exists file && String.length (read file) > 0);
        assert_equal contents (read file))
      (outputs ~emit_flat:true output) expected_contents);
    assert_bool "direct compiled object accepts canonical ScriptContext"
      (accepted compiled (context ()));
    assert_bool "direct compiled object rejects missing beneficiary signer"
      (not (accepted compiled (context ~signers:[] ())))

let test_parallel_canonical_compile_contract _ =
  let baseline = output_path () in
  let worker_count = 8 in
  let workers = List.init worker_count (fun _ -> output_path ()) in
  Fun.protect
    ~finally:(fun () ->
      List.iter (cleanup ~emit_flat:true) (baseline :: workers))
    (fun () ->
      let baseline_status, baseline_stdout, baseline_stderr =
        run_cli (full baseline)
      in
      assert_equal 0 baseline_status;
      assert_equal "" baseline_stderr;
      assert_equal baseline (summary_field "output" baseline_stdout);
      let baseline_fingerprint =
        summary_field "build_fingerprint" baseline_stdout
      in
      let baseline_policy = summary_field "policy_identity" baseline_stdout in
      assert_bool "baseline build_fingerprint is nonempty"
        (baseline_fingerprint <> "");
      assert_bool "baseline policy_identity is nonempty" (baseline_policy <> "");
      let baseline_pretty = read baseline in
      let baseline_compact =
        read (Filename.chop_suffix baseline ".uplc" ^ ".compact.uplc")
      in
      let baseline_map = read (baseline ^ ".map") in
      let decoded_map =
        match
          Cabol_backend.Source_map_v3_reader.decode
            ~empty_policy:Cabol_backend.Source_map_v3_reader.Require_nonempty
            baseline_map
        with
        | Ok value -> value
        | Error error ->
            assert_failure
              (Cabol_backend.Source_map_v3_reader.error_to_string error)
      in
      assert_bool "baseline map has named mappings"
        (decoded_map.named_mappings <> []);
      let expected_source = normalized_path source_path in
      List.iter
        (fun (mapping : Cabol_backend.Source_map_v3_reader.named_mapping) ->
          assert_equal expected_source (normalized_path mapping.source))
        decoded_map.named_mappings;
      let jobs =
        List.map
          (fun output -> Domain.spawn (fun () -> run_cli (full output)))
          workers
      in
      let results =
        List.map2
          (fun output job ->
            try `Completed (output, Domain.join job)
            with exn -> `Raised (output, exn))
          workers jobs
      in
      List.iter
        (function
          | `Raised (output, exn) ->
              assert_failure
                (Printf.sprintf "worker %s raised: %s" output
                   (Printexc.to_string exn))
          | `Completed (output, (status, stdout, stderr)) ->
              assert_equal ~msg:("worker status: " ^ output) 0 status;
              assert_equal ~msg:("worker stderr: " ^ output) "" stderr;
              assert_equal output (summary_field "output" stdout);
              assert_equal baseline_fingerprint
                (summary_field "build_fingerprint" stdout);
              assert_equal baseline_policy (summary_field "policy_identity" stdout);
              assert_equal baseline_pretty (read output);
              assert_equal baseline_compact
                (read (Filename.chop_suffix output ".uplc"
                       ^ ".compact.uplc"));
              assert_equal baseline_map (read (output ^ ".map")))
        results)

let write_source text =
  let path = Filename.temp_file "adabasic-a4h-fc01-source-" ".abas" in
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel text; flush channel);
  path

let test_negative_case label needle message_fragment make_args =
  let output = output_path () in
  Fun.protect ~finally:(fun () -> cleanup ~emit_flat:true output) (fun () ->
    let code, text = run (make_args output) in
    assert_bool (label ^ " should fail") (code <> 0);
    assert_bool (label ^ " diagnostic code") (contains text needle);
    assert_bool (label ^ " diagnostic message") (contains text message_fragment);
    List.iter
      (fun file -> assert_bool (label ^ " left output " ^ file) (not (Sys.file_exists file)))
      (outputs ~emit_flat:true output))

let test_negative_flags_and_inputs _ =
  test_negative_case "invalid beneficiary hex" "ABAS-CLI-CONTRACT-HEX"
    "must contain exactly 56 hexadecimal characters"
    (fun output ->
      ["compile-contract"; source_path; "--validator"; "Vesting";
       "--beneficiary-hex"; "not-hex"; "--deadline"; "100"; "-o"; output;
       "--emit-flat"]);
  test_negative_case "invalid decimal deadline" "ABAS-CLI-CONTRACT-INTEGER"
    "must be a non-negative integer"
    (fun output ->
      ["compile-contract"; source_path; "--validator"; "Vesting";
       "--beneficiary-hex"; beneficiary_hex; "--deadline"; "not-decimal";
       "-o"; output; "--emit-flat"]);
  test_negative_case "negative deadline" "ABAS-CLI-CONTRACT-INTEGER"
    "must be a non-negative integer"
    (fun output ->
      ["compile-contract"; source_path; "--validator"; "Vesting";
       "--beneficiary-hex"; beneficiary_hex; "--deadline"; "-1";
       "-o"; output; "--emit-flat"]);
  let other_source = write_source (Str.global_replace
      (Str.regexp_string "Fc01Vesting") "OtherContract" source) in
  Fun.protect ~finally:(fun () -> Sys.remove other_source) (fun () ->
    let output = output_path () in
    Fun.protect ~finally:(fun () -> cleanup ~emit_flat:true output) (fun () ->
      let code, text =
        run
          [ "compile-contract"; other_source; "--validator"; "Vesting";
            "--beneficiary-hex"; beneficiary_hex; "--deadline"; "100";
            "-o"; output; "--emit-flat" ]
      in
      assert_equal ~msg:("GEN-1 renamed FC01 should compile: " ^ text) 0 code;
      assert_bool "renamed FC01 wrote pretty" (Sys.file_exists output)));
  test_negative_case "missing beneficiary" "ABAS-CLI-CONTRACT-MISSING"
    "--beneficiary-hex is required"
    (fun output ->
      ["compile-contract"; source_path; "--validator"; "Vesting";
       "--deadline"; "100"; "-o"; output; "--emit-flat"]);
  test_negative_case "missing deadline" "ABAS-CLI-CONTRACT-MISSING"
    "--deadline is required"
    (fun output ->
      ["compile-contract"; source_path; "--validator"; "Vesting";
       "--beneficiary-hex"; beneficiary_hex; "-o"; output; "--emit-flat"]);
  test_negative_case "duplicate beneficiary" "ABAS-CLI-CONTRACT-DUPLICATE"
    "duplicate --beneficiary-hex"
    (fun output -> full output @ ["--emit-flat"; "--beneficiary-hex"; beneficiary_hex]);
  test_negative_case "duplicate deadline" "ABAS-CLI-CONTRACT-DUPLICATE"
    "duplicate --deadline"
    (fun output -> full output @ ["--emit-flat"; "--deadline"; "101"]);
  test_negative_case "cross-validator flag" "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
    "--minimum"
    (fun output -> full output @ ["--emit-flat"; "--minimum"; "1"]);
  test_negative_case "unknown flag" "ABAS-CLI-CONTRACT-FLAG" "unknown flag"
    (fun output -> full output @ ["--emit-flat"; "--unknown"])

let suite =
  "a4h-fc01-cli" >::: [
    "compile-contract" >:: test_compile_contract;
    "parallel-canonical-compile-contract" >:: test_parallel_canonical_compile_contract;
    "negative-flags-and-inputs" >:: test_negative_flags_and_inputs;
  ]

let () = run_test_tt_main suite

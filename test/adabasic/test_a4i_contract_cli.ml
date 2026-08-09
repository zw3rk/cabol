open OUnit2

module F1 = Cabol_adabasic.Basic_fc01_residual
module F3 = Cabol_adabasic.Basic_fc03_residual
module F5 = Cabol_adabasic.Basic_fc05_residual

let cli =
  match Sys.getenv_opt "ADABASIC_A4I_CLI" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_A4I_CLI is not set"

let source name =
  match Sys.getenv_opt ("ADABASIC_A4I_" ^ String.uppercase_ascii name) with
  | Some path -> path
  | None -> assert_failure ("missing source path for " ^ name)

let vesting_source = source "vesting"
let authorize_source = source "authorize"
let recovery_source = source "recovery"

let one = String.make 56 '1'
let two = String.make 56 '2'
let three = String.make 56 '3'
let ff = String.make 56 'f'

let read path = In_channel.with_open_bin path In_channel.input_all

let run args =
  let out = Filename.temp_file "adabasic-a4i-" ".stdout" in
  let err = Filename.temp_file "adabasic-a4i-" ".stderr" in
  let command =
    String.concat " " (List.map Filename.quote (cli :: args))
    ^ " >" ^ Filename.quote out ^ " 2>" ^ Filename.quote err
  in
  let status = Sys.command command in
  let result = status, read out, read err in
  Sys.remove out;
  Sys.remove err;
  result

let output () =
  let path = Filename.temp_file "adabasic-a4i-" ".uplc" in
  Sys.remove path;
  path

let cleanup path =
  let stem = Filename.chop_suffix path ".uplc" in
  List.iter (fun file -> try Sys.remove file with Sys_error _ -> ())
    [path; stem ^ ".compact.uplc"; path ^ ".map"; stem ^ ".flat";
     stem ^ ".double-cbor.hex"]

let field name text =
  let prefix = name ^ "=" in
  match
    List.find_opt
      (fun item ->
        String.length item >= String.length prefix
        && String.sub item 0 (String.length prefix) = prefix)
      (String.split_on_char ' ' (String.trim text))
  with
  | Some item -> String.sub item (String.length prefix) (String.length item - String.length prefix)
  | None -> assert_failure ("missing field " ^ name ^ " in " ^ text)

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

let check_args source validator policy =
  ["contract"; "check"; source; "--validator"; validator] @ policy

let eval_args source validator policy live =
  ["contract"; "eval"; source; "--validator"; validator] @ policy @ live

let test_check_all_validators _ =
  let cases =
    [ ("Vesting", vesting_source, ["--beneficiary-hex"; one; "--deadline"; "100"]);
      ("Authorize", authorize_source,
       ["--signer-a-hex"; one; "--signer-b-hex"; two; "--signer-c-hex"; three]);
      ("Claim", recovery_source,
       ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"]);
      ("Cancel", recovery_source, ["--custodian-hex"; ff]) ]
  in
  List.iter
    (fun (validator, path, policy) ->
      let status, stdout, stderr = run (check_args path validator policy) in
      assert_equal ~msg:stderr 0 status;
      assert_equal "Checked" (field "result" stdout);
      let expected_validator = if validator = "Vesting" then "Claim" else validator in
      assert_equal expected_validator (field "validator" stdout);
      assert_bool "check fingerprint is non-empty"
        (field "build_fingerprint" stdout <> "");
      assert_bool "check reports a source map" (int_of_string (field "map" stdout) > 0))
    cases

let test_eval_accept_and_reject _ =
  let cases =
    [ ("Vesting", vesting_source,
       ["--beneficiary-hex"; one; "--deadline"; "100"],
       ["--tx-signer-hex"; one; "--tx-validity-lower"; "100"],
       ["--tx-validity-lower"; "99"]);
      ("Authorize", authorize_source,
       ["--signer-a-hex"; one; "--signer-b-hex"; two; "--signer-c-hex"; three],
       ["--tx-signer-hex"; one; "--tx-signer-hex"; two],
       []);
      ("Claim", recovery_source,
       ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"],
       ["--tx-signer-hex"; one; "--tx-validity-lower"; "100";
        "--tx-output"; one ^ ":10"],
       ["--tx-signer-hex"; one; "--tx-validity-lower"; "100";
        "--tx-output"; one ^ ":9"]);
      ("Cancel", recovery_source, ["--custodian-hex"; ff],
       ["--tx-signer-hex"; ff], ["--tx-signer-hex"; one]) ]
  in
  List.iter
    (fun (validator, path, policy, accept_live, reject_live) ->
      let status, stdout, stderr =
        run (eval_args path validator policy accept_live)
      in
      assert_equal ~msg:stderr 0 status;
      assert_equal "Accept" (field "runtime" stdout);
      let fingerprint = field "build_fingerprint" stdout in
      assert_bool "eval fingerprint is non-empty" (fingerprint <> "");
      let status, stdout, stderr =
        run (eval_args path validator policy reject_live)
      in
      assert_equal ~msg:stderr 2 status;
      assert_equal "Reject" (field "runtime" stdout);
      assert_equal fingerprint (field "build_fingerprint" stdout))
    cases

let test_identity_and_no_outputs _ =
  let out = output () in
  Fun.protect ~finally:(fun () -> cleanup out) (fun () ->
    let compile_args =
      ["contract"; "compile"; recovery_source; "--validator"; "Cancel";
       "--custodian-hex"; ff; "-o"; out]
    in
    let compile_status, compile_stdout, compile_stderr = run compile_args in
    assert_equal ~msg:compile_stderr 0 compile_status;
    let check_status, check_stdout, check_stderr =
      run (check_args recovery_source "Cancel" ["--custodian-hex"; ff])
    in
    assert_equal ~msg:check_stderr 0 check_status;
    let eval_status, eval_stdout, eval_stderr =
      run (eval_args recovery_source "Cancel" ["--custodian-hex"; ff]
             ["--tx-signer-hex"; ff])
    in
    assert_equal ~msg:eval_stderr 0 eval_status;
    let fingerprint = field "build_fingerprint" compile_stdout in
    assert_equal fingerprint (field "build_fingerprint" check_stdout);
    assert_equal fingerprint (field "build_fingerprint" eval_stdout);
    let direct =
      match F5.compile_cancel_source ~filename:recovery_source ~source:(read recovery_source)
              ~custodian:(Bytes.make 28 '\255') with
      | Ok compiled -> compiled
      | Error error -> assert_failure (F5.error_to_string error)
    in
    let direct_evidence = F5.artifact_evidence direct in
    let direct_artifacts =
      match F5.output_artifacts direct with
      | Ok artifacts -> artifacts
      | Error message -> assert_failure message
    in
    assert_equal fingerprint direct_artifacts.F5.build_fingerprint;
    assert_equal (read recovery_source) direct_evidence.F5.source_content;
    assert_bool "direct source map is non-empty"
      (String.length direct_artifacts.F5.source_map > 0);
    assert_equal "Cancel" (field "validator" check_stdout);
    assert_equal "Cancel" (field "validator" eval_stdout);
    assert_bool "check did not create an output" (not (Sys.file_exists "Cancel.uplc"));
    assert_bool "check/eval leaves compile artifacts untouched"
      (Sys.file_exists out && Sys.file_exists (out ^ ".map")))

let test_parser_and_surface_diagnostics _ =
  let expect code args =
    let status, stdout, stderr = run args in
    assert_bool (code ^ " status") (status <> 0);
    assert_equal "" stdout;
    assert_bool (code ^ " diagnostic: " ^ stderr) (contains stderr ("[" ^ code ^ "]"))
  in
  expect "ABAS-CLI-CONTRACT-LIVE-FLAG"
    (check_args recovery_source "Cancel" ["--custodian-hex"; ff; "--tx-output"; one ^ ":1"]);
  expect "ABAS-CLI-CONTRACT-DUPLICATE"
    (eval_args recovery_source "Cancel" ["--custodian-hex"; ff]
       ["--tx-signer-hex"; ff; "--tx-validity-lower"; "1";
        "--tx-validity-lower"; "2"]);
  expect "ABAS-CLI-CONTRACT-LIVE-HEX"
    (eval_args recovery_source "Cancel" ["--custodian-hex"; ff]
       ["--tx-output"; "bad:1"]);
  expect "ABAS-CLI-CONTRACT-LIVE-OUTPUT"
    (eval_args recovery_source "Cancel" ["--custodian-hex"; ff]
       ["--tx-output"; one ^ ":bad"]);
  expect "ABAS-A4G-FC05-ENVELOPE"
    ["contract"; "check"; vesting_source; "--validator"; "Claim";
     "--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "1"]

let test_program_and_generic_routes _ =
  let program = Filename.temp_file "adabasic-a4i-program-" ".abas" in
  let canonical = Filename.temp_file "adabasic-a4i-canonical-" ".abas" in
  Fun.protect
    ~finally:(fun () ->
      try Sys.remove program with Sys_error _ -> ();
      try Sys.remove canonical with Sys_error _ -> ())
    (fun () ->
      let write path text =
        Out_channel.with_open_bin path (fun channel -> output_string channel text)
      in
      write program "PROGRAM P\nACCEPT\n";
      write canonical "CONTRACT C\nTARGET Cardano.PlutusV3\nVALIDATOR Cancel SPENDING\nPARAMETER Custodian AS PaymentKeyHash\nREQUIRE TRANSACTION_SIGNED_BY(Custodian)\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
      let status, _, stderr =
        run ["contract"; "check"; program; "--validator"; "Cancel";
             "--custodian-hex"; ff]
      in
      assert_bool "PROGRAM rejected" (status <> 0);
      assert_bool "PROGRAM diagnostic" (contains stderr "ABAS-A4G-FC05-ENVELOPE");
      let status, _, stderr = run ["check"; canonical] in
      assert_bool "generic check still rejects CONTRACT" (status <> 0);
      assert_bool "generic check preserves route behavior"
        (contains stderr "ABAS-CLI-CONTRACT-ROUTE"))

let test_parallel_check_and_eval _ =
  let check = check_args recovery_source "Cancel" ["--custodian-hex"; ff] in
  let eval =
    eval_args recovery_source "Cancel" ["--custodian-hex"; ff]
      ["--tx-signer-hex"; ff]
  in
  let parallel args =
    let jobs = List.init 8 (fun _ -> Domain.spawn (fun () -> run args)) in
    List.map Domain.join jobs
  in
  let check_results = parallel check in
  let eval_results = parallel eval in
  let assert_same expected results =
    List.iter (fun result -> assert_equal expected result) results
  in
  assert_same (List.hd check_results) check_results;
  assert_same (List.hd eval_results) eval_results

let suite =
  "a4i-contract-cli" >::: [
    "check-all-validators" >:: test_check_all_validators;
    "eval-accept-and-reject" >:: test_eval_accept_and_reject;
    "identity-and-no-outputs" >:: test_identity_and_no_outputs;
    "parser-and-surface-diagnostics" >:: test_parser_and_surface_diagnostics;
    "program-and-generic-routes" >:: test_program_and_generic_routes;
    "parallel-check-and-eval" >:: test_parallel_check_and_eval;
  ]

let () = run_test_tt_main suite

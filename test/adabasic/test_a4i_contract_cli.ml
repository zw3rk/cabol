open OUnit2

module F1 = Cabol_adabasic.Basic_fc01_residual
module F3 = Cabol_adabasic.Basic_fc03_residual
module F5 = Cabol_adabasic.Basic_fc05_residual

let absolute_path path =
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path else path

let cli =
  match Sys.getenv_opt "ADABASIC_A4I_CLI" with
  | Some path -> absolute_path path
  | None -> assert_failure "ADABASIC_A4I_CLI is not set"

let source name =
  match Sys.getenv_opt ("ADABASIC_A4I_" ^ String.uppercase_ascii name) with
  | Some path -> absolute_path path
  | None -> assert_failure ("missing source path for " ^ name)

let vesting_source = source "vesting"
let authorize_source = source "authorize"
let recovery_source = source "recovery"

let one = String.make 56 '1'
let two = String.make 56 '2'
let three = String.make 56 '3'
let ff = String.make 56 'f'

let read path = In_channel.with_open_bin path In_channel.input_all

let run ?cwd args =
  let out = Filename.temp_file "adabasic-a4i-" ".stdout" in
  let err = Filename.temp_file "adabasic-a4i-" ".stderr" in
  let command =
    (match cwd with
     | None -> ""
     | Some path -> "cd " ^ Filename.quote path ^ " && ")
    ^ String.concat " " (List.map Filename.quote (cli :: args))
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

let hex_decode text =
  let nibble c =
    if c >= '0' && c <= '9' then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then 10 + Char.code c - Char.code 'a'
    else assert_failure ("invalid lowercase hex: " ^ text)
  in
  assert_equal 0 (String.length text mod 2);
  let result = Bytes.create (String.length text / 2) in
  for index = 0 to Bytes.length result - 1 do
    Bytes.set result index
      (Char.chr ((nibble text.[2 * index] lsl 4) lor nibble text.[2 * index + 1]))
  done;
  Bytes.to_string result

let write path text =
  Out_channel.with_open_bin path (fun channel -> output_string channel text)

let temp_dir prefix =
  let path = Filename.temp_file prefix "" in
  Sys.remove path;
  Unix.mkdir path 0o700;
  path

let with_temp_dir prefix f =
  let directory = temp_dir prefix in
  Fun.protect
    ~finally:(fun () ->
      Array.iter
        (fun name ->
          try Sys.remove (Filename.concat directory name) with Sys_error _ -> ())
        (Sys.readdir directory);
      try Unix.rmdir directory with Unix.Unix_error _ -> ())
    (fun () -> f directory)

let directory_snapshot directory =
  Sys.readdir directory |> Array.to_list |> List.sort String.compare
  |> List.map (fun name -> name, read (Filename.concat directory name))

let assert_runtime_case ~label expected_status expected_runtime args =
  let status, stdout, stderr = run args in
  assert_equal ~msg:(label ^ " stderr: " ^ stderr) expected_status status;
  assert_equal ~msg:(label ^ " stdout") expected_runtime (field "runtime" stdout)

let assert_cli_error ~label ~code ~message args =
  let status, stdout, stderr = run args in
  assert_equal ~msg:(label ^ " status") 1 status;
  assert_equal ~msg:(label ^ " stdout") "" stdout;
  assert_equal ~msg:(label ^ " stderr")
    (Printf.sprintf "[%s] %s\n" code message) stderr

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

let test_isolated_runtime_negatives _ =
  (* Each rejection isolates one public runtime predicate. *)
  assert_runtime_case ~label:"FC01 missing signer" 2 "Reject"
    (eval_args vesting_source "Vesting"
       ["--beneficiary-hex"; one; "--deadline"; "100"]
       ["--tx-validity-lower"; "100"]);
  assert_runtime_case ~label:"FC01 early validity" 2 "Reject"
    (eval_args vesting_source "Vesting"
       ["--beneficiary-hex"; one; "--deadline"; "100"]
       ["--tx-signer-hex"; one; "--tx-validity-lower"; "99"]);
  assert_runtime_case ~label:"FC03 threshold" 2 "Reject"
    (eval_args authorize_source "Authorize"
       ["--signer-a-hex"; one; "--signer-b-hex"; two; "--signer-c-hex"; three]
       ["--tx-signer-hex"; one]);
  assert_runtime_case ~label:"FC05 Claim missing signer" 2 "Reject"
    (eval_args recovery_source "Claim"
       ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"]
       ["--tx-validity-lower"; "100"; "--tx-output"; one ^ ":10"]);
  assert_runtime_case ~label:"FC05 Claim early validity" 2 "Reject"
    (eval_args recovery_source "Claim"
       ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"]
       ["--tx-signer-hex"; one; "--tx-validity-lower"; "99";
        "--tx-output"; one ^ ":10"]);
  assert_runtime_case ~label:"FC05 Claim underpayment" 2 "Reject"
    (eval_args recovery_source "Claim"
       ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"]
       ["--tx-signer-hex"; one; "--tx-validity-lower"; "100";
        "--tx-output"; one ^ ":9"]);
  assert_runtime_case ~label:"FC05 Claim wrong output" 2 "Reject"
    (eval_args recovery_source "Claim"
       ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"]
       ["--tx-signer-hex"; one; "--tx-validity-lower"; "100";
        "--tx-output"; two ^ ":10"]);
  assert_runtime_case ~label:"FC05 Cancel missing signer" 2 "Reject"
    (eval_args recovery_source "Cancel" ["--custodian-hex"; ff] [])

let test_integer_boundaries _ =
  let max_int_text = string_of_int max_int in
  let safe_lower = max_int - 1_000_000 in
  let unsafe_lower = max_int - 999_999 in
  let vesting_policy = ["--beneficiary-hex"; one; "--deadline"; "0"] in
  let safe_status, safe_stdout, safe_stderr =
    run
      (eval_args vesting_source "Vesting" vesting_policy
         ["--tx-signer-hex"; one; "--tx-validity-lower";
          string_of_int safe_lower])
  in
  assert_equal ~msg:safe_stderr 0 safe_status;
  assert_equal "Accept" (field "runtime" safe_stdout);
  let unsafe_status, unsafe_stdout, unsafe_stderr =
    run
      (eval_args vesting_source "Vesting" vesting_policy
         ["--tx-signer-hex"; one; "--tx-validity-lower";
          string_of_int unsafe_lower])
  in
  assert_equal 1 unsafe_status;
  assert_equal "" unsafe_stdout;
  assert_bool "validity overflow diagnostic"
    (contains unsafe_stderr "ABAS-CLI-CONTRACT-LIVE-RANGE");
  let eight_max_outputs =
    List.concat_map (fun _ -> ["--tx-output"; one ^ ":" ^ max_int_text])
      (List.init 8 Fun.id)
  in
  let status, stdout, stderr =
    run
      (eval_args recovery_source "Claim"
         ["--beneficiary-hex"; one; "--deadline"; "0"; "--minimum"; max_int_text]
         (["--tx-signer-hex"; one; "--tx-validity-lower"; "0"]
          @ eight_max_outputs))
  in
  assert_equal ~msg:stderr 0 status;
  assert_equal "Accept" (field "runtime" stdout)

let test_ninth_tx_signer_admitted _ =
  let nine_signers =
    List.concat_map (fun _ -> ["--tx-signer-hex"; one]) (List.init 9 Fun.id)
  in
  let status, stdout, stderr =
    run
      (eval_args recovery_source "Cancel" ["--custodian-hex"; ff] nine_signers)
  in
  assert_bool ("ninth tx signer must not die with the teaching cap: " ^ stderr)
    (not (contains stderr "at most 8"));
  assert_bool ("ninth tx signer must not be a CLI list error: " ^ stderr)
    (not (contains stderr "ABAS-CLI-CONTRACT-LIVE-LIST"));
  assert_bool ("ninth tx signer must reach runtime: " ^ stderr ^ stdout)
    (status <> 1 && (stdout <> "" || status = 0 || status = 2))

let test_ninth_tx_output_admitted _ =
  let nine_outputs =
    List.concat_map (fun _ -> ["--tx-output"; one ^ ":10"]) (List.init 9 Fun.id)
  in
  let status, stdout, stderr =
    run
      (eval_args recovery_source "Claim"
         ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"]
         (["--tx-signer-hex"; one; "--tx-validity-lower"; "100"] @ nine_outputs))
  in
  assert_bool ("ninth tx output must not die with the teaching cap: " ^ stderr)
    (not (contains stderr "at most 8"));
  assert_bool ("ninth tx output must not be a CLI list error: " ^ stderr)
    (not (contains stderr "ABAS-CLI-CONTRACT-LIVE-LIST"));
  assert_bool ("ninth tx output must reach runtime: " ^ stderr ^ stdout)
    (status <> 1 && (stdout <> "" || status = 0 || status = 2))

let test_wrong_length_tx_signer_rejected _ =
  assert_cli_error ~label:"wrong-length tx signer"
    ~code:"ABAS-CLI-CONTRACT-LIVE-HEX"
    ~message:"--tx-signer-hex must contain exactly 56 hexadecimal characters (28 bytes)"
    (eval_args recovery_source "Cancel" ["--custodian-hex"; ff]
       ["--tx-signer-hex"; "abcd"])

let test_wrong_length_tx_output_address_rejected _ =
  assert_cli_error ~label:"wrong-length tx output address"
    ~code:"ABAS-CLI-CONTRACT-LIVE-HEX"
    ~message:"--tx-output address must contain exactly 56 hexadecimal characters (28 bytes)"
    (eval_args recovery_source "Claim"
       ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"]
       ["--tx-signer-hex"; one; "--tx-validity-lower"; "100";
        "--tx-output"; "abcd:10"])

let test_vesting_missing_tx_validity_lower_rejected _ =
  assert_cli_error ~label:"Vesting missing tx validity lower"
    ~code:"ABAS-CLI-CONTRACT-LIVE-MISSING"
    ~message:"--tx-validity-lower is required"
    (eval_args vesting_source "Vesting"
       ["--beneficiary-hex"; one; "--deadline"; "100"]
       ["--tx-signer-hex"; one])

let test_claim_missing_tx_validity_lower_rejected _ =
  assert_cli_error ~label:"Claim missing tx validity lower"
    ~code:"ABAS-CLI-CONTRACT-LIVE-MISSING"
    ~message:"--tx-validity-lower is required"
    (eval_args recovery_source "Claim"
       ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"]
       ["--tx-signer-hex"; one; "--tx-output"; one ^ ":10"])

let test_claim_missing_tx_output_rejected _ =
  assert_cli_error ~label:"Claim missing tx output"
    ~code:"ABAS-CLI-CONTRACT-LIVE-MISSING"
    ~message:"--tx-output is required"
    (eval_args recovery_source "Claim"
       ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"]
       ["--tx-signer-hex"; one; "--tx-validity-lower"; "100"])

let test_operation_specific_positionals _ =
  let expect args expected =
    let status, stdout, stderr = run args in
    assert_equal 1 status;
    assert_equal "" stdout;
    assert_equal ("[ABAS-CLI-CONTRACT-POSITIONAL] " ^ expected ^ "\n") stderr
  in
  expect ["contract"; "check"; vesting_source; "extra"]
    "contract check accepts exactly one source FILE.abas";
  expect ["contract"; "eval"; vesting_source; "extra"]
    "contract eval accepts exactly one source FILE.abas";
  expect ["contract"; "compile"; vesting_source; "extra"]
    "compile-contract accepts exactly one source FILE.abas";
  expect ["compile-contract"; vesting_source; "extra"]
    "compile-contract accepts exactly one source FILE.abas"

let test_whitespace_provenance_and_direct_evidence _ =
  with_temp_dir "adabasic a4i provenance " (fun directory ->
    let source_path = Filename.concat directory "vesting source with spaces.abas" in
    let source_text = read vesting_source in
    write source_path source_text;
    let policy = ["--beneficiary-hex"; one; "--deadline"; "100"] in
    let check_status, check_stdout, check_stderr =
      run (check_args source_path "Vesting" policy)
    in
    assert_equal ~msg:check_stderr 0 check_status;
    let eval_status, eval_stdout, eval_stderr =
      run
        (eval_args source_path "Vesting" policy
           ["--tx-signer-hex"; one; "--tx-validity-lower"; "100"])
    in
    assert_equal ~msg:eval_stderr 0 eval_status;
    let direct =
      match F1.compile_source ~filename:source_path ~source:source_text
              ~beneficiary:(Bytes.of_string (hex_decode one)) ~deadline:(Z.of_int 100) with
      | Ok compiled -> compiled
      | Error error -> assert_failure (F1.error_to_string error)
    in
    let evidence = F1.artifact_evidence direct in
    let artifacts =
      match F1.output_artifacts direct with
      | Ok artifacts -> artifacts
      | Error message -> assert_failure message
    in
    let check_fingerprint = field "build_fingerprint" check_stdout in
    assert_equal check_fingerprint (field "build_fingerprint" eval_stdout);
    assert_equal check_fingerprint artifacts.F1.build_fingerprint;
    assert_equal evidence.F1.source_filename
      (hex_decode (field "source_filename_hex" check_stdout));
    assert_equal evidence.F1.source_filename
      (hex_decode (field "source_filename_hex" eval_stdout));
    assert_equal (String.length evidence.F1.source_content)
      (int_of_string (field "source_content" check_stdout));
    assert_equal (String.length artifacts.F1.source_map)
      (int_of_string (field "map" check_stdout));
    assert_equal (field "policy_identity" check_stdout)
      (field "policy_identity" eval_stdout);
    let authorize_path = Filename.concat directory "authorize source with spaces.abas" in
    let authorize_text = read authorize_source in
    write authorize_path authorize_text;
    let authorize_policy =
      ["--signer-a-hex"; one; "--signer-b-hex"; two; "--signer-c-hex"; three]
    in
    let check_status, check_stdout, check_stderr =
      run (check_args authorize_path "Authorize" authorize_policy)
    in
    assert_equal ~msg:check_stderr 0 check_status;
    let eval_status, eval_stdout, eval_stderr =
      run
        (eval_args authorize_path "Authorize" authorize_policy
           ["--tx-signer-hex"; one; "--tx-signer-hex"; two])
    in
    assert_equal ~msg:eval_stderr 0 eval_status;
    let direct =
      match F3.compile_source ~filename:authorize_path ~source:authorize_text
              ~signer_a:(Bytes.of_string (hex_decode one))
              ~signer_b:(Bytes.of_string (hex_decode two))
              ~signer_c:(Bytes.of_string (hex_decode three)) with
      | Ok compiled -> compiled
      | Error error -> assert_failure (F3.error_to_string error)
    in
    let evidence = F3.artifact_evidence direct in
    let artifacts =
      match F3.output_artifacts direct with
      | Ok artifacts -> artifacts
      | Error message -> assert_failure message
    in
    let check_fingerprint = field "build_fingerprint" check_stdout in
    assert_equal check_fingerprint (field "build_fingerprint" eval_stdout);
    assert_equal check_fingerprint artifacts.F3.build_fingerprint;
    assert_equal evidence.F3.source_filename
      (hex_decode (field "source_filename_hex" check_stdout));
    assert_equal evidence.F3.source_filename
      (hex_decode (field "source_filename_hex" eval_stdout));
    assert_equal (String.length evidence.F3.source_content)
      (int_of_string (field "source_content" check_stdout));
    assert_equal (String.length artifacts.F3.source_map)
      (int_of_string (field "map" check_stdout)))

let test_isolated_no_write_sentinels _ =
  with_temp_dir "adabasic a4i sentinels " (fun directory ->
    let stem = Filename.concat directory "prospective" in
    let malformed_source = Filename.concat directory "malformed.abas" in
    let missing_source = Filename.concat directory "missing.abas" in
    write malformed_source
      ("CONTRACT Fc01Vesting\n" ^
       "TARGET Cardano.PlutusV3\n" ^
       "TYPE Signers AS LIST OF PaymentKeyHash MAX 8\n" ^
       "VALIDATOR Claim SPENDING\n" ^
       "PARAMETER TxSigners AS Signers\n" ^
       "PARAMETER Beneficiary AS PaymentKeyHash\n" ^
       "PARAMETER TxValidityLower AS PosixTime\n" ^
       "PARAMETER Deadline AS PosixTime\n" ^
       "REQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)\n" ^
       "REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline\n" ^
       "ACCEPT\nEND VALIDATOR\nEND CONTRACT\n");
    let paths =
      [ stem ^ ".uplc", "pretty-sentinel";
        stem ^ ".compact.uplc", "compact-sentinel";
        stem ^ ".uplc.map", "map-sentinel";
        stem ^ ".flat", "flat-sentinel";
        stem ^ ".double-cbor.hex", "double-cbor-sentinel" ]
    in
    List.iter (fun (path, contents) -> write path contents) paths;
    let before = directory_snapshot directory in
    let run_and_preserve args =
      ignore (run ~cwd:directory args);
      assert_equal before (directory_snapshot directory)
    in
    let run_failure_and_preserve ~label ~needle args =
      let status, stdout, stderr = run ~cwd:directory args in
      assert_equal ~msg:(Printf.sprintf "%s status (got %d): %s" label status stderr)
        1 status;
      assert_equal ~msg:(label ^ " stdout") "" stdout;
      assert_bool (label ^ " diagnostic: " ^ stderr) (contains stderr needle);
      assert_equal before (directory_snapshot directory)
    in
    run_and_preserve (check_args recovery_source "Cancel" ["--custodian-hex"; ff]);
    run_and_preserve
      (eval_args recovery_source "Cancel" ["--custodian-hex"; ff]
         ["--tx-signer-hex"; ff]);
    run_and_preserve
      (check_args recovery_source "Cancel" ["--custodian-hex"; ff; "extra"]);
    run_and_preserve
      (eval_args recovery_source "Cancel" ["--custodian-hex"; ff]
         ["--tx-signer-hex"; one]);
    run_failure_and_preserve ~label:"malformed check"
      ~needle:(malformed_source ^ ":10:")
      (check_args malformed_source "Vesting"
         ["--beneficiary-hex"; one; "--deadline"; "100"]);
    run_failure_and_preserve ~label:"malformed eval"
      ~needle:(malformed_source ^ ":10:")
      (eval_args malformed_source "Vesting"
         ["--beneficiary-hex"; one; "--deadline"; "100"]
         ["--tx-signer-hex"; one; "--tx-validity-lower"; "100"]);
    run_failure_and_preserve ~label:"missing check"
      ~needle:("[ABAS-CLI-CONTRACT-INPUT] cannot read " ^ missing_source ^ ":")
      (check_args missing_source "Cancel" ["--custodian-hex"; ff]);
    run_failure_and_preserve ~label:"missing eval"
      ~needle:("[ABAS-CLI-CONTRACT-INPUT] cannot read " ^ missing_source ^ ":")
      (eval_args missing_source "Cancel" ["--custodian-hex"; ff]
         ["--tx-signer-hex"; ff]))

let test_malformed_source_location _ =
  let path = Filename.temp_file "adabasic malformed canonical " ".abas" in
  let malformed =
    "CONTRACT Fc01Vesting\n" ^
    "TARGET Cardano.PlutusV3\n" ^
    "TYPE Signers AS LIST OF PaymentKeyHash MAX 8\n" ^
    "VALIDATOR Claim SPENDING\n" ^
    "PARAMETER TxSigners AS Signers\n" ^
    "PARAMETER Beneficiary AS PaymentKeyHash\n" ^
    "PARAMETER TxValidityLower AS PosixTime\n" ^
    "PARAMETER Deadline AS PosixTime\n" ^
    "REQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)\n" ^
    "REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline\n" ^
    "ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      write path malformed;
      let status, stdout, stderr =
        run
          (check_args path "Vesting" ["--beneficiary-hex"; one; "--deadline"; "100"])
      in
      assert_equal 1 status;
      assert_equal "" stdout;
      assert_bool "located malformed source diagnostic"
        (contains stderr (path ^ ":10:"));
      assert_bool "malformed source is not an envelope mismatch"
        (not (contains stderr "ABAS-A4G-FC01-ENVELOPE")))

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
  (* Lane 50 (A1): --validator Claim on the single-Claim FC01 file no longer
     surfaces the FC05-envelope misfire; it redirects to the Vesting route
     (whose beneficiary/deadline flags are the true requirements). *)
  expect "ABAS-CLI-CONTRACT-VALIDATOR"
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
      let status, stdout, stderr = run ["check"; canonical] in
      assert_bool "generic check accepts CONTRACT" (status = 0);
      assert_bool "generic check reports ok" (contains stdout "ok:");
      assert_bool "generic check has no legacy route diagnostic"
        (not (contains stderr "ABAS-CLI-CONTRACT-ROUTE")))

(* Lane 83 item 3 (r2 fix for review B4): the [contract compile]/
   [compile-contract] unchecked-class gate refusal is a located diagnostic
   in the route's [ABAS-CHECK-ROUTE] style, with the refused set equal to
   BASE's exactly — a source-directive-only suppression still compiles.
   A refused command-line class is cited at the input file (1:1); when the
   refused class is also suppressed in-source, the directive position is
   cited. *)
let test_contract_compile_unchecked_refusal_is_located _ =
  let out = output () in
  let pragma_source = Filename.temp_file "adabasic-a4i-pragma-" ".abas" in
  Fun.protect
    ~finally:(fun () ->
      cleanup out;
      (try Sys.remove pragma_source with Sys_error _ -> ()))
    (fun () ->
      let vesting = read vesting_source in
      let pragma_vesting =
        String.concat "\n"
          (List.concat_map
             (fun line ->
               if String.starts_with ~prefix:"TARGET " line then
                 [ line; "PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK" ]
               else [ line ])
             (String.split_on_char '\n' vesting))
      in
      Out_channel.with_open_bin pragma_source (fun channel ->
          output_string channel pragma_vesting);
      let vesting_flags =
        [
          vesting_source;
          "--validator";
          "Vesting";
          "--beneficiary-hex";
          one;
          "--deadline";
          "100";
          "-o";
          out;
        ]
      in
      (* Command-line class: cited at the input file, 1:1. *)
      let status, stdout, stderr =
        run
          ([ "contract"; "compile" ] @ vesting_flags
          @ [ "--unchecked=ledger-context" ])
      in
      assert_equal ~msg:("cli refusal status: " ^ stderr) 1 status;
      assert_equal ~msg:"cli refusal stdout" "" stdout;
      assert_equal ~msg:"cli refusal stderr"
        (Printf.sprintf
           "warning: check class ledger-context is off (command line)\n\
            %s:1:1: error: [ABAS-LOWER] [ABAS-CHECK-ROUTE] route contract refuses \
            unchecked check classes: ledger-context (command line)\n"
           vesting_source)
        stderr;
      (* In-source directive only (r1 B4 fix): the refused set equals
         BASE's, so a source-only suppression still compiles (with the
         usual suppression warning from lowering). *)
      let status, _stdout, stderr =
        run
          [
            "contract";
            "compile";
            pragma_source;
            "--validator";
            "Vesting";
            "--beneficiary-hex";
            one;
            "--deadline";
            "100";
            "-o";
            out;
          ]
      in
      assert_equal ~msg:("directive compile status: " ^ stderr) 0 status;
      assert_bool "directive compile emits an artifact"
        (try (Unix.stat out).Unix.st_size > 0 with Unix.Unix_error _ -> false);
      (* The factory route ignores the source-only suppression exactly as
         BASE did: byte-identical artifact, silent stderr. *)
      assert_equal ~msg:"directive compile stderr" "" stderr;
      (* Command line plus the same in-source directive: refused (the CLI
         suppression is in BASE's refused set), cited at the directive. *)
      let status, stdout, stderr =
        run
          [
            "contract";
            "compile";
            pragma_source;
            "--validator";
            "Vesting";
            "--beneficiary-hex";
            one;
            "--deadline";
            "100";
            "-o";
            out;
            "--unchecked=ledger-context";
          ]
      in
      assert_equal ~msg:("overlap refusal status: " ^ stderr) 1 status;
      assert_equal ~msg:"overlap refusal stdout" "" stdout;
      assert_equal ~msg:"overlap refusal stderr"
        (Printf.sprintf
           "warning: check class ledger-context is off (command line)\n\
            %s:3:1: error: [ABAS-LOWER] [ABAS-CHECK-ROUTE] route contract refuses \
            unchecked check classes: ledger-context (command line)\n"
           pragma_source)
        stderr;
      (* The compile-contract spelling refuses the same way. *)
      let status, stdout, stderr =
        run ([ "compile-contract" ] @ vesting_flags @ [ "--unchecked=purpose" ])
      in
      assert_equal ~msg:("spelling refusal status: " ^ stderr) 1 status;
      assert_equal ~msg:"spelling refusal stdout" "" stdout;
      assert_equal ~msg:"spelling refusal stderr"
        (Printf.sprintf
           "warning: check class purpose is off (command line)\n\
            %s:1:1: error: [ABAS-LOWER] [ABAS-CHECK-ROUTE] route contract refuses \
            unchecked check classes: purpose (command line)\n"
           vesting_source)
        stderr)

(* Lane 99 r9 (class (ii)): the public `check` is policy-aware exactly as
   `compile` is. A PRAGMA-suppressed program `compile` refuses fails bare
   `check` with compile's exact triple (code, text and span); a flag turning
   a class off is accepted by `check` exactly when `compile` accepts it, and
   refused with compile's exact triple otherwise. *)
let r9_if_pragma_source =
  Printf.sprintf
    "CONTRACT T\n\
     TARGET PlutusV3\n\
     PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK\n\
     VALIDATOR V SPENDING\n\
     IF TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\")) THEN\n\
     ACCEPT\n\
     ELSE\n\
     REJECT \"unsigned\"\n\
     END IF\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    one

let r9_signer_source =
  Printf.sprintf
    "CONTRACT T\n\
     TARGET PlutusV3\n\
     VALIDATOR V SPENDING\n\
     REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))\n\
     ACCEPT\n\
     END VALIDATOR\n\
     END CONTRACT\n"
    one

let test_generic_check_policy_pragma_refusal _ =
  let source = Filename.temp_file "adabasic-a4i-check-pragma-" ".abas" in
  let out = output () in
  Fun.protect
    ~finally:(fun () ->
      cleanup out;
      (try Sys.remove source with Sys_error _ -> ()))
    (fun () ->
      write source r9_if_pragma_source;
      let compile_status, compile_stdout, compile_stderr =
        run [ "compile"; source; "-o"; out ]
      in
      assert_equal ~msg:("compile status: " ^ compile_stderr) 1 compile_status;
      assert_equal ~msg:"compile stdout" "" compile_stdout;
      let expected_compile_stderr =
        Printf.sprintf
          "warning: check class ledger-context is off (%s:3:1)\n\
           %s:4:1: error: [ABAS-LOWER] [ABAS-CHECK-ROUTE] route core refuses \
           unchecked check classes: ledger-context (%s:3:1)\n"
          source source source
      in
      assert_equal ~msg:"compile stderr" expected_compile_stderr compile_stderr;
      let status, stdout, stderr = run [ "check"; source ] in
      assert_equal ~msg:("check status: " ^ stderr) 1 status;
      assert_equal ~msg:"check stdout" "" stdout;
      assert_equal ~msg:"check stderr"
        (Printf.sprintf "warning: check class ledger-context is off (%s:3:1)\n\
                         fail: %s\n\
                         %s:4:1: error: [ABAS-LOWER] [ABAS-CHECK-ROUTE] route \
                         core refuses unchecked check classes: \
                         ledger-context (%s:3:1)\n"
           source source source source)
        stderr;
      assert_bool "check writes no artifact"
        (not (Sys.file_exists (source ^ ".uplc"))))

let test_generic_check_policy_flag_parity _ =
  let source = Filename.temp_file "adabasic-a4i-check-flag-" ".abas" in
  let out = output () in
  Fun.protect
    ~finally:(fun () ->
      cleanup out;
      (try Sys.remove source with Sys_error _ -> ()))
    (fun () ->
      write source r9_signer_source;
      (* ledger-context off: the structural route honours it, so `compile`
         accepts and `check` accepts too (no new refusal). *)
      let compile_status, _, compile_stderr =
        run [ "compile"; source; "-o"; out; "--unchecked=ledger-context" ]
      in
      assert_equal ~msg:("flag compile status: " ^ compile_stderr) 0
        compile_status;
      let status, stdout, stderr =
        run [ "check"; "--unchecked=ledger-context"; source ]
      in
      assert_equal ~msg:("flag check status: " ^ stderr) 0 status;
      assert_equal ~msg:"flag check stdout"
        (Printf.sprintf "ok: %s\n" source)
        stdout;
      assert_equal ~msg:"flag check stderr"
        (Printf.sprintf
           "warning: check class ledger-context is off (command line)\n")
        stderr;
      (* fault-guards off: no route honours it, so `compile` refuses and
         `check` refuses with compile's exact triple. *)
      let compile_status, compile_stdout, compile_stderr =
        run [ "compile"; source; "-o"; out; "--unchecked=fault-guards" ]
      in
      assert_equal ~msg:("guards compile status: " ^ compile_stderr) 1
        compile_status;
      assert_equal ~msg:"guards compile stdout" "" compile_stdout;
      let expected_diag =
        Printf.sprintf
          "%s:3:1: error: [ABAS-LOWER] [ABAS-CHECK-ROUTE] route structural \
           refuses unchecked check classes: fault-guards (command line)\n"
          source
      in
      assert_equal ~msg:"guards compile stderr"
        (Printf.sprintf
           "warning: check class fault-guards is off (command line)\n%s"
           expected_diag)
        compile_stderr;
      let status, stdout, stderr =
        run [ "check"; source; "--unchecked=fault-guards" ]
      in
      assert_equal ~msg:("guards check status: " ^ stderr) 1 status;
      assert_equal ~msg:"guards check stdout" "" stdout;
      assert_equal ~msg:"guards check stderr"
        (Printf.sprintf
           "warning: check class fault-guards is off (command line)\nfail: %s\n\
            %s"
           source expected_diag)
        stderr;
      (* An unknown class is the shared-parser error on the check route. *)
      let status, stdout, stderr = run [ "check"; "--unchecked=bogus"; source ] in
      assert_equal ~msg:("bogus check status: " ^ stderr) 1 status;
      assert_equal ~msg:"bogus check stdout" "" stdout;
      assert_bool "bogus check names the tool and class"
        (contains stderr "adabasic check: unknown check class \"bogus\""))

(* Lane 99 r10 (review r9 N1): a CONTRACT with no VALIDATOR is refused by
   `compile` with the lowering triple ([ABAS-LOWER] [ABAS-E2401] at the
   CONTRACT tail, not the parser's [ABAS-E2101]). The decided law is that
   `check` reports compile's code, text and span, so both subcommands pin
   the exact triple here at default and -O1 (the PRAGMA row pins the
   shifted 4:1 span). *)
let r10_no_validator_source = "CONTRACT T\nTARGET PlutusV3\nEND CONTRACT\n"

let r10_no_validator_pragma_source =
  "CONTRACT T\nTARGET PlutusV3\nPRAGMA SUPPRESS LEDGER_CONTEXT_CHECK\nEND CONTRACT\n"

let test_check_reports_compile_triple_no_validator _ =
  List.iter
    (fun (label, source_text, line) ->
      let source = Filename.temp_file "adabasic-a4i-no-validator-" ".abas" in
      let out = output () in
      Fun.protect
        ~finally:(fun () ->
          cleanup out;
          (try Sys.remove source with Sys_error _ -> ()))
        (fun () ->
          write source source_text;
          let expected_diag =
            Printf.sprintf
              "%s:%d:1: error: [ABAS-LOWER] [ABAS-E2401] checked validator \
               body has no supported AdaBasic lowering\n"
              source line
          in
          let compile_status, compile_stdout, compile_stderr =
            run [ "compile"; source; "-o"; out ]
          in
          assert_equal ~msg:(label ^ " compile status: " ^ compile_stderr) 1
            compile_status;
          assert_equal ~msg:(label ^ " compile stdout") "" compile_stdout;
          assert_equal ~msg:(label ^ " compile stderr") expected_diag
            compile_stderr;
          let o1_status, o1_stdout, o1_stderr =
            run [ "compile"; "-O"; "1"; source; "-o"; out ]
          in
          assert_equal ~msg:(label ^ " -O1 status: " ^ o1_stderr) 1 o1_status;
          assert_equal ~msg:(label ^ " -O1 stdout") "" o1_stdout;
          assert_equal ~msg:(label ^ " -O1 stderr") expected_diag o1_stderr;
          let status, stdout, stderr = run [ "check"; source ] in
          assert_equal ~msg:(label ^ " check status: " ^ stderr) 1 status;
          assert_equal ~msg:(label ^ " check stdout") "" stdout;
          assert_equal ~msg:(label ^ " check stderr")
            (Printf.sprintf "fail: %s\n%s" source expected_diag)
            stderr))
    [
      ("no-validator", r10_no_validator_source, 3);
      ("no-validator-pragma", r10_no_validator_pragma_source, 4);
    ]

(* Lane 99 r10 (USES siblings): `check` runs the static pass with the
   importing filename exactly as `compile` does. A file-backed sibling
   USES resolves on both routes (both accept here); a name that resolves
   nowhere fails both with the identical E2285 triple (the tried sibling
   path in the text). Before, the filename-free `check` pass refused both
   with E2285 (and garbled "no importing file" text for the nowhere row). *)
let r10_sibling_module_source =
  "MODULE SiblingOnly\n\
   TYPE T AS RECORD\n\
   \  f AS Integer\n\
   END TYPE\n\
   END MODULE\n"

let r10_sibling_use_source =
  "CONTRACT T\n\
   TARGET PlutusV3\n\
   USES SiblingOnly\n\
   VALIDATOR V SPENDING\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let r10_nowhere_use_source =
  "CONTRACT T\n\
   TARGET PlutusV3\n\
   USES NoSuchModuleXYZ\n\
   VALIDATOR V SPENDING\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_check_reports_compile_triple_uses_sibling _ =
  with_temp_dir "adabasic-a4i-uses-sibling-"
    (fun dir ->
      let sibling = Filename.concat dir "SiblingOnly.abas" in
      let source = Filename.concat dir "use.abas" in
      write sibling r10_sibling_module_source;
      write source r10_sibling_use_source;
      let out = Filename.concat dir "use.uplc" in
      (* Both routes accept the sibling-backed program, default and -O1. *)
      List.iter
        (fun args ->
          let status, _, stderr = run (args @ [ source ]) in
          assert_equal
            ~msg:((String.concat " " args) ^ " status: " ^ stderr)
            0 status)
        [ [ "compile"; "-o"; out ]; [ "compile"; "-O"; "1"; "-o"; out ] ];
      let status, stdout, stderr = run [ "check"; source ] in
      assert_equal ~msg:("check status: " ^ stderr) 0 status;
      assert_equal ~msg:"check stdout"
        (Printf.sprintf "ok: %s\n" source)
        stdout;
      assert_equal ~msg:"check stderr" "" stderr;
      (* A name that resolves nowhere fails both with the identical triple. *)
      let nowhere = Filename.concat dir "nowhere.abas" in
      write nowhere r10_nowhere_use_source;
      let expected_diag =
        Printf.sprintf
          "%s:3:6: error: [ABAS-E2285] USES module \"NoSuchModuleXYZ\" \
           resolves nowhere (no \"%s\" beside the importing file, no \
           embedded library, not in the mined module set)\n"
          nowhere
          (Filename.concat dir "NoSuchModuleXYZ.abas")
      in
      let compile_status, _, compile_stderr =
        run [ "compile"; nowhere; "-o"; out ]
      in
      assert_equal ~msg:("nowhere compile status: " ^ compile_stderr) 1
        compile_status;
      assert_equal ~msg:"nowhere compile stderr" expected_diag compile_stderr;
      let status, stdout, stderr = run [ "check"; nowhere ] in
      assert_equal ~msg:("nowhere check status: " ^ stderr) 1 status;
      assert_equal ~msg:"nowhere check stdout" "" stdout;
      assert_equal ~msg:"nowhere check stderr"
        (Printf.sprintf "fail: %s\n%s" nowhere expected_diag)
        stderr)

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

(* Lane 99 r31 C2: a source-named (non-factory) parameterised validator
   applies its contract policy flags as Plutus Data — the originals'
   applyCode encoding — instead of silently ignoring them. The Transfer
   unit below is the CU-029 shape (one PaymentKeyHash parameter, sole
   signer gate); the TestClaim unit is the FC05 Claim shape. *)
let transfer_source =
  "CONTRACT TransferContract\n\
   TARGET PlutusV3\n\
   VALIDATOR Transfer SPENDING\n\
   PARAMETER Receiver AS PaymentKeyHash\n\
   REQUIRE TRANSACTION_SIGNED_BY(Receiver)\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let testclaim_source =
  "CONTRACT TestClaimContract\n\
   TARGET Cardano.PlutusV3\n\
   VALIDATOR TestClaim SPENDING\n\
   PARAMETER Beneficiary AS PaymentKeyHash\n\
   PARAMETER Deadline AS PosixTime\n\
   PARAMETER MinimumPaid AS Lovelace\n\
   DIM Paid AS Lovelace\n\
   FOR EACH Output IN TRANSACTION OUTPUTS\n\
  \  IF OUTPUT_PAID_TO(Output, Beneficiary) THEN\n\
  \    SUM Output.Lovelace INTO Paid\n\
  \  END IF\n\
   NEXT Output\n\
   REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)\n\
   REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline)\n\
   REQUIRE Paid >= MinimumPaid\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let noplan_source =
  "CONTRACT NoPlanContract\n\
   TARGET PlutusV3\n\
   VALIDATOR Odd SPENDING\n\
   PARAMETER Custodian AS PaymentKeyHash\n\
   PARAMETER Deadline AS PosixTime\n\
   REQUIRE TRANSACTION_SIGNED_BY(Custodian)\n\
   REJECT \"never applies\"\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let assert_policy_refusal ~label args needle =
  let status, stdout, stderr = run args in
  assert_equal ~msg:(label ^ " status") 1 status;
  assert_equal ~msg:(label ^ " stdout") "" stdout;
  assert_bool (label ^ " refuses with [ABAS-CLI-CONTRACT-POLICY]")
    (contains stderr "[ABAS-CLI-CONTRACT-POLICY]");
  assert_bool (label ^ " names the cause: " ^ needle)
    (contains stderr needle)

let test_source_validator_applies_single_param _ =
  with_temp_dir "a4i-sv-single" (fun directory ->
      let source = Filename.concat directory "transfer.abas" in
      let instance = Filename.concat directory "transfer.uplc" in
      let template = Filename.concat directory "transfer-tpl.uplc" in
      write source transfer_source;
      let status, stdout, stderr =
        run
          [ "contract"; "compile"; source; "--validator"; "Transfer";
            "--beneficiary-hex"; one; "-o"; instance ]
      in
      assert_equal ~msg:stderr 0 status;
      assert_bool "applied instance is non-empty"
        (try (Unix.stat instance).Unix.st_size > 0 with Unix.Unix_error _ -> false);
      let tpl_status, _, tpl_stderr =
        run
          [ "contract"; "compile"; source; "--validator"; "Transfer"; "-o";
            template ]
      in
      assert_equal ~msg:tpl_stderr 0 tpl_status;
      assert_bool "the flag takes effect: instance differs from template"
        (read instance <> read template);
      assert_runtime_case ~label:"applied instance accepts receiver" 0
        "Accept"
        (eval_args source "Transfer" [ "--beneficiary-hex"; one ]
           [ "--tx-signer-hex"; one ]);
      assert_runtime_case ~label:"applied instance rejects stranger" 2
        "Reject"
        (eval_args source "Transfer" [ "--beneficiary-hex"; one ]
           [ "--tx-signer-hex"; two ]);
      ignore stdout)

(* Contract eval on a source-named validator only supports signer live
   context (the CROSS-VALIDATOR rule); the claim legs need validity and
   outputs, so the applied claim instance is proven at compile level
   here and at runtime through pluc in the r31 scratch proof. *)
let test_source_validator_applies_claim_params _ =
  with_temp_dir "a4i-sv-claim" (fun directory ->
      let source = Filename.concat directory "testclaim.abas" in
      let instance = Filename.concat directory "testclaim.uplc" in
      let template = Filename.concat directory "testclaim-tpl.uplc" in
      write source testclaim_source;
      let policy =
        [ "--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10" ]
      in
      let status, compile_stdout, stderr =
        run
          ([ "contract"; "compile"; source; "--validator"; "TestClaim" ]
          @ policy @ [ "-o"; instance ])
      in
      assert_equal ~msg:stderr 0 status;
      let fingerprint = field "build_fingerprint" compile_stdout in
      assert_bool "applied claim fingerprint is non-empty" (fingerprint <> "");
      let tpl_status, _, tpl_stderr =
        run
          [ "contract"; "compile"; source; "--validator"; "TestClaim"; "-o";
            template ]
      in
      assert_equal ~msg:tpl_stderr 0 tpl_status;
      assert_bool "the flags take effect: instance differs from template"
        (read instance <> read template);
      let check_status, check_stdout, check_stderr =
        run (check_args source "TestClaim" policy)
      in
      assert_equal ~msg:check_stderr 0 check_status;
      assert_equal "Checked" (field "result" check_stdout))

let test_source_validator_flag_refusals _ =
  with_temp_dir "a4i-sv-refuse" (fun directory ->
      let transfer = Filename.concat directory "transfer.abas" in
      let claim = Filename.concat directory "testclaim.abas" in
      let noplan = Filename.concat directory "noplan.abas" in
      let out = Filename.concat directory "x.uplc" in
      write transfer transfer_source;
      write claim testclaim_source;
      write noplan noplan_source;
      assert_policy_refusal ~label:"extra flag binds nothing"
        [ "contract"; "compile"; transfer; "--validator"; "Transfer";
          "--beneficiary-hex"; one; "--deadline"; "100"; "-o"; out ]
        "--deadline binds no PARAMETER";
      assert_policy_refusal ~label:"partial coverage refused"
        [ "contract"; "compile"; claim; "--validator"; "TestClaim";
          "--beneficiary-hex"; one; "-o"; out ]
        "but --deadline is not given";
      assert_policy_refusal ~label:"no application plan refused"
        [ "contract"; "compile"; noplan; "--validator"; "Odd";
          "--custodian-hex"; ff; "--deadline"; "100"; "-o"; out ]
        "matches no factory application plan")

(* Lane 99 r32 B4 (review r31 B4): every `contract compile` policy flag
   either takes effect or is refused located. On a CONTEXT validator and
   on a validator with no PARAMETER every given flag is a located
   [ABAS-CLI-CONTRACT-POLICY] refusal (ADDENDUM 12(1): a silently
   ignored flag compiles something wrong); the no-flag template still
   compiles. The CONTEXT source below declares no USES module so the
   temp-dir compile reaches the policy mapping. *)
let context_flags_source =
  "CONTRACT CtxFlagsContract\n\
   TARGET PlutusV3\n\
   VALIDATOR V\n\
   SPENDING CONTEXT Ctx\n\
   CONST Admin AS PaymentKeyHash = PaymentKeyHash(\"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\")\n\
   REQUIRE Admin IN Ctx.Signers\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let parameterless_source =
  "CONTRACT OpenContract\n\
   TARGET PlutusV3\n\
   VALIDATOR Open SPENDING\n\
   REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\"))\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let assert_located_policy_refusal ~label ~source ~line args needle =
  let out = Filename.concat (Filename.dirname source) "b4.uplc" in
  (try Sys.remove out with Sys_error _ -> ());
  let status, stdout, stderr =
    run ([ "contract"; "compile"; source ] @ args @ [ "-o"; out ])
  in
  assert_equal ~msg:(label ^ " status") 1 status;
  assert_equal ~msg:(label ^ " stdout") "" stdout;
  assert_bool (label ^ " refuses with [ABAS-CLI-CONTRACT-POLICY]")
    (contains stderr "[ABAS-CLI-CONTRACT-POLICY]");
  assert_bool (label ^ " is located at the VALIDATOR line")
    (contains stderr (Printf.sprintf "%s:%d:1: [ABAS-CLI-CONTRACT-POLICY]" source line));
  assert_bool (label ^ " names the cause: " ^ needle) (contains stderr needle);
  assert_bool (label ^ " writes no artifact") (not (Sys.file_exists out))

let test_contract_compile_context_flags_refused _ =
  with_temp_dir "a4i-ctx-flags" (fun directory ->
      let source = Filename.concat directory "ctx.abas" in
      write source context_flags_source;
      (* VALIDATOR V is line 3 of the source above. *)
      let check args needle =
        assert_located_policy_refusal ~label:("context " ^ needle) ~source
          ~line:3 args needle
      in
      check [ "--validator"; "V"; "--deadline"; "5" ] "--deadline";
      check [ "--validator"; "V"; "--custodian-hex"; ff ] "--custodian-hex";
      (* A non-matching beneficiary-hex refuses at the source-agreement
         guard; a matching one reaches the CONTEXT mapping refusal. *)
      check
        [ "--validator"; "V"; "--beneficiary-hex"; ff ]
        "does not match the source CONST/literal signer";
      check
        [ "--validator"; "V"; "--beneficiary-hex"; String.make 56 'a' ]
        "CONTEXT validator V takes no contract policy flags";
      (* The no-flag template still compiles. *)
      let out = Filename.concat directory "t.uplc" in
      let status, _, stderr =
        run [ "contract"; "compile"; source; "--validator"; "V"; "-o"; out ]
      in
      assert_equal ~msg:("context template: " ^ stderr) 0 status;
      assert_bool "context template writes an artifact" (Sys.file_exists out))

let test_contract_compile_parameterless_flags_refused _ =
  with_temp_dir "a4i-noparam-flags" (fun directory ->
      let source = Filename.concat directory "open.abas" in
      write source parameterless_source;
      (* VALIDATOR Open SPENDING is line 3 of the source above. *)
      assert_located_policy_refusal ~label:"parameterless --deadline" ~source
        ~line:3
        [ "--validator"; "Open"; "--deadline"; "5" ]
        "--deadline binds no PARAMETER of validator Open";
      (* The no-flag template still compiles. *)
      let out = Filename.concat directory "t.uplc" in
      let status, _, stderr =
        run [ "contract"; "compile"; source; "--validator"; "Open"; "-o"; out ]
      in
      assert_equal ~msg:("parameterless template: " ^ stderr) 0 status;
      assert_bool "parameterless template writes an artifact"
        (Sys.file_exists out))

let suite =
  "a4i-contract-cli" >::: [
    "check-all-validators" >:: test_check_all_validators;
    "eval-accept-and-reject" >:: test_eval_accept_and_reject;
    "isolated-runtime-negatives" >:: test_isolated_runtime_negatives;
    "integer-boundaries" >:: test_integer_boundaries;
    "ninth-tx-signer-admitted" >:: test_ninth_tx_signer_admitted;
    "ninth-tx-output-admitted" >:: test_ninth_tx_output_admitted;
    "wrong-length-tx-signer-rejected" >:: test_wrong_length_tx_signer_rejected;
    "wrong-length-tx-output-address-rejected"
      >:: test_wrong_length_tx_output_address_rejected;
    "vesting-missing-tx-validity-lower-rejected"
      >:: test_vesting_missing_tx_validity_lower_rejected;
    "claim-missing-tx-validity-lower-rejected"
      >:: test_claim_missing_tx_validity_lower_rejected;
    "claim-missing-tx-output-rejected" >:: test_claim_missing_tx_output_rejected;
    "operation-specific-positionals" >:: test_operation_specific_positionals;
    "whitespace-provenance-and-direct-evidence"
      >:: test_whitespace_provenance_and_direct_evidence;
    "isolated-no-write-sentinels" >:: test_isolated_no_write_sentinels;
    "malformed-source-location" >:: test_malformed_source_location;
    "identity-and-no-outputs" >:: test_identity_and_no_outputs;
    "parser-and-surface-diagnostics" >:: test_parser_and_surface_diagnostics;
    "program-and-generic-routes" >:: test_program_and_generic_routes;
    "parallel-check-and-eval" >:: test_parallel_check_and_eval;
    "generic-check-policy-pragma-refusal"
    >:: test_generic_check_policy_pragma_refusal;
    "generic-check-policy-flag-parity" >:: test_generic_check_policy_flag_parity;
    "check-reports-compile-triple-no-validator"
    >:: test_check_reports_compile_triple_no_validator;
    "check-reports-compile-triple-uses-sibling"
    >:: test_check_reports_compile_triple_uses_sibling;
    "contract-compile-unchecked-refusal-is-located"
    >:: test_contract_compile_unchecked_refusal_is_located;
    "source-validator-applies-single-param"
    >:: test_source_validator_applies_single_param;
    "source-validator-applies-claim-params"
    >:: test_source_validator_applies_claim_params;
    "source-validator-flag-refusals" >:: test_source_validator_flag_refusals;
    "contract-compile-context-flags-refused"
    >:: test_contract_compile_context_flags_refused;
    "contract-compile-parameterless-flags-refused"
    >:: test_contract_compile_parameterless_flags_refused;
  ]

let () = run_test_tt_main suite

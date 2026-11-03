open OUnit2

let absolute_path path =
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path else path

let cli =
  match Sys.getenv_opt "ADABASIC_A1A_CLI" with
  | Some path -> absolute_path path
  | None -> assert_failure "ADABASIC_A1A_CLI is not set"

let source name =
  match Sys.getenv_opt ("ADABASIC_A1A_" ^ String.uppercase_ascii name) with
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
  let out = Filename.temp_file "adabasic-a1a-" ".stdout" in
  let err = Filename.temp_file "adabasic-a1a-" ".stderr" in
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

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

let field name text =
  let prefix = name ^ "=" in
  match
    List.find_opt
      (fun item ->
        String.length item >= String.length prefix
        && String.sub item 0 (String.length prefix) = prefix)
      (String.split_on_char ' '
         (String.map (fun c -> if c = '\n' then ' ' else c) (String.trim text)))
  with
  | Some item -> String.sub item (String.length prefix) (String.length item - String.length prefix)
  | None -> assert_failure ("missing field " ^ name ^ " in " ^ text)

let check_args path validator policy =
  ["contract"; "check"; path; "--validator"; validator] @ policy

let explain_args path validator policy =
  ["contract"; "explain"; path; "--validator"; validator] @ policy

let erase_location_suffix line =
  let length = String.length line in
  match String.rindex_opt line '[' with
  | Some start
    when start > 0 && start + 4 <= length && length > 0
         && line.[length - 1] = ']'
         && String.sub line start 4 = "[at " ->
      String.sub line 0 (start - 1)
  | _ -> line

let span_erased_core_render contract =
  Cabol_adabasic.Basic_core_explain.render contract
  |> String.split_on_char '\n'
  |> List.map erase_location_suffix
  |> String.concat "\n"

let checked_signature ~filename source =
  match Cabol_adabasic.Basic_check.check_source ~filename source with
  | Ok contract -> span_erased_core_render contract
  | Error error -> assert_failure (Cabol_adabasic.Syntax.error_to_string error)

let format_round_trip path source_text =
  let status, stdout, stderr = run ["contract"; "format"; path] in
  assert_equal ~msg:stderr 0 status;
  assert_equal "" stderr;
  assert_bool "format has one final newline"
    (String.length stdout > 0 && stdout.[String.length stdout - 1] = '\n');
  let formatted = String.sub stdout 0 (String.length stdout - 1) in
  let program =
    match Cabol_adabasic.Syntax_parser.parse ~filename:path formatted with
    | Ok program -> program
    | Error error -> assert_failure (Cabol_adabasic.Syntax_parser.error_to_string error)
  in
  assert_equal formatted (Cabol_adabasic.Syntax_format.format program);
  assert_equal (checked_signature ~filename:path source_text)
    (checked_signature ~filename:path formatted)

let test_format_round_trip_and_idempotence _ =
  List.iter
    (fun path -> format_round_trip path (read path))
    [vesting_source; authorize_source; recovery_source];
  with_temp_dir "adabasic-a1a-format " (fun directory ->
    let path = Filename.concat directory "mixed.abas" in
    let text =
      "cOnTrAcT fC01vEsTiNg\n"
      ^ "tArGeT cArDaNo.pLuTuSv3\n"
      ^ "tYpE Signers AS LIST OF PaymentKeyHash MAX 8\n"
      ^ "vAlIdAtOr cLaIm sPeNdInG\n"
      ^ "pArAmEtEr TxSigners AS Signers\n"
      ^ "pArAmEtEr Beneficiary AS PaymentKeyHash\n"
      ^ "pArAmEtEr TxValidityLower AS PosixTime\n"
      ^ "pArAmEtEr Deadline AS PosixTime\n"
      ^ "rEqUiRe signer_present(TxSigners, Beneficiary)\n"
      ^ "rEqUiRe validity_starts_at_or_after(TxValidityLower, Deadline)\n"
      ^ "aCcEpT\nEND VALIDATOR\nEND CONTRACT\n"
    in
    write path text;
    format_round_trip path text;
    let before = Array.to_list (Sys.readdir directory) in
    let first = run ~cwd:directory ["contract"; "format"; path] in
    assert_equal first (run ~cwd:directory ["contract"; "format"; path]);
    let parallel =
      List.init 4 (fun _ ->
        Domain.spawn (fun () -> run ~cwd:directory ["contract"; "format"; path]))
      |> List.map Domain.join
    in
    List.iter (fun result -> assert_equal first result) parallel;
    assert_equal before (Array.to_list (Sys.readdir directory)))

let test_format_rejects_program_and_diagnostics _ =
  with_temp_dir "adabasic-a1a-format-errors " (fun directory ->
    let program = Filename.concat directory "legacy.abas" in
    write program "PROGRAM P\nACCEPT\n";
    let status, stdout, stderr = run ["contract"; "format"; program] in
    assert_equal 1 status;
    assert_equal "" stdout;
    assert_equal
      ("[ABAS-CLI-LEGACY-RETIRE] adabasic contract format requires canonical "
       ^ "CONTRACT input; legacy PROGRAM is archived under "
       ^ "examples/adabasic/legacy/\n")
      stderr;
    let malformed = Filename.concat directory "malformed.abas" in
    write malformed
      "CONTRACT Fc01Vesting\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nACCEPT\n";
    let status, stdout, stderr = run ["contract"; "format"; malformed] in
    assert_equal 1 status;
    assert_equal "" stdout;
    assert_bool "format preserves located filename and position"
      (contains stderr (malformed ^ ":4:"));
    let status, stdout, stderr = run ["contract"; "format"; malformed; "extra"] in
    assert_equal 1 status;
    assert_equal "" stdout;
    assert_equal "[ABAS-CLI-CONTRACT-POSITIONAL] contract format accepts exactly one source FILE.abas\n" stderr;
    let status, stdout, stderr = run ["contract"; "format"; malformed; "--emit-flat"] in
    assert_equal 1 status;
    assert_equal "" stdout;
    assert_equal "[ABAS-CLI-CONTRACT-FLAG] unknown flag \"--emit-flat\"\n" stderr)

let test_explain_retained_provenance_and_selected_body _ =
  let cases =
    [ ("Vesting", vesting_source, ["--beneficiary-hex"; one; "--deadline"; "100"],
       "Claim", "Beneficiary", "Authorize");
      ("Authorize", authorize_source,
       ["--signer-a-hex"; one; "--signer-b-hex"; two; "--signer-c-hex"; three],
       "Authorize", "SignerA", "Claim");
      ("Claim", recovery_source,
       ["--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10"],
       "Claim", "MinimumPaid", "Cancel");
      ("Cancel", recovery_source, ["--custodian-hex"; ff],
       "Cancel", "Custodian", "Claim") ]
  in
  List.iter
    (fun (requested, path, policy, actual, selected_name, absent_name) ->
      let check_status, check_stdout, check_stderr =
        run (check_args path requested policy)
      in
      assert_equal ~msg:check_stderr 0 check_status;
      let explain_status, explain_stdout, explain_stderr =
        run (explain_args path requested policy)
      in
      assert_equal ~msg:explain_stderr 0 explain_status;
      assert_bool ("result=" ^ field "result" explain_stdout)
        (field "result" explain_stdout = "Explained");
      List.iter
        (fun name ->
          let expected = field name check_stdout in
          let actual = field name explain_stdout in
          assert_bool
            (name ^ " expected=" ^ expected ^ " actual=" ^ actual)
            (expected = actual))
        ["validator"; "build_fingerprint"; "policy_identity";
         "source_filename_hex"; "source_content"];
      assert_equal
        (Digest.to_hex (Digest.string (read path)))
        (field "source_content_digest" explain_stdout);
      assert_bool ("residual_mode=" ^ field "residual_mode" explain_stdout)
        (field "residual_mode" explain_stdout = "Residual");
      assert_bool ("validator=" ^ field "validator" explain_stdout)
        (field "validator" explain_stdout = actual);
      let selected_present = contains explain_stdout selected_name in
      let absent_present = contains explain_stdout ("VALIDATOR " ^ absent_name) in
      assert_bool
        (Printf.sprintf "selected=%s present=%b absent=%s present=%b"
           selected_name selected_present absent_name absent_present)
        selected_present;
      assert_bool
        (Printf.sprintf "unselected=%s present=%b" absent_name absent_present)
        (not absent_present))
    cases;
  with_temp_dir "adabasic-a1a-explain-variant " (fun directory ->
    let path = Filename.concat directory "variant.abas" in
    let original_source = read vesting_source in
    let variant_source = String.uppercase_ascii original_source in
    let original_digest = Digest.to_hex (Digest.string original_source) in
    let variant_digest = Digest.to_hex (Digest.string variant_source) in
    assert_equal (String.length original_source) (String.length variant_source);
    assert_bool "uppercase FC01 variant changes the source bytes"
      (original_source <> variant_source);
    assert_bool "uppercase FC01 variant changes the source digest"
      (original_digest <> variant_digest);
    write path variant_source;
    let status, stdout, stderr =
      run (explain_args path "Vesting" ["--beneficiary-hex"; one; "--deadline"; "100"])
    in
    assert_equal ~msg:stderr 0 status;
    assert_equal "Explained" (field "result" stdout);
    assert_equal "CLAIM" (field "validator" stdout);
    assert_equal variant_digest (field "source_content_digest" stdout))

let test_explain_errors_no_writes_and_determinism _ =
  with_temp_dir "adabasic-a1a-explain " (fun directory ->
    let source_path = Filename.concat directory "recovery.abas" in
    write source_path (read recovery_source);
    write (Filename.concat directory "sentinel") "keep";
    let args = explain_args source_path "Cancel" ["--custodian-hex"; ff] in
    let first = run ~cwd:directory args in
    let first_status, _, _ = first in
    assert_equal 0 first_status;
    let results = List.init 4 (fun _ -> Domain.spawn (fun () -> run ~cwd:directory args))
                  |> List.map Domain.join in
    List.iter (fun result -> assert_equal first result) results;
    assert_equal ["recovery.abas"; "sentinel"]
      (Sys.readdir directory |> Array.to_list |> List.sort String.compare);
    let expect_error args code message =
      let status, stdout, stderr = run args in
      assert_equal 1 status;
      assert_equal "" stdout;
      assert_equal (Printf.sprintf "[%s] %s\n" code message) stderr
    in
    expect_error (explain_args source_path "Cancel" ["--custodian-hex"; ff; "-o"; "x.uplc"])
      "ABAS-CLI-CONTRACT-OUTPUT" "-o is only valid with contract compile";
    expect_error (explain_args source_path "Cancel" ["--custodian-hex"; ff;
      "--tx-signer-hex"; one])
      "ABAS-CLI-CONTRACT-LIVE-FLAG" "live-context flags are only valid with contract eval";
    expect_error (explain_args source_path "Cancel" ["--custodian-hex"; ff;
      "--beneficiary-hex"; one])
      "ABAS-CLI-CONTRACT-CROSS-VALIDATOR"
      "--beneficiary-hex, --deadline, and --minimum are only valid with --validator Claim";
    expect_error (explain_args source_path "Cancel" [])
      "ABAS-CLI-CONTRACT-MISSING" "--custodian-hex is required";
    expect_error (explain_args source_path "Cancel" ["--custodian-hex"; "bad"])
      "ABAS-CLI-CONTRACT-HEX"
      "--custodian-hex must contain exactly 56 hexadecimal characters (28 bytes)";
    expect_error (explain_args source_path "Unknown" [])
      "ABAS-CLI-CONTRACT-VALIDATOR"
      "source has no Unknown validator (found Claim, Cancel)";
    let malformed = Filename.concat directory "type-error.abas" in
    write malformed
      ("CONTRACT Fc01Vesting\nTARGET Cardano.PlutusV3\n"
      ^ "TYPE Signers AS LIST OF PaymentKeyHash MAX 8\n"
      ^ "VALIDATOR Claim SPENDING\n"
      ^ "PARAMETER TxSigners AS Signers\n"
      ^ "PARAMETER Beneficiary AS PaymentKeyHash\n"
      ^ "PARAMETER TxValidityLower AS PosixTime\n"
      ^ "PARAMETER Deadline AS PosixTime\n"
      ^ "REQUIRE SIGNER_PRESENT(TxSigners, Deadline)\n"
      ^ "ACCEPT\nEND VALIDATOR\nEND CONTRACT\n");
    let status, stdout, stderr =
      run (explain_args malformed "Vesting" ["--beneficiary-hex"; one; "--deadline"; "100"])
    in
    assert_equal 1 status;
    assert_equal "" stdout;
    assert_bool "explain type error retains location"
      (contains stderr (malformed ^ ":9:"));
    let malformed_syntax = Filename.concat directory "syntax-error.abas" in
    write malformed_syntax
      ("CONTRACT Fc01Vesting\nTARGET Cardano.PlutusV3\n"
       ^ "VALIDATOR Claim SPENDING\nACCEPT\n");
    let status, stdout, stderr =
      run (explain_args malformed_syntax "Vesting"
             ["--beneficiary-hex"; one; "--deadline"; "100"])
    in
    assert_equal 1 status;
    assert_equal "" stdout;
    assert_bool "explain syntax error retains location"
      (contains stderr (malformed_syntax ^ ":4:")))

(* Lane 50 (A1): the three documented identity model files each have a
   working CLI route. Plain [compile] of these factory-shape files refuses
   with the exact [contract compile --validator ...] command to run (never
   the body lowering confusion), and [--validator Claim] on the single-Claim
   FC01 file redirects to the Vesting overlay (never the FC05-envelope
   misfire). TxSigners binds from the script context — no signer flag. *)

let contract_stem path =
  if Filename.check_suffix path ".abas" then Filename.chop_suffix path ".abas"
  else path

let vesting_redirect_expected path =
  Printf.sprintf
    "[ABAS-CLI-CONTRACT-VALIDATOR] source validator 'Claim' is a \
     single-validator file, not the FC05 factory envelope (Claim then \
     Cancel); compile it with: adabasic contract compile --validator Vesting \
     %s -o %s --beneficiary-hex <56-hex> --deadline <n> \
     (TxSigners binds from the script context)\n"
    (Filename.quote path)
    (Filename.quote (contract_stem path ^ ".Vesting.uplc"))

let test_plain_compile_names_contract_route _ =
  with_temp_dir "adabasic-a1a-plain-route-" (fun directory ->
      let output = Filename.concat directory "plain.uplc" in
      let check ~label path expected =
        let status, stdout, stderr = run [ "compile"; path; "-o"; output ] in
        assert_equal ~msg:(label ^ ": status") 1 status;
        assert_equal ~msg:(label ^ ": stdout") "" stdout;
        assert_equal ~msg:(label ^ ": exact refusal") expected stderr;
        assert_bool (label ^ ": refusal writes no artifact")
          (not (Sys.file_exists output))
      in
      let stem name = contract_stem name in
      check ~label:"vesting" vesting_source
        (Printf.sprintf
           "%s:4:1: error: [ABAS-LOWER] [ABAS-E2401] plain `compile` binds no \
            validator policy; validator `Claim` carries PARAMETER bindings \
            for the contract route\n\
            note: adabasic contract compile --validator Vesting %s -o %s \
            --beneficiary-hex <56-hex> --deadline <n>\n\
            note: TxSigners binds from the script context at eval; no signer \
            flag is needed at compile time\n"
           vesting_source (Filename.quote vesting_source)
           (Filename.quote (stem vesting_source ^ ".Vesting.uplc")));
      check ~label:"recovery" recovery_source
        (Printf.sprintf
           "%s:3:1: error: [ABAS-LOWER] [ABAS-E2401] plain `compile` compiles \
            one validator; contract `RecoveryVault` declares 2 validators \
            (Claim, Cancel): compile one with the contract route\n\
            note: adabasic contract compile --validator Claim %s -o %s \
            --beneficiary-hex <56-hex> --deadline <n> --minimum <n>\n\
            note: adabasic contract compile --validator Cancel %s -o %s \
            --custodian-hex <56-hex>\n"
           recovery_source (Filename.quote recovery_source)
           (Filename.quote (stem recovery_source ^ ".Claim.uplc"))
           (Filename.quote recovery_source)
           (Filename.quote (stem recovery_source ^ ".Cancel.uplc")));
      check ~label:"multisig" authorize_source
        (Printf.sprintf
           "%s:3:1: error: [ABAS-LOWER] [ABAS-E2401] plain `compile` binds no \
            validator policy; validator `Authorize` carries PARAMETER \
            bindings for the contract route\n\
            note: adabasic contract compile --validator Authorize %s -o %s \
            --signer-a-hex <56-hex> --signer-b-hex <56-hex> --signer-c-hex \
            <56-hex>\n"
           authorize_source (Filename.quote authorize_source)
           (Filename.quote (stem authorize_source ^ ".Authorize.uplc"))))

let test_vesting_claim_selects_vesting_overlay _ =
  with_temp_dir "adabasic-a1a-vesting-redirect-" (fun directory ->
      let output = Filename.concat directory "vesting.uplc" in
      let expected = vesting_redirect_expected vesting_source in
      List.iter
        (fun (label, flags) ->
          let status, stdout, stderr =
            run
              ([ "contract"; "compile"; "--validator"; "Claim"; vesting_source;
                 "-o"; output ]
              @ flags)
          in
          assert_equal ~msg:(label ^ ": status") 1 status;
          assert_equal ~msg:(label ^ ": stdout") "" stdout;
          assert_equal ~msg:(label ^ ": exact redirect") expected stderr)
        [ ("no flags", []);
          ("beneficiary only", [ "--beneficiary-hex"; one ]);
          ("beneficiary and deadline",
           [ "--beneficiary-hex"; one; "--deadline"; "100" ]);
          ("full factory flags",
           [ "--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10" ])
        ];
      (* The frozen two-validator envelope keeps the factory Claim route. *)
      let status, stdout, _ =
        run
          [ "contract"; "compile"; "--validator"; "Claim"; recovery_source;
            "-o"; output; "--beneficiary-hex"; one; "--deadline"; "100";
            "--minimum"; "10" ]
      in
      assert_equal ~msg:"recovery Claim factory route: status" 0 status;
      assert_bool "recovery Claim factory route: validator=Claim"
        (contains stdout "validator=Claim"))

let test_identity_contract_routes_compile _ =
  with_temp_dir "adabasic-a1a-identity-compile-" (fun directory ->
      let compile ~label path validator flags expected_validator =
        let output = Filename.concat directory (label ^ ".uplc") in
        let status, stdout, stderr =
          run
            ([ "contract"; "compile"; "--validator"; validator; path; "-o";
               output ]
            @ flags)
        in
        assert_equal ~msg:(label ^ ": status, stderr=" ^ stderr) 0 status;
        assert_bool
          (label ^ ": selects " ^ expected_validator)
          (contains stdout ("validator=" ^ expected_validator));
        assert_bool (label ^ ": writes pretty UPLC")
          (Sys.file_exists output)
      in
      compile ~label:"vesting" vesting_source "Vesting"
        [ "--beneficiary-hex"; one; "--deadline"; "100" ] "Claim";
      compile ~label:"recovery-claim" recovery_source "Claim"
        [ "--beneficiary-hex"; one; "--deadline"; "100"; "--minimum"; "10" ]
        "Claim";
      compile ~label:"recovery-cancel" recovery_source "Cancel"
        [ "--custodian-hex"; ff ] "Cancel";
      compile ~label:"multisig" authorize_source "Authorize"
        [ "--signer-a-hex"; one; "--signer-b-hex"; two; "--signer-c-hex";
          three ]
        "Authorize")

let suite =
  "a1a-contract-tools" >::: [
    "format-round-trip-and-idempotence" >:: test_format_round_trip_and_idempotence;
    "format-rejects-program-and-diagnostics" >:: test_format_rejects_program_and_diagnostics;
    "explain-retained-provenance-and-selected-body"
      >:: test_explain_retained_provenance_and_selected_body;
    "explain-errors-no-writes-and-determinism"
      >:: test_explain_errors_no_writes_and_determinism;
    "plain-compile-names-contract-route" >:: test_plain_compile_names_contract_route;
    "vesting-claim-selects-vesting-overlay"
      >:: test_vesting_claim_selects_vesting_overlay;
    "identity-contract-routes-compile" >:: test_identity_contract_routes_compile;
  ]

let () = run_test_tt_main suite

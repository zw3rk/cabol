(** GEN-1: AdaBasic is a general language. Public compile lowers enrolled
    signer REQUIRE from source structure, not from a four-product enum.

    − CONTRACT AnyName / VALIDATOR Main / CONST or literal signer REQUIRE /
      ACCEPT compiles via [compile_source] to artifacts, not ABAS-E2401
      and not a vault factory.
    − compile-contract --validator Steal on a Main source is a missing
      validator, not "must be Vesting, Claim, Cancel, or Authorize".
    + existing identity Claim/Cancel example names still compile.
    + --beneficiary-hex must match a source CONST/literal when both exist. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference

let signer_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let other_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0c"

let decode_hex hex =
  assert_bool ("expected 56-hex, got " ^ hex) (String.length hex = 56);
  Bytes.to_string
    (Bytes.init 28 (fun i ->
         Char.chr (int_of_string ("0x" ^ String.sub hex (2 * i) 2))))

let signer_bytes = decode_hex signer_hex

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let diagnostic_text outcome =
  String.concat "; " (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let closed_enum_story =
  "must be Vesting, Claim, Cancel, or Authorize"

let any_name_const_source =
  String.concat "\n"
    [ "CONTRACT AnyName";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ signer_hex ^ "\")";
      "REQUIRE TRANSACTION_SIGNED_BY(Ben)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let any_name_literal_source =
  String.concat "\n"
    [ "CONTRACT AnyName";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"" ^ signer_hex ^ "\"))";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let assert_public_artifacts ~label ~filename source =
  let outcome = Canonical.compile_source ~filename source in
  let text = diagnostic_text outcome in
  assert_bool (label ^ ": must not be ABAS-E2401: " ^ text)
    (not (contains ~needle:"ABAS-E2401" text));
  assert_bool (label ^ ": must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text));
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool (label ^ ": compiled UPLC is non-empty")
        (String.length arts.Arts.uplc_text > 0);
      assert_bool (label ^ ": UPLC is not a RecoveryVault factory")
        (not (contains ~needle:"RecoveryVault-fc05" arts.Arts.uplc_text));
      arts
  | _ ->
      assert_failure (label ^ ": expected compile artifacts; diags=[" ^ text ^ "]")

let test_anyname_const_compile_source _ =
  let arts =
    assert_public_artifacts ~label:"CONST signer" ~filename:"anyname-const.abas"
      any_name_const_source
  in
  let ctx_ok =
    Canonical.eval_context_data
      { Canonical.eval_signatories = [ signer_bytes ]; eval_validity_lower = 0 }
  in
  let ctx_bad =
    Canonical.eval_context_data
      { Canonical.eval_signatories = [ decode_hex other_hex ];
        eval_validity_lower = 0 }
  in
  assert_bool "CONST signer accepts the stated key"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx_ok));
  assert_bool "CONST signer rejects a different key"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx_bad))

let test_anyname_literal_compile_source _ =
  ignore
    (assert_public_artifacts ~label:"literal signer"
       ~filename:"anyname-literal.abas" any_name_literal_source)

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

let cli = required "ADABASIC_GEN1_CLI"
let recovery_source = required "ADABASIC_GEN1_RECOVERY"

let read path = In_channel.with_open_bin path In_channel.input_all

let run_cli args =
  let stdout_path = Filename.temp_file "adabasic-gen1-" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-gen1-" ".stderr" in
  let command =
    String.concat " " (List.map Filename.quote (cli :: args))
    ^ " >" ^ Filename.quote stdout_path ^ " 2>" ^ Filename.quote stderr_path
  in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove stdout_path with Sys_error _ -> ());
      (try Sys.remove stderr_path with Sys_error _ -> ()))
    (fun () ->
      let status = Sys.command command in
      status, read stdout_path, read stderr_path)

let write_source text =
  let path = Filename.temp_file "adabasic-gen1-source-" ".abas" in
  Out_channel.with_open_bin path (fun channel -> output_string channel text);
  path

let output_path () =
  let path = Filename.temp_file "adabasic-gen1-" ".uplc" in
  Sys.remove path;
  path

let cleanup_output path =
  let stem = Filename.chop_suffix path ".uplc" in
  List.iter
    (fun file -> try Sys.remove file with Sys_error _ -> ())
    [ path; stem ^ ".compact.uplc"; path ^ ".map" ]

let with_source text f =
  let source = write_source text in
  Fun.protect ~finally:(fun () -> try Sys.remove source with Sys_error _ -> ())
    (fun () -> f source)

let with_output f =
  let output = output_path () in
  Fun.protect ~finally:(fun () -> cleanup_output output) (fun () -> f output)

let test_compile_contract_main_selects_source_name _ =
  with_source any_name_const_source (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli
              [ "compile-contract"; source; "--validator"; "Main"; "-o"; output ]
          in
          assert_equal ~msg:("Main compile stderr: " ^ stderr) 0 status;
          assert_bool ("Main compile wrote pretty: " ^ stdout)
            (Sys.file_exists output);
          assert_bool "Main compile wrote compact"
            (Sys.file_exists (Filename.chop_suffix output ".uplc" ^ ".compact.uplc"));
          assert_bool "Main compile wrote map" (Sys.file_exists (output ^ ".map"));
          let pretty = read output in
          assert_bool "Main artifact is not a vault factory"
            (not (contains ~needle:"RecoveryVault-fc05" pretty));
          assert_bool "Main artifact is not ABAS-E2401"
            (not (contains ~needle:"ABAS-E2401" (stdout ^ stderr)))))

let test_compile_contract_main_is_case_insensitive _ =
  with_source any_name_const_source (fun source ->
      with_output (fun output ->
          let status, _, stderr =
            run_cli
              [ "compile-contract"; source; "--validator"; "main"; "-o"; output ]
          in
          assert_equal ~msg:("main (lowercase) stderr: " ^ stderr) 0 status;
          assert_bool "lowercase --validator main wrote artifacts"
            (Sys.file_exists output)))

let test_compile_contract_steal_is_missing_validator _ =
  with_source any_name_const_source (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli
              [ "compile-contract"; source; "--validator"; "Steal"; "-o"; output ]
          in
          let err = stdout ^ stderr in
          assert_bool ("Steal should fail: " ^ err) (status <> 0);
          assert_bool ("Steal names a missing validator: " ^ err)
            (contains ~needle:"source has no Steal validator" err
             || contains ~needle:"source has no Steal validator" (String.lowercase_ascii err)
             || contains ~needle:"no Steal validator" err);
          assert_bool ("Steal must not tell the four-product enum: " ^ err)
            (not (contains ~needle:closed_enum_story err));
          assert_bool "Steal left no pretty artifact" (not (Sys.file_exists output))))

let test_beneficiary_hex_must_match_source_const _ =
  with_source any_name_const_source (fun source ->
      with_output (fun output ->
          let status, _, stderr =
            run_cli
              [ "compile-contract"; source; "--validator"; "Main";
                "--beneficiary-hex"; signer_hex; "-o"; output ]
          in
          assert_equal ~msg:("matching CONST stderr: " ^ stderr) 0 status;
          let pretty = read output in
          assert_bool "matching CONST still compiles from source"
            (String.length pretty > 0));
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli
              [ "compile-contract"; source; "--validator"; "Main";
                "--beneficiary-hex"; other_hex; "-o"; output ]
          in
          let err = stdout ^ stderr in
          assert_bool ("mismatched CONST should fail: " ^ err) (status <> 0);
          assert_bool ("mismatch names beneficiary-hex: " ^ err)
            (contains ~needle:"--beneficiary-hex" err);
          assert_bool "mismatch left no pretty artifact"
            (not (Sys.file_exists output))))

let test_identity_claim_and_cancel_still_compile _ =
  let beneficiary = String.make 56 '1' in
  let custodian = String.make 56 'f' in
  with_output (fun output ->
      let status, _, stderr =
        run_cli
          [ "compile-contract"; recovery_source; "--validator"; "Claim";
            "--beneficiary-hex"; beneficiary; "--deadline"; "100";
            "--minimum"; "10"; "-o"; output ]
      in
      assert_equal ~msg:("identity Claim stderr: " ^ stderr) 0 status;
      assert_bool "identity Claim wrote artifacts" (Sys.file_exists output));
  with_output (fun output ->
      let status, _, stderr =
        run_cli
          [ "compile-contract"; recovery_source; "--validator"; "Cancel";
            "--custodian-hex"; custodian; "-o"; output ]
      in
      assert_equal ~msg:("identity Cancel stderr: " ^ stderr) 0 status;
      assert_bool "identity Cancel wrote artifacts" (Sys.file_exists output))

let suite =
  "gen1-source-validator-names"
  >::: [ "anyname CONST compile_source" >:: test_anyname_const_compile_source;
         "anyname literal compile_source" >:: test_anyname_literal_compile_source;
         "compile-contract --validator Main" >:: test_compile_contract_main_selects_source_name;
         "compile-contract --validator main" >:: test_compile_contract_main_is_case_insensitive;
         "compile-contract --validator Steal" >:: test_compile_contract_steal_is_missing_validator;
         "beneficiary-hex matches source CONST" >:: test_beneficiary_hex_must_match_source_const;
         "identity Claim/Cancel still compile" >:: test_identity_claim_and_cancel_still_compile ]

let () = run_test_tt_main suite

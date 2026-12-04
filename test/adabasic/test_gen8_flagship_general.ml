(** GEN-8: AdaBasic CLI [compile FILE -o] is the product owner.

    − CLI [compile FILE -o] of a GEN-1 CONST signer CONTRACT emits UPLC;
      eval accepts the stated key and rejects another. compile-contract is
      not required.
    + compile-contract [--validator Main -o] without factory flags still
      works (GEN-4).
    + library [compile_source] of the same CONST signer still works.
    − compile-contract [--validator Claim] on a Main source is a missing
      validator, not a factory-enum lecture.
    + GEN-7 CERTIFYING ACCEPT still compiles via the library.
    − CLI compile of garbage source exits nonzero and writes no UPLC. *)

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

let closed_enum_story = "must be Vesting, Claim, Cancel, or Authorize"

let diagnostic_text outcome =
  String.concat "; " (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let gen1_const_signer_source =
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

let certifying_accept_source =
  String.concat "\n"
    [ "CONTRACT AnyCert";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main CERTIFYING";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let garbage_source = "%%% this is not an AdaBasic CONTRACT\n"

let assert_not_factory ~label text =
  assert_bool (label ^ ": must not be ABAS-E2401: " ^ text)
    (not (contains ~needle:"ABAS-E2401" text));
  assert_bool (label ^ ": must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text));
  assert_bool (label ^ ": must not lecture the four-product enum: " ^ text)
    (not (contains ~needle:closed_enum_story text))

let assert_public_artifacts ~label ~filename source =
  let outcome = Canonical.compile_source ~filename source in
  let text = diagnostic_text outcome in
  assert_not_factory ~label text;
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool (label ^ ": compiled UPLC is non-empty")
        (String.length arts.Arts.uplc_text > 0);
      assert_bool (label ^ ": UPLC is not a RecoveryVault factory")
        (not (contains ~needle:"RecoveryVault-fc05" arts.Arts.uplc_text));
      arts
  | _ ->
      assert_failure (label ^ ": expected compile artifacts; diags=[" ^ text ^ "]")

let eval_ctx ~signatories ~validity_lower =
  Canonical.eval_context_data
    { Canonical.eval_signatories = signatories; eval_validity_lower = validity_lower }

let assert_signer_eval ~label arts =
  let ctx_ok = eval_ctx ~signatories:[ signer_bytes ] ~validity_lower:0 in
  let ctx_bad =
    eval_ctx ~signatories:[ decode_hex other_hex ] ~validity_lower:0
  in
  assert_bool (label ^ " accepts the stated key")
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx_ok));
  assert_bool (label ^ " rejects a different key")
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx_bad))

let with_final_newline text =
  if text = "" || text.[String.length text - 1] <> '\n' then text ^ "\n" else text

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

let cli = required "ADABASIC_GEN8_CLI"

let read path = In_channel.with_open_bin path In_channel.input_all

let run_cli args =
  let stdout_path = Filename.temp_file "adabasic-gen8-" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-gen8-" ".stderr" in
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
  let path = Filename.temp_file "adabasic-gen8-source-" ".abas" in
  Out_channel.with_open_bin path (fun channel -> output_string channel text);
  path

let output_path () =
  let path = Filename.temp_file "adabasic-gen8-" ".uplc" in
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

let test_cli_compile_file_const_signer_eval_keys _ =
  with_source gen1_const_signer_source (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli [ "compile"; source; "-o"; output ]
          in
          let err = stdout ^ stderr in
          assert_equal ~msg:("compile FILE stderr: " ^ stderr) 0 status;
          assert_not_factory ~label:"CLI compile FILE" err;
          assert_bool ("compile FILE wrote pretty: " ^ stdout)
            (Sys.file_exists output);
          let pretty = read output in
          assert_bool "compile FILE artifact is non-empty"
            (String.length pretty > 0);
          assert_bool "compile FILE artifact is not a vault factory"
            (not (contains ~needle:"RecoveryVault-fc05" pretty));
          let arts =
            assert_public_artifacts ~label:"CLI compile FILE vs compile_source"
              ~filename:source gen1_const_signer_source
          in
          assert_equal ~msg:"CLI compile FILE UPLC matches compile_source"
            (with_final_newline arts.Arts.uplc_text) (with_final_newline pretty);
          assert_signer_eval ~label:"CLI compile FILE CONST signer" arts))

let test_compile_contract_main_without_factory_flags _ =
  with_source gen1_const_signer_source (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli
              [ "compile-contract"; source; "--validator"; "Main"; "-o"; output ]
          in
          let err = stdout ^ stderr in
          assert_equal ~msg:("Main compile-contract stderr: " ^ stderr) 0 status;
          assert_bool ("Main compile-contract must not demand factory flags: " ^ err)
            (not (contains ~needle:"--beneficiary-hex is required" err)
             && not (contains ~needle:"--deadline is required" err)
             && not (contains ~needle:"--minimum is required" err)
             && not (contains ~needle:"--custodian-hex is required" err));
          assert_not_factory ~label:"compile-contract --validator Main" err;
          assert_bool ("Main compile-contract wrote pretty: " ^ stdout)
            (Sys.file_exists output);
          assert_bool "Main compile-contract wrote compact"
            (Sys.file_exists (Filename.chop_suffix output ".uplc" ^ ".compact.uplc"));
          assert_bool "Main compile-contract wrote map"
            (Sys.file_exists (output ^ ".map"));
          let pretty = read output in
          assert_bool "Main artifact is non-empty" (String.length pretty > 0);
          assert_bool "Main artifact is not a vault factory"
            (not (contains ~needle:"RecoveryVault-fc05" pretty))))

let test_library_compile_source_still_works _ =
  let arts =
    assert_public_artifacts ~label:"library compile_source CONST signer"
      ~filename:"anyname-const.abas" gen1_const_signer_source
  in
  assert_signer_eval ~label:"library compile_source CONST signer" arts

let test_compile_contract_claim_on_main_is_missing_validator _ =
  with_source gen1_const_signer_source (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli
              [ "compile-contract"; source; "--validator"; "Claim"; "-o"; output ]
          in
          let err = stdout ^ stderr in
          assert_bool ("Claim on Main should fail: " ^ err) (status <> 0);
          assert_bool ("Claim on Main names a missing validator: " ^ err)
            (contains ~needle:"source has no Claim validator" err);
          assert_bool ("Claim on Main must not lecture factory flags: " ^ err)
            (not (contains ~needle:"--beneficiary-hex is required" err)
             && not (contains ~needle:"--deadline is required" err)
             && not (contains ~needle:"--minimum is required" err));
          assert_bool ("Claim on Main must not tell the four-product enum: " ^ err)
            (not (contains ~needle:closed_enum_story err));
          assert_bool "Claim on Main left no pretty artifact"
            (not (Sys.file_exists output))))

let test_gen7_certifying_accept_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-7 CERTIFYING ACCEPT"
      ~filename:"anycert.abas" certifying_accept_source
  in
  assert_bool "GEN-7 CERTIFYING ACCEPT UPLC is non-empty"
    (String.length arts.Arts.uplc_text > 0)

let test_cli_compile_garbage_exits_nonzero _ =
  with_source garbage_source (fun source ->
      with_output (fun output ->
          let status, stdout, stderr =
            run_cli [ "compile"; source; "-o"; output ]
          in
          let err = stdout ^ stderr in
          assert_bool ("garbage compile must exit nonzero: " ^ err) (status <> 0);
          assert_bool "garbage compile left no pretty artifact"
            (not (Sys.file_exists output))))

let suite =
  "gen8-flagship-general"
  >::: [ "CLI compile FILE -o CONST signer eval keys"
         >:: test_cli_compile_file_const_signer_eval_keys;
         "compile-contract --validator Main without factory flags"
         >:: test_compile_contract_main_without_factory_flags;
         "library compile_source CONST signer still works"
         >:: test_library_compile_source_still_works;
         "compile-contract --validator Claim on Main is missing validator"
         >:: test_compile_contract_claim_on_main_is_missing_validator;
         "GEN-7 CERTIFYING ACCEPT still compiles via library"
         >:: test_gen7_certifying_accept_still_compiles;
         "CLI compile of garbage source exit nonzero"
         >:: test_cli_compile_garbage_exits_nonzero ]

let () = run_test_tt_main suite

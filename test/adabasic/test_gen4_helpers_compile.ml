(** GEN-4: AdaBasic non-recursive FUNCTION helpers on the public CONTRACT
    compile path. A REQUIRE Call of a helper whose RETURN is an enrolled
    primitive must inline; compile-contract must not demand factory flags
    when the source already states the policy.

    − FUNCTION Signed + REQUIRE Signed(CONST) compiles via [compile_source];
      eval accepts the stated key and rejects another.
    + compile-contract --validator Main -o OUT.uplc with only -o (no
      --beneficiary-hex / --deadline / …) emits UPLC.
    + GEN-1 AnyName CONST signer without FUNCTION still compiles.
    + GEN-3 IF TRANSACTION_SIGNED_BY still compiles.
    − recursive FUNCTION / RETURN Item > 0 fail-closes; they must not
      host-fold to always-accept. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Surface = Cabol_adabasic.Surface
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

let function_signed_source =
  String.concat "\n"
    [ "CONTRACT AnyFn";
      "TARGET Cardano.PlutusV3";
      "FUNCTION Signed(Who AS PaymentKeyHash) AS Boolean";
      "  RETURN TRANSACTION_SIGNED_BY(Who)";
      "END FUNCTION";
      "VALIDATOR Main SPENDING";
      "CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ signer_hex ^ "\")";
      "REQUIRE Signed(Ben)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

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

let gen3_if_signer_source =
  String.concat "\n"
    [ "CONTRACT AnyIf";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ signer_hex ^ "\")";
      "IF TRANSACTION_SIGNED_BY(Ben) THEN";
      "  ACCEPT";
      "ELSE";
      "  REJECT \"unsigned\"";
      "END IF";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let recursive_function_source =
  String.concat "\n"
    [ "CONTRACT AnyLoop";
      "TARGET Cardano.PlutusV3";
      "FUNCTION Loop(Who AS PaymentKeyHash) AS Boolean";
      "  RETURN Loop(Who)";
      "END FUNCTION";
      "VALIDATOR Main SPENDING";
      "CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ signer_hex ^ "\")";
      "REQUIRE Loop(Ben)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let host_compare_return_source =
  String.concat "\n"
    [ "CONTRACT AnyHostFn";
      "TARGET Cardano.PlutusV3";
      "FUNCTION Positive(Item AS Integer) AS Boolean";
      "  RETURN Item > 0";
      "END FUNCTION";
      "VALIDATOR Main SPENDING";
      "REQUIRE Positive(1)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let assert_not_factory ~label text =
  assert_bool (label ^ ": must not be ABAS-E2401: " ^ text)
    (not (contains ~needle:"ABAS-E2401" text));
  assert_bool (label ^ ": must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text))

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

let test_function_signed_compile_source _ =
  let arts =
    assert_public_artifacts ~label:"FUNCTION Signed REQUIRE Signed(CONST)"
      ~filename:"anyfn.abas" function_signed_source
  in
  assert_signer_eval ~label:"FUNCTION Signed" arts

let test_function_signed_surface_parse_and_compile _ =
  let outcome = Surface.parse_and_compile function_signed_source in
  let text = diagnostic_text outcome in
  assert_not_factory ~label:"Surface.parse_and_compile FUNCTION Signed" text;
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool "Surface.parse_and_compile FUNCTION Signed wrote UPLC"
        (String.length arts.Arts.uplc_text > 0);
      assert_signer_eval ~label:"Surface.parse_and_compile FUNCTION Signed" arts
  | _ ->
      assert_failure
        ("Surface.parse_and_compile FUNCTION Signed expected artifacts; diags=["
         ^ text ^ "]")

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

let cli = required "ADABASIC_GEN4_CLI"

let read path = In_channel.with_open_bin path In_channel.input_all

let run_cli args =
  let stdout_path = Filename.temp_file "adabasic-gen4-" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-gen4-" ".stderr" in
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
  let path = Filename.temp_file "adabasic-gen4-source-" ".abas" in
  Out_channel.with_open_bin path (fun channel -> output_string channel text);
  path

let output_path () =
  let path = Filename.temp_file "adabasic-gen4-" ".uplc" in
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

let test_compile_contract_main_without_factory_flags _ =
  with_source function_signed_source (fun source ->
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
          assert_bool ("Main compile-contract wrote pretty: " ^ stdout)
            (Sys.file_exists output);
          assert_bool "Main compile-contract wrote compact"
            (Sys.file_exists (Filename.chop_suffix output ".uplc" ^ ".compact.uplc"));
          assert_bool "Main compile-contract wrote map"
            (Sys.file_exists (output ^ ".map"));
          let pretty = read output in
          assert_bool "Main artifact is non-empty" (String.length pretty > 0);
          assert_bool "Main artifact is not a vault factory"
            (not (contains ~needle:"RecoveryVault-fc05" pretty));
          assert_bool "Main artifact is not ABAS-E2401"
            (not (contains ~needle:"ABAS-E2401" err))))

let test_gen1_const_signer_without_function_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-1 CONST signer without FUNCTION"
      ~filename:"anyname-const.abas" gen1_const_signer_source
  in
  assert_signer_eval ~label:"GEN-1 CONST signer" arts

let test_gen3_if_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-3 IF TRANSACTION_SIGNED_BY"
      ~filename:"anyif.abas" gen3_if_signer_source
  in
  assert_signer_eval ~label:"GEN-3 IF" arts

let test_recursive_function_fail_closes _ =
  let outcome =
    Canonical.compile_source ~filename:"anyloop.abas" recursive_function_source
  in
  let text = diagnostic_text outcome in
  assert_bool
    ("recursive FUNCTION must not compile; diags=[" ^ text ^ "]")
    (outcome.Compile.artifacts = None
     || Diagnostic.has_error outcome.diagnostics);
  assert_bool ("recursive FUNCTION should name recursion: " ^ text)
    (contains ~needle:"ABAS-E2230" text
     || contains ~needle:"recursive" (String.lowercase_ascii text));
  assert_bool ("recursive FUNCTION must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text))

let test_return_item_gt_zero_fail_closes _ =
  let outcome =
    Canonical.compile_source ~filename:"anyhostfn.abas" host_compare_return_source
  in
  let text = diagnostic_text outcome in
  assert_bool
    ("RETURN Item > 0 must not compile; diags=[" ^ text ^ "]")
    (outcome.Compile.artifacts = None
     || Diagnostic.has_error outcome.diagnostics);
  (match outcome.Compile.artifacts with
   | None -> ()
   | Some arts ->
       assert_bool "RETURN Item > 0 must not host-fold to always-accept UPLC"
         (not
            (Eval.is_unit_success
               (Eval.evaluate_validator_with_data arts
                  (eval_ctx ~signatories:[] ~validity_lower:0)))));
  assert_bool ("RETURN Item > 0 must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text))

let suite =
  "gen4-helpers-compile"
  >::: [ "FUNCTION Signed REQUIRE Signed(CONST) compile_source"
         >:: test_function_signed_compile_source;
         "FUNCTION Signed Surface.parse_and_compile"
         >:: test_function_signed_surface_parse_and_compile;
         "compile-contract --validator Main without factory flags"
         >:: test_compile_contract_main_without_factory_flags;
         "GEN-1 AnyName CONST signer without FUNCTION still compiles"
         >:: test_gen1_const_signer_without_function_still_compiles;
         "GEN-3 IF TRANSACTION_SIGNED_BY still compiles"
         >:: test_gen3_if_still_compiles;
         "recursive FUNCTION fail-closes" >:: test_recursive_function_fail_closes;
         "RETURN Item > 0 fail-closes" >:: test_return_item_gt_zero_fail_closes ]

let () = run_test_tt_main suite

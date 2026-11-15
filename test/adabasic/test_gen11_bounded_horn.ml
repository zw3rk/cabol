(** GEN-11: AdaBasic FUNCTION (GEN-4/5) plus SHA2 in one CONTRACT.

    No Horn. A non-recursive helper that returns SHA2_256_EQ, or FUNCTION
    Signed plus a SHA2 REQUIRE in the same validator, must compose enrolled
    legs. Matching preimage accepts; wrong bytes reject. Extra unexplained
    REQUIRE and recursive FUNCTION fail-close. A tautology-like
    [REQUIRE 1 >= 1] must not become always-accept. Must not emit a
    vault/HTLC residual name. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Surface = Cabol_adabasic.Surface
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast

let signer_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let other_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0c"
let preimage = "secret"
let digest_hex =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"
let mint_policy = String.make 28 '\x02'

let decode_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex: " ^ hex)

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

let function_sha2_source =
  String.concat "\n"
    [ "CONTRACT AnyLock";
      "TARGET Cardano.PlutusV3";
      "FUNCTION Lock(Pre AS ByteString, Dig AS ByteString) AS Boolean";
      "  RETURN SHA2_256_EQ(Pre, Dig)";
      "END FUNCTION";
      "VALIDATOR Main SPENDING";
      "REQUIRE Lock(\"" ^ preimage ^ "\", \"" ^ digest_hex ^ "\")";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let function_sha2_const_source =
  String.concat "\n"
    [ "CONTRACT AnyLock";
      "TARGET Cardano.PlutusV3";
      "FUNCTION Lock(Pre AS ByteString, Dig AS ByteString) AS Boolean";
      "  RETURN SHA2_256_EQ(Pre, Dig)";
      "END FUNCTION";
      "VALIDATOR Main SPENDING";
      "CONST Pre AS ByteString = \"" ^ preimage ^ "\"";
      "CONST Dig AS ByteString = \"" ^ digest_hex ^ "\"";
      "REQUIRE Lock(Pre, Dig)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let signed_plus_sha2_source =
  String.concat "\n"
    [ "CONTRACT AnyLock";
      "TARGET Cardano.PlutusV3";
      "FUNCTION Signed(Who AS PaymentKeyHash) AS Boolean";
      "  RETURN TRANSACTION_SIGNED_BY(Who)";
      "END FUNCTION";
      "VALIDATOR Main SPENDING";
      "CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ signer_hex ^ "\")";
      "REQUIRE Signed(Ben)";
      "REQUIRE SHA2_256_EQ(\"" ^ preimage ^ "\", \"" ^ digest_hex ^ "\")";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let gen4_signed_source =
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

let gen5_nested_source =
  String.concat "\n"
    [ "CONTRACT AnyNest";
      "TARGET Cardano.PlutusV3";
      "FUNCTION G(Who AS PaymentKeyHash) AS Boolean";
      "  RETURN TRANSACTION_SIGNED_BY(Who)";
      "END FUNCTION";
      "FUNCTION F(Who AS PaymentKeyHash) AS Boolean";
      "  RETURN G(Who)";
      "END FUNCTION";
      "VALIDATOR Main SPENDING";
      "CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ signer_hex ^ "\")";
      "REQUIRE F(Ben)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let gen10_context_mint_source =
  String.concat "\n"
    [ "CONTRACT AnyMint";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS MINTING";
      "  REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "  ACCEPT";
      "END WITH";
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

let extra_ghost_source =
  String.concat "\n"
    [ "CONTRACT AnyLock";
      "TARGET Cardano.PlutusV3";
      "FUNCTION Lock(Pre AS ByteString, Dig AS ByteString) AS Boolean";
      "  RETURN SHA2_256_EQ(Pre, Dig)";
      "END FUNCTION";
      "VALIDATOR Main SPENDING";
      "REQUIRE Lock(\"" ^ preimage ^ "\", \"" ^ digest_hex ^ "\")";
      "REQUIRE 1 >= 1";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let tautology_source =
  String.concat "\n"
    [ "CONTRACT AnyTaut";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "REQUIRE 1 >= 1";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let assert_not_catalog ~label text =
  assert_bool (label ^ ": must not be ABAS-E2401: " ^ text)
    (not (contains ~needle:"ABAS-E2401" text));
  assert_bool (label ^ ": must not be ABAS-E2402: " ^ text)
    (not (contains ~needle:"ABAS-E2402" text));
  assert_bool (label ^ ": must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text));
  assert_bool (label ^ ": must not mention RecoveryVault: " ^ text)
    (not (contains ~needle:"RecoveryVault" text));
  assert_bool (label ^ ": must not mention FamilyHashlock: " ^ text)
    (not (contains ~needle:"FamilyHashlock" text));
  assert_bool (label ^ ": must not mention fc06 catalog: " ^ text)
    (not (contains ~needle:"fc06" (String.lowercase_ascii text)));
  assert_bool (label ^ ": must not mention HTLC: " ^ text)
    (not (contains ~needle:"HTLC" text));
  assert_bool (label ^ ": must not mention OneShot: " ^ text)
    (not (contains ~needle:"OneShot" text))

let assert_public_artifacts ~label ~filename source =
  let outcome = Canonical.compile_source ~filename source in
  let text = diagnostic_text outcome in
  assert_not_catalog ~label text;
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool (label ^ ": compiled UPLC is non-empty")
        (String.length arts.Arts.uplc_text > 0);
      assert_bool (label ^ ": UPLC is not a RecoveryVault factory")
        (not (contains ~needle:"RecoveryVault-fc05" arts.Arts.uplc_text));
      assert_bool (label ^ ": UPLC is not a FamilyHashlock residual")
        (not (contains ~needle:"FamilyHashlock" arts.Arts.uplc_text));
      arts
  | _ ->
      assert_failure (label ^ ": expected compile artifacts; diags=[" ^ text ^ "]")

let with_redeemer_bytes text = function
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; U.B (Bytes.of_string text); script_info ])
  | other -> other

let spending_ctx ?(signatories = []) ?(validity_lower = 0) () =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs:[ ("ben", 1) ]
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let minting_ctx ~entries =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
    ~input_refs:[]
    (Cabol_kernel.Sc_fixture.Minting
       {
         currency_symbol = mint_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let eval_ctx ~signatories ~validity_lower =
  Canonical.eval_context_data
    { Canonical.eval_signatories = signatories; eval_validity_lower = validity_lower }

let assert_hashlock_eval ~label arts =
  let ctx_ok = with_redeemer_bytes preimage (spending_ctx ()) in
  let ctx_bad = with_redeemer_bytes "wrong" (spending_ctx ()) in
  assert_bool (label ^ " matching preimage accepts")
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx_ok));
  assert_bool (label ^ " wrong bytes reject")
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx_bad))

let assert_signer_eval ~label arts =
  let ctx_ok = eval_ctx ~signatories:[ signer_bytes ] ~validity_lower:0 in
  let ctx_bad =
    eval_ctx ~signatories:[ decode_hex other_hex ] ~validity_lower:0
  in
  assert_bool (label ^ " accepts the stated key")
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx_ok));
  assert_bool (label ^ " rejects a different key")
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx_bad))

let assert_fail_closes ~label ~filename source =
  let outcome = Canonical.compile_source ~filename source in
  let text = diagnostic_text outcome in
  assert_bool
    (label ^ " must not compile; diags=[" ^ text ^ "]")
    (outcome.Compile.artifacts = None
     || Diagnostic.has_error outcome.diagnostics);
  assert_bool (label ^ " must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text));
  assert_bool (label ^ " must not mention FamilyHashlock: " ^ text)
    (not (contains ~needle:"FamilyHashlock" text));
  assert_bool (label ^ " must not mention fc06 catalog: " ^ text)
    (not (contains ~needle:"fc06" (String.lowercase_ascii text)));
  (match outcome.Compile.artifacts with
   | None -> ()
   | Some arts ->
       assert_bool (label ^ " UPLC is not a vault factory")
         (not (contains ~needle:"RecoveryVault-fc05" arts.Arts.uplc_text));
       assert_bool (label ^ " must not host-fold to always-accept")
         (not
            (Eval.is_unit_success
               (Eval.evaluate_validator_with_data arts (spending_ctx ())))));
  outcome, text

let test_function_sha2_compiles_and_evals _ =
  let arts =
    assert_public_artifacts ~label:"FUNCTION Lock RETURNS SHA2_256_EQ"
      ~filename:"anylock.abas" function_sha2_source
  in
  assert_hashlock_eval ~label:"FUNCTION Lock" arts

let test_function_sha2_surface_parse_and_compile _ =
  let outcome = Surface.parse_and_compile function_sha2_source in
  let text = diagnostic_text outcome in
  assert_not_catalog ~label:"Surface.parse_and_compile FUNCTION+SHA2" text;
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool "Surface.parse_and_compile FUNCTION+SHA2 wrote UPLC"
        (String.length arts.Arts.uplc_text > 0);
      assert_hashlock_eval ~label:"Surface.parse_and_compile FUNCTION+SHA2" arts
  | _ ->
      assert_failure
        ("Surface.parse_and_compile FUNCTION+SHA2 expected artifacts; diags=["
         ^ text ^ "]")

let test_function_sha2_const_args_compiles_and_evals _ =
  let arts =
    assert_public_artifacts ~label:"FUNCTION Lock CONST ByteString args"
      ~filename:"anylock-const.abas" function_sha2_const_source
  in
  assert_hashlock_eval ~label:"FUNCTION Lock CONST args" arts

let test_signed_plus_sha2_compiles_and_evals _ =
  let arts =
    assert_public_artifacts ~label:"FUNCTION Signed + REQUIRE SHA2_256_EQ"
      ~filename:"anylock-signed.abas" signed_plus_sha2_source
  in
  let ctx_ok =
    with_redeemer_bytes preimage
      (spending_ctx ~signatories:[ signer_bytes ] ())
  in
  let ctx_wrong_key =
    with_redeemer_bytes preimage
      (spending_ctx ~signatories:[ decode_hex other_hex ] ())
  in
  let ctx_wrong_preimage =
    with_redeemer_bytes "wrong" (spending_ctx ~signatories:[ signer_bytes ] ())
  in
  assert_bool "Signed+SHA2 accepts matching key and preimage"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx_ok));
  assert_bool "Signed+SHA2 rejects a different key"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx_wrong_key));
  assert_bool "Signed+SHA2 rejects wrong bytes"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts ctx_wrong_preimage))

let test_gen4_signed_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-4 Signed FUNCTION"
      ~filename:"anyfn.abas" gen4_signed_source
  in
  assert_signer_eval ~label:"GEN-4 Signed" arts

let test_gen5_nested_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-5 nested FUNCTION"
      ~filename:"anynest.abas" gen5_nested_source
  in
  assert_signer_eval ~label:"GEN-5 nested FUNCTION" arts

let test_gen10_context_mint_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-10 CONTEXT minting"
      ~filename:"anymint.abas" gen10_context_mint_source
  in
  let one_token = [ (mint_policy, [ ("token", 1) ]) ] in
  assert_bool "GEN-10 CONTEXT mint accepts a one-token mint"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (minting_ctx ~entries:one_token)));
  assert_bool "GEN-10 CONTEXT mint rejects an empty mint"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (minting_ctx ~entries:[])));
  assert_bool "GEN-10 CONTEXT mint rejects a spending context"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts (spending_ctx ())))

let test_recursive_function_fail_closes _ =
  let _outcome, text =
    assert_fail_closes ~label:"recursive FUNCTION" ~filename:"anyloop.abas"
      recursive_function_source
  in
  assert_bool ("recursive FUNCTION should name recursion: " ^ text)
    (contains ~needle:"ABAS-E2230" text
     || contains ~needle:"recursive" (String.lowercase_ascii text))

let test_extra_ghost_fail_closes _ =
  let _outcome, _text =
    assert_fail_closes ~label:"extra unexplained REQUIRE"
      ~filename:"anylock-ghost.abas" extra_ghost_source
  in
  ()

let test_tautology_must_not_always_accept _ =
  let _outcome, _text =
    assert_fail_closes ~label:"REQUIRE 1 >= 1 tautology"
      ~filename:"anytaut.abas" tautology_source
  in
  ()

let suite =
  "gen11-bounded-horn"
  >::: [ "FUNCTION Lock RETURNS SHA2_256_EQ compile_source and eval"
         >:: test_function_sha2_compiles_and_evals;
         "FUNCTION Lock Surface.parse_and_compile"
         >:: test_function_sha2_surface_parse_and_compile;
         "FUNCTION Lock CONST ByteString args compile and eval"
         >:: test_function_sha2_const_args_compiles_and_evals;
         "FUNCTION Signed + REQUIRE SHA2_256_EQ compiles and evals"
         >:: test_signed_plus_sha2_compiles_and_evals;
         "GEN-4 Signed FUNCTION still compiles"
         >:: test_gen4_signed_still_compiles;
         "GEN-5 nested FUNCTION still compiles"
         >:: test_gen5_nested_still_compiles;
         "GEN-10 CONTEXT minting still compiles"
         >:: test_gen10_context_mint_still_compiles;
         "recursive FUNCTION fail-closes" >:: test_recursive_function_fail_closes;
         "extra unexplained REQUIRE fail-closes"
         >:: test_extra_ghost_fail_closes;
         "REQUIRE 1 >= 1 must not become always-accept"
         >:: test_tautology_must_not_always_accept ]

let () = run_test_tt_main suite

(** GEN-6: AdaBasic structural SHA2_256_EQ without an FC06 catalog.

    − REQUIRE SHA2_256_EQ(preimage, 64-hex-digest) compiles via
      [compile_source] with no CONTEXT record; eval matching redeemer
      preimage vs wrong bytes.
    + GEN-5 mint-only MINTING still compiles.
    + GEN-1 CONST signer still compiles.
    − odd-length digest hex fail-closes; SPENDING + MINTS_EXACTLY_ONE
      still fail-closes. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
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

let hashlock_source =
  String.concat "\n"
    [ "CONTRACT AnyLock";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "REQUIRE SHA2_256_EQ(\"" ^ preimage ^ "\", \"" ^ digest_hex ^ "\")";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let odd_digest_source =
  String.concat "\n"
    [ "CONTRACT AnyLock";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "REQUIRE SHA2_256_EQ(\"" ^ preimage ^ "\", \"x\")";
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

let mint_only_source =
  String.concat "\n"
    [ "CONTRACT AnyMint";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main MINTING";
      "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let spending_mints_source =
  String.concat "\n"
    [ "CONTRACT AnySpendMint";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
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
  assert_bool (label ^ ": must not mention FamilyHashlock: " ^ text)
    (not (contains ~needle:"FamilyHashlock" text));
  assert_bool (label ^ ": must not mention fc06 catalog: " ^ text)
    (not (contains ~needle:"fc06" (String.lowercase_ascii text)))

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

let test_structural_sha2_compiles_and_evals _ =
  let arts =
    assert_public_artifacts ~label:"structural SHA2_256_EQ"
      ~filename:"anylock.abas" hashlock_source
  in
  let ctx_ok = with_redeemer_bytes preimage (spending_ctx ()) in
  let ctx_bad = with_redeemer_bytes "wrong" (spending_ctx ()) in
  assert_bool "matching redeemer preimage accepts"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx_ok));
  assert_bool "wrong redeemer preimage rejects"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx_bad))

let test_gen5_mint_only_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-5 mint-only MINTING"
      ~filename:"anymint.abas" mint_only_source
  in
  let one_token = [ (mint_policy, [ ("token", 1) ]) ] in
  assert_bool "mint-only accepts a one-token mint"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (minting_ctx ~entries:one_token)));
  assert_bool "mint-only rejects an empty mint"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (minting_ctx ~entries:[])))

let test_gen1_const_signer_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-1 CONST signer"
      ~filename:"anyname.abas" gen1_const_signer_source
  in
  let ctx_ok = eval_ctx ~signatories:[ signer_bytes ] ~validity_lower:0 in
  let ctx_bad =
    eval_ctx ~signatories:[ decode_hex other_hex ] ~validity_lower:0
  in
  assert_bool "CONST signer accepts the stated key"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx_ok));
  assert_bool "CONST signer rejects a different key"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx_bad))

let test_odd_hex_digest_fail_closes _ =
  let outcome =
    Canonical.compile_source ~filename:"anylock-bad.abas" odd_digest_source
  in
  let text = diagnostic_text outcome in
  assert_bool
    ("odd hex digest must not compile; diags=[" ^ text ^ "]")
    (outcome.Compile.artifacts = None
     || Diagnostic.has_error outcome.diagnostics);
  assert_bool ("odd hex digest should name hex or digest: " ^ text)
    (contains ~needle:"hex" (String.lowercase_ascii text)
     || contains ~needle:"digest" (String.lowercase_ascii text)
     || contains ~needle:"odd" (String.lowercase_ascii text));
  assert_bool ("odd hex digest must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text));
  assert_bool ("odd hex digest must not mention FamilyHashlock: " ^ text)
    (not (contains ~needle:"FamilyHashlock" text))

let test_spending_mints_exactly_one_fail_closes _ =
  let outcome =
    Canonical.compile_source ~filename:"anyspendmint.abas" spending_mints_source
  in
  let text = diagnostic_text outcome in
  assert_bool
    ("SPENDING + MINTS_EXACTLY_ONE must not compile; diags=[" ^ text ^ "]")
    (outcome.Compile.artifacts = None
     || Diagnostic.has_error outcome.diagnostics);
  assert_bool ("SPENDING + MINTS_EXACTLY_ONE must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text))

let suite =
  "gen6-hashlock"
  >::: [ "structural SHA2_256_EQ compile_source and eval"
         >:: test_structural_sha2_compiles_and_evals;
         "GEN-5 mint-only MINTING still compiles"
         >:: test_gen5_mint_only_still_compiles;
         "GEN-1 CONST signer still compiles"
         >:: test_gen1_const_signer_still_compiles;
         "odd hex digest fail-closes" >:: test_odd_hex_digest_fail_closes;
         "SPENDING + MINTS_EXACTLY_ONE fail-closes"
         >:: test_spending_mints_exactly_one_fail_closes ]

let () = run_test_tt_main suite

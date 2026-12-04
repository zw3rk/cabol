(** GEN-5: AdaBasic nested non-recursive FUNCTION helpers and mint-only
    MINTING without an FC04 catalog (no CONTEXT, no AUTHORITY_SPENT, no
    OneShot/Nft names).

    − FUNCTION G RETURNS TRANSACTION_SIGNED_BY; FUNCTION F RETURNS G(Who);
      REQUIRE F(CONST) compiles via [compile_source]; eval keys.
    + VALIDATOR Main MINTING + TRANSACTION_MINTS_EXACTLY_ONE compiles;
      not ABAS-E2402; not RecoveryVault.
    + GEN-4 single FUNCTION Signed(Ben) without nesting still compiles.
    − SPENDING + MINTS_EXACTLY_ONE fail-closes; recursive FUNCTION
      fail-closes. *)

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
let mint_policy = String.make 28 '\x02'

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let diagnostic_text outcome =
  String.concat "; " (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let nested_function_source =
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

let assert_not_factory ~label text =
  assert_bool (label ^ ": must not be ABAS-E2401: " ^ text)
    (not (contains ~needle:"ABAS-E2401" text));
  assert_bool (label ^ ": must not be ABAS-E2402: " ^ text)
    (not (contains ~needle:"ABAS-E2402" text));
  assert_bool (label ^ ": must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text));
  assert_bool (label ^ ": must not mention OneShot: " ^ text)
    (not (contains ~needle:"OneShot" text));
  assert_bool (label ^ ": must not mention Nft catalog: " ^ text)
    (not (contains ~needle:"Nft" text))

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

let spending_ctx () =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:[]
    ~validity_lower:0 ~output_addrs:[ ("ben", 1) ]
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let one_token = [ (mint_policy, [ ("token", 1) ]) ]

let test_nested_function_compile_source _ =
  let arts =
    assert_public_artifacts ~label:"FUNCTION F RETURNS G(Who)"
      ~filename:"anynest.abas" nested_function_source
  in
  assert_signer_eval ~label:"nested FUNCTION F/G" arts

let test_nested_function_surface_parse_and_compile _ =
  let outcome = Surface.parse_and_compile nested_function_source in
  let text = diagnostic_text outcome in
  assert_not_factory ~label:"Surface.parse_and_compile nested FUNCTION" text;
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool "Surface.parse_and_compile nested FUNCTION wrote UPLC"
        (String.length arts.Arts.uplc_text > 0);
      assert_signer_eval ~label:"Surface.parse_and_compile nested FUNCTION" arts
  | _ ->
      assert_failure
        ("Surface.parse_and_compile nested FUNCTION expected artifacts; diags=["
         ^ text ^ "]")

let test_mint_only_compile_source _ =
  let arts =
    assert_public_artifacts ~label:"mint-only MINTING"
      ~filename:"anymint.abas" mint_only_source
  in
  assert_bool "mint-only accepts a one-token mint"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (minting_ctx ~entries:one_token)));
  assert_bool "mint-only rejects an empty mint"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (minting_ctx ~entries:[])));
  assert_bool "mint-only rejects a spending context"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts (spending_ctx ())));
  assert_bool "mint-only UPLC is not a RecoveryVault factory"
    (not (contains ~needle:"RecoveryVault-fc05" arts.Arts.uplc_text))

let test_mint_only_surface_parse_and_compile _ =
  let outcome = Surface.parse_and_compile mint_only_source in
  let text = diagnostic_text outcome in
  assert_not_factory ~label:"Surface.parse_and_compile mint-only" text;
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool "Surface.parse_and_compile mint-only wrote UPLC"
        (String.length arts.Arts.uplc_text > 0);
      assert_bool "Surface.parse_and_compile mint-only accepts a one-token mint"
        (Eval.is_unit_success
           (Eval.evaluate_validator_with_data arts
              (minting_ctx ~entries:one_token)))
  | _ ->
      assert_failure
        ("Surface.parse_and_compile mint-only expected artifacts; diags=["
         ^ text ^ "]")

let test_gen4_signed_without_nesting_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-4 Signed(Ben) without nesting"
      ~filename:"anyfn.abas" gen4_signed_source
  in
  assert_signer_eval ~label:"GEN-4 Signed" arts

let test_gen3_if_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-3 IF TRANSACTION_SIGNED_BY"
      ~filename:"anyif.abas" gen3_if_signer_source
  in
  assert_signer_eval ~label:"GEN-3 IF" arts

let test_spending_mints_exactly_one_fail_closes _ =
  let outcome =
    Canonical.compile_source ~filename:"anyspendmint.abas" spending_mints_source
  in
  let text = diagnostic_text outcome in
  assert_bool
    ("SPENDING + MINTS_EXACTLY_ONE must not compile; diags=[" ^ text ^ "]")
    (outcome.Compile.artifacts = None
     || Diagnostic.has_error outcome.diagnostics);
  (match outcome.Compile.artifacts with
   | None -> ()
   | Some arts ->
       assert_bool
         "SPENDING + MINTS_EXACTLY_ONE must not emit a spending residual that ignores mint"
         (Eval.is_failure
            (Eval.evaluate_validator_with_data arts (spending_ctx ())));
       assert_bool "SPENDING + MINTS_EXACTLY_ONE UPLC is not a vault factory"
         (not (contains ~needle:"RecoveryVault-fc05" arts.Arts.uplc_text)));
  assert_bool ("SPENDING + MINTS_EXACTLY_ONE must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text))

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

let suite =
  "gen5-nested-mint"
  >::: [ "FUNCTION F RETURNS G(Who) compile_source"
         >:: test_nested_function_compile_source;
         "FUNCTION F RETURNS G(Who) Surface.parse_and_compile"
         >:: test_nested_function_surface_parse_and_compile;
         "mint-only MINTING compile_source" >:: test_mint_only_compile_source;
         "mint-only MINTING Surface.parse_and_compile"
         >:: test_mint_only_surface_parse_and_compile;
         "GEN-4 Signed(Ben) without nesting still compiles"
         >:: test_gen4_signed_without_nesting_still_compiles;
         "GEN-3 IF TRANSACTION_SIGNED_BY still compiles"
         >:: test_gen3_if_still_compiles;
         "SPENDING + MINTS_EXACTLY_ONE fail-closes"
         >:: test_spending_mints_exactly_one_fail_closes;
         "recursive FUNCTION fail-closes" >:: test_recursive_function_fail_closes ]

let () = run_test_tt_main suite

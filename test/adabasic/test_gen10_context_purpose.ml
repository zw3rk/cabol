(** GEN-10: AdaBasic CONTEXT minting of enrolled mint/authority legs, and
    CONTEXT hashlock + signer, without an FC04/FC06 catalog.

    − CONTEXT MINTING + TRANSACTION_MINTS_EXACTLY_ONE compiles via
      [compile_source]; not ABAS-E2402; not RecoveryVault. Eval matching
      mint accepts; spending / empty mint reject. Prefix CONST/DIM beside
      WITH … SCRIPT still compile.
    + GEN-5 structural mint-only still compiles.
    + CONTEXT AUTHORITY_SPENT + MINTS_EXACTLY_ONE compiles.
    + CONTEXT hashlock + signer compiles; eval matching redeemer+signer
      vs wrong bytes / wrong key.
    − empty CONTEXT minting ACCEPT stays E2402 (GEN-7); empty structural
      MINTING ACCEPT stays E2402.
    − SPENDING + MINTS_EXACTLY_ONE still fail-closes. *)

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
let authority_txid_hex = String.make 64 '1'
let mint_policy = String.make 28 '\x02'

let decode_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex: " ^ hex)

let signer_bytes = decode_hex signer_hex
let authority_txid = decode_hex authority_txid_hex

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let diagnostic_text outcome =
  String.concat "; " (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let context_mint_source =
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

let structural_mint_source =
  String.concat "\n"
    [ "CONTRACT AnyMint";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main MINTING";
      "REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let context_authority_mint_source =
  String.concat "\n"
    [ "CONTRACT AnyMintAuth";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS MINTING";
      "  CONST AuthorityTxId AS TxId = \"" ^ authority_txid_hex ^ "\"";
      "  CONST AuthorityIndex AS Integer = 0";
      "  REQUIRE TRANSACTION_AUTHORITY_SPENT(AuthorityTxId, AuthorityIndex)";
      "  REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "  ACCEPT";
      "END WITH";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let context_hashlock_signer_source =
  String.concat "\n"
    [ "CONTRACT AnyLock";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS SPENDING";
      "  CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ signer_hex ^ "\")";
      "  REQUIRE TRANSACTION_SIGNED_BY(Ben)";
      "  REQUIRE SHA2_256_EQ(\"" ^ preimage ^ "\", \"" ^ digest_hex ^ "\")";
      "  ACCEPT";
      "END WITH";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let empty_context_minting_accept_source =
  String.concat "\n"
    [ "CONTRACT ContextMint";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS MINTING";
      "  ACCEPT";
      "END WITH";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let empty_structural_minting_accept_source =
  String.concat "\n"
    [ "CONTRACT AnyMintEmpty";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main MINTING";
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

let context_spending_mints_source =
  String.concat "\n"
    [ "CONTRACT AnySpendMint";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS SPENDING";
      "  REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "  ACCEPT";
      "END WITH";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

(* CONTEXT plus a validator-level declaration beside WITH … SCRIPT. The
   enrolled mint REQUIRE still has to compile — not ABAS-E2402. *)
let context_mint_with_prefix_const_source =
  String.concat "\n"
    [ "CONTRACT AnyMintPrefix";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "CONST Note AS ByteString = \"mint\"";
      "WITH Ctx.SCRIPT AS MINTING";
      "  REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "  ACCEPT";
      "END WITH";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let context_mint_with_prefix_dim_source =
  String.concat "\n"
    [ "CONTRACT AnyMintDim";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main MINTING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "DIM Note AS Integer";
      "Note = 0";
      "WITH Ctx.SCRIPT AS MINTING";
      "  REQUIRE TRANSACTION_MINTS_EXACTLY_ONE()";
      "  ACCEPT";
      "END WITH";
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
  assert_bool (label ^ ": must not mention OneShot: " ^ text)
    (not (contains ~needle:"OneShot" text));
  assert_bool (label ^ ": must not mention Nft catalog: " ^ text)
    (not (contains ~needle:"Nft" text))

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

(* Lane 99 item 4 (DEBT-DEFECTS-3): the E2402-law refusal renders with
   the bare message under code ABAS-LOWER; the distinctive purpose text
   below is what pins the law. *)
(* The empty (CONTEXT-free) ACCEPT shape is refused by the check-side
   purpose arm and echoed exactly (code ABAS-E2402); the CONTEXT ACCEPT
   shape falls to the chain wrap (code ABAS-LOWER). Both carry the same
   bare purpose text. *)
let assert_e2402 ~label ~filename ?(code = "ABAS-LOWER") source =
  let outcome = Canonical.compile_source ~filename source in
  let text = diagnostic_text outcome in
  assert_bool (label ^ ": no artifacts; diags=[" ^ text ^ "]")
    (outcome.Compile.artifacts = None);
  assert_bool (label ^ ": must be " ^ code ^ ": " ^ text)
    (contains ~needle:code text);
  assert_bool (label ^ ": must name unsupported purpose lowering: " ^ text)
    (contains ~needle:"checked validator purpose has no supported AdaBasic lowering"
       text);
  assert_bool (label ^ ": must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text))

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
  (match outcome.Compile.artifacts with
   | None -> ()
   | Some arts ->
       assert_bool (label ^ " UPLC is not a vault factory")
         (not (contains ~needle:"RecoveryVault-fc05" arts.Arts.uplc_text)))

let with_redeemer_bytes text = function
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; U.B (Bytes.of_string text); script_info ])
  | other -> other

let spending_ctx ?(signatories = []) ?(validity_lower = 0) () =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs:[ ("ben", 1) ]
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let minting_ctx ?(input_refs = []) ~entries () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~mint:(Cabol_kernel.Sc_fixture.data_mint_value entries)
    ~input_refs
    (Cabol_kernel.Sc_fixture.Minting
       {
         currency_symbol = mint_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let one_token = [ (mint_policy, [ ("token", 1) ]) ]

let assert_mint_gate ~label arts =
  assert_bool (label ^ " accepts a one-token mint")
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts
          (minting_ctx ~entries:one_token ())));
  assert_bool (label ^ " rejects an empty mint")
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (minting_ctx ~entries:[] ())));
  assert_bool (label ^ " rejects a spending context")
    (Eval.is_failure (Eval.evaluate_validator_with_data arts (spending_ctx ())))

let test_context_minting_compiles_and_evals _ =
  let arts =
    assert_public_artifacts ~label:"CONTEXT MINTING + MINTS_EXACTLY_ONE"
      ~filename:"anymint.abas" context_mint_source
  in
  assert_mint_gate ~label:"CONTEXT mint-only" arts;
  assert_bool "CONTEXT mint-only UPLC is not a RecoveryVault factory"
    (not (contains ~needle:"RecoveryVault-fc05" arts.Arts.uplc_text))

let test_context_minting_surface_parse_and_compile _ =
  let outcome = Surface.parse_and_compile context_mint_source in
  let text = diagnostic_text outcome in
  assert_not_catalog ~label:"Surface.parse_and_compile CONTEXT mint-only" text;
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool "Surface.parse_and_compile CONTEXT mint-only wrote UPLC"
        (String.length arts.Arts.uplc_text > 0);
      assert_mint_gate
        ~label:"Surface.parse_and_compile CONTEXT mint-only" arts
  | _ ->
      assert_failure
        ("Surface.parse_and_compile CONTEXT mint-only expected artifacts; diags=["
         ^ text ^ "]")

let test_gen5_structural_mint_only_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-5 structural mint-only"
      ~filename:"anymint-structural.abas" structural_mint_source
  in
  assert_mint_gate ~label:"GEN-5 structural mint-only" arts

let test_context_authority_mint_compiles_and_evals _ =
  let arts =
    assert_public_artifacts
      ~label:"CONTEXT MINTING + AUTHORITY_SPENT + MINTS_EXACTLY_ONE"
      ~filename:"anymint-auth.abas" context_authority_mint_source
  in
  let matching =
    minting_ctx ~entries:one_token ~input_refs:[ (authority_txid, 0) ] ()
  in
  let missing_authority = minting_ctx ~entries:one_token ~input_refs:[] () in
  let empty_mint =
    minting_ctx ~entries:[] ~input_refs:[ (authority_txid, 0) ] ()
  in
  assert_bool "CONTEXT authority+mint accepts matching authority and one token"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts matching));
  assert_bool "CONTEXT authority+mint rejects a missing authority input"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts missing_authority));
  assert_bool "CONTEXT authority+mint rejects an empty mint"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts empty_mint));
  assert_bool "CONTEXT authority+mint rejects a spending context"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts (spending_ctx ())))

let test_context_hashlock_signer_compiles_and_evals _ =
  let arts =
    assert_public_artifacts ~label:"CONTEXT hashlock + signer"
      ~filename:"anylock.abas" context_hashlock_signer_source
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
  assert_bool "CONTEXT hashlock+signer accepts matching key and preimage"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx_ok));
  assert_bool "CONTEXT hashlock+signer rejects a different key"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx_wrong_key));
  assert_bool "CONTEXT hashlock+signer rejects a wrong preimage"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts ctx_wrong_preimage));
  assert_bool "CONTEXT hashlock+signer rejects a minting context"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (minting_ctx ~entries:[] ())))

let test_empty_context_minting_accept_stays_e2402 _ =
  assert_e2402 ~label:"CONTEXT minting ACCEPT with no mint REQUIRE"
    ~filename:"context-mint.abas" empty_context_minting_accept_source

let test_empty_structural_minting_accept_stays_e2402 _ =
  assert_e2402 ~label:"empty structural MINTING ACCEPT" ~code:"ABAS-E2402"
    ~filename:"anymint-empty.abas" empty_structural_minting_accept_source

let test_spending_mints_exactly_one_fail_closes _ =
  assert_fail_closes ~label:"SPENDING + MINTS_EXACTLY_ONE"
    ~filename:"anyspendmint.abas" spending_mints_source

let test_context_spending_mints_exactly_one_fail_closes _ =
  assert_fail_closes ~label:"CONTEXT SPENDING + MINTS_EXACTLY_ONE"
    ~filename:"anyspendmint-context.abas" context_spending_mints_source

let test_context_minting_with_prefix_const_compiles _ =
  let arts =
    assert_public_artifacts
      ~label:"CONTEXT MINTING with CONST beside WITH SCRIPT"
      ~filename:"anymint-prefix.abas" context_mint_with_prefix_const_source
  in
  assert_mint_gate ~label:"CONTEXT mint-only with prefix CONST" arts

let test_context_minting_with_prefix_dim_compiles _ =
  let arts =
    assert_public_artifacts
      ~label:"CONTEXT MINTING with DIM beside WITH SCRIPT"
      ~filename:"anymint-dim.abas" context_mint_with_prefix_dim_source
  in
  assert_mint_gate ~label:"CONTEXT mint-only with prefix DIM" arts

let suite =
  "gen10-context-purpose"
  >::: [ "CONTEXT MINTING + MINTS_EXACTLY_ONE compile_source and eval"
         >:: test_context_minting_compiles_and_evals;
         "CONTEXT MINTING Surface.parse_and_compile"
         >:: test_context_minting_surface_parse_and_compile;
         "GEN-5 structural mint-only still compiles"
         >:: test_gen5_structural_mint_only_still_compiles;
         "CONTEXT MINTING + AUTHORITY_SPENT compiles and evals"
         >:: test_context_authority_mint_compiles_and_evals;
         "CONTEXT hashlock + signer compiles and evals"
         >:: test_context_hashlock_signer_compiles_and_evals;
         "empty CONTEXT minting ACCEPT stays E2402"
         >:: test_empty_context_minting_accept_stays_e2402;
         "empty structural MINTING ACCEPT stays E2402"
         >:: test_empty_structural_minting_accept_stays_e2402;
         "SPENDING + MINTS_EXACTLY_ONE fail-closes"
         >:: test_spending_mints_exactly_one_fail_closes;
         "CONTEXT SPENDING + MINTS_EXACTLY_ONE fail-closes"
         >:: test_context_spending_mints_exactly_one_fail_closes;
         "CONTEXT MINTING with CONST beside WITH SCRIPT compiles"
         >:: test_context_minting_with_prefix_const_compiles;
         "CONTEXT MINTING with DIM beside WITH SCRIPT compiles"
         >:: test_context_minting_with_prefix_dim_compiles ]

let () = run_test_tt_main suite

(** GEN-7: AdaBasic purpose-gated ACCEPT without an FC00/FC* catalog.

    − VALIDATOR Main CERTIFYING + ACCEPT compiles via [compile_source];
      not ABAS-E2402; not RecoveryVault. Eval matching Certifying accepts;
      Spending rejects.
    + one more non-Spending purpose ACCEPT (PROPOSING; also REWARDING and
      VOTING) compiles and purpose-gates.
    + GEN-5 mint-only MINTING + TRANSACTION_MINTS_EXACTLY_ONE still compiles.
    + SPENDING + ACCEPT (no REQUIRE) keeps the existing structural accept.
    − CONTEXT minting ACCEPT with no mint REQUIRE still E2402; empty
      MINTING ACCEPT without a mint REQUIRE still E2402. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Surface = Cabol_adabasic.Surface
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module Fx = Cabol_kernel.Sc_fixture
module SC = Cabol_kernel.Script_context
module U = Cabol_uplc.Uplc_ast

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

let accept_source ~name ~purpose =
  String.concat "\n"
    [ "CONTRACT " ^ name;
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main " ^ purpose;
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

let context_minting_accept_source =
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

let assert_not_catalog ~label text =
  assert_bool (label ^ ": must not be ABAS-E2401: " ^ text)
    (not (contains ~needle:"ABAS-E2401" text));
  assert_bool (label ^ ": must not be ABAS-E2402: " ^ text)
    (not (contains ~needle:"ABAS-E2402" text));
  assert_bool (label ^ ": must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text));
  assert_bool (label ^ ": must not mention fc00 catalog: " ^ text)
    (not (contains ~needle:"fc00" (String.lowercase_ascii text)));
  assert_bool (label ^ ": must not mention RecoveryVault: " ^ text)
    (not (contains ~needle:"RecoveryVault" text))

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

let spending_ctx () =
  Fx.to_script_context_data ~signatories:[] ~validity_lower:0
    ~output_addrs:[ ("ben", 1) ] (Fx.c01_accept_fixture ())

let minting_ctx ~entries =
  Fx.to_script_context_data
    ~mint:(Fx.data_mint_value entries)
    ~input_refs:[]
    (Fx.Minting
       {
         currency_symbol = mint_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let dummy_credential =
  U.Constr (Z.zero, [ U.B (Bytes.of_string (String.make 28 'c')) ])

let dummy_tx_cert = U.Constr (Z.zero, [ dummy_credential ])

let dummy_voter = U.Constr (Z.zero, [ dummy_credential ])

(* Lane 48r3 B3: the shared payload gate proves ledger ProposalProcedure
   shapes on GEN-7 too: Constr 0 [deposit:int, Credential,
   GovernanceAction]. A short proposal is not ledger-buildable and must
   reject. *)
let dummy_gov_action = U.Constr (Z.of_int 6, [])

let dummy_proposal =
  U.Constr (Z.zero, [ U.I Z.zero; dummy_credential; dummy_gov_action ])

let script_info_of_purpose purpose =
  let tag = SC.script_info_tag purpose in
  match purpose with
  | SC.Rewarding -> U.Constr (Z.of_int tag, [ dummy_credential ])
  | SC.Certifying ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_tx_cert ])
  | SC.Voting -> U.Constr (Z.of_int tag, [ dummy_voter ])
  | SC.Proposing ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_proposal ])
  | SC.Spending | SC.Minting ->
      assert_failure "GEN-7 fixtures do not rebuild Spending/Minting ScriptInfo"

let with_script_info script_info = function
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext Constr [txinfo; redeemer; ScriptInfo]"

let purpose_ctx purpose =
  with_script_info (script_info_of_purpose purpose) (spending_ctx ())

let assert_purpose_gate ~label arts expected =
  assert_bool (label ^ " accepts the matching purpose")
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (purpose_ctx expected)));
  assert_bool (label ^ " rejects a Spending context")
    (Eval.is_failure (Eval.evaluate_validator_with_data arts (spending_ctx ())));
  assert_bool (label ^ " rejects a Minting context")
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (minting_ctx ~entries:[])))

let test_certifying_accept_compiles_and_gates _ =
  let source = accept_source ~name:"AnyCert" ~purpose:"CERTIFYING" in
  let arts =
    assert_public_artifacts ~label:"CERTIFYING ACCEPT"
      ~filename:"anycert.abas" source
  in
  assert_purpose_gate ~label:"CERTIFYING ACCEPT" arts SC.Certifying

let test_certifying_accept_surface_parse_and_compile _ =
  let source = accept_source ~name:"AnyCert" ~purpose:"CERTIFYING" in
  let outcome = Surface.parse_and_compile source in
  let text = diagnostic_text outcome in
  assert_not_catalog ~label:"Surface.parse_and_compile CERTIFYING ACCEPT" text;
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool "Surface.parse_and_compile CERTIFYING ACCEPT wrote UPLC"
        (String.length arts.Arts.uplc_text > 0);
      assert_purpose_gate
        ~label:"Surface.parse_and_compile CERTIFYING ACCEPT" arts
        SC.Certifying
  | _ ->
      assert_failure
        ("Surface.parse_and_compile CERTIFYING ACCEPT expected artifacts; diags=["
         ^ text ^ "]")

let test_proposing_accept_compiles_and_gates _ =
  let source = accept_source ~name:"AnyPropose" ~purpose:"PROPOSING" in
  let arts =
    assert_public_artifacts ~label:"PROPOSING ACCEPT"
      ~filename:"anypropose.abas" source
  in
  assert_purpose_gate ~label:"PROPOSING ACCEPT" arts SC.Proposing

let is_error_term arts ctx =
  match Eval.evaluate_validator_with_data arts ctx with
  | Eval.Failure "error term" -> true
  | _ -> false

let test_proposing_accept_rejects_malformed_payload _ =
  let source = accept_source ~name:"AnyPropose" ~purpose:"PROPOSING" in
  let arts =
    assert_public_artifacts ~label:"PROPOSING ACCEPT malformed payload"
      ~filename:"anypropose-bad.abas" source
  in
  let short_proposal_ctx =
    with_script_info
      (U.Constr
         ( Z.of_int (SC.script_info_tag SC.Proposing),
           [ U.I Z.zero; dummy_credential ] ))
      (spending_ctx ())
  in
  assert_bool "PROPOSING ACCEPT ends a short proposal in the error term"
    (is_error_term arts short_proposal_ctx);
  let nonconstr_si_ctx = with_script_info (U.I Z.zero) (spending_ctx ()) in
  assert_bool
    "PROPOSING ACCEPT ends a non-constructor ScriptInfo in the error term"
    (is_error_term arts nonconstr_si_ctx)

let test_rewarding_and_voting_accept_compile_and_gate _ =
  List.iter
    (fun (token, purpose) ->
      let source = accept_source ~name:("Any" ^ token) ~purpose:token in
      let arts =
        assert_public_artifacts ~label:(token ^ " ACCEPT")
          ~filename:("any" ^ String.lowercase_ascii token ^ ".abas")
          source
      in
      assert_purpose_gate ~label:(token ^ " ACCEPT") arts purpose)
    [ ("REWARDING", SC.Rewarding); ("VOTING", SC.Voting) ]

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
       (Eval.evaluate_validator_with_data arts (minting_ctx ~entries:[])));
  assert_bool "mint-only rejects a spending context"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts (spending_ctx ())))

let test_spending_accept_keeps_structural_gate _ =
  let source = accept_source ~name:"AnySpend" ~purpose:"SPENDING" in
  let arts =
    assert_public_artifacts ~label:"SPENDING ACCEPT"
      ~filename:"anyspend.abas" source
  in
  assert_bool "SPENDING ACCEPT accepts a Spending context"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (spending_ctx ())));
  assert_bool "SPENDING ACCEPT rejects a Certifying context"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (purpose_ctx SC.Certifying)));
  assert_bool "SPENDING ACCEPT rejects a Minting context"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (minting_ctx ~entries:[])))

let test_empty_minting_accept_stays_e2402 _ =
  assert_e2402 ~label:"empty MINTING ACCEPT" ~code:"ABAS-E2402"
    ~filename:"anymint-empty.abas"
    (accept_source ~name:"AnyMintEmpty" ~purpose:"MINTING")

let test_context_minting_accept_stays_e2402 _ =
  assert_e2402 ~label:"CONTEXT minting ACCEPT with no mint REQUIRE"
    ~filename:"context-mint.abas" context_minting_accept_source

let suite =
  "gen7-purposes"
  >::: [ "CERTIFYING ACCEPT compile_source and eval purpose gate"
         >:: test_certifying_accept_compiles_and_gates;
         "CERTIFYING ACCEPT Surface.parse_and_compile"
         >:: test_certifying_accept_surface_parse_and_compile;
         "PROPOSING ACCEPT compiles and purpose-gates"
         >:: test_proposing_accept_compiles_and_gates;
         "REWARDING and VOTING ACCEPT compile and purpose-gate"
         >:: test_rewarding_and_voting_accept_compile_and_gate;
         "PROPOSING ACCEPT rejects malformed payload with the error term"
         >:: test_proposing_accept_rejects_malformed_payload;
         "GEN-5 mint-only MINTING still compiles"
         >:: test_gen5_mint_only_still_compiles;
         "SPENDING ACCEPT keeps structural purpose gate"
         >:: test_spending_accept_keeps_structural_gate;
         "empty MINTING ACCEPT stays E2402"
         >:: test_empty_minting_accept_stays_e2402;
         "CONTEXT minting ACCEPT with no mint REQUIRE stays E2402"
         >:: test_context_minting_accept_stays_e2402 ]

let () = run_test_tt_main suite

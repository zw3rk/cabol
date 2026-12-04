(** GEN-2: AdaBasic spending datum layout comes from TYPE … AS RECORD field
    order, not from English vault names or the residual DATUM TYPE scanner.

    − CONTRACT AnyBox / TYPE Box Owner, Unlock / WITH DATUM AS Box /
      TRANSACTION_SIGNED_BY(Owner) compiles via [compile_source] to artifacts,
      not ABAS-E2401, not a RecoveryVault factory, and not residual_sc_surface
      KEYHASH=0 TIME=1. Eval Constr 0 [ownerBytes; unlockInt] as Spending
      Just-datum: matching signer + validity_lower >= unlock accepts; wrong
      signer / early time rejects.
    + existing TYPE VaultDatum AS RECORD four-field CONTEXT still compiles.
    − unknown field Nope in REQUIRE still errors; the message names Nope, not
      "vault beneficiary". *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Surface = Cabol_adabasic.Surface
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

let owner_bytes = String.make 28 'O'
let other_bytes = String.make 28 'X'
let unlock_posix = 5_000

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let diagnostic_text outcome =
  String.concat "; " (List.map Diagnostic.to_string outcome.Compile.diagnostics)

let box_source =
  String.concat "\n"
    [ "CONTRACT AnyBox";
      "TARGET Cardano.PlutusV3";
      "TYPE Box AS RECORD";
      "  Owner AS PaymentKeyHash";
      "  Unlock AS PosixTime";
      "END TYPE";
      "VALIDATOR Main SPENDING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS SPENDING";
      "  WITH DATUM AS Box";
      "    REQUIRE TRANSACTION_SIGNED_BY(Owner)";
      "    REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Unlock)";
      "    ACCEPT";
      "  END WITH";
      "END WITH";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let vault_source =
  String.concat "\n"
    [ "CONTRACT AnyVault";
      "TARGET Cardano.PlutusV3";
      "TYPE Claim AS CONSTR 0 ()";
      "TYPE Cancel AS CONSTR 1 ()";
      "TYPE VaultDatum AS RECORD";
      "  beneficiary AS PaymentKeyHash";
      "  custodian AS PaymentKeyHash";
      "  deadline AS PosixTime";
      "  minimum AS Lovelace";
      "END TYPE";
      "VALIDATOR Main SPENDING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS SPENDING";
      "  WITH DATUM AS VaultDatum";
      "    MATCH Ctx.REDEEMER";
      "      WHEN AS Claim";
      "        REQUIRE TRANSACTION_SIGNED_BY(beneficiary)";
      "        REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(deadline)";
      "        REQUIRE VALUE_PAID_TO_AT_LEAST(beneficiary, minimum)";
      "        ACCEPT";
      "      WHEN AS Cancel";
      "        REQUIRE TRANSACTION_SIGNED_BY(custodian)";
      "        ACCEPT";
      "      WHEN OTHER";
      "        REJECT \"unknown vault action\"";
      "    END MATCH";
      "  END WITH";
      "END WITH";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let nope_source =
  String.concat "\n"
    [ "CONTRACT AnyBox";
      "TARGET Cardano.PlutusV3";
      "TYPE Box AS RECORD";
      "  Owner AS PaymentKeyHash";
      "  Unlock AS PosixTime";
      "END TYPE";
      "VALIDATOR Main SPENDING";
      "CONTEXT Ctx AS SCRIPTCONTEXT";
      "WITH Ctx.SCRIPT AS SPENDING";
      "  WITH DATUM AS Box";
      "    REQUIRE TRANSACTION_SIGNED_BY(Nope)";
      "    ACCEPT";
      "  END WITH";
      "END WITH";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let assert_not_datum_type_scanner ~label text =
  assert_bool (label ^ ": must not be ABAS-E2401: " ^ text)
    (not (contains ~needle:"ABAS-E2401" text));
  assert_bool (label ^ ": must not be a RecoveryVault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text));
  assert_bool (label ^ ": must not tell a vault beneficiary story: " ^ text)
    (not (contains ~needle:"vault beneficiary" text));
  assert_bool
    (label ^ ": must not be residual DATUM TYPE KEYHASH=0 TIME=1: " ^ text)
    (not (contains ~needle:"adabasic-datum-vesting" text)
     && not (contains ~needle:"DATUM TYPE" text)
     && not (contains ~needle:"KEYHASH=0" text))

let assert_public_artifacts ~label ~filename source =
  let outcome = Canonical.compile_source ~filename source in
  let text = diagnostic_text outcome in
  assert_not_datum_type_scanner ~label text;
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool (label ^ ": compiled UPLC is non-empty")
        (String.length arts.Arts.uplc_text > 0);
      assert_bool (label ^ ": UPLC is not a RecoveryVault factory")
        (not (contains ~needle:"RecoveryVault-fc05" arts.Arts.uplc_text));
      assert_bool (label ^ ": UPLC is not the DATUM TYPE vesting scanner")
        (not (contains ~needle:"adabasic-datum-vesting" arts.Arts.uplc_text));
      assert_bool (label ^ ": UPLC must not bake the test owner")
        (not (contains ~needle:"4f4f4f4f" arts.Arts.uplc_text));
      arts
  | _ ->
      assert_failure (label ^ ": expected compile artifacts; diags=[" ^ text ^ "]")

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)
let just_datum datum = data_constr P.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let with_script_info script_info = function
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let spending_context ~datum ~signatories ~validity_lower =
  let base =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      ~validity_lower
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "gen2-box-tx";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = 0;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "" })
  in
  with_script_info (spending_script_info datum) base

let box_datum ~owner ~unlock =
  data_constr 0 [ U.B (Bytes.of_string owner); data_i unlock ]

let box_context ~owner ~unlock ~signatories ~validity_lower =
  spending_context
    ~datum:(box_datum ~owner ~unlock)
    ~signatories ~validity_lower

let test_box_owner_unlock_compile_source _ =
  let arts =
    assert_public_artifacts ~label:"Box Owner/Unlock"
      ~filename:"anybox.abas" box_source
  in
  let matching =
    box_context ~owner:owner_bytes ~unlock:unlock_posix
      ~signatories:[ owner_bytes ] ~validity_lower:unlock_posix
  in
  let wrong_signer =
    box_context ~owner:owner_bytes ~unlock:unlock_posix
      ~signatories:[ other_bytes ] ~validity_lower:unlock_posix
  in
  let early =
    box_context ~owner:owner_bytes ~unlock:unlock_posix
      ~signatories:[ owner_bytes ] ~validity_lower:(unlock_posix - 1)
  in
  assert_bool "Owner signs at Unlock: accept"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts matching));
  assert_bool "wrong signer rejects"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts wrong_signer));
  assert_bool "validity_lower before Unlock rejects"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts early))

let test_box_surface_parse_and_compile _ =
  let outcome = Surface.parse_and_compile box_source in
  let text = diagnostic_text outcome in
  assert_not_datum_type_scanner ~label:"Surface.parse_and_compile Box" text;
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool "Surface.parse_and_compile Box wrote UPLC"
        (String.length arts.Arts.uplc_text > 0)
  | _ ->
      assert_failure
        ("Surface.parse_and_compile Box expected artifacts; diags=[" ^ text ^ "]")

let test_vault_datum_four_field_still_compiles _ =
  ignore
    (assert_public_artifacts ~label:"VaultDatum four-field"
       ~filename:"anyvault.abas" vault_source)

let test_unknown_field_nope_names_source_field _ =
  let outcome = Canonical.compile_source ~filename:"nope.abas" nope_source in
  let text = diagnostic_text outcome in
  assert_bool ("Nope must not compile: " ^ text)
    (outcome.Compile.artifacts = None || Diagnostic.has_error outcome.diagnostics);
  assert_bool ("Nope diagnostic names Nope: " ^ text)
    (contains ~needle:"Nope" text);
  assert_bool ("Nope must not tell a vault beneficiary story: " ^ text)
    (not (contains ~needle:"vault beneficiary" text));
  assert_bool ("Nope must not be residual DATUM TYPE scanner: " ^ text)
    (not (contains ~needle:"adabasic-datum-vesting" text)
     && not (contains ~needle:"DATUM TYPE" text))

let suite =
  "gen2-datum-records"
  >::: [ "Box Owner/Unlock compile_source eval Constr 0"
         >:: test_box_owner_unlock_compile_source;
         "Box Owner/Unlock Surface.parse_and_compile"
         >:: test_box_surface_parse_and_compile;
         "VaultDatum four-field CONTEXT still compiles"
         >:: test_vault_datum_four_field_still_compiles;
         "unknown field Nope names Nope, not vault beneficiary"
         >:: test_unknown_field_nope_names_source_field ]

let () = run_test_tt_main suite

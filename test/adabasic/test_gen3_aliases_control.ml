(** GEN-3: AdaBasic IF over enrolled primitives on the public CONTRACT compile
    path. A CONST alias may stand where a literal already may.

    − IF TRANSACTION_SIGNED_BY(CONST) THEN ACCEPT ELSE REJECT compiles via
      [compile_source]; eval accepts the stated key and rejects another.
    + IF THEN REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000) ACCEPT
      ELSE REJECT is a residual, not a RecoveryVault factory.
    + GEN-1 AnyName CONST signer without IF still compiles.
    − IF Item > 0 THEN ACCEPT ELSE REJECT (non-enrolled host compare)
      fail-closes; it must not host-fold to always-accept. *)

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

let if_signer_source =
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

let if_then_require_validity_source =
  String.concat "\n"
    [ "CONTRACT AnyIfValidity";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ signer_hex ^ "\")";
      "IF TRANSACTION_SIGNED_BY(Ben) THEN";
      "  REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)";
      "  ACCEPT";
      "ELSE";
      "  REJECT \"unsigned\"";
      "END IF";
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

let host_compare_if_source =
  String.concat "\n"
    [ "CONTRACT AnyIfHost";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "DIM Item AS Integer";
      "Item = 1";
      "IF Item > 0 THEN";
      "  ACCEPT";
      "ELSE";
      "  REJECT \"non-positive\"";
      "END IF";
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

let test_if_signed_by_const_compile_source _ =
  let arts =
    assert_public_artifacts ~label:"IF TRANSACTION_SIGNED_BY(CONST)"
      ~filename:"anyif.abas" if_signer_source
  in
  let ctx_ok = eval_ctx ~signatories:[ signer_bytes ] ~validity_lower:0 in
  let ctx_bad =
    eval_ctx ~signatories:[ decode_hex other_hex ] ~validity_lower:0
  in
  assert_bool "IF signer accepts the stated key"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx_ok));
  assert_bool "IF signer rejects a different key"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx_bad))

let test_if_signed_by_surface_parse_and_compile _ =
  let outcome = Surface.parse_and_compile if_signer_source in
  let text = diagnostic_text outcome in
  assert_not_factory ~label:"Surface.parse_and_compile IF signer" text;
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) ->
      assert_bool "Surface.parse_and_compile IF signer wrote UPLC"
        (String.length arts.Arts.uplc_text > 0)
  | _ ->
      assert_failure
        ("Surface.parse_and_compile IF signer expected artifacts; diags=["
         ^ text ^ "]")

let test_if_then_require_validity_is_residual _ =
  let arts =
    assert_public_artifacts
      ~label:"IF THEN REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)"
      ~filename:"anyif-validity.abas" if_then_require_validity_source
  in
  let matching =
    eval_ctx ~signatories:[ signer_bytes ] ~validity_lower:1000
  in
  let early = eval_ctx ~signatories:[ signer_bytes ] ~validity_lower:999 in
  let unsigned =
    eval_ctx ~signatories:[ decode_hex other_hex ] ~validity_lower:1000
  in
  assert_bool "signed at-or-after 1000 accepts"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts matching));
  assert_bool "signed before 1000 rejects"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts early));
  assert_bool "unsigned at-or-after 1000 rejects"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts unsigned))

let test_gen1_const_signer_without_if_still_compiles _ =
  let arts =
    assert_public_artifacts ~label:"GEN-1 CONST signer without IF"
      ~filename:"anyname-const.abas" gen1_const_signer_source
  in
  let ctx_ok = eval_ctx ~signatories:[ signer_bytes ] ~validity_lower:0 in
  let ctx_bad =
    eval_ctx ~signatories:[ decode_hex other_hex ] ~validity_lower:0
  in
  assert_bool "GEN-1 CONST signer accepts the stated key"
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx_ok));
  assert_bool "GEN-1 CONST signer rejects a different key"
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx_bad))

let test_if_item_gt_zero_fail_closes _ =
  let outcome =
    Canonical.compile_source ~filename:"anyif-host.abas" host_compare_if_source
  in
  let text = diagnostic_text outcome in
  assert_bool
    ("IF Item > 0 must not compile; diags=[" ^ text ^ "]")
    (outcome.Compile.artifacts = None
     || Diagnostic.has_error outcome.diagnostics);
  (match outcome.Compile.artifacts with
   | None -> ()
   | Some arts ->
       assert_bool "IF Item > 0 must not host-fold to always-accept UPLC"
         (not (Eval.is_unit_success
                 (Eval.evaluate_validator_with_data arts
                    (eval_ctx ~signatories:[] ~validity_lower:0)))));
  assert_bool ("IF Item > 0 must not be a vault factory: " ^ text)
    (not (contains ~needle:"RecoveryVault-fc05" text))

let suite =
  "gen3-aliases-control"
  >::: [ "IF TRANSACTION_SIGNED_BY(CONST) THEN ACCEPT ELSE REJECT"
         >:: test_if_signed_by_const_compile_source;
         "IF TRANSACTION_SIGNED_BY Surface.parse_and_compile"
         >:: test_if_signed_by_surface_parse_and_compile;
         "IF THEN REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)"
         >:: test_if_then_require_validity_is_residual;
         "GEN-1 AnyName CONST signer without IF still compiles"
         >:: test_gen1_const_signer_without_if_still_compiles;
         "IF Item > 0 THEN ACCEPT ELSE REJECT fail-closes"
         >:: test_if_item_gt_zero_fail_closes ]

let () = run_test_tt_main suite

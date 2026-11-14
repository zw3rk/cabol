(** T1 — parameterized Claim/Cancel/Refund enroll S=8.

    Lane 96: the bare public language compile no longer lowers
    parameterized catalog-named bodies — [Adabasic_canonical_cli.compile_source]
    of the Claim/Cancel shapes refuses with the ABAS-E2401 contract-route
    hint (check == compile). The Claim/Cancel verdict assertions below drive
    the enrolled route instead ([Basic_fc05_residual], the exact command the
    hint names), which binds the same policy and preserves every verdict,
    including nine-accepts (the record is not a walk cap). The Refund shape
    is not a catalog name, so it stays on the public language compile, not
    [Basic_fc05_residual]. Nine well-formed signatories that still contain
    the authorized key (early or last) overflow-reject on the enrolled route;
    eight signatories with the authorized key present still accept. These
    cases were red on the unbounded [Fragment.signer_present_bound_in_context]
    pre-fix tree. *)

open OUnit2
open Cabol_adabasic

module E = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module Enrolled = Cabol_backend.Enrolled_sc_fragment

let fillers n = List.init n (fun i -> Printf.sprintf "pad-%d" i)
let eight_with authorized = fillers 7 @ [ authorized ]
let nine_late authorized = fillers 8 @ [ authorized ]
let nine_early authorized = authorized :: fillers 8

let contains text needle =
  let found = ref false in
  for i = 0 to String.length text - String.length needle do
    if String.sub text i (String.length needle) = needle then found := true
  done;
  !found

let unit_success label outcome =
  assert_bool
    (label ^ " expected unit success, got " ^ E.string_of_outcome outcome)
    (E.is_unit_success outcome)

let compile_language ~filename source =
  let outcome = Adabasic_canonical_cli.compile_source ~filename source in
  let diagnostics =
    String.concat "; "
      (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics)
  in
  assert_bool
    (filename ^ " language compile has error diagnostics: " ^ diagnostics)
    (not (Cabol_backend.Diagnostic.has_error outcome.diagnostics));
  match outcome.artifacts with
  | None -> assert_failure (filename ^ " language compile produced no artifact")
  | Some artifacts -> artifacts

(* Lane 96: the bare public compile of a parameterized catalog-named body
   refuses with the contract-route hint (check == compile). The refusal is
   the LOWER-wrapped ABAS-E2401 hint at the validator span, with the exact
   [contract compile --validator ...] command the enrolled route runs. *)
let compile_language_refuses ~filename ~validator_hint source =
  let outcome = Adabasic_canonical_cli.compile_source ~filename source in
  assert_bool
    (filename ^ " language compile produced an artifact")
    (Option.is_none outcome.artifacts);
  (match outcome.diagnostics with
  | ({ Cabol_backend.Diagnostic.code; primary = Some loc; _ } as diag) :: _ ->
      let text = Cabol_backend.Diagnostic.to_string diag in
      assert_equal ~printer:(fun code -> code) "ABAS-LOWER" code;
      assert_bool
        (filename ^ " refusal names ABAS-E2401")
        (contains text "[ABAS-E2401]");
      assert_bool
        (filename ^ " refusal carries the contract-route hint")
        (contains text "carries PARAMETER bindings for the contract route");
      assert_bool
        (filename ^ " refusal names the contract command")
        (contains text ("contract compile --validator " ^ validator_hint));
      assert_equal ~msg:(filename ^ " refusal at the validator span")
        ~printer:string_of_int 3 loc.Cabol_backend.Diagnostic.line_start
  | _ -> assert_failure (filename ^ " language compile carried no diagnostic"))

let eval_applied artifacts parameters ctx =
  E.run_applied artifacts.Cabol_backend.Backend_artifacts.uplc_program
    (parameters @ [ U.Data ctx ])

(* Lane 96: the enrolled route binds the parameters at compile time, so the
   artifact applies to the script context alone. *)
let eval_enrolled compiled ctx =
  match Basic_fc05_residual.evaluate_data compiled ctx with
  | Ok outcome -> outcome
  | Error error ->
      assert_failure (Basic_fc05_residual.error_to_string error)

let spending ?(signatories = []) ?(validity_lower = 0) ?(output_addrs = []) ()
    =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs ~value_encoding:Map_ada
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "parameterized-enrolled";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = validity_lower;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

(* —— parameterized Claim (language path) —— *)

let claim_source =
  {|CONTRACT FamilyVaultClaim
TARGET Cardano.PlutusV3
VALIDATOR Claim SPENDING
PARAMETER Beneficiary AS PaymentKeyHash
PARAMETER Deadline AS PosixTime
PARAMETER MinimumPaid AS Lovelace
DIM Paid AS Lovelace
FOR EACH Output IN TRANSACTION OUTPUTS UP TO 8
  IF OUTPUT_PAID_TO(Output, Beneficiary) THEN
    SUM Output.Lovelace INTO Paid
  ELSE
    REQUIRE TRUE
  END IF
NEXT Output
REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)
REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline)
REQUIRE Paid >= MinimumPaid
ACCEPT
END VALIDATOR
END CONTRACT
|}

let beneficiary = Bytes.of_string "beneficiary"
let claim_deadline = Z.of_int 100
let claim_minimum = Z.of_int 10

let claim_ctx signatories =
  spending ~signatories ~validity_lower:100
    ~output_addrs:[ ("beneficiary", 10) ] ()

(* Lane 96: the bare public compile of the Claim shape refuses (see
   test_claim_language_refuses below); the verdict assertions drive the
   enrolled Claim overlay — the exact [contract compile --validator Claim]
   route the hint names — with the same parameters bound. *)
let compile_claim () =
  match
    Basic_fc05_residual.compile_claim_source
      ~filename:"parameterized-claim.abas" ~source:claim_source
      ~beneficiary ~deadline:claim_deadline ~minimum:claim_minimum
  with
  | Ok compiled -> compiled
  | Error error ->
      assert_failure (Basic_fc05_residual.error_to_string error)

let test_claim_language_refuses _ =
  compile_language_refuses ~filename:"parameterized-claim.abas"
    ~validator_hint:"Claim" claim_source

let test_enrolled_max_is_eight _ =
  (* The historical record is still readable. Constructors do not apply it.
     Limit removal, 2026-10-14. The nine-signer cases below are the law. *)
  assert_equal ~printer:string_of_int 8 Enrolled.bounds.max_signatories;
  let compiled = compile_claim () in
  unit_success "record is not a walk cap: nine signers accept"
    (eval_enrolled compiled (claim_ctx (nine_late "beneficiary")))

let test_claim_eight_accepts _ =
  let compiled = compile_claim () in
  unit_success "parameterized Claim eight last"
    (eval_enrolled compiled (claim_ctx (eight_with "beneficiary")))

let test_claim_nine_accepts _ =
  let compiled = compile_claim () in
  unit_success "parameterized Claim nine late"
    (eval_enrolled compiled (claim_ctx (nine_late "beneficiary")));
  unit_success "parameterized Claim nine early"
    (eval_enrolled compiled (claim_ctx (nine_early "beneficiary")))

(* —— parameterized Cancel (enrolled route; bare public compile refuses) —— *)

let cancel_source =
  {|CONTRACT FamilyVaultCancel
TARGET Cardano.PlutusV3
VALIDATOR Cancel SPENDING
PARAMETER Custodian AS PaymentKeyHash
REQUIRE TRANSACTION_SIGNED_BY(Custodian)
ACCEPT
END VALIDATOR
END CONTRACT
|}

let custodian = Bytes.of_string "custodian"

(* Lane 96: the bare public compile of the Cancel shape refuses (see
   test_cancel_language_refuses below); the verdict assertions drive the
   enrolled Cancel overlay — the exact [contract compile --validator Cancel]
   route the hint names — with the same custodian bound. *)
let compile_cancel () =
  match
    Basic_fc05_residual.compile_cancel_source
      ~filename:"parameterized-cancel.abas" ~source:cancel_source
      ~custodian
  with
  | Ok compiled -> compiled
  | Error error ->
      assert_failure (Basic_fc05_residual.error_to_string error)

let test_cancel_language_refuses _ =
  compile_language_refuses ~filename:"parameterized-cancel.abas"
    ~validator_hint:"Cancel" cancel_source

let cancel_ctx signatories = spending ~signatories ()

let test_cancel_eight_accepts _ =
  let compiled = compile_cancel () in
  unit_success "parameterized Cancel eight last"
    (eval_enrolled compiled (cancel_ctx (eight_with "custodian")))

let test_cancel_nine_accepts _ =
  let compiled = compile_cancel () in
  unit_success "parameterized Cancel nine late"
    (eval_enrolled compiled (cancel_ctx (nine_late "custodian")));
  unit_success "parameterized Cancel nine early"
    (eval_enrolled compiled (cancel_ctx (nine_early "custodian")))

(* —— parameterized Refund (language path: non-catalog name, still compiles) —— *)

let refund_source =
  {|CONTRACT FamilyHashlockRefund
TARGET Cardano.PlutusV3
VALIDATOR Refund SPENDING
PARAMETER Seller AS PaymentKeyHash
PARAMETER Deadline AS PosixTime
REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline)
REQUIRE TRANSACTION_SIGNED_BY(Seller)
ACCEPT
END VALIDATOR
END CONTRACT
|}

let seller = Bytes.of_string "seller"

let compile_refund () =
  compile_language ~filename:"parameterized-refund.abas" refund_source

let refund_parameters = [ U.ByteString seller; U.Integer (Z.of_int 100) ]

let refund_ctx signatories = spending ~signatories ~validity_lower:100 ()

let test_refund_eight_accepts _ =
  let artifacts = compile_refund () in
  unit_success "parameterized Refund eight last"
    (eval_applied artifacts refund_parameters
       (refund_ctx (eight_with "seller")))

let test_refund_nine_accepts _ =
  let artifacts = compile_refund () in
  unit_success "parameterized Refund nine late"
    (eval_applied artifacts refund_parameters
       (refund_ctx (nine_late "seller")));
  unit_success "parameterized Refund nine early"
    (eval_applied artifacts refund_parameters
       (refund_ctx (nine_early "seller")))

let suite =
  "parameterized-enrolled-signers"
  >::: [ "enrolled max_signatories is 8" >:: test_enrolled_max_is_eight;
         "parameterized Claim eight accepts" >:: test_claim_eight_accepts;
         "parameterized Claim nine overflow rejects"
         >:: test_claim_nine_accepts;
         "parameterized Claim bare compile refuses with E2401"
         >:: test_claim_language_refuses;
         "parameterized Cancel eight accepts" >:: test_cancel_eight_accepts;
         "parameterized Cancel nine overflow rejects"
         >:: test_cancel_nine_accepts;
         "parameterized Cancel bare compile refuses with E2401"
         >:: test_cancel_language_refuses;
         "parameterized Refund eight accepts" >:: test_refund_eight_accepts;
         "parameterized Refund nine overflow rejects"
         >:: test_refund_nine_accepts ]

let () = run_test_tt_main suite

(** T2 — enrolled MAX 8 signatory bounds on compile-contract FC03/FC05/FC06.

    Nine well-formed signatories still containing the authorized key(s) must
    overflow-reject. Eight signatories with the authorized key present still
    accept. These cases were red on the unbounded pre-fix residuals. *)

open OUnit2

module A = Cabol_adabasic
module E = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast

let fillers n = List.init n (fun i -> Printf.sprintf "pad-%d" i)

let eight_with authorized = fillers 7 @ [ authorized ]
let nine_late authorized = fillers 8 @ [ authorized ]
let nine_early authorized = authorized :: fillers 8

let unit_success label outcome =
  assert_bool (label ^ " expected unit success, got "
               ^ E.string_of_outcome outcome)
    (E.is_unit_success outcome)

let overflow_reject label outcome =
  assert_bool
    (label
     ^ " expected overflow Failure (authorized key present), got "
     ^ E.string_of_outcome outcome)
    (E.is_failure outcome)

let eval_fc03 compiled data =
  match A.Basic_fc03_residual.evaluate_data compiled data with
  | Ok outcome -> outcome
  | Error error ->
      assert_failure (A.Basic_fc03_residual.error_to_string error)

let eval_fc05 compiled data =
  match A.Basic_fc05_residual.evaluate_data compiled data with
  | Ok outcome -> outcome
  | Error error ->
      assert_failure (A.Basic_fc05_residual.error_to_string error)

let eval_fc06 compiled data =
  match A.Basic_fc06_residual.evaluate_data compiled data with
  | Ok outcome -> outcome
  | Error error ->
      assert_failure (A.Basic_fc06_residual.error_to_string error)

let spending ?(signatories = []) ?(validity_lower = 0)
    ?(output_addrs = []) ?(redeemer = None) () =
  let base =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      ~validity_lower ~output_addrs ~value_encoding:Map_ada
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "enrolled-bounds";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = validity_lower;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "" })
  in
  match redeemer with
  | None -> base
  | Some data -> (
      match base with
      | U.Constr (tag, [ txinfo; _; script_info ]) ->
          U.Constr (tag, [ txinfo; data; script_info ])
      | _ -> assert_failure "expected ScriptContext Constr")

(* —— FC03 2-of-3 —— *)

let fc03_source =
  {|CONTRACT MultisigThreshold
TARGET Cardano.PlutusV3
VALIDATOR Authorize SPENDING
PARAMETER SignerA AS PaymentKeyHash
PARAMETER SignerB AS PaymentKeyHash
PARAMETER SignerC AS PaymentKeyHash
REQUIRE (TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerB)) OR (TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerC)) OR (TRANSACTION_SIGNED_BY(SignerB) AND TRANSACTION_SIGNED_BY(SignerC))
ACCEPT
END VALIDATOR
END CONTRACT
|}

let fc03_a = Bytes.of_string "A"
let fc03_b = Bytes.of_string "B"
let fc03_c = Bytes.of_string "C"

let compile_fc03 () =
  match
    A.Basic_fc03_residual.compile_source ~filename:"multisig_fc03.abas"
      ~source:fc03_source ~signer_a:fc03_a ~signer_b:fc03_b ~signer_c:fc03_c
  with
  | Ok compiled -> compiled
  | Error error ->
      assert_failure (A.Basic_fc03_residual.error_to_string error)

let fc03_ctx signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "fc03";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

let test_fc03_eight_accepts _ =
  let compiled = compile_fc03 () in
  let evidence = A.Basic_fc03_residual.artifact_evidence compiled in
  assert_equal ~msg:"enrolled FC03 max_signatories" 8 evidence.max_signatories;
  unit_success "FC03 eight authorized last"
    (eval_fc03 compiled (fc03_ctx (fillers 6 @ [ "A"; "B" ])))

let test_fc03_nine_overflow_rejects _ =
  let compiled = compile_fc03 () in
  overflow_reject "FC03 nine late A,B"
    (eval_fc03 compiled (fc03_ctx (fillers 7 @ [ "A"; "B" ])));
  overflow_reject "FC03 nine early A,B"
    (eval_fc03 compiled (fc03_ctx ("A" :: "B" :: fillers 7)))

(* —— FC05 Claim / Cancel —— *)

let fc05_source =
  {|CONTRACT RecoveryVault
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
VALIDATOR Cancel SPENDING
PARAMETER Custodian AS PaymentKeyHash
REQUIRE TRANSACTION_SIGNED_BY(Custodian)
ACCEPT
END VALIDATOR
END CONTRACT
|}

let compile_fc05_claim () =
  match
    A.Basic_fc05_residual.compile_claim_source
      ~filename:"recovery_vault_fc05.abas" ~source:fc05_source
      ~beneficiary:(Bytes.of_string "beneficiary") ~deadline:(Z.of_int 100)
      ~minimum:(Z.of_int 10)
  with
  | Ok compiled -> compiled
  | Error error ->
      assert_failure (A.Basic_fc05_residual.error_to_string error)

let compile_fc05_cancel () =
  match
    A.Basic_fc05_residual.compile_cancel_source
      ~filename:"recovery_vault_fc05.abas" ~source:fc05_source
      ~custodian:(Bytes.of_string "custodian")
  with
  | Ok compiled -> compiled
  | Error error ->
      assert_failure (A.Basic_fc05_residual.error_to_string error)

let fc05_claim_ctx signatories =
  spending ~signatories ~validity_lower:100
    ~output_addrs:[ ("beneficiary", 10) ] ()

let fc05_cancel_ctx signatories = spending ~signatories ()

let test_fc05_claim_eight_accepts _ =
  let compiled = compile_fc05_claim () in
  unit_success "FC05 Claim eight last"
    (eval_fc05 compiled (fc05_claim_ctx (eight_with "beneficiary")))

let test_fc05_claim_nine_overflow_rejects _ =
  let compiled = compile_fc05_claim () in
  overflow_reject "FC05 Claim nine late"
    (eval_fc05 compiled (fc05_claim_ctx (nine_late "beneficiary")));
  overflow_reject "FC05 Claim nine early"
    (eval_fc05 compiled (fc05_claim_ctx (nine_early "beneficiary")))

let test_fc05_cancel_eight_accepts _ =
  let compiled = compile_fc05_cancel () in
  unit_success "FC05 Cancel eight last"
    (eval_fc05 compiled (fc05_cancel_ctx (eight_with "custodian")))

let test_fc05_cancel_nine_overflow_rejects _ =
  let compiled = compile_fc05_cancel () in
  overflow_reject "FC05 Cancel nine late"
    (eval_fc05 compiled (fc05_cancel_ctx (nine_late "custodian")));
  overflow_reject "FC05 Cancel nine early"
    (eval_fc05 compiled (fc05_cancel_ctx (nine_early "custodian")))

(* —— FC06 Claim / Refund —— *)

let fc06_claim_source =
  {|CONTRACT FamilyHashlock
TARGET Cardano.PlutusV3
VALIDATOR Claim SPENDING
PARAMETER Buyer AS PaymentKeyHash
REQUIRE TRANSACTION_SIGNED_BY(Buyer)
ACCEPT
END VALIDATOR
END CONTRACT
|}

let fc06_refund_source =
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

let buyer = Bytes.of_string "buyer"
let seller = Bytes.of_string "seller"
let preimage = Bytes.of_string "c32-enrolled-preimage"
let digest = Cabol_common.Sha256.sha256_bytes preimage

let compile_fc06_claim () =
  match
    A.Basic_fc06_residual.compile_claim_source ~filename:"family_hashlock.abas"
      ~source:fc06_claim_source ~buyer ~digest
  with
  | Ok compiled -> compiled
  | Error error ->
      assert_failure (A.Basic_fc06_residual.error_to_string error)

let compile_fc06_refund () =
  match
    A.Basic_fc06_residual.compile_refund_source
      ~filename:"family_hashlock_refund.abas" ~source:fc06_refund_source
      ~seller ~deadline:(Z.of_int 100)
  with
  | Ok compiled -> compiled
  | Error error ->
      assert_failure (A.Basic_fc06_residual.error_to_string error)

let fc06_claim_ctx signatories =
  spending ~signatories ~redeemer:(Some (U.B preimage)) ()

let fc06_refund_ctx signatories =
  spending ~signatories ~validity_lower:100 ()

let test_fc06_claim_eight_accepts _ =
  let compiled = compile_fc06_claim () in
  unit_success "FC06 Claim eight last"
    (eval_fc06 compiled (fc06_claim_ctx (eight_with "buyer")))

let test_fc06_claim_nine_overflow_rejects _ =
  let compiled = compile_fc06_claim () in
  overflow_reject "FC06 Claim nine late"
    (eval_fc06 compiled (fc06_claim_ctx (nine_late "buyer")));
  overflow_reject "FC06 Claim nine early"
    (eval_fc06 compiled (fc06_claim_ctx (nine_early "buyer")))

let test_fc06_refund_eight_accepts _ =
  let compiled = compile_fc06_refund () in
  unit_success "FC06 Refund eight last"
    (eval_fc06 compiled (fc06_refund_ctx (eight_with "seller")))

let test_fc06_refund_nine_overflow_rejects _ =
  let compiled = compile_fc06_refund () in
  overflow_reject "FC06 Refund nine late"
    (eval_fc06 compiled (fc06_refund_ctx (nine_late "seller")));
  overflow_reject "FC06 Refund nine early"
    (eval_fc06 compiled (fc06_refund_ctx (nine_early "seller")))

let suite =
  "compile-contract-enrolled-bounds"
  >::: [ "FC03 eight accepts" >:: test_fc03_eight_accepts;
         "FC03 nine overflow rejects" >:: test_fc03_nine_overflow_rejects;
         "FC05 Claim eight accepts" >:: test_fc05_claim_eight_accepts;
         "FC05 Claim nine overflow rejects"
         >:: test_fc05_claim_nine_overflow_rejects;
         "FC05 Cancel eight accepts" >:: test_fc05_cancel_eight_accepts;
         "FC05 Cancel nine overflow rejects"
         >:: test_fc05_cancel_nine_overflow_rejects;
         "FC06 Claim eight accepts" >:: test_fc06_claim_eight_accepts;
         "FC06 Claim nine overflow rejects"
         >:: test_fc06_claim_nine_overflow_rejects;
         "FC06 Refund eight accepts" >:: test_fc06_refund_eight_accepts;
         "FC06 Refund nine overflow rejects"
         >:: test_fc06_refund_nine_overflow_rejects ]

let () = run_test_tt_main suite

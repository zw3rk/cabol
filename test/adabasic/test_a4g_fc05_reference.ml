open OUnit2

module A = Cabol_adabasic
module E = Basic_eval

let source = {|CONTRACT RecoveryVault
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
END CONTRACT|}

(* Lane 96 item 3: the bare two-validator Claim/Cancel source is refused by
   bare check (ABAS-E2401 multi-hint); the reference model is built through
   the enrolled route — the factory's own [Basic_check.check_source] call
   with [~skip_single_validator_rule:true] — never the bare public check. *)
let contract () =
  match
    A.Basic_check.check_source ~skip_single_validator_rule:true
      ~filename:"recovery_vault_fc05.abas" source
  with
  | Ok contract -> contract
  | Error error -> assert_failure (A.Syntax.error_to_string error)

let context ?(signers = ["beneficiary"]) ?(validity_lower = Z.of_int 100)
    outputs =
  { E.signer_bytes = signers; validity_lower; outputs }

let output credential lovelace =
  { E.payment_credential = credential; lovelace = Z.of_int lovelace }

let replace_once source before after =
  Str.global_replace (Str.regexp_string before) after source

let claim_of (checked : A.Basic_core.contract) =
  match List.find_opt (fun (validator : A.Basic_core.validator) ->
          validator.name = "Claim") checked.validators with
  | Some claim -> claim
  | None -> assert_failure "missing Claim validator"

let reduction_statement (claim : A.Basic_core.validator) : A.Basic_core.statement =
  match List.find_opt
          (fun (statement : A.Basic_core.statement) ->
            match statement.node with
            | A.Basic_core.Reduce_transaction_outputs _ -> true
            | _ -> false)
          claim.body with
  | Some statement -> statement
  | _ -> assert_failure "missing checked live reduction"

let assert_trace_span (execution : E.execution) label expected_span =
  match List.find_opt
          (function
            | E.Statement { label = actual; _ } -> actual = label
            | _ -> false)
          execution.trace with
  | Some (E.Statement { span; _ }) -> assert_equal expected_span span
  | None -> assert_failure ("missing trace label " ^ label)
  | Some _ -> assert_failure ("trace label " ^ label ^ " was not a statement")

let assert_error_trace_span (error : E.error) label expected_span =
  match List.find_opt
          (function
            | E.Statement { label = actual; _ } -> actual = label
            | _ -> false)
          error.trace with
  | Some (E.Statement { span; _ }) -> assert_equal expected_span span
  | None -> assert_failure ("missing error trace label " ^ label)
  | Some _ -> assert_failure ("error trace label " ^ label ^ " was not a statement")

let run_claim ?(signers = ["beneficiary"]) ?(validity_lower = Z.of_int 100)
    outputs =
  E.evaluate_validator_with_context (contract ()) ~validator:"Claim"
    (context ~signers ~validity_lower outputs)
    [ E.PaymentKeyHash "beneficiary"; E.PosixTime (Z.of_int 100);
      E.Lovelace (Z.of_int 10) ]

let accepted result =
  match result with
  | Ok { E.decision = E.Accepted; _ } -> true
  | _ -> false

let rejected result = not (accepted result)

let test_matrix _ =
  assert_bool "split payments accept"
    (accepted (run_claim [output "beneficiary" 4; output "beneficiary" 6]));
  assert_bool "exact threshold accepts"
    (accepted (run_claim [output "beneficiary" 10]));
  assert_bool "empty rejects" (rejected (run_claim []));
  assert_bool "wrong recipient rejects"
    (rejected (run_claim [output "other" 20]));
  assert_bool "missing signer rejects"
    (rejected (run_claim ~signers:[] [output "beneficiary" 10]));
  assert_bool "early validity rejects"
    (rejected (run_claim ~validity_lower:(Z.of_int 99)
                 [output "beneficiary" 10]));
  assert_bool "eight rows accept"
    (accepted (run_claim
                 [output "beneficiary" 2; output "beneficiary" 2;
                  output "beneficiary" 2; output "beneficiary" 2;
                  output "beneficiary" 1; output "beneficiary" 1;
                  output "other" 1; output "other" 1]));
  assert_bool "ninth row rejects before row decode"
    (rejected (run_claim
                 [output "beneficiary" 10; output "other" 0;
                  output "other" 0; output "other" 0; output "other" 0;
                  output "other" 0; output "other" 0; output "other" 0;
                  output "not-inspected" (-1)]))

let test_trace_sites _ =
  let checked = contract () in
  let claim = claim_of checked in
  let reduction_statement = reduction_statement claim in
  let loop_span, predicate_span, sum_span =
    match reduction_statement.node with
    | A.Basic_core.Reduce_transaction_outputs
        { loop_span; predicate; sum_span; _ } ->
        loop_span, predicate.span, sum_span
    | _ -> assert_failure "missing checked live reduction"
  in
  let require_span predicate =
    match List.find_opt
            (fun (statement : A.Basic_core.statement) ->
              match statement.node with
              | A.Basic_core.Require expression -> predicate expression
              | _ -> false)
            claim.body with
    | Some statement -> statement.span
    | None -> assert_failure "missing checked REQUIRE"
  in
  let signer_span (expression : A.Basic_core.expr) =
    match expression.A.Basic_core.node with
    | A.Basic_core.Transaction_signed_by _ -> true
    | _ -> false
  in
  let validity_span (expression : A.Basic_core.expr) =
    match expression.A.Basic_core.node with
    | A.Basic_core.Transaction_validity_starts_at_or_after _ -> true
    | _ -> false
  in
  let threshold_span (expression : A.Basic_core.expr) =
    match expression.A.Basic_core.node with
    | A.Basic_core.Binary (_, left, right) ->
        left.typ = A.Basic_core.Lovelace && right.typ = A.Basic_core.Lovelace
    | _ -> false
  in
  match run_claim [output "beneficiary" 10] with
  | Error error -> assert_failure (E.error_to_string error)
  | Ok execution ->
      assert_trace_span execution "live-loop-row-1" loop_span;
      assert_trace_span execution "live-filter-true" predicate_span;
      assert_trace_span execution "live-sum" sum_span;
      assert_trace_span execution "live-loop-complete" loop_span;
      assert_trace_span execution "require-signer"
        (require_span signer_span);
      assert_trace_span execution "require-validity"
        (require_span validity_span);
      assert_trace_span execution "require-threshold"
        (require_span threshold_span)

let test_empty_and_injected_rows _ =
  let checked_reduction_statement = reduction_statement (claim_of (contract ())) in
  let loop_span, bound_span =
    match checked_reduction_statement.node with
    | A.Basic_core.Reduce_transaction_outputs { loop_span; bound_span; _ } ->
        loop_span, bound_span
    | _ -> assert_failure "missing checked live reduction"
  in
  (match run_claim [] with
   | Error error -> assert_failure (E.error_to_string error)
   | Ok execution ->
       assert_trace_span execution "live-loop-empty" loop_span;
       assert_trace_span execution "live-loop-complete" loop_span);
  (match run_claim [output "beneficiary" (-1)] with
   | Error error ->
       assert_equal E.invalid_injected_value error.code;
       assert_equal loop_span error.span
   | Ok _ -> assert_failure "negative row was accepted");
  (match
     run_claim
       [output "beneficiary" 10; output "other" 0; output "other" 0;
        output "other" 0; output "other" 0; output "other" 0;
        output "other" 0; output "other" 0; output "not-inspected" (-1)]
   with
   | Error error ->
       assert_equal E.malformed_core error.code;
       assert_equal bound_span error.span;
       assert_error_trace_span error "live-overflow" bound_span;
       assert_bool "overflow trace omits row M+1 inspection"
         (not
            (List.exists
               (function
                 | E.Statement { label; _ }
                   when label = "live-loop-row-9" -> true
                 | _ -> false)
               error.trace))
   | Ok _ -> assert_failure "overflow did not reject");
  let bounded_source = replace_once source "UP TO 8" "UP TO 1" in
  let bounded_contract =
    match
      A.Basic_check.check_source ~skip_single_validator_rule:true
        ~filename:"bounded.abas" bounded_source
    with
    | Ok checked -> checked
    | Error error -> assert_failure (A.Syntax.error_to_string error)
  in
  let bounded_bound_span =
    let bounded_reduction_statement = reduction_statement (claim_of bounded_contract) in
    match bounded_reduction_statement with
    | { node = A.Basic_core.Reduce_transaction_outputs { bound_span; _ }; _ } ->
        bound_span
    | _ -> assert_failure "missing checked bounded live reduction"
  in
  let bounded_run outputs =
    E.evaluate_validator_with_context bounded_contract ~validator:"Claim"
      (context outputs)
      [ E.PaymentKeyHash "beneficiary"; E.PosixTime (Z.of_int 100);
        E.Lovelace (Z.of_int 10) ]
  in
  assert_bool "UP TO 1 accepts one row"
    (accepted (bounded_run [output "beneficiary" 10]));
  match bounded_run [output "beneficiary" 10; output "beneficiary" 1] with
  | Error error ->
      assert_equal E.malformed_core error.code;
      assert_equal bounded_bound_span error.span;
      assert_error_trace_span error "live-overflow" bounded_bound_span
  | Ok _ -> assert_failure "UP TO 1 accepted two rows"

let test_cancel _ =
  let checked = contract () in
  assert_bool "cancel signer accepts"
    (accepted
       (E.evaluate_validator_with_context checked ~validator:"Cancel"
          (context ~signers:["custodian"] [])
          [E.PaymentKeyHash "custodian"]));
  assert_bool "cancel missing signer rejects"
    (rejected
       (E.evaluate_validator_with_context checked ~validator:"Cancel"
          (context ~signers:[] [])
          [E.PaymentKeyHash "custodian"]))

let suite =
  "a4g-fc05-reference" >::: [
    "matrix" >:: test_matrix;
    "trace-sites" >:: test_trace_sites;
    "empty-and-injected-rows" >:: test_empty_and_injected_rows;
    "cancel" >:: test_cancel;
  ]

let () = run_test_tt_main suite

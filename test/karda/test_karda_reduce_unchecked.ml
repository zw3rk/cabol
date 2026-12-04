(* Unchecked-list reductions (+/ and &/) over a datum field of unknown
   shape. The walker must bind each head before reading it as an integer.
   Value-level: compile through Surface.compile_auto (the route [karda
   check] and [karda compile] drive) and evaluate the script on a spending
   ScriptContext. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let just d = constr P.Maybe.just_tag [ d ]

(** TxInfo is Constr 0 with exactly 16 fields. The spending combinator
    checks that shape and does not read the fields when the policy only
    reads the datum. *)
let txinfo =
  constr P.TxInfo.constr_tag (List.init 16 (fun _ -> i 0))

(** Spending ScriptContext with a required-Just datum. *)
let spending_ctx datum =
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ]; just datum ]
  in
  constr P.ScriptContext.constr_tag [ txinfo; i 0; script_info ]

(** StakeDatumV1.StakeDatum is Constr 0 [owner; data]. [data] is raw Data. *)
let stake_datum data = constr 0 [ b "owner"; data ]

let ints ns = dlist (List.map i ns)

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts when not (Diagnostic.has_error outcome.diagnostics) -> arts
      | Some _ ->
          assert_failure
            (label ^ ": error diagnostics: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics))
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

let assert_checks ~label src =
  ignore (artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src))

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

let policy body =
  String.concat "\n"
    [ "imports:`PlutusV3`StakeDatumV1;";
      "claimLogic:{[tx;datum]";
      body;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.spendingValidator[";
      "  StakeDatumV1.StakeDatum;";
      "  claimLogic";
      " ];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let compile_policy ~label body =
  artifacts_of ~label (compile_auto ~path:(label ^ ".karda") (policy body))

(* The three round-2 probes, verbatim. *)
let probe_unchecked_sum =
  "/ Independent R4CL round-2 probe.\n\
   imports:`PlutusV3`StakeDatumV1;\n\
   claimLogic:{[tx;datum]\n\
   \  s:+/datum`data;\n\
   \  require[\"sum\";s>=0];\n\
   \  1b\n\
   \ };\n\
   compiledValidator:PlutusV3.spendingValidator[\n\
   \  StakeDatumV1.StakeDatum;\n\
   \  claimLogic\n\
   \ ];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let probe_unchecked_all =
  "/ Independent R4CL round-2 probe.\n\
   imports:`PlutusV3`StakeDatumV1;\n\
   claimLogic:{[tx;datum]\n\
   \  a:&/datum`data;\n\
   \  require[\"all\";a];\n\
   \  1b\n\
   \ };\n\
   compiledValidator:PlutusV3.spendingValidator[\n\
   \  StakeDatumV1.StakeDatum;\n\
   \  claimLogic\n\
   \ ];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let probe_bound_unchecked_sum =
  "/ Independent R4CL round-2 probe.\n\
   imports:`PlutusV3`StakeDatumV1;\n\
   claimLogic:{[tx;datum]\n\
   \  xs:datum`data;\n\
   \  s:+/xs;\n\
   \  require[\"sum\";s>=0];\n\
   \  1b\n\
   \ };\n\
   compiledValidator:PlutusV3.spendingValidator[\n\
   \  StakeDatumV1.StakeDatum;\n\
   \  claimLogic\n\
   \ ];\n\
   PlutusV3.exportValidator[`compiledValidator;compiledValidator];\n"

let test_probes_check _ =
  assert_checks ~label:"probe-unchecked-sum" probe_unchecked_sum;
  assert_checks ~label:"probe-unchecked-all" probe_unchecked_all;
  assert_checks ~label:"probe-bound-unchecked-sum" probe_bound_unchecked_sum

let on data = spending_ctx (stake_datum data)

let test_sum_123 _ =
  let accept =
    compile_policy ~label:"sum-eq-6"
      "  s:+/datum`data;\n  require[\"sum\";s=6];"
  in
  let reject =
    compile_policy ~label:"sum-eq-7"
      "  s:+/datum`data;\n  require[\"sum\";s=7];"
  in
  let ctx = on (ints [ 1; 2; 3 ]) in
  assert_accept ~label:"sum-123-is-6" accept ctx;
  assert_reject ~label:"sum-123-is-not-7" reject ctx

let test_sum_empty _ =
  let accept =
    compile_policy ~label:"sum-empty-0"
      "  s:+/datum`data;\n  require[\"sum\";s=0];"
  in
  let reject =
    compile_policy ~label:"sum-empty-1"
      "  s:+/datum`data;\n  require[\"sum\";s=1];"
  in
  let ctx = on (ints []) in
  assert_accept ~label:"sum-empty-is-0" accept ctx;
  assert_reject ~label:"sum-empty-is-not-1" reject ctx

let test_all_nonzero _ =
  let require_true =
    compile_policy ~label:"all-require-true"
      "  a:&/datum`data;\n  require[\"all\";a];"
  in
  let require_false =
    compile_policy ~label:"all-require-false"
      "  a:&/datum`data;\n  require[\"all\";a=0b];"
  in
  assert_accept ~label:"all-123-true" require_true (on (ints [ 1; 2; 3 ]));
  assert_reject ~label:"all-103-not-true" require_true (on (ints [ 1; 0; 3 ]));
  assert_accept ~label:"all-103-false" require_false (on (ints [ 1; 0; 3 ]));
  assert_reject ~label:"all-123-not-false" require_false (on (ints [ 1; 2; 3 ]))

let test_bound_name_sum _ =
  let accept =
    compile_policy ~label:"bound-sum-6"
      "  xs:datum`data;\n  s:+/xs;\n  require[\"sum\";s=6];"
  in
  let reject =
    compile_policy ~label:"bound-sum-7"
      "  xs:datum`data;\n  s:+/xs;\n  require[\"sum\";s=7];"
  in
  let ctx = on (ints [ 1; 2; 3 ]) in
  assert_accept ~label:"bound-sum-is-6" accept ctx;
  assert_reject ~label:"bound-sum-is-not-7" reject ctx

let test_fail_closed _ =
  let arts =
    compile_policy ~label:"sum-fail-closed"
      "  s:+/datum`data;\n  require[\"sum\";s>=0];"
  in
  assert_reject ~label:"element-not-integer" arts
    (on (dlist [ i 1; b "nope"; i 3 ]));
  assert_reject ~label:"field-not-a-list" arts (on (b "not-a-list"))

let () =
  run_test_tt_main
    (TestList
       [ "probes-check" >:: test_probes_check;
         "sum-123" >:: test_sum_123;
         "sum-empty" >:: test_sum_empty;
         "all-nonzero" >:: test_all_nonzero;
         "bound-name-sum" >:: test_bound_name_sum;
         "fail-closed" >:: test_fail_closed ])

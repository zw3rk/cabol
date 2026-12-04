(* [&/] over a list-left membership vector is the all-hold fold. [+/] over
   the same vector stays the count. Value-level: compile through
   Surface.compile_auto (the route [karda check] and [karda compile] drive)
   and evaluate the script on a spending ScriptContext whose TxInfo field 8
   is a real signatory list. The datum is MultisigDatumV1 (signers is a
   list of key hashes). *)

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

let key byte = b (String.make 28 (Char.chr byte))
let key_a = key 0xaa
let key_b = key 0xbb
let key_c = key 0xcc

(** TxInfo is Constr 0 with exactly 16 fields. Field 8 is the signatories
    list; the other fields are unread by these policies. *)
let txinfo signatories =
  constr P.TxInfo.constr_tag
    (List.init 16 (fun idx ->
         if idx = P.TxInfo.signatories then dlist signatories else i 0))

(** MultisigDatumV1.MultisigDatum is Constr 0 of arity 5: signers,
    threshold, fund_policy_id, fund_asset_name, spending_limit. *)
let ms_datum signers =
  constr 0
    [ dlist signers;
      i 2;
      b (String.make 28 '\xcc');
      b "fund-asset";
      i 1000 ]

(** Spending ScriptContext with a required-Just MultisigDatum. *)
let spending ~signers ~signatories =
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ]; just (ms_datum signers) ]
  in
  constr P.ScriptContext.constr_tag
    [ txinfo signatories; i 0; script_info ]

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

let policy body =
  String.concat "\n"
    [ "imports:`PlutusV3`MultisigDatumV1;";
      "claimLogic:{[tx;datum]";
      body;
      "  1b";
      " };";
      "compiledValidator:PlutusV3.spendingValidator[";
      "  MultisigDatumV1.MultisigDatum;";
      "  claimLogic";
      " ];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let compile_policy ~label body =
  artifacts_of ~label (compile_auto ~path:(label ^ ".karda") (policy body))

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

(** A require reject is the UPLC error term. The reference evaluator
    reports that as [Failure("error term")]. A non-Boolean [&/] result
    fails earlier, as [ifThenElse: non-bool condition]. *)
let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected require reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.string_of_outcome outcome = "Failure(\"error term\")")

let ctx ~signers ~signatories = spending ~signers ~signatories

let both = [ key_a; key_b ]

let bound_all =
  "  signed:(datum`signers) in tx`signatories;\n\
   require[\"all signed\"; &/signed];"

let direct_all =
  "  require[\"all signed\"; &/((datum`signers) in tx`signatories)];"

let test_bound_all _ =
  let arts = compile_policy ~label:"mem-bound-all" bound_all in
  assert_accept ~label:"bound-both-present" arts
    (ctx ~signers:both ~signatories:[ key_a; key_b ]);
  assert_reject ~label:"bound-one-missing" arts
    (ctx ~signers:both ~signatories:[ key_a ]);
  assert_reject ~label:"bound-both-missing" arts
    (ctx ~signers:both ~signatories:[ key_c ]);
  assert_accept ~label:"bound-empty-declared" arts
    (ctx ~signers:[] ~signatories:[ key_c ])

let test_direct_all _ =
  let arts = compile_policy ~label:"mem-direct-all" direct_all in
  assert_accept ~label:"direct-both-present" arts
    (ctx ~signers:both ~signatories:[ key_a; key_b ]);
  assert_reject ~label:"direct-one-missing" arts
    (ctx ~signers:both ~signatories:[ key_a ]);
  assert_reject ~label:"direct-both-missing" arts
    (ctx ~signers:both ~signatories:[ key_c ]);
  assert_accept ~label:"direct-empty-declared" arts
    (ctx ~signers:[] ~signatories:[ key_c ])

let test_bound_count _ =
  let accept =
    compile_policy ~label:"mem-count-1"
      "  signed:(datum`signers) in tx`signatories;\n\
       count:+/signed;\n\
       require[\"count\";count=1];"
  in
  let reject =
    compile_policy ~label:"mem-count-2"
      "  signed:(datum`signers) in tx`signatories;\n\
       count:+/signed;\n\
       require[\"count\";count=2];"
  in
  let one = ctx ~signers:both ~signatories:[ key_a ] in
  assert_accept ~label:"count-one-of-two" accept one;
  assert_reject ~label:"count-not-two" reject one

(** One program reads [+/] and [&/] off the same bound membership vector. *)
let test_both_reductions _ =
  let partial =
    compile_policy ~label:"mem-both-partial"
      "  signed:(datum`signers) in tx`signatories;\n\
       count:+/signed;\n\
       hold:&/signed;\n\
       require[\"count\";count=1];\n\
       require[\"hold\";hold=0b];"
  in
  let full =
    compile_policy ~label:"mem-both-full"
      "  signed:(datum`signers) in tx`signatories;\n\
       count:+/signed;\n\
       hold:&/signed;\n\
       require[\"count\";count=2];\n\
       require[\"hold\";hold];"
  in
  let one = ctx ~signers:both ~signatories:[ key_a ] in
  let two = ctx ~signers:both ~signatories:[ key_a; key_b ] in
  assert_accept ~label:"both-one-present" partial one;
  assert_reject ~label:"both-full-on-one" full one;
  assert_accept ~label:"both-two-present" full two;
  assert_reject ~label:"both-partial-on-two" partial two

let () =
  run_test_tt_main
    (TestList
       [ "bound-all" >:: test_bound_all;
         "direct-all" >:: test_direct_all;
         "bound-count" >:: test_bound_count;
         "both-reductions" >:: test_both_reductions ])

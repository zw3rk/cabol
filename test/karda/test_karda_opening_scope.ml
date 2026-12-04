(* Openings stay in the CPS scope that binds them.

   A second lower-bound read, and a cast after an upper fence, compile.
   Well-formed contexts accept. A malformed lower bound, a true upper
   fence, and a malformed nested record reject with the error term.
   An unread upper bound is not decoded. Positive infinity is constructor
   tag 2; the pinned evaluator misclassifies that tag, so that context
   is a probe and not a test here. This evaluator is Eval_reference. *)

open OUnit2
open Cabol_backend

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]

let key = String.make 28 'b'
let closed = constr 1 []
let finite t = constr P.Interval.Extended.finite_tag [ i t ]

let bound extended =
  constr P.Interval.Bound.constr_tag [ extended; closed ]

let interval lower_b upper_b =
  constr P.Interval.constr_tag [ lower_b; upper_b ]

let tx_fields interval_data =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  [ empty_list;
    empty_list;
    empty_list;
    i 0;
    empty_map;
    empty_list;
    empty_map;
    interval_data;
    dlist [ b key ];
    empty_map;
    empty_map;
    b "tx";
    empty_map;
    empty_list;
    nothing;
    nothing ]

let context ~datum interval_data =
  let out_ref = constr 0 [ b "ref"; i 0 ] in
  let spending = constr P.ScriptInfo.spending_tag [ out_ref; just datum ] in
  constr P.ScriptContext.constr_tag
    [ constr P.TxInfo.constr_tag (tx_fields interval_data); i 0; spending ]

let vesting = constr 0 [ b key; i 1000 ]
let stake data = constr 0 [ i 0; data ]

let repeat_lower =
  "imports:`PlutusV3`VestingDatumV1;\n\
   logic:{[tx;datum]\n\
   \  require[\"first\";tx[`validity;`from]>=0];\n\
   \  require[\"second\";tx[`validity;`from]>=1];\n\
   \  1b\n\
   \ };\n\
   c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n\
   PlutusV3.exportValidator[`c;c];\n"

let upper_then_cast =
  "imports:`PlutusV3`StakeDatumV1`VestingDatumV1;\n\
   logic:{[tx;datum]\n\
   \  f:tx[`validity;`to]>=1000;\n\
   \  raw:datum`data;\n\
   \  r:cast[VestingDatumV1.VestingDatum;raw];\n\
   \  alias:r;\n\
   \  require[\"time\";alias`deadline>=1000];\n\
   \  require[\"upper\";0b=f];\n\
   \  1b\n\
   \ };\n\
   c:PlutusV3.spendingValidator[StakeDatumV1.StakeDatum;logic];\n\
   PlutusV3.exportValidator[`c;c];\n"

let compile ~label src =
  match
    (try Ok (Cabol_karda.Surface.compile_auto ~path:(label ^ ".karda") src) with
    | Invalid_argument message -> Error message)
  with
  | Error message -> assert_failure (label ^ ": compile refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

type kind = Accept | Explicit

let kind_of outcome =
  if Eval.is_unit_success outcome then Accept
  else if Eval.string_of_outcome outcome = "Failure(\"error term\")" then
    Explicit
  else failwith ("unexpected outcome: " ^ Eval.string_of_outcome outcome)

let show = function Accept -> "accept" | Explicit -> "explicit"

let assert_kind ~label arts ctx expected =
  let got = kind_of (Eval.evaluate_validator_with_data arts ctx) in
  assert_equal ~msg:label ~printer:show expected got

let repeat_arts = lazy (compile ~label:"repeat-lower" repeat_lower)
let cast_arts = lazy (compile ~label:"upper-then-cast" upper_then_cast)

let compile_o1 ~label src =
  match
    (try
       Ok
         (Cabol_karda.Surface.compile_auto_with
            ~requested_optimization:Cabol_common.Optimization_level.O1
            ~path:(label ^ ".karda") src)
     with
    | Invalid_argument message -> Error message)
  with
  | Error message -> assert_failure (label ^ ": compile refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

let repeat_arts_o1 = lazy (compile_o1 ~label:"repeat-lower-o1" repeat_lower)
let cast_arts_o1 = lazy (compile_o1 ~label:"upper-then-cast-o1" upper_then_cast)

let outcome_string arts ctx =
  Eval.string_of_outcome (Eval.evaluate_validator_with_data arts ctx)

(** D2 reject-kind rule (2026-11-05): a non-constructor at an
    immediately-unwrapped position drops the kind probe at the default
    level, so the guarded unConstrData faults; at -O1 the named check
    stays. Value rows (second-fails, finite-true, raw-key-27) keep the
    named error at both levels, and unread positions still accept. *)
let fault_constr = "Failure(\"unConstrData: expected Constr Data\")"

let assert_default ~label arts arts_o1 ctx default_expected =
  assert_equal ~msg:label ~printer:(fun s -> s) default_expected
    (outcome_string arts ctx);
  assert_kind ~label:(label ^ "-o1") arts_o1 ctx Explicit

let test_repeat_lower _ =
  let arts = Lazy.force repeat_arts in
  let arts_o1 = Lazy.force repeat_arts_o1 in
  let datum = vesting in
  assert_kind ~label:"both-holds" arts
    (context ~datum (interval (bound (finite 2000)) (bound (finite 3000))))
    Accept;
  assert_kind ~label:"both-holds-o1" arts_o1
    (context ~datum (interval (bound (finite 2000)) (bound (finite 3000))))
    Accept;
  assert_kind ~label:"second-fails" arts
    (context ~datum (interval (bound (finite 0)) (bound (finite 3000))))
    Explicit;
  assert_kind ~label:"second-fails-o1" arts_o1
    (context ~datum (interval (bound (finite 0)) (bound (finite 3000))))
    Explicit;
  assert_default ~label:"lower-integer" arts arts_o1
    (context ~datum (interval (i 0) (bound (finite 3000))))
    fault_constr;
  (* The upper point is not read, so a non-constructor there still accepts. *)
  assert_kind ~label:"unread-upper-integer" arts
    (context ~datum (interval (bound (finite 2000)) (bound (i 0))))
    Accept;
  assert_kind ~label:"unread-upper-integer-o1" arts_o1
    (context ~datum (interval (bound (finite 2000)) (bound (i 0))))
    Accept

let test_upper_then_cast _ =
  let arts = Lazy.force cast_arts in
  let arts_o1 = Lazy.force cast_arts_o1 in
  let good = stake vesting in
  let at upper datum =
    context ~datum (interval (bound (finite 2000)) (bound upper))
  in
  assert_kind ~label:"finite-false" arts (at (finite 500) good) Accept;
  assert_kind ~label:"finite-false-o1" arts_o1 (at (finite 500) good) Accept;
  assert_kind ~label:"finite-true" arts (at (finite 3000) good) Explicit;
  assert_kind ~label:"finite-true-o1" arts_o1 (at (finite 3000) good)
    Explicit;
  assert_default ~label:"raw-integer" arts arts_o1
    (at (finite 500) (stake (i 0)))
    fault_constr;
  assert_kind ~label:"raw-key-27" arts
    (at (finite 500) (stake (constr 0 [ b (String.make 27 'b'); i 1000 ])))
    Explicit;
  assert_kind ~label:"raw-key-27-o1" arts_o1
    (at (finite 500) (stake (constr 0 [ b (String.make 27 'b'); i 1000 ])))
    Explicit;
  assert_default ~label:"upper-integer" arts arts_o1 (at (i 0) good)
    fault_constr

let suite =
  "karda-opening-scope"
  >::: [ "repeat-lower" >:: test_repeat_lower;
         "upper-then-cast" >:: test_upper_then_cast ]

let () = run_test_tt_main suite

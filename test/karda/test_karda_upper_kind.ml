(* The locked upper bound checks that the extended point is a constructor.

   Integer, list, map and bytes in its place are the script error, on a
   policy that would accept a false fence. Constructor 0 (negative
   infinity) is a false fence, including when its fields or its closure
   are malformed. A finite upper still compares. Constructor 2 is the
   same fence on this evaluator; the pinned pluc misclassifies that tag,
   so that row is a probe and not a test here. *)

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

let bound extended closure =
  constr P.Interval.Bound.constr_tag [ extended; closure ]

let closed = constr 1 []

let interval ~upper_ext ~upper_clos =
  let lower =
    bound (constr P.Interval.Extended.finite_tag [ i 0 ]) closed
  in
  constr P.Interval.constr_tag [ lower; bound upper_ext upper_clos ]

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

let context interval_data =
  let datum = constr 0 [ b key; i 1000 ] in
  let out_ref = constr 0 [ b "ref"; i 0 ] in
  let spending = constr P.ScriptInfo.spending_tag [ out_ref; just datum ] in
  constr P.ScriptContext.constr_tag
    [ constr P.TxInfo.constr_tag (tx_fields interval_data); i 0; spending ]

let source ~body =
  "imports:`PlutusV3`VestingDatumV1;\nlogic:{[tx;datum]\n" ^ body ^ " };\n"
  ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
  ^ "PlutusV3.exportValidator[`c;c];\n"

let compile ~label body =
  let src = source ~body in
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

let false_fence =
  lazy
    (compile ~label:"upper-false-fence"
       "  require[\"upper\";0b=(tx[`validity;`to]>=1000)];\n  1b\n")

let direct_fence =
  lazy
    (compile ~label:"upper-direct-fence"
       "  require[\"upper\";tx[`validity;`to]>=1000];\n  1b\n")

let finite t = constr P.Interval.Extended.finite_tag [ i t ]
let neg_inf = constr P.Interval.Extended.neg_inf_tag []

let test_finite_still_compares _ =
  let arts = Lazy.force direct_fence in
  assert_kind ~label:"finite-3000" arts
    (context (interval ~upper_ext:(finite 3000) ~upper_clos:closed))
    Accept;
  assert_kind ~label:"finite-500" arts
    (context (interval ~upper_ext:(finite 500) ~upper_clos:closed))
    Explicit

let test_infinite_neg_is_false _ =
  let arts = Lazy.force false_fence in
  assert_kind ~label:"neginf" arts
    (context (interval ~upper_ext:neg_inf ~upper_clos:closed))
    Accept;
  assert_kind ~label:"neginf-extra-field" arts
    (context
       (interval ~upper_ext:(constr P.Interval.Extended.neg_inf_tag [ i 9 ])
          ~upper_clos:closed))
    Accept;
  assert_kind ~label:"neginf-bad-closure" arts
    (context (interval ~upper_ext:neg_inf ~upper_clos:(i 0)))
    Accept;
  assert_kind ~label:"neginf-direct" (Lazy.force direct_fence)
    (context (interval ~upper_ext:neg_inf ~upper_clos:closed))
    Explicit

let test_non_constructor_rejects _ =
  let bad =
    [ ("integer", i 0);
      ("list", dlist []);
      ("map", U.Map []);
      ("bytes", b "") ]
  in
  List.iter
    (fun (name, ext) ->
      let ctx = context (interval ~upper_ext:ext ~upper_clos:closed) in
      assert_kind ~label:("false-fence-" ^ name) (Lazy.force false_fence) ctx
        Explicit;
      assert_kind ~label:("direct-" ^ name) (Lazy.force direct_fence) ctx
        Explicit)
    bad

let suite =
  "karda-upper-kind"
  >::: [ "finite-still-compares" >:: test_finite_still_compares;
         "infinite-neg-is-false" >:: test_infinite_neg_is_false;
         "non-constructor-rejects" >:: test_non_constructor_rejects ]

let () = run_test_tt_main suite

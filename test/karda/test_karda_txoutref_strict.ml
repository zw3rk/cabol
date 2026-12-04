(* The spending combinator checks the spent output reference.

   PlutusV3.spendingValidator casts spending`txOutRef` to TxOutRef.
   That cast is the language rule: constructor tag 0, exactly two
   fields, field 0 bytes (any length), field 1 integer (any integer).
   A miss ends at the script's Error term. The locked vesting fixture
   and a second program (deadline and validity only) share the check. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))

let karda_project_root =
  let rec search dir =
    let candidate = Filename.concat dir "dune-project" in
    if Sys.file_exists candidate then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then failwith "karda test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let locked_fixture_path =
  Filename.concat karda_project_root
    "test/family/locked_fc01/family_vesting_claim.karda"

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let fb (s : string) = U.B (Option.get (Residual_line_dsl.decode_hex s))
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]
let closure_data closed = constr (if closed then 1 else 0) []

type extended = Finite of int | Pos_inf

let bound_data ~closed (extended : extended) =
  let ext =
    match extended with
    | Finite t -> constr P.Interval.Extended.finite_tag [ i t ]
    | Pos_inf -> constr P.Interval.Extended.pos_inf_tag []
  in
  constr P.Interval.Bound.constr_tag [ ext; closure_data closed ]

let interval_data (lower : extended) =
  constr P.Interval.constr_tag
    [ bound_data ~closed:true lower; bound_data ~closed:true Pos_inf ]

let txinfo ~(signatories : U.data list) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ empty_list;
      empty_list;
      empty_list;
      i 0;
      empty_map;
      empty_list;
      empty_map;
      interval_data (Finite 2000);
      dlist signatories;
      empty_map;
      empty_map;
      b "tx";
      empty_map;
      empty_list;
      nothing;
      nothing ]

let vesting_datum = constr 0 [ fb pkh_a; i 1500 ]

let spending_ctx out_ref =
  let script_info =
    constr P.ScriptInfo.spending_tag [ out_ref; just vesting_datum ]
  in
  constr P.ScriptContext.constr_tag
    [ txinfo ~signatories:[ fb pkh_a ] (); i 0; script_info ]

let good_ref = constr 0 [ b "in_tx"; i 0 ]

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let compile_auto_o1 ~path src =
  try
    Ok
      (Surface.compile_auto_with
         ~requested_optimization:Cabol_common.Optimization_level.O1 ~path src)
  with
  | Invalid_argument message -> Error message

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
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

let assert_accept ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

(** The script's own Error term. A builtin fault keeps its message
    (unConstrData, tailList) and is not this outcome. *)
let assert_explicit ~label arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  assert_equal ~msg:label ~printer:(fun s -> s)
    "Failure(\"error term\")"
    (Eval.string_of_outcome outcome)

let outcome_string arts ctx =
  Eval.string_of_outcome (Eval.evaluate_validator_with_data arts ctx)

let fixture_arts =
  artifacts_of ~label:"fixture"
    (compile_auto ~path:locked_fixture_path (read_file locked_fixture_path))

let fixture_arts_o1 =
  artifacts_of ~label:"fixture-o1"
    (compile_auto_o1 ~path:locked_fixture_path (read_file locked_fixture_path))

let second_src =
  "imports:`PlutusV3`VestingDatumV1;\n"
  ^ "logic:{[tx;datum]\n"
  ^ "  require[\"open\";tx[`validity;`from]>=0];\n"
  ^ "  require[\"deadline\";datum`deadline>=0];\n" ^ "  1b\n" ^ " };\n"
  ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
  ^ "PlutusV3.exportValidator[`c;c];\n"

let second_arts =
  let path =
    Filename.concat (Filename.dirname locked_fixture_path) "txoutref_always.karda"
  in
  artifacts_of ~label:"second" (compile_auto ~path second_src)

let second_arts_o1 =
  let path =
    Filename.concat (Filename.dirname locked_fixture_path) "txoutref_always.karda"
  in
  artifacts_of ~label:"second-o1" (compile_auto_o1 ~path second_src)

let test_accept_well_formed _ =
  assert_accept ~label:"fixture" fixture_arts (spending_ctx good_ref);
  assert_accept ~label:"fixture-empty-id" fixture_arts
    (spending_ctx (constr 0 [ b ""; i 0 ]));
  assert_accept ~label:"fixture-negative-index" fixture_arts
    (spending_ctx (constr 0 [ b "in_tx"; i (-1) ]));
  assert_accept ~label:"fixture-short-id" fixture_arts
    (spending_ctx (constr 0 [ b "c01tx"; i 7 ]))

(** D2 reject-kind rule (2026-11-05): the per-shape default expectation is
    the named error except for a non-Constr reference, whose kind probe is
    dropped at default so the guarded unConstrData faults. Every shape keeps
    the named check at -O1. *)
let test_reject_reference_shapes _ =
  let named = "Failure(\"error term\")" in
  let fault_constr = "Failure(\"unConstrData: expected Constr Data\")" in
  let bad =
    [ ("reference_tag_1", constr 1 [ b "in_tx"; i 0 ], named);
      ("reference_extra_field", constr 0 [ b "in_tx"; i 0; i 1 ], named);
      ("reference_integer", i 0, fault_constr);
      ("reference_id_integer", constr 0 [ i 0; i 0 ], named);
      ("reference_index_bytes", constr 0 [ b "in_tx"; b "" ], named);
      ("reference_missing_field", constr 0 [ b "in_tx" ], named) ]
  in
  List.iter
    (fun (name, out_ref, default_expected) ->
      let ctx = spending_ctx out_ref in
      assert_equal ~msg:("fixture-" ^ name) ~printer:(fun s -> s)
        default_expected
        (outcome_string fixture_arts ctx);
      assert_explicit ~label:("fixture-" ^ name ^ "-o1") fixture_arts_o1 ctx)
    bad

let test_second_program _ =
  let named = "Failure(\"error term\")" in
  let fault_constr = "Failure(\"unConstrData: expected Constr Data\")" in
  assert_accept ~label:"second" second_arts (spending_ctx good_ref);
  assert_accept ~label:"second-o1" second_arts_o1 (spending_ctx good_ref);
  List.iter
    (fun (name, out_ref, default_expected) ->
      let ctx = spending_ctx out_ref in
      assert_equal ~msg:("second-" ^ name) ~printer:(fun s -> s)
        default_expected
        (outcome_string second_arts ctx);
      assert_explicit ~label:("second-" ^ name ^ "-o1") second_arts_o1 ctx)
    [ ("reference_integer", i 0, fault_constr);
      ("reference_tag_1", constr 1 [ b "in_tx"; i 0 ], named);
      ( "reference_extra_field",
        constr 0 [ b "in_tx"; i 0; i 9 ],
        named ) ]

let suite =
  "karda-txoutref-strict"
  >::: [ "accept-well-formed" >:: test_accept_well_formed;
         "reject-reference-shapes" >:: test_reject_reference_shapes;
         "second-program" >:: test_second_program ]

let () = run_test_tt_main suite

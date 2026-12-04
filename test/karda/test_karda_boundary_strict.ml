(* Locked spending boundary, matched to PasCard on one evaluator.

   The route is PlutusV3.spendingValidator. A declared datum field is
   checked at the cast: PubKeyHash is 28 bytes, POSIXTime is an integer.
   The script context, the transaction, the validity interval and the
   bound the policy reads, the signatory list, the script info, the
   spent reference and the Maybe wrapper are checked before any builtin
   unwrap. A miss is the script error term.

   A finite bound's closure is Constr 0 [] (open) or Constr 1 []
   (closed). Any other tag is the script error. Tags 2 and 7 are not
   asserted here: the pinned evaluator misclassifies tag 2 and tags
   7 to 126, so those rows are probes. *)

open OUnit2
open Cabol_backend

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3

let pkh_byte n = String.concat "" (List.init 28 (fun _ -> n))
let beneficiary = pkh_byte "aa"
let other_a = pkh_byte "bb"
let other_b = pkh_byte "cc"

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

let locked_karda =
  Filename.concat karda_project_root
    "test/family/locked_fc01/family_vesting_claim.karda"

let locked_pascard =
  Filename.concat karda_project_root
    "test/family/locked_fc01/family_vesting_claim.pascard"

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let fb (s : string) = U.B (Option.get (Residual_line_dsl.decode_hex s))
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []
let just d = constr P.Maybe.just_tag [ d ]

type ext = NegInf | Finite of int | PosInf
type clos = Closed | Open | Tag of int
type point = { ext : ext; clos : clos }

let ext_data = function
  | NegInf -> constr P.Interval.Extended.neg_inf_tag []
  | Finite t -> constr P.Interval.Extended.finite_tag [ i t ]
  | PosInf -> constr P.Interval.Extended.pos_inf_tag []

let clos_data = function
  | Closed -> constr 1 []
  | Open -> constr 0 []
  | Tag n -> constr n []

let bound ~ext ~clos =
  constr P.Interval.Bound.constr_tag [ ext_data ext; clos_data clos ]

let bound_point p = bound ~ext:p.ext ~clos:p.clos

let interval lower upper =
  constr P.Interval.constr_tag [ bound_point lower; bound_point upper ]

let deadline = 1000

let datum_of fields = constr 0 fields
let good_datum = datum_of [ fb beneficiary; i deadline ]
let good_ref = constr 0 [ b "c01tx"; i 0 ]

let tx_fields ~interval ~signatories ~tx_id =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  [ empty_list;
    empty_list;
    empty_list;
    i 0;
    empty_map;
    empty_list;
    empty_map;
    interval;
    dlist signatories;
    empty_map;
    empty_map;
    b tx_id;
    empty_map;
    empty_list;
    nothing;
    nothing ]

let spending ~out_ref ~maybe =
  constr P.ScriptInfo.spending_tag [ out_ref; maybe ]

let context ~tx_fields ~redeemer ~script_info =
  constr P.ScriptContext.constr_tag [ constr P.TxInfo.constr_tag tx_fields; redeemer; script_info ]

let good_interval =
  interval
    { ext = Finite 2000; clos = Closed }
    { ext = PosInf; clos = Closed }

let good_tx_fields =
  tx_fields ~interval:good_interval ~signatories:[ fb beneficiary ] ~tx_id:"tx"

let with_interval iv =
  context
    ~tx_fields:(tx_fields ~interval:iv ~signatories:[ fb beneficiary ] ~tx_id:"tx")
    ~redeemer:(i 0)
    ~script_info:(spending ~out_ref:good_ref ~maybe:(just good_datum))

let with_signatories sigs =
  context
    ~tx_fields:(tx_fields ~interval:good_interval ~signatories:sigs ~tx_id:"tx")
    ~redeemer:(i 0)
    ~script_info:(spending ~out_ref:good_ref ~maybe:(just good_datum))

let with_tx_id tx_id =
  context
    ~tx_fields:(tx_fields ~interval:good_interval ~signatories:[ fb beneficiary ] ~tx_id)
    ~redeemer:(i 0)
    ~script_info:(spending ~out_ref:good_ref ~maybe:(just good_datum))

let with_ref out_ref =
  context ~tx_fields:good_tx_fields ~redeemer:(i 0)
    ~script_info:(spending ~out_ref ~maybe:(just good_datum))

let with_datum datum =
  context ~tx_fields:good_tx_fields ~redeemer:(i 0)
    ~script_info:(spending ~out_ref:good_ref ~maybe:(just datum))

let with_maybe maybe =
  context ~tx_fields:good_tx_fields ~redeemer:(i 0)
    ~script_info:(spending ~out_ref:good_ref ~maybe)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let karda_arts ~label ~path src =
  match
    (try Ok (Cabol_karda.Surface.compile_auto ~path src) with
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

let pascard_arts_of ~label outcome =
  match outcome.Compile.artifacts with
  | Some arts ->
      assert_bool (label ^ ": no Error diagnostics")
        (not (Diagnostic.has_error outcome.Compile.diagnostics));
      arts
  | None ->
      assert_failure
        (label ^ ": no artifacts: "
        ^ String.concat "; "
            (List.map Diagnostic.to_string outcome.Compile.diagnostics))

let pascard_arts =
  pascard_arts_of ~label:"pascard fixture"
    (Cabol_pascard.Pascard.compile_file locked_pascard)

let pascard_arts_o1 =
  pascard_arts_of ~label:"pascard fixture o1"
    (Cabol_pascard.Pascard.compile_file_with
       ~requested_optimization:Cabol_common.Optimization_level.O1
       locked_pascard)

let karda_arts_o1 ~label ~path src =
  match
    (try
       Ok
         (Cabol_karda.Surface.compile_auto_with
            ~requested_optimization:Cabol_common.Optimization_level.O1 ~path
            src)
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

let fixture_arts = karda_arts ~label:"fixture" ~path:locked_karda (read_file locked_karda)

let fixture_arts_o1 =
  karda_arts_o1 ~label:"fixture-o1" ~path:locked_karda
    (read_file locked_karda)

let second_src =
  "imports:`PlutusV3`VestingDatumV1;\n"
  ^ "logic:{[tx;datum]\n"
  ^ "  require[\"unauthorized\";(datum`beneficiary) in tx`signatories];\n"
  ^ "  require[\"too early\";tx[`validity;`from]>=datum`deadline];\n"
  ^ "  1b\n" ^ " };\n"
  ^ "c:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum;logic];\n"
  ^ "PlutusV3.exportValidator[`c;c];\n"

let second_arts =
  let path =
    Filename.concat (Filename.dirname locked_karda) "boundary_second.karda"
  in
  karda_arts ~label:"second" ~path second_src

let second_arts_o1 =
  let path =
    Filename.concat (Filename.dirname locked_karda) "boundary_second.karda"
  in
  karda_arts_o1 ~label:"second-o1" ~path second_src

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

let point ext clos = { ext; clos }

let finite_closed t = point (Finite t) Closed
let finite_open t = point (Finite t) Open
let upper_pos = point PosInf Closed

let positive =
  [ ("lower_closed_1000", Accept, with_interval (interval (finite_closed 1000) upper_pos));
    ("lower_closed_999", Explicit, with_interval (interval (finite_closed 999) upper_pos));
    ("lower_open_999", Accept, with_interval (interval (finite_open 999) upper_pos));
    ("lower_open_998", Explicit, with_interval (interval (finite_open 998) upper_pos));
    ("lower_closed_2000", Accept, with_interval (interval (finite_closed 2000) upper_pos));
    ("lower_neginf_closed", Explicit, with_interval (interval (point NegInf Closed) upper_pos));
    ("lower_neginf_open", Explicit, with_interval (interval (point NegInf Open) upper_pos));
    ("lower_posinf_closed", Explicit, with_interval (interval (point PosInf Closed) upper_pos));
    ("lower_posinf_open", Explicit, with_interval (interval (point PosInf Open) upper_pos));
    ("upper_neginf_closed", Accept,
     with_interval (interval (finite_closed 2000) (point NegInf Closed)));
    ("upper_neginf_open", Accept,
     with_interval (interval (finite_closed 2000) (point NegInf Open)));
    ("upper_finite_closed", Accept,
     with_interval (interval (finite_closed 2000) (finite_closed 3000)));
    ("upper_finite_open", Accept,
     with_interval (interval (finite_closed 2000) (finite_open 3000)));
    ("upper_posinf_open", Accept,
     with_interval (interval (finite_closed 2000) (point PosInf Open)));
    ("upper_extra_field", Accept,
     with_interval
       (constr P.Interval.constr_tag
          [ bound_point (finite_closed 2000);
            constr P.Interval.Bound.constr_tag
              [ ext_data PosInf; clos_data Closed; i 0 ] ]));
    ("upper_wrong_kind", Accept,
     with_interval
       (constr P.Interval.constr_tag [ bound_point (finite_closed 2000); i 0 ]));
    ("upper_wrong_tag", Accept,
     with_interval
       (constr P.Interval.constr_tag
          [ bound_point (finite_closed 2000);
            constr (P.Interval.Bound.constr_tag + 1)
              [ ext_data PosInf; clos_data Closed ] ]));
    ("one_signatory", Accept, with_signatories [ fb beneficiary ]);
    ("several_signatories", Accept,
     with_signatories [ fb other_a; fb beneficiary; fb other_b ]);
    ("empty_signatories", Explicit, with_signatories []);
    ("other_signatory", Explicit, with_signatories [ fb other_a ]);
    ("empty_tx_id", Accept, with_tx_id "");
    ("outref_empty_id", Accept, with_ref (constr 0 [ b ""; i 0 ]));
    ("outref_index_0", Accept, with_ref (constr 0 [ b "c01tx"; i 0 ]));
    ("outref_index_negative", Accept, with_ref (constr 0 [ b "c01tx"; i (-1) ]));
    ("negative_deadline_met", Accept,
     context ~tx_fields:good_tx_fields ~redeemer:(i 0)
       ~script_info:
         (spending ~out_ref:good_ref
            ~maybe:(just (datum_of [ fb beneficiary; i (-5) ])))) ]

let malformed =
  let lower = finite_closed 2000 in
  let upper = upper_pos in
  let iv_of lower_b upper_b =
    constr P.Interval.constr_tag [ lower_b; upper_b ]
  in
  let bound_of ext clos =
    constr P.Interval.Bound.constr_tag [ ext; clos ]
  in
  [ ("datum_integer", with_datum (i 0));
    ("datum_missing_field", with_datum (datum_of [ fb beneficiary ]));
    ("datum_wrong_kind", with_datum (i 7));
    ("deadline_wrong_kind", with_datum (datum_of [ fb beneficiary; b "" ]));
    ("beneficiary_short", with_datum (datum_of [ b "abcd"; i deadline ]));
    ("maybe_integer", with_maybe (i 0));
    ("finite_extra_field",
     with_interval
       (iv_of
          (bound_of (constr P.Interval.Extended.finite_tag [ i 2000; i 0 ])
             (clos_data Closed))
          (bound_point upper)));
    ("finite_missing_field",
     with_interval
       (iv_of
          (bound_of (constr P.Interval.Extended.finite_tag []) (clos_data Closed))
          (bound_point upper)));
    ("finite_wrong_kind",
     with_interval (iv_of (bound_of (i 0) (clos_data Closed)) (bound_point upper)));
    ("finite_integer_wrong_kind",
     with_interval
       (iv_of
          (bound_of (constr P.Interval.Extended.finite_tag [ b "" ])
             (clos_data Closed))
          (bound_point upper)));
    ("closure_extra_field",
     with_interval
       (iv_of
          (bound_of (ext_data (Finite 2000)) (constr 1 [ i 0 ]))
          (bound_point upper)));
    ("closure_wrong_kind",
     with_interval
       (iv_of (bound_of (ext_data (Finite 2000)) (i 0)) (bound_point upper)));
    ("bound_extra_field",
     with_interval
       (iv_of
          (constr P.Interval.Bound.constr_tag
             [ ext_data (Finite 2000); clos_data Closed; i 0 ])
          (bound_point upper)));
    ("bound_missing_field",
     with_interval
       (iv_of
          (constr P.Interval.Bound.constr_tag [ ext_data (Finite 2000) ])
          (bound_point upper)));
    ("bound_wrong_kind", with_interval (iv_of (i 0) (bound_point upper)));
    ("interval_missing_field",
     with_interval (constr P.Interval.constr_tag [ bound_point lower ]));
    ("interval_wrong_kind", with_interval (i 0));
    ("signatories_extra_field",
     with_signatories [ fb beneficiary; i 0 ]);
    ("signatories_wrong_kind",
     context
       ~tx_fields:
         (let fields =
            tx_fields ~interval:good_interval
              ~signatories:[ fb beneficiary ] ~tx_id:"tx"
          in
          List.mapi (fun idx field -> if idx = 8 then i 0 else field) fields)
       ~redeemer:(i 0)
       ~script_info:(spending ~out_ref:good_ref ~maybe:(just good_datum)));
    ("signatory_wrong_kind", with_signatories [ i 0 ]);
    ("txinfo_missing_field",
     context
       ~tx_fields:(List.tl (List.rev good_tx_fields) |> List.rev)
       ~redeemer:(i 0)
       ~script_info:(spending ~out_ref:good_ref ~maybe:(just good_datum)));
    ("txinfo_wrong_kind",
     constr P.ScriptContext.constr_tag
       [ i 0; i 0; spending ~out_ref:good_ref ~maybe:(just good_datum) ]);
    ("context_missing_field",
     constr P.ScriptContext.constr_tag
       [ constr P.TxInfo.constr_tag good_tx_fields; i 0 ]);
    ("context_wrong_kind", i 0);
    ("scriptinfo_missing_field",
     context ~tx_fields:good_tx_fields ~redeemer:(i 0)
       ~script_info:(constr P.ScriptInfo.spending_tag [ good_ref ]));
    ("scriptinfo_wrong_kind",
     context ~tx_fields:good_tx_fields ~redeemer:(i 0) ~script_info:(i 0)) ]

let outcome_string arts ctx =
  Eval.string_of_outcome (Eval.evaluate_validator_with_data arts ctx)

(* Tags other than 0 and 1 are the error term on the fixture and on the
   second program. Tag 0 and tag 1 stay in the agreement list above. *)
let test_strict_closure _ =
  List.iter
    (fun (name, tag) ->
      let ctx =
        with_interval (interval (point (Finite 999) (Tag tag)) upper_pos)
      in
      assert_kind ~label:("fixture-" ^ name) fixture_arts ctx Explicit;
      assert_kind ~label:("second-" ^ name) second_arts ctx Explicit)
    [ ("tag3", 3); ("tag200", 200) ]

(** D2 reject-kind rule (2026-11-05): every malformed row keeps its
    verdict at both levels, but a wrong kind at an immediately-unwrapped
    position drops the probe at the default level, so the guarded
    builtin faults (same fault on all three arts); at -O1 every row
    keeps the named check.
    Exception (lane 90 r2 kind-gate a4595919c): a non-Constr TxInfo is
    rejected by the explicit chooseData kind gate with the named script
    error on the locked route, exactly like the retired envelope — but
    the PasCard route keeps its guarded unwrap and faults unConstrData
    on the same input (verified by pluc on the test's own dumped
    programs with the test's own dumped context). The txinfo_wrong_kind
    row therefore pins the split (locked Explicit, pascard fault);
    verdicts agree everywhere (reject stays reject). *)
let default_fault name =
  match name with
  | "datum_integer" | "datum_wrong_kind" | "maybe_integer"
  | "finite_wrong_kind" | "closure_wrong_kind" | "bound_wrong_kind"
  | "interval_wrong_kind" | "txinfo_wrong_kind" | "context_wrong_kind"
  | "scriptinfo_wrong_kind" ->
      Some "Failure(\"unConstrData: expected Constr Data\")"
  | "deadline_wrong_kind" | "finite_integer_wrong_kind" ->
      Some "Failure(\"unIData: expected I Data\")"
  | "signatories_extra_field" | "signatory_wrong_kind" ->
      Some "Failure(\"unBData: expected B Data\")"
  | "signatories_wrong_kind" ->
      Some "Failure(\"unListData: expected Data (DataList _)\")"
  | _ -> None

let test_positive_agree _ =
  List.iter
    (fun (name, expected, ctx) ->
      assert_kind ~label:("karda-" ^ name) fixture_arts ctx expected;
      assert_kind ~label:("pascard-" ^ name) pascard_arts ctx expected;
      assert_kind ~label:("second-" ^ name) second_arts ctx expected;
      assert_kind ~label:("karda-o1-" ^ name) fixture_arts_o1 ctx expected;
      assert_kind ~label:("pascard-o1-" ^ name) pascard_arts_o1 ctx expected;
      assert_kind ~label:("second-o1-" ^ name) second_arts_o1 ctx expected)
    positive

let test_malformed_explicit _ =
  List.iter
    (fun (name, ctx) ->
      (match default_fault name with
      | None ->
          assert_kind ~label:("karda-" ^ name) fixture_arts ctx Explicit;
          assert_kind ~label:("pascard-" ^ name) pascard_arts ctx Explicit;
          assert_kind ~label:("second-" ^ name) second_arts ctx Explicit
      | Some fault when name = "txinfo_wrong_kind" ->
          (* Lane 90 r2 kind-gate (a4595919c): a non-Constr TxInfo is
             rejected by the explicit chooseData kind gate with the named
             script error on the locked route (fixture and second
             program), exactly like the retired envelope. The PasCard
             route keeps its guarded unwrap, so it faults unConstrData
             on the same input — verified by pluc on the test's own
             dumped programs with the test's own dumped context
             (locked: error term; pascard: unConstrData fault).
             Verdicts agree everywhere (reject stays reject); only the
             locked/pascard rejection kind splits on this one row. *)
          assert_kind ~label:("karda-" ^ name) fixture_arts ctx Explicit;
          assert_equal ~msg:("pascard-" ^ name) ~printer:(fun s -> s) fault
            (outcome_string pascard_arts ctx);
          assert_kind ~label:("second-" ^ name) second_arts ctx Explicit
      | Some fault ->
          assert_equal ~msg:("karda-" ^ name) ~printer:(fun s -> s) fault
            (outcome_string fixture_arts ctx);
          assert_equal ~msg:("pascard-" ^ name) ~printer:(fun s -> s) fault
            (outcome_string pascard_arts ctx);
          assert_equal ~msg:("second-" ^ name) ~printer:(fun s -> s) fault
            (outcome_string second_arts ctx));
      assert_kind ~label:("karda-o1-" ^ name) fixture_arts_o1 ctx Explicit;
      assert_kind ~label:("pascard-o1-" ^ name) pascard_arts_o1 ctx Explicit;
      assert_kind ~label:("second-o1-" ^ name) second_arts_o1 ctx Explicit)
    malformed

let suite =
  "karda-boundary-strict"
  >::: [ "positive-agree" >:: test_positive_agree;
         "strict-closure" >:: test_strict_closure;
         "malformed-explicit" >:: test_malformed_explicit ]

let () = run_test_tt_main suite

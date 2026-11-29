(* Reviewer-probe regression suite (lane 90 r40, work order item (0)).

   Every reviewer probe from T/l90-karda/review-r22 through review-r39
   (txid, width, slice, key-slot, fault, R1/W001, own-txid, cast,
   dispatch) is pinned here with its expected outcome at check, default,
   and -O1: either a located refusal code or a clean compile. The probe
   sources and expectations live in the GENERATED sibling module
   Test_karda_reviewer_probe_rows (regenerate with
   scripts/test/family/gen_reviewer_probe_suite.py); this module runs
   the matrix and adds live pluc verdicts on canonical fixtures for a
   representative accept/reject sample.

   Mode notes: karda check drives Surface.compile_auto (see the header
   comment of test_karda_locked_route.ml), so the check and default
   legs share that route; the O1 leg uses Surface.compile_auto_with O1.
   All three legs are asserted separately so a future divergence fails
   loudly on the leg that moved.
*)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module U = Cabol_uplc.Uplc_ast
module P = Cabol_common.Plutus_v3
module Rows = Test_karda_reviewer_probe_rows

(* ------------------------------------------------------------------ *)
(* Compile helpers (test_karda_locked_route.ml exemplar)               *)
(* ------------------------------------------------------------------ *)

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let compile_o1 ~label src =
  try
    Ok
      (Surface.compile_auto_with
         ~requested_optimization:Cabol_common.Optimization_level.O1
         ~path:(label ^ "-O1.karda") src)
  with Invalid_argument message -> Error message

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure (label ^ ": no artifacts despite clean compile"))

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

(* ------------------------------------------------------------------ *)
(* V3 Data fixture builders (test_karda_validity_upper.ml exemplar,    *)
(* extended with an input-txid override for the txid live rows)        *)
(* ------------------------------------------------------------------ *)

let pkh_a = String.concat "" (List.init 28 (fun _ -> "aa"))
let pkh_b = String.concat "" (List.init 28 (fun _ -> "bb"))

let constr tag fields = U.Constr (Z.of_int tag, fields)
let b s = U.B (Bytes.of_string s)
let fb (s : string) = U.B (Option.get (Residual_line_dsl.decode_hex s))
let i n = U.I (Z.of_int n)
let dlist xs = U.DataList xs
let nothing = constr P.Maybe.nothing_tag []

type extended = Finite of int | Pos_inf

let bound_data ~closed (extended : extended) =
  let ext =
    match extended with
    | Finite t -> constr P.Interval.Extended.finite_tag [ i t ]
    | Pos_inf -> constr P.Interval.Extended.pos_inf_tag []
  in
  constr P.Interval.Bound.constr_tag
    [ ext; constr (if closed then 1 else 0) [] ]

let interval_data ~(lower_closed : bool) (lower : extended)
    ~(upper_closed : bool) (upper : extended) =
  constr P.Interval.constr_tag
    [ bound_data ~closed:lower_closed lower;
      bound_data ~closed:upper_closed upper ]

let value_map lovelace = U.Map [ (b "", U.Map [ (b "", i lovelace) ]) ]
let no_output_datum = constr P.OutputDatum.no_datum_tag []
let ledger_address pkh = constr 0 [ constr 0 [ fb pkh ]; nothing ]
let txout address value =
  constr P.TxOut.constr_tag
    [ ledger_address address; value; no_output_datum; nothing ]

let txin_at ~txid address value =
  constr 0 [ constr 0 [ b txid; i 0 ]; txout address value ]

let txinfo_at ~input_txid ~(valid_range : U.data)
    ~(signatories : U.data list) () =
  let empty_list = dlist [] in
  let empty_map = U.Map [] in
  constr P.TxInfo.constr_tag
    [ dlist [ txin_at ~txid:input_txid pkh_b (value_map 10) ];
      empty_list;
      dlist [ txout pkh_b (value_map 5) ];
      i 0;
      empty_map;
      empty_list;
      empty_map;
      valid_range;
      dlist signatories;
      empty_map;
      empty_map;
      b "locked-route-teaching-tx";
      empty_map;
      empty_list;
      nothing;
      nothing ]

let spending_ctx_at ?(redeemer = i 0) ~input_txid
    ~(signatories : U.data list) () =
  let txinfo_data =
    txinfo_at ~input_txid
      ~valid_range:
        (interval_data ~lower_closed:true (Finite 2000) ~upper_closed:true
           Pos_inf)
      ~signatories ()
  in
  let script_info =
    constr P.ScriptInfo.spending_tag
      [ constr 0 [ b "in_tx"; i 0 ]; nothing ]
  in
  constr P.ScriptContext.constr_tag [ txinfo_data; redeemer; script_info ]

(* ------------------------------------------------------------------ *)
(* Expectation matrix                                                  *)
(* ------------------------------------------------------------------ *)

let check_expectation ~label ~mode compile_result (expected : Rows.expectation)
    =
  match (compile_result, expected) with
  | Ok (outcome : Compile.compile_outcome), Rows.Compile ->
      assert_bool (label ^ ": " ^ mode ^ ": no artifacts")
        (Option.is_some outcome.Compile.artifacts)
  | Ok _, Rows.Refuse code ->
      assert_failure
        (label ^ ": " ^ mode ^ ": expected refusal " ^ code
       ^ ", compiled cleanly")
  | Error message, Rows.Compile ->
      assert_failure
        (label ^ ": " ^ mode ^ ": expected compile, refused: " ^ message)
  | Error message, Rows.Refuse code ->
      assert_bool
        (label ^ ": " ^ mode ^ ": expected code " ^ code ^ " in: " ^ message)
        (contains_sub ~sub:code message);
      assert_bool
        (label ^ ": " ^ mode ^ ": expected located span in: " ^ message)
        (contains_sub ~sub:"line " message)

let group_key (row : Rows.row) =
  match String.split_on_char '/' row.Rows.id with
  | round :: subdir :: _ -> round ^ "/" ^ subdir
  | _ -> "misc"

let matrix_test ~mode ~mode_name ~compile rows _ =
  List.iter
    (fun (row : Rows.row) ->
      let label = "probe-" ^ mode_name ^ ":" ^ row.Rows.id in
      let expected =
        match mode with
        | `Check -> row.Rows.check
        | `Default -> row.Rows.default
        | `O1 -> row.Rows.o1
      in
      let result = compile ~label row.Rows.source in
      check_expectation ~label ~mode:mode_name result expected)
    rows

let matrix_tests =
  let groups =
    List.fold_left
      (fun acc (row : Rows.row) ->
        let key = group_key row in
        let prev =
          match List.assoc_opt key acc with Some rs -> rs | None -> []
        in
        (key, row :: prev) :: List.remove_assoc key acc)
      [] Rows.rows
  in
  let groups = List.sort (fun (a, _) (b, _) -> String.compare a b) groups in
  let groups = List.map (fun (k, rs) -> (k, List.rev rs)) groups in
  List.concat_map
    (fun (key, rs) ->
      [ (key ^ ":check")
        >:: matrix_test ~mode:`Check ~mode_name:"check"
             ~compile:(fun ~label src ->
               compile_auto ~path:(label ^ ".karda") src)
             rs;
        (key ^ ":default")
        >:: matrix_test ~mode:`Default ~mode_name:"default"
             ~compile:(fun ~label src ->
               compile_auto ~path:(label ^ ".karda") src)
             rs;
        (key ^ ":o1")
        >:: matrix_test ~mode:`O1 ~mode_name:"-O1" ~compile:compile_o1 rs
      ])
    groups

let test_row_count _ =
  assert_equal ~printer:string_of_int
    ~msg:
      "probe row count moved: if deliberate, regenerate rows with \
       scripts/test/family/gen_reviewer_probe_suite.py and update this pin"
    1552 (List.length Rows.rows);
  assert_equal ~printer:string_of_int
    ~msg:"Rows.row_count disagrees with List.length Rows.rows"
    (List.length Rows.rows) Rows.row_count

(* ------------------------------------------------------------------ *)
(* Live sample: compile + pluc verdict on canonical fixtures           *)
(*                                                                     *)
(* Each probe below is looked up from the pinned matrix rows by id,    *)
(* so the live verdicts test exactly the sources the matrix pins.      *)
(* Fixtures: the default teaching input carries out-ref id "in_tx";    *)
(* the 0x11 fixture carries a 32-byte 0x11 out-ref id matching the     *)
(* probes' 64-hex needle.                                              *)
(* ------------------------------------------------------------------ *)

let live_source id =
  match List.find_opt (fun (r : Rows.row) -> r.Rows.id = id) Rows.rows with
  | Some r -> r.Rows.source
  | None -> assert_failure ("live probe id not in matrix: " ^ id)

let compile_live ~label src =
  ( artifacts_of ~label (compile_auto ~path:(label ^ ".karda") src),
    artifacts_of ~label:(label ^ "-O1") (compile_o1 ~label src) )

let key_ab = String.concat "" (List.init 28 (fun _ -> "ab"))
let txid_11 = String.make 32 '\x11'

let ctx_default ~signatories ?(redeemer = i 0) () =
  spending_ctx_at ~input_txid:"in_tx" ~signatories ~redeemer ()

let ctx_txid11 ~signatories ?(redeemer = i 0) () =
  spending_ctx_at ~input_txid:txid_11 ~signatories ~redeemer ()

let live_sig_member _ =
  (* r22/probes/o_sig_member.karda requires 0xab*28 in signatories. *)
  let src = live_source "r22/probes/o_sig_member.karda" in
  let arts, arts_o1 = compile_live ~label:"live-sig-member" src in
  assert_accept ~label:"live-sig-member-accept" arts
    (ctx_default ~signatories:[ fb key_ab ] ());
  assert_accept ~label:"live-sig-member-accept-O1" arts_o1
    (ctx_default ~signatories:[ fb key_ab ] ());
  assert_reject ~label:"live-sig-member-reject" arts
    (ctx_default ~signatories:[ fb pkh_a ] ());
  assert_reject ~label:"live-sig-member-reject-O1" arts_o1
    (ctx_default ~signatories:[ fb pkh_a ] ())

let live_in_sigs _ =
  (* r22/probes/m_in_sigs.karda requires an input txid in signatories;
     the default input's out-ref id is "in_tx". *)
  let src = live_source "r22/probes/m_in_sigs.karda" in
  let arts, arts_o1 = compile_live ~label:"live-in-sigs" src in
  assert_accept ~label:"live-in-sigs-accept" arts
    (ctx_default ~signatories:[ b "in_tx" ] ());
  assert_accept ~label:"live-in-sigs-accept-O1" arts_o1
    (ctx_default ~signatories:[ b "in_tx" ] ());
  assert_reject ~label:"live-in-sigs-reject" arts
    (ctx_default ~signatories:[ fb pkh_a ] ());
  assert_reject ~label:"live-in-sigs-reject-O1" arts_o1
    (ctx_default ~signatories:[ fb pkh_a ] ())

let live_in64 _ =
  (* r22/probes/m_in64.karda matches input txids against the 64-hex
     needle 0x11*32: the default "in_tx" input rejects, a 0x11 input
     accepts. *)
  let src = live_source "r22/probes/m_in64.karda" in
  let arts, arts_o1 = compile_live ~label:"live-in64" src in
  assert_reject ~label:"live-in64-reject-default" arts
    (ctx_default ~signatories:[] ());
  assert_reject ~label:"live-in64-reject-default-O1" arts_o1
    (ctx_default ~signatories:[] ());
  assert_accept ~label:"live-in64-accept" arts
    (ctx_txid11 ~signatories:[] ());
  assert_accept ~label:"live-in64-accept-O1" arts_o1
    (ctx_txid11 ~signatories:[] ())

let live_ctrl_direct64 _ =
  (* r23/probes/oa_ctrl_direct64.karda dispatches on Constr 0 [] and
     then matches input txids against 0x11*32. *)
  let src = live_source "r23/probes/oa_ctrl_direct64.karda" in
  let go = constr 0 [] in
  let arts, arts_o1 = compile_live ~label:"live-ctrl-direct64" src in
  assert_accept ~label:"live-ctrl-direct64-accept" arts
    (ctx_txid11 ~signatories:[] ~redeemer:go ());
  assert_accept ~label:"live-ctrl-direct64-accept-O1" arts_o1
    (ctx_txid11 ~signatories:[] ~redeemer:go ());
  assert_reject ~label:"live-ctrl-direct64-reject-action" arts
    (ctx_txid11 ~signatories:[] ~redeemer:(constr 5 []) ());
  assert_reject ~label:"live-ctrl-direct64-reject-action-O1" arts_o1
    (ctx_txid11 ~signatories:[] ~redeemer:(constr 5 []) ());
  assert_reject ~label:"live-ctrl-direct64-reject-txid" arts
    (ctx_default ~signatories:[] ~redeemer:go ());
  assert_reject ~label:"live-ctrl-direct64-reject-txid-O1" arts_o1
    (ctx_default ~signatories:[] ~redeemer:go ())

let live_id_scalar64 _ =
  (* r23/probes/oa_id_scalar64.karda: the id-helper twin of the above
     (dispatches on Constr 0 [] first). *)
  let src = live_source "r23/probes/oa_id_scalar64.karda" in
  let go = constr 0 [] in
  let arts, arts_o1 = compile_live ~label:"live-id-scalar64" src in
  assert_accept ~label:"live-id-scalar64-accept" arts
    (ctx_txid11 ~signatories:[] ~redeemer:go ());
  assert_accept ~label:"live-id-scalar64-accept-O1" arts_o1
    (ctx_txid11 ~signatories:[] ~redeemer:go ());
  assert_reject ~label:"live-id-scalar64-reject" arts
    (ctx_default ~signatories:[] ~redeemer:go ());
  assert_reject ~label:"live-id-scalar64-reject-O1" arts_o1
    (ctx_default ~signatories:[] ~redeemer:go ())

(* Lane 90 r41 (review r40 B1): a known [bytes[`at]] index outside the
   builtin's integer range faults on an Unknown-width (ledger) subject,
   matching the slice-start rule. The sources below are the review-r40
   B1 probes verbatim (template with the index filled in): the three
   dead probes refuse located KARD-E2823 at check, default and -O1, and
   the live twins (in-range 27 and 0, huge-but-fitting max-Int64) compile
   at all three legs. Live accept verdicts ([Rewarding(a28)] and
   [Rewarding(K)] accept; max64 rejects everywhere) are verified with the
   pinned pluc; see the r41 report. *)

let r41_at_ledger_source idx =
  String.concat "\n"
    [ "imports:`PlutusV3`BeneficiaryDatumV1;";
      "claimReward:{[tx;cred]";
      "  require[\"t\"; bytes[`len(cred`beneficiary)] = 28 + 0 * \
       bytes[`at(cred`beneficiary;" ^ idx ^ ")]];";
      "  1b";
      " };";
      "compiledValidator:PlutusV3.rewardingValidator[";
      "  BeneficiaryDatumV1.BeneficiaryDatum;";
      "  claimReward";
      " ];";
      "PlutusV3.exportValidator[`compiledValidator;compiledValidator];" ]

let assert_r41_refuse ~label src =
  let check legs =
    List.iter
      (fun (mode, compile) ->
        match compile ~label src with
        | Ok _ ->
            assert_failure
              (label ^ ": " ^ mode ^ ": expected refusal, compiled cleanly")
        | Error message ->
            assert_bool
              (label ^ ": " ^ mode ^ ": expected code KARD-E2823 in: "
             ^ message)
              (contains_sub ~sub:"KARD-E2823" message);
            assert_bool
              (label ^ ": " ^ mode ^ ": expected located span in: " ^ message)
              (contains_sub ~sub:"line " message))
      legs
  in
  let compile_default ~label src = compile_auto ~path:(label ^ ".karda") src in
  check
    [ ("check", compile_default);
      ("default", compile_default);
      ("-O1", compile_o1) ]

let assert_r41_compile ~label src =
  let compile_default ~label src = compile_auto ~path:(label ^ ".karda") src in
  List.iter
    (fun (mode, compile) ->
      match compile ~label src with
      | Ok (outcome : Compile.compile_outcome) ->
          assert_bool
            (label ^ ": " ^ mode ^ ": expected artifacts")
            (Option.is_some outcome.Compile.artifacts)
      | Error message ->
          assert_failure
            (label ^ ": " ^ mode ^ ": expected compile, refused: " ^ message))
    [ ("check", compile_default);
      ("default", compile_default);
      ("-O1", compile_o1) ]

let test_r41_at_ledger_probes _ =
  List.iter
    (fun (tag, idx) ->
      assert_r41_refuse ~label:("r41-at-ledger-" ^ tag)
        (r41_at_ledger_source idx))
    [ ("2p63", "2147483648 * 2147483648 * 2");
      ("2p63-lit", "9223372036854775808");
      ("2p64", "18446744073709551616") ];
  List.iter
    (fun (tag, idx) ->
      assert_r41_compile ~label:("r41-at-ledger-live-" ^ tag)
        (r41_at_ledger_source idx))
    [ ("27", "27"); ("0", "0"); ("max64", "9223372036854775807") ]

let suite =
  "reviewer-probes-r40"
  >::: ([ "row-count" >:: test_row_count;
          "r41-at-ledger-probes" >:: test_r41_at_ledger_probes;
          "live-sig-member" >:: live_sig_member;
          "live-in-sigs" >:: live_in_sigs;
          "live-in64" >:: live_in64;
          "live-ctrl-direct64" >:: live_ctrl_direct64;
          "live-id-scalar64" >:: live_id_scalar64 ]
        @ matrix_tests)

let () = run_test_tt_main suite

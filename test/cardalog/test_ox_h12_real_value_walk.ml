(** OX-H12 — canonical Plutus V3 nested-Map Value walk and bounded ABI.

    Compiles one retained residual per test group and evaluates mutants
    against that same artifact. Tests call only shipped
    [Cabol_cardalog.Relcore] entry points. *)

open OUnit2

module Rel = Cabol_cardalog.Relcore
module Eval = Cabol_backend.Eval_reference
module Diag = Cabol_backend.Diagnostic
module U = Cabol_uplc.Uplc_ast
module L = Cabol_kernel.Script_context.Layout
module Fx = Cabol_kernel.Sc_fixture

let contains_substr hay needle =
  let n = String.length needle in
  let len = String.length hay in
  let rec loop i =
    i + n <= len && (String.sub hay i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let count_substr hay needle =
  let n = String.length needle in
  let len = String.length hay in
  let rec loop i acc =
    if i + n > len then acc
    else if String.sub hay i n = needle then loop (i + n) (acc + 1)
    else loop (i + 1) acc
  in
  loop 0 0

let assert_unit ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected unit success; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_unit_success ev)

let assert_failure_outcome ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected Failure; got %s" msg
       (Eval.string_of_outcome ev))
    (Eval.is_failure ev)

let assert_not_unsupported ~msg ev =
  assert_bool
    (Printf.sprintf "%s: must not be Unsupported; got %s" msg
       (Eval.string_of_outcome ev))
    (not (Eval.is_unsupported ev))

let empty_bytes = Bytes.of_string ""
let ada_key = U.B empty_bytes
let ada_qty n = U.I (Z.of_int n)

let ada_only n =
  U.Map [ (ada_key, U.Map [ (ada_key, ada_qty n) ]) ]

let compile_outputs_sum ~name ~threshold ~max_outputs =
  Rel.compile_residual_sc_outputs_sum ~name ~threshold ~max_outputs ()

let artifact_of ~name ~threshold ~max_outputs =
  let out = compile_outputs_sum ~name ~threshold ~max_outputs in
  match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diag.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "%s: expected artifacts; diags=[%s]" name diags)
  | Some arts ->
      assert_bool (name ^ ": uplc non-empty") (String.length arts.uplc_text > 0);
      assert_bool (name ^ ": no compiler Error")
        (not (Diag.has_error out.diagnostics));
      arts

let eval_arts arts ctx = Eval.evaluate_validator_with_data arts ctx

let spending_fixture = Fx.c01_accept_fixture ()

let ctx_of ~output_lovelaces =
  Fx.to_script_context_data ~output_lovelaces spending_fixture

let with_script_info script_info = function
  | U.Constr (tag, [ txinfo; redeemer; _si ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "H12: ScriptContext is not Constr [TxInfo; Redeemer; ScriptInfo]"

let with_sc_fields fields = function
  | U.Constr (tag, _) -> U.Constr (tag, fields)
  | _ -> assert_failure "H12: ScriptContext is not Constr"

let with_sc_tag tag = function
  | U.Constr (_, fields) -> U.Constr (tag, fields)
  | _ -> assert_failure "H12: ScriptContext is not Constr"

let map_txinfo f = function
  | U.Constr (sc_tag, txinfo :: rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          U.Constr (sc_tag, U.Constr (ti_tag, f fields) :: rest)
      | _ -> assert_failure "H12: TxInfo is not Constr")
  | _ -> assert_failure "H12: ScriptContext is not Constr [TxInfo; …]"

let with_txinfo_tag tag ctx =
  match ctx with
  | U.Constr (sc_tag, U.Constr (_, fields) :: rest) ->
      U.Constr (sc_tag, U.Constr (tag, fields) :: rest)
  | _ -> assert_failure "H12: cannot retag TxInfo"

let map_txouts f = function
  | U.Constr (sc_tag, txinfo :: rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi
              (fun i field ->
                if i <> L.TxInfo.outputs then field
                else
                  match field with
                  | U.DataList outs -> U.DataList (List.mapi f outs)
                  | _ -> assert_failure "H12: outputs is not DataList")
              fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: rest)
      | _ -> assert_failure "H12: TxInfo is not Constr")
  | _ -> assert_failure "H12: ScriptContext is not Constr [TxInfo; …]"

let set_output_values values ctx =
  map_txouts (fun i o ->
      match o with
      | U.Constr (tag, addr :: _value :: rest) ->
          let value =
            match List.nth_opt values i with
            | Some v -> v
            | None -> assert_failure "H12: missing replacement Value"
          in
          U.Constr (tag, addr :: value :: rest)
      | _ -> assert_failure "H12: TxOut is not Constr [addr; Value; …]")
    ctx

let with_txout_tag tag ctx =
  map_txouts (fun _i o ->
      match o with
      | U.Constr (_, fields) -> U.Constr (tag, fields)
      | _ -> assert_failure "H12: TxOut is not Constr")
    ctx

let with_txout_fields f ctx =
  map_txouts (fun _i o ->
      match o with
      | U.Constr (tag, fields) -> U.Constr (tag, f fields)
      | _ -> assert_failure "H12: TxOut is not Constr")
    ctx

let diagnostic_codes out =
  List.map (fun d -> d.Diag.code) out.Cabol_backend.Compile.diagnostics

let assert_code ~msg out code =
  assert_equal ~msg ~printer:(String.concat ",") [ code ] (diagnostic_codes out)

let assert_no_artifact ~msg out =
  assert_equal ~msg None out.Cabol_backend.Compile.artifacts

(** Kernel Layout must match the WO's V3 shapes. Stop (fail) if it drifts. *)
let test_layout_matches_v3_shapes _ =
  assert_equal ~msg:"ScriptContext arity"
    (L.ScriptContext.script_info_idx + 1)
    3;
  assert_equal ~msg:"TxInfo arity" (L.TxInfo.treasury_donation + 1) 16;
  assert_equal ~msg:"TxOut arity" (L.TxOut.reference_script + 1) 4;
  assert_equal ~msg:"Spending ScriptInfo arity"
    (L.ScriptInfo.Spending.maybe_datum_idx + 1)
    2

(* -------------------------------------------------------------------------- *)
(* Group A: threshold-10 residual, max_outputs=8                              *)
(* -------------------------------------------------------------------------- *)

let group_a_name = "CardaLog-OX-H12-A"
let group_a_threshold = 10
let group_a_max = 8

let group_a_artifact () =
  artifact_of ~name:group_a_name ~threshold:group_a_threshold
    ~max_outputs:group_a_max

let test_group_a_accept_reject_and_mutants _ =
  let arts = group_a_artifact () in
  let accept_ctx = ctx_of ~output_lovelaces:[ 6; 4 ] in
  let reject_ctx = ctx_of ~output_lovelaces:[ 2; 1 ] in
  assert_unit ~msg:"[6;4] threshold 10 accepts" (eval_arts arts accept_ctx);
  assert_failure_outcome ~msg:"[2;1] threshold 10 rejects"
    (eval_arts arts reject_ctx);
  (* Mutated matching quantity: 6+3 = 9 < 10. *)
  let mutated = ctx_of ~output_lovelaces:[ 6; 3 ] in
  assert_failure_outcome ~msg:"mutated matching quantity 6+3 rejects"
    (eval_arts arts mutated);
  (* Duplicate outputs accumulate (Bag/list sum): 6+6 = 12 >= 10. *)
  let dup_outs = ctx_of ~output_lovelaces:[ 6; 6 ] in
  assert_unit ~msg:"duplicate outputs [6;6] sum 12 accepts"
    (eval_arts arts dup_outs);
  (* Duplicate matching ADA map entries accumulate. *)
  let dup_ada =
    U.Map
      [
        (ada_key, U.Map [ (ada_key, ada_qty 6) ]);
        (ada_key, U.Map [ (ada_key, ada_qty 4) ]);
      ]
  in
  let dup_inner =
    U.Map [ (ada_key, U.Map [ (ada_key, ada_qty 6); (ada_key, ada_qty 4) ]) ]
  in
  let two_ada_ctx = ctx_of ~output_lovelaces:[ 0; 0 ] in
  assert_unit ~msg:"duplicate ADA currency entries 6+4 accept"
    (eval_arts arts (set_output_values [ dup_ada; ada_only 0 ] two_ada_ctx));
  assert_unit ~msg:"duplicate ADA token entries 6+4 accept"
    (eval_arts arts (set_output_values [ dup_inner; ada_only 0 ] two_ada_ctx));
  (* Unrelated assets do not affect the ADA sum. *)
  let with_unrelated =
    U.Map
      [
        ( U.B (Bytes.of_string "policyA"),
          U.Map [ (U.B (Bytes.of_string "tokenA"), ada_qty 99) ] );
        (ada_key, U.Map [ (ada_key, ada_qty 10) ]);
      ]
  in
  let one_out = ctx_of ~output_lovelaces:[ 10 ] in
  assert_unit ~msg:"unrelated assets ignored when ADA=10"
    (eval_arts arts (set_output_values [ with_unrelated ] one_out));
  let only_unrelated =
    U.Map
      [
        ( U.B (Bytes.of_string "policyA"),
          U.Map [ (U.B (Bytes.of_string "tokenA"), ada_qty 99) ] );
      ]
  in
  assert_failure_outcome ~msg:"no ADA entry contributes zero"
    (eval_arts arts (set_output_values [ only_unrelated ] one_out));
  let empty_map = U.Map [] in
  assert_failure_outcome ~msg:"empty Map Value contributes zero"
    (eval_arts arts (set_output_values [ empty_map ] one_out));
  (* Skip-vs-inspect: malformed inner of a non-ADA currency does not fail. *)
  let skip_currency_inner =
    U.Map
      [
        ( U.B (Bytes.of_string "policyA"),
          U.Constr (Z.zero, [ U.I (Z.of_int 99) ]) );
        (ada_key, U.Map [ (ada_key, ada_qty 10) ]);
      ]
  in
  assert_unit ~msg:"skip malformed inner of unrelated currency"
    (eval_arts arts (set_output_values [ skip_currency_inner ] one_out));
  (* Skip-vs-inspect: malformed quantity of a nonempty ADA token does not fail. *)
  let skip_token_qty =
    U.Map
      [
        ( ada_key,
          U.Map
            [
              (U.B (Bytes.of_string "tokenX"), U.Constr (Z.zero, []));
              (ada_key, ada_qty 10);
            ] );
      ]
  in
  assert_unit ~msg:"skip malformed quantity of nonempty ADA token"
    (eval_arts arts (set_output_values [ skip_token_qty ] one_out));
  (* Inspected malformed shapes fail as Failure, never Unsupported. *)
  let fail_closed msg ctx =
    let ev = eval_arts arts ctx in
    assert_failure_outcome ~msg ev;
    assert_not_unsupported ~msg:(msg ^ " not Unsupported") ev
  in
  fail_closed "non-Map Value (Integer)"
    (set_output_values [ U.I (Z.of_int 10) ] one_out);
  fail_closed "teaching Constr 0 [I lovelace]"
    (Fx.to_script_context_data ~value_encoding:Teaching_constr
       ~output_lovelaces:[ 10 ] spending_fixture);
  fail_closed "inspected non-bytes currency key"
    (set_output_values
       [
         U.Map
           [ (U.I Z.zero, U.Map [ (ada_key, ada_qty 10) ]) ];
       ]
       one_out);
  fail_closed "inspected non-bytes ADA token key"
    (set_output_values
       [
         U.Map [ (ada_key, U.Map [ (U.I Z.zero, ada_qty 10) ]) ];
       ]
       one_out);
  fail_closed "non-Map ADA inner value"
    (set_output_values [ U.Map [ (ada_key, U.I (Z.of_int 10)) ] ] one_out);
  fail_closed "non-Integer matching ADA quantity"
    (set_output_values
       [
         U.Map [ (ada_key, U.Map [ (ada_key, U.Constr (Z.zero, [])) ]) ];
       ]
       one_out);
  fail_closed "wrong ScriptContext tag"
    (with_sc_tag (Z.of_int (L.ScriptContext.constr_tag + 1)) accept_ctx);
  fail_closed "short ScriptContext arity"
    (with_sc_fields
       (match accept_ctx with
       | U.Constr (_, [ txinfo; redeemer; _si ]) -> [ txinfo; redeemer ]
       | _ -> assert_failure "H12: expected 3 SC fields")
       accept_ctx);
  fail_closed "long ScriptContext arity"
    (with_sc_fields
       (match accept_ctx with
       | U.Constr (_, [ txinfo; redeemer; si ]) ->
           [ txinfo; redeemer; si; U.I Z.zero ]
       | _ -> assert_failure "H12: expected 3 SC fields")
       accept_ctx);
  fail_closed "wrong TxInfo tag"
    (with_txinfo_tag (Z.of_int (L.TxInfo.constr_tag + 1)) accept_ctx);
  fail_closed "short TxInfo arity"
    (map_txinfo
       (fun fields ->
         match List.rev fields with
         | _ :: rest -> List.rev rest
         | [] -> assert_failure "H12: empty TxInfo")
       accept_ctx);
  fail_closed "long TxInfo arity"
    (map_txinfo (fun fields -> fields @ [ U.I Z.zero ]) accept_ctx);
  fail_closed "wrong TxOut tag"
    (with_txout_tag (Z.of_int (L.TxOut.constr_tag + 1)) accept_ctx);
  fail_closed "short TxOut arity"
    (with_txout_fields
       (function
         | a :: v :: d :: _rs :: _ -> [ a; v; d ]
         | _ -> assert_failure "H12: TxOut arity")
       accept_ctx);
  fail_closed "long TxOut arity"
    (with_txout_fields (fun fields -> fields @ [ U.I Z.zero ]) accept_ctx);
  fail_closed "Spending ScriptInfo short arity"
    (with_script_info
       (U.Constr (Z.of_int L.ScriptInfo.spending_tag, [ U.I Z.zero ]))
       accept_ctx);
  (* Five non-Spending purpose mutants. *)
  let purpose_mutants =
    [
      ( "Minting",
        U.Constr
          ( Z.of_int L.ScriptInfo.minting_tag,
            [ U.B (Bytes.of_string "policy") ] ) );
      ( "Rewarding",
        U.Constr
          ( Z.of_int L.ScriptInfo.rewarding_tag,
            [ U.Constr (Z.zero, [ U.B (Bytes.of_string "cred") ]) ] ) );
      ( "Certifying",
        U.Constr
          ( Z.of_int L.ScriptInfo.certifying_tag,
            [ U.I Z.zero; U.Constr (Z.zero, []) ] ) );
      ( "Voting",
        U.Constr (Z.of_int L.ScriptInfo.voting_tag, [ U.Constr (Z.zero, []) ]) );
      ( "Proposing",
        U.Constr
          ( Z.of_int L.ScriptInfo.proposing_tag,
            [ U.I Z.zero; U.Constr (Z.zero, []) ] ) );
    ]
  in
  List.iter
    (fun (label, si) ->
      fail_closed
        (label ^ " purpose mutant")
        (with_script_info si accept_ctx))
    purpose_mutants

let test_group_a_convenience_evaluator _ =
  let arts = group_a_artifact () in
  let fx = spending_fixture in
  let out, ev =
    Rel.eval_residual_sc_outputs_sum ~name:"CardaLog-OX-H12-eval"
      ~threshold:group_a_threshold ~max_outputs:group_a_max fx
      ~output_lovelaces:[ 6; 4 ]
  in
  (match out.artifacts with
  | None -> assert_failure "convenience evaluator must produce an artifact"
  | Some _ -> ());
  assert_unit ~msg:"convenience evaluator [6;4] accepts" ev;
  let compiled_ev = eval_arts arts (ctx_of ~output_lovelaces:[ 6; 4 ]) in
  assert_equal ~msg:"convenience evaluator matches compiled artifact"
    (Eval.string_of_outcome compiled_ev) (Eval.string_of_outcome ev);
  let _out_bad, ev_bad =
    Rel.eval_residual_sc_outputs_sum ~name:"CardaLog-OX-H12-eval-bad"
      ~threshold:group_a_threshold ~max_outputs:group_a_max fx
      ~output_lovelaces:[ 2; 1 ]
  in
  assert_failure_outcome ~msg:"convenience evaluator [2;1] rejects" ev_bad

let test_group_a_structural_evidence _ =
  let arts = group_a_artifact () in
  let u = arts.uplc_text in
  let ul = String.lowercase_ascii u in
  let need needle =
    assert_bool
      (Printf.sprintf "UPLC must contain %s" needle)
      (contains_substr ul (String.lowercase_ascii needle))
  in
  need "unMapData";
  need "unBData";
  need "unIData";
  need "equalsByteString";
  need "unConstrData";
  need "equalsInteger";
  need "nullList";
  need "unListData";
  need "lessThanEqualsInteger";
  need "subtractInteger";
  need "addInteger";
  need "error";
  assert_bool "nested unMapData walks (at least two)"
    (count_substr ul "unmapdata" >= 2);
  (* O(1) in max_outputs: a larger bound must not unroll. *)
  let small =
    artifact_of ~name:"CardaLog-OX-H12-size-2" ~threshold:10 ~max_outputs:2
  in
  let large =
    artifact_of ~name:"CardaLog-OX-H12-size-64" ~threshold:10 ~max_outputs:64
  in
  let s_small = String.length small.uplc_text in
  let s_large = String.length large.uplc_text in
  assert_bool
    (Printf.sprintf
       "artifact size must be O(1) in max_outputs (2→%d, 64→%d)" s_small
       s_large)
    (s_large * 2 >= s_small && s_large < (s_small * 2) + 256)

(* -------------------------------------------------------------------------- *)
(* Group B: exact N / N+1 preflight, max_outputs=2                            *)
(* -------------------------------------------------------------------------- *)

let test_group_b_bound_preflight _ =
  let arts =
    artifact_of ~name:"CardaLog-OX-H12-B" ~threshold:10 ~max_outputs:2
  in
  assert_unit ~msg:"output count exactly N=2 succeeds"
    (eval_arts arts (ctx_of ~output_lovelaces:[ 6; 4 ]));
  assert_failure_outcome ~msg:"output count N+1=3 fails"
    (eval_arts arts (ctx_of ~output_lovelaces:[ 6; 4; 1 ]));
  assert_failure_outcome
    ~msg:"sufficient prefix plus over-bound tail fails"
    (eval_arts arts (ctx_of ~output_lovelaces:[ 6; 4; 0 ]));
  assert_unit ~msg:"count 1 <= N and sum 10 accepts"
    (eval_arts arts (ctx_of ~output_lovelaces:[ 10 ]))

(* -------------------------------------------------------------------------- *)
(* Group C: omitted max_outputs reads the whole list; negative is E2831.     *)
(* Limit removal, 2026-10-14.                                                 *)
(* -------------------------------------------------------------------------- *)

let test_group_c_omitted_and_negative_bounds _ =
  let omitted =
    Rel.compile_residual_sc_outputs_sum ~name:"CardaLog-OX-H12-unbounded"
      ~threshold:10 ()
  in
  let arts =
    match omitted.artifacts with
    | None ->
        assert_failure
          ("omitted max_outputs must compile: "
          ^ String.concat "; " (List.map Diag.to_string omitted.diagnostics))
    | Some arts -> arts
  in
  (* Nine outputs, the payment last, sum to the threshold. *)
  assert_unit ~msg:"omitted max: payment in output 9 accepts"
    (eval_arts arts
       (ctx_of ~output_lovelaces:[ 0; 0; 0; 0; 0; 0; 0; 0; 10 ]));
  assert_failure_outcome ~msg:"omitted max: nine outputs without payment reject"
    (eval_arts arts
       (ctx_of ~output_lovelaces:[ 0; 0; 0; 0; 0; 0; 0; 0; 0 ]));
  let negative =
    Rel.compile_residual_sc_outputs_sum ~name:"CardaLog-OX-H12-E2831"
      ~threshold:10 ~max_outputs:(-1) ()
  in
  assert_no_artifact ~msg:"negative max_outputs produces no artifact" negative;
  assert_code ~msg:"negative max_outputs is CLOG-E2831" negative "CLOG-E2831";
  let _omitted_eval, ev_omitted =
    Rel.eval_residual_sc_outputs_sum ~name:"CardaLog-OX-H12-unbounded-eval"
      ~threshold:10 spending_fixture ~output_lovelaces:[ 6; 4 ]
  in
  assert_unit ~msg:"eval omitted max walks the whole list" ev_omitted;
  let negative_eval, _ =
    Rel.eval_residual_sc_outputs_sum ~name:"CardaLog-OX-H12-E2831-eval"
      ~threshold:10 ~max_outputs:(-3) spending_fixture
      ~output_lovelaces:[ 6; 4 ]
  in
  assert_no_artifact ~msg:"eval negative max_outputs produces no artifact"
    negative_eval;
  assert_code ~msg:"eval negative max_outputs is CLOG-E2831" negative_eval
    "CLOG-E2831"

let with_empty_outputs ctx =
  map_txinfo
    (fun fields ->
      List.mapi
        (fun i field ->
          if i = L.TxInfo.outputs then U.DataList [] else field)
        fields)
    ctx

(* Sc_fixture treats [~output_lovelaces:[]] as a default singleton, so
   empty-list cases mutate the TxInfo outputs field directly. *)
let test_empty_outputs_zero_ada _ =
  let empty_ctx = with_empty_outputs (ctx_of ~output_lovelaces:[ 10 ]) in
  let arts =
    artifact_of ~name:"CardaLog-OX-H12-empty" ~threshold:0 ~max_outputs:2
  in
  assert_unit ~msg:"empty outputs, threshold 0, max_outputs 2 accepts"
    (eval_arts arts empty_ctx);
  let arts_need =
    artifact_of ~name:"CardaLog-OX-H12-empty-need" ~threshold:1 ~max_outputs:2
  in
  assert_failure_outcome ~msg:"empty outputs, threshold 1 rejects"
    (eval_arts arts_need empty_ctx)

let suite =
  "OX-H12 canonical Value walk"
  >::: [
         "kernel Layout matches V3 field counts" >:: test_layout_matches_v3_shapes;
         "group A: [6;4]/[2;1], mutants, skip/inspect, purposes"
         >:: test_group_a_accept_reject_and_mutants;
         "group A: convenience evaluator matches artifact"
         >:: test_group_a_convenience_evaluator;
         "group A: structural evidence and O(1) size"
         >:: test_group_a_structural_evidence;
         "group B: N / N+1 / sufficient-prefix over-bound tail"
         >:: test_group_b_bound_preflight;
         "group C: omitted walks the list; negative is CLOG-E2831"
         >:: test_group_c_omitted_and_negative_bounds;
         "empty outputs contribute zero ADA" >:: test_empty_outputs_zero_ada;
       ]

let () = run_test_tt_main suite

(* EP-F1 follow-up: the purpose matrix of the locked surface.  Eight small
   locked modules (no purpose, variable script info, and the six named
   heads) are compiled and evaluated on nine script infos and on
   malformed contexts; each verdict is pinned. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Eval = Cabol_backend.Eval_reference
module LL = Cabol_cardalog.Locked_lower

let i n = U.I (Z.of_int n)
let b s = U.B (Bytes.of_string s)
let constr tag fields = U.Constr (Z.of_int tag, fields)
let list items = U.DataList items
let alice = "aaaaaaaaaaaaaaaaaaaaaaaaaaaa"
let closed_finite t = constr 0 [ constr 1 [ i t ]; constr 1 [] ]
let range = constr 0 [ closed_finite 1000; closed_finite 2000000 ]
let pubkey_address pkh = constr 0 [ constr 0 [ b pkh ]; constr 1 [] ]
let ada n = U.Map [ (b "", U.Map [ (b "", i n) ]) ]
let out = constr 0 [ pubkey_address alice; ada 1000; constr 0 []; constr 1 [] ]
let outref = constr 0 [ b "in-tx-0123456789abcdef"; i 0 ]
let txinfo ?(fields = 16) () =
  let all =
    [ list [ constr 0 [ outref; out ] ]; list []; list [ out ]; i 200; U.Map [];
      list []; U.Map []; range; list [ b alice ]; U.Map []; U.Map [];
      b "synthetic-current-tx"; U.Map []; list []; constr 1 []; constr 1 [] ]
  in
  constr 0 (List.filteri (fun k _ -> k < fields) all @ (if fields > 16 then [ i 0 ] else []))

let cred = constr 0 [ b "cred" ]
let shapes =
  [ ("minting", constr 0 [ b "pppppppppppppppppppppppppppp" ]);
    ("spending", constr 1 [ outref; constr 0 [ constr 0 [ b alice; i 5 ] ] ]);
    ("rewarding", constr 2 [ cred ]);
    ("certifying", constr 3 [ i 0; constr 0 [ cred ] ]);
    ("voting", constr 4 [ constr 0 [ cred ] ]);
    ("proposing", constr 5 [ i 0; constr 0 [ i 0; cred; constr 6 [] ] ]);
    ("bad-tag-7", constr 7 []);
    ("not-constr", i 3);
    ("spending-3-fields", constr 1 [ outref; constr 1 []; i 0 ]) ]

let ctx info = constr 0 [ txinfo (); i 0; info ]

(* Module skeleton around one entry point and body. *)
let skeleton entry body =
  Printf.sprintf
    ":- module(review_probe, [%s]).\n:- use_module(cardano_plutus_v3).\n\n:- plutus(v3).\n:- export_validator(%s).\n%s\n"
    entry entry body

let programs =
  [ ("no purpose: main(_).", skeleton "main/1" "main(_).");
    ("any purpose: variable script info",
     skeleton "main/1"
       ":- traversal_bound(tx_signer/2, signatories_of(1)).\nmain(script_context(Tx, _R, _Info)) :- tx_signer(Tx, pkh('61616161616161616161616161616161616161616161616161616161')).");
    ("spending head", skeleton "main/1" "main(script_context(_Tx, _R, spending_script(_Ref, _D))).");
    ("minting head", skeleton "main/1" "main(script_context(_Tx, _R, minting_script(_P))).");
    ("rewarding head", skeleton "main/1" "main(script_context(_Tx, _R, rewarding_script(_C))).");
    ("certifying head", skeleton "main/1" "main(script_context(_Tx, _R, certifying_script(_I, _C))).");
    ("voting head", skeleton "main/1" "main(script_context(_Tx, _R, voting_script(_V))).");
    ("proposing head", skeleton "main/1" "main(script_context(_Tx, _R, proposing_script(_I, _P))).") ]


let accepts arts c =
  match Eval.evaluate_validator_with_data arts c with
  | Eval.Success (Eval.VConst U.Unit) -> true
  | _ -> false

let arts_of label source =
  match LL.compile ~filename:"purpose.clog" source with
  | Error e -> assert_failure (Printf.sprintf "%s refused: %s: %s" label e.LL.code e.LL.message)
  | Ok compiled -> (
      match compiled.LL.outcome.Cabol_backend.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure (label ^ ": no artifacts"))

let check label arts c expected =
  assert_equal ~msg:label ~printer:(fun b -> if b then "ACCEPT" else "reject") expected (accepts arts c)

let spending_info = List.assoc "spending" shapes

(* The malformed-context columns: (label, context). *)
let bad_contexts =
  [ ("ctx-not-constr", i 0);
    ("ctx-2-fields", constr 0 [ txinfo (); i 0 ]);
    ("ctx-4-fields", constr 0 [ txinfo (); i 0; spending_info; i 0 ]) ]

let tx_contexts =
  [ ("txinfo-15", constr 0 [ txinfo ~fields:15 (); i 0; spending_info ]);
    ("txinfo-17", constr 0 [ txinfo ~fields:17 (); i 0; spending_info ]) ]

let find label = List.assoc label programs

(* Scope (user decision 2026-11-11): a no-purpose (R1) script is exempt
   from ruling 18's ledger-context checks. It compiles to
   `(lam ctx (con unit ()))` and accepts any argument, so every cell
   below pins accept. *)
let test_no_purpose _ =
  let arts = arts_of "no purpose" (find "no purpose: main(_).") in
  List.iter (fun (n, info) -> check ("no purpose / " ^ n) arts (ctx info) true) shapes;
  List.iter (fun (n, c) -> check ("no purpose / " ^ n) arts c true) (bad_contexts @ tx_contexts)

let test_variable_info _ =
  let arts = arts_of "variable" (find "any purpose: variable script info") in
  List.iter (fun (n, info) -> check ("variable / " ^ n) arts (ctx info) true) shapes;
  List.iter (fun (n, c) -> check ("variable / " ^ n) arts c false) (bad_contexts @ tx_contexts)

(* Each named head accepts only its own script info. *)
let heads =
  [ ("spending head", "spending"); ("minting head", "minting");
    ("rewarding head", "rewarding"); ("certifying head", "certifying");
    ("voting head", "voting"); ("proposing head", "proposing") ]

let test_head (label, own) _ =
  let arts = arts_of label (find label) in
  List.iter
    (fun (n, info) -> check (label ^ " / " ^ n) arts (ctx info) (n = own))
    shapes;
  List.iter (fun (n, c) -> check (label ^ " / " ^ n) arts c false) bad_contexts;
  (* A head that binds the transaction to _Tx never decodes it in the body,
     but the ledger-context gate still proves the TxInfo envelope (ruling 18;
     lane 67 closed the unused-route gap that accepted a 15- or 17-field
     TxInfo here), so malformed TxInfo rejects on every named head. *)
  List.iter (fun (n, c) -> check (label ^ " / " ^ n) arts c false) tx_contexts

module CP = Cabol_common.Check_policy
module OL = Cabol_common.Optimization_level

let policy_off name =
  match CP.add_unchecked CP.empty_cli name with
  | Error message -> assert_failure message
  | Ok cli -> CP.merge ~cli ~source:[]

type kind = Accept | Reject_check | Reject_evaluator

let show_kind = function
  | Accept -> "accept"
  | Reject_check -> "reject/check"
  | Reject_evaluator -> "reject/evaluator"

(* The named checks lower to the error term; a dropped structural guard
   lets the following builtin fault instead. *)
let classify label = function
  | Eval.Success (Eval.VConst U.Unit) -> Accept
  | Eval.Failure "error term" -> Reject_check
  | Eval.Failure _ -> Reject_evaluator
  | Eval.Success _ | Eval.Unsupported _ ->
      assert_failure (label ^ ": unexpected evaluation outcome")

let arts_o1 label policy source =
  let out =
    LL.with_policy policy (fun () ->
        LL.compile_with ~requested_optimization:OL.O1 ~filename:"purpose.clog"
          source)
  in
  match out with
  | Error e ->
      assert_failure
        (Printf.sprintf "%s refused: %s: %s" label e.LL.code e.LL.message)
  | Ok compiled -> (
      match compiled.LL.outcome.Cabol_backend.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure (label ^ ": no artifacts"))

let check_kind label arts c expected =
  assert_equal ~msg:label ~printer:show_kind expected
    (classify label (Eval.evaluate_validator_with_data arts c))

(* Lane 78r3 (controller ruling on review r2 B3): on the locked route
   --unchecked=fault-guards at -O1 drops the shared purpose-shape
   gate's structural guards. A non-Constr or short-list context still
   rejects, but by builtin fault instead of the named check; a valid
   context keeps accepting. The checked twin rejects the same
   malformed contexts by the named check. *)
let test_locked_o1_fault_guards_kind _ =
  let source = find "spending head" in
  let checked = arts_o1 "checked" CP.all_on source in
  let unchecked = arts_o1 "fault-guards off" (policy_off "fault-guards") source in
  assert_bool "fault-guards off changes the locked -O1 UPLC"
    (checked.Cabol_backend.Backend_artifacts.uplc_text
    <> unchecked.Cabol_backend.Backend_artifacts.uplc_text);
  let non_constr = List.assoc "ctx-not-constr" bad_contexts in
  let short = List.assoc "ctx-2-fields" bad_contexts in
  check_kind "checked valid accepts" checked (ctx spending_info) Accept;
  check_kind "unchecked valid accepts" unchecked (ctx spending_info) Accept;
  check_kind "checked non-constr rejects by named check" checked non_constr
    Reject_check;
  check_kind "unchecked non-constr rejects by builtin fault" unchecked
    non_constr Reject_evaluator;
  check_kind "checked short list rejects by named check" checked short
    Reject_check;
  check_kind "unchecked short list rejects by builtin fault" unchecked short
    Reject_evaluator

let suite =
  "epf1-purpose" >::: (
    [ "no purpose accepts everything" >:: test_no_purpose;
      "variable script info reads only the context shape" >:: test_variable_info;
      "locked -O1 fault-guards moves malformed rejects to builtin fault"
      >:: test_locked_o1_fault_guards_kind ]
    @ List.map (fun ((l, _) as h) -> l >:: test_head h) heads)

let () = run_test_tt_main suite

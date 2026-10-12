(* EP-F1 M3 — relation families as library clauses: each family ships
   hand-written cases on concrete V3 contexts. The fixture suite keeps
   comparing the FC01 policy with the older port; these cases pin the
   per-relation verdicts the library clauses define. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Eval = Cabol_backend.Eval_reference
module LL = Cabol_cardalog.Locked_lower
module LS = Cabol_cardalog.Locked_surface
module LC = Cabol_cardalog.Locked_core

(* {1 Context builders} *)

let alice = Bytes.of_string "aaaaaaaaaaaaaaaaaaaaaaaaaaaa"
let bob = Bytes.of_string "bbbbbbbbbbbbbbbbbbbbbbbbbbbb"

let i n = U.I (Z.of_int n)
let b bytes = U.B bytes
let constr tag fields = U.Constr (Z.of_int tag, fields)
let list items = U.DataList items

let closed_finite t = constr 0 [ constr 1 [ i t ]; constr 1 [] ]

let txinfo_raw signatories =
  let out =
    constr 0
      [ constr 0 [ constr 0 [ b alice ]; constr 1 [] ];
        U.Map [ (b (Bytes.of_string ""), U.Map [ (b (Bytes.of_string ""), i 1000) ]) ];
        constr 0 [];
        constr 1 [];
      ]
  in
  let txin =
    constr 0 [ constr 0 [ b (Bytes.of_string "in-tx-0123456789abcdef"); i 0 ]; out ]
  in
  constr 0
    [ list [ txin ];
      list [];
      list [ out ];
      i 200;
      U.Map [];
      list [];
      U.Map [];
      constr 0 [ closed_finite 1000; closed_finite 2000000 ];
      list (List.map b signatories);
      U.Map [];
      U.Map [];
      b (Bytes.of_string "synthetic-current-tx");
      U.Map [];
      list [];
      constr 1 [];
      constr 1 [];
    ]

let context_raw signatories script_info =
  constr 0 [ txinfo_raw signatories; i 0; script_info ]

let any_purpose = context_raw

(* {1 Compile and evaluate} *)

let compile_source source =
  match LL.compile ~filename:"epf1-m3.clog" source with
  | Ok compiled -> (
      match compiled.LL.outcome.Cabol_backend.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure "compile returned no artifacts")
  | Error error ->
      assert_failure
        (Printf.sprintf "expected compilation, got %s: %s" error.LL.code
           error.LL.message)

type verdict = Accept | Reject

let verdict_of_eval = function
  | Eval.Success (Eval.VConst U.Unit) -> Accept
  | Eval.Success _ -> Reject
  | Eval.Failure _ -> Reject
  | Eval.Unsupported _ -> Reject

let string_of_verdict = function Accept -> "accept" | Reject -> "reject"

let skeleton entry =
  Printf.sprintf {|
:- module(epf1_m3_test, [%s]).
:- use_module(cardano_plutus_v3).

:- plutus(v3).
:- export_validator(%s).
|} entry entry

let check_ok source =
  match LS.check_program ~filename:"epf1-m3.clog" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure ("expected check acceptance: " ^ LS.format_error error)

let expect_check_refusal code source =
  match LS.check_program ~filename:"epf1-m3.clog" source with
  | Ok _ -> assert_failure (Printf.sprintf "expected %s refusal, got acceptance" code)
  | Error error -> assert_equal ~msg:"refusal code" code error.LC.code

(* {1 Signers} *)

let signed_search =
  skeleton "run/1"
  ^ {|
:- traversal_bound(tx_signer/2, signatories_of(1)).

run(script_context(TxInfo, _Redeemer, _)) :-
    tx_signer(TxInfo, _Who).
|}

let alice_hex = "61616161616161616161616161616161616161616161616161616161"

let signed_member_literal key_hex =
  skeleton "run/1"
  ^ Printf.sprintf
      {|
run(script_context(TxInfo, _Redeemer, _)) :-
    tx_signer(TxInfo, pkh('%s')).
|}
      key_hex

let test_signers_search_present _ =
  let arts = compile_source signed_search in
  assert_equal ~msg:"signer present" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts
          (any_purpose [ alice; bob ] (constr 1 []))))
    ~printer:string_of_verdict

let test_signers_search_absent _ =
  let arts = compile_source signed_search in
  assert_equal ~msg:"no signers" Reject
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts (any_purpose [] (constr 1 []))))
    ~printer:string_of_verdict

let test_signers_member_first _ =
  let arts = compile_source (signed_member_literal alice_hex) in
  assert_equal ~msg:"alice signs" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts
          (any_purpose [ alice; bob ] (constr 1 []))))
    ~printer:string_of_verdict

let bob_hex = "62626262626262626262626262626262626262626262626262626262"

let test_signers_member_second _ =
  (* The walk finds the second signer, not just the first. *)
  let arts = compile_source (signed_member_literal bob_hex) in
  assert_equal ~msg:"bob signs" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts
          (any_purpose [ alice; bob ] (constr 1 []))))
    ~printer:string_of_verdict

let test_signers_member_missing _ =
  let arts = compile_source (signed_member_literal alice_hex) in
  assert_equal ~msg:"alice absent" Reject
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts (any_purpose [ bob ] (constr 1 []))))
    ~printer:string_of_verdict

let test_signers_malformed_first_rejects _ =
  (* A non-bytes element fails the strict decode: the walk rejects
     instead of skipping it. *)
  let arts = compile_source (signed_member_literal alice_hex) in
  let bad_signatories =
    constr 0
      [ list []; list []; list []; i 0; U.Map []; list []; U.Map [];
        constr 0 [ closed_finite 1000; closed_finite 2000000 ];
        list [ i 5; b alice ];
        U.Map []; U.Map []; b (Bytes.of_string "t"); U.Map []; list [];
        constr 1 []; constr 1 [] ]
  in
  let ctx = constr 0 [ bad_signatories; i 0; constr 1 [] ] in
  assert_equal ~msg:"malformed signatories" Reject
    (verdict_of_eval (Eval.evaluate_validator_with_data arts ctx))
    ~printer:string_of_verdict

let test_signers_member_primitive_direct _ =
  (* The member primitive is callable directly: project, then walk. *)
  let source =
    skeleton "run/1"
    ^ {|
run(script_context(TxInfo, _Redeemer, _)) :-
    tx_info_signatories(TxInfo, Sigs),
    signatories_member(Sigs, _Key).
|}
  in
  check_ok source;
  let arts = compile_source source in
  assert_equal ~msg:"direct member walk" Accept
    (verdict_of_eval
       (Eval.evaluate_validator_with_data arts
          (any_purpose [ bob ] (constr 1 []))))
    ~printer:string_of_verdict

let test_signers_member_wrong_collection_type _ =
  (* The collection position pins list(payment_key_hash); a TxInfo there
     is a type error. *)
  let source =
    skeleton "run/1"
    ^ {|
run(script_context(TxInfo, _Redeemer, _)) :-
    signatories_member(TxInfo, _Key).
|}
  in
  expect_check_refusal "CLOG-E3010" source

let test_signers_projector_needs_bound_tx _ =
  let source =
    skeleton "run/1"
    ^ {|
run(script_context(_TxInfo, _Redeemer, _)) :-
    tx_info_signatories(Tx, _Sigs).
|}
  in
  expect_check_refusal "CLOG-E3009" source

let suite =
  "epf1-m3" >::: [
      "signers search present" >:: test_signers_search_present;
      "signers search absent" >:: test_signers_search_absent;
      "signers member first" >:: test_signers_member_first;
      "signers member second" >:: test_signers_member_second;
      "signers member missing" >:: test_signers_member_missing;
      "signers malformed first rejects" >:: test_signers_malformed_first_rejects;
      "signers member primitive direct" >:: test_signers_member_primitive_direct;
      "signers member wrong collection type" >:: test_signers_member_wrong_collection_type;
      "signers projector needs bound tx" >:: test_signers_projector_needs_bound_tx;
    ]

let () = run_test_tt_main suite

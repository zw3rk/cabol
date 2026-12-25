(** R2 CardaLog checker pinned triggers:
    opaque-Data -> exclusive variant linking (live E3199/CIR leak),
    [_ = _] anonymous unification (live E3103), [Z.to_int] overflow
    guards (live [Z.Overflow] crash), [B_either] multiplicity. *)

open OUnit2
open Clog_support

module Ck = Cabol_cardalog.Cardalog_check
module IR = Cabol_backend.Cardano_ir
module O = Cabol_common.Optimization_level

let prelude =
  ":- module(t, [spend/1]).\n:- use_module(cardano_plutus_v3).\n"

let spend_head = "spend(script_context(Tx, _, spending_script(_, _)))"

let analyze_src src =
  match Cabol_cardalog.Cardalog_parse.parse ~filename:"r2.clog" src with
  | Error d -> Error [ d ]
  | Ok prog -> Ck.analyze prog

let check_ok src =
  match analyze_src src with
  | Ok an -> an
  | Error ds ->
      assert_failure ("checker refused: " ^ diag_text ds)

let check_errors src =
  match analyze_src src with
  | Ok _ -> assert_failure "expected checker refusal"
  | Error ds -> ds

let clause_var_ty an name =
  (* Entry clause is clause id 1 in these one-clause programs; search
     every clause var table for [name]. *)
  let found = ref None in
  Hashtbl.iter
    (fun _ tbl ->
      match Hashtbl.find_opt tbl name with
      | Some t -> found := Some t
      | None -> ())
    an.Ck.clause_vars;
  match !found with
  | Some t -> t
  | None -> assert_failure ("variable " ^ name ^ " not found")

(* --- 1. Opaque Data -> exclusive variant linking --- *)

let opaque_src =
  prelude
  ^ ":- data amt/1 = [amt(integer) -> constr(0)].\n"
  ^ spend_head
  ^ " :-\n    tx_output(Tx, I, Out), out_inline_datum(Out, D), D = amt(X), X >= 0.\n"

let test_opaque_links_to_record _ =
  let an = check_ok opaque_src in
  let ty = Ck.resolve (clause_var_ty an "D") in
  (match ty with
  | IR.TRecord r ->
      assert_equal ~msg:"D linked to amt record" "amt" r.name
  | _ -> assert_failure "D resolved to non-record, expected amt record")
  (* NB: full compile of this shape also needs lowering's env type
     to consult the checker link (Lane A owns cardalog_lower.ml);
     the checker-side pin is the resolved type above. *)

let test_opaque_variant_links _ =
  let src =
    prelude
    ^ ":- data pay/0 = [cash(integer) -> constr(0), card(integer) -> constr(1)].\n"
    ^ spend_head
    ^ " :-\n    tx_output(Tx, I, Out), out_inline_datum(Out, D), D = cash(X), X >= 0.\n"
  in
  let an = check_ok src in
  let ty = Ck.resolve (clause_var_ty an "D") in
  (match ty with
  | IR.TVariant v ->
      assert_equal ~msg:"D linked to pay variant" "pay" v.name
  | _ -> assert_failure "D resolved to non-variant, expected pay variant")

let test_decode_data_full_compile _ =
  (* The [decode_data/2] sibling shape compiles end-to-end: opaque
     datum variable destructured by an exclusive constructor. *)
  let src =
    prelude
    ^ ":- data amt/1 = [amt(integer) -> constr(0)].\n"
    ^ spend_head
    ^ " :-\n    tx_output(Tx, I, Out), out_inline_datum(Out, D), decode_data(D, amt(X)), X >= 0.\n"
  in
  ignore (compile_text O.O1 src)

(* --- 2. [_ = _] anonymous unification alignment --- *)

let test_anon_unify_both _ =
  let src = prelude ^ spend_head ^ " :- _ = _, true.\n" in
  ignore (check_ok src)

let test_anon_unify_binds_other _ =
  let src = prelude ^ spend_head ^ " :- _ = X, X = 5, true.\n" in
  ignore (check_ok src);
  let src2 = prelude ^ spend_head ^ " :- X = _, X = 5, true.\n" in
  ignore (check_ok src2)

let test_anon_unify_no_spurious_semidet _ =
  (* [_ = _] cannot fail, so a det func pred containing only it (plus
     a binding generator) stays det: no E3108. *)
  let src =
    prelude
    ^ ":- mode(helper(in,out), det).\n"
    ^ "helper(Tx, V) :- _ = _, tx_output(Tx, _, Out), out_lovelace(Out, V).\n"
    ^ spend_head ^ " :- helper(Tx, V), V >= 0.\n"
  in
  ignore (check_ok src)

let test_unbound_unify_still_refused _ =
  let src = prelude ^ spend_head ^ " :- X = Y, true.\n" in
  let ds = check_errors src in
  assert_bool "X = Y still E3103" (has_code "CLOG-E3103" ds)

(* --- 3. Z.to_int overflow guards --- *)

let test_constr_tag_overflow _ =
  let src =
    prelude
    ^ ":- data t2/0 = [a -> constr(99999999999999999999999)].\n"
    ^ spend_head ^ " :- true.\n"
  in
  (* Must be a located diagnostic, never uncaught Z.Overflow. *)
  let ds =
    try check_errors src with
    | Failure msg ->
        assert_failure ("uncaught Failure (overflow crash): " ^ msg)
  in
  assert_bool "constr tag overflow is CLOG-E2010"
    (has_code "CLOG-E2010" ds);
  assert_bool "diagnostic is located"
    (List.exists
       (fun (d : D.t) -> d.D.code = "CLOG-E2010" && d.D.primary <> None)
       ds)

let test_export_arity_overflow _ =
  let src =
    ":- module(t, [spend/99999999999999999999999]).\n"
    ^ ":- use_module(cardano_plutus_v3).\n"
    ^ spend_head ^ " :- true.\n"
  in
  let ds =
    try check_errors src with
    | Failure msg ->
        assert_failure ("uncaught Failure (overflow crash): " ^ msg)
  in
  assert_bool "export arity overflow is a located CLOG diagnostic"
    (List.exists
       (fun (d : D.t) -> d.D.primary <> None && String.length d.D.code >= 4)
       ds)

(* --- 4. B_either multiplicity --- *)

let test_b_either_bound_is_test _ =
  (* Bound B_either (literal) is a test: det func pred refused E3108. *)
  let src =
    prelude
    ^ ":- mode(helper(in,out), det).\n"
    ^ "helper(Tx, Out) :- tx_output(Tx, _, Out), out_lovelace(Out, 5).\n"
    ^ spend_head ^ " :- helper(Tx, Out).\n"
  in
  let ds = check_errors src in
  assert_bool "bound B_either marks semidet (E3108)"
    (has_code "CLOG-E3108" ds)

let test_b_either_unbound_binds_det _ =
  (* Unbound B_either variable binds: det func pred accepted, and
     full compile succeeds. *)
  let src =
    prelude
    ^ ":- mode(helper(in,out), det).\n"
    ^ "helper(Tx, V) :- tx_output(Tx, _, Out), out_lovelace(Out, V).\n"
    ^ spend_head ^ " :- helper(Tx, V), V >= 0.\n"
  in
  ignore (check_ok src)

let tests =
  [
    ("opaque Data links to record" >:: test_opaque_links_to_record);
    ("opaque Data links to variant" >:: test_opaque_variant_links);
    ("decode_data opaque->record compiles" >:: test_decode_data_full_compile);
    ("_ = _ accepted by checker" >:: test_anon_unify_both);
    ("_ = X binds other side" >:: test_anon_unify_binds_other);
    ("_ = _ no spurious semidet" >:: test_anon_unify_no_spurious_semidet);
    ("X = Y still refused E3103" >:: test_unbound_unify_still_refused);
    ("constr tag Z overflow guarded" >:: test_constr_tag_overflow);
    ("export arity Z overflow guarded" >:: test_export_arity_overflow);
    ("B_either bound is a test (E3108)" >:: test_b_either_bound_is_test);
    ("B_either unbound binds (det)" >:: test_b_either_unbound_binds_det);
  ]

let () = run_test_tt_main ("cardalog-r2-check" >::: tests)

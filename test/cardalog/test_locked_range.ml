(* ADDENDUM 6(5) (user decision 2026-11-17): CardaLog range restriction
   on the locked route. Every head variable outside an In-declared
   head position must be bound by a positive body literal in the same
   clause; otherwise the checker refuses the clause with the deliberate
   `CLOG-E3103` diagnostic naming the variable and the clause at the
   variable. In-declared head positions are caller-supplied (every call
   site must pass a bound value there: `CLOG-E3009` refuses `_` and
   unbound actuals), so the body need not produce them. Entry clauses
   are exempt (their head is bound by the script context). *)

open OUnit2

module LS = Cabol_cardalog.Locked_surface
module LC = Cabol_cardalog.Locked_core

let skeleton entry =
  Printf.sprintf
    {|
:- module(range_test, [%s]).
:- use_module(cardano_plutus_v3).

:- plutus(v3).
:- export_validator(%s).
|}
    entry entry

let check_ok source =
  match LS.check_program ~filename:"range.clog" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure ("expected check acceptance: " ^ LS.format_error error)

let check_refusal source =
  match LS.check_program ~filename:"range.clog" source with
  | Ok _ -> assert_failure "expected check refusal, got acceptance"
  | Error error -> error

let contains haystack needle =
  let n = String.length needle in
  let h = String.length haystack in
  let rec loop i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else loop (i + 1)
  in
  n > 0 && loop 0

(* The refusal is `CLOG-E3103` naming the variable and the `name/arity`
   clause; the rendered diagnostic carries the variable's `line:col`. *)
let expect_range_refusal ?suggest ~var ~clause source =
  let error = check_refusal source in
  assert_equal ~msg:"refusal code" "CLOG-E3103" error.LC.code;
  let text = LS.format_error error in
  assert_bool
    (Printf.sprintf "message names variable %s: %s" var text)
    (contains text ("`" ^ var ^ "`"));
  assert_bool
    (Printf.sprintf "message names clause %s: %s" clause text)
    (contains text clause);
  (match suggest with
  | None -> ()
  | Some hint ->
      assert_bool
        (Printf.sprintf "message suggests fix: %s" text)
        (contains text hint))

let go_count body =
  Printf.sprintf
    "\ngo(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n    %s.\n" body

(* A single-clause helper whose Out head variable occurs nowhere in the
   body (review r9 `unbound_head.clog`, accepted by main). *)
let test_unbound_single_out _ =
  expect_range_refusal ~var:"X" ~clause:"h/2"
    (skeleton "go/1"
    ^ {|
:- predicate(h/2).
:- argument(h/2, 1, payment_key_hash, out).
:- argument(h/2, 2, integer, out).
:- determinism(h/2, nondet).
h(P, X) :- tx_output(P, _).
|}
    ^ go_count "count(h(_, _), N), N >= 1")

(* F11: a head variable bound in one clause and unbound in another. The
   walk-less clause refuses at the checker (main lowers it to a per-path
   count; HEAD used to refuse at lowering with a freshened name). *)
let test_unbound_nowalk _ =
  expect_range_refusal ~var:"_X" ~clause:"hu/1"
    (skeleton "go/1"
    ^ {|
:- predicate(hu/1).
:- argument(hu/1, 1, token_name, out).
:- determinism(hu/1, nondet).
hu(T) :- tx_output_value(_, _, T, _).
hu(_X) :- 1 >= 0.
|}
    ^ go_count "count(hu(_), N), N >= 1")

(* F11 walk variant: the unbound clause walks a relation that never
   binds the head variable. *)
let test_unbound_walk _ =
  expect_range_refusal ~var:"_X" ~clause:"hu/1"
    (skeleton "go/1"
    ^ {|
:- predicate(hu/1).
:- argument(hu/1, 1, token_name, out).
:- determinism(hu/1, nondet).
hu(T) :- tx_output_value(_, _, T, _).
hu(_X) :- tx_output(_, _).
|}
    ^ go_count "count(hu(_), N), N >= 1")

(* The rule applies uniformly, not only inside count/sum: the same
   helper called directly in the entry body refuses too (it compiled
   before the rule). *)
let test_unbound_direct_call _ =
  expect_range_refusal ~var:"_X" ~clause:"hu/1"
    (skeleton "go/1"
    ^ {|
:- predicate(hu/1).
:- argument(hu/1, 1, token_name, out).
:- determinism(hu/1, nondet).
hu(T) :- tx_output_value(_, _, T, _).
hu(_X) :- 1 >= 0.
go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- hu(_), 1 >= 0.
|})

(* A comparison binds nothing: `h(X) :- X >= 1` refuses with the named
   checker diagnostic (before the rule it refused at lowering with a
   freshened-variable artifact message). *)
let test_comparison_binds_nothing _ =
  expect_range_refusal ~var:"X" ~clause:"h/1"
    (skeleton "go/1"
    ^ {|
:- predicate(h/1).
:- argument(h/1, 1, integer, out).
:- determinism(h/1, nondet).
h(X) :- X >= 1.
|}
    ^ go_count "count(h(_), N), N >= 1")

(* Like E2007 on the scheduled path, a bare `_` head is a head variable
   too: `h(_) :- ...` refuses. *)
let test_anonymous_head_refused _ =
  expect_range_refusal ~var:"_" ~clause:"h/1"
    (skeleton "go/1"
    ^ {|
:- predicate(h/1).
:- argument(h/1, 1, payment_key_hash, out).
:- determinism(h/1, nondet).
h(_) :- tx_output(P, _).
|}
    ^ go_count "count(h(_), N), N >= 1")

(* Precision controls: bound helpers keep compiling. *)

(* The bound clause of the F11 pair, alone, is fine. *)
let test_bound_clause_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(hu/1).
:- argument(hu/1, 1, token_name, out).
:- determinism(hu/1, nondet).
hu(T) :- tx_output_value(_, _, T, _).
|}
    ^ go_count "count(hu(_), N), N >= 1")

let test_bound_helper_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(paid/1).
:- argument(paid/1, 1, payment_key_hash, out).
:- determinism(paid/1, nondet).
paid(P) :- tx_output(P, _).
|}
    ^ go_count "count(paid(P), N), N >= 0")

(* In-declared head positions are caller-supplied: the TxInfo-threading
   idiom keeps compiling (`has_signer`, `unsigned_output`). The entry
   head binds TxInfo, which the caller passes down (an unbound In
   actual is refused at the call site: CLOG-E3009). *)
let go_count_txinfo body =
  Printf.sprintf
    "\ngo(script_context(TxInfo, _Redeemer, _)) :-\n    %s.\n" body

let test_in_threading_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(has_signer/1).
:- argument(has_signer/1, 1, tx_info, in).
:- determinism(has_signer/1, semidet).
has_signer(TxInfo) :-
    tx_signer(TxInfo, _Who).
|}
    ^ go_count_txinfo "count(has_signer(TxInfo), N), N >= 0")

let test_negation_threading_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(unsigned_output/2).
:- argument(unsigned_output/2, 1, tx_info, in).
:- argument(unsigned_output/2, 2, integer, out).
:- determinism(unsigned_output/2, nondet).
unsigned_output(Tx, Amt) :-
    tx_output(Pkh, Amt),
    not(tx_signer(Tx, Pkh)).
|}
    ^ go_count_txinfo "count(unsigned_output(TxInfo, Amt), N), N >= 0")

(* An aggregate's result binds outward: the helper produces its Out
   head variable via `count` and the entry consumes it directly
   (aggregating *over* an aggregate-defined helper stays refused:
   CLOG-E3021, CLG-11). *)
let test_aggregate_binds_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(n_outputs/1).
:- argument(n_outputs/1, 1, integer, out).
:- determinism(n_outputs/1, det).
n_outputs(N) :-
    count(tx_output(Pkh, Amt), N).
go(script_context(_TxInfo, _Redeemer, _)) :-
    n_outputs(N), N >= 0.
|})

(* N-G (review r9): a clause head with an integer literal is accepted
   (main refuses it); the value is exact on chain. *)
let test_literal_head_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(h/2).
:- argument(h/2, 1, payment_key_hash, out).
:- argument(h/2, 2, integer, out).
:- determinism(h/2, nondet).
h(P, 1) :- tx_output(P, _).
h(P, A) :- tx_output(P, A), A >= 7.
|}
    ^ go_count "count(h(_, _), N), N >= 1")

(* A two-clause union whose every clause binds keeps compiling. *)
let test_union_bound_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(pm/1).
:- argument(pm/1, 1, payment_key_hash, out).
:- determinism(pm/1, nondet).
pm(P) :- tx_output(P, _).
pm(P) :- tx_input_value(P, _, _, _).
|}
    ^ go_count "count(pm(_), N), N >= 1")

(* G6 (lane 91, merged r13): `=` binds a free side against a bound
   variable, so it produces the head variable: `h(X)` with
   `X = P` after `tx_output(P, _)` is range-restricted. *)
let test_equal_binds_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(h/1).
:- argument(h/1, 1, payment_key_hash, out).
:- determinism(h/1, nondet).
h(X) :- tx_output(P, _), X = P.
|}
    ^ go_count "count(h(_), N), N >= 1")

(* `X = Y` with neither side produced binds nothing for the range
   walk (the checker pins Y's type from X's declaration, but no body
   literal produces a value), so the head variable still refuses
   `CLOG-E3103` with the bind-suggestion. *)
let test_equal_both_free_refused _ =
  expect_range_refusal ~var:"X" ~clause:"h/1"
    ~suggest:"bind the variable with a positive body literal"
    (skeleton "go/1"
    ^ {|
:- predicate(h/1).
:- argument(h/1, 1, payment_key_hash, out).
:- determinism(h/1, nondet).
h(X) :- tx_output(P, _), X = Y.
|}
    ^ go_count "count(h(_), N), N >= 1")

(* F13 (review r12, lane 94 r14): `=` grounds an Out head variable
   against an In-declared head variable, which is bound at clause
   entry (every call site must pass a bound value: `CLOG-E3009`
   refuses `_` and unbound actuals). `alias(N, M) :- M = N.` with `N`
   In compiles on HEAD as it does on main; the r13 `X = Y`
   both-free refusal is unchanged. *)
let in_alias_ok clause =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(alias/2).
:- argument(alias/2, 1, integer, in).
:- argument(alias/2, 2, integer, out).
:- determinism(alias/2, semidet).
|}
    ^ clause ^ "\n"
    ^ go_count "tx_output(_, A), alias(A, B), B >= 1")

(* p09: the In variable grounds the Out variable on the right. *)
let test_in_head_alias_right_ok _ =
  in_alias_ok "alias(N, M) :- M = N."

(* p10: sides swapped — the In variable grounds on the left. *)
let test_in_head_alias_left_ok _ =
  in_alias_ok "alias(N, M) :- N = M."

(* p20: the In variable grounds through a chain local. *)
let test_in_head_alias_chain_ok _ =
  in_alias_ok "alias(N, M) :- K = N, M = K."

(* p15: the produced variable is tested afterwards. *)
let test_in_head_alias_use_ok _ =
  in_alias_ok "alias(N, M) :- M = N, M >= 0."

(* F12 (user decision 6(6)): the bodyless-equality suggestion now
   compiles as suggested — the `=` goal it names shipped with lane 91.
   This is the `r3_repeat` shape with the suggestion applied: the
   `same(Y, W)` call becomes `Y = W` at the call site. *)
let test_equal_suggestion_compiles _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/1).
:- argument(q/1, 1, integer, out).
:- determinism(q/1, nondet).
:- predicate(p/2).
:- argument(p/2, 1, integer, out).
:- argument(p/2, 2, integer, out).
:- determinism(p/2, nondet).
q(1).
q(2).
p(Y, W) :- q(Y), Y = W, q(W).
|}
    ^ go_count "count(p(_, _), N), N >= 2, N <= 2")

(* Ground facts are facts (`CLOG-E3011` territory), not range errors. *)
let test_ground_fact_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(flag/1).
:- argument(flag/1, 1, integer, out).
:- determinism(flag/1, det).
flag(1).
|}
    ^ go_count "count(flag(_), N), N >= 1")

let suite =
  "locked-range" >::: [
      "unbound single Out" >:: test_unbound_single_out;
      "unbound nowalk" >:: test_unbound_nowalk;
      "unbound walk" >:: test_unbound_walk;
      "unbound direct call" >:: test_unbound_direct_call;
      "comparison binds nothing" >:: test_comparison_binds_nothing;
      "anonymous head refused" >:: test_anonymous_head_refused;
      "bound clause ok" >:: test_bound_clause_ok;
      "bound helper ok" >:: test_bound_helper_ok;
      "in threading ok" >:: test_in_threading_ok;
      "negation threading ok" >:: test_negation_threading_ok;
      "aggregate binds ok" >:: test_aggregate_binds_ok;
      "equal binds ok" >:: test_equal_binds_ok;
      "equal both free refused" >:: test_equal_both_free_refused;
      "in head alias right ok" >:: test_in_head_alias_right_ok;
      "in head alias left ok" >:: test_in_head_alias_left_ok;
      "in head alias chain ok" >:: test_in_head_alias_chain_ok;
      "in head alias use ok" >:: test_in_head_alias_use_ok;
      "equal suggestion compiles" >:: test_equal_suggestion_compiles;
      "literal head ok" >:: test_literal_head_ok;
      "union bound ok" >:: test_union_bound_ok;
      "ground fact ok" >:: test_ground_fact_ok;
    ]

let () = run_test_tt_main suite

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

(* A refusal with an exact code naming the variable and the `name/arity`
   clause (for non-range codes like the aggregate-freshness `CLOG-E3019`). *)
let expect_code_refusal ~code ?suggest ?clause ~var source =
  let error = check_refusal source in
  assert_equal ~msg:"refusal code" code error.LC.code;
  let text = LS.format_error error in
  assert_bool
    (Printf.sprintf "message names variable %s: %s" var text)
    (contains text ("`" ^ var ^ "`"));
  (match clause with
  | None -> ()
  | Some clause ->
      assert_bool
        (Printf.sprintf "message names clause %s: %s" clause text)
        (contains text clause));
  (match suggest with
  | None -> ()
  | Some hint ->
      assert_bool
        (Printf.sprintf "message suggests fix: %s" text)
        (contains text hint))

(* The refusal is `CLOG-E3103` naming the variable and the `name/arity`
   clause; the rendered diagnostic carries the variable's `line:col`. *)
let expect_range_refusal ?suggest ~var ~clause source =
  expect_code_refusal ~code:"CLOG-E3103" ?suggest ~var ~clause source

let go_count body =
  Printf.sprintf
    "\ngo(script_context(Tx, R, spending_script(_Ref, _Datum))) :-\n    %s.\n" body

module LL = Cabol_cardalog.Locked_lower

(* F17 (lane 94 r17, review r16): the r16 positional `CLOG-E3009` refusal
   is deleted, so the checker admits the forward alias-before-consumer
   order and a free caller refuses at lowering with located `CLOG-E3103`
   at the `=` goal's span, exactly like main. Pin the code, a stable
   message fragment, and the exact `=` span at default and -O1. (The
   message names a freshened binder, so no variable is pinned.) *)
let expect_lower_equal_refusal ~line ~col ~end_col source =
  List.iter
    (fun (level, opt) ->
      let out =
        match opt with
        | None -> LL.compile ~filename:("range-" ^ level ^ ".clog") source
        | Some requested_optimization ->
            LL.compile_with ~requested_optimization
              ~filename:("range-" ^ level ^ ".clog") source
      in
      match out with
      | Ok _ ->
          assert_failure
            (level ^ ": expected CLOG-E3103 refusal, got acceptance")
      | Error error ->
          assert_equal ~msg:(level ^ " code") "CLOG-E3103" error.LL.code;
          let text = error.LL.message in
          assert_bool
            (Printf.sprintf "%s message fragment: %s" level text)
            (contains text "is not bound before this goal");
          let span = error.LL.span in
          let start = span.Cabol_cardalog.Syntax.start_pos in
          let stop = span.Cabol_cardalog.Syntax.end_pos in
          assert_equal ~msg:(level ^ " start line") line
            start.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " start col") col
            start.Cabol_cardalog.Syntax.column;
          assert_equal ~msg:(level ^ " end line") line
            stop.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " end col") end_col
            stop.Cabol_cardalog.Syntax.column)
    [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

(* Lane 94 r18 (ADDENDUM 11, user decision 2026-11-23): a variable an
   aggregate/negation groups over that is bound only by a later goal
   refuses at lowering with located `CLOG-E3103` at the variable
   occurrence in the aggregate/negation. The diagnostic names the
   variable, the aggregate/negation (`count/2`, `sum/3`, `not/1`), the
   later binding goal, and the fix. Pinned at default and -O1. *)
let expect_lower_grouping_refusal ~line ~col ~end_col ~var ~agg ~binder ~tail source =
  List.iter
    (fun (level, opt) ->
      let out =
        match opt with
        | None -> LL.compile ~filename:("range-" ^ level ^ ".clog") source
        | Some requested_optimization ->
            LL.compile_with ~requested_optimization
              ~filename:("range-" ^ level ^ ".clog") source
      in
      match out with
      | Ok _ ->
          assert_failure
            (level ^ ": expected CLOG-E3103 refusal, got acceptance")
      | Error error ->
          assert_equal ~msg:(level ^ " code") "CLOG-E3103" error.LL.code;
          let text = error.LL.message in
          assert_bool
            (Printf.sprintf "%s names variable: %s" level text)
            (contains text ("`" ^ var ^ "`"));
          assert_bool
            (Printf.sprintf "%s names consumer: %s" level text)
            (contains text ("`" ^ agg ^ "`"));
          assert_bool
            (Printf.sprintf "%s names binder: %s" level text)
            (contains text ("`" ^ binder ^ "`"));
          assert_bool
            (Printf.sprintf "%s suggests fix: %s" level text)
            (contains text ("move the binding goal before the " ^ tail));
          let span = error.LL.span in
          let start = span.Cabol_cardalog.Syntax.start_pos in
          let stop = span.Cabol_cardalog.Syntax.end_pos in
          assert_equal ~msg:(level ^ " start line") line
            start.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " start col") col
            start.Cabol_cardalog.Syntax.column;
          assert_equal ~msg:(level ^ " end line") line
            stop.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " end col") end_col
            stop.Cabol_cardalog.Syntax.column)
    [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

(* The reordered twin of a late-grouped clause keeps compiling at both
   levels (the binding goal runs first, so the grouped variable is
   bound at the aggregate/negation). *)
let expect_lower_ok source =
  List.iter
    (fun (level, opt) ->
      let out =
        match opt with
        | None -> LL.compile ~filename:("range-" ^ level ^ ".clog") source
        | Some requested_optimization ->
            LL.compile_with ~requested_optimization
              ~filename:("range-" ^ level ^ ".clog") source
      in
      match out with
      | Ok _ -> ()
      | Error error ->
          assert_failure
            (level ^ ": expected acceptance, got refusal: "
            ^ error.LL.code ^ " " ^ error.LL.message))
    [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

(* Lane 94 r31 (contract correction C1, needs controller ratification):
   direct-LL refuses this program at every level with a located backend
   depth diagnostic instead of emitting unloadable bytes. Direct-LL
   lowers without D2 (d2-off, like all_on): the 4-deep inhead chain
   floors at 1036 even after full-O3 rescue shaping (kind probes plus
   fail-closed sequencing are semantic depth: 188 of 495 deepest-path
   lambdas are dead yet unremovable), while the D2-keyed CLI product
   route measures 960 and accepts. Base r30 "passed" by emitting bytes
   pluc cannot load (rc=2); r31 refuses instead. Pins the refusal code,
   the backend diagnostic, the limit, and the 1:1 backend span; the exact
   measured depth is not pinned (it shifts with lowering). *)
let expect_lower_depth_refuse source =
  List.iter
    (fun (level, opt) ->
      let out =
        match opt with
        | None -> LL.compile ~filename:("range-" ^ level ^ ".clog") source
        | Some requested_optimization ->
            LL.compile_with ~requested_optimization
              ~filename:("range-" ^ level ^ ".clog") source
      in
      match out with
      | Ok _ ->
          assert_failure
            (level ^ ": expected CLOG-E3104 depth refusal, got acceptance \
             (an artifact pluc cannot load must never be emitted)")
      | Error error ->
          assert_equal ~msg:(level ^ " code") "CLOG-E3104" error.LL.code;
          let text = error.LL.message in
          assert_bool
            (level ^ " backend diagnostic: " ^ text)
            (contains text "BE-UPLC-DEPTH");
          assert_bool
            (level ^ " limit fragment: " ^ text)
            (contains text "1024");
          let span = error.LL.span in
          let start = span.Cabol_cardalog.Syntax.start_pos in
          let stop = span.Cabol_cardalog.Syntax.end_pos in
          assert_equal ~msg:(level ^ " start line") 1
            start.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " start col") 1
            start.Cabol_cardalog.Syntax.column;
          assert_equal ~msg:(level ^ " end line") 1
            stop.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " end col") 1
            stop.Cabol_cardalog.Syntax.column)
    [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

(* Lane 94 r22 (review r20 N1): a call that binds its unbound variable
   through another argument refuses with the true cause, never the
   caller's later goal. An unbound actual into an `In` position names
   the `In` violation (`pos` is 1-based); otherwise the callee's own
   later binder (the clause-level ADDENDUM 11 rule) with a fix that
   compiles. Pinned at default and -O1 with the exact call span. *)
let expect_call_true_cause_refusal ~line ~col ~end_col ~var ~callee source
    check_text =
  List.iter
    (fun (level, opt) ->
      let out =
        match opt with
        | None -> LL.compile ~filename:("range-" ^ level ^ ".clog") source
        | Some requested_optimization ->
            LL.compile_with ~requested_optimization
              ~filename:("range-" ^ level ^ ".clog") source
      in
      match out with
      | Ok _ ->
          assert_failure
            (level ^ ": expected CLOG-E3103 refusal, got acceptance")
      | Error error ->
          assert_equal ~msg:(level ^ " code") "CLOG-E3103" error.LL.code;
          let text = error.LL.message in
          assert_bool
            (Printf.sprintf "%s names variable: %s" level text)
            (contains text ("`" ^ var ^ "`"));
          assert_bool
            (Printf.sprintf "%s names callee: %s" level text)
            (contains text ("`" ^ callee ^ "`"));
          assert_bool
            (Printf.sprintf "%s never blames the later goal: %s" level text)
            (not (contains text "bound only later by"));
          check_text level text;
          let span = error.LL.span in
          let start = span.Cabol_cardalog.Syntax.start_pos in
          let stop = span.Cabol_cardalog.Syntax.end_pos in
          assert_equal ~msg:(level ^ " start line") line
            start.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " start col") col
            start.Cabol_cardalog.Syntax.column;
          assert_equal ~msg:(level ^ " end line") line
            stop.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " end col") end_col
            stop.Cabol_cardalog.Syntax.column)
    [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

(* The `In`-violation half of the N1 text: names the 1-based `In`
   position and demands a binding goal before the call. *)
let expect_call_in_refusal ~line ~col ~end_col ~var ~callee ~pos source =
  expect_call_true_cause_refusal ~line ~col ~end_col ~var ~callee source
    (fun level text ->
      assert_bool
        (Printf.sprintf "%s names In position: %s" level text)
        (contains text ("In position " ^ string_of_int pos));
      assert_bool
        (Printf.sprintf "%s demands binding first: %s" level text)
        (contains text "must be bound before the call"))

(* The in-callee-binder half of the N1 text: names the callee's own
   later binder and advises binding before the aggregate/negation in
   the callee (`tail` is "aggregate" or "negation"). *)
let expect_call_callee_binder_refusal ~line ~col ~end_col ~var ~agg ~callee
    ~binder ~tail source =
  expect_call_true_cause_refusal ~line ~col ~end_col ~var ~callee source
    (fun level text ->
      assert_bool
        (Printf.sprintf "%s names consumer: %s" level text)
        (contains text ("`" ^ agg ^ "`"));
      assert_bool
        (Printf.sprintf "%s names callee binder: %s" level text)
        (contains text ("`" ^ binder ^ "`"));
      assert_bool
        (Printf.sprintf "%s advises callee-side fix: %s" level text)
        (contains text
           ("bind `" ^ var ^ "` before the " ^ tail ^ " in `" ^ callee ^ "`")))

(* Lane 94 r24 (review r22 B1): the propagated in-callee-binder text:
   through a helper chain the variable is still bound through itself,
   so the diagnostic names the owner predicate holding the later
   binder (`owner`), not the called predicate (`callee`) and not the
   caller's later goal. *)
let expect_call_owner_binder_refusal ~line ~col ~end_col ~var ~agg ~callee
    ~owner ~binder ~tail source =
  expect_call_true_cause_refusal ~line ~col ~end_col ~var ~callee source
    (fun level text ->
      assert_bool
        (Printf.sprintf "%s names consumer: %s" level text)
        (contains text ("`" ^ agg ^ "`"));
      assert_bool
        (Printf.sprintf "%s names owner binder: %s" level text)
        (contains
           text
             ("`" ^ owner ^ "` binds it only later by `" ^ binder ^ "`"));
      assert_bool
        (Printf.sprintf "%s advises owner-side fix: %s" level text)
        (contains text
           ("bind `" ^ var ^ "` before the " ^ tail ^ " in `" ^ owner ^ "`")))

(* Lane 94 r24 (review r22 N2): a call-site refusal over a
   wildcard-derived actual prints the callee formal at the reporting
   goal span (the position where the user acts: the inner call whose
   order must change), never an internal `_llwild_N` name and never
   the outer call span. *)
let expect_call_wild_refusal ~line ~col ~end_col ~var ~agg ~binder source =
  List.iter
    (fun (level, opt) ->
      let out =
        match opt with
        | None -> LL.compile ~filename:("range-" ^ level ^ ".clog") source
        | Some requested_optimization ->
            LL.compile_with ~requested_optimization
              ~filename:("range-" ^ level ^ ".clog") source
      in
      match out with
      | Ok _ ->
          assert_failure
            (level ^ ": expected CLOG-E3103 refusal, got acceptance")
      | Error error ->
          assert_equal ~msg:(level ^ " code") "CLOG-E3103" error.LL.code;
          let text = error.LL.message in
          assert_bool
            (Printf.sprintf "%s names callee formal: %s" level text)
            (contains text ("`" ^ var ^ "`"));
          assert_bool
            (Printf.sprintf "%s prints no wildcard spelling: %s" level text)
            (not (contains text "`_`"));
          assert_bool
            (Printf.sprintf "%s prints no internal name: %s" level text)
            (not (contains text "_ll"));
          assert_bool
            (Printf.sprintf "%s names consumer: %s" level text)
            (contains text ("`" ^ agg ^ "`"));
          assert_bool
            (Printf.sprintf "%s names binder: %s" level text)
            (contains text ("`" ^ binder ^ "`"));
          let span = error.LL.span in
          let start = span.Cabol_cardalog.Syntax.start_pos in
          let stop = span.Cabol_cardalog.Syntax.end_pos in
          assert_equal ~msg:(level ^ " start line") line
            start.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " start col") col
            start.Cabol_cardalog.Syntax.column;
          assert_equal ~msg:(level ^ " end line") line
            stop.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " end col") end_col
            stop.Cabol_cardalog.Syntax.column)
    [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

(* Lane 94 r22 (review r20 N3): a both-free `=` at lowering prints the
   source variable behind a freshened body local, never `_llh_N`, at
   the exact `=` span. *)
let expect_lower_equal_named_refusal ~line ~col ~end_col ~var source =
  List.iter
    (fun (level, opt) ->
      let out =
        match opt with
        | None -> LL.compile ~filename:("range-" ^ level ^ ".clog") source
        | Some requested_optimization ->
            LL.compile_with ~requested_optimization
              ~filename:("range-" ^ level ^ ".clog") source
      in
      match out with
      | Ok _ ->
          assert_failure
            (level ^ ": expected CLOG-E3103 refusal, got acceptance")
      | Error error ->
          assert_equal ~msg:(level ^ " code") "CLOG-E3103" error.LL.code;
          let text = error.LL.message in
          assert_bool
            (Printf.sprintf "%s names source variable: %s" level text)
            (contains text ("`" ^ var ^ "`"));
          assert_bool
            (Printf.sprintf "%s prints no internal name: %s" level text)
            (not (contains text "_ll"));
          assert_bool
            (Printf.sprintf "%s message fragment: %s" level text)
            (contains text "is not bound before this goal");
          let span = error.LL.span in
          let start = span.Cabol_cardalog.Syntax.start_pos in
          let stop = span.Cabol_cardalog.Syntax.end_pos in
          assert_equal ~msg:(level ^ " start line") line
            start.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " start col") col
            start.Cabol_cardalog.Syntax.column;
          assert_equal ~msg:(level ^ " end line") line
            stop.Cabol_cardalog.Syntax.line;
          assert_equal ~msg:(level ^ " end col") end_col
            stop.Cabol_cardalog.Syntax.column)
    [ ("default", None); ("o1", Some Cabol_common.Optimization_level.O1) ]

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

(* F14 (review r13, lane 94 r15): anonymous `_` occurrences are each a
   DISTINCT variable. An anonymous In occurrence never excuses a
   distinct anonymous Out occurrence: `alias(_, _) :- 1 = 1.` refuses,
   naming the Out `_` (main accepts it; the rule in USAGE.md and the
   `test_anonymous_head_refused` cell above require the refusal). *)
let test_anon_in_never_excuses_out _ =
  expect_range_refusal ~var:"_" ~clause:"alias/2"
    (skeleton "go/1"
    ^ {|
:- predicate(alias/2).
:- argument(alias/2, 1, integer, in).
:- argument(alias/2, 2, integer, out).
:- determinism(alias/2, semidet).
alias(_, _) :- 1 = 1.
|}
    ^ go_count "tx_output(_, A), alias(A, B), B >= 1")

(* F14: the named-In twin of the same clause keeps its refusal for the
   Out `_` (HEAD already refused it before r15; main accepts). *)
let test_named_in_out_anon_refused _ =
  expect_range_refusal ~var:"_" ~clause:"alias/2"
    (skeleton "go/1"
    ^ {|
:- predicate(alias/2).
:- argument(alias/2, 1, integer, in).
:- argument(alias/2, 2, integer, out).
:- determinism(alias/2, semidet).
alias(N, _) :- N = 5.
|}
    ^ go_count "tx_output(_, A), alias(A, B), B >= 1")

(* F14 compound: `_` inside an In-declared compound head pattern is
   still anonymous, so `extract(tx_out_ref(_, I), _) :- I = 0.` refuses
   for the Out `_` (main accepts through the same leak). *)
let test_anon_in_compound_refused _ =
  expect_range_refusal ~var:"_" ~clause:"extract/2"
    (skeleton "go/1"
    ^ {|
:- predicate(extract/2).
:- argument(extract/2, 1, tx_out_ref, in).
:- argument(extract/2, 2, integer, out).
:- determinism(extract/2, semidet).
extract(tx_out_ref(_, I), _) :- I = 0.
go(script_context(Tx, R, spending_script(Ref, Datum))) :- extract(Ref, _).
|})

(* F14 control: named-variable sharing and compound input destructuring
   are kept. The named In head variable grounds the Out head variable
   through `=` (F13), and `_` nested in In patterns binds nothing but
   needs nothing. *)
let test_named_compound_destructuring_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(extract/2).
:- argument(extract/2, 1, tx_out_ref, in).
:- argument(extract/2, 2, integer, out).
:- determinism(extract/2, semidet).
extract(tx_out_ref(H, I), O) :- I = 0, O = I.
go(script_context(Tx, R, spending_script(Ref, Datum))) :- extract(Ref, O), O >= 0.
|})

(* F14 control: `_` nested in In compound patterns keeps compiling
   when every Out head variable is otherwise grounded. *)
let test_nested_anon_in_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(deep/2).
:- argument(deep/2, 1, script_context, in).
:- argument(deep/2, 2, integer, out).
:- determinism(deep/2, det).
deep(script_context(_, _, spending_script(_, _)), O) :- O = 0.
go(Ctx) :- deep(Ctx, O), O >= 0.
|})

(* F14 control: an In variable repeated in two head positions shares
   one caller-supplied value, so the Out occurrence needs no producer. *)
let test_in_repeated_head_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(dup/2).
:- argument(dup/2, 1, integer, in).
:- argument(dup/2, 2, integer, out).
:- determinism(dup/2, semidet).
dup(N, N) :- 1 = 1.
|}
    ^ go_count "tx_output(_, A), dup(A, B), B >= 5")

(* F15 (review r13, lane 94 r15): grounding through `=` is a fixpoint
   over all positive equalities, independent of goal order. The
   forward chain `M = N, N = 5` grounds exactly like `N = 5, M = N`
   (main compiles both with the same values). *)
let test_forward_chain_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(alias/2).
:- argument(alias/2, 1, integer, out).
:- argument(alias/2, 2, integer, out).
:- determinism(alias/2, semidet).
alias(N, M) :- M = N, N = 5.
|}
    ^ go_count "tx_output(_, A), alias(A, B), B >= 1")

(* F15: a pure free/free alias cycle has no ground root, so it still
   produces nothing (`CLOG-E3103` with the bind suggestion). *)
let test_pure_cycle_refused _ =
  expect_range_refusal ~var:"N" ~clause:"alias/2"
    ~suggest:"bind the variable with a positive body literal"
    (skeleton "go/1"
    ^ {|
:- predicate(alias/2).
:- argument(alias/2, 1, integer, out).
:- argument(alias/2, 2, integer, out).
:- determinism(alias/2, semidet).
alias(N, M) :- M = K, K = N.
|}
    ^ go_count "tx_output(_, A), alias(A, B), B >= 1")

(* F15: an `=` goal before its producer grounds through the later call
   (p08 shape; main REFUSES it at lowering with `CLOG-E3103`, review r15
   N2 — the checker admits it, so a free caller refuses at the `=`
   while a bound caller grounds through). The class `{X, P}` reaches
   the `tx_output` producer regardless of order. *)
let test_equal_before_producer_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(h/1).
:- argument(h/1, 1, payment_key_hash, out).
:- determinism(h/1, nondet).
h(X) :- X = P, tx_output(P, _).
|}
    ^ go_count "count(h(_), N), N >= 1")

(* F15 boundary: the aggregate-first order grounds the head variable
   through the aggregate result. The equality-first order stays
   `CLOG-E3019`: the aggregate result must be fresh (CLG-11/LD-D3), a
   deliberate rule independent of range. *)
let test_aggregate_root_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(h/1).
:- argument(h/1, 1, integer, out).
:- determinism(h/1, nondet).
h(X) :- count(tx_output(P, A), C), X = C.
go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- h(N), N >= 1.
|})

let test_aggregate_root_eqfirst_refused _ =
  expect_code_refusal ~code:"CLOG-E3019" ~var:"C"
    (skeleton "go/1"
    ^ {|
:- predicate(h/1).
:- argument(h/1, 1, integer, out).
:- determinism(h/1, nondet).
h(X) :- X = C, count(tx_output(P, A), C).
go(script_context(Tx, R, spending_script(_Ref, _Datum))) :- h(N), N >= 1.
|})

(* F17 (lane 94 r17, review r16): the r16 positional `CLOG-E3009`
   refusal is deleted — it fired for bound callers too. The forward
   alias-before-consumer order still refuses for a free caller, at
   lowering with located `CLOG-E3103` at the `=` span, exactly like main
   (the r16 alias-arm removal stays, so a both-free `=` refuses here);
   a bound caller compiles (see the `*_bound` value matrices in
   test_locked_count_distinct.ml). The reordered twin (producer first)
   stays accepted — see the `*_rev_ok` cells below. *)
let test_signer_fwd_refused _ =
  expect_lower_equal_refusal ~line:18 ~col:16 ~end_col:21
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/3).
:- argument(p/3, 1, tx_info, in).
:- argument(p/3, 2, payment_key_hash, out).
:- argument(p/3, 3, integer, out).
:- determinism(p/3, nondet).
p(Tx, M, N) :- M = K, count(q(K, _), N), tx_signer(Tx, K).
|}
    ^ go_count "p(Tx, _, N), N >= 2")

let test_signer_rev_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/3).
:- argument(p/3, 1, tx_info, in).
:- argument(p/3, 2, payment_key_hash, out).
:- argument(p/3, 3, integer, out).
:- determinism(p/3, nondet).
p(Tx, M, N) :- tx_signer(Tx, K), M = K, count(q(K, _), N).
|}
    ^ go_count "p(Tx, _, N), N >= 2")

(* F17 count/sum twins: the forward alias-before-aggregate order refuses
   for a free caller with `CLOG-E3103` at the `=` span; the
   producer-first order is accepted. *)
let test_count_group_fwd_refused _ =
  expect_lower_equal_refusal ~line:17 ~col:12 ~end_col:17
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/2).
:- argument(p/2, 1, payment_key_hash, out).
:- argument(p/2, 2, integer, out).
:- determinism(p/2, nondet).
p(M, N) :- M = K, count(q(K, _), N), tx_output(K, _).
|}
    ^ go_count "p(_, N), N >= 2")

let test_count_group_rev_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/2).
:- argument(p/2, 1, payment_key_hash, out).
:- argument(p/2, 2, integer, out).
:- determinism(p/2, nondet).
p(M, N) :- tx_output(K, _), M = K, count(q(K, _), N).
|}
    ^ go_count "p(_, N), N >= 2")

let test_sum_group_fwd_refused _ =
  expect_lower_equal_refusal ~line:17 ~col:12 ~end_col:17
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/2).
:- argument(p/2, 1, payment_key_hash, out).
:- argument(p/2, 2, integer, out).
:- determinism(p/2, nondet).
p(M, N) :- M = K, sum(q(K, A), A, N), tx_output(K, _).
|}
    ^ go_count "p(_, N), N >= 11")

let test_sum_group_rev_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/2).
:- argument(p/2, 1, payment_key_hash, out).
:- argument(p/2, 2, integer, out).
:- determinism(p/2, nondet).
p(M, N) :- tx_output(K, _), M = K, sum(q(K, A), A, N).
|}
    ^ go_count "p(_, N), N >= 11")

(* F17 negation twins: the alias-before-negation order refuses for a
   free caller with `CLOG-E3103` at the `=` span; the producer-first
   order is accepted. *)
let test_neg_fwd_refused _ =
  expect_lower_equal_refusal ~line:15 ~col:9 ~end_col:14
    (skeleton "go/1"
    ^ {|
:- predicate(bad/1).
:- argument(bad/1, 1, payment_key_hash, in).
:- determinism(bad/1, semidet).
bad(P) :- tx_output(P, 5).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, out).
:- determinism(p/1, nondet).
p(M) :- M = K, not(bad(K)), tx_output(K, _).
|}
    ^ go_count "p(_)")

let test_neg_rev_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(bad/1).
:- argument(bad/1, 1, payment_key_hash, in).
:- determinism(bad/1, semidet).
bad(P) :- tx_output(P, 5).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, out).
:- determinism(p/1, nondet).
p(M) :- tx_output(K, _), M = K, not(bad(K)).
|}
    ^ go_count "p(_)")

(* Lane 94 r18 (ADDENDUM 11, user decision 2026-11-23): the r16
   "fresh enumeration" reading is decided the other way — a variable
   shared between an aggregate/negation and the rest of the clause
   that is bound only by a LATER goal is a located `CLOG-E3103` at
   the variable occurrence in the aggregate/negation (goal order never
   silently changes meaning; the author moves the binding goal first).
   FAM-1 rule 4: the behavioural assertion moves, never deleted — the
   forward order refuses here, the reordered twin
   (`test_count_fresh_enum_rev_ok`) keeps compiling and carries the
   per-key value (pinned by the r18 battery against the declarative
   oracle). *)
let test_count_fresh_enum_refused _ =
  expect_lower_grouping_refusal ~line:16 ~col:17 ~end_col:18 ~var:"K"
    ~agg:"count/2" ~binder:"tx_output/2" ~tail:"aggregate"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, integer, out).
:- determinism(p/1, nondet).
p(N) :- count(q(K, _), N), tx_output(K, _).
|}
    ^ go_count "p(N), N >= 2")

(* The reordered twin: the binding goal runs first, so the grouped
   variable is bound at the aggregate and the clause keeps compiling
   at both levels with the per-key value. *)
let test_count_fresh_enum_rev_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, integer, out).
:- determinism(p/1, nondet).
p(N) :- tx_output(K, _), count(q(K, _), N).
|}
    ^ go_count "p(N), N >= 2")

(* An `=` after the aggregate is the p08 order with the alias made
   explicit: the grouped variable is bound only later (here by the
   `=`), so the aggregate refuses with the ADDENDUM 11 diagnostic at
   the variable occurrence. The producer-first twin
   (`test_count_group_rev_ok`) carries the value. *)
let test_count_alias_after_refused _ =
  expect_lower_grouping_refusal ~line:17 ~col:20 ~end_col:21 ~var:"K"
    ~agg:"count/2" ~binder:"=/2" ~tail:"aggregate"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/2).
:- argument(p/2, 1, payment_key_hash, out).
:- argument(p/2, 2, integer, out).
:- determinism(p/2, nondet).
p(M, N) :- count(q(K, _), N), M = K, tx_output(K, _).
|}
    ^ go_count "p(_, N), N >= 2")

(* Review r16 N1: an aggregate over a declared Out head variable that
   is unbound at that goal for this caller. The named free caller
   leaves `M` unbound at the `count` (only the later `tx_output`
   binds it), so lowering refuses with the ADDENDUM 11 diagnostic;
   a bound caller (`test_count_headout_bound_ok`, the r17 matrices)
   keeps compiling with main's per-key values. *)
let test_count_headout_late_refused _ =
  expect_lower_grouping_refusal ~line:17 ~col:20 ~end_col:21 ~var:"M"
    ~agg:"count/2" ~binder:"tx_output/2" ~tail:"aggregate"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/2).
:- argument(p/2, 1, payment_key_hash, out).
:- argument(p/2, 2, integer, out).
:- determinism(p/2, nondet).
p(M, N) :- count(q(M, _), N), tx_output(M, _).
|}
    ^ go_count "p(W, N), N >= 2")

(* The same clause with a bound caller keeps compiling: `tx_output`
   binds the Out position before the call, so `M` is bound at the
   aggregate. *)
let test_count_headout_bound_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/2).
:- argument(p/2, 1, payment_key_hash, out).
:- argument(p/2, 2, integer, out).
:- determinism(p/2, nondet).
p(M, N) :- count(q(M, _), N), tx_output(M, _).
|}
    ^ go_count "tx_output(W, _), p(W, N), N >= 2")

(* The negation twin of the N1 shape: `M` is used by `not/1` while
   bound only later by `tx_output/2`. *)
let test_neg_headout_late_refused _ =
  expect_lower_grouping_refusal ~line:15 ~col:17 ~end_col:18 ~var:"M"
    ~agg:"not/1" ~binder:"tx_output/2" ~tail:"negation"
    (skeleton "go/1"
    ^ {|
:- predicate(bad/1).
:- argument(bad/1, 1, payment_key_hash, in).
:- determinism(bad/1, semidet).
bad(P) :- tx_output(P, 5).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, out).
:- determinism(p/1, nondet).
p(M) :- not(bad(M)), tx_output(M, _).
|}
    ^ go_count "p(W)")

(* The sum twin: `M` is grouped by `sum/3` while bound only later by
   `tx_output/2` (the value selector `A` is local to the sum). *)
let test_sum_late_grouped_refused _ =
  expect_lower_grouping_refusal ~line:17 ~col:18 ~end_col:19 ~var:"M"
    ~agg:"sum/3" ~binder:"tx_output/2" ~tail:"aggregate"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/2).
:- argument(p/2, 1, payment_key_hash, out).
:- argument(p/2, 2, integer, out).
:- determinism(p/2, nondet).
p(M, N) :- sum(q(M, A), A, N), tx_output(M, _).
|}
    ^ go_count "p(W, N), N >= 11")

(* Lane 94 r20 (review r18 B1, ADDENDUM 11 + 12(1)): an
   In-declared callee head variable that receives an actual which is
   unbound at that call in the caller refuses at the call with located
   `CLOG-E3103` naming the variable and the later binding goal in the
   caller. The intermediate caller binds its own head variable only
   later, so the meaning depends on goal order; the author moves the
   binding goal before the call. *)
let test_inhead_mid_call_refused _ =
  expect_lower_grouping_refusal ~line:20 ~col:9 ~end_col:13 ~var:"W"
    ~agg:"count/2" ~binder:"tx_output/2" ~tail:"call"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, in).
:- determinism(p/1, semidet).
p(K) :- count(q(K, _), N), N >= 2.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(W) :- p(W), tx_output(W, _).
|}
    ^ go_count "r(W)")

(* The same hole through two intermediate callers: the binder lives
   in the outer caller, so the outermost call refuses (the inner
   calls have no later binder in their own caller). *)
let test_inhead_mid_chain2_refused _ =
  expect_lower_grouping_refusal ~line:27 ~col:5 ~end_col:9 ~var:"W"
    ~agg:"count/2" ~binder:"tx_output/2" ~tail:"call"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, in).
:- determinism(p/1, semidet).
p(K) :- count(q(K, _), N), N >= 2.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(V) :- p(V), tx_output(V, _).
:- predicate(s/1).
:- argument(s/1, 1, payment_key_hash, out).
:- determinism(s/1, nondet).
s(U) :- r(U), tx_output(U, _).
|}
    ^ go_count "s(W), tx_output(W, _)")

(* The negation twin through two intermediate callers. *)
let test_inhead_mid_neg_chain_refused _ =
  expect_lower_grouping_refusal ~line:26 ~col:5 ~end_col:9 ~var:"W"
    ~agg:"not/1" ~binder:"tx_output/2" ~tail:"call"
    (skeleton "go/1"
    ^ {|
:- predicate(bad/1).
:- argument(bad/1, 1, payment_key_hash, in).
:- determinism(bad/1, semidet).
bad(P) :- tx_output(P, 5).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, in).
:- determinism(p/1, semidet).
p(K) :- not(bad(K)).
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(V) :- p(V), tx_output(V, _).
:- predicate(s/1).
:- argument(s/1, 1, payment_key_hash, out).
:- determinism(s/1, nondet).
s(U) :- r(U), tx_output(U, _).
|}
    ^ go_count "s(W), tx_output(W, _)")

(* The sum twin through two intermediate callers. *)
let test_inhead_mid_sum_chain_refused _ =
  expect_lower_grouping_refusal ~line:27 ~col:5 ~end_col:9 ~var:"W"
    ~agg:"sum/3" ~binder:"tx_output/2" ~tail:"call"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, in).
:- determinism(p/1, semidet).
p(K) :- sum(q(K, A), A, S), S >= 11.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(V) :- p(V), tx_output(V, _).
:- predicate(s/1).
:- argument(s/1, 1, payment_key_hash, out).
:- determinism(s/1, nondet).
s(U) :- r(U), tx_output(U, _).
|}
    ^ go_count "s(W), tx_output(W, _)")

(* Fold mode: a count over the intermediate caller with the binder
   after the sensitive call refuses at that call. *)
let test_inhead_mid_fold_refused _ =
  expect_lower_grouping_refusal ~line:20 ~col:9 ~end_col:13 ~var:"W"
    ~agg:"count/2" ~binder:"tx_output/2" ~tail:"call"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, in).
:- determinism(p/1, semidet).
p(K) :- count(q(K, _), N), N >= 2.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(W) :- p(W), tx_output(W, _).
|}
    ^ go_count "count(r(W), M), M >= 1")

(* The undeclared-caller twin (review r18 A4): the intermediate
   caller needs no directives for the hole to open. *)
let test_inhead_mid_undeclared_caller_refused _ =
  expect_lower_grouping_refusal ~line:17 ~col:9 ~end_col:13 ~var:"W"
    ~agg:"count/2" ~binder:"tx_output/2" ~tail:"call"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, in).
:- determinism(p/1, semidet).
p(K) :- count(q(K, _), N), N >= 2.
r(W) :- p(W), tx_output(W, _).
|}
    ^ go_count "r(W)")

(* The undeclared-callee twin: a defined-but-undeclared callee
   that reads its head variable at an aggregate input while binding
   it only later opens the same hole (the head variable is bound in
   the clause, so the range rule passes and lowering decides). *)
let test_inhead_mid_undeclared_callee_refused _ =
  expect_lower_grouping_refusal ~line:17 ~col:9 ~end_col:13 ~var:"W"
    ~agg:"count/2" ~binder:"tx_output/2" ~tail:"call"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
p(K) :- count(q(K, _), N), N >= 2, tx_output(K, _).
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(W) :- p(W), tx_output(W, _).
|}
    ^ go_count "r(W)")

(* The bound-early chain keeps compiling: every binder runs before
   its call, so each aggregate reads a bound grouping variable. *)
let test_inhead_mid_bound_chain_ok _ =
  expect_lower_depth_refuse
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, in).
:- determinism(p/1, semidet).
p(K) :- count(q(K, _), N), N >= 2.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(V) :- tx_output(V, _), p(V).
:- predicate(s/1).
:- argument(s/1, 1, payment_key_hash, out).
:- determinism(s/1, nondet).
s(U) :- tx_output(U, _), r(U).
|}
    ^ go_count "tx_output(W, _), s(W)")

(* Lane 94 r20 (review r18 B2, controller ruling): a variable shared
   by two aggregates but never bound by any positive goal keeps
   main's behaviour — each aggregate reads it as local to its inner
   goal — so all three never-bound shapes keep compiling. *)
let test_two_aggs_shared_never_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
|}
    ^ go_count
        "count(q(K, _), N), sum(q(K, A), A, S), N >= 2, S >= 11")

let test_two_aggs_shared_never_swapped_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
|}
    ^ go_count
        "sum(q(K, A), A, S), count(q(K, _), N), N >= 2, S >= 11")

let test_two_counts_shared_never_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
|}
    ^ go_count "count(q(K, _), N), count(q(K, _), M), N >= 2, M >= 2")

(* Lane 94 r22 (review r20 N1, V5 shape): the same call binds the
   variable through another argument (`p6(W, W)` with `p6/2` Out/Out),
   so the caller's later goal is not the cause. The refusal stays (the
   callee's own clause binds `K` only later) but names the callee's own
   later binder `=/2` with a fix that compiles. *)
let test_repeat_actual_callee_binder_refused _ =
  expect_call_callee_binder_refusal ~line:20 ~col:5 ~end_col:13 ~var:"W"
    ~agg:"count/2" ~callee:"p6/2" ~binder:"=/2" ~tail:"aggregate"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p6/2).
:- argument(p6/2, 1, payment_key_hash, out).
:- argument(p6/2, 2, payment_key_hash, out).
:- determinism(p6/2, nondet).
p6(K, M) :- tx_output(M, _), count(q(K, _), N), N >= 2, K = M.
|}
    ^ go_count "p6(W, W), tx_output(W, 5)")

(* The V5 fix the diagnostic advises (bind the grouping variable before
   the aggregate in the callee) keeps compiling. *)
let test_repeat_actual_callee_binder_fixed_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p6/2).
:- argument(p6/2, 1, payment_key_hash, out).
:- argument(p6/2, 2, payment_key_hash, out).
:- determinism(p6/2, nondet).
p6(K, M) :- tx_output(M, _), tx_output(K, _), count(q(K, _), N), N >= 2, K = M.
|}
    ^ go_count "p6(W, W), tx_output(W, 5)")

(* Lane 94 r22 (review r20 N1, V6 shape): the same call binds the
   variable through another argument (`p8(W, W)`, first position `In`),
   so the caller's later goal is not the cause. The refusal stays (an
   unbound actual into an `In` position) but names the `In` violation
   with a fix that compiles. *)
let test_repeat_actual_in_refused _ =
  expect_call_in_refusal ~line:21 ~col:9 ~end_col:17 ~var:"W" ~callee:"p8/2"
    ~pos:1
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p8/2).
:- argument(p8/2, 1, payment_key_hash, in).
:- argument(p8/2, 2, payment_key_hash, out).
:- determinism(p8/2, nondet).
p8(K, M) :- tx_output(M, _), count(q(K, _), N), N >= 2.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(W) :- p8(W, W), tx_output(W, 5).
|}
    ^ go_count "r(W)")

(* The V6 fix the diagnostic advises (bind before the call) keeps
   compiling. *)
let test_repeat_actual_in_fixed_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p8/2).
:- argument(p8/2, 1, payment_key_hash, in).
:- argument(p8/2, 2, payment_key_hash, out).
:- determinism(p8/2, nondet).
p8(K, M) :- tx_output(M, _), count(q(K, _), N), N >= 2.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(W) :- tx_output(W, 5), p8(W, W).
|}
    ^ go_count "r(W)")

(* Lane 94 r22 (review r20 N1, C15 shape): a repeated callee-head
   variable (`p2(K, K)`, both `In`) aliases the actuals at the call, so
   the caller's later goal is not the cause. The refusal stays (an
   unbound actual into an `In` position) but names the `In`
   violation. *)
let test_repeat_head_in_refused _ =
  expect_call_in_refusal ~line:21 ~col:26 ~end_col:34 ~var:"W" ~callee:"p2/2"
    ~pos:1
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p2/2).
:- argument(p2/2, 1, payment_key_hash, in).
:- argument(p2/2, 2, payment_key_hash, in).
:- determinism(p2/2, semidet).
p2(K, K) :- count(q(K, _), N), N >= 2.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(W) :- tx_output(V, _), p2(W, V), tx_output(W, _).
|}
    ^ go_count "r(W)")

(* The C15 fix the diagnostic advises (bind before the call) keeps
   compiling. *)
let test_repeat_head_in_fixed_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p2/2).
:- argument(p2/2, 1, payment_key_hash, in).
:- argument(p2/2, 2, payment_key_hash, in).
:- determinism(p2/2, semidet).
p2(K, K) :- count(q(K, _), N), N >= 2.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(W) :- tx_output(V, _), tx_output(W, _), p2(W, V).
|}
    ^ go_count "r(W)")

(* Lane 94 r24 (review r22 B1, 10-helper chain): a doubled unbound
   actual through a chain of intermediaries still binds through
   itself, so the outer call names the owner predicate holding the
   later binder (`r10/2`'s `=/2`), never the caller's later
   `tx_output/2`. *)
let test_chain_owner_binder_refused _ =
  expect_call_owner_binder_refusal ~line:22 ~col:5 ~end_col:13 ~var:"W"
    ~agg:"count/2" ~callee:"r0/2" ~owner:"r10/2" ~binder:"=/2"
    ~tail:"aggregate"
    (skeleton "go/1"
    ^ {|
q(P, A) :- tx_output(P, A).
r0(K, M) :- r1(K, M).
r1(K, M) :- r2(K, M).
r2(K, M) :- r3(K, M).
r3(K, M) :- r4(K, M).
r4(K, M) :- r5(K, M).
r5(K, M) :- r6(K, M).
r6(K, M) :- r7(K, M).
r7(K, M) :- r8(K, M).
r8(K, M) :- r9(K, M).
r9(K, M) :- r10(K, M).
r10(K, M) :- tx_output(M, _), count(q(K, _), N), N >= 2, K = M.
|}
    ^ go_count "r0(W, W), tx_output(W, 5)")

(* The chain fix the diagnostic advises (bind the grouping variable
   before the aggregate in the owner) keeps compiling. *)
let test_chain_owner_binder_fixed_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
q(P, A) :- tx_output(P, A).
r0(K, M) :- r1(K, M).
r1(K, M) :- r2(K, M).
r2(K, M) :- r3(K, M).
r3(K, M) :- r4(K, M).
r4(K, M) :- r5(K, M).
r5(K, M) :- r6(K, M).
r6(K, M) :- r7(K, M).
r7(K, M) :- r8(K, M).
r8(K, M) :- r9(K, M).
r9(K, M) :- r10(K, M).
r10(K, M) :- tx_output(M, _), K = M, count(q(K, _), N), N >= 2.
|}
    ^ go_count "r0(W, W), tx_output(W, 5)")

(* Lane 94 r24 (review r22 B1, N1f outer shape): the doubled actual
   lives one level down (`r(W) :- p6(W, W)`), so the outer call
   `r(X)` names `p6/2`'s `=/2` instead of the caller's later
   `tx_output/2`. *)
let test_chain_outer_alias_owner_refused _ =
  expect_call_owner_binder_refusal ~line:24 ~col:5 ~end_col:9 ~var:"X"
    ~agg:"count/2" ~callee:"r/1" ~owner:"p6/2" ~binder:"=/2"
    ~tail:"aggregate"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p6/2).
:- argument(p6/2, 1, payment_key_hash, out).
:- argument(p6/2, 2, payment_key_hash, out).
:- determinism(p6/2, nondet).
p6(K, M) :- tx_output(M, _), count(q(K, _), N), N >= 2, K = M.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(W) :- p6(W, W).
|}
    ^ go_count "r(X), tx_output(X, 5)")

(* The outer fix the diagnostic advises (bind before the aggregate in
   the owner) keeps compiling. *)
let test_chain_outer_alias_owner_fixed_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p6/2).
:- argument(p6/2, 1, payment_key_hash, out).
:- argument(p6/2, 2, payment_key_hash, out).
:- determinism(p6/2, nondet).
p6(K, M) :- tx_output(M, _), K = M, count(q(K, _), N), N >= 2.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(W) :- p6(W, W).
|}
    ^ go_count "r(X), tx_output(X, 5)")

(* Lane 94 r24 (review r22 N2, C13 shape): a call-site refusal over a
   wildcard-derived actual prints the callee formal (`K`, the variable
   the aggregate reads) at the inner call span (`p(W)` in `r/1`, where
   the binding goal must move), never an internal `_llwild_N` name
   and never the outer `r(_)` call span. *)
let test_wild_call_refusal_names_formal _ =
  expect_call_wild_refusal ~line:20 ~col:9 ~end_col:13 ~var:"K"
    ~agg:"count/2" ~binder:"tx_output/2"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, in).
:- determinism(p/1, semidet).
p(K) :- count(q(K, _), N), N >= 2.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(W) :- p(W), tx_output(W, _).
|}
    ^ go_count "r(_)")

(* The C13 fix the diagnostic advises (move the binding goal before
   the call) keeps compiling. *)
let test_wild_call_refusal_fixed_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, in).
:- determinism(p/1, semidet).
p(K) :- count(q(K, _), N), N >= 2.
:- predicate(r/1).
:- argument(r/1, 1, payment_key_hash, out).
:- determinism(r/1, nondet).
r(W) :- tx_output(W, _), p(W).
|}
    ^ go_count "r(_)")

(* Lane 94 r22 (review r20 N3, V4 shape): a both-free `=` over an
   inlined body local prints the source variable (`V`), never an
   internal `_llh_N` name, at the exact `=` span. *)
let test_equal_body_local_names_source _ =
  expect_lower_equal_named_refusal ~line:20 ~col:9 ~end_col:14 ~var:"V"
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, in).
:- determinism(p/1, semidet).
p(K) :- count(q(K, _), N), N >= 2.
:- predicate(s/1).
:- argument(s/1, 1, payment_key_hash, in).
:- determinism(s/1, semidet).
s(W) :- W = V, p(V).
:- predicate(u/1).
:- argument(u/1, 1, payment_key_hash, out).
:- determinism(u/1, nondet).
u(W) :- s(W), tx_output(W, _).
|}
    ^ go_count "u(W)")

(* The V4 fix (bind the local before the `=`) keeps compiling. *)
let test_equal_body_local_fixed_ok _ =
  expect_lower_ok
    (skeleton "go/1"
    ^ {|
:- predicate(q/2).
:- argument(q/2, 1, payment_key_hash, out).
:- argument(q/2, 2, integer, out).
:- determinism(q/2, nondet).
q(P, A) :- tx_output(P, A).
:- predicate(p/1).
:- argument(p/1, 1, payment_key_hash, in).
:- determinism(p/1, semidet).
p(K) :- count(q(K, _), N), N >= 2.
:- predicate(s/1).
:- argument(s/1, 1, payment_key_hash, in).
:- determinism(s/1, semidet).
s(W) :- tx_output(V, _), W = V, p(V).
:- predicate(u/1).
:- argument(u/1, 1, payment_key_hash, out).
:- determinism(u/1, nondet).
u(W) :- s(W), tx_output(W, _).
|}
    ^ go_count "u(W)")

(* Lane 94 r22 (review r20 N4, X2 shape): a negation over a variable
   whose later `=` binds nothing (both sides unbound) refuses at check
   time naming `=/2` with a fix that compiles — never the move, which
   still refuses. *)
let test_neg_bothfree_eq_binds_nothing _ =
  let error = check_refusal
    (skeleton "go/1"
    ^ {|
:- predicate(bad/1).
:- argument(bad/1, 1, payment_key_hash, in).
:- determinism(bad/1, semidet).
bad(P) :- tx_output(P, 5).
|}
    ^ go_count "not(bad(K)), K = J, tx_output(J, _)") in
  assert_equal ~msg:"refusal code" "CLOG-E3103" error.LC.code;
  let text = LS.format_error error in
  assert_bool
    (Printf.sprintf "names variable K: %s" text)
    (contains text "`K`");
  assert_bool
    (Printf.sprintf "names =/2: %s" text)
    (contains text "`=/2`");
  assert_bool
    (Printf.sprintf "says the = binds nothing: %s" text)
    (contains text "binds nothing (both sides are unbound)");
  assert_bool
    (Printf.sprintf "advises a positive goal first: %s" text)
    (contains text "with a positive goal before the negation");
  assert_bool
    (Printf.sprintf "never suggests the move: %s" text)
    (not (contains text "move the binding goal"))

(* The X2 fix the diagnostic advises (bind `K` with a positive goal
   before the negation) keeps compiling. *)
let test_neg_bothfree_eq_fixed_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(bad/1).
:- argument(bad/1, 1, payment_key_hash, in).
:- determinism(bad/1, semidet).
bad(P) :- tx_output(P, 5).
|}
    ^ go_count "tx_output(K, _), not(bad(K)), K = J, tx_output(J, _)")

(* The N4 twin: a later `=` against a bound variable still grounds, so
   the move advice stays. *)
let test_neg_later_eq_bound_moves _ =
  expect_code_refusal ~code:"CLOG-E3103"
    ~suggest:"move the binding goal before the negation" ~var:"K"
    (skeleton "go/1"
    ^ {|
:- predicate(bad/1).
:- argument(bad/1, 1, payment_key_hash, in).
:- determinism(bad/1, semidet).
bad(P) :- tx_output(P, 5).
|}
    ^ go_count "tx_output(J, _), not(bad(K)), K = J")

(* Lane 94 r24 (review r22 N1): the other side of the later `=` may
   become bound between the negation and the `=` (`J` is bound by the
   `tx_output` in between), so the `=` grounds when moved and the
   binds-nothing text must not fire — only the move advice stays. *)
let test_neg_later_eq_bound_between_moves _ =
  let error =
    check_refusal
      (skeleton "go/1"
      ^ {|
:- predicate(bad/1).
:- argument(bad/1, 1, payment_key_hash, in).
:- determinism(bad/1, semidet).
bad(P) :- tx_output(P, 5).
|}
      ^ go_count "not(bad(K)), tx_output(J, _), K = J")
  in
  assert_equal ~msg:"refusal code" "CLOG-E3103" error.LC.code;
  let text = LS.format_error error in
  assert_bool
    (Printf.sprintf "names variable K: %s" text)
    (contains text "`K`");
  assert_bool
    (Printf.sprintf "names =/2: %s" text)
    (contains text "`=/2`");
  assert_bool
    (Printf.sprintf "no binds-nothing text: %s" text)
    (not (contains text "binds nothing"));
  assert_bool
    (Printf.sprintf "advises the move: %s" text)
    (contains text "move the binding goal before the negation")

(* The between-fix the diagnostic advises (move the grounding `=`
   before the negation) keeps compiling. *)
let test_neg_later_eq_bound_between_fixed_ok _ =
  check_ok
    (skeleton "go/1"
    ^ {|
:- predicate(bad/1).
:- argument(bad/1, 1, payment_key_hash, in).
:- determinism(bad/1, semidet).
bad(P) :- tx_output(P, 5).
|}
    ^ go_count "tx_output(J, _), K = J, not(bad(K))")

(* Lane 94 r20 (review r18 N1): a negation over a variable bound only
   by a later goal refuses at check time with the ADDENDUM 11 text
   naming the later binding goal and the fix. *)
let test_neg_bound_later_refused _ =
  expect_code_refusal ~code:"CLOG-E3103"
    ~suggest:"move the binding goal before the negation" ~var:"K"
    (skeleton "go/1"
    ^ {|
:- predicate(bad/1).
:- argument(bad/1, 1, payment_key_hash, in).
:- determinism(bad/1, semidet).
bad(P) :- tx_output(P, 5).
|}
    ^ go_count "not(bad(K)), tx_output(K, _)")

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
      "anon in never excuses out" >:: test_anon_in_never_excuses_out;
      "named in out anon refused" >:: test_named_in_out_anon_refused;
      "anon in compound refused" >:: test_anon_in_compound_refused;
      "named compound destructuring ok" >:: test_named_compound_destructuring_ok;
      "nested anon in ok" >:: test_nested_anon_in_ok;
      "in repeated head ok" >:: test_in_repeated_head_ok;
      "forward chain ok" >:: test_forward_chain_ok;
      "pure cycle refused" >:: test_pure_cycle_refused;
      "equal before producer ok" >:: test_equal_before_producer_ok;
      "aggregate root ok" >:: test_aggregate_root_ok;
      "aggregate root eqfirst refused" >:: test_aggregate_root_eqfirst_refused;
      "signer fwd refused" >:: test_signer_fwd_refused;
      "signer rev ok" >:: test_signer_rev_ok;
      "count group fwd refused" >:: test_count_group_fwd_refused;
      "count group rev ok" >:: test_count_group_rev_ok;
      "sum group fwd refused" >:: test_sum_group_fwd_refused;
      "sum group rev ok" >:: test_sum_group_rev_ok;
      "neg fwd refused" >:: test_neg_fwd_refused;
      "neg rev ok" >:: test_neg_rev_ok;
      "count fresh enum refused" >:: test_count_fresh_enum_refused;
      "count fresh enum rev ok" >:: test_count_fresh_enum_rev_ok;
      "count alias after refused" >:: test_count_alias_after_refused;
      "count headout late refused" >:: test_count_headout_late_refused;
      "count headout bound ok" >:: test_count_headout_bound_ok;
      "neg headout late refused" >:: test_neg_headout_late_refused;
      "sum late grouped refused" >:: test_sum_late_grouped_refused;
      "inhead mid call refused" >:: test_inhead_mid_call_refused;
      "inhead mid chain2 refused" >:: test_inhead_mid_chain2_refused;
      "inhead mid neg chain refused" >:: test_inhead_mid_neg_chain_refused;
      "inhead mid sum chain refused" >:: test_inhead_mid_sum_chain_refused;
      "inhead mid fold refused" >:: test_inhead_mid_fold_refused;
      "inhead mid undeclared caller refused"
        >:: test_inhead_mid_undeclared_caller_refused;
      "inhead mid undeclared callee refused"
        >:: test_inhead_mid_undeclared_callee_refused;
      "inhead mid bound chain ok" >:: test_inhead_mid_bound_chain_ok;
      "two aggs shared never ok" >:: test_two_aggs_shared_never_ok;
      "two aggs shared never swapped ok"
        >:: test_two_aggs_shared_never_swapped_ok;
      "two counts shared never ok" >:: test_two_counts_shared_never_ok;
      "neg bound later refused" >:: test_neg_bound_later_refused;
      "repeat actual callee binder refused"
        >:: test_repeat_actual_callee_binder_refused;
      "repeat actual callee binder fixed ok"
        >:: test_repeat_actual_callee_binder_fixed_ok;
      "repeat actual in refused" >:: test_repeat_actual_in_refused;
      "repeat actual in fixed ok" >:: test_repeat_actual_in_fixed_ok;
      "repeat head in refused" >:: test_repeat_head_in_refused;
      "repeat head in fixed ok" >:: test_repeat_head_in_fixed_ok;
      "wild call refusal names formal"
        >:: test_wild_call_refusal_names_formal;
      "wild call refusal fixed ok" >:: test_wild_call_refusal_fixed_ok;
      "equal body local names source" >:: test_equal_body_local_names_source;
      "equal body local fixed ok" >:: test_equal_body_local_fixed_ok;
      "neg bothfree eq binds nothing" >:: test_neg_bothfree_eq_binds_nothing;
      "neg bothfree eq fixed ok" >:: test_neg_bothfree_eq_fixed_ok;
      "neg later eq bound moves" >:: test_neg_later_eq_bound_moves;
      "neg later eq bound between moves"
        >:: test_neg_later_eq_bound_between_moves;
      "neg later eq bound between fixed ok"
        >:: test_neg_later_eq_bound_between_fixed_ok;
      "chain owner binder refused" >:: test_chain_owner_binder_refused;
      "chain owner binder fixed ok" >:: test_chain_owner_binder_fixed_ok;
      "chain outer alias owner refused"
        >:: test_chain_outer_alias_owner_refused;
      "chain outer alias owner fixed ok"
        >:: test_chain_outer_alias_owner_fixed_ok;
      "literal head ok" >:: test_literal_head_ok;
      "union bound ok" >:: test_union_bound_ok;
      "ground fact ok" >:: test_ground_fact_ok;
    ]

let () = run_test_tt_main suite

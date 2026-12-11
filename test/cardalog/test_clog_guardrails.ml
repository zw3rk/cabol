(** Paradigm guardrail matrix (OPEN-WORLD-GOLDEN-SPEC §3, CardaLog column),
    checker safety rules, authentic-Prolog value-level semantics and module
    hygiene.

    Each refusal is a located [CLOG-E*] diagnostic at the offending token
    (line asserted), never a generic crash. *)

open OUnit2
open Clog_support

let prelude = ":- module(t, [spend/1]).\n:- use_module(cardano_plutus_v3).\n"
let head = "spend(script_context(Tx, _, spending_script(_, _)))"
let key = "pkh('6f776e65725f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f')"

(* body appended after the prelude (clause lines start at line 3) *)
let refused ~code ?line body =
  let src = prelude ^ body in
  let ds = compile_errors ~filename:"g.clog" src in
  assert_bool
    (Printf.sprintf "expected %s for %S, got %s" code body (diag_text ds))
    (has_code code ds);
  let d = List.find (fun (d : D.t) -> d.D.code = code) ds in
  match (d.D.primary, line) with
  | None, _ -> assert_failure (code ^ " must be located")
  | Some l, Some line ->
      assert_equal ~msg:(code ^ " line for " ^ body) ~printer:string_of_int line l.D.line_start
  | Some _, None -> ()

let test_drift_tokens _ =
  (* Legacy line DSL, uppercase. *)
  refused ~code:"CLOG-E2820" ~line:3 "FACT payment(10).\n";
  refused ~code:"CLOG-E2820" ~line:3 "RULE r(X) :- true.\n";
  refused ~code:"CLOG-E2820" ~line:3 "THRESHOLD 25.\n";
  (* Cut. *)
  refused ~code:"CLOG-E2811" ~line:3
    (head ^ " :- tx_signed_by(Tx, " ^ key ^ "), !.\n");
  (* Dynamic database. *)
  List.iter
    (fun w -> refused ~code:"CLOG-E2812" ~line:3 (head ^ " :- " ^ w ^ "(foo(1)).\n"))
    [ "assert"; "asserta"; "assertz"; "retract"; "retractall" ];
  (* while loops. *)
  refused ~code:"CLOG-E2821" ~line:3 (head ^ " :- while(true).\n");
  refused ~code:"CLOG-E2821" ~line:3 (head ^ " :- WHILE.\n");
  (* Dynamic meta-call refused; static call/… is admitted (Wave 4b-2c,
     covered positively in test_clog_wave4b). *)
  refused ~code:"CLOG-E2813" ~line:3 (head ^ " :- call(G).\n");
  refused ~code:"CLOG-E2813" ~line:3 (head ^ " :- findall(X, true, L).\n");
  (* If-then-else is not a CardaLog body form. *)
  refused ~code:"CLOG-E2822" ~line:3
    (head ^ " :- ( tx_signed_by(Tx, " ^ key ^ ") -> true ; true ).\n");
  (* Queries and SQL-shaped input are not Prolog source. *)
  refused ~code:"CLOG-E1002" ~line:3 "?- spend(x).\n";
  refused ~code:"CLOG-E1002" ~line:3 "SELECT lovelace FROM outputs WHERE owner = ben.\n";
  (* Retired directive spellings. *)
  refused ~code:"CLOG-E2001" ~line:3 ":- plutus(v3).\n";
  refused ~code:"CLOG-E2001" ~line:3 ":- export_validator(spend/1).\n"

let test_declarations _ =
  let no_module = ":- use_module(cardano_plutus_v3).\n" ^ head ^ ".\n" in
  assert_bool "missing :- module"
    (has_code "CLOG-E2002" (compile_errors ~filename:"g.clog" no_module));
  let no_import = ":- module(t, [spend/1]).\n" ^ head ^ ".\n" in
  assert_bool "missing use_module"
    (has_code "CLOG-E2004" (compile_errors ~filename:"g.clog" no_import));
  refused ~code:"CLOG-E2003" ":- use_module(library(lists)).\n";
  refused ~code:"CLOG-E3109" ~line:3
    (":- mode(spend(in), nondet).\n" ^ head ^ " :- tx_signed_by(Tx, " ^ key ^ ").\n");
  refused ~code:"CLOG-E2010" ":- data t/1 = [].\n";
  refused ~code:"CLOG-E2010" ":- data a/2 = [a(integer) -> constr(0)].\n"

let test_checker_safety _ =
  (* Unbound variable in negation (floundering). *)
  refused ~code:"CLOG-E3110" ~line:3 (head ^ " :- \\+ tx_signed_by(Tx, K).\n");
  (* Cyclic negation: non-stratified. *)
  refused ~code:"CLOG-E3201"
    (head ^ " :- a(Tx).\na(Tx) :- \\+ b(Tx).\nb(Tx) :- \\+ a(Tx).\n");
  refused ~code:"CLOG-E3201" (head ^ " :- a(Tx).\na(Tx) :- \\+ a(Tx).\n");
  (* Recursion is unbounded. *)
  refused ~code:"CLOG-E2815" (head ^ " :- a(Tx).\na(Tx) :- a(Tx).\n");
  refused ~code:"CLOG-E2815" (head ^ " :- a(Tx).\na(Tx) :- b(Tx).\nb(Tx) :- a(Tx).\n");
  (* Index-less generator would deduplicate. *)
  refused ~code:"CLOG-E3122" ~line:3
    (head ^ " :- sum_all(A, (tx_output(Tx, O), out_lovelace(O, A)), T), T >= 1.\n");
  (* Modes. *)
  refused ~code:"CLOG-E3101" ~line:3 (head ^ " :- X >= 1.\n");
  refused ~code:"CLOG-E3102" ~line:3 (head ^ " :- tx_signed_by(Tx, K).\n");
  refused ~code:"CLOG-E3102" ~line:3 (head ^ " :- tx_signed_by(Tx, _).\n");
  refused ~code:"CLOG-E3104" (head ^ " :- q(Tx, V), V >= 0.\nq(Tx, _X) :- tx_signed_by(Tx, " ^ key ^ ").\n");
  (* Determinism: an output argument needs a det predicate. *)
  refused ~code:"CLOG-E3108"
    (head ^ " :- q(Tx, V), V >= 0.\nq(Tx, X) :- tx_signed_by(Tx, " ^ key ^ "), X is 1.\n");
  (* Aggregates start with a ledger generator. *)
  refused ~code:"CLOG-E3120" ~line:3
    (head ^ " :- sum_all(A, A is 1, T), T >= 1.\n");
  (* Names and types. *)
  refused ~code:"CLOG-E3004" ~line:3 (head ^ " :- nope(Tx).\n");
  refused ~code:"CLOG-E3003" ~line:3 (head ^ " :- tx_signed_by(Tx, pkh('abcd')).\n");
  refused ~code:"CLOG-E3001" ~line:3 (head ^ " :- X is 1, X = \"s\".\n");
  refused ~code:"CLOG-E3103" ~line:3 (head ^ " :- X = Y.\n");
  (* Output-only entry: the entry takes exactly script_context(..). *)
  refused ~code:"CLOG-E3014" ~line:3 "spend(x).\n";
  refused ~code:"CLOG-E3013" ~line:3 "spend(script_context(_, _, nothing)).\n"

(* ------------------------------------------------------------------ *)
(* Authentic Prolog features, at value level.                           *)
(* ------------------------------------------------------------------ *)

let features =
  prelude
  ^ ":- data pair/2 = [pair(integer, integer) -> constr(0)].\n\
     spend(script_context(Tx, Redeemer, spending_script(_, _))) :-\n\
    \    decode_data(Redeemer, pair(A, B)),\n\
    \    S is A + B * 2,\n\
    \    ( S =:= 7 ; S =:= 9 ),\n\
    \    A =\\= B,\n\
    \    \\+ tx_signed_by(Tx, " ^ key ^ "),\n\
    \    D is B - A, D < 10, A =< 100,\n\
    \    twice(A, T), T > 0.\n\
     twice(X, Y) :- Y is X * 2.\n"

let ctx a b ~sigs =
  ctx_of ~inputs:[] ~outputs:[]
    ~range:(interval (bound neginf true) (bound posinf true))
    ~sigs ~redeemer:(uC 0 [ uI a; uI b ])
    ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ()

let test_prolog_semantics _ =
  let p = progs ~filename:"features.clog" features in
  let line needle = Printf.sprintf "cir: require failed @features.clog:%d" (line_of features needle) in
  check_accept ~label:"S=7 (first disjunct)" p (ctx 1 3 ~sigs:[]);
  check_accept ~label:"S=9 (second disjunct)" p (ctx 1 4 ~sigs:[]);
  check_reject ~expect:(line "( S =:= 7") ~label:"S=5 neither disjunct" p (ctx 1 2 ~sigs:[]);
  check_reject ~expect:(line "A =\\= B") ~label:"A = B" p (ctx 3 3 ~sigs:[]);
  check_reject ~expect:(line "\\+ tx_signed_by") ~label:"negated signer present" p
    (ctx 1 3 ~sigs:[ Bytes.of_string ("owner" ^ String.make 23 '_') ]);
  check_accept ~label:"other signer is fine" p (ctx 1 3 ~sigs:[ Bytes.make 28 'Z' ]);
  check_reject ~expect:(line "D < 10") ~label:"D = 22 >= 10" p (ctx (-9) 8 ~sigs:[]);
  check_reject ~expect:(line "T > 0") ~label:"twice(A) not positive" p (ctx (-1) 4 ~sigs:[])


(* A generator used as a goal is an existential (one fold-any), in a
   committed position and under negation. *)
let existential =
  prelude
  ^ "spend(script_context(Tx, _, spending_script(_, _))) :-\n\
    \    pays_big(Tx, pkh('4b313131313131313131313131313131313131313131313131313131')),\n\
    \    \\+ pays_big(Tx, pkh('4b323232323232323232323232323232323232323232323232323232')).\n\
     pays_big(Tx, Who) :-\n\
    \    tx_output(Tx, _, Out), out_pkh(Out, Who), out_lovelace(Out, A), A >= 10.\n"

let test_existential _ =
  let k1 = Bytes.of_string ("K" ^ String.make 27 '1') and k2 = Bytes.of_string ("K" ^ String.make 27 '2') in
  let p = progs ~filename:"exist.clog" existential in
  let out who n = txout (addr_pkh who) n [] None in
  let ctx outputs =
    ctx_of ~inputs:[] ~outputs
      ~range:(interval (bound neginf true) (bound posinf true))
      ~sigs:[] ~redeemer:(uC 0 [])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ()
  in
  let line needle = Printf.sprintf "cir: require failed @exist.clog:%d" (line_of existential needle) in
  check_accept ~label:"K1 has a big output (second of two)" p
    (ctx [ out k1 5; out k1 10 ]);
  check_accept ~label:"order does not matter" p (ctx [ out k1 10; out k1 5; out k2 9 ]);
  check_reject ~expect:(line "tx_output(Tx, _, Out)") ~label:"only small outputs for K1" p
    (ctx [ out k1 5; out k1 9 ]);
  check_reject ~expect:(line "\\+ pays_big") ~label:"K2 also has a big output" p
    (ctx [ out k1 10; out k2 10 ])

(* Multi-clause facts select by head pattern; helpers are det functions. *)
let multi =
  prelude
  ^ ":- data kind/0 = [small -> constr(0), big -> constr(1)].\n\
     spend(script_context(_, Redeemer, spending_script(_, _))) :-\n\
    \    decode_data(Redeemer, Kind),\n\
    \    limit(Kind, Limit),\n\
    \    Limit >= 10.\n\
     limit(small, 5).\n\
     limit(big, 50).\n"

let test_multi_clause_function _ =
  let p = progs ~filename:"multi.clog" multi in
  let ctx kind =
    ctx_of ~inputs:[] ~outputs:[]
      ~range:(interval (bound neginf true) (bound posinf true))
      ~sigs:[] ~redeemer:(uC kind [])
      ~scriptinfo:(scriptinfo_spending spent_ref (uC 0 [])) ()
  in
  check_accept ~label:"big -> 50" p (ctx 1);
  check_reject ~label:"small -> 5" p (ctx 0);
  check_reject ~expect:"cir: bad variant shape" ~label:"unknown kind" p (ctx 2)

(* ------------------------------------------------------------------ *)
(* Module hygiene.                                                      *)
(* ------------------------------------------------------------------ *)

let test_module_hygiene _ =
  let dir = "../../src/cardalog" in
  let files = Array.to_list (Sys.readdir dir) in
  let ml = List.filter (fun f -> Filename.check_suffix f ".ml") files in
  let base = List.map Filename.chop_extension ml in
  let starts p s = String.length s >= String.length p && String.sub s 0 (String.length p) = p in
  List.iter
    (fun m ->
      assert_bool ("retired planner module still present: " ^ m)
        (not (starts "fc0" m || starts "residual_sc" m || starts "locked_" m)))
    base;
  let core = List.filter (fun m -> not (starts "midnight_" m || m = "syntax" || m = "checked" || m = "nongoal")) base in
  Printf.printf "CLOG modules: core=[%s] midnight=[%s]\n%!"
    (String.concat " " (List.sort compare core))
    (String.concat " "
       (List.sort compare (List.filter (fun m -> starts "midnight_" m || m = "syntax" || m = "checked" || m = "nongoal") base)));
  assert_bool "core modules within the 7-9 budget" (List.length core <= 9);
  (* No residual builders anywhere in the frontend. *)
  List.iter
    (fun f ->
      let text = read_file (Filename.concat dir f) in
      assert_bool (f ^ " must not use Residual_sc_fragment")
        (not (includes text "Residual_sc_fragment")))
    (List.filter (fun f -> Filename.check_suffix f ".ml" || Filename.check_suffix f ".mli") files)

let suite =
  "clog_guardrails"
  >::: [
         "drift-tokens" >:: test_drift_tokens;
         "declarations" >:: test_declarations;
         "checker-safety" >:: test_checker_safety;
         "prolog-semantics" >:: test_prolog_semantics;
         "existential" >:: test_existential;
         "multi-clause-function" >:: test_multi_clause_function;
         "module-hygiene" >:: test_module_hygiene;
       ]

let () = run_test_tt_main suite

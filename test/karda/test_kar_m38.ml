(* M38 — the Karda cost path runs pluc through the contained bounded runner.

   Array_core.pluc_cost_of_uplc used to build a shell command line with raw
   [Sys.command]: no timeout, output through a shell redirect, and the
   [--arg '<apply>'] value interpolated inside single quotes, so any apply
   containing an apostrophe broke the command. It now goes through
   [Cabol_backend.Pluc_process.run_contained]: shell-free spawn with the arg
   as its own argv element, a wall-clock bound, byte-capped output, and a
   diagnostic that carries pluc's own first stderr line on failure.

   Test law trio (skips when pluc is absent, matching the established
   cost-test convention):
   + a measurable program returns Ok costs through the bounded runner.
   - a failing pluc run is bounded into an Error naming the tool phase and
     pluc's own diagnostic — never an exception, never a hang.
   R reg_M38_quote_survives_to_pluc carries the original quoting repro: an
     apply containing a single quote must reach pluc intact (pluc reports
     "Unbound variable: it's"), which the old shell line could never do. *)

open OUnit2
open Cabol_karda

module Core = Array_core

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

let applied_program = "(program 1.0.0 (lam x (con integer 1)))"

(** + M38: the cost path works end to end through the bounded runner. *)
let test_M38_cost_via_bounded_runner _ctx =
  if Core.pluc_on_path () then
    match
      Core.pluc_cost_of_uplc ~apply:"(con unit ())" applied_program
    with
    | Ok cost -> (
        assert_bool "cpu measured" (cost.Core.cpu <> None);
        assert_bool "mem measured" (cost.Core.mem <> None);
        match cost.Core.cpu with
        | Some cpu -> assert_bool "cpu is positive" (cpu > 0)
        | None -> ())
    | Error message ->
        assert_failure ("bounded runner failed on valid program: " ^ message)
  else skip_if true "pluc not on PATH"

(** - M38: a failing pluc run is bounded into a diagnostic naming the tool
    phase and carrying pluc's own cause. *)
let test_M38_failing_pluc_bounded _ctx =
  if Core.pluc_on_path () then
    match Core.pluc_cost_of_uplc "not uplc" with
    | Ok _ -> assert_failure "garbage input must not yield costs"
    | Error message -> (
        assert_bool "names the tool phase"
          (contains_sub ~sub:"pluc --costs-stdout failed" message);
        (* pluc exits 2 for the parse/scope/format class (USAGE.md of
           pluc, "Exit Codes"); it exited 1 for every failure before the
           pin of 2026-10-14. *)
        assert_bool "carries the bounded exit"
          (contains_sub ~sub:"(exit 2)" message);
        match Core.pluc_cost_of_uplc "" with
        | Ok _ -> assert_failure "empty input must not yield costs"
        | Error _ -> ())
  else skip_if true "pluc not on PATH"

(** R reg_M38_quote_survives_to_pluc — the original repro: [--arg] with a
    single quote. The apostrophe must reach pluc intact as an argv element
    (pluc answers "Unbound variable: it's"), instead of breaking the old
    shell command line. *)
let reg_M38_quote_survives_to_pluc _ctx =
  if Core.pluc_on_path () then
    match Core.pluc_cost_of_uplc ~apply:"it's" applied_program with
    | Ok _ -> assert_failure "a bare word arg cannot apply to a lambda"
    | Error message ->
        assert_bool "the apostrophe reached pluc intact"
          (contains_sub ~sub:"it's" message)
  else skip_if true "pluc not on PATH"

let suite =
  "karda M38 contained pluc cost runner" >::: [
    "M38 cost via bounded runner" >:: test_M38_cost_via_bounded_runner;
    "M38 failing pluc bounded" >:: test_M38_failing_pluc_bounded;
    "reg_M38_quote_survives_to_pluc" >:: reg_M38_quote_survives_to_pluc;
  ]

let () = run_test_tt_main suite

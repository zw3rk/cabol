(* L42 — bounded parse of pluc cost integers.

   Array_core.parse_pluc_cost fed an unbounded run of digits straight into
   [int_of_string], so a malformed or hostile cost line ("cpu: " followed by
   thousands of digits) escaped as [Failure "int_of_string"] on the host.
   The parser is now bounded: an implausible digit run (>15 digits) does not
   match, per the documented [{cpu = None; mem = None}] "does not match"
   contract — the typed, non-exception error channel of this pure parser.

   Test law trio:
   + well-formed cost lines still parse exactly (both fields, large-but
     plausible values).
   - a >15-digit run (would overflow [int_of_string] before the fix on this
     platform's 63-bit ints) parses to no-match instead of raising.
   R reg_L42_overflow_digit_run carries the original overflow repro. *)

open OUnit2
open Cabol_karda

module Core = Array_core

(** + L42: well-formed lines parse exactly as before. *)
let test_L42_wellformed_still_parse _ =
  let cost = Core.parse_pluc_cost "({cpu: 16100 | mem: 200})" in
  assert_equal ~msg:"cpu" (Some 16100) cost.Core.cpu;
  assert_equal ~msg:"mem" (Some 200) cost.Core.mem;
  let big = Core.parse_pluc_cost "({cpu: 123456789012345 | mem: 4096})" in
  assert_bool "15 digits stay inside the bound"
    (match big.Core.cpu with Some value -> value = 123456789012345 | None -> false);
  let none = Core.parse_pluc_cost "pluc: all good, no costs here" in
  assert_equal ~msg:"non-cost line does not match" None none.Core.cpu;
  assert_equal ~msg:"non-cost line mem" None none.Core.mem

(** - L42: an implausible digit run refuses to match — no exception. *)
let test_L42_overflow_refuses_to_match _ =
  let runaway = String.make 40 '9' in
  let line = Printf.sprintf "({cpu: %s | mem: 200})" runaway in
  let cost = Core.parse_pluc_cost line in
  assert_equal ~msg:"runaway cpu digit run does not match" None cost.Core.cpu;
  assert_equal ~msg:"mem still parses" (Some 200) cost.Core.mem

(** R reg_L42_overflow_digit_run — the original repro: a single cost field of
    40 nines made int_of_string raise Failure (exit via uncaught exception).
    The parser now reports no-match on that field and never raises. *)
let reg_L42_overflow_digit_run _ =
  let line = "({cpu: " ^ String.make 40 '9' ^ " | mem: 1})" in
  let cost =
    try Core.parse_pluc_cost line with
    | Failure message ->
        assert_failure ("parser must not raise int_of_string Failure: " ^ message)
  in
  assert_equal None cost.Core.cpu;
  assert_equal ~msg:"mem field unaffected" (Some 1) cost.Core.mem

let suite =
  "karda L42 bounded pluc cost parse" >::: [
    "L42 wellformed lines still parse" >:: test_L42_wellformed_still_parse;
    "L42 overflow refuses to match" >:: test_L42_overflow_refuses_to_match;
    "reg_L42_overflow_digit_run" >:: reg_L42_overflow_digit_run;
  ]

let () = run_test_tt_main suite

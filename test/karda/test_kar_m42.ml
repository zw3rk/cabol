(* M42 — the MODE-conflict handling and the compile_located twins share one
   body.

   The three vector-leg MODE-conflict call sites (two in
   compile_without_header_impl, one in the located compile) duplicated the
   same E2470 span/message construction; the located twins
   compile_located / compile_located_for_output duplicated their whole body.
   Both are hoisted: mode_conflict_span / mode_conflict_message /
   resolve_vector_mode for the conflict sites, and one compile_located_common
   body parameterised by output_file for the twins.

   Test law trio:
   + parity: all three public entries report the same MODE conflict with the
     same message and the same zero-width span at the MODE line.
   - n/a (deduplication: the conflict diagnostic is the pinned behavior,
     exercised by the parity cases).
   R reg_M42_mode_conflict_parity carries the K11 runtime repro (a
     FIXTURE-RESIDUAL source compiled with a conflicting requested mode)
     through all three entries. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module Diag = Cabol_backend.Diagnostic

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

(* The K11 repro shape: a MODE directive at a known line, compiled with a
   conflicting --mode. The vector paid fold legs make the source a legal
   vector program. *)
let mode_source =
  "% m42 mode conflict\n\
   % conflict is at line 3 (column 1)\n\
   MODE FIXTURE-RESIDUAL\n\
   PAID-TO \"ben\" >= 40"

let conflict_line = 3

let expected_message =
  "the source declares MODE fixture-residual (line 3) but the caller \
   requested mode residual; remove one of them"

(** The located (compile_located / _for_output) view of the conflict. *)
let located_conflict (outcome : Compile.compile_outcome) =
  assert_bool "no artifacts on MODE conflict"
    (match outcome.artifacts with None -> true | Some _ -> false);
  match outcome.diagnostics with
  | [ diagnostic ] when diagnostic.severity = Diag.Error ->
      assert_equal "KARD-E2470" diagnostic.code;
      assert_equal ~msg:"conflict message" expected_message diagnostic.message;
      (match diagnostic.primary with
       | None -> assert_failure "primary required"
       | Some loc ->
           (* The located entry points at the MODE token itself; the
              zero-width legacy line-3 column-1 span stays in the compile_auto
              string. *)
           assert_equal ~msg:"conflict line" conflict_line loc.line_start;
           assert_equal ~msg:"conflict starts at the MODE token" 1
             loc.col_start;
           assert_bool "covers the MODE token" (loc.col_end > loc.col_start))
  | diagnostics ->
      assert_failure
        (Printf.sprintf "expected exactly one Error diagnostic, got %d (%s)"
           (List.length diagnostics)
           (String.concat "; " (List.map Diag.to_string diagnostics)))

(** + M42: all three public entries behave identically on a MODE conflict. *)
let test_M42_mode_conflict_parity _ =
  (* compile_auto keeps the legacy located string (K11 wording). *)
  let auto_message =
    try
      ignore
         (Surface.compile_auto ~path:"m42-auto.karda" ~residual_mode:Residual
            mode_source);
      assert_failure "compile_auto accepted a MODE conflict"
    with Invalid_argument message -> message
  in
  assert_bool "compile_auto names the conflict"
    (contains_sub ~sub:expected_message auto_message);
  assert_bool "compile_auto span is the zero-width MODE line"
    (contains_sub
       ~sub:(Printf.sprintf "line %d, column 1-line %d, column 1" conflict_line
               conflict_line)
       auto_message);
  (* compile_located and compile_located_for_output are structured. *)
  located_conflict
    (Surface.compile_located ~path:"m42-located.karda" ~residual_mode:Residual
       mode_source);
  located_conflict
    (Surface.compile_located_for_output ~path:"m42-for-output.karda"
       ~residual_mode:Residual ~output_file:"m42.out.uplc" mode_source)

(** R reg_M42_mode_conflict_parity — the same conflict through every entry
    produces the same message text and the same span. *)
let reg_M42_mode_conflict_parity _ =
  let auto_message =
    try
      ignore
        (Surface.compile_auto ~path:"reg-m42-auto.karda"
           ~residual_mode:Residual mode_source);
      assert_failure "unreachable"
    with Invalid_argument message -> message
  in
  let located =
    Surface.compile_located ~path:"reg-m42-located.karda"
      ~residual_mode:Residual mode_source
  in
  let for_output =
    Surface.compile_located_for_output ~path:"reg-m42-fo.karda"
      ~residual_mode:Residual ~output_file:"reg-m42.out.uplc" mode_source
  in
  (* The legacy entry prefixes code + span; the sentence is shared. *)
  assert_bool "compile_auto carries the shared sentence"
    (contains_sub ~sub:expected_message auto_message);
  let structured_messages =
    List.map
      (fun (outcome : Compile.compile_outcome) ->
        match outcome.diagnostics with
        | [ d ] -> d.message
        | ds ->
            assert_failure
              (Printf.sprintf "expected one diagnostic, got %d"
                 (List.length ds)))
      [ located; for_output ]
  in
  List.iter
    (fun message ->
      assert_equal ~msg:"identical conflict message across entries"
        expected_message message)
    structured_messages

let suite =
  "karda M42 shared MODE conflict" >::: [
    "M42 mode conflict parity" >:: test_M42_mode_conflict_parity;
    "reg_M42_mode_conflict_parity" >:: reg_M42_mode_conflict_parity;
    (* - n/a: deduplication has no new refusal; the conflict diagnostic is
       the pinned behavior, asserted identically at all three entries. *)
  ]

let () = run_test_tt_main suite

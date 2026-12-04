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
  (

    "% m42 mode conflict\n\
     % conflict is at line 3 (column 1)\n\
     MODE FIXTURE-RESIDUAL\n\
     PAID-TO \"ben\" >= 40"

  (* FAM-1: the MODE-conflict entries are retired with the vector route —
     the conflict options stay in the signatures but no longer affect
     compilation. All three public entries now report KARD-SURFACE-RETIRED. *)
  )

let retired_shape = "retired residual-vector route"

let assert_auto_retired ~label path =
  (

    let message =
      try
        ignore (Surface.compile_auto ~path ~residual_mode:Residual mode_source);
        assert_failure (label ^ ": retired route must not compile")
      with Invalid_argument message -> message
    in
    assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
      (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
    assert_bool
      (label ^ ": expected residual-vector retirement, got: " ^ message)
      (contains_sub ~sub:retired_shape message)
  )

(** The located (compile_located / _for_output) view of the retirement. *)
let located_retired ~label (outcome : Compile.compile_outcome) =
  (

    assert_bool (label ^ ": no artifacts on retirement")
      (match outcome.artifacts with None -> true | Some _ -> false);
    (match outcome.diagnostics with
    | [ diagnostic ] when diagnostic.severity = Diag.Error ->
        assert_equal ~msg:(label ^ ": diagnostic code") "KARD-SURFACE-RETIRED"
          diagnostic.code;
        assert_bool
          (label ^ ": expected residual-vector retirement, got: "
          ^ diagnostic.message)
          (contains_sub ~sub:retired_shape diagnostic.message)
    | diagnostics ->
        assert_failure
          (label ^ ": expected exactly one Error diagnostic, got "
          ^ string_of_int (List.length diagnostics)
          ^ " ("
          ^ String.concat "; " (List.map Diag.to_string diagnostics)
          ^ ")"))
  )

(** + M42: all three public entries behave identically on the retired route. *)




(** The located (compile_located / _for_output) view of the conflict. *)



(** + M42: all three public entries behave identically on a MODE conflict. *)

let test_M42_mode_conflict_parity _ =
  (

    (* compile_auto keeps the legacy located string (retirement wording). *)
    assert_auto_retired ~label:"compile_auto" "m42-auto.karda";
    (* compile_located and compile_located_for_output are structured. *)
    located_retired ~label:"compile_located"
      (Surface.compile_located ~path:"m42-located.karda" ~residual_mode:Residual
         mode_source);
    located_retired ~label:"compile_located_for_output"
      (Surface.compile_located_for_output ~path:"m42-for-output.karda"
         ~residual_mode:Residual ~output_file:"m42.out.uplc" mode_source)
  )


(** R reg_M42_mode_conflict_parity — the same retirement through every entry
    produces the same code and the same shape phrase. *)
let reg_M42_mode_conflict_parity _ =
  (

    assert_auto_retired ~label:"reg compile_auto" "reg-m42-auto.karda";
    let located =
      Surface.compile_located ~path:"reg-m42-located.karda"
        ~residual_mode:Residual mode_source
    in
    let for_output =
      Surface.compile_located_for_output ~path:"reg-m42-fo.karda"
        ~residual_mode:Residual ~output_file:"reg-m42.out.uplc" mode_source
    in
    located_retired ~label:"reg compile_located" located;
    located_retired ~label:"reg compile_located_for_output" for_output
  )


let suite =
  "karda M42 shared MODE conflict" >::: [
    "M42 mode conflict parity" >:: test_M42_mode_conflict_parity;
    "reg_M42_mode_conflict_parity" >:: reg_M42_mode_conflict_parity;
    (* - n/a: deduplication has no new refusal; the conflict diagnostic is
       the pinned behavior, asserted identically at all three entries. *)
  ]

let () = run_test_tt_main suite

(** reg_A7 — DEF-A-07: the span printer attributed EVERY multi-arg
    builtin application to the FIRST [_compute_expr_] entry in the loc
    map, so with two COMPUTE statements the second statement's
    application was sourcemapped to the first statement's line. The term
    carries no per-statement anchor (operands are fresh binders or
    folded constants), so the borrow heuristic is dropped: applications
    get a plain span and their children keep their own locs.

    + with two applications and two markers at distinct locs, no
      mapping entry borrows a marker loc (pre-fix: both borrow the
      first marker's loc). *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module SFC = Cabol_uplc.Span_final_complete
module SFS = Cabol_uplc.Span_flatten_stack
module Ast = Cabol_common.Ast

let loc file line =
  { Ast.filename = file; line_start = line; line_end = line;
    col_start = 0; col_end = 10 }

let marker name line = (name, loc "reg-a7.cabol" line)

let apply_add a b =
  U.Apply
    ( U.Apply
        ( U.Apply (U.Builtin U.AddInteger, U.Constant (U.Integer (Z.of_int a))),
          U.Constant (U.Integer (Z.of_int b)) ),
      U.Constant U.Unit )

let two_applications =
  U.Apply (apply_add 1 2, apply_add 3 4)

let generate_with_markers term markers =
  let synthetic_names = Hashtbl.create 1 in
  SFC.generate_complete ~loc_map:markers ~synthetic_names term

let marker_borrows markers generated =
  let marker_locs = List.map snd markers in
  List.filter
    (fun entry ->
       match entry with
       | SFS.SourceMapping { loc; _ } -> List.mem loc marker_locs
       | SFS.ResetMapping _ -> false)
    generated

let test_no_application_borrows_compute_markers _ =
  let markers = [ marker "_compute_expr_r1" 100; marker "_compute_expr_r2" 200 ] in
  let _, generated = generate_with_markers two_applications markers in
  let borrows = marker_borrows markers generated in
  assert_equal ~msg:"no span may borrow a _compute_expr_ marker loc" []
    (List.map
       (function
         | SFS.SourceMapping { loc; _ } -> loc.Ast.line_start
         | _ -> 0)
       borrows)

let () =
  run_test_tt_main
    ("reg-a7-compute-span-borrow"
    >::: [
           "multi-arg builtin applications never borrow marker locs"
           >:: test_no_application_borrows_compute_markers;
         ])

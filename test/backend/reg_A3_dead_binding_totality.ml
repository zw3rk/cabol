(** reg_A3 — DEF-A-03 / decision D-2: dead-binding elimination may not
    turn rejection into acceptance. The old drop condition only looked
    for literal [Error] nodes, so an unused binding whose RHS fails at
    runtime on attacker-controlled input (unConstrData on non-Constr
    Data, headList [], divideInteger x 0) was silently erased: the
    unoptimized script rejected malformed input while O1+ accepted it.

    The drop is now additionally gated on [is_total arg'].

    + value-level: [\r. (\x. unit) (unConstrData r)] applied to
      [I 5] must FAIL at O0..O3 alike;
    − a total unused argument is still dropped (no AddInteger survives
      O3);
    R the keeping branch never inspects anything but the argument. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module O = Cabol_uplc.Optimize
module Eval = Cabol_backend.Eval_reference

let name n u = U.Name (n, u)

(* \r. (\x. con unit ()) (unConstrData r) *)
let fallible_unused_binding =
  U.Lambda
    ( name "r" 1,
      U.Apply
        ( U.Lambda (name "x" 2, U.Constant U.Unit),
          U.Apply (U.Builtin U.UnConstrData, U.Var (name "r" 1)) ))

(* \r. (\x. con unit ()) (addInteger 1 2) — total argument *)
let total_unused_binding =
  U.Lambda
    ( name "r" 1,
      U.Apply
        ( U.Lambda (name "x" 2, U.Constant U.Unit),
          U.Apply
            ( U.Apply (U.Builtin U.AddInteger, U.Constant (U.Integer Z.one)),
              U.Constant (U.Integer (Z.of_int 2)) )))

let levels =
  [ Cabol_common.Optimization_level.O0;
    Cabol_common.Optimization_level.O1;
    Cabol_common.Optimization_level.O2;
    Cabol_common.Optimization_level.O3 ]

let eval_on_int_data opt term =
  let optimized = O.optimize_at_level opt term in
  Eval.run_applied (U.mk_program optimized) [ U.Data (U.I (Z.of_int 5)) ]

let test_fallible_unused_binding_rejects_at_every_level _ =
  List.iter
    (fun lvl ->
       let outcome = eval_on_int_data lvl fallible_unused_binding in
       assert_bool
         (Printf.sprintf
            "unused unConstrData binding must still reject malformed Data \
             at %s (got %s)"
            (Cabol_common.Optimization_level.to_string lvl)
            (Eval.string_of_outcome outcome))
         (Eval.is_failure outcome))
    levels

let test_total_unused_binding_still_dropped _ =
  let optimized =
    O.optimize_at_level Cabol_common.Optimization_level.O3 total_unused_binding
  in
  let rec contains_add = function
    | U.TLocated (_, t) -> contains_add t
    | U.Builtin (U.AddInteger) -> true
    | U.Apply (f, x) -> contains_add f || contains_add x
    | U.Lambda (_, b) | U.Delay b | U.Force b -> contains_add b
    | _ -> false
  in
  assert_bool
    "a total unused argument must still be eliminated at O3"
    (not (contains_add optimized))

let () =
  run_test_tt_main
    ("reg-a3-dead-binding-totality"
    >::: [
           "unused unConstrData binding rejects at O0..O3"
           >:: test_fallible_unused_binding_rejects_at_every_level;
           "total unused argument still dropped" >:: test_total_unused_binding_still_dropped;
         ])

(** reg_A8 — DEF-A-08 / decision D-3: MissingDelayInRecursion demoted
    from SevError to Warning. The matched pattern
    [Lambda (_, Apply (Var _, Apply (Var x, Var x')))] with [x = x']
    also matches legal UPLC that merely resembles a Y-combinator
    self-application, so classifying it SevError turned a valid program
    into a failed structural validation.

    + the matched shape lands in [result.warnings], not [result.errors];
    − genuine errors (free variables) still classify as SevError. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module SV = Cabol_uplc.Structural_validator

let name n u = U.Name (n, u)

(* \g. \x. \f. g (x x) — the exact shape validate_recursion_patterns
   flags, with all variables bound so nothing else fires. *)
let self_application_shape =
  U.Lambda
    ( name "g" 1,
      U.Lambda
        ( name "x" 2,
          U.Lambda
            ( name "f" 3,
              U.Apply
                ( U.Var (name "g" 1),
                  U.Apply (U.Var (name "x" 2), U.Var (name "x" 2)) )) ))

let test_missing_delay_is_warning_not_error _ =
  let result = SV.validate_structure self_application_shape in
  assert_equal ~msg:"MissingDelayInRecursion must not be an error" []
    result.SV.errors;
  assert_bool
    "MissingDelayInRecursion must appear among the warnings"
    (List.exists (fun w -> w = SV.MissingDelayInRecursion) result.SV.warnings)

let test_free_variable_still_error _ =
  (* an unbound variable is a real error and must remain one *)
  let result = SV.validate_structure (U.Var (name "unbound" 9)) in
  assert_bool
    "FreeVariable must remain a SevError"
    (List.exists
       (function SV.FreeVariable _ -> true | _ -> false)
       result.SV.errors)

let () =
  run_test_tt_main
    ("reg-a8-missing-delay-warning"
    >::: [
           "self-application shape is a warning, not an error"
           >:: test_missing_delay_is_warning_not_error;
           "free variables remain errors" >:: test_free_variable_still_error;
         ])

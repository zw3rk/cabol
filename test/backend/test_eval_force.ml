(** CORRECTNESS-5: the reference evaluator's [Force] must match pluc
    0.2.0 on forcing values. Forcing a constant, a lambda, a
    monomorphic builtin, or a builtin past its force count fails in
    pluc ("Cannot force constant value", "Cannot force lambda value
    ...", "Cannot force non-polymorphic builtin", "Too many forces
    ..."); forcing a delay evaluates its body and forcing a
    polymorphic builtin within its count succeeds. The old arm
    returned [Ok] for every forced value. Each rejection below fails
    on the old code; each acceptance passes on both (preservation
    pins). Qualification: only forcing values matches pluc — the
    apply-time force-count check (DEBT-DEFECTS-2) and some error
    wordings still differ. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference

let run term = E.run (U.mk_program term)

let test_force_of_constant_fails _ =
  assert_bool "force of a constant must fail"
    (E.is_failure (run (U.Force (U.Constant (U.Integer Z.zero)))))

let test_force_of_lambda_fails _ =
  let x = U.Name ("x", 0) in
  assert_bool "force of a lambda must fail"
    (E.is_failure (run (U.Force (U.Lambda (x, U.Var x)))))

let test_force_of_monomorphic_builtin_fails _ =
  assert_bool "force of addInteger must fail"
    (E.is_failure (run (U.Force (U.Builtin U.AddInteger))))

let test_force_of_polymorphic_builtin_succeeds _ =
  match run (U.Force (U.Builtin U.IfThenElse)) with
  | E.Success _ -> ()
  | E.Failure msg -> assert_failure ("force of ifThenElse must succeed: " ^ msg)
  | E.Unsupported msg ->
      assert_failure ("force of ifThenElse must succeed: " ^ msg)

let test_double_force_of_single_var_builtin_fails _ =
  assert_bool "second force of ifThenElse must fail"
    (E.is_failure
       (run (U.Force (U.Force (U.Builtin U.IfThenElse)))))

let test_double_force_of_two_var_builtin_succeeds _ =
  match run (U.Force (U.Force (U.Builtin U.FstPair))) with
  | E.Success _ -> ()
  | E.Failure msg ->
      assert_failure ("two forces of fstPair must succeed: " ^ msg)
  | E.Unsupported msg ->
      assert_failure ("two forces of fstPair must succeed: " ^ msg)

let test_force_of_delayed_constant_succeeds _ =
  match run (U.Force (U.Delay (U.Constant (U.Integer (Z.of_int 5))))) with
  | E.Success (E.VConst (U.Integer z)) ->
      assert_equal ~printer:Z.to_string (Z.of_int 5) z
  | E.Success _ -> assert_failure "force of delay must yield the constant"
  | E.Failure msg -> assert_failure ("force of delay must succeed: " ^ msg)
  | E.Unsupported msg -> assert_failure ("force of delay must succeed: " ^ msg)

let () =
  run_test_tt_main
    ("eval-force-parity"
    >::: [
           "force of constant fails" >:: test_force_of_constant_fails;
           "force of lambda fails" >:: test_force_of_lambda_fails;
           "force of monomorphic builtin fails"
           >:: test_force_of_monomorphic_builtin_fails;
           "force of polymorphic builtin succeeds"
           >:: test_force_of_polymorphic_builtin_succeeds;
           "double force of single-var builtin fails"
           >:: test_double_force_of_single_var_builtin_fails;
           "double force of two-var builtin succeeds"
           >:: test_double_force_of_two_var_builtin_succeeds;
           "force of delayed constant succeeds"
           >:: test_force_of_delayed_constant_succeeds;
         ])

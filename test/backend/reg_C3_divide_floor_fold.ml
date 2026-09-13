(** C3: [divideInteger] constant-fold uses floor division ([Z.fdiv]),
    matching [Eval_reference] and Plutus. [(-7)/2] is [-4], not truncating
    [-3]. O0 eval of the unfolded redex agrees with O2/O3 folded terms. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module O = Cabol_uplc.Optimize
module Eval = Cabol_backend.Eval_reference

let rec view = function U.TLocated (_, term) -> view term | term -> term

let int n = U.Constant (U.Integer (Z.of_int n))

let divide_redex a b =
  U.Apply (U.Apply (U.Builtin U.DivideInteger, int a), int b)

let integer_of_term term =
  match view term with
  | U.Constant (U.Integer z) -> Some z
  | _ -> None

let eval_int term =
  match Eval.run (U.mk_program term) with
  | Eval.Success (Eval.VConst (U.Integer z)) -> z
  | other ->
      assert_failure
        ("eval expected integer, got " ^ Eval.string_of_outcome other)

let test_fold_negative_divides_floor _ =
  let term = divide_redex (-7) 2 in
  let o0 = O.optimize_at_level Cabol_common.Optimization_level.O0 term in
  let o2 = O.optimize_at_level Cabol_common.Optimization_level.O2 term in
  let o3 = O.optimize_at_level Cabol_common.Optimization_level.O3 term in
  assert_equal ~msg:"O0 eval of unfolded divideInteger (-7) 2"
    (Z.of_int (-4)) (eval_int o0);
  (match integer_of_term o2 with
   | Some z ->
       assert_equal ~msg:"O2 fold is floor -4, not truncating -3" (Z.of_int (-4))
         z
   | None ->
       assert_equal ~msg:"O2 eval still floors" (Z.of_int (-4)) (eval_int o2));
  (match integer_of_term o3 with
   | Some z ->
       assert_equal ~msg:"O3 fold is floor -4" (Z.of_int (-4)) z
   | None ->
       assert_equal ~msg:"O3 eval still floors" (Z.of_int (-4)) (eval_int o3));
  assert_bool "must not fold to truncating -3"
    (integer_of_term o2 <> Some (Z.of_int (-3))
    && integer_of_term o3 <> Some (Z.of_int (-3)))

let test_positive_divide_unchanged _ =
  let term = divide_redex 6 2 in
  let o2 = O.optimize_at_level Cabol_common.Optimization_level.O2 term in
  match integer_of_term o2 with
  | Some z -> assert_equal (Z.of_int 3) z
  | None -> assert_equal (Z.of_int 3) (eval_int o2)

let test_mixed_sign_7_div_neg2 _ =
  let term = divide_redex 7 (-2) in
  let o0 = O.optimize_at_level Cabol_common.Optimization_level.O0 term in
  let o2 = O.optimize_at_level Cabol_common.Optimization_level.O2 term in
  assert_equal ~msg:"O0 eval 7 / -2 floors to -4" (Z.of_int (-4)) (eval_int o0);
  match integer_of_term o2 with
  | Some z -> assert_equal ~msg:"O2 fold 7 / -2" (Z.of_int (-4)) z
  | None -> assert_equal (Z.of_int (-4)) (eval_int o2)

let () =
  run_test_tt_main
    ("c3-divide-floor-fold"
    >::: [
           "(-7)/2 folds and evals to -4" >:: test_fold_negative_divides_floor;
           "6/2 still 3" >:: test_positive_divide_unchanged;
           "7/(-2) floors to -4" >:: test_mixed_sign_7_div_neg2;
         ])

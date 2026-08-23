(** Helper functions for list operations in UPLC.

    These generate self-contained UPLC terms for list operations (contains,
    nth, length) using Z combinator recursion. Polymorphic builtins are
    properly Force-wrapped per their type variable count. *)

open Uplc_ast

(** Force a builtin the appropriate number of times for its polymorphism. *)
let force n builtin =
  let rec go k t = if k <= 0 then t else go (k - 1) (Force t) in
  go n (Builtin builtin)

(** Z combinator: λf.(λx.f(λv.x x v))(λx.f(λv.x x v))
    Strict fixed-point combinator suitable for UPLC (no Delay/Force). *)
let z_combinator () =
  let f = fresh_name "f" in
  let x1 = fresh_name "x" in
  let v1 = fresh_name "v" in
  let x2 = fresh_name "x" in
  let v2 = fresh_name "v" in
  Lambda (f,
    Apply (
      Lambda
        (x1, Apply (Var f, Lambda (v1, Apply (Apply (Var x1, Var x1), Var v1)))),
      Lambda
        (x2, Apply (Var f, Lambda (v2, Apply (Apply (Var x2, Var x2), Var v2))))))

(** Generate UPLC code for list contains operation.
    Checks if an element is in a list using recursive traversal with
    EqualsData comparison. *)
let generate_list_contains elem_term list_term =
  let rec_var = fresh_name "contains_rec" in
  let elem_var = fresh_name "elem" in
  let list_var = fresh_name "lst" in

  (* \elem lst ->
     if (null lst) false
       (if (equals elem (head lst)) true
          (self elem (tail lst))) *)
  let rec_body =
    Force (Apply (Apply (Apply (
      force 1 IfThenElse,
      Apply (force 1 NullList, Var list_var)),
      Delay (Constant (Bool false))),
      Delay (Force (Apply (Apply (Apply (
        force 1 IfThenElse,
        Apply (Apply (Builtin EqualsData, Var elem_var),
          Apply (force 1 HeadList, Var list_var))),
        Delay (Constant (Bool true))),
        Delay (Apply (Apply (Var rec_var,
          Var elem_var),
          Apply (force 1 TailList, Var list_var))))))))
  in

  let rec_func = Apply (z_combinator (),
    Lambda (rec_var,
      Lambda (elem_var,
        Lambda (list_var, rec_body))))
  in
  Apply (Apply (rec_func, elem_term), list_term)

(** Generate UPLC code for list nth operation.
    Gets the nth element of a list (0-indexed). *)
let generate_list_nth index_term list_term =
  let rec_var = fresh_name "nth_rec" in
  let idx_var = fresh_name "idx" in
  let list_var = fresh_name "lst" in

  (* \idx lst ->
     if (null lst) error
       (if (equals idx 0) (head lst)
          (self (subtract idx 1) (tail lst))) *)
  let rec_body =
    Force (Apply (Apply (Apply (
      force 1 IfThenElse,
      Apply (force 1 NullList, Var list_var)),
      Delay Error),
      Delay (Force (Apply (Apply (Apply (
        force 1 IfThenElse,
        Apply (Apply (Builtin EqualsInteger, Var idx_var),
          Constant (Integer Z.zero))),
        Delay (Apply (force 1 HeadList, Var list_var))),
        Delay (Apply (Apply (Var rec_var,
          Apply (Apply (Builtin SubtractInteger, Var idx_var),
            Constant (Integer Z.one))),
          Apply (force 1 TailList, Var list_var))))))))
  in

  let rec_func = Apply (z_combinator (),
    Lambda (rec_var,
      Lambda (idx_var,
        Lambda (list_var, rec_body))))
  in
  Apply (Apply (rec_func, index_term), list_term)

(** Generate UPLC code for list length operation.
    Counts elements using tail-recursive accumulator. *)
let generate_list_length list_term =
  let rec_var = fresh_name "length_rec" in
  let list_var = fresh_name "lst" in
  let acc_var = fresh_name "acc" in

  (* \lst acc ->
     if (null lst) acc
       (self (tail lst) (add acc 1)) *)
  let rec_body =
    Force (Apply (Apply (Apply (
      force 1 IfThenElse,
      Apply (force 1 NullList, Var list_var)),
      Delay (Var acc_var)),
      Delay (Apply (Apply (Var rec_var,
        Apply (force 1 TailList, Var list_var)),
        Apply (Apply (Builtin AddInteger, Var acc_var),
          Constant (Integer Z.one))))))
  in

  let rec_func = Apply (z_combinator (),
    Lambda (rec_var,
      Lambda (list_var,
        Lambda (acc_var, rec_body))))
  in
  Apply (Apply (rec_func, list_term), Constant (Integer Z.zero))

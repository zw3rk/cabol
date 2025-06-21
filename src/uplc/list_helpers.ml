(** Helper functions for list operations in UPLC *)

open Uplc_ast

(** Generate UPLC code for list contains operation
    Checks if an element is in a list using recursive traversal *)
let generate_list_contains elem_term list_term =
  (* We'll use the Y combinator for recursion *)
  let rec_var = Name ("contains_rec", 0) in
  let elem_var = Name ("elem", 0) in
  let list_var = Name ("lst", 0) in
  
  (* The recursive function: \elem lst -> 
     if (null lst) 
       false 
       (if (equals elem (head lst)) 
         true 
         (rec elem (tail lst))) *)
  let rec_body =
    Apply (
      Apply (
        Apply (
          Force (Builtin IfThenElse),
          Apply (Force (Builtin NullList), Var list_var)
        ),
        Constant (Bool false)  (* null list -> false *)
      ),
      Apply (
        Apply (
          Apply (
            Force (Builtin IfThenElse),
            Apply (
              Apply (Force (Builtin EqualsData), Var elem_var),
              Apply (Force (Builtin HeadList), Var list_var)
            )
          ),
          Constant (Bool true)  (* found element -> true *)
        ),
        (* Recursive call on tail *)
        Apply (
          Apply (Var rec_var, Var elem_var),
          Apply (Force (Builtin TailList), Var list_var)
        )
      )
    )
  in
  
  (* Y combinator for recursion *)
  let y_combinator =
    Lambda (Name ("f", 0),
      Apply (
        Lambda (Name ("x", 0), Apply (Var (Name ("f", 0)), Apply (Var (Name ("x", 0)), Var (Name ("x", 0))))),
        Lambda (Name ("x", 0), Apply (Var (Name ("f", 0)), Apply (Var (Name ("x", 0)), Var (Name ("x", 0)))))
      )
    )
  in
  
  (* Apply Y combinator to create recursive function *)
  let rec_func =
    Apply (
      y_combinator,
      Lambda (rec_var,
        Lambda (elem_var,
          Lambda (list_var, rec_body)
        )
      )
    )
  in
  
  (* Apply the recursive function to our arguments *)
  Apply (Apply (rec_func, elem_term), list_term)

(** Generate UPLC code for list nth operation
    Gets the nth element of a list (0-indexed) *)
let generate_list_nth index_term list_term =
  (* Similar to contains, we need recursion *)
  let rec_var = Name ("nth_rec", 0) in
  let idx_var = Name ("idx", 0) in
  let list_var = Name ("lst", 0) in
  
  (* The recursive function: \idx lst ->
     if (null lst)
       error
       (if (equals idx 0)
         (head lst)
         (rec (subtract idx 1) (tail lst))) *)
  let rec_body =
    Apply (
      Apply (
        Apply (
          Force (Builtin IfThenElse),
          Apply (Force (Builtin NullList), Var list_var)
        ),
        Error  (* index out of bounds *)
      ),
      Apply (
        Apply (
          Apply (
            Force (Builtin IfThenElse),
            Apply (
              Apply (Force (Builtin EqualsInteger), Var idx_var),
              Constant (Integer Z.zero)
            )
          ),
          Apply (Force (Builtin HeadList), Var list_var)  (* found element *)
        ),
        (* Recursive call with decremented index *)
        Apply (
          Apply (
            Var rec_var,
            Apply (
              Apply (Force (Builtin SubtractInteger), Var idx_var),
              Constant (Integer Z.one)
            )
          ),
          Apply (Force (Builtin TailList), Var list_var)
        )
      )
    )
  in
  
  (* Y combinator for recursion *)
  let y_combinator =
    Lambda (Name ("f", 0),
      Apply (
        Lambda (Name ("x", 0), Apply (Var (Name ("f", 0)), Apply (Var (Name ("x", 0)), Var (Name ("x", 0))))),
        Lambda (Name ("x", 0), Apply (Var (Name ("f", 0)), Apply (Var (Name ("x", 0)), Var (Name ("x", 0)))))
      )
    )
  in
  
  (* Apply Y combinator to create recursive function *)
  let rec_func =
    Apply (
      y_combinator,
      Lambda (rec_var,
        Lambda (idx_var,
          Lambda (list_var, rec_body)
        )
      )
    )
  in
  
  (* Apply the recursive function to our arguments *)
  Apply (Apply (rec_func, index_term), list_term)

(** Generate UPLC code for list length operation *)
let generate_list_length list_term =
  (* Recursive length calculation *)
  let rec_var = Name ("length_rec", 0) in
  let list_var = Name ("lst", 0) in
  let acc_var = Name ("acc", 0) in
  
  (* The recursive function: \lst acc ->
     if (null lst)
       acc
       (rec (tail lst) (add acc 1)) *)
  let rec_body =
    Apply (
      Apply (
        Apply (
          Force (Builtin IfThenElse),
          Apply (Force (Builtin NullList), Var list_var)
        ),
        Var acc_var  (* base case: return accumulator *)
      ),
      (* Recursive call with incremented accumulator *)
      Apply (
        Apply (
          Var rec_var,
          Apply (Force (Builtin TailList), Var list_var)
        ),
        Apply (
          Apply (Force (Builtin AddInteger), Var acc_var),
          Constant (Integer Z.one)
        )
      )
    )
  in
  
  (* Y combinator for recursion *)
  let y_combinator =
    Lambda (Name ("f", 0),
      Apply (
        Lambda (Name ("x", 0), Apply (Var (Name ("f", 0)), Apply (Var (Name ("x", 0)), Var (Name ("x", 0))))),
        Lambda (Name ("x", 0), Apply (Var (Name ("f", 0)), Apply (Var (Name ("x", 0)), Var (Name ("x", 0)))))
      )
    )
  in
  
  (* Apply Y combinator to create recursive function *)
  let rec_func =
    Apply (
      y_combinator,
      Lambda (rec_var,
        Lambda (list_var,
          Lambda (acc_var, rec_body)
        )
      )
    )
  in
  
  (* Apply the recursive function starting with 0 accumulator *)
  Apply (Apply (rec_func, list_term), Constant (Integer Z.zero))
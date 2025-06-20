(** Test program to demonstrate UPLC generation *)

open Cabol_uplc.Uplc_ast
open Cabol_uplc.Uplc_pp

let () =
  (* Example 1: Simple addition (2 + 3) *)
  let add_example = 
    Apply (
      Apply (
        Builtin AddInteger,
        Constant (Integer (Z.of_int 2))
      ),
      Constant (Integer (Z.of_int 3))
    ) in
  
  Printf.printf "Example 1: 2 + 3\n";
  Printf.printf "%s\n\n" (string_of_term add_example);
  
  (* Example 2: Lambda function that doubles a number *)
  let double_fn =
    Lambda (
      Name ("x", 0),
      Apply (
        Apply (
          Builtin MultiplyInteger,
          Var (Name ("x", 0))
        ),
        Constant (Integer (Z.of_int 2))
      )
    ) in
  
  Printf.printf "Example 2: Function that doubles a number\n";
  Printf.printf "%s\n\n" (string_of_term double_fn);
  
  (* Example 3: Apply the double function to 5 *)
  let double_5 = Apply (double_fn, Constant (Integer (Z.of_int 5))) in
  
  Printf.printf "Example 3: Double 5\n";
  Printf.printf "%s\n\n" (string_of_term double_5);
  
  (* Example 4: If-then-else with Church-encoded booleans *)
  let _true_val = Lambda (Name ("t", 0), Lambda (Name ("f", 1), Var (Name ("t", 0)))) in
  let _false_val = Lambda (Name ("t", 0), Lambda (Name ("f", 1), Var (Name ("f", 1)))) in
  
  let if_example =
    Force (
      Apply (
        Apply (
          Apply (
            Builtin IfThenElse,
            Apply (
              Apply (
                Builtin LessThanInteger,
                Constant (Integer (Z.of_int 3))
              ),
              Constant (Integer (Z.of_int 5))
            )
          ),
          Delay (Constant (String "3 < 5 is true"))
        ),
        Delay (Constant (String "3 < 5 is false"))
      )
    ) in
  
  Printf.printf "Example 4: If 3 < 5 then 'true' else 'false'\n";
  Printf.printf "%s\n\n" (string_of_term if_example);
  
  (* Example 5: Complete UPLC program *)
  let program = {
    version = (1, 0, 0);
    term = Apply (
      Lambda (
        Name ("validator", 0),
        Apply (
          Var (Name ("validator", 0)),
          Constant (Integer (Z.of_int 42))
        )
      ),
      Lambda (
        Name ("datum", 0),
        Apply (
          Apply (
            Builtin EqualsInteger,
            Var (Name ("datum", 0))
          ),
          Constant (Integer (Z.of_int 42))
        )
      )
    )
  } in
  
  Printf.printf "Example 5: Complete UPLC Program\n";
  Printf.printf "%s\n" (string_of_program program)
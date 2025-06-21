(** Example of what a compiled CABOL validator might look like in UPLC *)

open Cabol_uplc.Uplc_ast
open Cabol_uplc.Uplc_pp

let () =
  (* This shows what a simple CABOL validator might compile to *)

  (* The validator takes 3 parameters: datum, redeemer, scriptContext *)
  let validator_body =
    Lambda
      ( Name ("datum", 0),
        Lambda
          ( Name ("redeemer", 1),
            Lambda
              ( Name ("scriptContext", 2),
                (* Check if amount > 1000 *)
                let get_amount =
                  (* In real code, this would extract from datum *)
                  Var (Name ("datum", 0))
                in
                let amount_check =
                  Apply
                    ( Apply
                        ( Builtin LessThanInteger,
                          Constant (Integer (Z.of_int 1000)) ),
                      get_amount )
                in
                (* If amount <= 1000, return true (Unit), else error *)
                Force
                  (Apply
                     ( Apply
                         ( Apply (Builtin IfThenElse, amount_check),
                           Delay (Constant Unit) (* Success case *) ),
                       Delay Error (* Failure case: amount too large *) )) ) )
      )
  in

  let program = { version = (1, 0, 0); term = validator_body } in

  Printf.printf "Example CABOL Validator compiled to UPLC:\n";
  Printf.printf "=========================================\n\n";
  Printf.printf "%s\n\n" (string_of_program program);

  (* Show what it looks like when applied to sample data *)
  let applied_validator =
    Apply
      ( Apply
          ( Apply
              ( validator_body,
                Constant (Integer (Z.of_int 500)) (* datum: amount = 500 *) ),
            Constant Unit (* redeemer *) ),
        Constant Unit (* scriptContext *) )
  in

  Printf.printf "Validator applied to (datum=500, redeemer=(), context=()):\n";
  Printf.printf "%s\n" (string_of_term applied_validator)

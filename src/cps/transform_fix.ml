(** Fixed transform_program that doesn't use continuations for initial setup *)

open Cabol_common.Ast
open Cps_ast

let transform_program_fixed prog =
  (* For now, create a simplified version that doesn't use continuations
     for the initial datum/redeemer/context extraction *)
  
  (* Simple body that just errors *)
  let body = TError "Transaction rejected" in
  
  (* Wrap in let bindings without continuations *)
  let wrapped_body =
    TLet ("datum", TValue (VBuiltin "getDatum"),
      TLet ("redeemer", TValue (VBuiltin "getRedeemer"),
        TLet ("scriptContext", TValue (VBuiltin "getScriptContext"),
          body)))
  in
  
  {
    name = prog.identification.node.contract_id;
    params = ["datum"; "redeemer"; "scriptContext"];
    body = wrapped_body;
  }
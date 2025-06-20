(** Helper functions for UPLC code generation *)

open Cabol_cps.Cps_ast

(** Strip the initial datum/redeemer/scriptContext bindings from CPS term *)
let rec strip_initial_bindings = function
  | TLet ("datum", TPrimApp (PGetDatum, [], _), rest) ->
      strip_initial_bindings rest
  | TLet ("redeemer", TPrimApp (PGetRedeemer, [], _), rest) ->
      strip_initial_bindings rest
  | TLet ("scriptContext", TPrimApp (PGetScriptContext, [], _), rest) ->
      strip_initial_bindings rest
  | term -> term

(** Extract the actual body from a CPS program *)
let extract_body cps_prog =
  strip_initial_bindings cps_prog.body
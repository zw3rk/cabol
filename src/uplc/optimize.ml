(** UPLC optimization passes *)

open Uplc_ast

(** Check if a lambda is an identity function *)
let is_identity_lambda = function
  | Lambda (Name (param, _), Var (Name (var, _))) when param = var -> true
  | _ -> false

(** Optimize away identity applications *)
let rec optimize_identity_applications = function
  | Apply (Lambda (Name (param, _), Var (Name (var, _))), arg) when param = var ->
      (* Identity application: (λx.x) arg → arg *)
      optimize_identity_applications arg
  | Apply (f, arg) ->
      Apply (optimize_identity_applications f, optimize_identity_applications arg)
  | Lambda (name, body) ->
      Lambda (name, optimize_identity_applications body)
  | term -> term

(** Apply all optimizations *)
let optimize ?(eliminate_identity=true) term =
  let term' = 
    if eliminate_identity then
      optimize_identity_applications term
    else
      term
  in
  term'
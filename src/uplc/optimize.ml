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

(** Beta reduction for UPLC *)
let rec beta_reduce = function
  | Apply (Lambda (name, body), arg) ->
      (* Substitute arg for name in body *)
      let rec subst n replacement = function
        | Var (Name (v, _)) when v = n -> replacement
        | Var _ as v -> v
        | Lambda (Name (v, idx), b) when v = n -> Lambda (Name (v, idx), b)  (* Shadowing *)
        | Lambda (n', b) -> Lambda (n', subst n replacement b)
        | Apply (f, a) -> Apply (subst n replacement f, subst n replacement a)
        | t -> t
      in
      let var_name = match name with 
        | Name (n, _) -> n 
        | DeBruijn _ -> failwith "Beta reduction not supported for De Bruijn indices"
      in
      beta_reduce (subst var_name arg body)
  | Apply (f, arg) ->
      Apply (beta_reduce f, beta_reduce arg)
  | Lambda (name, body) ->
      Lambda (name, beta_reduce body)
  | term -> term

(** Constant folding for arithmetic operations *)
let rec constant_fold = function
  | Apply (Apply (Builtin AddInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Integer (Z.add n1 n2))
  | Apply (Apply (Builtin SubtractInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Integer (Z.sub n1 n2))
  | Apply (Apply (Builtin MultiplyInteger, Constant (Integer n1)), Constant (Integer n2)) ->
      Constant (Integer (Z.mul n1 n2))
  | Apply (f, arg) ->
      Apply (constant_fold f, constant_fold arg)
  | Lambda (name, body) ->
      Lambda (name, constant_fold body)
  | term -> term

(** Apply optimizations based on level *)
let optimize_at_level level term =
  match level with
  | Cabol_common.Optimization_level.O0 -> 
      term  (* No optimizations *)
  | Cabol_common.Optimization_level.O1 -> 
      (* Basic: identity elimination only *)
      optimize_identity_applications term
  | Cabol_common.Optimization_level.O2 ->
      (* Aggressive: identity elimination, beta reduction, constant folding *)
      term
      |> optimize_identity_applications
      |> beta_reduce
      |> constant_fold

(** Legacy interface for compatibility *)
let optimize ?(eliminate_identity=true) term =
  if eliminate_identity then
    optimize_identity_applications term
  else
    term
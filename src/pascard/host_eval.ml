(** PasCore-style host interpreter for scalar PasCard IR (PASC-2).

    Evaluates [Let]/[If]/[Require]/[Seq]/[Accept]/[Reject],
    comparisons, [Add], and pure [Call] inlining — without UPLC. *)

open Ast

type outcome =
  | Accept
  | Reject of string

type env = (string * expr) list

let lookup (env : env) (x : string) : expr option =
  List.find_map
    (fun (y, e) -> if String.equal x y then Some e else None)
    env

let rec subst_expr (subst : (string * expr) list) (e : expr) : expr =
  match e with
  | Unit | Bool _ | Int _ -> e
  | Var x -> (
      match List.assoc_opt x subst with Some e' -> e' | None -> Var x)
  | Eq (a, b) -> Eq (subst_expr subst a, subst_expr subst b)
  | Lt (a, b) -> Lt (subst_expr subst a, subst_expr subst b)
  | Le (a, b) -> Le (subst_expr subst a, subst_expr subst b)
  | Add (a, b) -> Add (subst_expr subst a, subst_expr subst b)
  | Call (f, args) -> Call (f, List.map (subst_expr subst) args)

let rec fold_expr ~(funs : fun_decl list) (env : env) (e : expr) :
    (expr, string) result =
  match e with
  | Unit | Bool _ | Int _ -> Ok e
  | Var x -> (
      match lookup env x with
      | Some e' -> fold_expr ~funs env e'
      | None ->
          Error (Printf.sprintf "PasCard host_eval: unbound variable %S" x))
  | Eq (a, b) -> (
      match (fold_expr ~funs env a, fold_expr ~funs env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Int x), Ok (Int y) -> Ok (Bool (x = y))
      | Ok (Bool x), Ok (Bool y) -> Ok (Bool (x = y))
      | Ok _, Ok _ ->
          Error "PasCard host_eval: Eq requires Int/Bool after fold")
  | Lt (a, b) -> (
      match (fold_expr ~funs env a, fold_expr ~funs env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Int x), Ok (Int y) -> Ok (Bool (x < y))
      | Ok _, Ok _ ->
          Error "PasCard host_eval: Lt requires Int after fold")
  | Le (a, b) -> (
      match (fold_expr ~funs env a, fold_expr ~funs env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Int x), Ok (Int y) -> Ok (Bool (x <= y))
      | Ok _, Ok _ ->
          Error "PasCard host_eval: Le requires Int after fold")
  | Add (a, b) -> (
      match (fold_expr ~funs env a, fold_expr ~funs env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Int x), Ok (Int y) -> Ok (Int (x + y))
      | Ok _, Ok _ ->
          Error "PasCard host_eval: Add requires Int after fold")
  | Call (name, args) -> (
      match
        List.find_opt
          (fun (f : fun_decl) -> String.equal f.fun_name name)
          funs
      with
      | None ->
          Error
            (Printf.sprintf "PasCard host_eval: unknown function %S" name)
      | Some f ->
          if List.length args <> List.length f.fun_params then
            Error
              (Printf.sprintf
                 "PasCard host_eval: function %S arity mismatch" name)
          else
            let subst = List.combine f.fun_params args in
            fold_expr ~funs env (subst_expr subst f.fun_body))

let truthy (e : expr) : bool option =
  match e with
  | Bool b -> Some b
  | Int n -> Some (n <> 0)
  | _ -> None

let rec eval_stmt ~(funs : fun_decl list) (env : env) (s : stmt) :
    (outcome, string) result =
  match s with
  | Accept -> Ok Accept
  | Reject msg -> Ok (Reject msg)
  | Let (x, e, body) -> (
      match fold_expr ~funs env e with
      | Error m -> Error m
      | Ok e' -> eval_stmt ~funs ((x, e') :: env) body)
  | If (c, t, e) -> (
      match fold_expr ~funs env c with
      | Error m -> Error m
      | Ok folded -> (
          match truthy folded with
          | None ->
              Error "PasCard host_eval: If condition did not fold to Bool/Int"
          | Some true -> eval_stmt ~funs env t
          | Some false -> eval_stmt ~funs env e))
  | Require (e, msg) -> (
      match fold_expr ~funs env e with
      | Error m -> Error m
      | Ok folded -> (
          match truthy folded with
          | None ->
              Error
                "PasCard host_eval: Require condition did not fold to Bool/Int"
          | Some true -> Ok Accept
          | Some false -> Ok (Reject msg)))
  | RequireLovelaceLeq { need; have; message } ->
      if need <= have then Ok Accept else Ok (Reject message)
  | RequireValueLeq { need_lovelace; have_lovelace; message; _ } ->
      if need_lovelace <= have_lovelace then Ok Accept
      else Ok (Reject message)
  | Seq (a, b) -> (
      match eval_stmt ~funs env a with
      | Error m -> Error m
      | Ok (Reject msg) -> Ok (Reject msg)
      | Ok Accept -> eval_stmt ~funs env b)

let eval_program (p : program) : (outcome, string) result =
  eval_stmt ~funs:p.functions [] p.body

let is_accept = function Ok Accept -> true | _ -> false
let is_reject = function Ok (Reject _) -> true | _ -> false

(** PasCore-style host interpreter for scalar PasCard IR (PASC-2).

    Evaluates [Let]/[If]/[Require]/[Seq]/[Accept]/[Reject] and
    residual comparisons after host-fold, without compiling to UPLC.
    Used for scalar unit tests and teaching; on-chain path remains
    [Lower] + [compile_from_cps]. No field select. *)

open Ast

type outcome =
  | Accept
  | Reject of string

type env = (string * expr) list

let lookup (env : env) (x : string) : expr option =
  List.find_map
    (fun (y, e) -> if String.equal x y then Some e else None)
    env

(** Fold expressions under [env] (same residual policy as [Lower.fold_expr]
    for constants; [Var] resolves from env). *)
let rec fold_expr (env : env) (e : expr) : (expr, string) result =
  match e with
  | Unit | Bool _ | Int _ -> Ok e
  | Var x -> (
      match lookup env x with
      | Some e' -> fold_expr env e'
      | None ->
          Error (Printf.sprintf "PasCard host_eval: unbound variable %S" x))
  | Eq (a, b) -> (
      match (fold_expr env a, fold_expr env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Int x), Ok (Int y) -> Ok (Bool (x = y))
      | Ok (Bool x), Ok (Bool y) -> Ok (Bool (x = y))
      | Ok _, Ok _ ->
          Error "PasCard host_eval: Eq requires Int/Bool after fold")
  | Lt (a, b) -> (
      match (fold_expr env a, fold_expr env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Int x), Ok (Int y) -> Ok (Bool (x < y))
      | Ok _, Ok _ ->
          Error "PasCard host_eval: Lt requires Int after fold")
  | Le (a, b) -> (
      match (fold_expr env a, fold_expr env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Int x), Ok (Int y) -> Ok (Bool (x <= y))
      | Ok _, Ok _ ->
          Error "PasCard host_eval: Le requires Int after fold")

let truthy (e : expr) : bool option =
  match e with
  | Bool b -> Some b
  | Int n -> Some (n <> 0)
  | _ -> None

let rec eval_stmt (env : env) (s : stmt) : (outcome, string) result =
  match s with
  | Accept -> Ok Accept
  | Reject msg -> Ok (Reject msg)
  | Let (x, e, body) -> (
      match fold_expr env e with
      | Error m -> Error m
      | Ok e' -> eval_stmt ((x, e') :: env) body)
  | If (c, t, e) -> (
      match fold_expr env c with
      | Error m -> Error m
      | Ok folded -> (
          match truthy folded with
          | None ->
              Error "PasCard host_eval: If condition did not fold to Bool/Int"
          | Some true -> eval_stmt env t
          | Some false -> eval_stmt env e))
  | Require (e, msg) -> (
      match fold_expr env e with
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
      match eval_stmt env a with
      | Error m -> Error m
      | Ok (Reject msg) -> Ok (Reject msg)
      | Ok Accept -> eval_stmt env b)

(** Evaluate program body under empty env (after optional outer Lets). *)
let eval_program (p : program) : (outcome, string) result =
  eval_stmt [] p.body

let is_accept = function Ok Accept -> true | _ -> false
let is_reject = function Ok (Reject _) -> true | _ -> false

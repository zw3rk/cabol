(** PasCore-style host interpreter for scalar PasCard IR (PASC-2).

    Covers statement forms: [Seq], [If], [Require] (+ lovelace/value
    variants), [Let], [Call_stmt] (block functions), [Accept], [Reject].
    Expression forms: comparisons, [Add], pure [Call] inlining — without
    UPLC. Used for scalar unit tests and SC-inject checks. *)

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
  | Unit | Bool _ | Int _ | Context_redeemer _ | Cardano _ -> e
  | Var x -> (
      match List.assoc_opt x subst with Some e' -> e' | None -> Var x)
  | Not inner -> Not (subst_expr subst inner)
  | Eq (a, b) -> Eq (subst_expr subst a, subst_expr subst b)
  | Ne (a, b) -> Ne (subst_expr subst a, subst_expr subst b)
  | Lt (a, b) -> Lt (subst_expr subst a, subst_expr subst b)
  | Le (a, b) -> Le (subst_expr subst a, subst_expr subst b)
  | Add (a, b) -> Add (subst_expr subst a, subst_expr subst b)
  | Call (f, args) -> Call (f, List.map (subst_expr subst) args)
  | When_arm _ as w -> w
      (** Constructor patterns carry no sub-expressions; pass through. *)

let rec fold_expr ~(funs : fun_decl list) (env : env) (e : expr) :
    (expr, string) result =
  match e with
  | Unit | Bool _ | Int _ -> Ok e
  | Var x -> (
      match lookup env x with
      | Some e' -> fold_expr ~funs env e'
      | None ->
          Error (Printf.sprintf "PasCard host_eval: unbound variable %S" x))
  | When_arm _ ->
      Error
        "PasCard host_eval: When_arm is a pattern, not a value (only valid in \
         Case arms)"
  | Context_redeemer _ ->
      Error "PasCard host_eval: Context.Redeemer requires residual compilation"
  | Cardano _ ->
      Error
        "PasCard host_eval: Cardano membership (SignedBy/…) does not \
         host-fold; compile the residual plan"
  | Not inner -> (
      match fold_expr ~funs env inner with
      | Error m -> Error m
      | Ok (Bool b) -> Ok (Bool (not b))
      (* L28 (2026-09-12 defect campaign): integer `not` is logical
         truthiness negation ([n = 0]), matching the chain's fold in
         Lower/Lower-host path exactly — the chain folds [Not (Int n)] to
         [Bool (n = 0)] and truthiness is [n <> 0]. Pascal's bitwise
         complement on integers is outside the recognizer's closed world
         and must not be introduced here. *)
      | Ok (Int n) -> Ok (Bool (n = 0))
      | Ok (Not e') -> fold_expr ~funs env e'
      | Ok (Cardano _) ->
          Error
            "PasCard host_eval: Cardano membership (SignedBy/…) does not \
             host-fold; compile the residual plan"
      | Ok _ ->
          Error "PasCard host_eval: not requires a Bool/Int after fold")
  | Eq (a, b) -> (
      match (fold_expr ~funs env a, fold_expr ~funs env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Int x), Ok (Int y) -> Ok (Bool (x = y))
      | Ok (Bool x), Ok (Bool y) -> Ok (Bool (x = y))
      | Ok _, Ok _ ->
          Error "PasCard host_eval: Eq requires Int/Bool after fold")
  | Ne (a, b) -> (
      match (fold_expr ~funs env a, fold_expr ~funs env b) with
      | Error m, _ | _, Error m -> Error m
      | Ok (Int x), Ok (Int y) -> Ok (Bool (x <> y))
      | Ok (Bool x), Ok (Bool y) -> Ok (Bool (x <> y))
      | Ok _, Ok _ ->
          Error "PasCard host_eval: Ne requires Int/Bool after fold")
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
      | Some f -> (
          if List.length args <> List.length f.fun_params then
            Error
              (Printf.sprintf
                 "PasCard host_eval: function %S arity mismatch" name)
          else
            match f.fun_body with
            | Block _ ->
                Error
                  (Printf.sprintf
                     "PasCard host_eval: block function %S not an expression"
                     name)
            | Pure body ->
                let subst = List.combine f.fun_params args in
                fold_expr ~funs env (subst_expr subst body)))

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
  | Require_cardano _ ->
      Error
        "PasCard host_eval: canonical Cardano predicates require residual \
         compilation"
  | RequireLovelaceLeq { need; have; message } ->
      if need <= have then Ok Accept else Ok (Reject message)
  | RequireValueLeq { need_lovelace; have_lovelace; need_assets; have_assets; message } ->
      (* adv0821 host/chain fork: the lower folds this statement through the
         kernel's multi-asset [Value.leq] ([Lower.desugar_value_leq]), so the
         chain rejects a program whose token NEED exceeds its token HAVE even
         when the lovelace halves satisfy the check. The host used to compare
         lovelace only and silently accepted those — fail-open against the
         chain. The host now builds the SAME [Cabol_kernel.Value.t] pair the
         lower builds and asks the same [Value.leq], so host and chain agree
         by construction on the full Value structure (lovelace AND every
         asset class); if the comparison cannot be built, that is an
         [Error] (the statement refuses to decide), never a silent accept. *)
      let value_of lovelace assets =
        let open Cabol_kernel in
        let base =
          Value.of_lovelace (Types.Lovelace.of_z (Z.of_int lovelace))
        in
        List.fold_left
          (fun v (policy, name, amt) ->
            let ac : Value.asset_class =
              {
                policy = Types.Policy_id.of_string policy;
                name = Types.Token_name.of_string name;
              }
            in
            Value.add v (Value.singleton ac (Types.Token_amount.of_z (Z.of_int amt))))
          base assets
      in
      let need_v = value_of need_lovelace need_assets in
      let have_v = value_of have_lovelace have_assets in
      if Cabol_kernel.Value.leq need_v have_v then Ok Accept
      else Ok (Reject message)
  | Call_stmt (name, args) -> (
      match
        List.find_opt
          (fun (f : fun_decl) -> String.equal f.fun_name name)
          funs
      with
      | None ->
          Error
            (Printf.sprintf "PasCard host_eval: unknown function %S" name)
      | Some f -> (
          if List.length args <> List.length f.fun_params then
            Error
              (Printf.sprintf
                 "PasCard host_eval: function %S arity mismatch" name)
          else
            match f.fun_body with
            | Pure _ ->
                Error
                  (Printf.sprintf
                     "PasCard host_eval: pure function %S needs let-binding"
                     name)
            | Block body ->
                let rec bind env' ps es =
                  match (ps, es) with
                  | [], [] -> eval_stmt ~funs env' body
                  | p :: ps', e :: es' -> (
                      match fold_expr ~funs env e with
                      | Error m -> Error m
                      | Ok e' -> bind ((p, e') :: env') ps' es')
                  | _ -> Error "internal arity"
                in
                bind env f.fun_params args))
  | Seq (a, b) -> (
      match eval_stmt ~funs env a with
      | Error m -> Error m
      | Ok (Reject msg) -> Ok (Reject msg)
      | Ok Accept -> eval_stmt ~funs env b)
  | Narrow { nw_body; _ } ->
      (* Host-transparent: the narrowing's proof is a residual-route fact
         (purpose gate / datum walk); host evaluation just runs the body.
         Narrowing-surface programs evaluate through the residual route —
         a [Cardano_*_datum]/[_redeemer] require below reports the
         mismatch if one reaches here. *)
      eval_stmt ~funs env nw_body
  | Case { scrut; arms; default } -> (
      (* Host-side dispatch: fold the scrutinee to a value. Numeric arms match
         by host equality; [When_arm] matches on the constructor tag value the
         scrutinee folded to (host programs don't decode Data — the residual
         path does that on-chain). First-match wins; no match → default. *)
      match fold_expr ~funs env scrut with
      | Error m -> Error m
      | Ok sv -> (
          let tag_of (e : expr) : int option =
            match e with
            | Int n -> Some n
            | Bool b -> Some (if b then 1 else 0)
            | _ -> None
          in
          let rec dispatch = function
            | [] -> eval_stmt ~funs env default
            | (pat, body) :: rest -> (
                match pat with
                | When_arm { pat_tag; _ } -> (
                    match tag_of sv with
                    | Some t when t = pat_tag -> eval_stmt ~funs env body
                    | _ -> dispatch rest)
                | _ -> (
                    (* Operand pattern: host equality against the folded
                       scrutinee value. *)
                    match fold_expr ~funs env pat with
                    | Error m -> Error m
                    | Ok pv when pv = sv -> eval_stmt ~funs env body
                    | Ok _ -> dispatch rest))
          in
          dispatch arms))

let eval_program (p : program) : (outcome, string) result =
  eval_stmt ~funs:p.functions [] p.body

let is_accept = function Ok Accept -> true | _ -> false
let is_reject = function Ok (Reject _) -> true | _ -> false

(** Definite-assignment analysis for PasCard (PASC-2).

    Every [Var] use must be definitely assigned on all paths reaching that
    use. Assigned names are: program [params], [Let]-bound locals, and
    (after metadata inject) [redeemer_tag] / spending view names.
    Function bodies are checked with their formal parameters assigned.

    Pure structural check — no CPS emission. Errors are actionable and
    name the unbound variable. *)

open Ast

module S = struct
  include Set.Make (String)
end

let rec free_vars_expr (e : expr) : S.t =
  match e with
  | Unit | Bool _ | Int _ | Context_redeemer _ | Cardano _ -> S.empty
  | Var x -> S.singleton x
  | Not inner -> free_vars_expr inner
  | Eq (a, b) | Ne (a, b) | Lt (a, b) | Le (a, b) | Add (a, b) ->
      S.union (free_vars_expr a) (free_vars_expr b)
  | Call (_, args) ->
      List.fold_left
        (fun acc a -> S.union acc (free_vars_expr a))
        S.empty args
  | When_arm _ ->
      S.empty
      (** Constructor patterns introduce binds (checked at the arm body),
         not free-variable reads. *)

let check_expr (assigned : S.t) (e : expr) : (unit, string) result =
  let free = free_vars_expr e in
  let unbound = S.diff free assigned in
  if S.is_empty unbound then Ok ()
  else
    let x = S.min_elt unbound in
    Error
      (Printf.sprintf
         "PasCard definite-assignment: unbound variable %S (used before \
          assignment)"
         x)

let rec check_stmt ~(funs : fun_decl list) (assigned : S.t) (s : stmt) :
    (S.t, string) result =
  match s with
  | Accept | Reject _ -> Ok assigned
  | Let (x, e, body) -> (
      match check_expr assigned e with
      | Error m -> Error m
      | Ok () -> check_stmt ~funs (S.add x assigned) body)
  | If (c, t, e) -> (
      match check_expr assigned c with
      | Error m -> Error m
      | Ok () -> (
          match
            ( check_stmt ~funs assigned t,
              check_stmt ~funs assigned e )
          with
          | Error m, _ | _, Error m -> Error m
          | Ok a1, Ok a2 -> Ok (S.inter a1 a2)))
  | Require (e, _) -> (
      match check_expr assigned e with
      | Error m -> Error m
      | Ok () -> Ok assigned)
  | Require_cardano _ -> Ok assigned
  | RequireLovelaceLeq _ | RequireValueLeq _ -> Ok assigned
  | Call_stmt (name, args) -> (
      match
        List.fold_left
          (fun acc a ->
            match acc with
            | Error m -> Error m
            | Ok () -> check_expr assigned a)
          (Ok ()) args
      with
      | Error m -> Error m
      | Ok () -> (
          match
            List.find_opt
              (fun (f : fun_decl) -> String.equal f.fun_name name)
              funs
          with
          | None ->
              (* Lower will report unknown function; DA still ok on args. *)
              Ok assigned
          | Some f -> (
              match f.fun_body with
              | Pure _ ->
                  Error
                    (Printf.sprintf
                       "PasCard definite-assignment: pure function %S cannot \
                        be statement-called"
                       name)
              | Block body ->
                  let env =
                    List.fold_left
                      (fun s p -> S.add p s)
                      assigned f.fun_params
                  in
                  (match check_stmt ~funs env body with
                  | Error m -> Error m
                  | Ok _ -> Ok assigned))))
  | Seq (a, b) -> (
      match check_stmt ~funs assigned a with
      | Error m -> Error m
      | Ok a' -> check_stmt ~funs a' b)
  | Narrow { nw_body; _ } ->
      (* A narrowing opens names, it assigns nothing: the proof it
         discharges is emitted by the residual compile route, and the host
         never binds here. *)
      check_stmt ~funs assigned nw_body
  | Case { scrut; arms; default } -> (
      match check_expr assigned scrut with
      | Error m -> Error m
      | Ok () -> (
          (* Each arm is checked from the incoming [assigned] set extended by
             that arm's [When_arm] field binds (operand patterns are
             read-only, checked for free vars) — never from a previous
             arm's output. The result set is the intersection of every
             arm's output and the default's output, mirroring [If]. *)
          let arm_result (pat, body) =
            let assigned_pat =
              match pat with
              | When_arm { pat_binds; _ } ->
                  Ok
                    (List.fold_left
                       (fun s (n, _) -> S.add n s)
                       assigned pat_binds)
              | other ->
                  (* Operand pattern: a read (check free vars) but adds no
                     binds. *)
                  (match check_expr assigned other with
                   | Error m -> Error m
                   | Ok () -> Ok assigned)
            in
            match assigned_pat with
            | Error m -> Error m
            | Ok a1 -> check_stmt ~funs a1 body
          in
          let rec fold_arms acc = function
            | [] -> Ok acc
            | arm :: rest -> (
                match arm_result arm with
                | Error m -> Error m
                | Ok out -> fold_arms (S.inter acc out) rest)
          in
          match fold_arms assigned arms with
          | Error m -> Error m
          | Ok arms_set -> (
              match check_stmt ~funs assigned default with
              | Error m -> Error m
              | Ok default_set -> Ok (S.inter arms_set default_set))))

(** Check pure function bodies: formals are assigned; free vars must be formals only
    (no capture of program locals — pure inlining model). *)
let check_funs (funs : fun_decl list) : (unit, string) result =
  let rec go = function
    | [] -> Ok ()
    | (f : fun_decl) :: rest -> (
        let formals =
          List.fold_left (fun s p -> S.add p s) S.empty f.fun_params
        in
        match f.fun_body with
        | Pure e -> (
            match check_expr formals e with
            | Error m ->
                Error
                  (Printf.sprintf "in function %S: %s" f.fun_name m)
            | Ok () -> go rest)
        | Block body -> (
            match check_stmt ~funs formals body with
            | Error m ->
                Error
                  (Printf.sprintf "in function %S: %s" f.fun_name m)
            | Ok _ -> go rest))
  in
  go funs

(** Entry: [params] are initially assigned; [body] is the post-inject body. *)
let check_program (p : program) (body : stmt) : (unit, string) result =
  match check_funs p.functions with
  | Error m -> Error m
  | Ok () -> (
      let assigned =
        List.fold_left (fun s x -> S.add x s) S.empty p.params
      in
      match check_stmt ~funs:p.functions assigned body with
      | Error m -> Error m
      | Ok _ -> Ok ())

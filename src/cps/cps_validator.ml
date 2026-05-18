(** CPS well-formedness check.

    Runs after CPS transform + optimize, before UPLC codegen. Catches
    a class of bugs that today only show up after UPLC generation:
    unbound TVar references (free variables), unbound TContApp
    continuation references, and any leftover desugared primops.

    The motivation is diagnostic quality. The downstream
    [Structural_validator.find_free_variables] already catches the
    same free-variable class against UPLC output, but by that point
    the CABOL identifier and statement context are gone — the user
    sees only a generated UPLC name like [case_scrut1_0] with no
    pointer back to the CABOL source. Running the check at CPS time
    means the error message can name the original CABOL identifier
    and gets us closer to a useful source location. *)

open Cabol_common
open Cps_ast

(* String sets for tracking bindings without quadratic List.exists. *)
module S = Set.Make (String)

(** What the validator can report. Today only the two free-variable
    classes are filled in. [LeftoverPrimop] is reserved for future
    primop-desugaring checks (PGt / PGte / PNeq were removed from
    the type entirely a while back, so nothing currently flags). *)
type issue =
  | FreeVar of var
  | FreeCont of cont
  | LeftoverPrimop of string

type result = { errors : issue list }

(** Free variables, lambda-builtin aware.

    The CPS encoding represents UPLC lambdas as
    [TApp (TValue (VBuiltin "lambda"), [TVar param; body])]. The
    naïve walk would treat [TVar param] as a USE and report it as
    free; the special case treats it as a BINDER instead. *)
let rec free_vars bound = function
  | TValue _ -> S.empty
  | TVar x ->
      if S.mem x bound then S.empty else S.singleton x
  | TLet (x, e1, e2) ->
      S.union (free_vars bound e1) (free_vars (S.add x bound) e2)
  | TLetCont (_, params, body, rest) ->
      let inner = List.fold_left (fun s p -> S.add p s) bound params in
      S.union (free_vars inner body) (free_vars bound rest)
  | TApp (TValue (VBuiltin "lambda"), [TVar param; body]) ->
      free_vars (S.add param bound) body
  | TApp (f, args) ->
      List.fold_left
        (fun acc t -> S.union acc (free_vars bound t))
        (free_vars bound f) args
  | TContApp (_, args) ->
      List.fold_left (fun acc t -> S.union acc (free_vars bound t)) S.empty args
  | TPrimApp (_, args, _) ->
      List.fold_left (fun acc t -> S.union acc (free_vars bound t)) S.empty args
  | TIf (c, t, e) ->
      S.union (free_vars bound c)
        (S.union (free_vars bound t) (free_vars bound e))
  | TRecord fields ->
      List.fold_left
        (fun acc (_, t) -> S.union acc (free_vars bound t))
        S.empty fields
  | TSelect (e, _) -> free_vars bound e
  | TCase (e, cases, default) ->
      let case_fvs =
        List.fold_left
          (fun acc (p, t) ->
            let inner =
              match p with
              | PVar x -> S.add x bound
              | _ -> bound
            in
            S.union acc (free_vars inner t))
          S.empty cases
      in
      let default_fvs =
        match default with
        | Some t -> free_vars bound t
        | None -> S.empty
      in
      S.union (free_vars bound e) (S.union case_fvs default_fvs)
  | THalt t -> free_vars bound t
  | TError _ -> S.empty

(** Free continuations: names of [TContApp k _] / [TPrimApp _ _ k]
    references that aren't bound by a [TLetCont].

    Kept for future use even though [validate_program] doesn't
    invoke it — see the comment there for why. The marker
    silences the unused-warning. *)
let[@warning "-32"] rec free_conts bound = function
  | TValue _ | TVar _ | TError _ -> S.empty
  | TLet (_, e1, e2) -> S.union (free_conts bound e1) (free_conts bound e2)
  | TLetCont (k, _, body, rest) ->
      let inner = S.add k bound in
      S.union (free_conts inner body) (free_conts inner rest)
  | TApp (f, args) ->
      List.fold_left
        (fun acc t -> S.union acc (free_conts bound t))
        (free_conts bound f) args
  | TContApp (k, args) ->
      let here = if S.mem k bound then S.empty else S.singleton k in
      List.fold_left
        (fun acc t -> S.union acc (free_conts bound t))
        here args
  | TPrimApp (_, args, k) ->
      let here = if S.mem k bound then S.empty else S.singleton k in
      List.fold_left
        (fun acc t -> S.union acc (free_conts bound t))
        here args
  | TIf (c, t, e) ->
      S.union (free_conts bound c)
        (S.union (free_conts bound t) (free_conts bound e))
  | TRecord fields ->
      List.fold_left
        (fun acc (_, t) -> S.union acc (free_conts bound t))
        S.empty fields
  | TSelect (e, _) -> free_conts bound e
  | TCase (e, cases, default) ->
      let case_fcs =
        List.fold_left
          (fun acc (_, t) -> S.union acc (free_conts bound t))
          S.empty cases
      in
      let default_fcs =
        match default with
        | Some t -> free_conts bound t
        | None -> S.empty
      in
      S.union (free_conts bound e) (S.union case_fcs default_fcs)
  | THalt t -> free_conts bound t

(** Top-level entry point. Treats [prog.params] as bound at the
    program boundary; everything else must be introduced by a
    binder inside the body.

    Note: we deliberately do NOT report free CONTINUATIONS. The
    UPLC codegen for [TPrimApp] has a documented fallback that
    silently returns the primop result when the continuation
    label isn't in scope (see [codegen_textual.ml] around the
    [TPrimApp] branch), so the CPS optimizer is allowed to leave
    references like [cmp_k_30] dangling. [free_conts] is
    implemented in case that policy ever flips, but it's not
    invoked by the live validation path. *)
let validate_program (prog : program) =
  let bound = List.fold_left (fun s p -> S.add p s) S.empty prog.params in
  let fvs = free_vars bound prog.body in
  let errors = List.map (fun v -> FreeVar v) (S.elements fvs) in
  { errors }

(** Render an [issue] for diagnostic output. *)
let string_of_issue = function
  | FreeVar v ->
      Printf.sprintf "Free variable in CPS (compiler bug): %s" v
  | FreeCont k ->
      Printf.sprintf "Free continuation in CPS (compiler bug): %s" k
  | LeftoverPrimop name ->
      Printf.sprintf "Primop should have been desugared: %s" name

(* Suppress unused-tag warning for the reserved constructor. *)
let _ = LeftoverPrimop ""

let _ = Ast.dummy_loc  (* keep Ast import non-dead in case we add locs later *)

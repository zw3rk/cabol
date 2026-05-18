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
    references that aren't bound by a [TLetCont]. Invoked by
    [validate_program]; any free cont is a compiler bug. *)
let rec free_conts bound = function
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

    Both free VARIABLES and free CONTINUATIONS are reported. The
    cont check was historically gated behind [CABOL_CPS_FREECONT_AUDIT]
    because the CondCompare / CondContains / PERFORM-VARYING / etc.
    transforms used to emit unbound [cmp_k_*] / [null_check_k_*] / etc.
    relying on a defensive codegen fallback. The transforms now wrap
    those primops in identity continuations, so the check can run
    unconditionally and any future free-cont report is a real bug. *)
let validate_program (prog : program) =
  let bound = List.fold_left (fun s p -> S.add p s) S.empty prog.params in
  let fvs = free_vars bound prog.body in
  let var_errors = List.map (fun v -> FreeVar v) (S.elements fvs) in
  let fcs = free_conts S.empty prog.body in
  let cont_errors = List.map (fun k -> FreeCont k) (S.elements fcs) in
  { errors = var_errors @ cont_errors }

(** ─── Free-continuation invariant (task #75 / followup) ─────────────

    Earlier the CPS IR contained intentional free continuations from
    several condition / loop generators, relying on a codegen fallback
    in [TPrimApp] that returned the primop result when the cont name
    wasn't in scope. Five generators emitted unbound conts:

      transform_expr.ml CondCompare     [cmp_k_*]
      transform_expr.ml CondContains    [null_check_k_*]
      transform_expr.ml CondContainsOp  [null_check_k_*]
      transform_expr.ml CondIn          [in_k_*]
      transform_expr.ml CondIdentifier  [cond_check_k_*]
      transform_perform.ml VARYING      [inc_k_*]

    All six now wrap their primops in identity-cont [TLetCont k [r]
    (TVar r) (TPrimApp _ _ k)] idiom, matching the long-standing
    convention used by [transform_arith_expr]. The codegen fallback
    is gone (tightened to [failwith]); any future free-cont report
    is a real compiler bug. *)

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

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

    Free CONTINUATIONS are NOT reported by default: the live CPS
    IR contains intentional free [cmp_k_*] references that rely on
    the [codegen_textual.ml] TPrimApp fallback. Setting
    [CABOL_CPS_FREECONT_AUDIT=1] turns the cont check back on —
    useful when investigating new optimizer/transform passes that
    might introduce additional unbound cont references. See the
    audit-findings comment below for the full story. *)
let validate_program (prog : program) =
  let bound = List.fold_left (fun s p -> S.add p s) S.empty prog.params in
  let fvs = free_vars bound prog.body in
  let var_errors = List.map (fun v -> FreeVar v) (S.elements fvs) in
  (* Optional audit knob: set CABOL_CPS_FREECONT_AUDIT=1 to also
     report free continuations. Off by default because the live CPS
     IR contains intentional free conts — see the audit findings in
     the comment below. *)
  let cont_errors =
    if try Sys.getenv "CABOL_CPS_FREECONT_AUDIT" = "1" with Not_found -> false
    then
      let fcs = free_conts S.empty prog.body in
      List.map (fun k -> FreeCont k) (S.elements fcs)
    else []
  in
  { errors = var_errors @ cont_errors }

(** ─── Free-continuation audit (task #75) ─────────────────────────────

    Running [free_conts] over every contract under [test/contracts/]
    and [examples/aiken/] (46 files) trips on 33 of them. ALL 33
    tripped cases come from a SINGLE generator:

      transform_expr.ml:523 — [transform_condition] / [CondCompare]
        let k = fresh_cont "cmp" in
        ... TPrimApp (op, [xv; yv], k)

    The sister generator a few lines up,

      transform_expr.ml:493 — [transform_arith_expr] / [AEBinary]
        TLetCont (k, [result_var], TVar result_var,
          TPrimApp (op, [...], k))

    binds an identity continuation around its primop, so the same
    operand shape after compare doesn't trip. So the asymmetry is:
    arithmetic emits the identity-continuation idiom, comparison
    relies on the codegen fallback at codegen_textual.ml:258-263
    which silently uses the primop result when the cont name isn't
    in scope.

    Both shapes produce the same observable UPLC after codegen
    (identity-cont Apply collapses via Force/Apply on a Lambda x.x).
    Today they're equivalent in output but the asymmetry obscures
    the invariant: it forces the codegen fallback to exist, and it
    makes the CPS IR itself not closed under the well-formedness
    rule "every continuation reference is bound."

    Future cleanup (not in scope here): change [CondCompare] to wrap
    its TPrimApp in TLetCont k [result_var] (TVar result_var) ...,
    matching arith. Then the codegen fallback becomes dead code and
    can be removed, and [free_conts] can be promoted from the audit
    knob to a permanent gate. *)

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

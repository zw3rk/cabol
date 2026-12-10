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

open Cps_ast

(* String sets for tracking bindings without quadratic List.exists. *)
module S = Set.Make (String)

(** What the validator can report. A free variable carries its own
    span when the lowered term preserved it (the enclosing span is one
    of the lowering-recorded operand spans of that name); otherwise
    the lowering-recorded operand span of its source-level read when
    the lowering recorded one
    ([Transform_utils.cbl84_recorded_read_span]: reads, then SEARCH
    VARYING references, then writes; lowering-order-first; exact name
    match; plumbing excluded); otherwise the nearest enclosing source
    location of its first occurrence when the lowered term still has
    one; generated names with no source span carry [None]. *)
type issue =
  | FreeVar of var * Cabol_common.Ast.loc option
  | FreeCont of cont

type result = { errors : issue list }

(** Free continuations: names of [TContApp k _] / [TPrimApp _ _ k]
    references that aren't bound by a [TLetCont]. Invoked by
    [validate_program]; any free cont is a compiler bug. *)
let rec free_conts bound = function
  | TLocated (_, term) -> free_conts bound term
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
  | TSelect (e, _) -> free_conts bound e
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc t -> S.union acc (free_conts bound t))
        S.empty fields
  | TCase (s, branches) ->
      List.fold_left
        (fun acc t -> S.union acc (free_conts bound t))
        (free_conts bound s) branches
  | THalt t -> free_conts bound t

(** Free variables with the nearest enclosing source location of
    their first occurrence (walk order). The location argument is
    the nearest [TLocated] span above the current node — a [TLocated]
    child overrides it for its own subtree only, so sibling terms
    never inherit each other's spans. First occurrence wins, so the
    report is deterministic. Empty-filename spans (generated terms
    wrapped in dummy locations) are dropped to [None].
    Lambda-builtin aware: the CPS encoding represents UPLC lambdas as
    [TApp (TValue (VBuiltin "lambda"), [TVar param; body])], and the
    parameter is treated as a BINDER, never a use. *)
module M = Map.Make (String)

let rec free_var_locs bound acc enclosing = function
  | TLocated (loc, term) -> free_var_locs bound acc (Some loc) term
  | TValue _ -> acc
  | TVar x -> (
      if S.mem x bound then acc
      else
        match M.find_opt x acc with
        | Some _ -> acc
        | None ->
            let here =
              (* Lane 69 r21 (review r20 B3): a free leaf whose
                 enclosing span is one of its own recorded operand
                 spans keeps the enclosing span (the lowering wrapped
                 this very read in it — the historical behavior).
                 Otherwise the free variable carries the
                 lowering-recorded read's own operand span
                 ([cbl84_recorded_read_span]: reads, then SEARCH
                 VARYING references, then writes; lowering-order
                 first) — no longer the nearest enclosing span (a
                 statement start, a caller's PERFORM, a paragraph
                 header, or a consumer the optimizer moved the leaf
                 into). With no record the enclosing span stays
                 (generated names keep the compiler-bug class
                 downstream). Empty-filename spans (dummies) are
                 dropped to [None]. *)
              match enclosing with
              | Some (l : Cabol_common.Ast.loc)
                when String.equal l.filename "" ->
                  None
              | _ -> (
                  match Transform_utils.cbl84_recorded_read_span x with
                  | Some _ as recorded -> (
                      match enclosing with
                      | Some (l : Cabol_common.Ast.loc)
                        when Transform_utils.cbl84_has_record_span x l ->
                          Some l
                      | _ -> recorded)
                  | None -> (
                      match enclosing with
                      | Some (l : Cabol_common.Ast.loc) -> Some l
                      | None -> None))
            in
            M.add x here acc)
  | TLet (x, e1, e2) ->
      let acc = free_var_locs bound acc enclosing e1 in
      free_var_locs (S.add x bound) acc enclosing e2
  | TLetCont (_, params, body, rest) ->
      let inner = List.fold_left (fun s p -> S.add p s) bound params in
      let acc = free_var_locs inner acc enclosing body in
      free_var_locs bound acc enclosing rest
  | TApp (TValue (VBuiltin "lambda"), [TVar param; body]) ->
      free_var_locs (S.add param bound) acc enclosing body
  | TApp (f, args) ->
      let acc = free_var_locs bound acc enclosing f in
      List.fold_left
        (fun acc t -> free_var_locs bound acc enclosing t)
        acc args
  | TContApp (_, args) ->
      List.fold_left
        (fun acc t -> free_var_locs bound acc enclosing t)
        acc args
  | TPrimApp (_, args, _) ->
      List.fold_left
        (fun acc t -> free_var_locs bound acc enclosing t)
        acc args
  | TIf (c, t, e) ->
      let acc = free_var_locs bound acc enclosing c in
      let acc = free_var_locs bound acc enclosing t in
      free_var_locs bound acc enclosing e
  | TSelect (e, _) -> free_var_locs bound acc enclosing e
  | TConstr (_, fields) ->
      List.fold_left
        (fun acc t -> free_var_locs bound acc enclosing t)
        acc fields
  | TCase (s, branches) ->
      let acc = free_var_locs bound acc enclosing s in
      List.fold_left
        (fun acc t -> free_var_locs bound acc enclosing t)
        acc branches
  | THalt t -> free_var_locs bound acc enclosing t
  | TError _ -> acc

(** Top-level entry point. Treats [prog.params] as bound at the
    program boundary; everything else must be introduced by a
    binder inside the body. Both free VARIABLES and free
    CONTINUATIONS are reported; each free variable carries the
    nearest source span of its first occurrence ([None] when the
    lowered term kept none). *)

let validate_program (prog : program) =
  let bound = List.fold_left (fun s p -> S.add p s) S.empty prog.params in
  let locs = free_var_locs bound M.empty None prog.body in
  let var_errors =
    List.map (fun (v, l) -> FreeVar (v, l)) (M.bindings locs)
  in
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

(** Render an [issue] for diagnostic output. A located free variable
    is a user program error under the lane-69 exact-spelling rule
    (controller decision 2026-11-17, rule 3): the read names no
    declaration, loop counter or binder that reaches it. An
    unlocated one keeps the historical compiler-bug text. Lane 69
    r21: the backend gates this user-facing text to CABOL
    source-level reads ([Compile.cps_wf_diagnostics]); other
    languages and internal free variables keep the compiler-bug
    class there. *)
let string_of_issue = function
  | FreeVar (v, None) ->
      Printf.sprintf "Free variable in CPS (compiler bug): %s" v
  | FreeVar (v, Some _) ->
      Printf.sprintf "%s is read where no declaration or loop counter reaches it"
        v
  | FreeCont k ->
      Printf.sprintf "Free continuation in CPS (compiler bug): %s" k

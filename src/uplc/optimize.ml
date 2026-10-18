(** UPLC optimization passes *)

open Uplc_ast

(** Debug-only pass bisection: [CABOL_DEBUG_UPLC_DISABLE] names O3 passes to
    skip, comma-separated, from: zshare, forcedelay, eta, float, cse,
    fbprelude. Unset (or empty) disables nothing; normal builds are
    unaffected. Used to attribute a miscompile to one pass. *)
let disabled_passes =
  lazy
    (match Sys.getenv_opt "CABOL_DEBUG_UPLC_DISABLE" with
    | None -> []
    | Some value ->
        List.filter_map
          (fun name ->
            let name = String.trim name in
            if name = "" then None else Some name)
          (String.split_on_char ',' value))

let pass_enabled name = not (List.mem name (Lazy.force disabled_passes))
let gate name pass term = if pass_enabled name then pass term else term

let rec view = function TLocated (_, term) -> view term | term -> term

(** A substituted variable keeps its use site when the replacement is a
    variable. Constants retain their own producer instead. Keep the existing
    unwrapped shape of compound replacements and their located inner leaves. *)
let relocate_variable_use loc replacement =
  match view replacement with
  | Var _ as term -> TLocated (loc, term)
  | Constant _ -> replacement
  | term -> term

let rec nearest_variable_origin = function
  | TLocated (loc, Var _) -> Some loc
  | TLocated (_, body) -> nearest_variable_origin body
  | _ -> None

(** Optimize away identity applications: (λx.x) arg → arg.

    The previous implementation fell through on Delay/Force, leaving
    identity wrappers inside if-then-else thunks unoptimized. Since
    CPS lowers comparisons (and other primops with identity-continuation
    wrappers) inside such thunks, the missed recursion meant the
    wrappers persisted into the final UPLC. Adding Delay/Force
    recursion lets the rewrite reach those positions. *)
let rec optimize_identity_applications = function
  | TLocated (loc, term) ->
      TLocated (loc, optimize_identity_applications term)
  | Apply (Lambda (param, body), arg) when
      (match view body with Var var -> param = var | _ -> false) ->
      (* Identity application: (λx.x) arg → arg *)
      let replacement = optimize_identity_applications arg in
      (match nearest_variable_origin body with
       | Some loc -> relocate_variable_use loc replacement
       | None -> replacement)
  | Apply (f, arg) ->
      Apply (optimize_identity_applications f, optimize_identity_applications arg)
  | Lambda (name, body) ->
      Lambda (name, optimize_identity_applications body)
  | Delay t -> Delay (optimize_identity_applications t)
  | Force t -> Force (optimize_identity_applications t)
  | term -> term

(** Check if a name is used (free) in a UPLC term. *)
let rec is_name_used name term =
  match term with
  | TLocated (_, term) -> is_name_used name term
  | Var n -> n = name
  | Lambda (n, body) ->
      (* If n shadows name, x can't be used in body *)
      if n = name then false
      else is_name_used name body
  | Apply (f, x) -> is_name_used name f || is_name_used name x
  | Delay t -> is_name_used name t
  | Force t -> is_name_used name t
  | _ -> false  (* Constant, Error, Builtin — no variable references *)

(** Substitution for UPLC terms: replace all free occurrences of variable
    name [n] with [replacement]. Handles shadowing in Lambda binders,
    and correctly recurses into Delay/Force nodes. *)
let rec uplc_subst n replacement = function
  | TLocated (loc, Var (Name (v, _))) when v = n ->
      relocate_variable_use loc replacement
  | TLocated (loc, term) -> TLocated (loc, uplc_subst n replacement term)
  | Var (Name (v, _)) when v = n -> replacement
  | Var _ as v -> v
  | Lambda (Name (v, idx), b) when v = n -> Lambda (Name (v, idx), b)  (* Shadowing *)
  | Lambda (n', b) -> Lambda (n', uplc_subst n replacement b)
  | Apply (f, a) -> Apply (uplc_subst n replacement f, uplc_subst n replacement a)
  | Delay t -> Delay (uplc_subst n replacement t)
  | Force t -> Force (uplc_subst n replacement t)
  | t -> t  (* Constant, Error, Builtin — no variables *)

(** Exact-unique substitution used by optimizer passes. The public
    string-based helper remains for compatibility, but compiler rewrites must
    never conflate two binders that share display text. *)
let rec uplc_subst_name target replacement = function
  | TLocated (loc, Var name) when name = target ->
      relocate_variable_use loc replacement
  | TLocated (loc, term) ->
      TLocated (loc, uplc_subst_name target replacement term)
  | Var name when name = target -> replacement
  | Var _ as var -> var
  | Lambda (name, body) when name = target -> Lambda (name, body)
  | Lambda (name, body) ->
      Lambda (name, uplc_subst_name target replacement body)
  | Apply (f, x) ->
      Apply
        ( uplc_subst_name target replacement f,
          uplc_subst_name target replacement x )
  | Delay term -> Delay (uplc_subst_name target replacement term)
  | Force term -> Force (uplc_subst_name target replacement term)
  | term -> term

(** Count name occurrences in a term (needed for safe beta reduction). *)
let rec count_name_uses name = function
  | TLocated (_, term) -> count_name_uses name term
  | Var n -> if n = name then 1 else 0
  | Lambda (n, body) -> if n = name then 0 else count_name_uses name body
  | Apply (f, x) -> count_name_uses name f + count_name_uses name x
  | Delay t -> count_name_uses name t
  | Force t -> count_name_uses name t
  | _ -> 0

module SSet = Set.Make (String)

module ExactNameSet = Set.Make (struct
  type t = name
  let compare = Stdlib.compare
end)

let rec free_name_set = function
  | TLocated (_, term) -> free_name_set term
  | Var name -> ExactNameSet.singleton name
  | Lambda (name, body) -> ExactNameSet.remove name (free_name_set body)
  | Apply (f, x) -> ExactNameSet.union (free_name_set f) (free_name_set x)
  | Delay term | Force term -> free_name_set term
  | Constant _ | Error | Builtin _ -> ExactNameSet.empty

(** Free (term) variable names of a UPLC term, by string. Substitution
    and capture analysis below key on the string name (DeBruijn binders
    never occur in the textual codegen path). *)
let rec free_var_names = function
  | TLocated (_, term) -> free_var_names term
  | Var (Name (s, _)) -> SSet.singleton s
  | Var (DeBruijn _) -> SSet.empty
  | Lambda (Name (s, _), body) -> SSet.remove s (free_var_names body)
  | Lambda (DeBruijn _, body) -> free_var_names body
  | Apply (f, x) -> SSet.union (free_var_names f) (free_var_names x)
  | Delay t -> free_var_names t
  | Force t -> free_var_names t
  | Constant _ | Error | Builtin _ -> SSet.empty

(** Would substituting [replacement] for [name] in [term] capture a free
    variable of [replacement]? Capture guard for the non-alpha-renaming
    [uplc_subst]. Scope-precise: only a *free* occurrence of [name]
    sitting inside the scope of a binder whose name is a free variable of
    [replacement] is a capture, so binder/free-var coincidences that
    don't actually enclose a [name] occurrence don't decline the
    substitution. *)
let uplc_would_capture name replacement term =
  let fv = free_var_names replacement in
  if SSet.is_empty fv then false
  else
    let rec walk under_fv = function
      | TLocated (_, term) -> walk under_fv term
      | Var (Name (s, _)) -> s = name && under_fv
      | Var (DeBruijn _) -> false
      | Lambda (Name (b, _), body) ->
          b <> name && walk (under_fv || SSet.mem b fv) body
      | Lambda (DeBruijn _, body) -> walk under_fv body
      | Apply (f, x) -> walk under_fv f || walk under_fv x
      | Delay t -> walk under_fv t
      | Force t -> walk under_fv t
      | Constant _ | Error | Builtin _ -> false
    in
    walk false term

(** Capture-safe iff substituting [replacement] for [name] in [body]
    cannot capture a free variable of [replacement] under a binder. *)
let subst_is_safe name replacement body =
  not (uplc_would_capture name replacement body)

let uplc_would_capture_name target replacement term =
  let free = free_name_set replacement in
  if ExactNameSet.is_empty free then false
  else
    let rec walk under_free_binder = function
      | TLocated (_, term) -> walk under_free_binder term
      | Var name -> name = target && under_free_binder
      | Lambda (name, body) ->
          name <> target
          && walk
               (under_free_binder || ExactNameSet.mem name free)
               body
      | Apply (f, x) -> walk under_free_binder f || walk under_free_binder x
      | Delay body | Force body -> walk under_free_binder body
      | Constant _ | Error | Builtin _ -> false
    in
    walk false term

let subst_name_is_safe target replacement body =
  not (uplc_would_capture_name target replacement body)

(* DEF-A-04: single source of truth lives in [Builtin_domain]; [Cse]
   re-exports the same table so the two analyses cannot drift. *)
let builtin_may_fail = Builtin_domain.may_fail

(** Conservatively total: no [Error] and no possibly-failing builtin
    anywhere in the term. A total term yields the same result whether
    evaluated eagerly or lazily, so it is safe for an optimization to
    move it across a Delay boundary. Over-approximates (an unapplied
    failing builtin is itself a harmless value) — safe, since a false
    "non-total" only declines a rewrite. *)
let rec is_total = function
  | TLocated (_, term) -> is_total term
  | Error -> false
  | Builtin b -> not (builtin_may_fail b)
  | Apply (f, x) -> is_total f && is_total x
  | Lambda (_, body) -> is_total body
  | Delay t -> is_total t
  | Force t -> is_total t
  | Var _ | Constant _ -> true

(** Does [name] occur in a position that is always evaluated when the
    enclosing term is evaluated? UPLC application is call-by-value, so
    both sides of [Apply] and the body of [Force] are strict; [Delay]
    and [Lambda] bodies are deferred and so are NOT strict. A strict
    occurrence guarantees the bound value is evaluated, which makes it
    sound to inline even a non-total value (its evaluation — and any
    failure — happens regardless). *)
let rec occurs_strict name = function
  | TLocated (_, term) -> occurs_strict name term
  | Var (Name (s, _)) -> s = name
  | Apply (f, x) -> occurs_strict name f || occurs_strict name x
  | Force t -> occurs_strict name t
  | Delay _ | Lambda _ | Var (DeBruijn _) | Constant _ | Error | Builtin _ -> false

let rec occurs_strict_name target = function
  | TLocated (_, term) -> occurs_strict_name target term
  | Var name -> name = target
  | Apply (f, x) -> occurs_strict_name target f || occurs_strict_name target x
  | Force term -> occurs_strict_name target term
  | Delay _ | Lambda _ | Constant _ | Error | Builtin _ -> false

(** Compute the weight (node count) of a UPLC term.
    Used by beta_reduce to decide whether inlining multi-use arguments
    is profitable. *)
let rec term_weight = function
  | TLocated (_, term) -> term_weight term
  | Var _ | Constant _ | Builtin _ | Error -> 1
  | Lambda (_, body) -> 1 + term_weight body
  | Apply (f, x) -> 1 + term_weight f + term_weight x
  | Delay t -> 1 + term_weight t
  | Force t -> 1 + term_weight t

(** Check whether inlining an argument of the given weight at the given
    number of use sites is profitable for code size.
    The let-binding costs Apply+Lambda (2 nodes) + arg definition (w nodes)
    + N Var references (N nodes) = 2 + w + N total.
    Inlining costs N copies of the argument = N * w total.
    Profitable when 2 + w + N > N * w, i.e., 2 + w > N * (w - 1). *)
let is_inline_profitable ~weight:w ~uses:n =
  2 + w > n * (w - 1)

(** Beta reduction for UPLC — single-pass, safe.
    Inlines single-use bindings unconditionally, and multi-use total
    bindings when the argument is small enough that duplication costs
    less than the let-binding overhead. Multi-use non-total bindings stay
    shared, even when duplication is byte-cheaper, because duplicating
    partial decoders such as UnListData/UnConstrData expands Blaster's
    proof-preparation workload. Never drops error-containing arguments.
    Unused bindings with Error are left to eliminate_dead_bindings. *)
(* M13: multi-use inlining splices arg' once per use. Exact-name
   substitution does not alpha-rename, so a Lambda inside arg' would be
   duplicated with the SAME binder name, breaking the post-optimization
   unique-binder invariant (BE-UPLC-STRUCT fails with duplicate uniques).
   Freshen every binder inside the spliced copy; the freshened names are
   globally unique, so each spliced copy is distinct. Single-use splices
   duplicate nothing and keep the original names (no golden churn). *)
let rec alpha_freshen_binders term =
  match term with
  | TLocated (loc, t) -> TLocated (loc, alpha_freshen_binders t)
  | Lambda ((Name (prefix, _) as n), body) ->
      let n' = fresh_name prefix in
      let body' = uplc_subst_name n (Var n') (alpha_freshen_binders body) in
      Lambda (n', body')
  | Lambda (DeBruijn _, _) as db ->
      (* De Bruijn binders are positional — no renaming needed. *)
      db
  | Apply (f, x) -> Apply (alpha_freshen_binders f, alpha_freshen_binders x)
  | Delay t -> Delay (alpha_freshen_binders t)
  | Force t -> Force (alpha_freshen_binders t)
  | other -> other

(* M13: multi-use inlining splices arg' once per use site; each site gets
   its OWN alpha-freshened copy (substituting one shared copy would give
   every site the same binder uniques). Mirrors [uplc_subst_name]'s
   shadowing rules. *)
let rec uplc_subst_name_fresh_copies target arg = function
  | TLocated (loc, t) ->
      TLocated (loc, uplc_subst_name_fresh_copies target arg t)
  | Var n when n = target -> alpha_freshen_binders arg
  | Var _ as var -> var
  | Lambda (n, body) when n = target -> Lambda (n, body)
  | Lambda (n, body) ->
      Lambda (n, uplc_subst_name_fresh_copies target arg body)
  | Apply (f, x) ->
      Apply
        ( uplc_subst_name_fresh_copies target arg f,
          uplc_subst_name_fresh_copies target arg x )
  | Delay t -> Delay (uplc_subst_name_fresh_copies target arg t)
  | Force t -> Force (uplc_subst_name_fresh_copies target arg t)
  | term -> term

let rec beta_reduce = function
  | TLocated (loc, term) -> TLocated (loc, beta_reduce term)
  | Apply (Lambda (name, body), arg) ->
      let body' = beta_reduce body in
      let arg' = beta_reduce arg in
      let uses = count_name_uses name body' in
      (* Soundness gates (in addition to the size-profitability check):
         - Strictness: in strict UPLC the argument is evaluated eagerly
           before the body runs. Inlining can move it under a Delay
           (an if-branch), turning an unconditional evaluation into a
           conditional one. For a non-total arg that changes whether the
           script aborts, so only inline a non-total arg when at least
           one use is strict (always evaluated), which keeps the
           evaluation unconditional.
         - Capture: exact-name substitution does not alpha-rename, so refuse to
           substitute when it would capture a free variable of arg'. *)
      let arg_is_total = is_total arg' in
      let strictness_ok = arg_is_total || occurs_strict_name name body' in
      if uses >= 1 && strictness_ok && subst_name_is_safe name arg' body' then
        let w = term_weight arg' in
        if uses = 1 || (arg_is_total && is_inline_profitable ~weight:w ~uses) then
          (* Inline: either single use or small enough arg that
             duplication is cheaper than the let-binding overhead.
             Don't recurse into the result — the fixpoint loop handles it.
             M13: multi-use splices carry alpha-freshened binders. *)
          if uses = 1 then uplc_subst_name name arg' body'
          else uplc_subst_name_fresh_copies name arg' body'
        else
          Apply (Lambda (name, body'), arg')
      else
        (* 0 uses, or inlining would be unsound (strictness/capture) —
           leave the binding for dead-binding elimination to handle. *)
        Apply (Lambda (name, body'), arg')
  | Apply (f, arg) ->
      Apply (beta_reduce f, beta_reduce arg)
  | Lambda (name, body) ->
      Lambda (name, beta_reduce body)
  | Delay t -> Delay (beta_reduce t)
  | Force t -> Force (beta_reduce t)
  | term -> term

(** Check if a term contains an Error node anywhere.
    Bindings whose arguments contain Error must be kept even when unused,
    because the argument evaluation serves as a validator that intentionally
    aborts on invalid inputs. Removing it would silently accept bad data.

    Bindings whose arguments do NOT contain Error (e.g., preamble
    destructuring of ScriptContext) are safe to eliminate when unused —
    they're deterministic data extractions with no intentional error paths. *)
let rec contains_error = function
  | TLocated (_, term) -> contains_error term
  | Error -> true
  | Apply (f, x) -> contains_error f || contains_error x
  | Lambda (_, body) -> contains_error body
  | Force t -> contains_error t
  | Delay t -> contains_error t
  | Var _ | Constant _ | Builtin _ -> false

let rec eliminate_dead_bindings = function
  | TLocated (loc, term) -> TLocated (loc, eliminate_dead_bindings term)
  | Apply (Lambda (name, body), arg) ->
      let body' = eliminate_dead_bindings body in
      let arg' = eliminate_dead_bindings arg in
      if is_name_used name body' then
        Apply (Lambda (name, body'), arg')
      else if contains_error arg' then
        Apply (Lambda (name, body'), arg')  (* Keep: arg has intentional error paths *)
      else if not (is_total arg') then
        (* DEF-A-03 / decision D-2: an arg with no literal [Error] node can
           still fail at runtime (unConstrData on attacker-controlled Data,
           headList [], divideInteger x 0 — anything hitting
           [builtin_may_fail]). Dropping the binding would turn an
           unconditional rejection into an acceptance. Keep unless the arg
           is provably total. *)
        Apply (Lambda (name, body'), arg')
      else
        body'  (* x unused, arg is total — safe to drop *)
  | Apply (f, x) ->
      Apply (eliminate_dead_bindings f, eliminate_dead_bindings x)
  | Lambda (name, body) ->
      Lambda (name, eliminate_dead_bindings body)
  | Delay t -> Delay (eliminate_dead_bindings t)
  | Force t -> Force (eliminate_dead_bindings t)
  | term -> term

(** Run dead binding elimination to fixpoint *)
let eliminate_dead_bindings_fixpoint term =
  let rec go term =
    let term' = eliminate_dead_bindings term in
    if term = term' then term else go term'
  in
  go term

(** Force/Delay cancellation: Force(Delay(t)) → t.
    This pattern arises from TIf codegen which wraps branches in
    Delay for laziness then Forces the result. After inlining or
    simplification, the Force and Delay become adjacent and can
    be cancelled. *)
let rec eliminate_force_delay = function
  | TLocated (loc, term) -> TLocated (loc, eliminate_force_delay term)
  | Force (Delay t) -> eliminate_force_delay t
  | Apply (f, x) ->
      Apply (eliminate_force_delay f, eliminate_force_delay x)
  | Lambda (name, body) ->
      Lambda (name, eliminate_force_delay body)
  | Delay t -> Delay (eliminate_force_delay t)
  | Force t -> Force (eliminate_force_delay t)
  | term -> term

(** Run Force/Delay cancellation to fixpoint *)
let eliminate_force_delay_fixpoint term =
  let rec go term =
    let term' = eliminate_force_delay term in
    if term = term' then term else go term'
  in
  go term

(** Constant folding for arithmetic, comparison, and boolean operations.
    Evaluates compile-time-known expressions, enabling downstream dead
    code elimination when branches become statically determined. *)
let rec constant_fold term =
  (* Preserve an existing common producer for a folded result. Distinct
     operand origins do not identify a single operation origin; enclosing
     TLocated nodes still carry any explicit expression provenance. *)
  let folded left right value =
    let rec origin = function
      | TLocated (loc, Constant _) -> Some loc
      | TLocated (_, inner) -> origin inner
      | _ -> None
    in
    let result = Constant value in
    match origin left, origin right with
    | Some a, Some b when a = b -> TLocated (a, result)
    | _ -> result
  in
  match term with
  | TLocated (loc, inner) ->
      let inner' = constant_fold inner in
      if inner' == inner then term else TLocated (loc, inner')
  | Apply (Apply (Builtin op, left), right) ->
      (* Only inspect through leaf wrappers. Keep the original operands for
         identity reductions so retained variable/constant origins survive. *)
      (match op, view left, view right with
       | AddInteger, Constant (Integer a), Constant (Integer b) ->
           folded left right (Integer (Z.add a b))
       | SubtractInteger, Constant (Integer a), Constant (Integer b) ->
           folded left right (Integer (Z.sub a b))
       | MultiplyInteger, Constant (Integer a), Constant (Integer b) ->
           folded left right (Integer (Z.mul a b))
       | DivideInteger, Constant (Integer a), Constant (Integer b)
         when not (Z.equal b Z.zero)
              && not (Z.equal a (Z.pow (Z.of_int 2) 255) && Z.equal b (Z.minus_one)) ->
           (* L14: min_int / -1 overflows; leave unfolded so the chain
              reports it exactly as the evaluator does. *)
           folded left right (Integer (Z.fdiv a b))
       | QuotientInteger, Constant (Integer a), Constant (Integer b)
         when not (Z.equal b Z.zero)
              && not (Z.equal a (Z.pow (Z.of_int 2) 255) && Z.equal b (Z.minus_one)) ->
           (* DEF-A-01 / decision D-1(a): [quotientInteger] truncates
              toward zero (Haskell [quot], zarith [Z.div]); the same
              min_int / -1 guard as [divideInteger] applies — the
              truncating quotient 2^255 is also out of int256 range —
              so leave that redex unfolded. *)
           folded left right (Integer (Z.div a b))
       | EqualsInteger, Constant (Integer a), Constant (Integer b) ->
           folded left right (Bool (Z.equal a b))
       | LessThanInteger, Constant (Integer a), Constant (Integer b) ->
           folded left right (Bool (Z.lt a b))
       | LessThanEqualsInteger, Constant (Integer a), Constant (Integer b) ->
           folded left right (Bool (Z.leq a b))
       | AppendByteString, Constant (ByteString a), Constant (ByteString b) ->
           folded left right (ByteString (Bytes.cat a b))
       | EqualsByteString, Constant (ByteString a), Constant (ByteString b) ->
           folded left right (Bool (Bytes.equal a b))
       | EqualsString, Constant (String a), Constant (String b) ->
           folded left right (Bool (String.equal a b))
       | EqualsData, Constant (Data a), Constant (Data b) ->
           folded left right (Bool (a = b))
       | AddInteger, Constant (Integer n), _ when Z.equal n Z.zero ->
           constant_fold right
       | AddInteger, _, Constant (Integer n) when Z.equal n Z.zero ->
           constant_fold left
       | MultiplyInteger, Constant (Integer n), _ when Z.equal n Z.one ->
           constant_fold right
       | MultiplyInteger, _, Constant (Integer n) when Z.equal n Z.one ->
           constant_fold left
       | SubtractInteger, _, Constant (Integer n) when Z.equal n Z.zero ->
           constant_fold left
       | DivideInteger, _, Constant (Integer n) when Z.equal n Z.one ->
           constant_fold left
       | _ -> constant_fold_children term)
  | Force (Apply (Apply (Apply (Force (Builtin IfThenElse), condition),
                         then_branch), else_branch)) ->
      (match view condition with
       | Constant (Bool true) -> constant_fold (Force then_branch)
       | Constant (Bool false) -> constant_fold (Force else_branch)
       | _ -> constant_fold_children term)
  | _ -> constant_fold_children term

(* An unchanged subterm comes back physically equal ([==]), so the change
   tests below are O(1). The former structural [<>] compared the whole old
   and new subtree at every Apply and Force node: about n * depth work per
   traversal, 87 % of O3 UPLC time on CU-132. A subterm that changed comes
   back as a new node, so a physical change is a structural change, and the
   re-fold on change keeps its old meaning. *)
and constant_fold_children term =
  match term with
  | Apply (f, arg) ->
      let f' = constant_fold f and arg' = constant_fold arg in
      if f' == f && arg' == arg then term else constant_fold (Apply (f', arg'))
  | Lambda (name, body) ->
      let body' = constant_fold body in
      if body' == body then term else Lambda (name, body')
  | Delay t ->
      let t' = constant_fold t in
      if t' == t then term else Delay t'
  | Force t ->
      let t' = constant_fold t in
      if t' == t then term else constant_fold (Force t')
  | _ -> term

(** Free variables in a UPLC term — needed for eta reduction safety check. *)
module NameSet = ExactNameSet

let free_vars_set = free_name_set

(** Check if a term is a UPLC value (won't diverge when evaluated).
    In strict UPLC, eta reduction Lambda(x, Apply(f, Var x)) → f is only
    safe when f is a value. If f is an application like [x x], evaluating
    it eagerly could diverge (e.g., Y combinator vs Z combinator). *)
let rec is_value = function
  | TLocated (_, term) -> is_value term
  | Var _ | Lambda _ | Constant _ | Builtin _ | Delay _ -> true
  | Apply _ | Force _ | Error -> false

(** Eta reduction: Lambda(x, Apply(f, Var x)) → f when x ∉ FV(f) and
    f is a value. The value check is critical for strict UPLC: without it,
    eta-reducing (lam v [x x v]) → [x x] converts the Z combinator into
    the divergent Y combinator. *)
let rec eta_reduce = function
  | TLocated (loc, term) -> TLocated (loc, eta_reduce term)
  | Lambda (x, Apply (f, arg)) when
      (match view arg with Var x' -> x = x' | _ -> false)
      && is_value f && not (NameSet.mem x (free_vars_set f)) -> eta_reduce f
  | Apply (f, x) -> Apply (eta_reduce f, eta_reduce x)
  | Lambda (name, body) -> Lambda (name, eta_reduce body)
  | Delay t -> Delay (eta_reduce t)
  | Force t -> Force (eta_reduce t)
  | term -> term

(** Run eta reduction to fixpoint *)
let eta_reduce_fixpoint term =
  let rec go term =
    let term' = eta_reduce term in
    if term = term' then term else go term'
  in
  go term

(** Z combinator pattern: λf.(λx.f(λv.x x v))(λx.f(λv.x x v))
    Detect this structural pattern regardless of variable names. *)
let is_z_combinator term =
  (* Strip locations only at the positions the pattern inspects. The former
     version first copied the whole subterm without locations, at every node
     that count/replace visited (about n * depth work, 10 % of O3 UPLC time
     on CU-132). The pattern ends at variables, so both accept the same
     terms. *)
  let var_is name t = match view t with Var n -> n = name | _ -> false in
  (* λx. f (λv. x x v) *)
  let half f t =
    match view t with
    | Lambda (x, body) -> (
        match view body with
        | Apply (fv, inner) when var_is f fv -> (
            match view inner with
            | Lambda (v, app) -> (
                match view app with
                | Apply (xx, va) when var_is v va -> (
                    match view xx with
                    | Apply (xa, xb) -> var_is x xa && var_is x xb
                    | _ -> false)
                | _ -> false)
            | _ -> false)
        | _ -> false)
    | _ -> false
  in
  match view term with
  | Lambda (f, body) -> (
      match view body with
      | Apply (left, right) -> half f left && half f right
      | _ -> false)
  | _ -> false

(** Count Z combinator occurrences in a UPLC term *)
let rec count_z_combinators = function
  | TLocated (_, term) -> count_z_combinators term
  | t when is_z_combinator t -> 1
  | Apply (f, x) -> count_z_combinators f + count_z_combinators x
  | Lambda (_, body) -> count_z_combinators body
  | Delay t -> count_z_combinators t
  | Force t -> count_z_combinators t
  | Var _ | Constant _ | Error | Builtin _ -> 0

(** Replace Z combinator occurrences with a variable reference *)
let rec replace_z_combinator z_name = function
  | TLocated (loc, term) ->
      TLocated (loc, replace_z_combinator z_name term)
  | t when is_z_combinator t -> Var z_name
  | Apply (f, x) -> Apply (replace_z_combinator z_name f, replace_z_combinator z_name x)
  | Lambda (n, body) -> Lambda (n, replace_z_combinator z_name body)
  | Delay t -> Delay (replace_z_combinator z_name t)
  | Force t -> Force (replace_z_combinator z_name t)
  | t -> t

(** Share the Z combinator: if used more than once, bind it once at
    the outermost scope and reference via variable. Saves ~160 bytes
    per additional usage (8 UPLC nodes). *)
let share_z_combinator term =
  let count = count_z_combinators term in
  if count <= 1 then term  (* No sharing needed *)
  else
    let z_name = fresh_name "Z" in
    let z_def =
      let f = fresh_name "f" in
      let x1 = fresh_name "x" in
      let v1 = fresh_name "v" in
      let x2 = fresh_name "x" in
      let v2 = fresh_name "v" in
      Lambda (f,
        Apply (
          Lambda
            (x1,
             Apply
               (Var f, Lambda (v1, Apply (Apply (Var x1, Var x1), Var v1)))),
          Lambda
            (x2,
             Apply
               (Var f, Lambda (v2, Apply (Apply (Var x2, Var x2), Var v2))))))
    in
    let body' = replace_z_combinator z_name term in
    Apply (Lambda (z_name, body'), z_def)

(** Let-floating inward: move let-bindings closer to their use sites.
    When a binding's variable is only used in one branch of an if-then-else,
    float the binding into that branch. This reduces the live range of the
    binding and may enable dead binding elimination when the other branch
    is taken at runtime.

    Pattern: Apply(Lambda(x, Force(Apply(Apply(Apply(Force(IfThenElse), cond),
                   Delay(then_br)), Delay(else_br)))), arg)
    where x is used only in then_br or only in else_br.
    Float the Apply(Lambda(x, ...), arg) into the relevant Delay branch. *)
let rec float_lets_inward = function
  | TLocated (loc, term) -> TLocated (loc, float_lets_inward term)
  | Apply (Lambda (name, body), arg) ->
      let body' = float_lets_inward body in
      let arg' = float_lets_inward arg in
      (* Check if the body is an if-then-else and x is used in only one branch *)
      (match body' with
       | Force (Apply (Apply (Apply (Force (Builtin IfThenElse), cond),
                              Delay then_br), Delay else_br)) ->
           let then_uses = count_name_uses name then_br in
           let else_uses = count_name_uses name else_br in
           let cond_uses = count_name_uses name cond in
           (* Floating the binding into a Delay'd branch defers the
              argument's evaluation to when (and if) that branch is
              forced. For a non-total argument that converts an
              unconditional evaluation (and possible abort) into a
              conditional one, changing semantics — so only float total
              arguments. *)
           if not (is_total arg') then
             Apply (Lambda (name, body'), arg')
           else if cond_uses = 0 && then_uses > 0 && else_uses = 0 then
             (* Used only in then-branch: float binding into Delay *)
             Force (Apply (Apply (Apply (Force (Builtin IfThenElse), cond),
                                  Delay (Apply (Lambda (name, then_br), arg'))),
                           Delay else_br))
           else if cond_uses = 0 && then_uses = 0 && else_uses > 0 then
             (* Used only in else-branch: float binding into Delay *)
             Force (Apply (Apply (Apply (Force (Builtin IfThenElse), cond),
                                  Delay then_br),
                           Delay (Apply (Lambda (name, else_br), arg'))))
           else
             Apply (Lambda (name, body'), arg')
       | _ -> Apply (Lambda (name, body'), arg'))
  | Apply (f, x) -> Apply (float_lets_inward f, float_lets_inward x)
  | Lambda (name, body) -> Lambda (name, float_lets_inward body)
  | Delay t -> Delay (float_lets_inward t)
  | Force t -> Force (float_lets_inward t)
  | term -> term

(** Run let-floating to fixpoint *)
let float_lets_inward_fixpoint term =
  let rec go term =
    let term' = float_lets_inward term in
    if term = term' then term else go term'
  in
  go term

(** Forced builtin prelude: share polymorphic builtins that need Force.
    Builtins like headList, tailList, sndPair require Force (or Force Force)
    to instantiate their type parameters. When the same forced builtin
    appears 2+ times, the overhead of repeating Force(Builtin X) is wasteful.
    This pass binds each once at the outermost scope and references via Var.

    Approach inspired by Aiken's "forced builtin pre-application" prelude. *)
module BuiltinMap = Map.Make(struct
  type t = term
  let compare = Cse.compare_term
end)

(** Collect forced-builtin subterms and their occurrence counts.
    Matches Force(Builtin X) and Force(Force(Builtin X)). *)
let collect_forced_builtins term =
  let counts = ref BuiltinMap.empty in
  let bump t =
    let cur = match BuiltinMap.find_opt t !counts with
      | Some n -> n | None -> 0
    in
    counts := BuiltinMap.add t (cur + 1) !counts
  in
  let rec walk = function
    | TLocated (_, term) -> walk term
    | Force (Force (Builtin _)) as t -> bump t
    | Force (Builtin _) as t -> bump t
    | Apply (f, x) -> walk f; walk x
    | Lambda (_, body) -> walk body
    | Delay t -> walk t
    | Force t -> walk t
    | Var _ | Constant _ | Error | Builtin _ -> ()
  in
  walk term;
  !counts

(** Replace forced-builtin patterns with variable references *)
let rec replace_forced_builtins name_map = function
  | TLocated (loc, term) ->
      TLocated (loc, replace_forced_builtins name_map term)
  | (Force (Force (Builtin _)) as t) ->
      (match BuiltinMap.find_opt t name_map with
       | Some name -> Var name | None -> t)
  | (Force (Builtin _) as t) ->
      (match BuiltinMap.find_opt t name_map with
       | Some name -> Var name | None -> t)
  | Apply (f, x) ->
      Apply (replace_forced_builtins name_map f,
             replace_forced_builtins name_map x)
  | Lambda (n, body) -> Lambda (n, replace_forced_builtins name_map body)
  | Delay t -> Delay (replace_forced_builtins name_map t)
  | Force t -> Force (replace_forced_builtins name_map t)
  | t -> t

(** Build the forced builtin prelude: wrap the body in let-bindings for
    each multiply-occurring forced builtin.
    Profitability check (node count), per DEF-A-10 — the comment used to
    claim a threshold of (N-1)*(w-1) > 3 while the code has always
    implemented the conservative > 2 + w; the code is the intended
    bound (it counts the full Apply+Lambda+definition overhead):
    - Replacing N copies of weight-w term with N Var refs + 1 binding
      costs 2 + w nodes (Lambda + Apply + the w-node definition) and
      each of the N-1 additional references saves w - 1 nodes.
    - Profitable when (N-1)*(w-1) > 2 + w.
    - Force(Builtin X)        w=2: need N - 1 > 4, i.e., 6+ occurrences
    - Force(Force(Builtin X)) w=3: need (N-1)*2 > 5, i.e., 4+ occurrences *)
let share_forced_builtins term =
  let counts = collect_forced_builtins term in
  let candidates = BuiltinMap.filter (fun fb_term count ->
    let w = term_weight fb_term in
    (* (count-1)*(w-1) > 2 + w — the Apply+Lambda+defn overhead is 2+w nodes,
       each of the count-1 additional references saves w-1 nodes *)
    (count - 1) * (w - 1) > 2 + w
  ) counts in
  if BuiltinMap.is_empty candidates then term
  else begin
    let name_map = ref BuiltinMap.empty in
    let bindings = ref [] in
    let counter = ref 0 in
    BuiltinMap.iter (fun fb_term _count ->
      let builtin_str = match fb_term with
        | Force (Force (Builtin b)) -> string_of_builtin b
        | Force (Builtin b) -> string_of_builtin b
        | _ -> Printf.sprintf "fb%d" !counter
      in
      let name = fresh_name (Printf.sprintf "f_%s" builtin_str) in
      incr counter;
      name_map := BuiltinMap.add fb_term name !name_map;
      bindings := (name, fb_term) :: !bindings
    ) candidates;
    let body' = replace_forced_builtins !name_map term in
    (* Wrap in let-bindings (innermost first, so later bindings can
       reference earlier ones — though forced builtins are independent) *)
    List.fold_left (fun acc (name, defn) ->
      Apply (Lambda (name, acc), defn)
    ) body' !bindings
  end

(** Term size for the default-off pass timer (counts every node). *)
let rec node_count = function
  | TLocated (_, t) | Delay t | Force t | Lambda (_, t) -> 1 + node_count t
  | Apply (f, x) -> 1 + node_count f + node_count x
  | Var _ | Constant _ | Error | Builtin _ -> 1

(** Apply optimizations based on level *)
let optimize_at_level level term =
  match level with
  | Cabol_common.Optimization_level.O0 ->
      term  (* No optimizations *)
  | Cabol_common.Optimization_level.O1 ->
      (* Basic: identity elimination + dead binding elimination *)
      term
      |> optimize_identity_applications
      |> eliminate_dead_bindings_fixpoint
  | Cabol_common.Optimization_level.O2 ->
      (* Aggressive: all passes with dead binding elimination *)
      term
      |> optimize_identity_applications
      |> eliminate_dead_bindings_fixpoint
      |> beta_reduce
      |> constant_fold
      |> eliminate_dead_bindings_fixpoint  (* Re-run after beta reduction *)
  | Cabol_common.Optimization_level.O3 ->
      (* Maximum: all O2 passes + force/delay, eta, Z sharing, CSE.
         [timed] is the default-off per-pass timer (CABOL_PHASE_TIMINGS=1);
         round 0 is outside the fixpoint loop. *)
      let module PT = Cabol_common.Phase_timings in
      let timed ~round name pass term = PT.with_pass ~round name (fun () -> pass term) in
      let rec fixpoint round term =
        if PT.enabled () then PT.note_size ~round "fixpoint-in" (node_count term);
        let term' =
          term
          |> timed ~round "identity" optimize_identity_applications
          |> timed ~round "forcedelay" (gate "forcedelay" eliminate_force_delay_fixpoint)
          |> timed ~round "deadbind" eliminate_dead_bindings_fixpoint
          |> timed ~round "beta" beta_reduce
          |> timed ~round "constfold" constant_fold
          |> timed ~round "eta" (gate "eta" eta_reduce_fixpoint)
          |> timed ~round "float" (gate "float" float_lets_inward_fixpoint)
          |> timed ~round "deadbind2" eliminate_dead_bindings_fixpoint
        in
        if PT.with_pass ~round "fixpoint-compare" (fun () -> term = term') then term
        else fixpoint (round + 1) term'
      in
      term
      |> timed ~round:0 "zshare" (gate "zshare" share_z_combinator) (* Share Z combinator before other passes *)
      |> fixpoint 1               (* Run standard passes to fixpoint *)
      |> timed ~round:0 "cse" (gate "cse" Cse.apply_cse) (* CSE on the fully reduced term *)
      |> timed ~round:0 "deadbind-cse" eliminate_dead_bindings_fixpoint  (* Clean up after CSE *)
      |> timed ~round:0 "fbprelude" (gate "fbprelude" share_forced_builtins) (* Hoist forced builtins last — must be *)
                                  (* outermost to avoid scope issues with CSE *)

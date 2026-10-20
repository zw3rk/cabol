(** UPLC optimization passes *)

open Uplc_ast

(** Debug-only pass bisection: [CABOL_DEBUG_UPLC_DISABLE] names O3 passes to
    skip, comma-separated, from: zshare, forcedelay, eta, float, cse,
    fbprelude, factor, pv11case, pv11drop, pv11pair, pv11list. Unset (or empty)
    disables nothing;
    normal builds are unaffected. Used to attribute a miscompile to one
    pass. *)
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
  | Case (scrutinee, branches) ->
      Case
        ( optimize_identity_applications scrutinee,
          List.map optimize_identity_applications branches )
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
  | Case (scrutinee, branches) ->
      is_name_used name scrutinee
      || List.exists (is_name_used name) branches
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
  | Case (scrutinee, branches) ->
      Case
        ( uplc_subst n replacement scrutinee,
          List.map (uplc_subst n replacement) branches )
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
  | Case (scrutinee, branches) ->
      Case
        ( uplc_subst_name target replacement scrutinee,
          List.map (uplc_subst_name target replacement) branches )
  | term -> term

(** Count name occurrences in a term (needed for safe beta reduction). *)
let rec count_name_uses name = function
  | TLocated (_, term) -> count_name_uses name term
  | Var n -> if n = name then 1 else 0
  | Lambda (n, body) -> if n = name then 0 else count_name_uses name body
  | Apply (f, x) -> count_name_uses name f + count_name_uses name x
  | Delay t -> count_name_uses name t
  | Force t -> count_name_uses name t
  | Case (scrutinee, branches) ->
      count_name_uses name scrutinee
      + List.fold_left
          (fun acc branch -> acc + count_name_uses name branch)
          0 branches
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
  | Case (scrutinee, branches) ->
      List.fold_left
        (fun acc branch -> ExactNameSet.union acc (free_name_set branch))
        (free_name_set scrutinee) branches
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
  | Case (scrutinee, branches) ->
      List.fold_left
        (fun acc branch -> SSet.union acc (free_var_names branch))
        (free_var_names scrutinee) branches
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
      | Case (scrutinee, branches) ->
          walk under_fv scrutinee
          || List.exists (walk under_fv) branches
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
      | Case (scrutinee, branches) ->
          walk under_free_binder scrutinee
          || List.exists (walk under_free_binder) branches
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
  (* PV11: a case evaluates its scrutinee and exactly one branch; all of
     them must be total for the case itself to be total. *)
  | Case (scrutinee, branches) ->
      is_total scrutinee && List.for_all is_total branches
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
  (* PV11: a case scrutinee is always evaluated; branches are
     conditional like Delay bodies, so uses inside them are not strict. *)
  | Case (scrutinee, _) -> occurs_strict name scrutinee
  | Delay _ | Lambda _ | Var (DeBruijn _) | Constant _ | Error | Builtin _ -> false

let rec occurs_strict_name target = function
  | TLocated (_, term) -> occurs_strict_name target term
  | Var name -> name = target
  | Apply (f, x) -> occurs_strict_name target f || occurs_strict_name target x
  | Force term -> occurs_strict_name target term
  (* PV11: see [occurs_strict] — only the scrutinee is strict. *)
  | Case (scrutinee, _) -> occurs_strict_name target scrutinee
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
  | Case (scrutinee, branches) ->
      1 + term_weight scrutinee
      + List.fold_left (fun acc branch -> acc + term_weight branch) 0 branches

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
  | Case (scrutinee, branches) ->
      Case
        ( alpha_freshen_binders scrutinee,
          List.map alpha_freshen_binders branches )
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
  | Case (scrutinee, branches) ->
      Case
        ( uplc_subst_name_fresh_copies target arg scrutinee,
          List.map (uplc_subst_name_fresh_copies target arg) branches )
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
  | Case (scrutinee, branches) ->
      Case (beta_reduce scrutinee, List.map beta_reduce branches)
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
  | Case (scrutinee, branches) ->
      contains_error scrutinee
      || List.exists contains_error branches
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
  | Case (scrutinee, branches) ->
      Case
        ( eliminate_dead_bindings scrutinee,
          List.map eliminate_dead_bindings branches )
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
  | Case (scrutinee, branches) ->
      Case
        ( eliminate_force_delay scrutinee,
          List.map eliminate_force_delay branches )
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
  (* PV11: recurse into case subterms but do NOT fold case itself —
     case-shaping rewrites run at O3 only (see [rewrite_pv11]); O2
     output must not change. *)
  | Case (scrutinee, branches) ->
      let scrutinee' = constant_fold scrutinee in
      let branches' = List.map constant_fold branches in
      (* [List.map] always allocates, so compare element-wise to keep
         the physical-equality change test O(1) and honest. *)
      if scrutinee' == scrutinee && List.for_all2 ( == ) branches' branches
      then term
      else Case (scrutinee', branches')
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
  (* PV11: a case evaluates its scrutinee — it is not a value. *)
  | Apply _ | Force _ | Error | Case _ -> false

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
  | Case (scrutinee, branches) ->
      Case (eta_reduce scrutinee, List.map eta_reduce branches)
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
  | Case (scrutinee, branches) ->
      count_z_combinators scrutinee
      + List.fold_left
          (fun acc branch -> acc + count_z_combinators branch)
          0 branches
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
  | Case (scrutinee, branches) ->
      Case
        ( replace_z_combinator z_name scrutinee,
          List.map (replace_z_combinator z_name) branches )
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
  | Case (scrutinee, branches) ->
      Case (float_lets_inward scrutinee, List.map float_lets_inward branches)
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
    | Case (scrutinee, branches) ->
        walk scrutinee;
        List.iter walk branches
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
  | Case (scrutinee, branches) ->
      Case
        ( replace_forced_builtins name_map scrutinee,
          List.map (replace_forced_builtins name_map) branches )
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

(** PV11 O3-only rewrites (protocol version 11: UPLC 1.1.0 [Case] plus
    the [DropList] builtin, CIP-132).

    Both passes run once, after the O3 fixpoint and before CSE and
    [share_forced_builtins], so polymorphic builtins are still inline as
    [(force (builtin ...))]. O0/O1/O2 never call them, so lower levels
    are byte-identical.

    Soundness hinges on strictness: UPLC application is call-by-value,
    so both sides of [Apply] are always evaluated, while [Delay],
    [Lambda] bodies and [Case] branches are conditional. A rewrite that
    moves a possibly-failing evaluation from an always-evaluated to a
    conditionally-evaluated position (or vice versa) changes
    accept/reject verdicts and is refused. *)

(** Strip [TLocated] wrappers, keeping the outermost location for the
    rebuilt node so source maps stay consistent. *)
let strip_outer_loc term =
  let rec go outer = function
    | TLocated (loc, inner) ->
        let outer = match outer with None -> Some loc | Some _ -> outer in
        go outer inner
    | t -> (outer, t)
  in
  go None term

let with_outer_loc outer bare =
  match outer with None -> bare | Some loc -> TLocated (loc, bare)

(** Left spine of nested applications: head plus arguments left to
    right, looking through [TLocated] wrappers at every level. The
    arguments themselves keep their wrappers. *)
let apply_spine term =
  let rec go args = function
    | TLocated (_, t) -> go args t
    | Apply (f, x) -> go (x :: args) f
    | head -> (head, args)
  in
  go [] term

(** Map a rewrite over a node's children, preserving physical identity
    when nothing changes. No catch-all: the compiler enforces that new
    constructors are handled. *)
let map_opt_children f term =
  match term with
  | TLocated (loc, inner) ->
      let inner' = f inner in
      if inner' == inner then term else TLocated (loc, inner')
  | Apply (a, b) ->
      let a' = f a and b' = f b in
      if a' == a && b' == b then term else Apply (a', b')
  | Lambda (n, body) ->
      let body' = f body in
      if body' == body then term else Lambda (n, body')
  | Delay t ->
      let t' = f t in
      if t' == t then term else Delay t'
  | Force t ->
      let t' = f t in
      if t' == t then term else Force t'
  | Case (c, bs) ->
      let c' = f c in
      let bs' = List.map f bs in
      (* [List.map] always allocates: compare element-wise. *)
      if c' == c && List.for_all2 ( == ) bs' bs then term
      else Case (c', bs')
  | (Var _ | Constant _ | Error | Builtin _) as leaf -> leaf

(** Number of explicitly instantiated type variables of a builtin:
    the number of [force]s that may legally precede its arguments.
    Forcing beyond this count fails in pluc ("Cannot force
    non-polymorphic builtin"), and applying a polymorphic builtin with
    fewer forces fails ("expects N force(s) ... (got M)"). Counts
    follow the ∀-binders on [Uplc_ast.default_fun]: two for the pair
    projections and [chooseList], one for the other polymorphic
    builtins, zero for monomorphic builtins. *)
let builtin_type_vars = function
  | FstPair | SndPair | ChooseList -> 2
  | IfThenElse | ChooseUnit | Trace | MkCons | HeadList | TailList
  | NullList | DropList | ChooseData ->
      1
  | _ -> 0

(** [force]^n [(builtin b)] heads, counting [Force] nodes and looking
    through [TLocated] wrappers at every level: [Some (b, n)] for a
    bare builtin ([n = 0]) or forces around one, [None] otherwise
    (notably a force of a non-builtin such as [Delay], whose force can
    fail or diverge). *)
let forced_builtin_head term =
  let rec go n t =
    match strip_outer_loc t with
    | (_, Force inner) -> go (n + 1) inner
    | (_, Builtin b) -> Some (b, n)
    | _ -> None
  in
  go 0 term

(** Head of a saturated ifThenElse application: exactly
    [(force (builtin ifThenElse))] (the generated shape), looking
    through [TLocated] wrappers. A bare [(builtin ifThenElse)] fails
    for its missing type instantiation, while the rewritten [case]
    would succeed — so it must not be rewritten. Over-forced heads
    fail the same way and are likewise refused. *)
let is_ifthenelse_head term =
  match forced_builtin_head term with Some (b, 1) -> b = IfThenElse | _ -> false

(** Branch arguments whose evaluation cannot fail or diverge: entering
    them only suspends (Delay), yields a value (Lambda, Constant, Var,
    a bare Builtin) or legally instantiates a polymorphic builtin (a
    [force] count within the builtin's number of type variables —
    forcing a monomorphic builtin fails, so it is unsafe). In
    particular a branch that IS an application (or Error, or a
    force-of-delay, or an over-forced builtin) can abort, and strict
    ifThenElse evaluates both branch arguments while case evaluates
    only the chosen one — such a branch must not be rewritten. *)
let is_safe_case_branch term =
  match strip_outer_loc term with
  | (_, (Delay _ | Lambda _ | Constant _ | Var _ | Builtin _)) -> true
  | _ -> (
      match forced_builtin_head term with
      | Some (b, n) -> n >= 1 && n <= builtin_type_vars b
      | None -> false)

(** Builtins statically known to return Bool. Every other builtin
    either returns a non-Bool value or is polymorphic (its result type
    is the branch type, not Bool). *)
let bool_returning_builtin = function
  | EqualsInteger | LessThanInteger | LessThanEqualsInteger
  | EqualsByteString | LessThanByteString | LessThanEqualsByteString
  | EqualsString | EqualsData | NullList | TestBitByteString
  | VerifyEd25519Signature | VerifyEcdsaSecp256k1Signature
  | VerifySchnorrSecp256k1Signature
  | Bls12_381_G1_equal | Bls12_381_G2_equal | Bls12_381_finalVerify ->
      true
  | _ -> false

(** PV11b: conservative scoped static types for UPLC terms.

    SOUNDNESS (probed against pluc 0.2.0 — see the PV11b probe
    matrix): [case] on a value of the wrong type can pick a branch
    where the corresponding builtin would fail ([case False] with a
    list's two branches takes the first; [case 1] with two branches
    takes the second), turning a reject into an accept. A rewrite is
    allowed ONLY where the scrutinee is proven to have the required
    type by [typeof_env]. The judgement is conservative: anything it
    cannot prove is unknown ([None]) and never rewritten.

    The environment maps variable name strings to types and comes only
    from single-argument beta redexes [[(lam x B) E]] with [E] of known
    type. A lambda parameter with no such binding is unknown; entering
    a [Lambda] drops the bound name, so shadowing is respected. The
    judgement looks through [TLocated] everywhere. Saturated builtin
    applications (exactly [builtin_type_vars] forces and exactly
    [static_arity] term arguments — anything else fails in pluc) get
    their result types, including through known component and element
    types. *)

type static_ty =
  | SBool
  | SInt
  | SBS
  | SStr
  | SUnit
  | SData
  | SPair of static_ty * static_ty
  | SList of static_ty option

let rec sty_of_ty = function
  | TyInteger -> SInt
  | TyByteString -> SBS
  | TyString -> SStr
  | TyUnit -> SUnit
  | TyBool -> SBool
  | TyData -> SData
  | TyList t -> SList (Some (sty_of_ty t))
  | TyPair (a, b) -> SPair (sty_of_ty a, sty_of_ty b)

let sty_of_const = function
  | Integer _ -> SInt
  | ByteString _ -> SBS
  | String _ -> SStr
  | Unit -> SUnit
  | Bool _ -> SBool
  | Data _ -> SData
  | List (ty, _) -> SList (Some (sty_of_ty ty))
  | Pair (t1, t2, _, _) -> SPair (sty_of_ty t1, sty_of_ty t2)

(** Arity table for exactly the builtins [static_builtin_result]
    judges: [Some n] is the term-argument count, [None] means the
    builtin is not judged. The authority is
    [Eval_reference.builtin_arity] (cabol.backend depends on cabol.uplc,
    so the table is mirrored here); a builtin missing here, or applied
    to any other argument count, is unknown. *)
let static_arity = function
  | LengthOfByteString | ComplementByteString | Sha2_256 | Sha3_256
  | Blake2b_256 | Blake2b_224 | Keccak_256 | EncodeUtf8 | DecodeUtf8
  | FstPair | SndPair | HeadList | TailList | NullList | MapData
  | ListData | IData | BData | UnConstrData | UnMapData | UnListData
  | UnIData | UnBData | MkNilData | MkNilPairData | SerialiseData
  | Bls12_381_G1_neg | Bls12_381_G1_compress | Bls12_381_G1_uncompress
  | Bls12_381_G2_neg | Bls12_381_G2_compress | Bls12_381_G2_uncompress ->
      Some 1
  | AddInteger | SubtractInteger | MultiplyInteger | DivideInteger
  | QuotientInteger | RemainderInteger | ModInteger | EqualsInteger
  | LessThanInteger | LessThanEqualsInteger | TestBitByteString
  | AppendByteString | ConsByteString | IndexByteString | EqualsByteString
  | LessThanByteString | LessThanEqualsByteString | ByteStringToInteger
  | ShiftByteString | RotateByteString | ReplicateByte | AppendString
  | EqualsString | ChooseUnit | Trace | MkCons | DropList | ConstrData
  | EqualsData | MkPairData | Bls12_381_G1_add | Bls12_381_G1_scalarMul
  | Bls12_381_G1_equal | Bls12_381_G1_hashToGroup | Bls12_381_G2_add
  | Bls12_381_G2_scalarMul | Bls12_381_G2_equal | Bls12_381_G2_hashToGroup
  | Bls12_381_millerLoop | Bls12_381_mulMlResult | Bls12_381_finalVerify ->
      Some 2
  | SliceByteString | VerifyEd25519Signature
  | VerifyEcdsaSecp256k1Signature | VerifySchnorrSecp256k1Signature
  | AndByteString | OrByteString | XorByteString | WriteBitByteString
  | IntegerToByteString ->
      Some 3
  | _ -> None

(** Result type of a saturated application of [b] to arguments of the
    given (possibly unknown) types. [None] means unknown — never
    rewritten. *)
let static_builtin_result b arg_tys =
  if bool_returning_builtin b then Some SBool
  else
    match b with
    | AddInteger | SubtractInteger | MultiplyInteger | DivideInteger
    | QuotientInteger | RemainderInteger | ModInteger
    | LengthOfByteString | IndexByteString | ByteStringToInteger
    | UnIData ->
        Some SInt
    | AppendByteString | ConsByteString | SliceByteString | Sha2_256
    | Sha3_256 | Blake2b_256 | Blake2b_224 | Keccak_256
    | ComplementByteString | ShiftByteString | RotateByteString
    | ReplicateByte | IntegerToByteString | EncodeUtf8 | SerialiseData
    | Bls12_381_G1_compress | Bls12_381_G2_compress | UnBData ->
        Some SBS
    | AppendString | DecodeUtf8 -> Some SStr
    | ConstrData | MapData | ListData | IData | BData -> Some SData
    | MkNilData -> Some (SList (Some SData))
    | MkNilPairData -> Some (SList (Some (SPair (SData, SData))))
    | UnListData -> Some (SList (Some SData))
    | UnMapData -> Some (SList (Some (SPair (SData, SData))))
    | UnConstrData -> Some (SPair (SInt, SList (Some SData)))
    | MkPairData -> Some (SPair (SData, SData))
    | FstPair -> (
        match arg_tys with [ Some (SPair (a, _)) ] -> Some a | _ -> None)
    | SndPair -> (
        match arg_tys with [ Some (SPair (_, b)) ] -> Some b | _ -> None)
    | HeadList -> (
        match arg_tys with
        | [ Some (SList (Some e)) ] -> Some e
        | _ -> None)
    | TailList -> (
        match arg_tys with
        | [ Some (SList e) ] -> Some (SList e)
        | _ -> None)
    | DropList -> (
        match arg_tys with
        | [ _; Some (SList e) ] -> Some (SList e)
        | _ -> None)
    | MkCons -> (
        match arg_tys with
        | [ h_ty; Some (SList _) ] -> Some (SList h_ty)
        | _ -> None)
        (* A cons onto a known list is a known list even when the head
           type is unknown ([h_ty] may be [None], giving [SList None]). *)
    | Trace -> (
        match arg_tys with [ _; x_ty ] -> x_ty | _ -> None)
    | ChooseUnit -> (
        match arg_tys with
        | [ Some SUnit; x_ty ] -> x_ty
        | _ -> None)
    | _ -> None

(** Drop every entry for the complete name [n] (text and unique): a
    binder hides all earlier type information for its exact parameter.
    Every environment threaded below holds at most one entry per
    complete name; sequential replacement (never consing two entries
    for one identity) preserves that invariant. *)
let remove_name n env = List.filter (fun (k, _) -> k <> n) env

(** Scoped static type judgement (see the block comment on
    [static_ty]). A [Case] yields its branches' type when they are all
    known and equal — a case returns exactly one of its branches. *)
let rec typeof_env env term =
  match strip_outer_loc term with
  | _, Constant c -> Some (sty_of_const c)
  | _, Var name -> List.assoc_opt name env
  | _, (Lambda _ | Delay _ | Error | Builtin _) -> None
  | _, Force t -> (
      match strip_outer_loc t with
      | _, Delay x -> typeof_env env x
      | _ -> None)
  | _, Apply _ -> (
      match apply_spine term with
      | head, [ arg ] -> (
          match strip_outer_loc head with
          | _, Lambda ((Name _ as pn), body) -> (
              match typeof_env env arg with
              | Some t -> typeof_env ((pn, t) :: remove_name pn env) body
              | None -> None)
          | _ -> saturated_builtin_result env head [ arg ])
      | head, args -> saturated_builtin_result env head args)
  | _, Case (_, branches) -> (
      match List.map (typeof_env env) branches with
      | [] -> None
      | Some first :: rest
        when List.for_all (fun ty -> ty = Some first) rest ->
          Some first
      | _ -> None)
  | _ -> None
      (* Unreachable [TLocated]: [strip_outer_loc] removes every wrapper;
         [None] stays conservative for anything unforeseen. *)

(** Saturated builtin application result (see [static_arity]). *)
and saturated_builtin_result env head args =
  match forced_builtin_head head with
  | Some (b, n) when n = builtin_type_vars b -> (
      match static_arity b with
      | Some ar when ar = List.length args ->
          static_builtin_result b (List.map (typeof_env env) args)
      | _ -> None)
  | _ -> None

(** Rebuild a (possibly [TLocated]-wrapped) lambda with a new body. *)
let rec relambda f body' =
  match f with
  | TLocated (loc, inner) -> TLocated (loc, relambda inner body')
  | Lambda (n, _) -> Lambda (n, body')
  | _ -> f (* unreachable: only called on lambdas *)

(** Bottom-up traversal threading the beta-redex environment of
    [typeof_env]: entering a [Lambda] drops the bound name
    (shadowing), while the body of a single-argument beta redex is
    traversed with the parameter bound when the argument has a known
    type. Case branches binding both components of a known pair are
    traversed with the components bound (see [map_case_branch]).
    Physical identity is preserved when nothing changes. No
    catch-all: the compiler enforces that new constructors are
    handled. *)
let rec map_with_env env try_node term =
  let rebuilt =
    match term with
    | TLocated (loc, inner) ->
        let inner' = map_with_env env try_node inner in
        if inner' == inner then term else TLocated (loc, inner')
    | Apply (f, x) -> (
        let x' = map_with_env env try_node x in
        match strip_outer_loc f with
        | _, Lambda ((Name _ as pn), body) ->
            (* Beta redex: the body sees the parameter bound when the
               argument has a known type. The binding is keyed by the
               complete name (text and unique): a different variable
               that merely shares the display text must not inherit
               the type. The body is traversed directly — going
               through the [Lambda] case below would drop the
               just-bound name. Wrappers around the lambda are
               preserved on rebuild. *)
            let env_body =
              match typeof_env env x with
              | Some t -> (pn, t) :: remove_name pn env
              | None -> remove_name pn env
            in
            let body' = map_with_env env_body try_node body in
            let f' =
              if body' == body then f else relambda f body'
            in
            if f' == f && x' == x then term else Apply (f', x')
        | _ ->
            let f' = map_with_env env try_node f in
            if f' == f && x' == x then term else Apply (f', x'))
    | Lambda (n, body) ->
        (* Drop every entry for the exact bound name: same-text
           variables with different uniques stay bound, while a
           shadowing binder hides all earlier type information for
           its own identity. ([remove_name] on a [DeBruijn] binder
           finds no such key, as before.) *)
        let env' = remove_name n env in
        let body' = map_with_env env' try_node body in
        if body' == body then term else Lambda (n, body')
    | Delay t ->
        let t' = map_with_env env try_node t in
        if t' == t then term else Delay t'
    | Force t ->
        let t' = map_with_env env try_node t in
        if t' == t then term else Force t'
    | Case (c, bs) ->
        let c' = map_with_env env try_node c in
        let bs' = List.map (map_case_branch env c' try_node) bs in
        if c' == c && List.for_all2 ( == ) bs' bs then term
        else Case (c', bs')
    | (Var _ | Constant _ | Error | Builtin _) as leaf -> leaf
  in
  match try_node env rebuilt with Some r -> r | None -> rebuilt

(* Traverse one case branch with pair-component binders bound: a
   branch [(lam a (lam b BODY))] over a scrutinee of known [Pair]
   type is traversed as [BODY] under [a]/[b] at their component
   types — the case cannot fail there, so the binders hold the
   actual components below. Without this bypass (the [Lambda] arm
   above would drop the just-bound names before reaching the body,
   exactly as it must for ordinary lambdas), a case introduced by
   [pair_destructure_to_case] (whose nested redex argument becomes
   [Var b]) would hide the component types the
   [nulltest_to_list_case] pass needs, re-blocking the list rewrite
   the pair change unblocked. Anything else goes through
   [map_with_env] unchanged. The lambdas and wrappers around a
   rewritten body are rebuilt (preserving physical identity when
   nothing changes) and [try_node] is applied at each level exactly
   as [map_with_env] would apply it. *)
and map_case_branch env scrut try_node branch =
  let _, bare = strip_outer_loc branch in
  match bare with
  | Lambda ((Name _ as an), rest) -> (
      match strip_outer_loc rest with
      | _, Lambda ((Name _ as bn), inner) -> (
          match typeof_env env scrut with
          | Some (SPair (ta, tb)) ->
              (* Component binders are complete names: same-text
                 variables with different uniques stay distinct, while
                 identical binders shadow sequentially — the second
                 component replaces the first, so no hidden duplicate
                 survives for a later binder to expose. *)
              let env_a = (an, ta) :: remove_name an env in
              let env' = (bn, tb) :: remove_name bn env_a in
              let inner' = map_with_env env' try_node inner in
              let rest' =
                if inner' == inner then rest else relambda rest inner'
              in
              let rest'' =
                match try_node env' rest' with
                | Some r -> r
                | None -> rest'
              in
              let rebuilt =
                if rest'' == rest then branch else relambda branch rest''
              in
              (match try_node env rebuilt with
              | Some r -> r
              | None -> rebuilt)
          | _ -> map_with_env env try_node branch)
      | _ -> map_with_env env try_node branch)
  | _ -> map_with_env env try_node branch

(** A condition known to evaluate to a Bool: bool constants and
    saturated Bool-returning builtin applications as before, plus
    variables bound (through beta redexes) to known-Bool expressions.
    Anything else (notably a variable of unknown type or an Integer)
    must not be rewritten: case on a non-Bool scrutinee picks a branch
    where ifThenElse fails. *)
let is_known_bool_condition env term = typeof_env env term = Some SBool

(** Try the ifThenElse -> case rewrite at one node:
    [[(force (builtin ifThenElse)) c t e]] (possibly under an outer
    force) becomes [(case c e t)] (under the same outer force; False
    branch first). The outer force is kept verbatim: forcing the case
    result behaves exactly like forcing the ifThenElse result because
    both yield the same chosen-branch value. *)
let try_ifthenelse_to_case env node =
  let outer_loc, bare = strip_outer_loc node in
  let has_outer_force, app =
    match bare with Force t -> (true, t) | t -> (false, t)
  in
  match apply_spine app with
  | head, [ c; t; e ]
    when is_ifthenelse_head head && is_known_bool_condition env c
         && is_safe_case_branch t && is_safe_case_branch e ->
      let body = Case (c, [ e; t ]) in
      let body = if has_outer_force then Force body else body in
      Some (with_outer_loc outer_loc body)
  | _ -> None

(** Bottom-up with the beta-redex environment (see [map_with_env]):
    children first (so nested ifThenElses rewrite too — rewriting an
    inner one cannot break an outer one's conditions), then try this
    node. *)
let ifthenelse_to_case term = map_with_env [] try_ifthenelse_to_case term

(** Head of a tailList application: exactly [(force (builtin
    tailList))] (the generated shape), looking through [TLocated]
    wrappers. Bare [(builtin tailList)] heads fail for their missing
    type instantiation while the rewritten dropList chain would
    succeed — so they must not be rewritten. *)
let is_taillist_head term =
  match forced_builtin_head term with Some (b, 1) -> b = TailList | _ -> false

(** Count directly nested tailList applications: [k] links on one
    argument [x], looking through [TLocated] wrappers. The innermost
    argument keeps its wrappers untouched. *)
let rec collect_taillist_chain k term =
  match snd (strip_outer_loc term) with
  | Apply (head, arg) when is_taillist_head head ->
      collect_taillist_chain (k + 1) arg
  | _ -> (k, term)

(** Top-down: try this node first, so a chain of length k >= 3 becomes
    exactly one dropList plus the failure-preserving final tailList
    (bottom-up would rewrite an inner triple first and leave a longer
    chain than necessary). On success the kept argument is rewritten
    recursively; otherwise the children are. *)
let rec taillist_chain_to_droplist term =
  let outer_loc, _ = strip_outer_loc term in
  let k, x = collect_taillist_chain 0 term in
  if k >= 3 then
    (* [tailList (dropList (k-1) x)]: dropList never fails, so the kept
       tailList fails on a list shorter than k exactly as the chain did
       (dropList alone would return [] and could turn a reject into an
       accept). *)
    let x' = taillist_chain_to_droplist x in
    let count = Constant (Integer (Z.of_int (k - 1))) in
    let drop =
      Apply (Apply (Force (Builtin DropList), count), x')
    in
    with_outer_loc outer_loc (Apply (Force (Builtin TailList), drop))
  else map_opt_children taillist_chain_to_droplist term

(** A [fstPair]/[sndPair] application on the exact variable [target]:
    exactly two forces (the generated shape — under- or over-forced
    heads fail in pluc while the rewritten case could succeed, so they
    must not be rewritten) applied to [target]: [Some (is_fst,
    outer_loc)]. The comparison is on the complete name: a different
    variable that merely shares the display text is never the target's
    projection. *)
let proj_on_var target term =
  let outer_loc, bare = strip_outer_loc term in
  match bare with
  | Apply (head, arg) -> (
      let is_fst =
        match forced_builtin_head head with
        | Some (FstPair, 2) -> Some true
        | Some (SndPair, 2) -> Some false
        | _ -> None
      in
      match is_fst with
      | None -> None
      | Some is_fst -> (
          match strip_outer_loc arg with
          | _, Var name when name = target -> Some (is_fst, outer_loc)
          | _ -> None))
  | _ -> None

(** Count the [fstPair]/[sndPair] projections of the unshadowed
    variable [target] at positions that run unconditionally whenever
    [body] runs: under [Apply] (function and argument both evaluate),
    [Force], and case scrutinees — but NOT inside a branch of a
    [Case], a [Delay], or a [Lambda] body, each of which may not run.
    A projection hoisted to the binder would run on paths that never
    ran it there, so only unconditional positions count toward the
    threshold (conditional ones are still replaced once the case
    exists — they can only get cheaper). Shadowing stops only at a
    lambda binding that exact name; a [DeBruijn] binder (never equal
    to a [Name] target) keeps [shadowed] but still may not run. *)
let rec count_uncond_projs target shadowed guaranteed term =
  (match proj_on_var target term with
  | Some _ when (not shadowed) && guaranteed -> 1
  | _ -> 0)
  +
  match strip_outer_loc term with
  | _, Apply (f, x) ->
      count_uncond_projs target shadowed guaranteed f
      + count_uncond_projs target shadowed guaranteed x
  | _, Lambda (n, body) ->
      count_uncond_projs target (shadowed || n = target) false body
  | _, Delay t -> count_uncond_projs target shadowed false t
  | _, Force t -> count_uncond_projs target shadowed guaranteed t
  | _, Case (c, bs) ->
      count_uncond_projs target shadowed guaranteed c
      + List.fold_left
          (fun acc b -> acc + count_uncond_projs target shadowed false b)
          0 bs
  | _ -> 0

(** Count every [fstPair]/[sndPair] projection of the unshadowed
    [target] at any position (the conditional-position counterpart of
    [count_uncond_projs]). *)
let rec count_all_projs target shadowed term =
  (match proj_on_var target term with Some _ when not shadowed -> 1 | _ -> 0)
  +
  match strip_outer_loc term with
  | _, Apply (f, x) ->
      count_all_projs target shadowed f + count_all_projs target shadowed x
  | _, Lambda (n, body) ->
      count_all_projs target (shadowed || n = target) body
  | _, Delay t -> count_all_projs target shadowed t
  | _, Force t -> count_all_projs target shadowed t
  | _, Case (c, bs) ->
      count_all_projs target shadowed c
      + List.fold_left
            (fun acc b -> acc + count_all_projs target shadowed b)
            0 bs
  | _ -> 0

(** Reads and projections that substitution must leave alone: a
    [headList]/[tailList] read or [fstPair]/[sndPair] projection that is
    the direct argument of a beta redex [[(lam n BODY) READ]] whose
    binder [n] is otherwise unused in [BODY] (exact name, shadowing
    respected via [is_name_used]). Replacing the read would turn the
    (possibly failing) argument into a total variable, letting
    dead-binding elimination drop the redex — and with it the binder's
    source attribution (gate r23: cabol's REDEEMER declaration span went
    dark this way when its justifying [headList] read became a
    case-bound variable). Leaving the read keeps the base cost at that
    site (no fee rise) and the original failure behavior. Membership is
    by physical identity of the read node, never by structural
    matching. *)
let unused_binder_read_args is_read body =
  let protected = ref [] in
  let rec walk term =
    match strip_outer_loc term with
    | _, Apply (f, arg) -> (
        (match strip_outer_loc f with
        | _, Lambda (n, rb) ->
            if is_read arg && not (is_name_used n rb) then
              protected := arg :: !protected
        | _ -> ());
        walk f;
        walk arg)
    | _, Lambda (_, b) -> walk b
    | _, Delay t -> walk t
    | _, Force t -> walk t
    | _, Case (c, bs) ->
        walk c;
        List.iter walk bs
    | _ -> ()
  in
  walk body;
  !protected

(** Replace every [fstPair]/[sndPair] projection of the unshadowed
    [target] by the case-binder variables [a]/[b], at any position:
    once the binder case has run, [target] IS a pair everywhere below
    it, so a projection that runs cannot fail and equals the
    component. Stops at lambdas rebinding that exact name; replaced
    nodes keep their outer location. The fresh [a]/[b] cannot be
    captured. *)
let rec subst_pair_binders target a b term =
  match strip_outer_loc term with
  | _, Lambda (n, _) when n = target -> term
  | _ -> (
      match proj_on_var target term with
      | Some (is_fst, outer) ->
          with_outer_loc outer (Var (if is_fst then a else b))
      | None -> map_opt_children (subst_pair_binders target a b) term)

(** Try pair destructuring at one beta redex: [[(lam p B) E]] with [E]
    of known [Pair] type becomes [[(lam p (case p (lam a (lam b
    B')))) E]] with every projection of the same unshadowed [p] in
    [B] replaced by [a]/[b], when [B] projects [p] at least twice in
    total (any fst/snd mix) with at least one at an unconditional
    position. The unconditional threshold alone fires nowhere on the
    campaign corpus (every real binder projects exactly once
    unconditionally plus once under a delay: the tag check on [fst] in
    a case scrutinee plus the [(snd p)] field extraction in the taken
    branch); the measured extension admits that shape. One case
    replaces two or more builtin call sites: the script shrinks (each
    call site is two applies, two forces, a builtin and a variable)
    while the whole builtin costs disappear, so the fee falls where a
    single inline case per call site lost on size. The case provably
    replaces at least one always-executed builtin call, and the case
    on a known pair cannot fail while [p] is a variable, so running it
    at the binder moves no failure; conditional projections replaced
    by variables only get cheaper. The scrutinee reuses the binder
    name and the rebuilt redex keeps its outer location; the branch
    binders are fresh, hygienic names. *)
let try_pair_destructure env node =
  let outer_loc, bare = strip_outer_loc node in
  match bare with
  | Apply (f, e) -> (
      match strip_outer_loc f with
      | _, Lambda ((Name _ as pn), body) -> (
          match typeof_env env e with
          | Some (SPair _)
            when count_all_projs pn false body >= 2
                 && count_uncond_projs pn false true body >= 1 ->
              (* No exclusion here: a projection that justifies an
                 otherwise-unused binder is still replaced — the
                 projection builtins are classified total, so
                 dead-binding elimination drops such a redex exactly
                 as it does without this rewrite (no attribution can
                 be lost beyond the base behavior). *)
              let a = fresh_name "pv11_pair_a"
              and b = fresh_name "pv11_pair_b" in
              let body' = subst_pair_binders pn a b body in
              let branch = Lambda (a, Lambda (b, body')) in
              let f' = relambda f (Case (Var pn, [ branch ])) in
              Some (with_outer_loc outer_loc (Apply (f', e)))
          | _ -> None)
      | _ -> None)
  | _ -> None

(** Bottom-up with the beta-redex environment (see [map_with_env]):
    children first, so a nested redex destructures before its body is
    counted by an outer one. *)
let pair_destructure_to_case term = map_with_env [] try_pair_destructure term

(** Head of a nullList application: exactly [(force (builtin
    nullList))] (one type variable), looking through [TLocated]
    wrappers. Any other force count fails in pluc while the rewritten
    list case could succeed. *)
let is_nulllist_head term =
  match forced_builtin_head term with
  | Some (b, 1) -> b = NullList
  | _ -> false

(** A [headList]/[tailList] application on the exact variable
    [target] (exactly one force — the generated shape): [Some
    (is_head, outer_loc)]. The comparison is on the complete name. *)
let head_tail_on_var target term =
  let outer_loc, bare = strip_outer_loc term in
  match bare with
  | Apply (head, arg) -> (
      let is_head =
        match forced_builtin_head head with
        | Some (HeadList, 1) -> Some true
        | Some (TailList, 1) -> Some false
        | _ -> None
      in
      match is_head with
      | None -> None
      | Some is_head -> (
          match strip_outer_loc arg with
          | _, Var name when name = target -> Some (is_head, outer_loc)
          | _ -> None))
  | _ -> None

(** Replace every [headList]/[tailList] read of the same unshadowed
    [target] by the cons-binder variables [h]/[t]. Stops at lambdas
    that rebind that exact name; everything else — including under
    [Delay] — is a value position where the calls cannot fail (the
    list is nonempty there and UPLC values are immutable), so
    replacing them by the already-evaluated components changes neither
    the verdict nor the result. Nodes in [excluded] (see
    [unused_binder_read_args]) stay verbatim. The fresh [h]/[t] cannot
    be captured; replaced nodes keep their outer location. *)
let rec subst_list_binders target h t excluded term =
  match strip_outer_loc term with
  | _, Lambda (n, _) when n = target -> term
  | _ -> (
      match head_tail_on_var target term with
      | Some _ when List.memq term excluded -> term
      | Some (is_head, outer) ->
          with_outer_loc outer (Var (if is_head then h else t))
      | None ->
          map_opt_children (subst_list_binders target h t excluded) term)

(** Location of the first replaced [headList]/[tailList] read's
    argument: the read's own outer location stays on the inserted
    [h]/[t] use, but the argument variable's use span would otherwise
    go dark. The caller lights the case scrutinee (the same variable)
    with it when the scrutinee node itself is unlocated, so the
    list-typed variable keeps a source attribution (gate r23:
    cabol's CURRENT_SPENDING_UTXO/v3_maybeDatum names). Returns [None]
    when no non-excluded read exists, otherwise the argument's outer
    location (itself possibly [None]). Explicit traversal order
    (function before argument, scrutinee before branches) so the pick
    is deterministic; stops at lambdas rebinding [target], exactly
    like the substitution. *)
let rec first_read_arg_loc target excluded term =
  match strip_outer_loc term with
  | _, Lambda (n, _) when n = target -> None
  | _ -> (
      match head_tail_on_var target term with
      | Some _ when not (List.memq term excluded) ->
          Some (read_arg_outer target term)
      | _ -> first_read_arg_loc_children target excluded term)

and read_arg_outer target term =
  match strip_outer_loc term with
  | _, Apply (_, arg) -> (
      match strip_outer_loc arg with
      | outer, Var name when name = target -> outer
      | _ -> None)
  | _ -> None

and first_read_arg_loc_children target excluded term =
  match strip_outer_loc term with
  | _, Lambda (n, body) ->
      if n = target then None
      else first_read_arg_loc target excluded body
  | _, Apply (f, x) -> (
      match first_read_arg_loc target excluded f with
      | Some _ as found -> found
      | None -> first_read_arg_loc target excluded x)
  | _, Delay t -> first_read_arg_loc target excluded t
  | _, Force t -> first_read_arg_loc target excluded t
  | _, Case (c, bs) -> (
      match first_read_arg_loc target excluded c with
      | Some _ as found -> found
      | None ->
          let rec loop = function
            | [] -> None
            | b :: rest -> (
                match first_read_arg_loc target excluded b with
                | Some _ as found -> found
                | None -> loop rest)
          in
          loop bs)
  | _ -> None

(** Try the nullList-test rewrite at one node: a [Bool] case on
    [[(force (builtin nullList)) xs]] (the shape the PV11 pass produces
    from [ifThenElse]; an outer force is preserved) with [xs] a
    variable of known [List] type becomes a list case on [xs]. Branch 0
    is the [False] branch — the nonempty one, since [nullList] returns
    [False] there — and becomes [(lam h (lam t BODY))] with the
    [headList]/[tailList] reads replaced; the empty branch stays
    untouched. No evaluation moves: both sides evaluate [xs] first and
    select the same branch; the replaced reads cannot fail on the
    nonempty list. *)
let try_nulltest_to_list env node =
  let outer_loc, bare = strip_outer_loc node in
  let has_outer_force, app =
    match bare with Force t -> (true, t) | t -> (false, t)
  in
  match strip_outer_loc app with
  | _, Case (null_app, [ nonempty; empty ]) -> (
      match apply_spine null_app with
      | head, [ var_node ] when is_nulllist_head head -> (
          match strip_outer_loc var_node with
          | _, Var xn -> (
              match typeof_env env var_node with
              | Some (SList _) ->
                  let h = fresh_name "pv11_list_h"
                  and t = fresh_name "pv11_list_t" in
                  let excluded =
                    unused_binder_read_args
                      (fun arg -> head_tail_on_var xn arg <> None)
                      nonempty
                  in
                  let carried = first_read_arg_loc xn excluded nonempty in
                  if excluded <> [] && carried = None then None
                  else
                    let nonempty' =
                      subst_list_binders xn h t excluded nonempty
                    in
                    let cons_branch = Lambda (h, Lambda (t, nonempty')) in
                    (* The scrutinee reuses the null-test argument node,
                       so its location survives; when that node is
                       unlocated (generated), light it instead with the
                       first replaced read's argument location — the
                       same variable — so no source occurrence loses
                       all its map entries. Never trades one located
                       span for another. *)
                    let scrut =
                      match strip_outer_loc var_node with
                      | None, _ -> (
                          match carried with
                          | None | Some None -> var_node
                          | Some (Some _ as outer) ->
                              with_outer_loc outer (Var xn))
                      | _ -> var_node
                    in
                    let body = Case (scrut, [ cons_branch; empty ]) in
                    let body =
                      if has_outer_force then Force body else body
                    in
                    Some (with_outer_loc outer_loc body)
              | _ -> None)
          | _ -> None)
      | _ -> None)
  | _ -> None

(** Bottom-up with the beta-redex environment (see [map_with_env]). *)
let nulltest_to_list_case term = map_with_env [] try_nulltest_to_list term

(** O3-only size-driven code factoring (runs last, after CSE and
    [share_forced_builtins]).

    Repeated alpha-equivalent subtrees (bound variables up to renaming,
    free variables by complete name identity, [TLocated] transparent) are
    abstracted into one shared definition applied at each occurrence
    site: [f = (lam p1 ... (lam pn t'))] bound once just inside the
    forced-builtin prelude, every occurrence replaced by [[f v1 ... vn]]
    with the occurrence's own variables (a closed body takes one dummy
    unit parameter, so the shared definition is always a value and the
    let never evaluates it eagerly).

    Soundness: unlike CSE (which hoists evaluation to the outermost
    scope and must decline non-total candidates), factoring evaluates
    the replacement exactly where the occurrence was — each call site
    keeps its position under [Delay], [Lambda] or case branches, so
    laziness is preserved and an unselected failing branch stays
    unevaluated. The call arguments are variables (values: cannot fail
    or diverge), so evaluation then proceeds into [t] with the same
    bindings: same result, same failure, same evaluation count (each
    occurrence evaluated exactly as often as before — no sharing
    across sites). Laziness is bit-for-bit because [Delay]- and
    [Lambda]-headed subterms are never candidates: replacing a thunk
    or closure occurrence by a strict call would move evaluation from
    lazy to eager (the real evaluator applies strict arguments
    eagerly while the instrumented reference carries unselected
    branch arguments lazily — same verdict, since the call prefix of
    betas over values cannot fail, but the cost tracer would go
    inexact). Inner bodies stay candidates on their own, so the call
    always lands exactly where the strict-headed candidate was.
    Hygiene is by construction: [f] and the [pi] are globally fresh
    ([fresh_name]), so no binder in the program can shadow them and
    the definition's name cannot be captured; every comparison and
    substitution in this pass is on complete names (text and unique),
    so same-text binders with different uniques never conflate (a
    text-only comparison here once turned failures into successes). A
    candidate whose body binds one of the chosen parameter names is
    declined defensively.

    Profitability uses the flat-bit model of the controller's
    duplicate-byte census tooling (term tag 4 bits; [Var]
    4 bits plus the de Bruijn index as a 7-bit-group natural; [Builtin]
    11 bits; constants by type with the same integer/bytestring shapes;
    [Case] tag plus branch-list spine): abstracting [n] occurrences of
    a [B]-bit body with [k] free variables (at least one parameter: a
    closed body takes a dummy unit) saves [(n-1)*B] bits at a cost of
    one let ([Apply] + [Lambda], 8 bits), parameter lambdas (4 bits
    each) and, per call, the head variable (12 bits) plus one [Apply]
    and one argument per parameter (16 bits each). A candidate is taken
    only when that saving clears a 48-bit margin (about 6 bytes: the
    flat model tracks the measured sizes within ~1 %, and the margin
    absorbs constant/case-shape approximation error). Candidates are
    chosen greedily, largest saving first, and counts are recomputed
    from scratch after each choice, so overlapping candidates resolve
    without double-counting (same-key occurrences can never nest: a
    proper subterm is strictly smaller, hence a different key).

    CEK guard: each call adds [2*(k+1)] machine steps (apply plus beta
    per level, conservative) at 16,000 CPU + 100 memory per step; both
    sides go through the fee formula (script byte 44 lovelace, memory
    0.0577, CPU 0.0000721: one step is about 6.9 lovelace, one byte 44
    — a byte buys about 6.4 steps). Non-recursive occurrences are
    counted once each (validators evaluate each reached site once; the
    48-bit margin covers several re-evaluations, so the bytes win).
    Recursive/re-entered bodies (F1: any lambda applying its binder,
    e.g. through a fixpoint/Z-combinator) are refused outright: a site
    inside a loop body runs many times per syntactic occurrence, so
    the per-site count underestimates dynamic call overhead (observed
    +2.65% on a public loop). A candidate whose added CEK fee exceeds
    its byte saving is declined.

    Source maps: the call keeps the occurrence's outermost location,
    and each argument variable keeps its occurrence-site span when the
    occurrence locates it (the shared body keeps only the first
    occurrence's spans, so without this every other occurrence's
    variable uses would vanish from the map); the map stays valid V3.
    Only [Lambda]/[Apply] nodes are introduced, so the evaluator and
    tracer need no change. *)

(** 7-bit-group natural width from the flat model (one byte minimum). *)
let factor_nat_bits n =
  let bits = ref 8 in
  let m = ref n in
  while !m >= 128 do
    m := !m lsr 7;
    bits := !bits + 8
  done;
  !bits

(** Flat type-tag node count: 1 per base type, list adds 2, pair adds 3. *)
let rec factor_ty_nodes = function
  | TyInteger | TyByteString | TyString | TyUnit | TyBool | TyData -> 1
  | TyList ety -> 2 + factor_ty_nodes ety
  | TyPair (a, b) -> 3 + factor_ty_nodes a + factor_ty_nodes b

(** Flat type width in bits: 5 per node plus 1 (measured vs pluc). *)
let factor_ty_bits ty = (5 * factor_ty_nodes ty) + 1

(** Zigzag for flat integer scalars. *)
let factor_zz v = if Z.sign v >= 0 then Z.shift_left v 1 else Z.sub (Z.shift_left (Z.neg v) 1) Z.one

(** 7-bit LE group count (one byte minimum). *)
let factor_nat_groups x =
  let n = ref 1 in
  let m = ref x in
  while Z.compare !m (Z.of_int 128) >= 0 do
    m := Z.shift_right !m 7;
    incr n
  done;
  !n

(** Compact integer value bits after the form marker, by magnitude
    (mag = v if v >= 0 else -v-1): 9/17/25/33 bits at mag < 64/8192/2^20/2^27.
    Measured vs pluc (see factor-r2 model). Refuses (fails) beyond huge. *)
let factor_compact_int_bits v =
  let mag = if Z.sign v >= 0 then v else Z.sub (Z.neg v) Z.one in
  if Z.compare mag (Z.of_int 64) < 0 then 9
  else if Z.compare mag (Z.of_int 8192) < 0 then 17
  else if Z.compare mag (Z.of_int 1048576) < 0 then 25
  else if Z.compare mag (Z.of_int 134217728) < 0 then 33
  else failwith "factor_compact_int_bits: magnitude too large"

(** CBOR integer length in bytes (PlutusData deterministic encoding). *)
let factor_cbor_int_len v =
  let m = if Z.sign v >= 0 then v else Z.sub (Z.neg v) Z.one in
  if Z.compare m (Z.of_int 24) < 0 then 1
  else if Z.compare m (Z.of_int 256) < 0 then 2
  else if Z.compare m (Z.of_int 65536) < 0 then 3
  else if Z.compare m (Z.of_int 4294967296) < 0 then 5
  else if Z.compare m (Z.of_string "18446744073709551616") < 0 then 9
  else
    let nb = (Z.numbits m + 7) / 8 in
    2 + (1 + nb)

(** CBOR bytestring length in bytes (PlutusData chunked at 64). *)
let factor_cbor_bs_len n =
  if n <= 23 then 1 + n
  else if n <= 64 then 2 + n
  else
    let k = (n + 63) / 64 in
    let r = n mod 64 in
    2 + n + (2 * k) - (if 1 <= r && r <= 23 then 1 else 0)

(** CBOR length in bytes of PlutusData (definite forms with separators). *)
let rec factor_cbor_len = function
  | I v -> factor_cbor_int_len v
  | B b -> factor_cbor_bs_len (Bytes.length b)
  | Map ps ->
      let n = List.length ps in
      let h = if n < 24 then 1 else if n < 256 then 2 else if n < 65536 then 3 else 5 in
      h + List.fold_left (fun acc (a, b) -> acc + factor_cbor_len a + factor_cbor_len b) 0 ps
  | DataList xs ->
      if xs = [] then 1
      else 2 + List.fold_left (fun acc x -> acc + factor_cbor_len x) 0 xs
  | Constr (t, fs) ->
      let taglen =
        if Z.compare t (Z.of_int 7) < 0 then 2
        else if Z.compare t (Z.of_int 128) < 0 then
          let ct = 1280 + (Z.to_int (Z.sub t (Z.of_int 7))) in
          if ct < 256 then 2 else 3
        else 2 + 1 + factor_cbor_int_len t
      in
      if fs = [] then taglen + 1
      else taglen + 2 + List.fold_left (fun acc x -> acc + factor_cbor_len x) 0 fs

(** CBOR total with 0xff separators every 255 content bytes. *)
let factor_cbor_total d =
  let c = factor_cbor_len d in
  if c >= 1 then c + ((c - 1) / 255) else c

(** Flat chunked-blob width in bits for n content bytes (8-bit end mark). *)
let factor_chunks_bits n =
  if n = 0 then 8
  else
    let full, rem = n / 255, n mod 255 in
    (full * (8 + (8 * 255))) + (if rem > 0 then 8 + (8 * rem) else 0) + 8

(** Scalar bare widths (list/pair elements): int groups, bool 1, unit 0. *)
let factor_bare_bits ty v =
  match ty, v with
  | TyInteger, Integer z -> 8 * factor_nat_groups (factor_zz z)
  | TyBool, Bool _ -> 1
  | TyUnit, Unit -> 0
  | _ -> failwith "factor_bare_bits: non-scalar element"

(** Chunked-blob element width (bytestring/string/data). *)
let factor_blob_bits ty v =
  match ty, v with
  | TyData, Data d -> 8 + (8 * factor_cbor_total d) + 8
  | (TyByteString, ByteString b) -> factor_chunks_bits (Bytes.length b)
  | (TyString, String s) -> factor_chunks_bits (String.length s)
  | _ -> failwith "factor_blob_bits: shape mismatch"

(** Pair element-shape markers (measured vs pluc, see factor-r2 model).
    Returns [(m1, m2)] widths in bits for the two separators. *)
let factor_pair_markers pctx s1 s2 =
  let m1 =
    match pctx with
    | `Scalar -> (match s2 with `List -> 8 | `Pair -> 6 | _ -> 2)
    | `List -> (match s2 with `List -> 5 | `Pair -> failwith "pair marker" | _ -> 7)
    | `Nested -> 8
  in
  let m2 =
    match pctx with
    | `Scalar -> (
        match s1 with
        | `Integer | `Unit -> 2
        | `Bool -> 1
        | `List | `Pair -> 6
        | `Chunked -> 8)
    | `List -> 8
    | `Nested -> 8
  in
  (m1, m2)

(** Element shape class for marker selection. *)
let factor_eshape = function
  | TyByteString | TyString | TyData -> `Chunked
  | TyInteger -> `Integer
  | TyBool -> `Bool
  | TyUnit -> `Unit
  | TyList _ -> `List
  | TyPair _ -> `Pair

(** Flat width in bits of a list value (without con tag/ty). *)
let rec factor_list_bits ty vs top =
  match vs with
  | [] -> 0
  | _ ->
      let ety = match ty with TyList e -> e | _ -> failwith "list ty" in
      let total = ref 0 in
      List.iteri
        (fun i e ->
          let first = top && i = 0 in
          let eb =
            match factor_eshape ety with
            | `Chunked -> (if first then 3 else 7) + factor_blob_bits ety e
            | `Pair -> (
                match (ety, e) with
                | TyPair (t1, t2), Pair (_, _, c1, c2) ->
                    factor_pair_bits t1 t2 c1 c2 `List
                | _ -> failwith "pair elem")
            | `List -> (
                match e with
                | List (t, vs) -> factor_list_bits t vs false
                | _ -> failwith "list elem")
            | _ -> factor_bare_bits ety e
          in
          total := !total + 1 + eb)
        vs;
      !total + 1

(** Flat width in bits of a pair value (without con tag/ty). *)
and factor_pair_bits t1 t2 c1 c2 pctx =
  let s1 = factor_eshape t1 in
  let s2 = factor_eshape t2 in
  let m1, m2 = factor_pair_markers pctx s1 s2 in
  let b1 =
    match s1 with
    | `Chunked -> m1 + factor_blob_bits t1 c1
    | `Pair -> (
        match (t1, c1) with
        | TyPair (u1, u2), Pair (_, _, d1, d2) ->
            if pctx <> `Scalar then failwith "pair ctx";
            6 + factor_pair_bits u1 u2 d1 d2 `Nested
        | _ -> failwith "pair elem")
    | `List -> (
        match c1 with
        | List (t, vs) -> factor_list_bits t vs false
        | _ -> failwith "list elem")
    | (`Integer | `Bool | `Unit) -> factor_bare_bits t1 c1
  in
  let b2 =
    match s2 with
    | `Chunked -> m2 + factor_blob_bits t2 c2
    | `Pair -> (
        match (t2, c2) with
        | TyPair (u1, u2), Pair (_, _, d1, d2) ->
            if pctx <> `Scalar then failwith "pair ctx";
            6 + factor_pair_bits u1 u2 d1 d2 `Nested
        | _ -> failwith "pair elem")
    | `List -> (
        match c2 with
        | List (t, vs) -> factor_list_bits t vs false
        | _ -> failwith "list elem")
    | (`Integer | `Bool | `Unit) -> factor_bare_bits t2 c2
  in
  b1 + b2

(** Constant width in bits, following the measured flat model (no Marshal:
    integers use compact widths, structured constants use type-driven
    element widths with separators). Falls back to a conservative small
    size on shapes outside the model so candidates are never inflated. *)
let factor_const_bits = function
  | Integer v -> (
      try 8 + factor_compact_int_bits v
      with Failure _ -> 10 + (8 * factor_nat_groups (factor_zz v)))
  | ByteString b -> 4 + factor_ty_bits TyByteString + 6 + factor_chunks_bits (Bytes.length b)
  | String s -> 4 + factor_ty_bits TyString + 6 + factor_chunks_bits (String.length s)
  | Bool _ -> 4 + factor_ty_bits TyBool + 1
  | Unit -> 4 + factor_ty_bits TyUnit
  | Data d -> (
      try 4 + factor_ty_bits TyData + 6 + 8 + (8 * factor_cbor_total d) + 8
      with Failure _ -> 32)
  | List (ty, cs) -> (
      try 4 + factor_ty_bits (TyList ty) + factor_list_bits (TyList ty) cs true
      with Failure _ -> 32)
  | Pair (t1, t2, c1, c2) -> (
      try 4 + factor_ty_bits (TyPair (t1, t2)) + factor_pair_bits t1 t2 c1 c2 `Scalar
      with Failure _ -> 32)

(** Estimated flat width in bits of a term. Bound variables use their
    de Bruijn depth (free variables count 12 bits: tag plus one index
    byte); this is an estimator for profitability ranking, not the
    encoder. *)
let factor_flat_bits term =
  let rec go env = function
    | TLocated (_, t) -> go env t
    | Var (DeBruijn i) -> 4 + factor_nat_bits i
    | Var (Name _ as name) -> (
        match index_of name env 0 with
        | Some d -> 4 + factor_nat_bits d
        | None -> 12)
    | Lambda (name, body) -> 4 + go (name :: env) body
    | Apply (f, x) -> 4 + go env f + go env x
    | Delay t -> 4 + go env t
    | Force t -> 4 + go env t
    | Constant c -> factor_const_bits c
    | Builtin _ -> 11
    | Error -> 4
    | Case (scrutinee, branches) ->
        let branch_bits =
          List.fold_left (fun acc b -> acc + go env b) 0 branches
        in
        5 + List.length branches + go env scrutinee + branch_bits
  and index_of name env depth =
    match env with
    | [] -> None
    | binder :: rest ->
        if binder = name then Some depth else index_of name rest (depth + 1)
  in
  go [] term

(** Minimum subtree width for a factoring candidate (8 bytes: the same
    floor the duplicate-byte census uses). *)
let min_factor_bits = 64

(** Saving margin in bits (about 6 bytes): the flat model tracks
    measured sizes within ~1 %, and the margin absorbs the
    constant/case-shape approximation error plus several
    re-evaluations of the added CEK steps. *)
let factor_margin_bits = 48

(** Fee prices from the pinned protocol parameters (see
    scripts/cost/fee.py): one script byte 44 lovelace, one CEK step
    16,000 CPU + 100 memory. *)
let factor_lovelace_per_byte = 44.0

let factor_lovelace_per_cek_step =
  (16000.0 *. 0.0000721) +. (100.0 *. 0.0577)

(** Machine steps added per call of a [k]-parameter shared definition
    (one apply plus one beta per level, conservative). *)
let factor_steps_per_call params = 2 * (params + 1)

(** A forced-builtin prelude definition: [(force (builtin b))], possibly
    doubly forced, looking through locations. *)
let is_factor_prelude_defn term =
  match strip_outer_loc term with
  | _, Force (Builtin _) -> true
  | _, Force t -> (match view t with Force (Builtin _) -> true | _ -> false)
  | _ -> false

(** Peel the outermost forced-builtin prelude lets, outermost first.
    [share_forced_builtins] wraps them last before this pass, so they
    sit outermost; the shared definitions go just inside them, where
    the prelude names are still in scope. *)
let split_factor_prelude term =
  let rec go acc term =
    match strip_outer_loc term with
    | _, Apply (Lambda (name, body), defn) when is_factor_prelude_defn defn ->
        go ((name, defn) :: acc) body
    | _ -> (List.rev acc, term)
  in
  go [] term

let wrap_factor_prelude prelude core =
  List.fold_left
    (fun acc (name, defn) -> Apply (Lambda (name, acc), defn))
    core (List.rev prelude)

(** Trivial leaves never pay back a let-binding. *)
let is_factor_trivial term =
  match view term with
  | Var _ | Constant _ | Builtin _ | Error -> true
  | _ -> false

(** Lazy-headed subterms are never candidates (see the soundness note
    above): abstracting a [Delay] or [Lambda] occurrence would replace
    a thunk or closure by a strict call. Their children are still
    walked, so inner bodies stay candidates on their own. *)
let is_factor_lazy_head term =
  match view term with Delay _ | Lambda _ -> true | _ -> false

(** Binders occurring anywhere in a term (complete names). *)
let factor_binders term =
  let found = ref ExactNameSet.empty in
  let rec walk = function
    | TLocated (_, t) -> walk t
    | Lambda (name, body) ->
        found := ExactNameSet.add name !found;
        walk body
    | Apply (f, x) ->
        walk f;
        walk x
    | Delay t -> walk t
    | Force t -> walk t
    | Case (scrutinee, branches) ->
        walk scrutinee;
        List.iter walk branches
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk term;
  !found

(** True if [body] applies its binder [name] (direct self-call): the
    lambda can re-enter its body, so factored calls inside would pay
    per-iteration overhead (F1 hot-loop). Conservative: any function
    position use counts, including through Z-combinator fixpoints. *)
let rec factor_self_call name = function
  | TLocated (_, t) -> factor_self_call name t
  | Apply (f, x) -> (
      match view f with
      | Var n when n = name -> true
      | _ -> factor_self_call name f || factor_self_call name x)
  | Lambda (n, body) ->
      if n = name then false else factor_self_call name body
  | Delay t -> factor_self_call name t
  | Force t -> factor_self_call name t
  | Case (s, bs) ->
      factor_self_call name s || List.exists (factor_self_call name) bs
  | Var _ | Constant _ | Builtin _ | Error -> false

(** Best profitable factoring candidate in [core]: the normalized key,
    its first occurrence, occurrence count, parameter count and
    estimated bit saving. Candidates with locally-bound free variables
    are fine — those variables become parameters — except the prelude
    names, which the shared definition sees directly. Shadowed-prelude
    uses (F3) are refused; recursive-body occurrences (F1) need a
    proven execution bound covering the added fee (round 3). *)
(** F1 precise recursion detection and the fee-bound rule (round 3).

    The round-2 guard treated every lambda whose body applies its own
    binder as recursive. That misfires on one-shot shared helpers: the
    compilers wrap whole validator sections in [let Z = ARG in BODY]
    where [BODY] instantiates [Z] at a few sites ([(lam Z BODY) ARG]
    with two or three [(Z h)] uses). Each site evaluates [ARG]'s value
    once, so the per-site call count is exact and no repetition
    multiplier applies. Real re-entry needs the closure to be applied
    more than once: self-application ([N ... N ...]), a closure passed
    to a fixpoint combinator (it is an argument, not a let-bound
    function), or an escaping binder.

    A lambda [(lam N B)] is therefore RECURSIVE only on re-entry
    evidence: self-application ([N ...] with [N] free in an argument),
    an escaping [lam] position (passed as a value, e.g. to a
    fixpoint combinator), a repeated binding, a recursive knot through
    the bound value, a non-head use of a function-valued binding, or
    — iterated to a fixpoint — a [(N ...)] head-use inside a recursive
    body (re-applying the bound value per iteration). Plain data flow
    (contexts, datums, lists passed as arguments) is not re-entry, so
    nested parameters, lazy bodies, top-level and branch lambdas stay
    out. Anything else counts as RECURSIVE, which is the sound
    direction: an unknown shape keeps the old refusal. Entry
    multiplicities are tracked only for one-shot-shaped binders (one
    direct let-binding, heads-only uses, clean bound value); anything
    else poisons to unknown, as do unknown bounds and overflow.

    Candidates with occurrences inside recursive bodies are factored
    only when a conservative execution bound proves the full added fee
    is covered (review F1):
      bytes_saved * 44 >= added_steps * lovelace_per_cek_step,
    where added_steps cover every occurrence with its loop-multiplicity
    (the product of the enclosing loops' BOUNDs, 1 outside loops) plus
    the definition binding. BOUND comes from one of: a static counter
    bound (PERFORM VARYING shape with constant limit, initial value and
    unit step, all visible), or, for loops walking ledger lists, a
    protocol-derived maximum from the pinned maxTxSize (16384) over the
    minimal encoded size of one element (see [factor_ledger_list_bound]).
    Unknown bound: refuse. *)

(** Lovelace per CEK step: 16,000 CPU at 0.0000721 plus 100 memory at
    0.0577 (the pinned prices behind [factor_lovelace_per_cek_step];
    the review writes 6.9, the exact 6.9236 is the conservative pick). *)
let factor_lovelace_per_cek_step_exact =
  (16000.0 *. 0.0000721) +. (100.0 *. 0.0577)

(** Machine steps for the shared definition's own binding (one apply
    plus one beta per parameter level, as for one call: conservative). *)
let factor_defn_binding_steps params = 2 * (params + 1)

(** Pinned maxTxSize (protocol-parameters.json behind scripts/cost):
    every transaction the ledger accepts is at most this many bytes, so
    every ledger list a validator can observe is bounded by it. *)
let factor_max_tx_size = 16384

(** Minimal CBOR size of one ledger-list element (definite-length
    encoding, the only form consensus accepts), hence the protocol
    maximum element count [factor_max_tx_size / min_size]:
    - signatories: 28-byte key hashes as bytes(28): 2-byte head + 28.
    - inputs: [txId, idx]: bytes(32) is 2 + 32, small index 1,
      pair array 1 + 1 length: 37 total.
    - outputs: [address, value, ...]: enterprise address 1 + 28 is 30
      with its head, [coin] at least 1 + 1 + 1, outer array 2: 41.
    - mint: {policy: {name: amount}}: bytes(28) is 30, empty name 1,
      small amount 1, maps 2 + 2: 36.
    - withdrawals: {rewardAccount: amount}: bytes(29) is 31, amount 1,
      map 2: 34.
    Unknown/other lists (datum/redeemer content, computed lists) get
    [factor_max_tx_size] itself: a 1-byte minimum element, which
    refuses every realistic candidate (the sound fallback). *)
type factor_ledger_list =
  [ `Signatories | `Inputs | `Outputs | `Mint | `Withdrawals | `Unknown ]

let factor_ledger_list_bound = function
  | `Signatories -> factor_max_tx_size / 30 (* 546 *)
  | `Inputs -> factor_max_tx_size / 37 (* 442 *)
  | `Outputs -> factor_max_tx_size / 41 (* 399 *)
  | `Mint -> factor_max_tx_size / 36 (* 455 *)
  | `Withdrawals -> factor_max_tx_size / 34 (* 481 *)
  | `Unknown -> factor_max_tx_size (* 16384: refuses everything *)

(** True if [sub] occurs in [s] (empty [sub] never matches). *)
let factor_has_substring s sub =
  let ls = String.length s and lsub = String.length sub in
  lsub > 0
  &&
  let rec go i =
    if i + lsub > ls then false
    else if String.sub s i lsub = sub then true
    else go (i + 1)
  in
  go 0

(** Classify the list a loop walks from the frontend vocabulary in the
    loop's names. Compiler-emitted names hex-escape the frontend words
    ([signer] is [x73x69x67x6ex65x72] in the raw name string), so both
    spellings are matched; [contains]-style helpers stay [`Unknown]
    (their callers' lists decide, and one-shot wrappers need no bound).
    Unmatched: [`Unknown] (sound: refuses). *)
let factor_list_kind_of_names names =
  let has (plain, esc) =
    List.exists
      (fun nm ->
        let nm = String.lowercase_ascii nm in
        factor_has_substring nm plain || factor_has_substring nm esc)
      names
  in
  if has ("signer", "x73x69x67x6ex65x72") then `Signatories
  else if has ("withdraw", "x77x69x74x68x64x72x61x77") then `Withdrawals
  else if has ("mint", "x6dx69x6ex74") then `Mint
  else if has ("input", "x69x6ex70x75x74") then `Inputs
  else if has ("output", "x6fx75x74x70x75x74") || has ("paid", "x70x61x69x64") then `Outputs
  else `Unknown

(** One binder's structural facts: [lam] node count, bound values for
    direct let-bindings ([(lam N _) A] gives [A]), head uses [(N ...)]
    versus all other (non-binder) occurrences, self-application
    ([N ...] with [N] free in an argument: the closure re-applied
    through its name), and whether the [lam] node sits in a value
    (escaping) position — an application argument or anywhere but a
    function child, body, delay/force, case branch, or the root. *)
type factor_binder_facts = {
  lam_count : int;
  let_values : term list;
  heads : int;
  others : int;
  self_app : bool;
  escapes : bool;
  (* For an escaping [lam] that sits directly as an application
     argument: the spine-head variable of the enclosing call, if any
     (the callee the closure is handed to), and the argument index of
     this [lam] in the call spine (to align it with the callee's
     parameters). *)
  escape_callee : name option;
  escape_arg : int option;
}

let empty_binder_facts =
  {
    lam_count = 0;
    let_values = [];
    heads = 0;
    others = 0;
    self_app = false;
    escapes = false;
    escape_callee = None;
    escape_arg = None;
  }

(** Application spine: head with all arguments ([[f a] b] gives
    [(f, [a; b])]), looking through locations. *)
let rec factor_app_spine = function
  | TLocated (_, t) -> factor_app_spine t
  | Apply (f, x) ->
      let head, args = factor_app_spine f in
      (head, args @ [x])
  | t -> (t, [])

(** Collect [factor_binder_facts] for every exact name bound by a [lam]
    in the term. [TLocated] is transparent everywhere. *)
let factor_collect_binders core =
  let table = ref [] in
  let find n =
    match List.assoc_opt n !table with
    | Some facts -> facts
    | None -> empty_binder_facts
  in
  let update n facts = table := (n, facts) :: List.remove_assoc n !table in
  (* First pass: [lam] nodes (counts, let-bound values, positions). The
     [parent] descriptor tells whether this [lam] is a safe
     (non-escaping) child: function child of an application (a direct
     let-binding, carrying the bound value), a body (of a lambda,
     delay, force, case branch, or the root). An [Arg] argument that is
     itself a [lam] records the call's spine-head variable (its
     callee), used to tell loop-driving fixpoints from one-shot
     wrappers. *)
  let rec walk parent = function
    | TLocated (_, t) -> walk parent t
    | Lambda (name, body) ->
        let facts = find name in
        let facts = { facts with lam_count = facts.lam_count + 1 } in
        let facts =
          match parent with
          | `Let value ->
              { facts with let_values = value :: facts.let_values }
          | `Arg (callee, arg) ->
              { facts with escapes = true; escape_callee = callee; escape_arg = arg }
          | `Other -> { facts with escapes = true }
          | `Safe -> facts
        in
        update name facts;
        walk `Safe body
    | Apply (f, x) -> (
        match view f with
        | Lambda _ ->
            (* Direct let-binding: the bound value is not escaping
               into a call (its dynamics follow the bound name's
               uses); only true call arguments escape. *)
            walk (`Let x) f;
            walk `Safe x
        | _ ->
            walk `Safe f;
            let head, fargs = factor_app_spine f in
            let callee = match view head with Var n -> Some n | _ -> None in
            walk (`Arg (callee, Some (List.length fargs))) x)
    | Delay t -> walk `Safe t
    | Force t -> walk `Safe t
    | Case (scrutinee, branches) ->
        walk `Other scrutinee;
        List.iter (walk `Safe) branches
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  (* Second pass: uses. Binder atoms are skipped (the [name] in [lam]
     is never visited); free names are ignored (only bound names are
     classified). A use is a head ([(N ...)]), a self-application
     argument ([N ...] with [N] free in an argument, which re-applies
     the closure through its name), or anything else (escaping). *)
  let bump n f =
    match List.assoc_opt n !table with
    | None -> ()
    | Some facts -> update n (f facts)
  in
  let rec uses = function
    | TLocated (_, t) -> uses t
    | Lambda (_, body) -> uses body
    | Apply (f, x) -> (
        (match view f with Var n -> bump n (fun facts -> { facts with heads = facts.heads + 1 }) | _ -> uses f);
        uses x)
    | Delay t -> uses t
    | Force t -> uses t
    | Case (scrutinee, branches) ->
        uses scrutinee;
        List.iter uses branches
    | Var n -> bump n (fun facts -> { facts with others = facts.others + 1 })
    | Constant _ | Builtin _ | Error -> ()
  in
  (* Third pass: self-applications. For [(N ...)] with [N] occurring
     free in an argument *inside the closure bound to [N]*, the closure
     is re-applied through its name (a cyclic re-entry path). Uses in
     the rest of the program — including sequential calls nested in
     CPS continuations, where an outer call's continuation mentions
     [N] again — are bounded static repetition: the finite term runs
     each site once. Only a cycle through the bound value (or a
     fixpoint, caught by [escapes]/use-in-recursion) re-enters
     unboundedly. (A cheap mention check: no sets built.) *)
  let rec mentions n = function
    | TLocated (_, t) -> mentions n t
    | Lambda (m, body) -> m <> n && mentions n body
    | Apply (f, x) -> mentions n f || mentions n x
    | Delay t -> mentions n t
    | Force t -> mentions n t
    | Case (s, bs) -> mentions n s || List.exists (mentions n) bs
    | Var m -> m = n
    | Constant _ | Builtin _ | Error -> false
  in
  let rec selfs_in_value n = function
    | TLocated (_, t) -> selfs_in_value n t
    | Lambda (_, body) -> selfs_in_value n body
    | Apply _ as app ->
        let head, args = factor_app_spine app in
        (match head with
        | Var m when m = n ->
            if List.exists (mentions n) args then
              bump n (fun facts -> { facts with self_app = true })
        | _ -> ());
        List.iter (selfs_in_value n) (head :: args)
    | Delay t -> selfs_in_value n t
    | Force t -> selfs_in_value n t
    | Case (scrutinee, branches) ->
        selfs_in_value n scrutinee;
        List.iter (selfs_in_value n) branches
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk `Safe core;
  uses core;
  List.iter
    (fun (n, f) -> List.iter (selfs_in_value n) f.let_values)
    !table;
  !table

(** One-shot shaped: the only [lam] binding the name, a direct
    let-binding, heads-only uses, clean bound value. Only these have
    trackable entries; anything else that ends up recursive refuses
    (unknown entries). *)
let factor_one_shot_shaped = function
  | name, { lam_count = 1; let_values = [value]; heads = _; others = 0; self_app = _; escapes = _; escape_callee = _; escape_arg = _ } ->
      not (ExactNameSet.mem name (free_name_set value))
  | _ -> false

(** Data shaped: a single direct let-binding whose value is not a
    function and is never applied (heads-free), with a closure-free
    bound value. Data evaluates exactly once per binding evaluation —
    uses as arguments cannot re-execute it — so its entry multiplicity
    is one regardless of the use count. The closure-free requirement
    is load-bearing: an embedded closure could escape through the
    data use and be applied an untracked number of times downstream.
    (This is the entry-level counterpart of the structural rule that
    only function-valued bindings re-enter.) *)
let factor_value_has_lambda value =
  let found = ref false in
  let rec walk term =
    if not !found then
      match view term with
      | Lambda _ -> found := true
      | Apply (f, x) ->
          walk f;
          walk x
      | Delay t -> walk t
      | Force t -> walk t
      | Case (scrutinee, branches) ->
          walk scrutinee;
          List.iter walk branches
      | Var _ | Constant _ | Builtin _ | Error -> ()
      | TLocated _ -> ()
  in
  walk value;
  !found

let factor_data_shaped = function
  | ( name,
      {
        lam_count = 1;
        let_values = [value];
        heads = 0;
        others = _;
        self_app = false;
        escapes = false;
        escape_callee = _;
        escape_arg = _;
      } ) ->
      (match view value with
      | Lambda _ -> false
      | _ ->
          (not (ExactNameSet.mem name (free_name_set value)))
          && not (factor_value_has_lambda value))
  | _ -> false

(** Structurally recursive seeds (escaping positions are handled
    separately by [factor_escaping_recursive], since linear
    continuations need the current recursive set): self-application
    through the name within its own bound value (a cyclic re-entry
    path — sequential calls in the rest of the program stay out even
    when CPS continuations nest them), a repeated binding (uses cannot
    resolve to one binder), a recursive knot through the bound value,
    or a non-head use of a function-valued binding (applying it
    elsewhere re-executes its body an untracked number of times).
    Plain data flow (a datum, context, or list passed as an argument)
    is not re-entry: only a binding whose value is a lambda can be
    applied. *)
let factor_structurally_recursive facts =
  let function_valued = function
    | { let_values = [value]; _ } -> (
        match view value with Lambda _ -> true | _ -> false)
    | _ -> false
  in
  List.fold_left
    (fun acc (name, f) ->
      let self_in_value =
        List.exists
          (fun value -> ExactNameSet.mem name (free_name_set value))
          f.let_values
      in
      if
        f.self_app || f.lam_count <> 1
        || (f.others <> 0 && function_valued f)
        || self_in_value
      then ExactNameSet.add name acc
      else acc)
    ExactNameSet.empty facts

(** Applications of one parameter inside a callee value: [(count,
    under_rec)] where [count] bounds the dynamic application count
    (straight-line sites sum; exclusive case branches take the max —
    both over-count dynamic executions, the sound direction for the
    exactly-once test) and [under_rec] reports whether any site sits
    under a recursive lambda (a loop may drive the invocation count). *)
let factor_param_app_uses rec_set value param =
  let count = ref 0 in
  let under_rec = ref false in
  let rec walk in_rec term =
    match view term with
    | Apply (f, x) -> (
        (match view f with
        | Var n when n = param ->
            count := !count + 1;
            if in_rec then under_rec := true
        | _ -> ());
        walk in_rec f;
        walk in_rec x)
    | Lambda (name, body) ->
        walk (in_rec || ExactNameSet.mem name rec_set) body
    | Delay t -> walk in_rec t
    | Force t -> walk in_rec t
    | Case (scrutinee, branches) ->
        walk in_rec scrutinee;
        (* Exactly one branch executes: the dynamic count is bounded
           by the per-branch maximum, not the sum. *)
        let before = !count in
        let best =
          List.fold_left
            (fun acc b ->
              count := before;
              walk in_rec b;
              max acc (!count - before))
            0 branches
        in
        count := before + best
    | Var _ | Constant _ | Builtin _ | Error -> ()
    | TLocated _ -> ()
  in
  walk false value;
  (!count, !under_rec)

(** Resolve a callee value to its callable parameters: [(offset,
    params, body)]. Leading lambdas contribute parameters; a beta
    redex binder is pre-bound inside the value (no call argument); a
    one-shot partial application ([(g) A1..An]) resolves through [g]'s
    value with the caller-visible indices shifted by [n] (cycle-guarded:
    revisit fails). Anything else stops resolution (caller keeps the
    conservative recursive classification). *)
let factor_resolve_callable facts value =
  let rec go visited off t =
    match view t with
    | Lambda (p, rest) ->
        let off', params, body = go visited off rest in
        (off', p :: params, body)
    | Apply _ as app -> (
        let head, args = factor_app_spine app in
        match view head with
        | Lambda (_, rest) ->
            (* Redex [(lam p R) A1..An]: [p:=A1] is internal; [R] takes
               the remaining spine arguments then the caller's, so the
               caller-visible indices shift by [n-1]. *)
            go visited (off + List.length args - 1) rest
        | Var g when not (ExactNameSet.mem g visited) -> (
            match List.assoc_opt g facts with
            | Some gf when factor_one_shot_shaped (g, gf) -> (
                match gf.let_values with
                | [v] ->
                    go (ExactNameSet.add g visited) (off + List.length args) v
                | _ -> (off, [], t))
            | _ -> (off, [], t))
        | _ -> (off, [], t))
    | _ -> (off, [], t)
  in
  go ExactNameSet.empty 0 value

(** Linear-continuation exemption: an escaping [lam] handed directly
    to a one-shot-shaped callee whose value applies the corresponding
    parameter exactly once and outside recursive bodies is invoked
    exactly once per callee execution — it is a sequential
    continuation, not a re-entered body, so it stays out of the
    recursive set (its body is charged exactly through the call-site
    multiplicity). Loop drivers (fixpoint combinators, walkers: not
    one-shot-shaped), never/multi-invoking callees, unresolvable
    shapes, and loop-driven invocations stay recursive. *)
let factor_linear_kont facts rec_set _name f =
  match (f.escape_callee, f.escape_arg) with
  | Some callee, Some idx -> (
      match List.assoc_opt callee facts with
      | None -> false
      | Some cf -> (
          if not (factor_one_shot_shaped (callee, cf)) then false
          else
            match cf.let_values with
            | [value] -> (
                let off, params, body = factor_resolve_callable facts value in
                (* The escaping [lam] is argument [idx] of its call;
                   the resolved parameters align with the concatenated
                   partial-plus-call arguments. *)
                let j = off + idx in
                if j >= List.length params then false
                else
                  let param = List.nth params j in
                  let apps, under_rec = factor_param_app_uses rec_set body param in
                  apps = 1 && not under_rec)
            | _ -> false))
  | _ -> false

(** Escaping binders that stay recursive under the current recursive
    set: every escaping [lam] except proven-linear continuations
    ([factor_linear_kont]). Fixpoint combinators, loop walkers,
    multi-invoking callees, and loop-driven invocations all stay in. *)
let factor_escaping_recursive facts rec_set =
  List.fold_left
    (fun acc (name, f) ->
      if f.escapes && not (factor_linear_kont facts rec_set name f) then
        ExactNameSet.add name acc
      else acc)
    ExactNameSet.empty facts

(** Use-sites [(N ...)] (by exact head name) evaluated with
    [in_rec] true under the given recursive set. Let-aware: at
    [[(lam N BODY) VAL]] the body is the rest of the program (it runs
    once per binding evaluation, so it keeps the outer flag) while the
    bound value is the re-executed closure (it takes the recursive
    flag when [N] is recursive). A whole validator textually under a
    wrapper's [lam] is not thereby inside a recursive body. *)
let factor_uses_in_rec rec_set core =
  let found = ref ExactNameSet.empty in
  let rec walk in_rec term =
    (match view term with
    | Apply (f, x) -> (
        (match view f with
        | Var n when in_rec -> found := ExactNameSet.add n !found
        | _ -> ());
        (match view f with
        | Lambda (name, body) ->
            walk in_rec body;
            walk (in_rec || ExactNameSet.mem name rec_set) x
        | _ ->
            walk in_rec f;
            walk in_rec x))
    | Lambda (name, body) ->
        walk (in_rec || ExactNameSet.mem name rec_set) body
    | Delay t -> walk in_rec t
    | Force t -> walk in_rec t
    | Case (scrutinee, branches) ->
        walk in_rec scrutinee;
        List.iter (walk in_rec) branches
    | Var _ | Constant _ | Builtin _ | Error -> ()
    | TLocated _ -> ())
  in
  walk false core;
  !found

(** Round-2 broad rule, kept only as the non-convergence fallback: any
    binder applied in function position inside its own body. *)
let factor_broad_recursive core =
  let found = ref ExactNameSet.empty in
  let rec walk = function
    | TLocated (_, t) -> walk t
    | Lambda (name, body) ->
        if factor_self_call name body then
          found := ExactNameSet.add name !found;
        walk body
    | Apply (f, x) ->
        walk f;
        walk x
    | Delay t -> walk t
    | Force t -> walk t
    | Case (scrutinee, branches) ->
        walk scrutinee;
        List.iter walk branches
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk core;
  !found

(** The recursive (re-entered) binders of [core]: the structural
    seeds plus escaping closures (minus proven-linear continuations)
    plus any binder with a use-site inside a recursive body, iterated
    to a fixpoint (a use inside a loop re-executes the bound value per
    iteration). Growth is monotone and capped at the binder count
    (exact convergence); past it, the round-2 broad rule (any
    self-application in function position) is the sound fallback. *)
let factor_recursive_set_from_facts facts core =
  let bound_names =
    List.fold_left
      (fun acc (name, _) -> ExactNameSet.add name acc)
      ExactNameSet.empty facts
  in
  (* Growth is monotone and bounded by the binder count: cap the
     iterations there so convergence is exact, never approximate. Past
     the cap (unreachable), the broad rule is the sound fallback. *)
  let cap = List.length facts in
  let rec loop rounds rec_set =
    let esc = factor_escaping_recursive facts rec_set in
    let used = factor_uses_in_rec (ExactNameSet.union rec_set esc) core in
    let rec_set' =
      ExactNameSet.inter
        (ExactNameSet.union (ExactNameSet.union rec_set esc) used)
        bound_names
    in
    if ExactNameSet.equal rec_set rec_set' then rec_set
    else if rounds >= cap then
      ExactNameSet.union rec_set' (factor_broad_recursive core)
    else loop (rounds + 1) rec_set'
  in
  loop 0 (factor_structurally_recursive facts)

(** Loop parameters: the immediate [lam] binders from the loop
    binder's body top: [(lam N (lam p1 (lam p2 ...)))]. *)
let factor_loop_params body =
  let rec go acc = function
    | TLocated (_, t) -> go acc t
    | Lambda (p, rest) -> go (p :: acc) rest
    | _ -> List.rev acc
  in
  go [] body

(** Integer-constant comparisons in a term: [(op, const, varside)] with
    [op] normalized so the variable side is left: [`Lt] (V < C),
    [`Lte] (V <= C). [EqualsInteger] gives no iteration bound. *)
let factor_int_comparisons term =
  let found = ref [] in
  let rec walk = function
    | TLocated (_, t) -> walk t
    | Apply (f, x) -> (
        (match view f with
        | Apply (g, y) -> (
            (match view g with
            | Builtin op -> (
                let norm =
                  match (op, view y, view x) with
                  | (LessThanInteger, Var v, Constant (Integer c)) ->
                      Some (`Lt, c, v)
                  | (LessThanInteger, Constant (Integer c), Var v) ->
                      Some (`Gt, c, v)
                  | (LessThanEqualsInteger, Var v, Constant (Integer c)) ->
                      Some (`Lte, c, v)
                  | (LessThanEqualsInteger, Constant (Integer c), Var v) ->
                      Some (`Gte, c, v)
                  | _ -> None
                in
                match norm with
                | Some triple -> found := triple :: !found
                | None -> ())
            | _ -> ());
            walk g;
            walk y)
        | _ -> walk f);
        walk x)
    | Delay t -> walk t
    | Force t -> walk t
    | Case (scrutinee, branches) ->
        walk scrutinee;
        List.iter walk branches
    | Lambda (_, body) -> walk body
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk term;
  !found

(** Guarded calls: each [(N ...)] site records its full argument list
    with the guard comparisons dominating it: [(op, const, var,
    polarity)] with [op] normalized to [`Lt] (V < C), [`Lte]
    (V <= C), [`Gt] (V > C), [`Gte] (V >= C); polarity is [Some] from
    [IfThenElse] and two-branch [Case] (Bool: branch 0 False, 1 True),
    [None] from wider cases. *)
let factor_guarded_calls loop_name body =
  let calls = ref [] in
  let rec walk guards = function
    | TLocated (_, t) -> walk guards t
    | Apply _ as app -> (
        let head, args = factor_app_spine app in
        (match head with
        | Var n when n = loop_name -> calls := (guards, args) :: !calls
        | _ -> ());
        (match head with
        | Builtin IfThenElse -> (
            match args with
            | [cond; t; e] ->
                let with_pol pol =
                  List.map
                    (fun (op, c, v) -> (op, c, v, pol))
                    (factor_int_comparisons cond)
                in
                walk (with_pol (Some true) @ guards) t;
                walk (with_pol (Some false) @ guards) e;
                walk guards cond
            | _ -> List.iter (walk guards) args)
        | _ ->
            walk guards head;
            List.iter (walk guards) args))
    | Lambda (_, b) -> walk guards b
    | Delay t -> walk guards t
    | Force t -> walk guards t
    | Case (scrutinee, branches) ->
        let pol_of i =
          if List.length branches = 2 then Some (i = 1) else None
        in
        let cond = factor_int_comparisons scrutinee in
        walk guards scrutinee;
        List.iteri
          (fun i branch ->
            walk
              (List.map (fun (op, c, v) -> (op, c, v, pol_of i)) cond @ guards)
              branch)
          branches
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk [] body;
  !calls

(** Unit-step threading: the argument is [v + 1] for [AddInteger]
    (either order) with a constant one. Only unit steps are proven
    (PERFORM VARYING BY 1); anything else is an unknown bound. *)
let factor_is_unit_step v = function
  | arg -> (
      let head, args = factor_app_spine arg in
      match (head, args) with
      | Builtin AddInteger, [a; b] -> (
          match (view a, view b) with
          | Var w, Constant (Integer one)
          | Constant (Integer one), Var w
            when w = v && Z.equal one Z.one ->
              true
          | _ -> false)
      | _ -> false)

(** Outside entries of a loop with their enclosing-recursion flag:
    [(N ...)] sites outside N's own body. Entries inside a recursive
    body re-execute per iteration (unknown count here: refuse). *)
let factor_loop_entries loop_name rec_set core =
  let entries = ref [] in
  let rec walk in_own in_rec term =
    match view term with
    | Apply (f, x) -> (
        let head, args = factor_app_spine term in
        (match head with
        | Var n when n = loop_name && not in_own ->
            entries := (args, in_rec) :: !entries
        | _ -> ());
        match view f with
        | Lambda (name, body) ->
            (* Let-aware like [factor_uses_in_rec]: the body is rest
               of the program (a use of the loop name there is an
               outside entry, so the own-body flag stays outer) while
               uses inside the bound value are self-calls. *)
            walk in_own in_rec body;
            walk (in_own || name = loop_name)
              (in_rec || ExactNameSet.mem name rec_set)
              x
        | _ ->
            walk in_own in_rec f;
            walk in_own in_rec x)
    | Lambda (name, body) ->
        walk (in_own || name = loop_name)
          (in_rec || ExactNameSet.mem name rec_set)
          body
    | Delay t -> walk in_own in_rec t
    | Force t -> walk in_own in_rec t
    | Case (scrutinee, branches) ->
        walk in_own in_rec scrutinee;
        List.iter (walk in_own in_rec) branches
    | TLocated _ -> ()
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk false false core;
  !entries

(** Static counter bound (PERFORM VARYING shape): every recursive
    self-call [(N ...)] is guarded by an integer comparison of a loop
    parameter against a constant (with usable polarity), threads that
    parameter by a unit step, and every outside entry sits outside
    recursive bodies and passes a constant initial value for it.
    Continuing while [V < C] takes [C - s] calls, exiting when [V > C]
    takes [C + 1 - s]; both are [C' - s] terms. Anything unproven:
    [None]. *)
let factor_counter_bound loop_name params body core rec_set =
  let calls = factor_guarded_calls loop_name body in
  if calls = [] then None
  else
    let param_index v =
      let rec go i = function
        | [] -> None
        | p :: _ when p = v -> Some i
        | _ :: rest -> go (i + 1) rest
      in
      go 0 params
    in
    (* Per guard: the [C'] term, if the polarity bounds the loop and
       the stepped parameter lines up with the call argument. *)
    let usable_terms (guards, args) =
      List.filter_map
        (fun (op, c, v, pol) ->
          match (param_index v, pol) with
          | Some i, Some p -> (
              let arg_ok =
                match List.nth_opt args i with
                | Some arg -> factor_is_unit_step v arg
                | None -> false
              in
              if not arg_ok then None
              else
                let conservative =
                  match (op, p) with
                  | `Lt, true -> Some c
                  | `Lte, true -> Some (Z.succ c)
                  | `Gt, false -> Some (Z.succ c)
                  | `Gte, false -> Some c
                  | _ -> None
                in
                Option.map (fun c' -> (c', i)) conservative)
          | _ -> None)
        guards
    in
    let per_call = List.map usable_terms calls in
    if List.exists (fun terms -> terms = []) per_call then None
    else
      let needed =
        List.sort_uniq compare
          (List.concat_map (List.map snd) per_call)
      in
      let entries = factor_loop_entries loop_name rec_set core in
      if entries = [] then Some 0 (* dead loop: never entered *)
      else if List.exists snd entries then None (* entry in a loop *)
      else
        let starts =
          List.map
            (fun (args, _) ->
              List.filter_map
                (fun i ->
                  match List.nth_opt args i with
                  | Some arg -> (
                      match view arg with
                      | Constant (Integer s) -> Some s
                      | _ -> None)
                  | None -> None)
                needed)
            entries
        in
        if List.exists (fun ss -> List.length ss < List.length needed) starts
        then None
        else
          let s_min =
            List.fold_left
              (fun acc ss ->
                List.fold_left
                  (fun acc s -> if Z.compare s acc < 0 then s else acc)
                  acc ss)
              (Z.of_int 1_000_000_000) starts
          in
          let bound =
            List.fold_left
              (fun acc terms ->
                List.fold_left
                  (fun acc (c', _) ->
                    let b = Z.sub c' s_min in
                    let b = if Z.compare b Z.zero < 0 then Z.zero else b in
                    if Z.compare b acc < 0 then b else acc)
                  acc terms)
              (Z.of_int 1_000_000_000) per_call
          in
          let cap = 1_000_000_000 in
          Some (if Z.compare bound (Z.of_int cap) > 0 then cap else Z.to_int bound)

(** True if the loop body re-enters itself on a tail: a self-call
    [(N ...)] with an argument containing a [tailList] application.
    This is the list-walk shape (signer/paid/contains loops recurse on
    the tail); factored calls and machinery wrappers take plain
    variables, so they never match. *)
let factor_walk_call loop_name body =
  let found = ref false in
  let rec walk = function
    | TLocated (_, t) -> walk t
    | Apply _ as app -> (
        let head, args = factor_app_spine app in
        (match head with
        | Var n when n = loop_name ->
            if
              List.exists
                (fun arg ->
                  let has = ref false in
                  let rec scan = function
                    | TLocated (_, t) -> scan t
                    | Apply (f, x) ->
                        scan f;
                        scan x
                    | Lambda (_, b) -> scan b
                    | Delay t -> scan t
                    | Force t -> scan t
                    | Case (s, bs) ->
                        scan s;
                        List.iter scan bs
                    | Builtin TailList -> has := true
                    | Var _ | Constant _ | Builtin _ | Error -> ()
                  in
                  scan arg;
                  !has)
                args
            then found := true
        | _ -> ());
        List.iter walk (head :: args))
    | Lambda (_, b) -> walk b
    | Delay t -> walk t
    | Force t -> walk t
    | Case (scrutinee, branches) ->
        walk scrutinee;
        List.iter walk branches
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk body;
  !found

(** Display names guiding the list classification: the loop binder
    plus every binder inside its body. *)
let factor_loop_vocab loop_name body =
  let binders = factor_binders body in
  string_of_name loop_name
  :: List.map string_of_name (ExactNameSet.elements binders)

(** BOUND for one recursive loop: a static counter bound when the
    PERFORM VARYING shape proves, else the protocol-derived maximum
    for the walked ledger list ([None] when unknown: refuse). *)
let factor_loop_bound rec_set core loop_name body =
  match factor_counter_bound loop_name (factor_loop_params body) body core rec_set with
  | Some bound -> Some bound
  | None ->
      if factor_walk_call loop_name body then
        Some
          (factor_ledger_list_bound
             (factor_list_kind_of_names (factor_loop_vocab loop_name body)))
      else None

(** Outside uses of every name with enclosing-loop stacks:
    [(name, [stack])], where [stack] is the enclosing recursive
    lambdas (innermost first) at the use site. Every variable
    occurrence counts (head or argument: a loop walker handed to a
    fixpoint has no head-use, and over-counting argument occurrences
    only refuses — the sound direction). A use inside the name's own
    closure body is excluded (it is not an entry); [binders] is the
    enclosing closure [lam] binders. Let-aware like
    [factor_uses_in_rec]: at [[(lam N BODY) VAL]] the body is the rest
    of the program (uses of [N] there are genuine outside entries, so
    [N] is not added to [binders]) while the bound value pushes [N]
    when [N] is recursive. *)
let factor_all_entries rec_set core =
  let table = ref [] in
  let add n entry =
    let prev = try List.assoc n !table with Not_found -> [] in
    table := (n, entry :: prev) :: List.remove_assoc n !table
  in
  let rec walk binders rec_stack term =
    match view term with
    | Apply (f, x) -> (
        match view f with
        | Lambda (name, body) ->
            walk binders rec_stack body;
            let rec_stack' =
              if ExactNameSet.mem name rec_set then (name, body) :: rec_stack
              else rec_stack
            in
            walk binders rec_stack' x
        | _ ->
            walk binders rec_stack f;
            walk binders rec_stack x)
    | Lambda (name, body) ->
        let rec_stack' =
          if ExactNameSet.mem name rec_set then (name, body) :: rec_stack
          else rec_stack
        in
        walk (name :: binders) rec_stack' body
    | Delay t -> walk binders rec_stack t
    | Force t -> walk binders rec_stack t
    | Case (scrutinee, branches) ->
        walk binders rec_stack scrutinee;
        List.iter (walk binders rec_stack) branches
    | Var n ->
        if not (List.mem n binders) then add n rec_stack
    | TLocated _ -> ()
    | Constant _ | Builtin _ | Error -> ()
  in
  walk [] [] core;
  !table

(** Dynamic entry multiplicities. [entry_mult(N)] is the total dynamic
    executions of N's body per program run: the sum over outside uses
    of their absolute site multiplicities (a site inside loops
    multiplies by each enclosing loop's [entry_mult * BOUND]).
    One-shot-shaped binders have call-counted entries; data-shaped
    binders evaluate once per binding evaluation (entry one); anything
    else poisons to [None] (refuse), as do unknown bounds, overflow
    (capped), and non-convergence (capped at 8 iterations). *)
let factor_entry_mults facts rec_set core bound_of =
  let entries = factor_all_entries rec_set core in
  let get_entries n = try List.assoc n entries with Not_found -> [] in
  let cap = 1_000_000_000_000 in
  let mul_capped a b =
    if a = 0 || b = 0 then Some 0
    else if a > cap / b then None
    else Some (a * b)
  in
  let add_capped a b = if a > cap - b then None else Some (a + b) in
  let rec site_mult entry = function
    | [] -> Some 1
    | (nm, body) :: rest -> (
        match site_mult entry rest with
        | None -> None
        | Some m -> (
            match bound_of nm body with
            | None -> None
            | Some b -> (
                match entry nm with
                | None -> None
                | Some e -> (
                    match mul_capped e b with
                    | None -> None
                    | Some eb -> mul_capped m eb))))
  in
  let trackable n =
    match List.assoc_opt n facts with
    | Some f ->
        if factor_one_shot_shaped (n, f) then `Calls
        else if factor_data_shaped (n, f) then `Once
        else `No
    | None -> `No
  in
  let names = List.map fst entries in
  let rec loop iters cur =
    let entry n =
      match List.assoc_opt n cur with
      | Some v -> v
      | None -> (
          (* Trackable but never used outside its body: dead code,
             zero executions (the definition binding is still
             charged by the coverage formula). Data still evaluates
             once per binding evaluation. *)
          match trackable n with
          | `Calls -> Some 0
          | `Once -> Some 1
          | `No -> None)
    in
    let next =
      List.map
        (fun n ->
          let total =
            match trackable n with
            | `No -> None
            | `Once -> Some 1
            | `Calls ->
                List.fold_left
                  (fun acc stack ->
                    match acc with
                    | None -> None
                    | Some t -> (
                        match site_mult entry stack with
                        | None -> None
                        | Some s -> add_capped t s))
                  (Some 0) (get_entries n)
          in
          (n, total))
        names
    in
    let changed =
      List.exists (fun (n, v) -> List.assoc n cur <> v) next
    in
    if not changed then next
    else if iters >= 8 then List.map (fun (n, _) -> (n, None)) next
    else loop (iters + 1) next
  in
  let init = List.map (fun n -> (n, Some 1)) names in
  loop 0 init

let best_factor_candidate prelude_names core =
  (* Precise recursion classification (round 3): one-shot factory lets
     are not recursive; only re-entered lambdas are. *)
  let facts = factor_collect_binders core in
  let rec_set = factor_recursive_set_from_facts facts core in
  (* Loop bounds, memoized per round (binder names are unique). *)
  let bound_cache = Hashtbl.create 32 in
  let bound_of name body =
    match Hashtbl.find_opt bound_cache name with
    | Some bound -> bound
    | None ->
        let bound = factor_loop_bound rec_set core name body in
        Hashtbl.add bound_cache name bound;
        bound
  in
  (* Dynamic entry multiplicities per binder ([None] poisons).
     Only head-uses get entry rows, so an arg-only binder has no row:
     fall back to its trackable default (dead one-shot: zero; data:
     one evaluation per binding). *)
  let entry_map = factor_entry_mults facts rec_set core bound_of in
  let entry_of name =
    match List.assoc_opt name entry_map with
    | Some v -> v
    | None -> (
        match List.assoc_opt name facts with
        | Some f when factor_one_shot_shaped (name, f) -> Some 0
        | Some f when factor_data_shaped (name, f) -> Some 1
        | _ -> None)
  in
  (* Capped multiplication (overflow poisons to [None]: refuse). *)
  let mult_cap = 1_000_000_000_000 in
  let mul2 a b =
    match (a, b) with
    | Some a, Some b ->
        if a = 0 || b = 0 then Some 0
        else if a > mult_cap / b then None
        else Some (a * b)
    | _ -> None
  in
  let counts = ref Cse.TermMap.empty in
  (* [in_rec] tracks recursive/re-entered bodies; [mult] is the dynamic
     execution multiplicity at this point ([None] poisons: an unknown
     bound sits above). At a recursive lambda the body multiplicity
     becomes entries * BOUND (replacing the path multiplicity: the
     entries already count absolute executions). *)
  let rec walk in_rec mult term =
    if
      (not (is_factor_trivial term))
      && (not (is_factor_lazy_head term))
      && factor_flat_bits term >= min_factor_bits
    then begin
      let key = Cse.normalize_term term in
      let entry =
        match Cse.TermMap.find_opt key !counts with
        | Some (n, first, rec_, total) ->
            let total' =
              match (total, mult) with
              | Some t, Some m ->
                  if t > mult_cap - m then None else Some (t + m)
              | _ -> None
            in
            (n + 1, first, rec_ || in_rec, total')
        | None -> (1, term, in_rec, mult)
      in
      counts := Cse.TermMap.add key entry !counts
    end;
    (match view term with
    | Apply (f, x) -> (
        match view f with
        | Lambda (name, body) ->
            (* A let-binding: the body runs once per binding
               evaluation (path multiplicity); the bound value's
               embedded closures are applied per use of the name, so
               the value side scales by the entry multiplicity. *)
            walk in_rec mult body;
            let mult_a =
              match (mult, entry_of name) with
              | Some m, Some e ->
                  if m = 0 || e = 0 then Some 0
                  else if m > mult_cap / e then None
                  else Some (m * e)
              | _ -> None
            in
            walk in_rec mult_a x
        | _ ->
            walk in_rec mult f;
            walk in_rec mult x)
    | Lambda (name, body) ->
        if ExactNameSet.mem name rec_set then
          (* Body executions per run: absolute entries times BOUND
             (replaces the path multiplicity: entries already count
             absolute executions). *)
          let mult' = mul2 (entry_of name) (bound_of name body) in
          walk true mult' body
        else walk in_rec mult body
    | Delay t -> walk in_rec mult t
    | Force t -> walk in_rec mult t
    | Case (scrutinee, branches) ->
        walk in_rec mult scrutinee;
        List.iter (walk in_rec mult) branches
    | Var _ | Constant _ | Builtin _ | Error -> ()
    (* Unreachable: [view] strips every [TLocated]; the arm is only
       here for exhaustiveness. *)
    | TLocated _ -> ())
  in
  walk false (Some 1) core;
  (* Binders in core that shadow prelude names: any candidate using those
     prelude names freely cannot be shared (occurrences would resolve to
     different binders). Computed once per round. *)
  let shadowed_prelude =
    let bound = factor_binders core in
    ExactNameSet.inter bound prelude_names
  in
  let best = ref None in
  Cse.TermMap.iter
    (fun key (count, first, any_rec, total_mult) ->
      if count >= 2 then begin
        (* F1: occurrences inside a recursive/re-entered body run many
           times per syntactic site (hot-loop +2.65%). Factoring there
           is allowed only when a conservative execution bound proves
           the full added fee covered (see the round-3 note above):
             bytes_saved * 44 >= added_steps * 6.9236,
           with per-occurrence loop multiplicities plus the definition
           binding. Unknown bound (or overflow): refuse. *)
        begin
        let free = free_name_set first in
        (* F3: prelude names stay free in the shared definition only if
           no occurrence shadows them. If core binds a prelude name that
           the candidate uses freely, refuse (a shadowed occurrence
           would resolve to its local binder, changing the value). *)
        let uses_shadowed =
          not (ExactNameSet.is_empty (ExactNameSet.inter free shadowed_prelude))
        in
        if not uses_shadowed then begin
        (* Free de Bruijn indices are position-dependent: the same
           index at two occurrence sites can mean different binders,
           yet normalization keeps them literally. Only [Name]
           free variables (complete identity) are safe parameters. *)
        let has_db =
          ExactNameSet.exists
            (function DeBruijn _ -> true | Name _ -> false)
            free
        in
        if not has_db then begin
        let params =
          ExactNameSet.elements
            (ExactNameSet.diff free prelude_names)
        in
        let k = List.length params in
        let binders = factor_binders first in
        let hygienic =
          List.for_all
            (fun p -> not (ExactNameSet.mem p binders))
            params
        in
        if hygienic then begin
          (* A closed candidate still takes one dummy unit parameter
             (see [apply_factor_candidate]), so cost it as one
             parameter; the unit-constant argument is slightly cheaper
             than a variable, which the margin absorbs. *)
          let k_cost = max 1 k in
          let body_bits = factor_flat_bits first in
          let call_bits = 12 + (16 * k_cost) in
          let def_bits = 8 + (4 * k_cost) + body_bits in
          let saving =
            (count * body_bits) - def_bits - (count * call_bits)
          in
          if saving >= factor_margin_bits then begin
            let fee_saved =
              (float_of_int saving /. 8.0) *. factor_lovelace_per_byte
            in
            let covered =
              if not any_rec then
                (* Outside loops the dynamic execution count is
                   exact: [total] sums the per-site multiplicities
                   (entry-scaled inside multi-called closures), so a
                   candidate inside a 14-times-called wrapper is
                   charged 14 times, not once. Unknown ([None]):
                   refuse. The round-1 rule is the special case
                   [total = count]. *)
                match total_mult with
                | None -> false
                | Some total ->
                    let steps = total * factor_steps_per_call k_cost in
                    let fee_added =
                      float_of_int steps *. factor_lovelace_per_cek_step
                    in
                    fee_saved > fee_added
              else
                (* Inside recursive bodies: the full added fee over
                   every occurrence with its loop multiplicity, plus
                   the definition binding, must be covered. *)
                match total_mult with
                | None -> false
                | Some total ->
                    let steps =
                      factor_defn_binding_steps k_cost
                      + (factor_steps_per_call k_cost * total)
                    in
                    let fee_added =
                      float_of_int steps
                      *. factor_lovelace_per_cek_step_exact
                    in
                    fee_saved >= fee_added
            in
            if covered then
              match !best with
              | None -> best := Some (key, first, count, params, saving)
              | Some (_, _, _, _, best_saving) ->
                  if saving > best_saving then
                    best := Some (key, first, count, params, saving)
          end
        end
        end
        end
        end
      end)
    !counts;
  !best

(** First free-occurrence span of each parameter inside one matched
    occurrence, by complete name identity (a binder that is exactly the
    parameter shadows it; same-text/different-unique binders do not, so
    uses under those still resolve to the free variable). *)
let occurrence_var_locs params term =
  let table = ref [] in
  let rec go shadowed = function
    | TLocated (loc, Var p)
      when List.mem p params && not (List.mem p shadowed) ->
        if not (List.mem_assoc p !table) then table := (p, loc) :: !table
    | TLocated (_, inner) -> go shadowed inner
    | Var _ -> ()
    | Lambda (name, body) -> go (name :: shadowed) body
    | Apply (f, x) ->
        go shadowed f;
        go shadowed x
    | Delay t -> go shadowed t
    | Force t -> go shadowed t
    | Case (scrutinee, branches) ->
        go shadowed scrutinee;
        List.iter (go shadowed) branches
    | Constant _ | Builtin _ | Error -> ()
  in
  go [] term;
  !table

(** Replace every occurrence of [key] by a call to [f]: the
    occurrence's own free variables in parameter order (plus trailing
    extra arguments such as a closed candidate's dummy unit), each
    wrapped in its occurrence-site span when located. Same-key
    occurrences cannot nest (a proper subterm is strictly smaller, so
    it has a different key), hence every match is outermost and no
    occurrence is skipped or double-counted. *)
let replace_factor_occurrences key f loc_params call_args term =
  (* Each call keeps the occurrence's outermost location on its head
     and each argument's occurrence-site span on the argument, so no
     source occurrence loses its map entries to the shared body
     (which keeps only the first occurrence's spans); a closed
     candidate's dummy unit argument carries no span. *)
  let call occurrence =
    let outer_loc, _ = strip_outer_loc occurrence in
    let var_locs = occurrence_var_locs loc_params occurrence in
    let located =
      List.map
        (fun p ->
          match List.assoc_opt p var_locs with
          | Some loc -> TLocated (loc, Var p)
          | None -> Var p)
        loc_params
    in
    let args = located @ call_args in
    let applied =
      List.fold_left (fun acc arg -> Apply (acc, arg)) (Var f) args
    in
    with_outer_loc outer_loc applied
  in
  let rec go term =
    if Cse.compare_term (Cse.normalize_term term) key = 0 then call term
    else
      match term with
      | TLocated (loc, inner) ->
          let inner' = go inner in
          if inner' == inner then term else TLocated (loc, inner')
      | Apply (fn, x) ->
          let fn' = go fn and x' = go x in
          if fn' == fn && x' == x then term else Apply (fn', x')
      | Lambda (name, body) ->
          let body' = go body in
          if body' == body then term else Lambda (name, body')
      | Delay t ->
          let t' = go t in
          if t' == t then term else Delay t'
      | Force t ->
          let t' = go t in
          if t' == t then term else Force t'
      | Case (scrutinee, branches) ->
          let scrutinee' = go scrutinee in
          let branches' = List.map go branches in
          if scrutinee' == scrutinee && List.for_all2 ( == ) branches' branches
          then term
          else Case (scrutinee', branches')
      | Var _ | Constant _ | Builtin _ | Error -> term
  in
  go term

(** All complete names occurring anywhere in a term (binders and
    variables, free or bound). Factoring names must avoid every one. *)
let factor_all_names term =
  let found = ref ExactNameSet.empty in
  let rec walk = function
    | TLocated (_, t) -> walk t
    | Lambda (name, body) ->
        found := ExactNameSet.add name !found;
        walk body
    | Apply (f, x) ->
        walk f;
        walk x
    | Delay t -> walk t
    | Force t -> walk t
    | Case (scrutinee, branches) ->
        walk scrutinee;
        List.iter walk branches
    | Var (Name _ as name) -> found := ExactNameSet.add name !found
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk term;
  !found

(** Fresh name with [prefix] disjoint from [used]: bumps the global
    counter until the candidate occurs nowhere in the input (bound or
    free). Without this a caller binder like [factor_0] captures the
    shared definition or a parameter. *)
let factor_fresh_name used prefix =
  let rec go () =
    let n = fresh_name prefix in
    if ExactNameSet.mem n used then go () else n
  in
  go ()

(** Abstract one candidate: [f = (lam p1 ... (lam pn body'))] wrapped
    around the rewritten core, where [body'] is the first occurrence
    with its free variables replaced by fresh parameters (complete
    names, so same-text/different-unique binders inside stay bound).
    The body keeps the first occurrence's locations; each call keeps
    its own occurrence's outermost location on the head and each
    argument's occurrence-site span on the argument. *)
let apply_factor_candidate _prelude_names used (key, first, _count, params, _saving)
    core =
  (* Definition and parameter names avoid every name in the input
     (F4): a caller [factor_0] or colliding parameter stem must not
     capture the shared definition. *)
  let f = factor_fresh_name used "factor" in
  (* Fresh parameters keep their stems for readable output; the uniques
     are new, so no binder in the program can shadow them. De Bruijn
     parameters (never produced on the codegen path) are reused as-is:
     they cannot clash with named binders. *)
  let param_names =
    List.map
      (fun v ->
        match v with Name (s, _) -> factor_fresh_name used s | DeBruijn _ as db -> db)
      params
  in
  (* A closed candidate still gets one dummy unit parameter: binding
     its bare body in the let would evaluate it unconditionally at the
     prelude scope, turning a conditional failure into an
     unconditional one. [f = (lam _ body)] is a value, so the let
     binds without evaluating; each [f unit] call evaluates the body
     exactly where the occurrence was. *)
  let param_names, extra_args =
    match param_names with
    | [] ->
        let dummy = factor_fresh_name used "factor_arg" in
        ([ dummy ], [ Constant Unit ])
    | _ -> (param_names, [])
  in
  (* With no free variables there is nothing to substitute; the
     dummy parameter only keeps the definition a value. *)
  let body =
    List.fold_left2
      (fun acc target param -> uplc_subst_name target (Var param) acc)
      first params
      (if params = [] then [] else param_names)
  in
  let defn = List.fold_right (fun p acc -> Lambda (p, acc)) param_names body in
  let core' = replace_factor_occurrences key f params extra_args core in
  Apply (Lambda (f, core'), defn)

(** Size-driven code factoring over the core inside the forced-builtin
    prelude. Greedy largest-saving-first with recomputation after each
    choice; each choice strictly shrinks the estimated bits, so the
    loop terminates (bounded defensively). *)
let factor_core prelude_names used core =
  let bound = ref 0 in
  let current = ref core in
  let continue = ref true in
  while !continue && !bound < 64 do
    (match best_factor_candidate prelude_names !current with
    | None -> continue := false
    | Some candidate ->
        current := apply_factor_candidate prelude_names used candidate !current;
        incr bound)
  done;
  !current

(** O3-only code factoring: abstract repeated alpha-equivalent subtrees
    into shared definitions just inside the forced-builtin prelude.
    O0/O1/O2 never call it. *)
let factor_repeated_subtrees term =
  let prelude, core = split_factor_prelude term in
  let prelude_names =
    List.fold_left
      (fun acc (name, _) -> ExactNameSet.add name acc)
      ExactNameSet.empty prelude
  in
  let used = factor_all_names term in
  let core' = factor_core prelude_names used core in
  if core' == core then term else wrap_factor_prelude prelude core'

(** Term size for the default-off pass timer (counts every node). *)
let rec node_count = function
  | TLocated (_, t) | Delay t | Force t | Lambda (_, t) -> 1 + node_count t
  | Apply (f, x) -> 1 + node_count f + node_count x
  | Case (scrutinee, branches) ->
      1 + node_count scrutinee
      + List.fold_left (fun acc branch -> acc + node_count branch) 0 branches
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
      (* PV11: single-shot case/dropList shaping after the fixpoint and
         before CSE + share_forced_builtins (builtins still inline). *)
      |> timed ~round:0 "pv11case" (gate "pv11case" ifthenelse_to_case)
      |> timed ~round:0 "pv11drop" (gate "pv11drop" taillist_chain_to_droplist)
      |> timed ~round:0 "pv11pair" (gate "pv11pair" pair_destructure_to_case)
      |> timed ~round:0 "pv11list" (gate "pv11list" nulltest_to_list_case)
      |> timed ~round:0 "cse" (gate "cse" Cse.apply_cse) (* CSE on the fully reduced term *)
      |> timed ~round:0 "deadbind-cse" eliminate_dead_bindings_fixpoint  (* Clean up after CSE *)
      |> timed ~round:0 "fbprelude" (gate "fbprelude" share_forced_builtins) (* Hoist forced builtins last — must be *)
                                  (* outermost to avoid scope issues with CSE *)
      |> timed ~round:0 "factor" (gate "factor" factor_repeated_subtrees) (* Size-driven code factoring last: *)
                                  (* O0/O1/O2 never reach it *)

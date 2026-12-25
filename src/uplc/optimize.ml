(** UPLC optimization passes *)

open Uplc_ast
open Factor_model

(** Re-exports required by [optimize.mli] (the definitions now live in
    [Factor_model], the single cost model). *)
let factor_lovelace_per_byte = Factor_model.factor_lovelace_per_byte
let factor_lovelace_per_cek_step = Factor_model.factor_lovelace_per_cek_step
let factor_typical_loop_iterations = Factor_model.factor_typical_loop_iterations
let factor_loop_contacts = Factor_model.factor_loop_contacts
let factor_steps_per_call = Factor_model.factor_steps_per_call
let factor_defn_binding_steps = Factor_model.factor_defn_binding_steps
let factor_flat_bits = Factor_model.factor_flat_bits

(** Debug-only pass bisection: [CABOL_DEBUG_UPLC_DISABLE] names O3 passes to
    skip, comma-separated, from: zshare, forcedelay, eta, float, cse,
    fbprelude, factor, factorfree, pv11case, pv11drop, pv11pair, pv11list,
    lazycase, choosedata, beta2, totprec, data-roundtrip, postshare, direct, tuple, projections, joins,
    closed, constants, sections, pack.
    [factorfree] is not a pass: it only falls the final factoring back
    to exact free-name identity grouping (the pre-round-2 behavior), so
    a disabled run reproduces the old pins exactly.
    [totprec] is not a pass either: it turns off the lane-34 totality
    precision rules (a)/(b') in [Totality] (gated there via
    [Totality.precision_enabled], same comma-separated parsing, read on
    every query and never cached), so a disabled run reproduces the
    pre-lane-34 optimizer bytes; the front-end classifier stays on.
    Unset (or empty)
    disables nothing;
    normal builds are unaffected. Used to attribute a miscompile to one
    pass. Read from the environment on every query (never cached), like
    the CPS gate in [Cps.Optimize] (DRY-2): a cached read would survive
    a fork+putenv bisection child, which inherits the parent's forced
    value across the fork. *)
let disabled_passes () =
  match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_UPLC_DISABLE" with
  | None -> []
  | Some value ->
      List.filter_map
        (fun name ->
          let name = String.trim name in
          if name = "" then None else Some name)
        (String.split_on_char ',' value)

let pass_enabled name = not (List.mem name (disabled_passes ()))
let gate name pass term = if pass_enabled name then pass term else term

let rec view = function TLocated (_, term) -> view term | term -> term

(** A substituted variable keeps its use site when the replacement is a
    variable. Constants retain their own producer instead. Keep the existing
    shape of other compound replacements and their located inner leaves.
    A tag projection can become the sole surviving operation of a
    constructor match. Keep the use site on it when its binder disappears. *)
let relocate_variable_use loc replacement =
  match view replacement with
  | Var _ as term -> TLocated (loc, term)
  | Constant _ -> replacement
  | Apply (Force (Force (Builtin FstPair)), _) as term ->
      TLocated (loc, term)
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
  | Constr (tag, fields) ->
      Constr (tag, List.map optimize_identity_applications fields)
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
  | Constr (_, fields) -> List.exists (is_name_used name) fields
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
  | Constr (tag, fields) ->
      Constr (tag, List.map (uplc_subst n replacement) fields)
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
  | Constr (tag, fields) ->
      Constr (tag, List.map (uplc_subst_name target replacement) fields)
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
  | Constr (_, fields) ->
      List.fold_left
        (fun acc field -> acc + count_name_uses name field)
        0 fields
  | _ -> 0

module SSet = Set.Make (String)

module ExactNameSet = Set.Make (struct
  type t = name
  let compare = Stdlib.compare
end)

(** Lane 86 r32 (review r30 B4): count capped at [cap], exiting early.
    [count_name_uses] walks the whole subtree per redex; the gates only
    need 0-vs->=1 (deadbind, float branches) or 0/1/many (beta), so a
    use near the root answers in O(distance) instead of O(subtree). *)
let count_name_uses_capped cap name term =
  let rec go acc = function
    | _ when acc >= cap -> acc
    | TLocated (_, t) -> go acc t
    | Var n -> if n = name then acc + 1 else acc
    | Lambda (n, body) -> if n = name then acc else go acc body
    | Apply (f, x) -> go (go acc f) x
    | Delay t -> go acc t
    | Force t -> go acc t
    | Case (scrutinee, branches) ->
        List.fold_left go (go acc scrutinee) branches
    | Constr (_, fields) -> List.fold_left go acc fields
    | _ -> acc
  in
  go 0 term

(** Lane 86 r32 (review r30 B4): use counts for every binder in one
    traversal, each capped at [cap]. A pass consults the map (O(1))
    instead of walking the term per redex. The map stays exact through
    single-use inlines (the argument moves, counts are preserved) and
    dead removals (counts only decrease, so a mapped 0 is a true 0);
    a multi-use duplicating inline sets the dirty flag and the rest of
    the pass falls back to exact per-redex walks. See the correctness
    note on shadowing below. *)
module NameUseMap = Map.Make (struct
  type t = name
  let compare = Stdlib.compare
end)

(** Lane 86 r32 (review r30 B4): graft-spine steps for the fused
    beta/constfold fixpoint (see [subst_shared_paths]). *)
type subst_step =
  | SAppF
  | SAppX
  | SLam
  | SDelay
  | SForce
  | SCaseS
  | SCaseB of int
  | SConstrF of int
  | SLoc

(** Correctness note: unlike [count_name_uses], this traversal does not
    skip occurrences under a same-name binder. Binders are globally
    unique, so every occurrence is a genuine use of its single binder
    and the map is exact. If duplicate names ever occurred, counting
    every occurrence only ever overcounts — the safe direction for
    every gate (keep instead of remove, duplicate instead of move). *)
let build_use_map cap term =
  let rec go acc = function
    | TLocated (_, t) -> go acc t
    | Var n ->
        let c = try NameUseMap.find n acc with Not_found -> 0 in
        if c >= cap then acc else NameUseMap.add n (c + 1) acc
    | Lambda (_, body) -> go acc body
    | Apply (f, x) -> go (go acc f) x
    | Delay t -> go acc t
    | Force t -> go acc t
    | Case (scrutinee, branches) ->
        List.fold_left go (go acc scrutinee) branches
    | Constr (_, fields) -> List.fold_left go acc fields
    | _ -> acc
  in
  go NameUseMap.empty term

let map_uses map name = try NameUseMap.find name map with Not_found -> 0

(** Lane 86 r32 (review r30 B4): term weight with an early exit past
    [cap] (returns at least [cap + 1] without finishing the walk).
    The multi-use inline gate only pays for tiny arguments (only
    weight <= 3 can beat the binding overhead at 2 uses, <= 2 at 3
    uses, = 1 at 4+), so capping by use count decides profitability
    exactly in O(1): [weight_cap_for_uses]. *)
let term_weight_capped cap term =
  let rec go acc = function
    | _ when acc > cap -> acc
    (* TLocated carries no weight in [term_weight]; match it exactly. *)
    | TLocated (_, t) -> go acc t
    | Var _ | Constant _ | Builtin _ | Error -> acc + 1
    | Lambda (_, body) -> go (acc + 1) body
    | Apply (f, x) -> go (go (acc + 1) f) x
    | Delay t -> go (acc + 1) t
    | Force t -> go (acc + 1) t
    | Case (scrutinee, branches) ->
        List.fold_left go (go (acc + 1) scrutinee) branches
    | Constr (_, fields) -> List.fold_left go (acc + 1) fields
  in
  go 0 term

(** Exact profitability cap for a use count (see [is_inline_profitable]
    and [term_weight_capped]): [2+w > n*(w-1)] holds only for w below
    the cap, so a capped walk at or past the cap is exactly
    unprofitable. *)
let weight_cap_for_uses = function
  | 0 | 1 -> max_int (* unused or single-use: no weight walk at all *)
  | 2 -> 3
  | 3 -> 2
  | _ -> 1

(** Term size for the default-off pass timer (counts every node). *)
let rec node_count = function
  | TLocated (_, t) | Delay t | Force t | Lambda (_, t) -> 1 + node_count t
  | Apply (f, x) -> 1 + node_count f + node_count x
  | Case (scrutinee, branches) ->
      1 + node_count scrutinee
      + List.fold_left (fun acc branch -> acc + node_count branch) 0 branches
  | Constr (_, fields) ->
      1 + List.fold_left (fun acc field -> acc + node_count field) 0 fields
  | Var _ | Constant _ | Error | Builtin _ -> 1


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
  | Constr (_, fields) ->
      List.fold_left
        (fun acc field -> ExactNameSet.union acc (free_name_set field))
        ExactNameSet.empty fields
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
  | Constr (_, fields) ->
      List.fold_left
        (fun acc field -> SSet.union acc (free_var_names field))
        SSet.empty fields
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
      | Constr (_, fields) -> List.exists (walk under_fv) fields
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
      | Constr (_, fields) -> List.exists (walk under_free_binder) fields
      | Constant _ | Error | Builtin _ -> false
    in
    walk false term

let subst_name_is_safe target replacement body =
  not (uplc_would_capture_name target replacement body)

(* DEF-A-04: single source of truth lives in [Builtin_domain]; [Cse]
   re-exports the same table so the two analyses cannot drift. *)
let builtin_may_fail = Builtin_domain.may_fail

(** Sound totality (r4): single definition in [Totality], re-exported
    here so the two users cannot drift. See [Totality] for the rule,
    the Case table and the 7-argument chooseData exception. *)
let is_total = Totality.is_total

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
  (* CIP-85: Constr fields are strict (evaluated left-to-right). *)
  | Constr (_, fields) -> List.exists (occurs_strict name) fields
  | Delay _ | Lambda _ | Var (DeBruijn _) | Constant _ | Error | Builtin _ -> false

let rec occurs_strict_name target = function
  | TLocated (_, term) -> occurs_strict_name target term
  | Var name -> name = target
  | Apply (f, x) -> occurs_strict_name target f || occurs_strict_name target x
  | Force term -> occurs_strict_name target term
  (* PV11: see [occurs_strict] — only the scrutinee is strict. *)
  | Case (scrutinee, _) -> occurs_strict_name target scrutinee
  | Constr (_, fields) -> List.exists (occurs_strict_name target) fields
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
  | Constr (_, fields) ->
      1 + List.fold_left (fun acc field -> acc + term_weight field) 0 fields

(** Check whether inlining an argument of the given weight at the given
    number of use sites is profitable for code size.
    The let-binding costs Apply+Lambda (2 nodes) + arg definition (w nodes)
    + N Var references (N nodes) = 2 + w + N total.
    Inlining costs N copies of the argument = N * w total.
    Profitable when 2 + w + N > N * w, i.e., 2 + w > N * (w - 1). *)
let is_inline_profitable ~weight:w ~uses:n =
  2 + w > n * (w - 1)

(* A single comparison in a lambda may execute once per list element.
   Keep a previously evaluated byte key outside that closure. This only
   declines substitution, so it never moves a decoder past a guard. *)
let captured_data_key name arg body =
  let rec search captured t =
    let sub = search captured in
    match view t with
    | Lambda (v,b) -> v <> name && search true b
    | Apply (f,x) ->
        (captured && (match view f with
          | Apply (op,a) when view op = Builtin EqualsData ->
              view a = Var name || view x = Var name
          | _ -> false)) || sub f || sub x
    | Delay b | Force b -> sub b
    | Case (v,bs) -> sub v || List.exists sub bs
    | Constr (_,xs) -> List.exists sub xs
    | _ -> false
  in
  match view arg with
  | Apply (op,x) when view op = Builtin BData ->
      (match view x with Var _ -> search false body | _ -> false)
  | Apply (op,x) when view op = Builtin UnBData ->
      (* Keep the original cell visible to Compact.projections. *)
      (match view x, view body with
       | Var _, Apply (_,key) ->
           (match view key with
            | Apply (wrap,v) -> view wrap = Builtin BData && view v = Var name
            | _ -> false)
       | _ -> false)
  | _ -> false

(** Beta reduction for UPLC — single-pass, safe.
    Keeps captured Data keys, inlines other single uses and multi-use total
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
  | Constr (tag, fields) ->
      Constr (tag, List.map alpha_freshen_binders fields)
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
  | Constr (tag, fields) ->
      Constr
        (tag, List.map (uplc_subst_name_fresh_copies target arg) fields)
  | term -> term

(* Lane 86 r32 (review r30 B4): beta reduction with linear-time gates.
    Decisions are byte-exact with the naive traversal: the per-redex
    [count_name_uses]/[term_weight] walks are replaced by a use-count
    map built once per pass ([build_use_map], cap 4 covers every gate:
    0/1/2/3/4+) and an early-exit weight walk capped at the exact
    profitability bound ([weight_cap_for_uses]); gates evaluate in
    fail-fast order so a skipped redex costs O(1). Unchanged subterms
    come back physically equal (like [constant_fold_children]), so
    callers can test change in O(1). *)
(** A lambda in function position, under any number of [TLocated]
    provenance wrappers. The wrappers do not change evaluation, and
    source-located single-use lets are ordinary beta redexes. *)
let rec expose_lambda = function
  | TLocated (_, term) -> expose_lambda term
  | Lambda (name, body) -> Some (name, body)
  | _ -> None

(** Put [body'] back under the same [TLocated] wrappers as [f]. *)
let rec relocate_lambda f body' =
  match f with
  | TLocated (loc, term) -> TLocated (loc, relocate_lambda term body')
  | Lambda (name, _) -> Lambda (name, body')
  | _ -> f

let rec beta_reduce_mapped uses_map dirty = function
  | TLocated (loc, term) as orig ->
      let term' = beta_reduce_mapped uses_map dirty term in
      if term' == term then orig else TLocated (loc, term')
  | Apply (f, arg) as orig -> (
      match expose_lambda f with
      | None ->
          let f' = beta_reduce_mapped uses_map dirty f in
          let arg' = beta_reduce_mapped uses_map dirty arg in
          if f' == f && arg' == arg then orig else Apply (f', arg')
      | Some (name, body) ->
      let body' = beta_reduce_mapped uses_map dirty body in
      let arg' = beta_reduce_mapped uses_map dirty arg in
      let rebuilt () =
        let f' = if body' == body then f else relocate_lambda f body' in
        if f' == f && arg' == arg then orig else Apply (f', arg')
      in
      let uses =
        if !dirty then count_name_uses name body' else map_uses uses_map name
      in
      if uses < 1 then rebuilt ()
      else if
        (* Fail fast on size before any argument walk: a capped walk at
           the exact profitability bound decides multi-use inlining
           without reading a large argument (e.g. a join continuation).
           Single-use needs no weight walk at all. *)
        uses >= 2
        && not
             (is_inline_profitable
                ~weight:(term_weight_capped (weight_cap_for_uses uses) arg')
                ~uses)
      then rebuilt ()
      else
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
        (* Keep the historical gate order (strictness walk, then the
           traced totality query labelled by it) so debug traces match. *)
        let strict_first = occurs_strict_name name body' in
        let arg_is_total =
          if Totality.trace_active () then
            Totality.asked
              (if strict_first then "beta_profit" else "beta_strict")
              arg'
          else is_total arg'
        in
        let strictness_ok = arg_is_total || strict_first in
        (* Historical multi-use rule (see the pass docstring): a
           non-total argument never duplicates, even when duplication
           is byte-cheaper — duplicating partial decoders expands
           Blaster's proof-preparation workload. *)
        let multi_ok = uses = 1 || arg_is_total in
        (* Impure_io_mem safety: never inline an impure binding across
           other subterms — its observable order/multiplicity must stay
           exactly where the source put it. Pure args unaffected. *)
        let impure_ok = not (Uplc_ast.term_contains_impure arg') in
        if multi_ok && strictness_ok && impure_ok
           && not (captured_data_key name arg' body')
           && subst_name_is_safe name arg' body'
        then (
          (* Inline: either single use or small enough arg that
             duplication is cheaper than the let-binding overhead.
             Don't recurse into the result — the fixpoint loop handles it.
             M13: multi-use splices carry alpha-freshened binders. *)
          if uses = 1 then uplc_subst_name name arg' body'
          else (
            dirty := true;
            uplc_subst_name_fresh_copies name arg' body'))
        else rebuilt ())
  | Lambda (name, body) as orig ->
      let body' = beta_reduce_mapped uses_map dirty body in
      if body' == body then orig else Lambda (name, body')
  | Delay t as orig ->
      let t' = beta_reduce_mapped uses_map dirty t in
      if t' == t then orig else Delay t'
  | Force t as orig ->
      let t' = beta_reduce_mapped uses_map dirty t in
      if t' == t then orig else Force t'
  | Case (scrutinee, branches) as orig ->
      let scrutinee' = beta_reduce_mapped uses_map dirty scrutinee in
      let branches' = List.map (beta_reduce_mapped uses_map dirty) branches in
      if scrutinee' == scrutinee && List.for_all2 ( == ) branches' branches
      then orig
      else Case (scrutinee', branches')
  | Constr (tag, fields) as orig ->
      let fields' = List.map (beta_reduce_mapped uses_map dirty) fields in
      if List.for_all2 ( == ) fields' fields then orig
      else Constr (tag, fields')
  | term -> term

(** Entry point: build the use-count map once, then run the mapped pass.
    The [dirty] flag starts clear; a multi-use duplicating inline sets
    it, and later redexes in the same pass fall back to exact walks. *)
let beta_reduce term =
  beta_reduce_mapped (build_use_map 4 term) (ref false) term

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
  | Constr (_, fields) -> List.exists contains_error fields
  | Var _ | Constant _ | Builtin _ -> false

(** Lane 86 r32 (review r30 B4): dead binding elimination consulting
    a use-count map built once per pass instead of walking the body
    per redex. A mapped 0 is a true 0 (removals only decrease counts);
    a mapped hit with no actual use left merely defers the removal to
    the next fixpoint iteration, so the fixpoint is unchanged. *)
let rec eliminate_dead_bindings_mapped uses_map = function
  | TLocated (loc, term) as orig ->
      let term' = eliminate_dead_bindings_mapped uses_map term in
      if term' == term then orig else TLocated (loc, term')
  | Apply (Lambda (name, body), arg) as orig ->
      let body' = eliminate_dead_bindings_mapped uses_map body in
      let arg' = eliminate_dead_bindings_mapped uses_map arg in
      if map_uses uses_map name > 0 then
        (if body' == body && arg' == arg then orig
         else Apply (Lambda (name, body'), arg'))
      else if contains_error arg' then
        (if body' == body && arg' == arg then orig
         else Apply (Lambda (name, body'), arg'))  (* Keep: arg has intentional error paths *)
      else if Uplc_ast.term_contains_impure arg' then
        (if body' == body && arg' == arg then orig
         else Apply (Lambda (name, body'), arg'))  (* Keep: impure FFI effect *)
      else if not (Totality.asked "deadbind" arg') then
        (* DEF-A-03 / decision D-2: an arg with no literal [Error] node can
           still fail at runtime (unConstrData on attacker-controlled Data,
           headList [], divideInteger x 0 — anything hitting
           [builtin_may_fail]). Dropping the binding would turn an
           unconditional rejection into an acceptance. Keep unless the arg
           is provably total. Identity-preserving rebuild (like the arms
           above): the fixpoint converges on physical identity. *)
        (if body' == body && arg' == arg then orig
         else Apply (Lambda (name, body'), arg'))
      else
        body'  (* x unused, arg is total — safe to drop *)
  | Apply (f, x) as orig ->
      let f' = eliminate_dead_bindings_mapped uses_map f in
      let x' = eliminate_dead_bindings_mapped uses_map x in
      if f' == f && x' == x then orig else Apply (f', x')
  | Lambda (name, body) as orig ->
      let body' = eliminate_dead_bindings_mapped uses_map body in
      if body' == body then orig else Lambda (name, body')
  | Delay t as orig ->
      let t' = eliminate_dead_bindings_mapped uses_map t in
      if t' == t then orig else Delay t'
  | Force t as orig ->
      let t' = eliminate_dead_bindings_mapped uses_map t in
      if t' == t then orig else Force t'
  | Case (scrutinee, branches) as orig ->
      let scrutinee' = eliminate_dead_bindings_mapped uses_map scrutinee in
      let branches' = List.map (eliminate_dead_bindings_mapped uses_map) branches in
      if scrutinee' == scrutinee && List.for_all2 ( == ) branches' branches
      then orig
      else Case (scrutinee', branches')
  | Constr (tag, fields) as orig ->
      let fields' = List.map (eliminate_dead_bindings_mapped uses_map) fields in
      if List.for_all2 ( == ) fields' fields then orig
      else Constr (tag, fields')
  | term -> term

let eliminate_dead_bindings term =
  eliminate_dead_bindings_mapped (build_use_map 1 term) term

(** Run dead binding elimination to fixpoint.
    Lane 86 r32 (review r30 B4): physical identity converges the loop.
    [eliminate_dead_bindings_mapped] rebuilds only along changed paths
    (every arm returns its input physically intact when nothing
    changed), so [==] detects stability in O(1); the old structural
    [=] walked the whole (hundreds-of-knodes) term every round. *)
let eliminate_dead_bindings_fixpoint term =
  let rec go term =
    let term' = eliminate_dead_bindings term in
    if term' == term then term else go term'
  in
  go term

(** Force/Delay cancellation: Force(Delay(t)) → t.
    This pattern arises from TIf codegen which wraps branches in
    Delay for laziness then Forces the result. After inlining or
    simplification, the Force and Delay become adjacent and can
    be cancelled.
    Lane 86 r32 (review r30 B4): unchanged subterms come back physically
    equal (like the other linear passes), so callers can test change
    in O(1). *)
let rec eliminate_force_delay = function
  | TLocated (loc, term) as orig ->
      let term' = eliminate_force_delay term in
      if term' == term then orig else TLocated (loc, term')
  | Force (Delay t) -> eliminate_force_delay t
  | Apply (f, x) as orig ->
      let f' = eliminate_force_delay f in
      let x' = eliminate_force_delay x in
      if f' == f && x' == x then orig else Apply (f', x')
  | Lambda (name, body) as orig ->
      let body' = eliminate_force_delay body in
      if body' == body then orig else Lambda (name, body')
  | Delay t as orig ->
      let t' = eliminate_force_delay t in
      if t' == t then orig else Delay t'
  | Force t as orig ->
      let t' = eliminate_force_delay t in
      if t' == t then orig else Force t'
  | Case (scrutinee, branches) as orig ->
      let scrutinee' = eliminate_force_delay scrutinee in
      let branches' = List.map eliminate_force_delay branches in
      if scrutinee' == scrutinee && List.for_all2 ( == ) branches' branches
      then orig
      else Case (scrutinee', branches')
  | Constr (tag, fields) as orig ->
      let fields' = List.map eliminate_force_delay fields in
      if List.for_all2 ( == ) fields' fields then orig
      else Constr (tag, fields')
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
  | Apply (Apply ((Builtin op | TLocated (_, Builtin op)), left), right) ->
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
  | Constr (tag, fields) ->
      let fields' = List.map constant_fold fields in
      if List.for_all2 ( == ) fields' fields then term
      else Constr (tag, fields')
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
  (* CIP-85: a Constr allocates after evaluating all fields strictly;
     treating it as a non-value keeps [beta_reduce] from duplicating
     the allocation across multiple uses. *)
  | Apply _ | Force _ | Error | Case _ | Constr _ -> false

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
  | Constr (tag, fields) -> Constr (tag, List.map eta_reduce fields)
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
    | Lambda (x, body) when x <> f -> (
        match view body with
        | Apply (fv, inner) when var_is f fv -> (
            match view inner with
            | Lambda (v, app) when v <> x -> (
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
  | Constr (_, fields) ->
      List.fold_left
        (fun acc field -> acc + count_z_combinators field)
        0 fields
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
  | Constr (tag, fields) ->
      Constr (tag, List.map (replace_z_combinator z_name) fields)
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
      (* Check if the body is an if-then-else and x is used in only one branch.
         Lane 86 r32 (review r30 B4): the three branch counts exit early
         (0 vs >= 1 is all the gate needs) and the condition is checked
         first, so a used-in-condition binding skips the branch walks. *)
      (match body' with
       | Force (Apply (Apply (Apply (Force (Builtin IfThenElse), cond),
                              Delay then_br), Delay else_br)) ->
           (* Only one branch may use the variable, never the condition:
              decide with early-exit 0-vs->=1 counts, condition first. *)
           let target =
             if count_name_uses_capped 1 name cond > 0 then `Keep
             else if count_name_uses_capped 1 name then_br = 0 then
               if count_name_uses_capped 1 name else_br = 0 then `Keep
               else `Else
             else if count_name_uses_capped 1 name else_br > 0 then `Keep
             else `Then
           in
           (* The totality gate stays exactly where it was: floating the
              binding into a Delay'd branch defers the argument's
              evaluation, so only float total arguments. *)
           if target = `Keep || not (Totality.asked "float" arg')
              || Uplc_ast.term_contains_impure arg' then
             Apply (Lambda (name, body'), arg')
           else (
             match target with
             | `Then ->
                 (* Used only in then-branch: float binding into Delay *)
                 Force
                   (Apply
                      (Apply
                         (Apply (Force (Builtin IfThenElse), cond),
                          Delay (Apply (Lambda (name, then_br), arg'))),
                       Delay else_br))
             | `Else ->
                 (* Used only in else-branch: float binding into Delay *)
                 Force
                   (Apply
                      (Apply
                         (Apply (Force (Builtin IfThenElse), cond),
                          Delay then_br),
                       Delay (Apply (Lambda (name, else_br), arg'))))
             | `Keep -> Apply (Lambda (name, body'), arg'))
       | _ -> Apply (Lambda (name, body'), arg'))
  | Apply (f, x) -> Apply (float_lets_inward f, float_lets_inward x)
  | Lambda (name, body) -> Lambda (name, float_lets_inward body)
  | Delay t -> Delay (float_lets_inward t)
  | Force t -> Force (float_lets_inward t)
  | Case (scrutinee, branches) ->
      Case (float_lets_inward scrutinee, List.map float_lets_inward branches)
  | Constr (tag, fields) -> Constr (tag, List.map float_lets_inward fields)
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
    | Constr (_, fields) -> List.iter walk fields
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
  | Constr (tag, fields) ->
      Constr (tag, List.map (replace_forced_builtins name_map) fields)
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
  | Constr (tag, fs) ->
      let fs' = List.map f fs in
      if List.for_all2 ( == ) fs' fs then term else Constr (tag, fs')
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

(** Single definition lives in [Totality] (lane 34: shared with the
    totality rule); re-exported here for the PV11b static types. *)
let bool_returning_builtin = Totality.bool_returning_builtin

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
  | SConstr of int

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
  | UnValueData
  | CountSetBits | FindFirstSetBit | Ripemd_160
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
  | Bls12_381_millerLoop | Bls12_381_mulMlResult | Bls12_381_finalVerify
  | F32Add | F32Sub | F32Mul | F32Div | F32Lt
  | F64Add | F64Sub | F64Mul | F64Div | F64Lt | I32Add | I32Sub | I32Mul
  | I32DivS | I32DivU | I32RemS | I32RemU | I32And | I32Or | I32Xor | I32Shl
  | I32ShrU | I32Sar | FixedMul16 | FixedDiv16 ->
      Some 2
  (* Plutus' real chooseData arity: the scrutinee plus FIVE branches.
     The in-tree O1 7-argument emission (data plus six lambdas) is
     deliberately unknown here, so it never acquires a static type. *)
  | ChooseData -> Some 6
  | SliceByteString | VerifyEd25519Signature
  | VerifyEcdsaSecp256k1Signature | VerifySchnorrSecp256k1Signature
  | AndByteString | OrByteString | XorByteString | WriteBitByteString
  | IntegerToByteString | ExpModInteger | LookupCoin ->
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
    | CountSetBits | FindFirstSetBit | ExpModInteger
    | F32Add | F32Sub | F32Mul | F32Div
    | F64Add | F64Sub | F64Mul | F64Div
    | UnIData ->
        Some SInt
    | AppendByteString | ConsByteString | SliceByteString | Sha2_256
    | Sha3_256 | Blake2b_256 | Blake2b_224 | Keccak_256 | Ripemd_160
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
    (* Real-arity chooseData returns exactly one of its branches, so a
       6-argument application whose five branches share a known type
       has that type — notably the R1 result (five Bool branches) is
       a known Bool, so [pv11case] and [lazycase] still apply to the
       kind checks that consume it. The scrutinee type is not
       required: a non-Data scrutinee fails identically on both sides
       of every consumer rewrite. The 7-argument emission never
       reaches this rule ([static_arity] gives it no arity). *)
    | ChooseData -> (
        match arg_tys with
        | [ _; b0; b1; b2; b3; b4 ] -> (
            match (b0, b1, b2, b3, b4) with
            | ( Some t0,
                Some t1,
                Some t2,
                Some t3,
                Some t4 )
              when t0 = t1 && t1 = t2 && t2 = t3 && t3 = t4 ->
                Some t0
            | _ -> None)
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
  | _, Constr (tag, _) -> Some (SConstr tag)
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
               preserved on rebuild. The environment is inferred from
               the REWRITTEN argument [x'] (the term actually emitted
               below): rewriting can expose type information the
               original lacks — e.g. lazycase turns [force (case ...)]
               (opaque to [typeof_env]) into a known-Bool case — and
               typing [x] would leave a body site for a second
               application, breaking idempotence. *)
            let env_body =
              match typeof_env env x' with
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
    | Constr (tag, fs) ->
        let fs' = List.map (map_with_env env try_node) fs in
        if List.for_all2 ( == ) fs' fs then term else Constr (tag, fs')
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

(** The input of an encode/decode pair is still evaluated exactly once.
    Only cancel when its *native* type is known. In particular, do not
    erase a decoder applied to arbitrary Data, or infer the list element
    type from a bare variable. *)
let cancel_data_roundtrips term =
  let attempt env node =
    match node with
    | Apply (decode, encoded) ->
        (match snd (strip_outer_loc encoded) with
        | Apply (encode, x) ->
            let input =
              match forced_builtin_head decode, forced_builtin_head encode with
              | Some (UnListData, 0), Some (ListData, 0) -> Some (SList (Some SData))
              | Some (UnIData, 0), Some (IData, 0) -> Some SInt
              | Some (UnBData, 0), Some (BData, 0) -> Some SBS
              | _ -> None
            in
            (match input with
            | Some t when typeof_env env x = Some t -> Some x
            | _ -> None)
        | _ -> None)
    | _ -> None
  in
  map_with_env [] attempt term

(** A condition known to evaluate to a Bool: bool constants and
    saturated Bool-returning builtin applications as before, plus
    variables bound (through beta redexes) to known-Bool expressions.
    Anything else (notably a variable of unknown type or an Integer)
    must not be rewritten: case on a non-Bool scrutinee picks a branch
    where ifThenElse fails. *)
let is_known_bool_condition env term =
  (* Decoder cases apply two implicit arguments on pairs and nonempty
     lists. Prove the result after those applications, independently for
     every returning arm. A rejecting arm stays in place. Never infer
     the arity of an unknown scrutinee from a branch's syntax. *)
  let rec returns_bool env t =
    match strip_outer_loc t with
    | _, Case (s, arms) ->
        let branch components t =
          match strip_outer_loc t, components with
          | (_, Error), _ -> true
          | _, None -> returns_bool env t
          | (_, Lambda ((Name _ as a), inner)), Some (ta, tb) ->
              (match strip_outer_loc inner with
               | _, Lambda ((Name _ as b), body) ->
                   let env = (a, ta) :: remove_name a env in
                   returns_bool ((b, tb) :: remove_name b env) body
               | _ -> false)
          | _ -> false
        in
        (match typeof_env env s, arms with
         | Some (SPair (a, b)), [pair] -> branch (Some (a, b)) pair
         | Some (SList (Some elt) as xs), cons :: ([] | [_] as nil) ->
             branch (Some (elt, xs)) cons && List.for_all (branch None) nil
         | Some (SBool | SInt), _ :: _ -> List.for_all (branch None) arms
         | _ -> typeof_env env t = Some SBool)
    | _ -> typeof_env env t = Some SBool
  in
  returns_bool env term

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

(** O3-only Bool-case delay elision (lazycase): [(force (case C (delay
    A) (delay B)))] becomes [(case C A B)], and the one-branch form
    [(force (case C (delay A)))] becomes [(case C A)] — but ONLY when
    [C] is statically known to evaluate to a Bool
    ([is_known_bool_condition], the PV11b static types) and EVERY
    branch is a [Delay].

    SOUNDNESS (probed against pluc 0.2.0): a Bool [case] passes no
    arguments to the selected branch and evaluates only that branch —
    [(case (con bool True) (error) (con integer 1))] gives 1 while
    [(case (con bool True) (con integer 0) (error))] fails with the
    error term, and [(force (case (con bool True) (delay (error))
    (delay (con integer 1))))] gives 1. The branch count is unchanged,
    so the selected branch is the same before and after ([False]
    takes branch 0 with one or two branches, [True] takes branch 1
    with two); forcing the selected delay evaluates exactly the same
    term as taking the bare branch, and the unselected branches stay
    unevaluated on both sides.

    REFUSED (unsound or unknown): every scrutinee that is not a known
    Bool — notably values whose branches receive fields (pair, list
    cons, Constr/SOP, Data): a delayed branch applied to fields fails
    where the bare term would not. Also refused: an unknown-type
    scrutinee, a branch that is not a [Delay], a branch count other
    than one or two, and a [Force] not directly over the [Case].

    Each elided site saves 12 bits in the flat encoding (one force
    and two delay nodes) and one force plus one delay CEK step (32,000
    CPU, 200 memory) every time it runs.

    Source locations: the outer [Force]'s location (or, when the force
    itself carries none, the one between the force and the case) stays
    on the rebuilt [Case], and each removed [Delay]'s outer location
    stays on its unwrapped branch, so [uplc.map] stays consistent. *)
let try_bool_case_delay_elision env node =
  let outer_loc, bare = strip_outer_loc node in
  match bare with
  | Force t -> (
      let case_loc, case_bare = strip_outer_loc t in
      match case_bare with
      | Case (c, branches)
        when
          (List.length branches = 1 || List.length branches = 2)
          && is_known_bool_condition env c -> (
          let unwrap_branch branch =
            match strip_outer_loc branch with
            | loc, Delay inner -> Some (with_outer_loc loc inner)
            | _ -> None
          in
          let unwrapped = List.map unwrap_branch branches in
          if List.for_all Option.is_some unwrapped then
            let branches' = List.map Option.get unwrapped in
            let loc =
              match outer_loc with Some _ -> outer_loc | None -> case_loc
            in
            Some (with_outer_loc loc (Case (c, branches')))
          else None)
      | _ -> None)
  | _ -> None

(** Bottom-up with the beta-redex environment (see [map_with_env]):
    children first, then try this node. *)
let bool_case_delay_elision term =
  map_with_env [] try_bool_case_delay_elision term

(** Case-scrutinee fusion (O3, disable name ["casefuse"]). Three
    flat-size-guarded rules; a rule fires only when the
    [factor_flat_bits] estimate strictly decreases, so duplication
    is never speculative:

    R1 scrutinee beta: [(lam x (case x bs))] A becomes [(case A bs)]
    when [x] occurs exactly once in the body (the scrutinee).
    Sound: a case evaluates its scrutinee once, strictly before any
    branch, exactly as the application evaluated [A] before the body.

    R2 case-case fusion: [(case (case s bs) ts)] becomes
    [(case s bs')] ONLY when every inner branch is a constant
    [(con bool b)] (all bool) or [(constr k [])] (all nullary
    constr), selecting [ts[tag]] (applied to no fields); or in the
    minting shape, when [s] is a known Bool with exactly two inner
    branches that are each constant or known-Bool — a non-constant
    known-Bool branch becomes [(case bi ts)], keeping its own
    dispatch. Any other inner branch REFUSES the fusion: wrapping
    it as [(case bi ts)] is unsound for a Data inner case, whose
    branches are lambdas awaiting the scrutinee's fields (casing
    the lambda itself traps where the original applies it), and a
    fielded [(constr k fields)] branch would drop/misapply its
    fields in a tag fold. A fielded-constr literal inner scrutinee
    likewise refuses (its bare branches would have been applied to
    the fields). Sound: the inner case selects exactly one branch,
    whose value then selects in the outer case; constant branches
    fold by their tag, known-Bool branches re-dispatch through the
    same outer case, and no branch is ever applied to fields on
    either side (bool case, or nullary variants applied to zero
    arguments).

    R3 constr-field inline: [(lam x (constr k [..; x; ..]))] A becomes
    the constr with [A] at [x]'s single field, when every preceding
    field is [is_total]. Sound: constr fields evaluate strictly
    left-to-right, so [A] still evaluates after exactly the fields
    that preceded it (all total, hence non-failing) and before the
    following fields, as in the application. *)

let const_case_index = function
  | Constant (Bool b) -> Some (if b then 1 else 0)
  | Constr (tag, []) when tag >= 0 -> Some tag
  | _ -> None

let try_case_scrutinee_fusion env node =
  let outer_loc, bare = strip_outer_loc node in
  let with_loc t = with_outer_loc outer_loc t in
  let smaller result =
    if factor_flat_bits result < factor_flat_bits node then Some result
    else None
  in
  match bare with
  | Apply (f, a) -> (
      let _, fbare = strip_outer_loc f in
      match fbare with
      | Lambda (x, body) when count_name_uses x body = 1 -> (
          let _, bbare = strip_outer_loc body in
          match bbare with
          | Case (s, branches) -> (
              match strip_outer_loc s with
              | _, Var v when v = x ->
                  smaller (with_loc (Case (a, branches)))
              | _ -> None)
          | Constr (tag, fields) -> (
              let rec find i = function
                | [] -> None
                | fld :: rest -> (
                    match strip_outer_loc fld with
                    | _, Var v when v = x ->
                        if
                          List.for_all is_total
                            (List.filteri (fun j _ -> j < i) fields)
                        then Some i
                        else None
                    | _ -> find (i + 1) rest)
              in
              match find 0 fields with
              | Some idx ->
                  smaller
                    (with_loc
                       (Constr
                          ( tag,
                            List.mapi
                              (fun i fld -> if i = idx then a else fld)
                              fields )))
              | None -> None)
          | _ -> None)
      | _ -> None)
  | Case (s, branches) -> (
      match strip_outer_loc s with
      | _, Case (s', inner_branches) ->
          (* Refuse a fielded-constr literal scrutinee: its inner
             branches would be applied to the fields, so no bare
             constant fold is sound. Admit either (a) EVERY inner
             branch a bool/nullary-constr constant of one kind, folded
             by tag, or (b) the minting shape: the inner scrutinee is
             a known Bool ([is_known_bool_condition]) with exactly two
             branches, each constant or itself known-Bool — a
             non-constant known-Bool branch keeps its dispatch as
             [(case bi ts)], evaluating exactly once on the selected
             path just as the original outer case did. Any other
             branch (field lambda of a Data case, unknown type)
             refuses: wrapping it would trap where the original
             applies it. *)
          let fielded_scrutinee =
            match strip_outer_loc s' with
            | _, Constr (_, fields) -> fields <> []
            | _ -> false
          in
          let const_kind b =
            match view b with
            | Constant (Bool _) -> Some 0
            | Constr (_, []) -> Some 1
            | _ -> None
          in
          let kinds = List.map const_kind inner_branches in
          let uniform_kind =
            match kinds with
            | [] -> false
            | k0 :: _ -> List.for_all (fun k -> k = k0) kinds
          in
          let known_bool_shape =
            List.length inner_branches = 2
            && is_known_bool_condition env s'
            && List.for_all
                 (fun b ->
                   const_case_index (view b) <> None
                   || is_known_bool_condition env b)
                 inner_branches
          in
          if fielded_scrutinee || not (uniform_kind || known_bool_shape)
          then None
          else
            let fused =
              List.map
                (fun b ->
                  match const_case_index (view b) with
                  | Some idx -> List.nth_opt branches idx
                  | None ->
                      if known_bool_shape then
                        Some (with_loc (Case (b, branches)))
                      else None)
                inner_branches
            in
            if List.for_all Option.is_some fused then
              smaller
                (with_loc (Case (s', List.map Option.get fused)))
            else None
      | _ -> None)
  | _ -> None

let case_scrutinee_fusion term =
  map_with_env [] try_case_scrutinee_fusion term

(** O3-only chooseData kind-test rewrite (choosedata,
    [CABOL_DEBUG_UPLC_DISABLE] name ["choosedata"]).

    The in-tree O1 emission uses the 7-argument convention
    ([codegen_textual.ml PChooseData]): [(force (builtin chooseData))
    d (lam x0 c0) .. (lam x5 c5)] where every branch is a lambda that
    ignores its argument. Plutus' real chooseData has arity 6 (the
    Data plus FIVE branches: constr, map, list, int, bytestring) and
    returns the selected branch value; the 7th term argument is then
    an ordinary application of that value. Two rules, R1 first:

    R1: [(builtin equalsInteger) X k] and the argument-swapped form
    [(builtin equalsInteger) k X], where [X] is the 7-argument shape
    above with every [ci], [i] = 0..5, an integer constant and [k]
    an integer constant, becomes [(force (builtin chooseData)) d
    (con bool (c0 = k)) .. (con bool (c4 = k))]. The sixth body
    [c5] must also be an integer constant even though it is
    dropped: otherwise the rewrite changes [is_total] of the term
    (see below) and dead-binding cleanup can erase an unused kind
    test, turning a failure into a success.

    TOTALITY RULE: the pass must never change [is_total] of a
    rewritten term. Every accepted shape is total on both sides
    (all six branch bodies are constants, hence values; the
    consumed builtins are modelled total), so dropping the sixth
    branch and the equalsInteger layer preserves totality. Every
    refused shape is left physically unchanged, so totality is
    trivially preserved there too.

    R2: the 7-argument shape with every [ci] a constant (any type),
    when R1 does not apply, becomes [(force (builtin chooseData)) d
    c0 .. c4].

    SOUNDNESS (probed against pluc 0.2.0): the real builtin selects
    branch [i] by the kind of [d] ([i] in 0..4; the sixth lambda is
    never selected — it is the argument of the selected one), and the
    selected lambda ignores its argument and returns the constant
    [ci]. So the old value is exactly [ci] (R2), respectively
    [(ci = k)] (R1, since the old program compares the kind index
    against [k]). Constants are values: passing them eagerly as the
    five branch arguments evaluates nothing new — no new failure or
    divergence — and the unselected branches stay unevaluated on both
    sides. The dropped sixth branch is unreachable from a Data
    scrutinee; a non-Data scrutinee fails identically before and
    after.

    REFUSED (left physically unchanged): a branch that is not a
    lambda over a constant — a delay (the old program applies the
    selected branch and fails on a non-function where the bare delay
    would succeed), an error, a body that uses its parameter, or any
    other non-constant body (eager evaluation could fail or diverge
    where the old program never evaluates that branch); a chooseData
    with other than 7 term arguments (6 is the rewritten or foreign
    form, 8 or more is over-applied and fails in pluc — and a
    7-argument site in head position of a further application, the
    prefix of such an over-applied spine, is likewise refused); a
    head that is not exactly one force over [(builtin chooseData)]
    (bare or
    over-forced heads fail in pluc while the rewritten form could
    succeed); a non-constant [k] (R1 cannot fold the comparison —
    the inner site independently gets the R2 form).

    Each rewritten site saves about 20 flat bytes (six lambdas and
    the equalsInteger node, minus five bare constants) plus the
    builtin-application CEK steps of the removed layer.

    Source locations: the rewritten application keeps the outer
    consumed node's location (the equalsInteger for R1, the
    chooseData application for R2; as with [lazycase], an inner
    consumed node's location is dropped), and each new branch keeps
    its old lambda's location wrapped around the constant's own
    location. The traversal is top-down — R1 is tried at a node
    before descending — so an R1 candidate's inner site is never
    R2-rewritten first (bottom-up would destroy the 7-argument shape
    the parent R1 needs). Outputs contain no 7-argument shape, so one
    application is idempotent. Matching is purely syntactic (no
    [typeof_env] queries), so there is no environment-staleness
    concern. *)
let choosedata_head term =
  match forced_builtin_head term with
  | Some (ChooseData, 1) -> true
  | _ -> false

let equals_integer_head term =
  match forced_builtin_head term with
  | Some (EqualsInteger, 0) -> true
  | _ -> false

(** An in-tree emission branch [(lam x BODY)]: [Some (lam_loc,
    body)] with wrappers kept on [body]. *)
let match_choose_branch branch =
  match strip_outer_loc branch with
  | lam_loc, Lambda (_, body) -> Some (lam_loc, body)
  | _ -> None

let const_of_branch body =
  match strip_outer_loc body with _, Constant c -> Some c | _ -> None

(** The 7-argument emission: [Some (head, d, (lam_loc, body)
    list)] with exactly six lambda branches. *)
let match_choose7 term =
  match apply_spine term with
  | head, args
    when List.length args = 7 && choosedata_head head -> (
      match List.map match_choose_branch (List.tl args) with
      | [ b0; b1; b2; b3; b4; b5 ]
        when List.for_all Option.is_some [ b0; b1; b2; b3; b4; b5 ] ->
          Some (head, List.hd args, List.map Option.get [ b0; b1; b2; b3; b4; b5 ])
      | _ -> None)
  | _ -> None

let int_of_branch body =
  match const_of_branch body with
  | Some (Integer z) -> Some z
  | _ -> None

(** Try the R1 kind-test fold at one node: [Some (chead, d,
    bools)] with the original chooseData head and scrutinee and the
    five new Bool branch bodies. Either argument order. All SIX
    branch bodies must be integer constants (the sixth is dropped
    but still checked): otherwise the rewrite would change
    [is_total] of the term, letting dead-binding cleanup erase an
    unused kind test and turn a failure into a success. *)
let match_r1 node =
  match apply_spine node with
  | head, [ a; b ] when equals_integer_head head -> (
      let sided x k =
        match (match_choose7 x, strip_outer_loc k) with
        | ( Some (chead, d, [ b0; b1; b2; b3; b4; b5 ]),
            (_, Constant (Integer kval)) ) -> (
            let first5 = [ b0; b1; b2; b3; b4 ] in
            match
              ( List.map (fun (_, body) -> int_of_branch body) first5,
                int_of_branch (snd b5) )
            with
            | ( [ c0; c1; c2; c3; c4 ],
                Some _ )
              when List.for_all Option.is_some [ c0; c1; c2; c3; c4 ] ->
                let ints = List.map Option.get [ c0; c1; c2; c3; c4 ] in
                let bools =
                  List.map2
                    (fun (lam_loc, body) ci ->
                      match strip_outer_loc body with
                      | const_loc, Constant (Integer _) ->
                          with_outer_loc lam_loc
                            (with_outer_loc const_loc
                               (Constant (Bool (Z.equal ci kval))))
                      | _ -> assert false (* [int_of_branch] just matched *))
                    first5 ints
                in
                Some (chead, d, bools)
            | _ -> None)
        | _ -> None
      in
      (match sided a b with Some _ as r -> r | None -> sided b a))
  | _ -> None

(** A branch body usable by R2: any constant, wrappers kept. *)
let is_const_body body =
  match strip_outer_loc body with _, Constant _ -> true | _ -> false

(** Try the R2 lambda-drop at one node: [Some (head, d, consts)]
    with the five unwrapped constant branches (each keeps its own
    wrappers under its old lambda's location). *)
let match_r2 node =
  match match_choose7 node with
  | Some (chead, d, branches) -> (
      match branches with
      | [ _; _; _; _; _; _ ]
        when List.for_all (fun (_, body) -> is_const_body body) branches ->
          let consts =
            List.map
              (fun (lam_loc, body) -> with_outer_loc lam_loc body)
              (List.filteri (fun i _ -> i < 5) branches)
          in
          Some (chead, d, consts)
      | _ -> None)
  | None -> None

(** Build [(force (builtin chooseData)) d b0 .. b4] reusing the
    original head and scrutinee (their locations survive), wrapped in
    the outer consumed node's location. *)
let rebuild_choose6 outer chead d branches =
  let spine = List.fold_left (fun acc b -> Apply (acc, b)) chead (d :: branches) in
  with_outer_loc outer spine

(** Top-down: try R1 then R2 at this node (R1 priority: a rewritten
    parent is never revisited as an R2 child), then descend — into
    the rebuilt node when a rule fired (the scrutinee may nest
    further sites), else into the original children. Physical
    identity is preserved when nothing changes.

    A node in head position of a further application ([head_pos])
    is never rewritten: a 7-argument site there is the prefix of an
    over-applied spine, which fails in pluc, so the refused
    over-application shape stays byte-identical (nested sites inside
    the scrutinee are still visited normally). *)
let rec choosedata_rewrite_at ~head_pos term =
  let outer, _ = strip_outer_loc term in
  let rewritten =
    if head_pos then None
    else
      match match_r1 term with
      | Some (chead, d, bools) -> Some (rebuild_choose6 outer chead d bools)
      | None -> (
          match match_r2 term with
          | Some (chead, d, consts) -> Some (rebuild_choose6 outer chead d consts)
          | None -> None)
  in
  (match rewritten with
  | Some rw -> choosedata_descend_at ~head_pos:false rw
  | None -> choosedata_descend_at ~head_pos term)

and choosedata_descend_at ~head_pos term =
  match term with
  | TLocated (loc, inner) ->
      let inner' = choosedata_rewrite_at ~head_pos inner in
      if inner' == inner then term else TLocated (loc, inner')
  | Apply (f, x) ->
      let f' = choosedata_rewrite_at ~head_pos:true f
      and x' = choosedata_rewrite_at ~head_pos:false x in
      if f' == f && x' == x then term else Apply (f', x')
  | Lambda (n, body) ->
      let body' = choosedata_rewrite_at ~head_pos:false body in
      if body' == body then term else Lambda (n, body')
  | Delay t ->
      let t' = choosedata_rewrite_at ~head_pos:false t in
      if t' == t then term else Delay t'
  | Force t ->
      let t' = choosedata_rewrite_at ~head_pos:false t in
      if t' == t then term else Force t'
  | Case (c, bs) ->
      let c' = choosedata_rewrite_at ~head_pos:false c in
      let bs' = List.map (choosedata_rewrite_at ~head_pos:false) bs in
      if c' == c && List.for_all2 ( == ) bs' bs then term else Case (c', bs')
  | Constr (tag, fs) ->
      let fs' = List.map (choosedata_rewrite_at ~head_pos:false) fs in
      if List.for_all2 ( == ) fs' fs then term else Constr (tag, fs')
  | (Var _ | Constant _ | Error | Builtin _) as leaf -> leaf

(** O3-only entry point (see the block comment above). *)
let choosedata_kind_test term = choosedata_rewrite_at ~head_pos:false term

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
  | _, Constr (_, fs) ->
      (* Fields are strict: guaranteed position is preserved. *)
      List.fold_left
        (fun acc f -> acc + count_uncond_projs target shadowed guaranteed f)
        0 fs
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
  | _, Constr (_, fs) ->
      List.fold_left
        (fun acc f -> acc + count_all_projs target shadowed f)
        0 fs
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
    | _, Constr (_, fs) -> List.iter walk fs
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
  | _, Constr (_, fs) ->
      let rec loop = function
        | [] -> None
        | f :: rest -> (
            match first_read_arg_loc target excluded f with
            | Some _ as found -> found
            | None -> loop rest)
      in
      loop fs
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
    free variables up to consistent renaming, [TLocated] transparent)
    are abstracted into one shared definition applied at each occurrence
    site: [f = (lam p1 ... (lam pn t'))] bound once just inside the
    forced-builtin prelude, every occurrence replaced by [[f v1 ... vn]]
    with the occurrence's own variables in first-appearance slot order
    (a closed body takes one dummy unit parameter, so the shared
    definition is always a value and the let never evaluates it
    eagerly). Occurrences that differ only in which free variables they
    use share one helper; a different free-variable structure (different
    slot count or different slot sharing, e.g. [g x x] vs [g x y]) is a
    different key and never groups.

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
    only when that saving is positive (the 48-bit margin from the
    round-2 model was removed in R4: the fee rule now carries the
    conservatism). Candidates are
    chosen greedily, largest saving first, and counts are recomputed
    from scratch after each choice, so overlapping candidates resolve
    without double-counting (same-key occurrences can never nest: a
    proper subterm is strictly smaller, hence a different key).

    CEK guard (rounds 4-5, N = 32 typical-transaction policy, user
    decision 2026-10-24): each call of a [k]-parameter shared
    definition adds [3*k] measured machine steps plus the 3-step
    definition binding once (fixed-pluc fit, k = 1..8), at 16,000 CPU
    + 100 memory per step (6.9236 lovelace); both sides go through the
    fee formula (script byte 44 lovelace). A candidate is factored
    only when [bytes_saved * 44] covers the added steps times the
    summed occurrence multiplicities plus the binding. Multiplicity of
    an occurrence is an upper bound on its executions per script run:
    the product over enclosing re-entrant contexts (structurally
    identified fixpoint/Z loop bodies count 32 per level, nested
    levels multiplying), with one-shot lambdas/delays summing their
    use-site multiplicities. A plain alias shares its source's count
    (every force/call of [let a = v] adds to [v]); computed carriers
    (conditionals, cases, pairs, applications, forwarding parameters)
    credit their resolved sources; closures handed to resolvable
    callees carry the receiving parameter's invocation count (use
    sites times loop multiplicities times the callee entry); anything
    unresolvable — forwarded, stored, returned or partially applied
    closures with opaque receivers, unresolvable carriers, overflow,
    non-convergence — refuses ([None] flows through the whole
    profitability decision). A candidate whose added CEK fee exceeds
    its byte saving is declined.

    Source maps: the call keeps the occurrence's outermost location,
    and each argument variable keeps its occurrence-site span when the
    occurrence locates it (the shared body keeps only the first
    occurrence's spans, so without this every other occurrence's
    variable uses would vanish from the map); the map stays valid V3.
    Only [Lambda]/[Apply] nodes are introduced, so the evaluator and
    tracer need no change. *)


(* Flat bit-cost model and fee prices now live in [Factor_model] (lane 43: one cost model shared with the post-factor pass). *)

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

(** Every non-location node contributes at least the four tag bits.
    Stop as soon as those alone meet the eligibility floor. Short
    trees still need the exact model (e.g. a large bytes constant).
    Profitability and ranking always use the full width. *)
let meets_factor_floor term =
  let rec count remaining t =
    if remaining <= 0 then 0
    else
      match t with
      | TLocated (_, t) -> count remaining t
      | Lambda (_, b) | Delay b | Force b -> count (remaining - 4) b
      | Apply (a, b) -> count (count (remaining - 4) a) b
      | Case (a, bs) -> fields (count (remaining - 4) a) bs
      | Constr (_, bs) -> fields (remaining - 4) bs
      | Var _ | Constant _ | Builtin _ | Error -> remaining - 4
  and fields remaining = function
    | _ when remaining <= 0 -> 0
    | [] -> remaining
    | t :: ts -> fields (count remaining t) ts
  in
  count min_factor_bits term <= 0 || factor_flat_bits term >= min_factor_bits

(** Grouping key for the factoring pass. Bound variables canonicalize
    per root exactly like [Cse.normalize_term] (one counter per call,
    so sibling scopes never collide); free [DeBruijn] indices stay
    literal (position-dependent: refused as parameters downstream);
    prelude names stay literal (visible at the shared definition
    site); every other free name becomes a first-appearance slot. Two
    roots share a key exactly when they have the same shape over the
    same free-variable structure ([g x x] vs [g x y] differ;
    [g x y] vs [g y x] share, soundly, by positional call arguments).
    [TLocated] wrappers are absent from keys.

    Slots are a separate constructor ([FKSlot]), never a [Name]: the
    old term keys mapped a slot to [Name ("factor_free", slot)], which
    collides with a literal program name whenever the prelude (or any
    binder) uses that name. Concretely, a forced [headList] prelude
    binding named [Name ("factor_free", 0)] stays literal while
    another occurrence's first free variable maps to slot 0, so two
    different shapes share one key and the rewrite feeds the wrong
    value to the prelude call (round-3 review B1). Constructor
    separation makes that conflation unrepresentable: no program name,
    present or future, inhabits [FKSlot]. *)
type factor_key =
  | FKBound of int  (** canonicalized bound variable *)
  | FKPrelude of name  (** literal prelude reference *)
  | FKSlot of int  (** free-variable parameter slot (first-appearance) *)
  | FKFreeDb of int  (** literal free de Bruijn index *)
  | FKConst of constant
  | FKBuiltin of default_fun
  | FKError
  | FKLambda of int * factor_key
  | FKApply of factor_key * factor_key
  | FKDelay of factor_key
  | FKForce of factor_key
  | FKCase of factor_key * factor_key list
  | FKConstr of int * factor_key list

(** Structural comparison for grouping keys, mirroring
    [Cse.compare_term]'s constructor order (the order itself is
    arbitrary; only totality matters). *)
let compare_factor_name a b =
  match (a, b) with
  | DeBruijn i, DeBruijn j -> Int.compare i j
  | Name (s1, u1), Name (s2, u2) ->
      let by_text = String.compare s1 s2 in
      if by_text <> 0 then by_text else Int.compare u1 u2
  | Name _, DeBruijn _ -> -1
  | DeBruijn _, Name _ -> 1

let rec compare_factor_key a b =
  match (a, b) with
  | FKBound x, FKBound y -> Int.compare x y
  | FKBound _, _ -> -1 | _, FKBound _ -> 1
  | FKPrelude x, FKPrelude y -> compare_factor_name x y
  | FKPrelude _, _ -> -1 | _, FKPrelude _ -> 1
  | FKSlot x, FKSlot y -> Int.compare x y
  | FKSlot _, _ -> -1 | _, FKSlot _ -> 1
  | FKFreeDb x, FKFreeDb y -> Int.compare x y
  | FKFreeDb _, _ -> -1 | _, FKFreeDb _ -> 1
  | FKConst x, FKConst y -> Stdlib.compare x y
  | FKConst _, _ -> -1 | _, FKConst _ -> 1
  | FKBuiltin x, FKBuiltin y -> Stdlib.compare x y
  | FKBuiltin _, _ -> -1 | _, FKBuiltin _ -> 1
  | FKError, FKError -> 0
  | FKError, _ -> -1 | _, FKError -> 1
  | FKLambda (i1, b1), FKLambda (i2, b2) ->
      let c = Int.compare i1 i2 in
      if c <> 0 then c else compare_factor_key b1 b2
  | FKLambda _, _ -> -1 | _, FKLambda _ -> 1
  | FKApply (f1, x1), FKApply (f2, x2) ->
      let c = compare_factor_key f1 f2 in
      if c <> 0 then c else compare_factor_key x1 x2
  | FKApply _, _ -> -1 | _, FKApply _ -> 1
  | FKDelay t1, FKDelay t2 -> compare_factor_key t1 t2
  | FKDelay _, _ -> -1 | _, FKDelay _ -> 1
  | FKForce t1, FKForce t2 -> compare_factor_key t1 t2
  | FKForce _, _ -> -1 | _, FKForce _ -> 1
  | FKCase (c1, bs1), FKCase (c2, bs2) ->
      let c = compare_factor_key c1 c2 in
      if c <> 0 then c else compare_factor_key_list bs1 bs2
  | FKCase _, _ -> -1 | _, FKCase _ -> 1
  | FKConstr (t1, fs1), FKConstr (t2, fs2) ->
      let c = Int.compare t1 t2 in
      if c <> 0 then c else compare_factor_key_list fs1 fs2

and compare_factor_key_list a b =
  match (a, b) with
  | [], [] -> 0
  | [], _ -> -1
  | _, [] -> 1
  | x1 :: rest1, x2 :: rest2 ->
      let c = compare_factor_key x1 x2 in
      if c <> 0 then c else compare_factor_key_list rest1 rest2

(** Grouping key uniting both factoring modes: exact free-name
    identity (the [factorfree] fallback, i.e. the pre-round-2 key) or
    the free-variable-parameterized shape key. One map serves both;
    only one variant occurs per run. *)
type factor_group_key =
  | GExact of term
  | GParam of factor_key

let compare_factor_group_key a b =
  match (a, b) with
  | GExact x, GExact y -> Cse.compare_term x y
  | GParam x, GParam y -> compare_factor_key x y
  | GExact _, GParam _ -> -1
  | GParam _, GExact _ -> 1

module FactorGroupMap = Map.Make (struct
  type t = factor_group_key

  let compare = compare_factor_group_key
end)

(** Shape key plus free-variable slots of a candidate root (see
    [factor_key] for the atom mapping). [TLocated] wrappers are
    transparent to the key and carry no slot-ordering effect. *)
let factor_shape prelude_names term =
  let counter = ref 0 in
  let slots = ref [] and indices = ref NameUseMap.empty and next = ref 0 in
  let slot_of name =
    match NameUseMap.find_opt name !indices with
    | Some i -> i
    | None ->
        let i = !next in
        incr next;
        slots := name :: !slots;
        indices := NameUseMap.add name i !indices;
        i
  in
  let rec go bound_env = function
    | TLocated (_, t) -> go bound_env t
    | Var (Name _ as name) -> (
        match NameUseMap.find_opt name bound_env with
        | Some canonical -> FKBound canonical
        | None ->
            if ExactNameSet.mem name prelude_names then FKPrelude name
            else FKSlot (slot_of name))
    | Var (DeBruijn i) -> FKFreeDb i
    | Lambda ((Name _ as name), body) ->
        let canonical = !counter in
        incr counter;
        FKLambda (canonical, go (NameUseMap.add name canonical bound_env) body)
    | Lambda (DeBruijn i, body) -> FKLambda (i, go bound_env body)
    (* Sequenced explicitly (never tuple components): slot assignment
       order must match [factor_occurrence_slots] exactly (function
       before argument, scrutinee before branches), or calls would pass
       arguments positionally swapped. *)
    | Apply (f, x) ->
        let f' = go bound_env f in
        let x' = go bound_env x in
        FKApply (f', x')
    | Delay t -> FKDelay (go bound_env t)
    | Force t -> FKForce (go bound_env t)
    | Case (scrutinee, branches) ->
        let scrutinee' = go bound_env scrutinee in
        let branches' = List.map (go bound_env) branches in
        FKCase (scrutinee', branches')
    | Constr (tag, fields) ->
        let fields' = List.map (go bound_env) fields in
        FKConstr (tag, fields')
    | Constant c -> FKConst c
    | Builtin b -> FKBuiltin b
    | Error -> FKError
  in
  (* Sequenced explicitly: tuple components evaluate in unspecified
     order, so reading [!slots] in the same tuple as [go] runs can
     observe the pre-traversal empty list. *)
  let key = go NameUseMap.empty term in
  (key, List.rev !slots)

(** First-appearance free-variable slots of one matched occurrence, in
    the same traversal order as [factor_shape] (each with its first
    occurrence-site span when located): the call passes these, in
    order, for the shared parameters. Bare variables carry no span. *)
let factor_occurrence_slots prelude_names term =
  let seen = ref [] in
  let add name loc =
    if not (List.exists (fun (seen_name, _) -> seen_name = name) !seen) then
      seen := !seen @ [ (name, loc) ]
  in
  let rec go bound = function
    | TLocated (loc, Var (Name _ as name)) ->
        if List.mem name bound then ()
        else if ExactNameSet.mem name prelude_names then ()
        else add name (Some loc)
    | TLocated (_, inner) -> go bound inner
    | Var (Name _ as name) ->
        if List.mem name bound then ()
        else if ExactNameSet.mem name prelude_names then ()
        else add name None
    | Var _ -> ()
    | Lambda (name, body) -> go (name :: bound) body
    | Apply (f, x) ->
        go bound f;
        go bound x
    | Delay t -> go bound t
    | Force t -> go bound t
    | Case (scrutinee, branches) ->
        go bound scrutinee;
        List.iter (go bound) branches
    | Constr (_, fields) -> List.iter (go bound) fields
    | Constant _ | Builtin _ | Error -> ()
  in
  go [] term;
  !seen

(** Whether the factoring pass groups by free-variable-parameterized shape
    ([factor_shape]) or falls back to exact free-name identity (the
    pre-round-2 key). The feature is on unless [factorfree] is listed in
    [CABOL_DEBUG_UPLC_DISABLE] (read on every query, like the pass gates
    above). The two round-2 multiplicity-analysis fixes ([factor_apply_flow]
    owner preservation, [fwd_value] [None] flow-through) follow the same
    gate, so a disabled run reproduces the r11 analysis exactly. *)
let factor_param_free () = pass_enabled "factorfree"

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
    | Constr (_, fields) -> List.iter walk fields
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
  | Constr (_, fs) -> List.exists (factor_self_call name) fs
  | Var _ | Constant _ | Builtin _ | Error -> false

(** Best profitable factoring candidate in [core]: the normalized key,
    its first occurrence, occurrence count, parameter count and
    estimated bit saving. Candidates with locally-bound free variables
    are fine — those variables become parameters — except the prelude
    names, which the shared definition sees directly. Shadowed-prelude
    uses (F3) are refused; recursive-body occurrences (F1) need a
    proven execution bound covering the added fee (round 4: the N =
    32 policy multiplicity with the measured 3k+3 step costs). *)
(** F1 recursion analysis and the fee rule (round 4: the N = 32
    typical-transaction policy, user decision 2026-10-24).

    The round-3 guard tried to PROVE execution bounds: static counter
    bounds from comparison/polarity threading, protocol-derived maxima
    from name-based ledger-list kinds and element sizes. Review round 2
    shows none of that is a proof (F1d: OR-conditions do not imply
    their parts, minimum over alternative paths undercounts, names are
    not provenance, one tail argument is not descent, several
    element-size premises are miscounted). Round 4 drops the whole
    bound inference and replaces it with the documented policy:
    factor inside re-entered code when the bytes saved cover the
    added steps for up to N = [factor_typical_loop_iterations] = 32
    iterations per loop level.

    Multiplicity of an occurrence is an UPPER BOUND on its executions
    per script run whenever every loop level runs at most 32 times
    (round 5, review R3):
    - the product over its enclosing re-entrant contexts: the body of
      a recursive or self-applied function (any structurally
      identified fixpoint/Z-combinator body) counts N = 32 per level;
      nested loops multiply (32 x 32). The policy 32 applies only to
      such structurally identified loop bodies, never as a blanket
      count for an escaping closure;
    - a lambda or delay bound once and used at m syntactic sites, none
      escaping, counts the sum of its use sites' multiplicities (a
      delay forced at 100 sites counts 100: delays are re-enterable
      computations, not data). A plain alias [let a = v] shares [v]'s
      count: every force/call of [a] adds to [v] (F1a). The data-once
      exemption applies only to values that provably cannot be a
      callable or a delay (constants, saturated first-order builtin
      applications and the like) — never to a variable, application,
      case, force or projection result. A computed result that may
      carry a delay/lambda (conditionals, cases, pairs, applications,
      forwarding parameters) credits its resolved sources, and poisons
      them when the sources cannot be resolved;
    - a closure handed to a resolvable callee carries the receiving
      parameter's invocation count (its use sites in the callee body
      times their loop multiplicities, times the callee's own
      multiplicity and static calls with that argument). Forwarded,
      stored, returned or partially applied closures whose receivers
      cannot be resolved refuse ([None]) (F1b). There is no
      linear-continuation exemption: forwarding a continuation to a
      helper, or an eager let argument that the callee resolution
      drops, both re-enter, so every escaping binder is recursive.

    A lambda [(lam N B)] is therefore RECURSIVE on re-entry evidence:
    self-application ([N ...] with [N] free in an argument), ANY
    escaping [lam] position (passed as a value, e.g. to a fixpoint
    combinator or a forwarding helper), a repeated binding, a recursive
    knot through the bound value, or a non-head use of a
    function-valued binding — iterated to a fixpoint, a [(N ...)]
    head-use inside a recursive body. Plain data flow (contexts,
    datums, lists passed as arguments) is not re-entry, so nested
    parameters, lazy bodies, top-level and branch lambdas stay out.
    Anything else counts as RECURSIVE, which is the sound direction.

    Candidates are factored only when the full added fee is covered:
      bytes_saved * 44 >= added_steps * 6.9236 * multiplicity,
    summed over all occurrences, plus the definition binding (3 steps)
    once — in every branch, including non-recursive candidates and
    closed-body dummy parameters. Per-call steps are the measured 3k
    for k parameters ([factor_steps_per_call]); the binding is the
    measured 3 ([factor_defn_binding_steps]). Delays bound once count
    their force sites (never one evaluation regardless of use count);
    provably strict data still evaluates once per binding evaluation.
    [None] from overflow, non-convergence, ambiguity or unresolved
    multiplicity flows through the whole profitability decision (F1c):
    unknown shapes, ambiguous (shadowed/multi-bound) binders, and
    overflow refuse. *)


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
  (* The consumer iterates in most-recent-update order. Index facts by
     exact name while walking and recover that order only at the two
     snapshots, without copying the association list at every use. *)
  let table = ref NameUseMap.empty and stamp = ref 0 in
  let update n facts =
    incr stamp;
    table := NameUseMap.add n (!stamp, facts) !table
  in
  let snapshot () =
    NameUseMap.bindings !table
    |> List.sort (fun (_, (a, _)) (_, (b, _)) -> Int.compare b a)
    |> List.map (fun (n, (_, facts)) -> (n, facts))
  in
  let find n =
    match NameUseMap.find_opt n !table with
    | Some (_, facts) -> facts
    | None -> empty_binder_facts
  in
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
        | Lambda _ when is_z_combinator f ->
            (* Round 6: an inline fixpoint application [Z step] is a
               loop site, not a let-binding: the combinator halves are
               code, and the step function is an escaping literal
               (never a bound value). *)
            walk `Safe f;
            walk (`Arg (None, Some 0)) x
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
    | Constr (_, fields) -> List.iter (walk `Other) fields
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  (* Second pass: uses. Binder atoms are skipped (the [name] in [lam]
     is never visited); free names are ignored (only bound names are
     classified). A use is a head ([(N ...)]), a self-application
     argument ([N ...] with [N] free in an argument, which re-applies
     the closure through its name), or anything else (escaping). *)
  let bump n f =
    match NameUseMap.find_opt n !table with
    | None -> ()
    | Some (_, facts) -> update n (f facts)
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
    | Constr (_, fields) -> List.iter uses fields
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
    | Constr (_, fs) -> List.exists (mentions n) fs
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
    | Constr (_, fields) -> List.iter (selfs_in_value n) fields
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk `Safe core;
  uses core;
  List.iter
    (fun (n, f) -> List.iter (selfs_in_value n) f.let_values)
    (snapshot ());
  snapshot ()

(** One-shot shaped: the only [lam] binding the name, a direct
    let-binding, heads-only uses, clean bound value. Only these have
    trackable entries; anything else that ends up recursive refuses
    (unknown entries). *)
let factor_one_shot_shaped = function
  | name, { lam_count = 1; let_values = [value]; heads = _; others = 0; self_app = _; escapes = _; escape_callee = _; escape_arg = _ } ->
      not (ExactNameSet.mem name (free_name_set value))
  | _ -> false

(** True when a lambda occurs anywhere in the value. A closure
    inside a thunk could escape through a force result and be applied
    an untracked number of times downstream, so thunk-shaped bindings
    refuse those (F1a). *)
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
      | Constr (_, fields) -> List.iter walk fields
      | Var _ | Constant _ | Builtin _ | Error -> ()
      | TLocated _ -> ()
  in
  walk value;
  !found

(** First-order builtins with their Plutus arities (signatures in
    uplc_ast.ml): a saturated application evaluates to first-order
    data (or fails) exactly once per binding evaluation — never a
    closure or delay. Deliberately absent: the polymorphic forwarders
    (IfThenElse, ChooseUnit, ChooseList, ChooseData, Trace — the
    result may be a closure or delay), every projection (FstPair,
    SndPair, HeadList, TailList, UnConstrData, UnMapData, UnListData,
    UnIData, UnBData, DropList — the projected element may be one)
    and the polymorphic container constructor (MkCons — a list may
    hold closures). An absent builtin is never data: the sound
    direction (at worst a refusal). *)
let factor_first_order_arity = function
  | AddInteger | SubtractInteger | MultiplyInteger | DivideInteger
  | QuotientInteger | RemainderInteger | ModInteger | EqualsInteger
  | LessThanInteger | LessThanEqualsInteger ->
      Some 2
  | AppendByteString | ConsByteString | IndexByteString | EqualsByteString
  | LessThanByteString | LessThanEqualsByteString ->
      Some 2
  | SliceByteString -> Some 3
  | LengthOfByteString | Sha2_256 | Sha3_256 | Blake2b_256 | Blake2b_224
  | Keccak_256 | EncodeUtf8 | DecodeUtf8 ->
      Some 1
  | VerifyEd25519Signature | VerifyEcdsaSecp256k1Signature
  | VerifySchnorrSecp256k1Signature ->
      Some 3
  | AndByteString | OrByteString | XorByteString -> Some 2
  | ComplementByteString -> Some 1
  | ShiftByteString | RotateByteString | TestBitByteString -> Some 2
  | WriteBitByteString | IntegerToByteString | ExpModInteger -> Some 3
  | ReplicateByte | ByteStringToInteger -> Some 2
  | CountSetBits | FindFirstSetBit | Ripemd_160 -> Some 1
  | AppendString | EqualsString | EqualsData -> Some 2
  | ConstrData | MkPairData -> Some 2
  | MapData | ListData | IData | BData | SerialiseData | NullList | MkNilData
  | MkNilPairData ->
      Some 1
  | Bls12_381_G1_add | Bls12_381_G1_scalarMul | Bls12_381_G1_equal
  | Bls12_381_G1_hashToGroup | Bls12_381_G2_add | Bls12_381_G2_scalarMul
  | Bls12_381_G2_equal | Bls12_381_G2_hashToGroup | Bls12_381_millerLoop
  | Bls12_381_mulMlResult | Bls12_381_finalVerify ->
      Some 2
  | Bls12_381_G1_neg | Bls12_381_G1_compress | Bls12_381_G1_uncompress
  | Bls12_381_G2_neg | Bls12_381_G2_compress | Bls12_381_G2_uncompress ->
      Some 1
  (* Pure_total FP ops are first-order; Impure_io_mem FFI ops are
     deliberately absent (never shared/factored). *)
  | F32Add | F32Sub | F32Mul | F32Div | F32Lt
  | F64Add | F64Sub | F64Mul | F64Div | F64Lt | I32Add | I32Sub | I32Mul
  | I32DivS | I32DivU | I32RemS | I32RemU | I32And | I32Or | I32Xor | I32Shl
  | I32ShrU | I32Sar | FixedMul16 | FixedDiv16 ->
      Some 2
  | _ -> None

(** Peel [Force] around a builtin head ([Force]n[(builtin b)] as
    emitted for polymorphic instantiations). *)
let rec factor_forced_builtin_head term =
  match view term with
  | Builtin b -> Some b
  | Force t -> factor_forced_builtin_head t
  | _ -> None

(** True when a builtin-headed spine applies a first-order builtin to
    exactly its arity's worth of arguments. *)
let factor_saturated_head_args head nargs =
  match factor_forced_builtin_head head with
  | Some b -> (
      match factor_first_order_arity b with
      | Some arity -> arity = nargs
      | None -> false)
  | None -> false

(** True when [term] is a saturated application of a first-order
    builtin: the result is first-order data (or a failure), never a
    closure or delay. Exact saturation is load-bearing: a partial
    application would itself be a function value. *)
let factor_saturated_first_order term =
  let head, args = factor_app_spine term in
  factor_saturated_head_args head (List.length args)

(** The reviewer's if-then-else application (modulo locations):
    [([force (builtin ifThenElse)] cond (delay t) (delay e))]. Returns
    the condition and the two branch bodies; the condition is strict
    (once per binding evaluation) while the selected branch value may
    flow out (directly when forced here, downstream otherwise). *)
let factor_ite_branches term =
  let head, args = factor_app_spine term in
  match (factor_forced_builtin_head head, args) with
  | Some IfThenElse, [ c; t; e ] -> (
      match (view t, view e) with
      | Delay t', Delay e' -> Some (c, t', e')
      | _ -> None)
  | _ -> None

(** What a let-bound VALUE may evaluate to (round 5, review R3 F1a):
    - [FlowSrc (src, live)]: first-order data or the delays/closures
      of exactly the names in [src] flow out; [live] means the value
      itself may evaluate to a delay or closure whose body
      re-executes per use (empty sources with [live]: the body is its
      own — a thunk/closure with a known body, call-counted; empty
      without [live]: provably strict — the value evaluates once per
      binding evaluation);
    - [FlowFun (src, owner, param, body, subst)]: a closure flows out
      (outside sources captured in [src]; the owning let-binder when
      the lambda comes from one, for the derived-closure edge; the
      parameter, body and ambient actual-argument substitution for
      beta reduction);
    - [FlowUnknown]: the flow cannot be resolved (unknown receiver,
      forwarded/stored/returned/partially-applied closure whose
      destination is opaque): refuse.
    Fuel-bounded; the substitution maps beta-bound parameters to
    actuals innermost-first. *)
type factor_flow =
  | FlowSrc of ExactNameSet.t * bool
  | FlowFun of ExactNameSet.t * name option * name * term * (name * term) list
  | FlowUnknown

let rec factor_resolve_flow facts fuel subst visited term =
  if fuel <= 0 then FlowUnknown
  else
    match view term with
    | Var n -> (
        match List.assoc_opt n subst with
        | Some actual ->
            factor_resolve_flow facts (fuel - 1) subst visited actual
        | None ->
            if List.mem n visited then FlowUnknown
            else
              match List.assoc_opt n facts with
              | Some { let_values = [ v ]; lam_count = 1; _ }
                when not (ExactNameSet.mem n (free_name_set v)) -> (
                  match view v with
                  | Lambda (p, b) ->
                      FlowFun (ExactNameSet.singleton n, Some n, p, b, subst)
                  | Delay _ ->
                      (* The name itself is the thunk whose body
                         re-executes per force (F1a: a plain alias
                         [let a = v] shares [v]'s count). *)
                      FlowSrc (ExactNameSet.singleton n, true)
                  | _ ->
                      factor_resolve_flow facts (fuel - 1) subst (n :: visited)
                        v)
              | _ -> FlowUnknown)
    | Lambda (p, b) -> FlowFun (ExactNameSet.empty, None, p, b, subst)
    | Delay t -> (
        (* The delay itself is forcible ([live]); a closure inside
           flows out as itself (forcing yields it for downstream
           invocation). *)
        match factor_resolve_flow facts (fuel - 1) subst visited t with
        | FlowSrc (s, _) -> FlowSrc (s, true)
        | (FlowFun _ | FlowUnknown) as f -> f)
    | Constant _ | Error -> FlowSrc (ExactNameSet.empty, false)
    | Builtin _ -> FlowSrc (ExactNameSet.empty, true)
    | Force t -> factor_force_flow facts (fuel - 1) subst visited t
    | Case (_, branches) ->
        factor_resolve_flows facts (fuel - 1) subst visited branches
    | Constr (_, fields) ->
        factor_resolve_flows facts (fuel - 1) subst visited fields
    | Apply _ as app -> (
        match factor_ite_branches app with
        | Some (_, t, e) ->
            factor_resolve_flows facts (fuel - 1) subst visited [ t; e ]
        | None -> (
            let head, args = factor_app_spine app in
            match factor_resolve_flow facts (fuel - 1) subst visited head with
            | FlowFun (_, _, _, _, _) as fn -> (
                match args with
                | [] -> fn
                | _ -> factor_apply_flow facts (fuel - 1) fn args)
            | FlowSrc _ ->
                (* Applying first-order data (or a forced delay) fails:
                   no delay/closure body can flow out of the failure. *)
                FlowSrc (ExactNameSet.empty, false)
            | FlowUnknown -> FlowUnknown))
    (* Unreachable: [view] strips every [TLocated]. *)
    | TLocated _ -> FlowUnknown

and factor_resolve_flows facts fuel subst visited terms =
  factor_union_flows
    (List.map (factor_resolve_flow facts fuel subst visited) terms)

and factor_union_flows = function
  | [] -> FlowSrc (ExactNameSet.empty, false)
  | FlowSrc (a, la) :: rest -> (
      match factor_union_flows rest with
      | FlowSrc (b, lb) -> FlowSrc (ExactNameSet.union a b, la || lb)
      | _ -> FlowUnknown)
  | _ -> FlowUnknown

and factor_apply_flow facts fuel flow args =
  match (flow, args) with
  | _, [] -> flow
  | FlowFun (src_outer, owner_outer, p, b, s), actual :: rest ->
      let s' = (p, actual) :: List.remove_assoc p s in
      let resolved = factor_resolve_flow facts (fuel - 1) s' [] b in
      (* Owner/source preservation is part of the round-2 grouping
         change: under [CABOL_DEBUG_UPLC_DISABLE = factorfree] the r11
         flow is kept (read per query, never cached, like the pass
         gates), so a disabled run reproduces the old pins exactly. *)
      let resolved =
        if not (factor_param_free ()) then resolved
        else
          match resolved with
          | FlowFun (src_inner, owner_inner, p', b', s'') -> (
            (* Curried partial application: the resulting closure still
               runs the applied lambda's body (specialized by the
               substitution), so the owner — and captured sources —
               survive. Without this a partial application loses its
               derived-closure edge and downstream applications of the
               closure stop crediting the owner's body (a round-2
               factoring misfire: the creation count scaled a body that
               really executes per application). When the outer owner is
               unknown the body's own owner (e.g. a named closure it
               reduces to) is kept, as before. *)
            let owner =
              match owner_outer with
              | Some _ -> owner_outer
              | None -> owner_inner
            in
            FlowFun
              ( ExactNameSet.union src_outer src_inner,
                owner,
                p',
                b',
                s'' ))
        | other -> other
      in
      factor_apply_flow facts (fuel - 1) resolved rest
  | FlowSrc _, _ :: _ -> FlowSrc (ExactNameSet.empty, false)
  | FlowUnknown, _ -> FlowUnknown

and factor_force_flow facts fuel subst visited t =
  (* Textual cancellation: [Force (Delay t)] is [t] evaluated now;
     likewise a forced ite/case of delays selects and unwraps one
     branch now (a single unwrap — resolving through the [Delay]
     wrappers first and then dereferencing would unwrap twice and
     misattribute the sources). *)
  match view t with
  | Delay inner -> factor_resolve_flow facts (fuel - 1) subst visited inner
  | _ -> (
      match factor_ite_branches t with
      | Some (_, tb, eb) ->
          factor_resolve_flows facts (fuel - 1) subst visited [ tb; eb ]
      | None -> (
          match view t with
          | Case (_, brs)
            when List.for_all
                   (fun b ->
                     match view b with Delay _ -> true | _ -> false)
                   brs ->
              factor_resolve_flows facts (fuel - 1) subst visited
                (List.map
                   (fun b ->
                     match view b with Delay inner -> inner | _ -> b)
                   brs)
          | _ -> factor_force_deref facts fuel subst visited t))

and factor_force_deref facts fuel subst visited t =
  match factor_resolve_flow facts fuel subst visited t with
  | FlowSrc (src, _) when ExactNameSet.is_empty src ->
      FlowSrc (ExactNameSet.empty, false)
  | FlowSrc (src, _) ->
      (* Forcing the sourced delays executes their bodies now, once
         per binding evaluation; what flows out are the bodies'
         values. Anything but a strict body refuses. *)
      let body_flow th =
        match List.assoc_opt th facts with
        | Some { let_values = [ v ]; lam_count = 1; _ } -> (
            match view v with
            | Delay inner ->
                factor_resolve_flow facts (fuel - 1) subst visited inner
            | _ -> FlowUnknown)
        | _ -> FlowUnknown
      in
      factor_union_flows (List.map body_flow (ExactNameSet.elements src))
  | FlowFun _ ->
      (* Forcing a closure fails. *)
      FlowSrc (ExactNameSet.empty, false)
  | FlowUnknown -> FlowUnknown

(** Classify a let-bound value that is neither a [Lambda] nor a
    [Delay] (those keep their one-shot/thunk shapes, checked first):
    - [KindStrict]: provably strict first-order result — the value
      evaluates once per binding evaluation;
    - [KindOwn]: the value itself evaluates to a delay or closure
      with a known body of its own (a beta-redex sealing a delay, a
      bare builtin): the body re-executes per force/call, so the
      binder is call-counted like a thunk — never once;
    - [KindCarry src]: a plain alias or computed carrier whose
      delay/closure bodies come from exactly [src] (every force/call
      of the binder adds to [src]);
    - [KindDerived owner]: a closure result built from the known
      owner's body (every call of the binder re-executes it);
    - [KindFun]: a closure result with no known owner;
    - [KindUnknown]: unresolvable (refuse). *)
type factor_value_kind =
  | KindStrict
  | KindOwn
  | KindCarry of ExactNameSet.t
  | KindDerived of name
  | KindFun
  | KindUnknown

let factor_value_kind facts value =
  match factor_resolve_flow facts 64 [] [] value with
  | FlowSrc (src, live) ->
      if ExactNameSet.is_empty src then
        if live then KindOwn else KindStrict
      else KindCarry src
  | FlowFun (src, owner, _, _, _) -> (
      match owner with
      | Some o -> KindDerived o
      | None ->
          if ExactNameSet.is_empty src then KindFun else KindCarry src)
  | FlowUnknown -> KindUnknown

(** Data shaped (F1a): a single direct let-binding of provably strict
    first-order data — a constant or a saturated first-order builtin
    application — never applied, never self-referential, never
    escaping. Data evaluates exactly once per binding evaluation, so
    its entry multiplicity is one regardless of the use count. The
    exemption never extends to a variable, an unresolved application,
    a case, a force or a projection result: those may carry a delay
    or closure whose body re-executes per use (they are classified by
    the value-flow analysis instead). *)
let factor_data_shaped = function
  | ( name,
      {
        lam_count = 1;
        let_values = [ value ];
        heads = 0;
        others = _;
        self_app = false;
        escapes = false;
        escape_callee = _;
        escape_arg = _;
      } ) -> (
      match view value with
      | Constant _ -> not (ExactNameSet.mem name (free_name_set value))
      | Apply _ when factor_saturated_first_order value ->
          not (ExactNameSet.mem name (free_name_set value))
      | _ -> false)
  | _ -> false

(** Thunk shaped (F1a): a single direct let-binding of a delayed
    computation, never self-referential, whose body holds no
    lambda (a closure inside the thunk could escape through a
    force result and be applied an untracked number of times
    downstream: those refuse). UPLC delays are not memoized: the
    body evaluates once per force, so entry multiplicity is the
    sum over the force/use sites (a delay forced at 100 sites
    counts 100), never one. Like one-shot closures, thunk
    entries are call-counted ([`Calls]). *)
let factor_thunk_shaped = function
  | ( name,
      {
        lam_count = 1;
        let_values = [value];
        heads = 0;
        others = _;
        self_app = false;
        escapes = _;
        escape_callee = _;
        escape_arg = _;
      } ) -> (
      match view value with
      | Delay _ ->
          (not (ExactNameSet.mem name (free_name_set value)))
          && not (factor_value_has_lambda value)
      | _ -> false)
  | _ -> false

(** Entry-counting discipline per binder (round 5): one-shot closures
    and thunks are call-counted ([`Calls]: a delay forced at m sites
    counts m); provably strict values evaluate once ([`Once]);
    anything else ([`No]) poisons to [None] (refuse). *)
let factor_trackable facts = function
  | name, f when factor_one_shot_shaped (name, f) -> `Calls
  | name, f when factor_thunk_shaped (name, f) -> `Calls
  | name, f when factor_data_shaped (name, f) -> `Once
  | name, { lam_count = 1; let_values = [ value ]; _ }
    when not (ExactNameSet.mem name (free_name_set value)) -> (
      match view value with
      | Lambda _ | Delay _ -> `No
      | _ -> (
          match factor_value_kind facts value with
          | KindStrict -> `Once
          | KindOwn -> `Calls
          | _ -> `No))
  | _ -> `No

(** True when a call argument contains a [Delay] or [Lambda]: the
    deferred work may execute per invocation of the receiving
    parameter (F1b), not once per binding evaluation. *)
let rec factor_contains_lazy = function
  | TLocated (_, t) -> factor_contains_lazy t
  | Delay _ | Lambda _ -> true
  | Apply (f, x) -> factor_contains_lazy f || factor_contains_lazy x
  | Force t -> factor_contains_lazy t
  | Case (s, brs) -> factor_contains_lazy s || List.exists factor_contains_lazy brs
  | Constr (_, fs) -> List.exists factor_contains_lazy fs
  | Var _ | Constant _ | Builtin _ | Error -> false

(** A resolvable callee (F1b): a let-bound name with a single lambda
    value. Parameters are peeled for curried definitions; [cal_invs]
    gives each parameter's per-body-execution invocation count
    ([None]: refused — the parameter is forwarded, stored, returned,
    deferred under a delay/lambda, or reaches an unresolvable
    receiver). *)
type factor_callee = {
  cal_params : (name * term) list;
  cal_invs : int option list;
}

(** Peel the curried parameter/body spine of a lambda value,
    outermost first. *)
let factor_peel_params value =
  let rec go acc = function
    | Lambda (p, b) -> go ((p, b) :: acc) (view b)
    | _ -> List.rev acc
  in
  go [] (view value)

(** Per-body-execution invocations of parameter [p] in [body]
    (relative multiplicity starting at 1, recursive levels charged
    the policy bound): apply-spines headed by [p] and [Force]-nests
    around [p] count; a bare [p] handed to a known callee contributes
    the site-relative count times that callee's own parameter count
    (fuel-bounded transitive closure); handed anywhere else — or
    deferred under a delay/lambda — it refuses ([None]). *)
let rec factor_param_inv params_only rec_set bound_of fuel visited p body =
  if fuel <= 0 then None
  else
    let cap = 1_000_000_000_000 in
    let add_opt a b =
      match (a, b) with
      | Some x, Some y -> if x > cap - y then None else Some (x + y)
      | _ -> None
    in
    let mul_opt a b =
      match (a, b) with
      | Some x, Some y ->
          if x = 0 || y = 0 then Some 0
          else if x > cap / y then None
          else Some (x * y)
      | _ -> None
    in
    let rec walk mult pos term =
      match view term with
      | Var n when n = p -> (
          match pos with
          | `Head | `Force -> mult
          | `Plain -> Some 0
          | `Arg (h, i) -> arg_use mult h i)
      | Var _ -> Some 0
      | Apply _ as app ->
          let head, args = factor_app_spine app in
          let total = ref (Some 0) in
          total := add_opt !total (walk mult `Head head);
          List.iteri
            (fun i a -> total := add_opt !total (walk mult (`Arg (head, i)) a))
            args;
          !total
      | Force t -> walk mult `Force t
      | Delay t ->
          if count_name_uses_capped 1 p t <> 0 then None else Some 0
      | Lambda (n, b) ->
          if n = p then Some 0
          else if count_name_uses_capped 1 p b <> 0 then None
          else if ExactNameSet.mem n rec_set then (
            match bound_of n b with
            | None -> None
            | Some bound -> (
                match mult with
                | None -> None
                | Some m ->
                    if m > cap / bound then None
                    else walk (Some (m * bound)) `Plain b))
          else walk mult `Plain b
      | Case (s, brs) ->
          let total = ref (walk mult `Plain s) in
          List.iter
            (fun b -> total := add_opt !total (walk mult `Plain b))
            brs;
          !total
      | Constr (_, fs) ->
          let total = ref (Some 0) in
          List.iter
            (fun f -> total := add_opt !total (walk mult `Plain f))
            fs;
          !total
      | Constant _ | Builtin _ | Error -> Some 0
      | TLocated _ -> Some 0
    and arg_use mult h i =
      match view h with
      | Var g when g = p ->
          (* Self-application argument ([p ... p ...]): the cyclic
             re-entry knot — the head use already counts the
             invocation; inner flows are counted at their own sites. *)
          Some 0
      | Var g -> (
          match List.assoc_opt g params_only with
          | Some params when i < List.length params ->
              if List.mem g visited then None
              else
                let qi, bi = List.nth params i in
                let sub =
                  factor_param_inv params_only rec_set bound_of (fuel - 1)
                    (g :: visited) qi bi
                in
                mul_opt mult sub
          | _ -> None)
      | Lambda _ -> None
      | _ ->
          if factor_saturated_head_args h (i + 1) then Some 0 else None
    in
    walk (Some 1) `Plain body

(** Resolve the parameter spines once. Invocation analysis follows those
    spines directly, with its own fuel and visited set. It never reads
    [cal_invs], so constructing the full table again at every parameter
    only repeats work and does not help detect cycles. *)
let factor_callee_table facts rec_set bound_of =
  let params_only =
    List.filter_map
      (fun (n, f) ->
        match f.let_values with
        | [ v ] when f.lam_count = 1 -> (
            match factor_peel_params v with
            | [] -> None
            | params -> Some (n, params))
        | _ -> None)
      facts
  in
  List.map
    (fun (n, params) ->
      let cal_invs =
        List.map
          (fun (p, body) ->
            factor_param_inv params_only rec_set bound_of 16 [ n ] p body)
          params
      in
      (n, { cal_params = params; cal_invs }))
    params_only

(** Lambda parameters bound in application-argument position (escaping
    closure literals, F1b): their bodies execute per invocation
    through the receiving parameter, never once per binding
    evaluation. Returns the set and the ambiguous (repeated) names,
    which refuse. *)
let factor_literal_params core =
  let found = ref ExactNameSet.empty in
  let dup = ref ExactNameSet.empty in
  let add n =
    if ExactNameSet.mem n !found then dup := ExactNameSet.add n !dup
    else found := ExactNameSet.add n !found
  in
  let rec walk in_arg = function
    | TLocated (_, t) -> walk in_arg t
    | Lambda (name, body) ->
        if in_arg then add name;
        walk false body
    | Apply (f, x) -> (
        match view f with
        | Lambda _ when is_z_combinator f ->
            (* Round 6: an inline fixpoint application [Z step] is a
               loop site, not a redex: the step function escapes. *)
            walk false f;
            walk true x
        | Lambda _ ->
            (* Direct beta redex: the argument is a bound value
               evaluated once, not an escaping closure. *)
            walk false f;
            walk false x
        | _ ->
            walk false f;
            walk true x)
    | Delay t -> walk in_arg t
    | Force t -> walk in_arg t
    | Case (s, brs) ->
        walk false s;
        List.iter (walk in_arg) brs
    | Constr (_, fs) -> List.iter (walk false) fs
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk false core;
  (!found, !dup)

(** Lambda parameters escaping as call arguments inside a term:
    literals directly under [Delay]/[Force]/[Case] branches still
    flow to the call; bodies and applied redexes stop the search. *)
let rec factor_arg_literals acc = function
  | TLocated (_, t) -> factor_arg_literals acc t
  | Lambda (n, _) -> n :: acc
  | Delay t -> factor_arg_literals acc t
  | Force t -> factor_arg_literals acc t
  | Case (_, brs) -> List.fold_left factor_arg_literals acc brs
  | Constr (_, fs) -> List.fold_left factor_arg_literals acc fs
  | _ -> acc

(** Every application full spine in the term: the head with all
    arguments. Nested spines are recorded once (outermost): the inner
    partial spine's arguments are the outer spine's prefix. *)
let factor_call_sites core =
  let sites = ref [] in
  let rec walk = function
    | TLocated (_, t) -> walk t
    | Apply _ as app ->
        let head, args = factor_app_spine app in
        sites := (head, args) :: !sites;
        walk_head head;
        List.iter walk args
    | Lambda (_, b) -> walk b
    | Delay t -> walk t
    | Force t -> walk t
    | Case (s, brs) ->
        walk s;
        List.iter walk brs
    | Constr (_, fs) -> List.iter walk fs
    | Var _ | Constant _ | Builtin _ | Error -> ()
  and walk_head = function
    | TLocated (_, t) -> walk_head t
    | Apply (f, _) -> walk_head f
    | t -> walk t
  in
  walk core;
  !sites

(** Structurally recursive seeds (escaping positions are handled
    separately by [factor_escaping_recursive], which needs the
    current recursive set for the use-in-recursion fixpoint):
    self-application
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

(** Escaping binders are all recursive under the round-4 policy
    (F1b): there is no linear-continuation exemption. A closure
    handed to a one-shot callee may still be forwarded to a
    helper that invokes it an untracked number of times, and an
    eager beta-redex argument can hide earlier invocations from
    callee resolution; both re-enter, so every escaping binder
    counts as re-entrant (N = 32 per level). *)
let factor_escaping_recursive facts _rec_set =
  List.fold_left
    (fun acc (name, f) ->
      if f.escapes then ExactNameSet.add name acc else acc)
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
    | Constr (_, fields) -> List.iter (walk in_rec) fields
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
    | Constr (_, fields) -> List.iter walk fields
    | Var _ | Constant _ | Builtin _ | Error -> ()
  in
  walk core;
  !found

(** The recursive (re-entered) binders of [core]: the structural
    seeds plus every escaping closure (round 4: no linear-continuation
    exemption — a closure handed to a one-shot callee may still be
    forwarded into a loop) plus any binder with a use-site inside a
    recursive body, iterated to a fixpoint (a use inside a loop
    re-executes the bound value per iteration). Growth is monotone and
    capped at the binder count (exact convergence); past it, the
    round-2 broad rule (any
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

(** Round-4 policy bound (replaces the deleted round-3
    counter/ledger inference: review F1d), as corrected by round 7
    (R4-F4): every recursive loop body counts [factor_loop_contacts]
    = 33 contacts per level (32 iterations plus the terminal contact,
    user decision 2026-10-24): the policy charges 33 per enclosing
    re-entrant context, nested loops multiply, and transactions
    within that size always pay less. [factor_typical_loop_iterations]
    stays 32 as the iteration count; contacts drive the charge. *)

(** Round-6 fixpoint-combinator loop levels (controller ruling
    2026-10-24): the strict fixpoint combinator is a loop
    constructor, whether inline or let-bound.

    The pipeline emits exactly one fixpoint shape,
    [Z = (lam f [(lam x [f (lam v [x x v])])
    (lam x [f (lam v [x x v])])])], alpha-equivalence identified by
    [is_z_combinator] and never by a binder name. Every recursion in
    all five frontends routes through CPS [VBuiltin "fix"], lowered
    by [codegen_textual.ml] (CABOL via [backend/cardano_ir_lower.ml],
    Karda via [karda/locked_emit.ml],
    [karda/value_view.ml] and [karda/array_core.ml], AdaBasic via
    [adabasic/residual.ml], CardaLog via [cardalog/fc03_fixture_cps.ml]
    and siblings, PasCard via [pascard/value_predicates.ml],
    [pascard/bound_coll.ml] and [pascard/ep_decode.ml]); the
    identical shape is shared by [list_helpers.ml:14] for the list
    builtins (used at [codegen_textual.ml:344,349,354]), and repeated
    occurrences are hoisted to one let-binding by [share_z_combinator].

    For [[Z (lam self (lam a1 ... (lam an body)))]] the step body is
    ONE loop level: under the policy (controller ruling 2026-10-24)
    it runs at most 33 contacts per evaluation of the Z application
    site (32 iterations plus the terminal contact: a 32-element list
    walk evaluates the body 33 times), times the site's own
    multiplicity (nested levels multiply: 33 x 33). Round 7 charges
    the full 33 per level and never rounds the terminal contact away,
    redefines the batch as 31 elements, or infers data bounds.
    Upper-bound conditions, else [None]: [self] is used only in head
    position of saturated calls (exactly [n] arguments — partial and
    over-application are escapes); on every execution path through
    one invocation of the body at most ONE call of [self] happens
    (linear recursion — a body that can call [self] twice on one
    path, e.g. a tree walk, is not bounded by 32 per level);
    [self] does not escape (not passed as an argument, stored in a
    data/pair/case value, returned, forced as a value, or captured
    by a closure that escapes). A let-bound [Z] used only in head
    position of applications to a step-function literal is a loop
    constructor at every such site; if [Z] itself escapes (passed as
    an argument, stored, returned), the name is not a constructor
    and the sites it reaches keep the round-5 treatment ([None]).
    Mutual recursion follows the same rules per member: an inner
    step body may call an enclosing self only on inner exit paths
    (paths with no inner self-call, at most one outer call per
    path — the CPS exit-continuation shape), and never on a path
    that also calls its own self (that would fire per inner
    execution: unbounded). Round-5 F1a/F1b/F1c protections are
    unchanged: a closure passed to a non-fixpoint callee still uses
    the receiving parameter's invocation count or [None], and a
    callback passed into a Z loop body still needs that callback's
    own bound (its literal keeps the unresolvable-receiver [None]).

    The check is path-sensitive (branch maxima for if/case,
    sums for sequences) over strict positions only: a self-call
    under a non-strict [Delay] or a nested capturing closure is
    deferred/duplicated work and refuses (round 7: an ordinary Delay
    carrying self/helper never inherits a once-per-body count, and a
    Case-branch closure capturing self/helper escapes unless its
    eventual invocation count is proved). The only descents are the
    immediate strict conditional branches ([Force] of an if/case of
    delays, mirroring the candidate walk) and one-shot beta-redex lets
    ([(lam h B) ARG] applied once: [B] runs once, helper applications
    scale by the helper's firing count with conservative delay/Case
    handling). Capturing lambdas in any other position refuse. *)

(** A validated fixpoint loop site. *)
type factor_zsite_info = {
  zsi_arity : int;
  zsi_body : term;
  zsi_outers : (name * int) list;
}

(** Fixpoint-constructor facts for one multiplicity analysis: the
    let-bound combinator names and the validated step-function
    selves (step self name set; arities live with the sites). *)
type factor_zinfo = {
  zi_ctors : ExactNameSet.t;
  zi_valid : ExactNameSet.t;
}

(** Let-bound fixpoint constructors: names whose single bound value
    is the strict Z shape ([is_z_combinator], alpha-equivalence),
    used only in head position (every [Var] occurrence is an
    application head; anything else is an escape and the name is not
    a constructor). *)
let factor_z_ctor_names facts =
  List.fold_left
    (fun acc (n, f) ->
      match f.let_values with
      | [ v ]
        when f.lam_count = 1 && f.others = 0 && is_z_combinator v
             && not (ExactNameSet.mem n (free_name_set v)) ->
          ExactNameSet.add n acc
      | _ -> acc)
    ExactNameSet.empty facts

(** True when [term] is a use of a fixpoint constructor: a [Var]
    bound to one ([ctors]), or the combinator itself inline. *)
let factor_z_head ctors term =
  match view term with
  | Var n -> ExactNameSet.mem n ctors
  | _ -> is_z_combinator term

(** Peel a step function [lam self (lam a1 ... (lam an body))] into
    its self binder, parameter count and body. *)
let factor_z_peel_step term =
  match view term with
  | Lambda (self, rest) ->
      let rec peel acc t =
        match view t with
        | Lambda (p, b) -> peel (p :: acc) b
        | _ -> (List.rev acc, t)
      in
      let _, body = peel [] rest in
      Some (self, body)
  | _ -> None

(** Per-path self-call counts through one step-body execution:
    [zc_own] max calls of the step's own self on any path;
    [zc_exits] per-outer-name max calls on own-free (exit) paths;
    [zc_recs] per-outer-name max calls on paths that do call self.
    [None] refuses (unbounded or escaping). *)
type factor_zcount = {
  zc_own : int;
  zc_exits : (name * int) list;
  zc_recs : (name * int) list;
}

let factor_z_zero = { zc_own = 0; zc_exits = []; zc_recs = [] }

let factor_z_add a b =
  List.fold_left
    (fun acc (n, k) ->
      match List.assoc_opt n acc with
      | Some k' -> (n, k + k') :: List.remove_assoc n acc
      | None -> (n, k) :: acc)
    a b

let factor_z_max a b =
  List.fold_left
    (fun acc (n, k) ->
      match List.assoc_opt n acc with
      | Some k' -> (n, max k k') :: List.remove_assoc n acc
      | None -> (n, k) :: acc)
    a b

let factor_z_scale k a =
  if k <= 0 then []
  else if k = 1 then a
  else List.map (fun (n, v) -> (n, k * v)) a

(** Cap for scaled helper counts: absurd counts refuse (fail closed). *)
let factor_z_cap = 1_000_000

let factor_z_add_count a b =
  match (a, b) with
  | Some x, Some y ->
      if x.zc_own > factor_z_cap - y.zc_own then None
      else
        Some
          {
            zc_own = x.zc_own + y.zc_own;
            zc_exits = factor_z_add x.zc_exits y.zc_exits;
            zc_recs =
              factor_z_add
                (factor_z_max x.zc_exits x.zc_recs)
                (factor_z_max y.zc_exits y.zc_recs);
          }
  | _ -> None

let factor_z_max_count a b =
  match (a, b) with
  | Some x, Some y ->
      Some
        {
          zc_own = max x.zc_own y.zc_own;
          zc_exits = factor_z_max x.zc_exits y.zc_exits;
          zc_recs = factor_z_max x.zc_recs y.zc_recs;
        }
  | _ -> None

(** Strict-position helper-use classifier for one-shot redex lets:
    [(strict head applications of [h] in [B], has escaping use)].
    Occurrences under any delay, any capturing closure (including a
    Case-branch closure returned as a value), a case scrutinee, in
    argument position, or inside a nested loop body are escaping
    ([true]: the firing count is unbounded); occurrences shadowed by
    an inner binder of the same exact name are a different variable.
    Counts above the cap fail closed. *)
let factor_z_helper_uses h b ~strict ~in_branch ~shadow ~is_site =
  let rec go strict in_branch shadow term =
    match view term with
    | Var n ->
        if n = h && not (ExactNameSet.mem n shadow) then (0, true)
        else (0, false)
    | Lambda (n, body) ->
        if n = h then (0, false)
        else if ExactNameSet.mem h (free_name_set body) then
          (* R7 (R4-F2/F3): a closure capturing [h] defers firings,
             including a Case-branch closure returned as a value: its
             eventual invocation count is unproved, so it escapes.
             Tests [h] (the helper), not the lambda's own parameter,
             with inner shadowing handled by [free_name_set]. *)
          (0, true)
        else if in_branch then go strict false shadow body
        else (0, false)
    | Delay t ->
        (* R7 (R4-F1): an ordinary Delay carrying [h] never inherits a
           once-per-body count, even under [strict]: it is deferred
           work unless the immediate Force branch idiom descends it
           (handled at [Force], not here). *)
        if ExactNameSet.mem h (free_name_set t) then (0, true)
        else (0, false)
    | Force t -> go strict in_branch shadow t
    | Case (s, brs) ->
        let ks, bads =
          List.split
            (List.map
               (fun br -> go strict true shadow br)
               (s :: brs))
        in
        (List.fold_left ( + ) 0 ks, List.exists Fun.id bads)
    | Constr (_, fs) ->
        let ks, bads =
          List.split (List.map (fun f -> go strict false shadow f) fs)
        in
        (List.fold_left ( + ) 0 ks, List.exists Fun.id bads)
    | Apply _ as app -> (
        let head, args = factor_app_spine app in
        match view head with
        | Var n when n = h && not (ExactNameSet.mem n shadow) ->
            if not strict then (0, true)
            else
              let ks, bads =
                List.split (List.map (go strict in_branch shadow) args)
              in
              (1 + List.fold_left ( + ) 0 ks, List.exists Fun.id bads)
        | _ ->
            if is_site head args then
              (* Nested loop body: occurrences inside fire per inner
                 execution — escaping for the helper count. *)
              let bad =
                List.exists
                  (fun a ->
                    ExactNameSet.mem h (free_name_set a))
                  args
              in
              (0, bad)
            else
              let ks, bads =
                List.split
                  (List.map
                     (go strict in_branch shadow)
                     ((match view head with Var _ -> [] | _ -> [ head ])
                     @ args))
              in
              (List.fold_left ( + ) 0 ks, List.exists Fun.id bads))
    | _ -> (0, false)
  in
  let k, bad = go strict in_branch shadow b in
  if k > factor_z_cap then (0, true) else (k, bad)

(** Path-sensitive self-call check through one step-body execution.
    [own]/[arity] is the step's own self binder; [outers] the
    enclosing steps' selves (name with arity); [strict] marks
    positions evaluated once per body execution; [in_branch] marks
    case-branch bodies (applied once by case semantics); [shadow]
    tracks binders shadowing our selves; [validate] validates nested
    loop sites (memoized by step-self name). *)
let rec factor_z_check ~ctors ~own ~arity ~outers ~strict ~in_branch
    ~shadow ~validate term =
  let live n = n = own || List.mem_assoc n outers in
  let live_here n =
    live n && not (ExactNameSet.mem n shadow)
  in
  let arity_of n = if n = own then arity else List.assoc n outers in
  let happens t =
    List.exists
      (fun n -> ExactNameSet.mem n (free_name_set t))
      (List.filter
         (fun n -> not (ExactNameSet.mem n shadow))
         (own :: List.map fst outers))
  in
  let rec check strict in_branch shadow term =
    match view term with
    | Var n ->
        if live_here n then None (* bare self value: escapes *)
        else Some factor_z_zero
    | Lambda (h, b) ->
        if h = own || List.mem_assoc h outers then
          (* Shadowing binder: occurrences inside refer to it. *)
          Some factor_z_zero
        else if happens b then None
          (* R7 (R4-F2): a closure capturing self/helper escapes, even
             as a Case-branch value (Bool Case returns its selected
             branch value: a lambda/delay there is not applied once by
             case semantics). Only a proved invocation count may
             descend; none exists here. Branch maxima for exclusive
             strict work are kept at [Case], not here. *)
        else if in_branch then check strict false shadow b
        else Some factor_z_zero
    | Delay t ->
        (* R7 (R4-F1): an ordinary Delay carrying self never inherits
           a once-per-body count, even under [strict]. Only the
           immediate forced conditional/Case idiom (handled at
           [Force]) may descend branch delays; any other delay with
           self refuses the Z site. *)
        if happens t then None
        else Some factor_z_zero
    | Force t -> (
        match factor_ite_branches t with
        | Some (c, tb, eb) ->
            let cond = check strict in_branch shadow c in
            let taken =
              factor_z_max_count
                (check true in_branch shadow tb)
                (check true in_branch shadow eb)
            in
            factor_z_add_count cond taken
        | None -> (
            match view t with
            | Case (s, brs)
              when List.for_all
                     (fun b ->
                       match view b with Delay _ -> true | _ -> false)
                     brs ->
                let scrut = check strict in_branch shadow s in
                let branches =
                  List.fold_left
                    (fun acc b ->
                      match view b with
                      | Delay inner ->
                          factor_z_max_count acc
                            (check true in_branch shadow inner)
                      | _ -> None)
                    (Some factor_z_zero) brs
                in
                factor_z_add_count scrut branches
            | _ -> check strict in_branch shadow t))
    | Case (s, brs) ->
        let scrut = check strict false shadow s in
        let branches =
          List.fold_left
            (fun acc b ->
              factor_z_max_count acc (check strict true shadow b))
            (Some factor_z_zero) brs
        in
        factor_z_add_count scrut branches
    | Constr (_, fs) ->
        List.fold_left
          (fun acc f ->
            factor_z_add_count acc (check strict false shadow f))
          (Some factor_z_zero) fs
    | Apply _ as app -> (
        let head, args = factor_app_spine app in
        let is_site =
          match args with
          | step :: _ when factor_z_head ctors head -> (
              match factor_z_peel_step step with
              | Some _ -> true
              | None -> false)
          | _ -> false
        in
        if is_site then factor_z_nested head args
        else
          match (view head, args) with
          | Lambda _, [ _ ] ->
              factor_z_redex head args
          | Lambda _, _ ->
              if happens app then None else Some factor_z_zero
          | Var n, _ when live_here n ->
              if not strict then None
              else if List.length args <> arity_of n then None
              else
                let counts =
                  List.fold_left
                    (fun acc a ->
                      factor_z_add_count acc (check strict in_branch shadow a))
                    (Some factor_z_zero) args
                in
                let delta =
                  if n = own then
                    { zc_own = 1; zc_exits = []; zc_recs = [] }
                  else
                    {
                      zc_own = 0;
                      zc_exits = [ (n, 1) ];
                      zc_recs = [ (n, 1) ];
                    }
                in
                factor_z_add_count counts (Some delta)
          | _ ->
              let parts =
                match view head with Var _ -> args | _ -> head :: args
              in
              List.fold_left
                (fun acc t ->
                  factor_z_add_count acc (check strict in_branch shadow t))
                (Some factor_z_zero) parts)
    | Constant _ | Builtin _ | Error -> Some factor_z_zero
    (* Unreachable: [view] strips every [TLocated]. *)
    | TLocated _ -> Some factor_z_zero
  and factor_z_nested head args =
    (* A nested loop site [Z2 step2 rest...]: the site evaluates once
       per execution here; the inner body is validated in its own
       right (inner first). Inner rec-path calls of our selves would
       fire per inner execution: refuse. Inner exit-path calls fire
       at most once per site evaluation: they join our counts. *)
    match args with
    | [] -> Some factor_z_zero
    | step :: rest -> (
        match factor_z_peel_step step with
        | Some (self2, _) -> (
            match validate self2 with
            | None ->
                if happens step then None
                else
                  List.fold_left
                    (fun acc t ->
                      factor_z_add_count acc
                        (check strict in_branch shadow t))
                    (Some factor_z_zero) (head :: rest)
            | Some c2 ->
                let bad_rec =
                  List.exists
                    (fun (n, k) -> k > 0 && live_here n)
                    c2.zc_recs
                in
                if bad_rec then None
                else
                  let exit_or_rec c =
                    factor_z_max c.zc_exits c.zc_recs
                  in
                  let inner =
                    {
                      zc_own =
                        (match List.assoc_opt own c2.zc_exits with
                        | Some k -> k
                        | None -> 0);
                      zc_exits = exit_or_rec c2;
                      zc_recs = exit_or_rec c2;
                    }
                  in
                  let outer_parts =
                    List.fold_left
                      (fun acc t ->
                        factor_z_add_count acc
                          (check strict in_branch shadow t))
                      (Some factor_z_zero)
                      (head :: rest)
                  in
                  let parts =
                    List.fold_left
                      (fun acc (n, k) ->
                        if live_here n then
                          factor_z_add_count acc
                            (Some
                               {
                                 zc_own = 0;
                                 zc_exits = [ (n, k) ];
                                 zc_recs = [ (n, k) ];
                               })
                        else acc)
                      outer_parts inner.zc_exits
                  in
                  factor_z_add_count parts
                    (Some
                       {
                         zc_own = inner.zc_own;
                         zc_exits = [];
                         zc_recs = [];
                       }))
        | None ->
            List.fold_left
              (fun acc t ->
                factor_z_add_count acc (check strict in_branch shadow t))
              (Some factor_z_zero) (head :: args))
  and factor_z_redex head args =
    (* One-shot beta-redex let [(lam h B) ARG]: [B] runs once, [ARG]
       evaluates once. Helper applications inside [B] re-fire [ARG]'s
       value: scaled by the helper firing count when the value can
       call our selves. *)
    match (view head, args) with
    | Lambda (h, b), [ arg ] ->
        let shadow' =
          if h = own || List.mem_assoc h outers then
            ExactNameSet.add h shadow
          else shadow
        in
        let cB = check strict in_branch shadow' b in
        (match view arg with
        | Lambda (_, hbody) ->
            if not (happens hbody) then factor_z_add_count (Some factor_z_zero) cB
            else
              let k, bad =
                factor_z_helper_uses h b ~strict ~in_branch ~shadow:shadow'
                  ~is_site:(fun hd _ -> factor_z_head ctors hd)
              in
              if bad then None
              else
                (match
                   factor_z_check ~ctors ~own ~arity ~outers ~strict:true
                     ~in_branch:false ~shadow ~validate hbody
                 with
                | None -> None
                | Some fire ->
                    let scaled =
                      {
                        zc_own = k * fire.zc_own;
                        zc_exits = factor_z_scale k fire.zc_exits;
                        zc_recs = factor_z_scale k fire.zc_recs;
                      }
                    in
                    factor_z_add_count cB (Some scaled))
        | _ ->
            let cA = check strict in_branch shadow arg in
            if not (happens arg) then factor_z_add_count cA cB
            else if ExactNameSet.mem h (free_name_set b) then None
            else factor_z_add_count cA cB)
    | _ -> None
  in
  check strict in_branch shadow term

(** Collect every fixpoint loop site in [core]: applications whose
    head is a fixpoint constructor (let-bound name or inline shape)
    and whose first argument is a step-function lambda. Each site
    records its textual enclosing-site stack (outers) for validation
    order. *)
let factor_z_collect_sites ctors core =
  let sites = ref [] in
  let rec collect outers term =
    match view term with
    | Apply _ as app -> (
        let head, args = factor_app_spine app in
        match args with
        | step :: rest when factor_z_head ctors head -> (
            match factor_z_peel_step step with
            | Some (self, body) ->
                let arity =
                  let rec count acc t =
                    match view t with
                    | Lambda (_, b) -> count (acc + 1) b
                    | _ -> acc
                  in
                  count 0 (match view step with Lambda (_, r) -> r | _ -> step)
                in
                sites := (self, { zsi_arity = arity; zsi_body = body; zsi_outers = outers }) :: !sites;
                collect ((self, arity) :: outers) body;
                List.iter (collect outers) rest
            | None -> List.iter (collect outers) (head :: args))
        | _ ->
            let parts =
              match view head with Var _ -> args | _ -> head :: args
            in
            List.iter (collect outers) parts)
    | Lambda (_, b) -> collect outers b
    | Delay t | Force t -> collect outers t
    | Case (s, brs) ->
        collect outers s;
        List.iter (collect outers) brs
    | Constr (_, fs) -> List.iter (collect outers) fs
    | _ -> ()
  in
  collect [] core;
  !sites

(** Validate every collected site, innermost first through memoized
    recursion: a site is valid when its step body checks with at most
    one own-self call on any path. Returns the constructor set and
    the valid step-self set. *)
let factor_z_validate_all facts core =
  let ctors = factor_z_ctor_names facts in
  let sites = factor_z_collect_sites ctors core in
  let table = Hashtbl.create 16 in
  let rec validate self =
    match Hashtbl.find_opt table self with
    | Some v -> v
    | None -> (
        Hashtbl.add table self None;
        let v =
          match List.assoc_opt self sites with
          | None -> None
          | Some info ->
              (match
                 factor_z_check ~ctors ~own:self ~arity:info.zsi_arity
                   ~outers:info.zsi_outers ~strict:true ~in_branch:false
                   ~shadow:ExactNameSet.empty ~validate info.zsi_body
               with
              | Some c when c.zc_own <= 1 -> Some c
              | _ -> None)
        in
        Hashtbl.replace table self v;
        v)
  in
  List.iter (fun (self, _) -> ignore (validate self)) sites;
  let valid =
    List.fold_left
      (fun acc (self, _) ->
        match Hashtbl.find_opt table self with
        | Some (Some _) -> ExactNameSet.add self acc
        | _ -> acc)
      ExactNameSet.empty sites
  in
  { zi_ctors = ctors; zi_valid = valid }

(** Dynamic execution frames (round 5): the enclosing scaling
    contexts at a use site. [FrameRec]: an enclosing recursive binder
    (policy bound times its entry); [FrameLet]: an enclosing
    one-shot/strict let whose value contains the site (one-shot
    closure and thunk bodies re-execute per entry, strict values once
    per binding evaluation); [FrameLit]: an enclosing escaping-literal
    parameter (per-invocation count through the receiving parameter,
    F1b). *)
type factor_frame =
  | FrameRec of name * term
  | FrameLet of name
  | FrameLit of name

(** Candidate-walk flow state (round 5, review R3 F1b): [FlowInherit]
    counts with the path multiplicity (strict positions evaluate once
    per enclosing evaluation); [FlowPoison] refuses deferred work (a
    [Delay] or [Lambda] body becomes [None]) while staying transparent
    to strict positions. *)
type factor_walk_flow = FlowInherit | FlowPoison

(** Outside uses of every name with enclosing scaling stacks:
    [(name, [stacks])]. Every variable occurrence counts (head or
    argument: a loop walker handed to a fixpoint has no head-use, and
    over-counting argument occurrences only refuses — the sound
    direction). A use inside the name's own closure body is excluded
    (it is not an entry); [binders] is the enclosing closure [lam]
    binders. Let-aware like [factor_uses_in_rec]: at [[(lam N BODY)
    VAL]] the body is the rest of the program (uses of [N] there are
    genuine outside entries, so [N] is not added to [binders]) while
    the bound value scales by [N]'s entry when [N] is trackable
    (one-shot/thunk bodies re-execute per use; strict values once per
    binding evaluation; untrackable carriers push nothing — their
    sources are credited through the forwarding edges instead). *)
let factor_all_entries ?(zvalid = ExactNameSet.empty) rec_set trackable
    lit_params core =
  let table = ref [] in
  let add n entry =
    let prev = try List.assoc n !table with Not_found -> [] in
    table := (n, entry :: prev) :: List.remove_assoc n !table
  in
  let rec walk binders estack in_arg term =
    match view term with
    | Apply (f, x) -> (
        match view f with
        | Lambda (name, body) ->
            walk binders estack false body;
            let estack' =
              match trackable name with
              | `Calls ->
                  let frame =
                    if ExactNameSet.mem name rec_set then FrameRec (name, x)
                    else FrameLet name
                  in
                  frame :: estack
              | `Once -> FrameLet name :: estack
              | `No -> estack
            in
            walk binders estack' false x
        | _ ->
            walk binders estack false f;
            walk binders estack true x)
    | Lambda (name, body) ->
        (* A literal that is also a loop body (self-applied through a
           knot) needs both frames: invocations through the receiving
           parameter AND the policy bound per self-iteration. Either
           alone undercounts (the nested-loop alias/callback
           regressions). Round 6: a validated fixpoint step body
           executes per site evaluation (the invocation-count frame
           alone); the recursive-body frame would charge the policy
           bound a second time for the same level. *)
        let estack' =
          let with_lit =
            if ExactNameSet.mem name lit_params then FrameLit name :: estack
            else estack
          in
          if
            ExactNameSet.mem name rec_set
            && not (ExactNameSet.mem name zvalid)
          then FrameRec (name, body) :: with_lit
          else with_lit
        in
        walk (name :: binders) estack' false body
    | Delay t -> walk binders estack in_arg t
    | Force t -> walk binders estack in_arg t
    | Case (scrutinee, branches) ->
        walk binders estack false scrutinee;
        List.iter (walk binders estack in_arg) branches
    | Constr (_, fs) -> List.iter (walk binders estack false) fs
    | Var n -> if not (List.mem n binders) then add n estack
    | Constant _ | Builtin _ | Error -> ()
    | TLocated _ -> ()
  in
  walk [] [] false core;
  !table

(** Dynamic entry multiplicities with value flow (round 5, review R3).
    [entry(N)] is an upper bound on the dynamic executions of N's
    value body per program run under the N = 32 policy:
    - the sum over outside uses of their absolute site multiplicities
      (each enclosing loop level charging the policy bound, nested
      levels multiplying; enclosing one-shot lets charging their
      entry; enclosing escaping literals their invocation count);
    - plus every forwarding flow into N: a plain alias or computed
      carrier credits each of its resolved sources with its own use
      total (F1a: every force/call of [let a = v] adds to [v]);
      a factory-built binder credits the owning callee's body
      (derived closures re-execute it per use); a closure/delay handed
      to a resolvable callee credits the receiving parameter's
      invocation count times the callee entry (F1b).
    One-shot closures and thunks are call-counted (a delay forced at m
    sites counts m); provably strict values evaluate once; anything
    else poisons to [None] (refuse) — and [None] from overflow,
    non-convergence, ambiguity or unresolved multiplicity flows
    through the whole profitability decision (F1c: the policy 32 is
    only for the justified structural case, never a fallback for a
    poisoned trackable count). *)
let factor_analyze_multiplicity facts rec_set core bound_of =
  let time name f = Cabol_common.Phase_timings.with_pass ~round:0 name f in
  let timed_iter name f xs = time name (fun () -> List.iter f xs) in
  let cap = 1_000_000_000_000 in
  let mul_capped a b =
    if a = 0 || b = 0 then Some 0
    else if a > cap / b then None
    else Some (a * b)
  in
  let add_capped a b = if a > cap - b then None else Some (a + b) in
  let trackable n =
    match List.assoc_opt n facts with
    | Some f -> factor_trackable facts (n, f)
    | None -> `No
  in
  (* Static inputs: callees, literals, call sites, rows. *)
  (* Round 6: fixpoint constructors are not countable callees (the
     combinator re-enters its argument per recursive call — no finite
     per-body count exists); loop sites through them are handled by
     [zinfo] below, and everything they reach keeps the round-5
     unresolvable-receiver treatment. *)
  let zinfo = time "multiplicity-z" (fun () ->
        factor_z_validate_all facts core) in
  let callees =
    List.filter
      (fun (n, _) -> not (ExactNameSet.mem n zinfo.zi_ctors))
      (time "multiplicity-callees" (fun () ->
        factor_callee_table facts rec_set bound_of))
  in
  let lit_params, lit_dups = factor_literal_params core in
  let sites = factor_call_sites core in
  let rows =
    time "multiplicity-entries" (fun () ->
        factor_all_entries ~zvalid:zinfo.zi_valid rec_set trackable lit_params
          core)
  in
  let get_rows n = try List.assoc n rows with Not_found -> [] in
  (* Per-literal receiving (callee, argument index); ambiguous names
     and unresolvable receivers refuse ([None]). *)
  let lit_receivers =
    let table = ref [] in
    let set q v =
      match List.assoc_opt q !table with
      | None -> table := (q, v) :: !table
      | Some _ -> table := (q, None) :: List.remove_assoc q !table
    in
    List.iter
      (fun (head, args) ->
        match view head with
        | Var g -> (
            match List.assoc_opt g callees with
            | Some cal ->
                List.iteri
                  (fun i arg ->
                    List.iter
                      (fun q ->
                        if i < List.length cal.cal_params then set q (Some (g, i))
                        else set q None)
                      (factor_arg_literals [] arg))
                  args
            | None ->
                List.iter
                  (fun arg ->
                    List.iter
                      (fun q -> set q None)
                      (factor_arg_literals [] arg))
                  args)
        | _ -> ())
      sites;
    !table
  in
  let cinv_rel_of_base =
    let table =
      ExactNameSet.fold
        (fun q acc ->
          let v =
            if ExactNameSet.mem q lit_dups then None
            else
              match List.assoc_opt q lit_receivers with
              | Some (Some (g, i)) -> (
                  match List.assoc_opt g callees with
                  | Some cal when i < List.length cal.cal_invs ->
                      List.nth cal.cal_invs i
                  | _ -> None)
              | _ -> None
          in
          (q, v) :: acc)
        lit_params []
    in
    fun q -> try List.assoc q table with Not_found -> None
  in
  (* Round 7 (R4-F4): a validated step body runs at most 33 contacts
     per evaluation of its Z application site (32 iterations plus the
     terminal contact); the site's own multiplicity scales it at the
     use site. *)
  let cinv_rel_of q =
    if ExactNameSet.mem q zinfo.zi_valid then Some factor_loop_contacts
    else cinv_rel_of_base q
  in
  (* Carrier/derived edges from let-bound values (F1a). *)
  let carry_edges = ref [] in
  let derived_edges = ref [] in
  let unknown_names = ref ExactNameSet.empty in
  timed_iter "multiplicity-values"
    (fun (a, f) ->
      match f.let_values with
      | [ v ]
        when f.lam_count = 1
             && not (ExactNameSet.mem a (free_name_set v)) -> (
          match view v with
          | Lambda _ | Delay _ -> ()
          | _ -> (
              match factor_value_kind facts v with
              | KindStrict | KindOwn -> ()
              | KindCarry src ->
                  ExactNameSet.iter
                    (fun s -> carry_edges := (a, s) :: !carry_edges)
                    src
              | KindDerived o when o <> a ->
                  derived_edges := (a, o) :: !derived_edges
              | KindDerived _ | KindFun -> ()
              | KindUnknown ->
                  unknown_names := ExactNameSet.add a !unknown_names))
      | _ -> ())
    facts;
  (* Argument flows and poison at call sites (F1b). Targets of live
     flows are [(target, callee, per-body count)]; refused
     (unresolvable receiver, overflowed count, over-applied extra
     arguments) or unknown-result targets join the poison set.
     Saturated first-order builtin applications (including the hoisted
     forced-builtin prelude calls) are strict: no flow. Provably
     strict ([`Once]) binders never join the poison set: their values
     evaluate once per binding evaluation regardless of downstream. *)
  let flow_targets = ref [] in
  let poison = ref ExactNameSet.empty in
  let poison_add n =
    match trackable n with `Once -> () | _ -> poison := ExactNameSet.add n !poison
  in
  let free_nononce t =
    List.filter
      (fun n -> match trackable n with `Once -> false | _ -> true)
      (ExactNameSet.elements (free_name_set t))
  in
  let lazy_or_carrier arg =
    factor_contains_lazy arg
    ||
    (match factor_value_kind facts arg with
    | KindStrict -> false
    | _ -> true)
  in
  timed_iter "multiplicity-arguments"
    (fun (head, args) ->
      let nargs = List.length args in
      match view head with
      | Var g -> (
          match List.assoc_opt g callees with
          | Some cal ->
              List.iteri
                (fun i arg ->
                  if i < List.length cal.cal_params then
                    let inv = List.nth cal.cal_invs i in
                    (match view arg with
                    | Var v -> (
                        match trackable v with
                        | `Once -> ()
                        | _ -> (
                            match inv with
                            | None -> poison_add v
                            | Some 0 -> ()
                            | Some _ -> flow_targets := (v, g, inv) :: !flow_targets))
                    | Lambda _ -> ()
                    | _ ->
                        if lazy_or_carrier arg then
                          match inv with
                          | None -> List.iter poison_add (free_nononce arg)
                          | Some 0 -> ()
                          | Some _ ->
                              List.iter
                                (fun w ->
                                  flow_targets := (w, g, inv) :: !flow_targets)
                                (free_nononce arg)
                        else ())
                  else List.iter poison_add (free_nononce arg))
                args
          | None ->
              if factor_saturated_head_args head nargs then ()
              else
                List.iter
                  (fun arg ->
                    match view arg with
                    | Var v -> poison_add v
                    | Lambda _ -> ()
                    | _ ->
                        if lazy_or_carrier arg then
                          List.iter poison_add (free_nononce arg)
                        else ())
                  args)
      | _ -> ())
    sites;
  unknown_names :=
    ExactNameSet.union !unknown_names
      (ExactNameSet.filter
         (fun n -> match trackable n with `Once -> false | _ -> true)
         !unknown_names);
  poison := ExactNameSet.union !poison !unknown_names;
  (* Fixpoint over entries. *)
  let entry_default n =
    match trackable n with
    | `Calls | `Once -> Some 1
    | `No when ExactNameSet.mem n rec_set -> Some 1
    | `No -> None
  in
  let row_names = List.map fst rows in
  let edge_names =
    List.fold_left
      (fun acc (_, t) -> t :: acc)
      (List.fold_left
         (fun acc (_, o) -> o :: acc)
         (List.fold_left (fun acc (v, _, _) -> v :: acc) [] !flow_targets)
         !derived_edges)
      !carry_edges
  in
  let all_names =
    let s = ref ExactNameSet.empty in
    let add_n n = s := ExactNameSet.add n !s in
    List.iter add_n row_names;
    List.iter add_n edge_names;
    ExactNameSet.iter add_n !poison;
    ExactNameSet.elements !s
  in
  let rec entry_of_cur cur n =
    match List.assoc_opt n cur with
    | Some v -> v
    | None -> entry_default n
  and scale_stack cur = function
    | [] -> Some 1
    | FrameRec (nm, body) :: rest -> (
        match (scale_stack cur rest, bound_of nm body, entry_of_cur cur nm) with
        | Some m, Some b, Some e -> (
            match mul_capped m e with Some me -> mul_capped me b | None -> None)
        | _ -> None)
    | FrameLet nm :: rest -> (
        match (scale_stack cur rest, entry_of_cur cur nm) with
        | Some m, Some e -> mul_capped m e
        | _ -> None)
    | FrameLit q :: rest -> (
        match (scale_stack cur rest, cinv_rel_of q) with
        | Some m, Some c -> mul_capped m c
        | _ -> None)
  and use_sum cur n =
    match get_rows n with
    | [] -> None
    | stacks ->
        List.fold_left
          (fun acc st ->
            match (acc, scale_stack cur st) with
            | Some a, Some m -> add_capped a m
            | _ -> None)
          (Some 0) stacks
  in
  (* How many times a carrier/derived source's value executes, for
     [flows_into]. A [None] entry means the count is unknown or the
     source is untrackable: the row-sum (which only sees directly
     rowed use sites — uses hidden behind a shared helper's parameters
     leave no rows) must not stand in for it (F1c: [None] flows
     through). Round-2 factoring exposed this: a closure applied only
     through helper parameters kept a clean row-sum of its creations
     while its entry was [None], and the creation count scaled a body
     that really executes per application. *)
  let fwd_value cur a =
    (* The [None] short-circuit is part of the round-2 grouping change:
       under [CABOL_DEBUG_UPLC_DISABLE = factorfree] the r11 row-sum is
       kept (read per query, never cached, like the pass gates), so a
       disabled run reproduces the old pins exactly. *)
    if not (factor_param_free ()) then
      match get_rows a with [] -> Some 0 | _ -> use_sum cur a
    else
      match entry_of_cur cur a with
      | None -> None
      | Some _ -> (
          match get_rows a with [] -> Some 0 | _ -> use_sum cur a)
  in
  let flows_into cur n =
    let acc = ref (Some 0) in
    let add_flow m =
      acc :=
        (match (!acc, m) with
        | Some a, Some b -> add_capped a b
        | _ -> None)
    in
    List.iter
      (fun (a, t) -> if t = n then add_flow (fwd_value cur a))
      !carry_edges;
    List.iter
      (fun (q, o) -> if o = n then add_flow (fwd_value cur q))
      !derived_edges;
    List.iter
      (fun (v, g, inv) ->
        if v = n then
          match (entry_of_cur cur g, inv) with
          | Some e, Some k -> add_flow (mul_capped e k)
          | _ -> acc := None)
      !flow_targets;
    !acc
  in
  let update cur n =
    if ExactNameSet.mem n !poison then None
    else
      match trackable n with
      | `Once -> Some 1
      | `Calls -> (
          let base =
            match get_rows n with [] -> Some 1 | _ -> use_sum cur n
          in
          match (base, flows_into cur n) with
          | Some b, Some f -> add_capped b f
          | _ -> None)
      | `No -> None
  in
  let rec loop iters cur =
    let next = List.map (fun n -> (n, update cur n)) all_names in
    let changed = List.exists (fun (n, v) -> List.assoc n cur <> v) next in
    if not changed then next
    else if iters >= 8 then List.map (fun (n, _) -> (n, None)) next
    else loop (iters + 1) next
  in
  let init = List.map (fun n -> (n, Some 1)) all_names in
  let entry_map = time "multiplicity-fixed-point" (fun () ->
        loop 0 init) in
  let entry_final n =
    match List.assoc_opt n entry_map with
    | Some v -> v
    | None -> entry_default n
  in
  (* Absolute invocation counts for escaping literals (F1b): the
     callee entry (all static call sites — an over-approximation per
     site, the sound direction) times the parameter count. Round 6: a
     validated step body runs at most 32 times per evaluation of its
     Z application site; the candidate walk multiplies by the path
     multiplicity at the site (nested levels multiply). *)
  let cinv_abs_base =
    ExactNameSet.fold
      (fun q acc ->
        let v =
          if ExactNameSet.mem q lit_dups then None
          else
            match List.assoc_opt q lit_receivers with
            | Some (Some (g, i)) -> (
                match List.assoc_opt g callees with
                | Some cal when i < List.length cal.cal_invs -> (
                    match (entry_final g, List.nth cal.cal_invs i) with
                    | Some e, Some k -> mul_capped e k
                    | _ -> None)
                | _ -> None)
            | _ -> None
        in
        (q, v) :: acc)
      lit_params []
  in
  let cinv_abs =
    List.map
      (fun (q, v) ->
        if ExactNameSet.mem q zinfo.zi_valid then (q, Some factor_loop_contacts)
        else (q, v))
      cinv_abs_base
  in
  (entry_map, cinv_abs, callees, zinfo)

(** Dynamic entry multiplicities per binder ([None] poisons). Kept for
    the analysis probes; [best_factor_candidate] uses the full
    multiplicity record. *)
let factor_entry_mults facts rec_set core bound_of =
  let entries, _, _, _ =
    factor_analyze_multiplicity facts rec_set core bound_of
  in
  entries

(** Outcome of one repeated group in [best_factor_candidate]: taken
    with its bit saving (the round winner is the max), or refused with
    the rule that refused it. Observed by the default-off share-stats
    hook ([CABOL_DEBUG_UPLC_SHARE_STATS=1]); never read when unset. *)
type factor_candidate_fate =
  | Fate_take of int
  | Fate_refuse of string

(** Default-off share-stats hook: [CABOL_DEBUG_UPLC_SHARE_STATS=1]
    prints one stderr line per repeated UPLC group (bit size, byte
    size, occurrence count, recoverable bytes, free-variable count,
    summed execution multiplicity, and the rule that took or refused
    it). Unset: one environment lookup per call, no output, no term
    change. Used by lane 43 (post-factor UPLC sharing) to find the
    duplicates the factoring pass leaves behind. *)
let share_stats_enabled () =
  Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_UPLC_SHARE_STATS" = Some "1"

(** Per-occurrence execution context of every candidate subterm visit:
    group key to innermost-first [(multiplicity, in_rec_body,
    poisoned_flow)]. Debug-only ([CABOL_DEBUG_UPLC_SHARE_STATS=1]):
    reset and filled by [best_factor_candidate], read by
    [factor_report_round] to name the carrier behind a [None]
    multiplicity. Unset: never filled, never read. *)
let share_stats_occ = ref FactorGroupMap.empty

let best_factor_candidate
    ?(collect :
      term * int * bool * int option * factor_candidate_fate -> unit =
      fun _ -> ())
    prelude_names core =
  (* Round-5 multiplicity analysis (review R3): entries with value
     flow (alias/carrier sharing, derived closures, callee invocation
     counts), absolute invocation counts for escaping literals, and
     the resolvable callees. [~collect] observes every repeated
     candidate (first occurrence, count, total multiplicity) for
     analysis diagnostics; [None] totals refuse. *)
  let time name f = Cabol_common.Phase_timings.with_pass ~round:0 name f in
  let facts = time "factor-binders" (fun () -> factor_collect_binders core) in
  let rec_set =
    time "factor-recursion" (fun () -> factor_recursive_set_from_facts facts core)
  in
  (* Round-7 policy bound (R4-F4): every recursive loop body counts
     [factor_loop_contacts] (33 = 32 iterations plus the terminal
     contact) per level; nested levels multiply. *)
  let bound_of _ _ = Some factor_loop_contacts in
  (* Dynamic entry multiplicities per binder ([None] poisons).
     Rowless trackable binders fall back to one call-by-value
     evaluation per binding; rowless re-entrant bindings (whose
     self-application hides inside their own closure body) to one
     binding evaluation, with re-entries charged per enclosing 32 by
     the callers; anything else rowless refuses. A poisoned ([None])
     entry in the map flows through unchanged (F1c): the policy 32 is
     only for the justified structural case, never a fallback for a
     poisoned count. *)
  let entry_map, cinv_abs, callees, zinfo =
    time "factor-multiplicity" (fun () ->
        factor_analyze_multiplicity facts rec_set core bound_of)
  in
  (* Round-2 grouping (H2): candidates group by alpha-equivalence with
     free-variable parameterization ([factor_shape]): occurrences that
     differ only in which free variables they use share one helper, the
     variables passed as arguments positionally. [CABOL_DEBUG_UPLC_DISABLE
     = factorfree] falls back to exact free-name identity grouping (the
     pre-round-2 key), so a disabled run reproduces the old pins. *)
  let param_free = factor_param_free () in
  let entry_of name =
    match List.assoc_opt name entry_map with
    | Some v -> v
    | None -> (
        match List.assoc_opt name facts with
        | Some f when factor_one_shot_shaped (name, f) -> Some 1
        | Some f when factor_thunk_shaped (name, f) -> Some 1
        | Some f when factor_data_shaped (name, f) -> Some 1
        | _ when ExactNameSet.mem name rec_set -> Some 1
        | _ -> None)
  in
  (* Flow state of a call argument: [FlowInherit] counts with the path
     multiplicity (strict positions evaluate once per enclosing
     evaluation); [FlowPoison] refuses deferred work while staying
     transparent to strict positions. *)
  let factor_arg_flow_state head prefix_len arg =
    (* Round 6: the step function of a validated fixpoint loop site
       evaluates with the site (its body is bounded separately to 32
       per site evaluation through its invocation count); strict extra
       arguments evaluate once per site evaluation. Lazy extras fall
       through below (a callback passed into a Z loop body still needs
       that callback's own bound). *)
    let zhead, zprefix = factor_app_spine head in
    let zstep =
      match zprefix with
      | first :: _ -> (
          match view first with
          | Lambda (s, _) when ExactNameSet.mem s zinfo.zi_valid -> Some s
          | _ -> None)
      | [] -> (
          match view arg with
          | Lambda (s, _) when ExactNameSet.mem s zinfo.zi_valid -> Some s
          | _ -> None)
    in
    let zsite =
      match zstep with
      | Some _ when factor_z_head zinfo.zi_ctors zhead -> true
      | _ -> false
    in
    if zsite && zprefix = [] then FlowInherit
    else if zsite && not (factor_contains_lazy arg) then FlowInherit
    else
      match view head with
      | Var g -> (
          match List.assoc_opt g callees with
          | Some cal when prefix_len < List.length cal.cal_params ->
              let inv = List.nth cal.cal_invs prefix_len in
              if inv = Some 0 then FlowInherit
              else if factor_contains_lazy arg then FlowPoison
              else FlowInherit
          | _ ->
              (* Unresolvable receiver — but a saturated first-order
                 builtin application (including the hoisted
                 forced-builtin prelude calls) is strict either way. *)
              if factor_saturated_head_args head (prefix_len + 1) then FlowInherit
              else FlowPoison)
      | Lambda _ -> FlowInherit
      | _ ->
          if factor_saturated_head_args head (prefix_len + 1) then FlowInherit
          else FlowPoison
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
  let counts = ref FactorGroupMap.empty in
  let debug_stats = share_stats_enabled () in
  (* [in_rec] tracks recursive/re-entered bodies; [mult] is the
     dynamic execution multiplicity at this point ([None] poisons).
     At a recursive lambda the path multiplicity times the policy
     bound applies; escaping literals thread their invocation count;
     [flow] refuses deferred work under opaque receivers. *)
  let rec walk in_rec mult flow term =
    if
      (not (is_factor_trivial term))
      && (not (is_factor_lazy_head term))
      && meets_factor_floor term
    then begin
      let key =
        if param_free then GParam (fst (factor_shape prelude_names term))
        else GExact (Cse.normalize_term term)
      in
      let entry =
        match FactorGroupMap.find_opt key !counts with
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
      counts := FactorGroupMap.add key entry !counts;
      (* Debug-only occurrence context for the share-stats hook. *)
      if debug_stats then begin
        let prev =
          match FactorGroupMap.find_opt key !share_stats_occ with
          | None -> []
          | Some prev -> prev
        in
        let poisoned =
          match flow with FlowPoison -> true | FlowInherit -> false
        in
        share_stats_occ :=
          FactorGroupMap.add key ((mult, in_rec, poisoned) :: prev)
            !share_stats_occ
      end
    end;
    (match view term with
    | Apply (f, x) -> (
        match view f with
        | Lambda (name, body) when not (is_z_combinator f) ->
            (* A let-binding: the body runs once per binding
               evaluation (path multiplicity). The bound value
               side scales by the entry multiplicity: one-shot,
               thunk and own-body call-counted sums, pure strict
               data one. A poisoned ([None]) entry keeps the path
               multiplicity but poisons the flow (F1c refined):
               strict positions evaluate once per binding
               evaluation, while deferred ([Delay]/[Lambda]) work
               that could re-execute per downstream use refuses. *)
            walk in_rec mult flow body;
            (match entry_of name with
            | Some e -> walk in_rec (mul2 mult (Some e)) flow x
            | None -> walk in_rec mult FlowPoison x)
        | Lambda _ ->
            (* Round 6: an inline fixpoint application [Z step] is a
               loop site, not a let-binding. A validated step reaches
               its invocation count through the literal case below;
               anything else keeps the round-5 refusal there. *)
            walk in_rec mult FlowInherit f;
            walk in_rec mult FlowInherit x
        | _ ->
            walk in_rec mult FlowInherit f;
            let xflow =
              match flow with
              | FlowPoison -> FlowPoison
              | FlowInherit ->
                  let _, prefix = factor_app_spine f in
                  factor_arg_flow_state f (List.length prefix) x
            in
            walk in_rec mult xflow x)
    | Lambda (name, body) -> (
        match flow with
        | FlowPoison -> walk true None FlowPoison body
        | FlowInherit -> (
            match List.assoc_opt name cinv_abs with
            | Some (Some m) ->
                (* Escaping closure literal (F1b): the body executes
                   per invocation through the receiving parameter
                   (its use sites in the callee body times their loop
                   multiplicities, times the callee entry) — never
                   once per binding evaluation, and never a blanket
                   32. A literal that is also a loop body additionally
                   charges the policy bound per self-iteration.
                   Round 7 (R4-F4): a validated fixpoint step body is
                   charged exactly 33 contacts per site evaluation —
                   the walk already multiplies by the path multiplicity
                   at the site. *)
                let m' =
                  if ExactNameSet.mem name zinfo.zi_valid then Some m
                  else if ExactNameSet.mem name rec_set then
                    mul2 (Some m) (Some factor_loop_contacts)
                  else Some m
                in
                walk true (mul2 mult m') FlowInherit body
            | Some None -> walk true None FlowInherit body
            | None ->
                if ExactNameSet.mem name zinfo.zi_valid then
                  (* Round 7 fallback: a validated step outside the
                     invocation table still charges one level (33). *)
                  let mult' = mul2 mult (Some factor_loop_contacts) in
                  walk true mult' FlowInherit body
                else if ExactNameSet.mem name rec_set then
                  (* Re-entrant body: the policy product over enclosing
                     re-entrant contexts (the path) times this level's
                     33 contacts; nested loops multiply. *)
                  let mult' = mul2 mult (Some factor_loop_contacts) in
                  walk true mult' FlowInherit body
                else walk in_rec mult FlowInherit body))
    | Delay t -> (
        match flow with
        | FlowInherit -> walk in_rec mult FlowInherit t
        | FlowPoison -> walk in_rec None FlowPoison t)
    (* A [Force] evaluates its argument strictly once per enclosing
       evaluation, whatever flows around it (the result is strict at
       this point): reset to [FlowInherit]. Deferred work flowing into
       inner unknown calls is still refused by the argument
       classification there. Directly forced branch delays
       (if-then-else/case of delays) execute here per evaluation —
       walk their bodies directly instead of through the
       call-argument flow (which would poison them as escaping
       arguments). *)
    | Force t -> (
        match factor_ite_branches t with
        | Some (c, tb, eb) ->
            walk in_rec mult FlowInherit c;
            walk in_rec mult FlowInherit tb;
            walk in_rec mult FlowInherit eb
        | None -> (
            match view t with
            | Case (s, brs) ->
                walk in_rec mult FlowInherit s;
                List.iter
                  (fun b ->
                    match view b with
                    | Delay inner -> walk in_rec mult FlowInherit inner
                    | _ -> walk in_rec mult FlowInherit b)
                  brs
            | _ -> walk in_rec mult FlowInherit t))
    | Case (scrutinee, branches) ->
        walk in_rec mult FlowInherit scrutinee;
        List.iter (walk in_rec mult flow) branches
    | Constr (_, fields) ->
        List.iter (walk in_rec mult FlowInherit) fields
    | Var _ | Constant _ | Builtin _ | Error -> ()
    (* Unreachable: [view] strips every [TLocated]; the arm is only
       here for exhaustiveness. *)
    | TLocated _ -> ())
  in
  if debug_stats then share_stats_occ := FactorGroupMap.empty;
  walk false (Some 1) FlowInherit core;
  (* Binders in core that shadow prelude names: any candidate using those
     prelude names freely cannot be shared (occurrences would resolve to
     different binders). Computed once per round. *)
  let shadowed_prelude =
    let bound = factor_binders core in
    ExactNameSet.inter bound prelude_names
  in
  let best = ref None in
  FactorGroupMap.iter
    (fun key (count, first, any_rec, total_mult) ->
      if count >= 2 then begin
        (* Fate of this group for the default-off share-stats hook
           ([CABOL_DEBUG_UPLC_SHARE_STATS=1]): the same pure checks
           that decide the round winner, observed without changing it.
           (F1: occurrences inside a recursive/re-entered body run many
           times per syntactic site (hot-loop +2.65%). Factoring there
           is allowed only when the round-4 policy fee rule holds (see
           the round-4 note above):
             bytes_saved * 44 >= added_steps * 6.9236 * multiplicity,
           with per-occurrence policy multiplicities plus the definition
           binding once. Unknown multiplicity (or overflow): refuse.) *)
        let free = free_name_set first in
        (* F3: prelude names stay free in the shared definition only if
           no occurrence shadows them. If core binds a prelude name that
           the candidate uses freely, refuse (a shadowed occurrence
           would resolve to its local binder, changing the value). *)
        let uses_shadowed =
          not (ExactNameSet.is_empty (ExactNameSet.inter free shadowed_prelude))
        in
        (* Free de Bruijn indices are position-dependent: the same
           index at two occurrence sites can mean different binders,
           yet normalization keeps them literally. Only [Name]
           free variables (complete identity) are safe parameters. *)
        let has_db =
          ExactNameSet.exists
            (function DeBruijn _ -> true | Name _ -> false)
            free
        in
        let params =
          if param_free then snd (factor_shape prelude_names first)
          else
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
        (* A closed candidate still takes one dummy unit parameter
           (see [apply_factor_candidate]), so cost it as one
           parameter; the unit-constant argument is slightly cheaper
           than a variable (absorbed by the float comparison). *)
        let k_cost = max 1 k in
        let body_bits = factor_flat_bits first in
        let call_bits = 12 + (16 * k_cost) in
        let def_bits = 8 + (4 * k_cost) + body_bits in
        let saving =
          (count * body_bits) - def_bits - (count * call_bits)
        in
        (* Round-4 fee rule (F1c): the measured added steps per
           call (3k for k parameters) times the summed
           occurrence multiplicities, plus the measured
           definition binding (3 steps) once — in every
           branch, including non-recursive candidates and
           closed-body dummy parameters. Unknown ([None]):
           refuse. The round-1 rule is the special case
           [total = count] with the binding omitted. *)
        let fee_saved =
          (float_of_int saving /. 8.0) *. factor_lovelace_per_byte
        in
        let fate =
          if uses_shadowed then Fate_refuse "shadowed-prelude"
          else if has_db then Fate_refuse "free-debruijn-index"
          else if not hygienic then Fate_refuse "unhygienic-param"
          else if saving <= 0 then
            Fate_refuse (Printf.sprintf "saving-nonpositive/saving_bits=%d" saving)
          else
            match total_mult with
            | None -> Fate_refuse "mult-None"
            | Some total ->
                let steps =
                  factor_defn_binding_steps k_cost
                  + (factor_steps_per_call k_cost * total)
                in
                let fee_added =
                  float_of_int steps *. factor_lovelace_per_cek_step
                in
                if fee_saved >= fee_added then Fate_take saving
                else
                  Fate_refuse
                    (Printf.sprintf "fee/saved=%.1f/added=%.1f/total=%d"
                       fee_saved fee_added total)
        in
        collect (first, count, any_rec, total_mult, fate);
        (match fate with
        | Fate_refuse _ -> ()
        | Fate_take _ -> (
            match !best with
            | None -> best := Some (key, first, count, params, saving)
            | Some (_, _, _, _, best_saving) ->
                if saving > best_saving then
                  best := Some (key, first, count, params, saving)))
      end)
    !counts;
  !best

(** Every repeated candidate (first occurrence, syntactic count,
    dynamic execution total; [None] refuses), largest first. Runs the
    same selection as [best_factor_candidate] but discards the winner:
    analysis diagnostics (which rule refuses which candidate). *)
let factor_observe_candidates prelude_names core =
  let acc = ref [] in
  ignore
    (best_factor_candidate
       ~collect:(fun (first, count, _any_rec, total, _fate) ->
         acc := (first, count, total) :: !acc)
       prelude_names core);
  List.sort
    (fun (f1, _, _) (f2, _, _) ->
      compare (factor_flat_bits f2) (factor_flat_bits f1))
    !acc

(** Head-constructor sketch of a term to depth 3 for share-stats
    lines: identifies the duplicated shape without dumping kilobytes. *)
let rec share_stats_sketch depth term =
  if depth <= 0 then ".."
  else
    match view term with
    | TLocated (_, inner) -> share_stats_sketch depth inner
    | Var n -> string_of_name n
    | Constant _ -> "const"
    | Builtin b -> string_of_builtin b
    | Error -> "error"
    | Lambda (_, body) -> "lam(" ^ share_stats_sketch (depth - 1) body ^ ")"
    | Apply (f, x) ->
        "app(" ^ share_stats_sketch (depth - 1) f ^ " "
        ^ share_stats_sketch (depth - 1) x ^ ")"
    | Delay t -> "delay(" ^ share_stats_sketch (depth - 1) t ^ ")"
    | Force t -> "force(" ^ share_stats_sketch (depth - 1) t ^ ")"
    | Case (s, bs) ->
        "case(" ^ share_stats_sketch (depth - 1) s ^ "|"
        ^ String.concat ";" (List.map (share_stats_sketch (depth - 1)) bs)
        ^ ")"
    | Constr (tag, fs) ->
        "constr" ^ string_of_int tag ^ "("
        ^ String.concat ";" (List.map (share_stats_sketch (depth - 1)) fs)
        ^ ")"

(** Occurrence paths of every repeated group key: child steps from
    the core root (F function child, X argument, B lambda body,
    D delay body, ! force body, S scrutinee, R<n> nth branch),
    innermost-first, at most 6 paths per group. Debug-only
    ([CABOL_DEBUG_UPLC_SHARE_STATS=1]): one walk computing one
    grouping key per subterm. *)
let share_stats_locate prelude_names core =
  let param_free = factor_param_free () in
  let key_of sub =
    if param_free then GParam (fst (factor_shape prelude_names sub))
    else GExact (Cse.normalize_term sub)
  in
  let table = ref FactorGroupMap.empty in
  let add key path =
    let paths =
      match FactorGroupMap.find_opt key !table with
      | None -> []
      | Some paths -> paths
    in
    if List.length paths < 6 then
      table := FactorGroupMap.add key (paths @ [ path ]) !table
  in
  let rec walk path term =
    add (key_of term) path;
    match view term with
    | TLocated (_, inner) -> walk path inner
    | Var _ | Constant _ | Builtin _ | Error -> ()
    | Lambda (_, body) -> walk ("B" :: path) body
    | Apply (f, x) ->
        walk ("F" :: path) f;
        walk ("X" :: path) x
    | Delay t -> walk ("D" :: path) t
    | Force t -> walk ("!" :: path) t
    | Case (s, bs) ->
        walk ("S" :: path) s;
        List.iteri
          (fun i b -> walk ((Printf.sprintf "R%d" i) :: path) b)
          bs
    | Constr (_, fs) ->
        List.iteri
          (fun i f -> walk ((Printf.sprintf "C%d" i) :: path) f)
          fs
  in
  walk [] core;
  !table

(** Report one greedy factoring round: every repeated group,
    largest-first, with its fate. The round winner reads TAKEN; other
    saving-positive groups read deferred-outbid (they may vanish next
    round if they overlap the winner); the rest name their refusal
    rule. [rec] marks groups with an occurrence inside a
    recursive/re-entered body. The top 8 groups by bits also carry
    occurrence paths (innermost-first child steps). Runs the decision
    a second time purely diagnostically (the decision is pure: no
    global state, identical result). *)
let factor_report_round ~round ~where prelude_names core =
  if share_stats_enabled () then begin
    let acc = ref [] in
    let winner =
      best_factor_candidate
        ~collect:(fun (first, count, any_rec, total, fate) ->
          acc := (first, count, any_rec, total, fate) :: !acc)
        prelude_names core
    in
    let rows =
      List.sort
        (fun (f1, _, _, _, _) (f2, _, _, _, _) ->
          compare (factor_flat_bits f2) (factor_flat_bits f1))
        !acc
    in
    let winner_first =
      match winner with
      | None -> None
      | Some (_, wfirst, _, _, _) -> Some wfirst
    in
    let param_free = factor_param_free () in
    let key_of sub =
      if param_free then GParam (fst (factor_shape prelude_names sub))
      else GExact (Cse.normalize_term sub)
    in
    let locations = share_stats_locate prelude_names core in
    let rank = ref 0 in
    Printf.eprintf "share-stats %s round=%d groups=%d\n%!" where round
      (List.length rows);
    List.iter
      (fun (first, count, any_rec, total, fate) ->
        incr rank;
        let bits = factor_flat_bits first in
        let bytes = float_of_int bits /. 8.0 in
        let recoverable = float_of_int ((count - 1) * bits) /. 8.0 in
        let fnames =
          List.map string_of_name (ExactNameSet.elements (free_name_set first))
        in
        let shown =
          let rec take n xs =
            if n <= 0 then []
            else match xs with [] -> [] | x :: rest -> x :: take (n - 1) rest
          in
          let head = take 8 fnames in
          let tail = List.length fnames - List.length head in
          if tail > 0 then head @ [ Printf.sprintf "+%d-more" tail ] else head
        in
        let mult =
          match total with None -> "None" | Some m -> string_of_int m
        in
        let fate_s =
          match fate with
          | Fate_take s -> (
              match winner_first with
              | Some w when w == first ->
                  Printf.sprintf "TAKEN/saving_bits=%d" s
              | _ -> Printf.sprintf "deferred-outbid/saving_bits=%d" s)
          | Fate_refuse r -> "REFUSED:" ^ r
        in
        let occ_s =
          if !rank > 8 then "-"
          else
            match FactorGroupMap.find_opt (key_of first) !share_stats_occ with
            | None -> "?"
            | Some occs ->
                String.concat " "
                  (List.map
                     (fun (m, r, p) ->
                       Printf.sprintf "(mult=%s,rec=%b,poison=%b)"
                         (match m with None -> "None" | Some m -> string_of_int m)
                         r p)
                     (List.rev occs))
        in
        let paths_s =
          if !rank > 8 then "-"
          else
            match FactorGroupMap.find_opt (key_of first) locations with
            | None -> "?"
            | Some paths ->
                String.concat " "
                  (List.map
                     (fun p -> "[" ^ String.concat "" (List.rev p) ^ "]")
                     paths)
        in
        Printf.eprintf
          "share-stats %s round=%d bits=%d bytes=%.1f count=%d \
           recoverable_bytes=%.1f free=%d rec=%b mult=%s %s sketch=%s \
           fvars=%s occs=%s paths=%s\n\
           %!"
          where round bits bytes count recoverable (List.length fnames)
          any_rec mult fate_s
          (share_stats_sketch 3 first)
          (String.concat "," shown)
          occ_s paths_s)
      rows
  end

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
    | Constr (_, fields) -> List.iter (go shadowed) fields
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
let replace_factor_occurrences ~param_free prelude_names key f loc_params
    call_args term =
  let key_of sub =
    if param_free then GParam (fst (factor_shape prelude_names sub))
    else GExact (Cse.normalize_term sub)
  in
  (* Each call keeps the occurrence's outermost location on its head
     and each argument's occurrence-site span on the argument, so no
     source occurrence loses its map entries to the shared body
     (which keeps only the first occurrence's spans); a closed
     candidate's dummy unit argument carries no span. In free-variable
     parameterization mode [loc_params] is only a length (the shared
     parameter names): each occurrence contributes its own slot
     variables, in slot order, so regrouped occurrences pass the right
     values even when their free variables differ. A slot-count
     mismatch against a matching key is impossible; the occurrence is
     left unchanged defensively if it ever arises. *)
  let call occurrence =
    let outer_loc, _ = strip_outer_loc occurrence in
    let located =
      if param_free then
        match factor_occurrence_slots prelude_names occurrence with
        | slots when List.length slots = List.length loc_params ->
            List.map
              (fun (_, (name, loc_opt)) ->
                match loc_opt with
                | Some loc -> TLocated (loc, Var name)
                | None -> Var name)
              (List.combine loc_params slots)
        | _ -> raise Not_found
      else
        let var_locs = occurrence_var_locs loc_params occurrence in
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
    if compare_factor_group_key (key_of term) key = 0 then (
      match call term with
      | rewritten -> rewritten
      | exception Not_found -> term)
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
      | Constr (tag, fields) ->
          let fields' = List.map go fields in
          if List.for_all2 ( == ) fields' fields then term
          else Constr (tag, fields')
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
    | Constr (_, fields) -> List.iter walk fields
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
let apply_factor_candidate prelude_names used (key, first, _count, params, _saving)
    core =
  let param_free = factor_param_free () in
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
  (* In free-variable parameterization mode the call arguments come
     from each occurrence's own slot variables ([param_names] only sets
     the arity, and a closed candidate passes no slot arguments — only
     the dummy unit in [extra_args]); otherwise the occurrence is
     looked up by the first occurrence's free names. *)
  let loc_params =
    if param_free then (if params = [] then [] else param_names) else params
  in
  let core' =
    replace_factor_occurrences ~param_free prelude_names key f loc_params
      extra_args core
  in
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
    factor_report_round ~round:!bound ~where:"factor" prelude_names !current;
    (match best_factor_candidate prelude_names !current with
    | None -> continue := false
    | Some candidate ->
        current := apply_factor_candidate prelude_names used candidate !current;
        incr bound)
  done;
  !current

(** Mixed named/indexed inputs: inserting the shared-definition binder
    shifts every free de Bruijn index in the core (round-4 review r2:
    [DB(2)] denoting the prelude binder denoted the helper after
    insertion, turning [Success(919)] into [Failure]). The
    candidate-only guard cannot see this (the candidates may be
    named-only while the rest of the core is not), and the shift is
    mode-independent (it fires in [factorfree] exact-identity grouping
    too). Refuse the whole pass when the core mentions any de Bruijn
    name; the compile path never produces one (named terms only — de
    Bruijn names enter only through the text parsers and tools, never
    from a frontend), so the corpus cost is zero (judge-pinned). The
    prelude needs no check: [split_factor_prelude] only peels
    [Force (Builtin _)] definitions, which mention no names. *)
let rec factor_core_has_debruijn = function
  | TLocated (_, t) -> factor_core_has_debruijn t
  | Var (DeBruijn _) -> true
  | Lambda (DeBruijn _, _) -> true
  | Lambda (_, body) -> factor_core_has_debruijn body
  | Apply (f, x) -> factor_core_has_debruijn f || factor_core_has_debruijn x
  | Delay t | Force t -> factor_core_has_debruijn t
  | Case (scrutinee, branches) ->
      factor_core_has_debruijn scrutinee
      || List.exists factor_core_has_debruijn branches
  | Constr (_, fields) -> List.exists factor_core_has_debruijn fields
  | Var _ | Constant _ | Builtin _ | Error -> false

(** O3-only code factoring: abstract repeated alpha-equivalent subtrees
    into shared definitions just inside the forced-builtin prelude.
    O0/O1/O2 never call it. *)
let factor_repeated_subtrees term =
  let prelude, core = split_factor_prelude term in
  if factor_core_has_debruijn core then term
  else
    let prelude_names =
      List.fold_left
        (fun acc (name, _) -> ExactNameSet.add name acc)
        ExactNameSet.empty prelude
    in
    let used = factor_all_names term in
    let core' = factor_core prelude_names used core in
    factor_report_round ~round:(-1) ~where:"final" prelude_names core';
    if core' == core then term else wrap_factor_prelude prelude core'

(** Beta2 span keeper (round 2, O3-only): zero-byte declaration-span
    preservation for beta2 inlines.

    The O3 map ties a declaration span to a binder by NAME
    ([Span_final_complete]: [Var] and [Lambda] look the binder's base
    name up in the backend's name->loc table). When beta2 inlines a
    var-arg redex [[(lam y B) (Var x)]] and [y] is a source-declared
    binder, no node named [y] remains, so [y]'s declaration span maps
    nowhere (a dead span). Names cost 0 bytes in flat UPLC (de Bruijn),
    so instead of substituting [y] away the keeper alpha-renames [x]'s
    binder and all its occurrences in [x]'s scope to [y]: the surviving
    binder carries [y]'s name and declaration span, and the redex
    becomes [[(lam y B) (Var y)]], which the normal [beta_reduce] then
    inlines. The renamed output is the substituted output up to the
    [x]<->[y] swap inside [x]'s scope, so flat bytes are unchanged;
    only display names (text and map entries) change.

    The keeper fires only when all of these hold:
    - [y] is source-declared (in [span_keeper_decls], the explicit
      source-declaration keys of the backend's O3 name->loc table;
      derived optimized-CPS bindings are excluded because their spans
      ride on lowered-node provenance) and [x] is not (renaming must
      not orphan [x]'s own declaration entry);
    - [beta_reduce] would inline this redex (same gates, checked with
      the same functions: at least one use, strictness, capture safety,
      single use or small total multi-use — for a variable argument the
      strictness and profitability gates always pass and capture only
      fails on duplicate binders);
    - [y] occurs nowhere in [x]'s scope outside this redex (no capture
      of free occurrences, no shadowing, no conflicting second rename
      target for [x]).
    Anything else (generated binders, app/const args, declined redexes)
    keeps the exact current behavior. App-arg redexes with a source
    binder are never inlined in the corpus (zero uses, or the strictness
    gate declines them), so their binders — the last carriers of their
    declaration spans — always survive; the keeper log records every
    such redex it sees. *)
let span_keeper_decls : SSet.t ref = ref SSet.empty

let set_span_keeper_decls names =
  span_keeper_decls
    := List.fold_left (fun acc n -> SSet.add n acc) SSet.empty names

let clear_span_keeper_decls () = span_keeper_decls := SSet.empty

(** Mirror of [Span_final_complete.find_loc]: the O3 map looks a binder
    base name up verbatim, then with underscores retargeted to hyphens
    (LINKAGE / WS identifiers). A name is declaration-carrying exactly
    when either form is in the backend's table. *)
let keeper_unsanitise name =
  String.map (function '_' -> '-' | c -> c) name

let keeper_is_declared base =
  SSet.mem base !span_keeper_decls
  || (String.contains base '_'
     && SSet.mem (keeper_unsanitise base) !span_keeper_decls)

let keeper_logging () = Cabol_common.Debug_env.getenv_opt "CABOL_BETA2_KEEPER_LOG" <> None

let keeper_log fmt =
  Printf.ksprintf
    (fun s ->
      if keeper_logging () then Printf.eprintf "[beta2-keeper] %s\n%!" s)
    fmt

(** Every exact-[target] occurrence (binder or variable) in [term] sits
    inside a [Lambda (target, _)] subtree — i.e. [target] is neither
    free nor bound elsewhere in [term]. TLocated wrappers are
    transparent. *)
let rec keeper_target_confined target = function
  | TLocated (_, t) -> keeper_target_confined target t
  | Var n -> n <> target
  | Lambda (n, b) -> n = target || keeper_target_confined target b
  | Apply (f, x) ->
      keeper_target_confined target f && keeper_target_confined target x
  | Delay t | Force t -> keeper_target_confined target t
  | Case (scrutinee, branches) ->
      keeper_target_confined target scrutinee
      && List.for_all (keeper_target_confined target) branches
  | Constr (_, fields) -> List.for_all (keeper_target_confined target) fields
  | Constant _ | Error | Builtin _ -> true

(** Mirror of [beta_reduce]'s redex case: whether the inherited gates
    inline [[(lam y b) arg]] ([`Inline]) or leave the binding
    ([`Keep_gated] for zero uses / strictness / capture,
    [`Keep_unprofitable] for a large multi-use total argument). *)
let beta_inline_verdict y b arg =
  let uses = count_name_uses y b in
  let arg_is_total = Totality.asked "keeper_verdict" arg in
  let strictness_ok = arg_is_total || occurs_strict_name y b in
  if uses >= 1 && strictness_ok && subst_name_is_safe y arg b
     && not (Uplc_ast.term_contains_impure arg) then
    let w = term_weight arg in
    if not (captured_data_key y arg b)
       && (uses = 1 || (arg_is_total && is_inline_profitable ~weight:w ~uses)) then
      `Inline
    else `Keep_unprofitable
  else `Keep_gated

(** A var-arg redex the keeper may claim: [Apply (Lambda (y, b), arg)]
    with [arg] a (possibly located) variable [x], [y]/[x] plain named
    binders, [y] source-declared, [x] not, and the inherited
    [beta_reduce] gates passing on the unreduced children (the verdict
    is stable under the inner inlines the follow-up [beta_reduce]
    applies first: substitution preserves other-binder use counts, and
    a variable argument is total, so strictness and profitability hold
    before and after while capture of [(Var y)] for [y] cannot fail on
    duplicate-free input). Non-var-arg redexes with a source binder are
    only logged (their binders survive unless beta inlines them — the
    corpus evidence says it never does). *)
let keeper_claim y b arg =
  match (y, view arg) with
  | (Name (ys, _) as y_name), Var ((Name (xs, _) as x)) ->
      if x = y_name then None
      else if not (keeper_is_declared ys) then None
      else if keeper_is_declared xs then (
        keeper_log "skip: arg binder %s is itself source-declared" xs;
        None)
      else (
        match beta_inline_verdict y_name b arg with
        | `Inline ->
            keeper_log "claim: rename %s to %s" xs ys;
            Some (x, y_name)
        | `Keep_gated ->
            keeper_log "skip: redex for %s gated (beta leaves it)" ys;
            None
        | `Keep_unprofitable ->
            keeper_log "skip: redex for %s unprofitable (beta leaves it)" ys;
            None)
  | (Name (ys, _) as y_name), _ ->
      if keeper_is_declared ys then (
        let verdict =
          match beta_inline_verdict y_name b arg with
          | `Inline -> "INLINE"
          | `Keep_gated -> "keep-gated"
          | `Keep_unprofitable -> "keep-unprofitable"
        in
        keeper_log "note: non-var-arg redex for source binder %s: beta=%s" ys
          verdict);
      None
  | _ -> None

(** Consume the rename requests targeting binder [x] in its scope
    [scope]: a single unconflicted target confined to its requesting
    redexes renames [x]'s scope to it, else the requests are dropped
    (the follow-up [beta_reduce] then inlines normally). Returns the
    (possibly renamed) binder, scope, and leftover requests. *)
let keeper_consume_requests x scope reqs =
  let for_x, rest = List.partition (fun (rx, _) -> rx = x) reqs in
  let name_str = function
    | Name (s, _) -> s
    | DeBruijn i -> string_of_int i
  in
  match List.sort_uniq compare (List.map snd for_x) with
  | [ y ] when keeper_target_confined y scope ->
      keeper_log "apply: rename binder %s to %s" (name_str x) (name_str y);
      (y, uplc_subst_name x (Var y) scope, rest)
  | [ y ] ->
      keeper_log "veto: %s occurs outside the requesting redex" (name_str y);
      (x, scope, rest)
  | _ :: _ :: _ ->
      keeper_log "veto: conflicting rename targets for one binder";
      (x, scope, rest)
  | [] -> (x, scope, reqs)

(** Pure rename pre-pass: recurse like [beta_reduce] but inline nothing.
    A claimed redex is left pending and its [(x, y)] request floats up;
    at [x]'s binder — a plain [Lambda] or a redex function — a single
    unconflicted request renames [x]'s scope to [y] when [y] is confined
    to the requesting redex, else the request is dropped and the
    follow-up [beta_reduce] inlines normally. Returns the rewritten term
    and the unconsumed requests. *)
let rec keeper_rename_pass term =
  match term with
  | TLocated (loc, t) ->
      let t', reqs = keeper_rename_pass t in
      (TLocated (loc, t'), reqs)
  | Apply (Lambda (y, b), arg) -> (
      let b', reqs_b = keeper_rename_pass b in
      let arg', reqs_a = keeper_rename_pass arg in
      (* The redex binder itself may be a rename target for requests
         from [b] (nested redexes); the binder does not scope over
         [arg], so requests from [arg] targeting [y] cannot arise on
         scope-valid input and float on. *)
      let y', b'', reqs_b' = keeper_consume_requests y b' reqs_b in
      let reqs = reqs_b' @ reqs_a in
      match keeper_claim y' b'' arg' with
      | Some (x, y_name) ->
          (Apply (Lambda (y', b''), arg'), (x, y_name) :: reqs)
      | None -> (Apply (Lambda (y', b''), arg'), reqs))
  | Apply (f, x) ->
      let f', reqs_f = keeper_rename_pass f in
      let x', reqs_x = keeper_rename_pass x in
      (Apply (f', x'), reqs_f @ reqs_x)
  | Lambda (x, body) ->
      let body', reqs = keeper_rename_pass body in
      let x', body'', reqs' = keeper_consume_requests x body' reqs in
      (Lambda (x', body''), reqs')
  | Delay t ->
      let t', reqs = keeper_rename_pass t in
      (Delay t', reqs)
  | Force t ->
      let t', reqs = keeper_rename_pass t in
      (Force t', reqs)
  | Case (scrutinee, branches) ->
      let scrutinee', reqs_s = keeper_rename_pass scrutinee in
      let branches', reqs_bs =
        List.fold_right
          (fun branch (acc, reqs) ->
            let branch', reqs_b = keeper_rename_pass branch in
            (branch' :: acc, reqs_b @ reqs))
          branches ([], [])
      in
      (Case (scrutinee', branches'), reqs_s @ reqs_bs)
  | Constr (tag, fields) ->
      let fields', reqs =
        List.fold_right
          (fun field (acc, reqs) ->
            let field', reqs_f = keeper_rename_pass field in
            (field' :: acc, reqs_f @ reqs))
          fields ([], [])
      in
      (Constr (tag, fields'), reqs)
  | Var _ | Constant _ | Error | Builtin _ -> (term, [])

(* A strict first argument can block beta reduction of every argument
   that follows it. Remove a later, already evaluated argument by
   walking back through the matching lambdas. Keep all earlier
   applications in order and check every intervening binder for capture. *)
let inline_curried term =
  let rec walk t =
    let t = map_opt_children walk t in
    match t with
    | Apply (f, a) when (match view f with Apply _ -> true | _ -> false) ->
        let rec peel depth = function
          | TLocated (loc, b) ->
              Option.map (fun x -> TLocated (loc,x)) (peel depth b)
          | Apply (g, x) ->
              Option.map (fun h -> Apply (h,x)) (peel (depth+1) g)
          | t -> descend depth t
        and descend depth = function
          | TLocated (loc, b) ->
              Option.map (fun x -> TLocated (loc,x)) (descend depth b)
          | Lambda ((Name _ as x), b) when depth > 0 && view a <> Var x ->
              Option.map (fun r -> Lambda (x,r)) (descend (depth-1) b)
          | Lambda ((Name _ as x), b) when depth = 0 ->
              let ok = match view a with
                | Var (Name _) -> subst_name_is_safe x a b
                | Constant _ -> count_name_uses_capped 2 x b <= 1
                | _ -> false in
              if ok then Some (uplc_subst_name x a b) else None
          | _ -> None
        in
        (match view a with
         | Var (Name _) | Constant _ -> Option.value ~default:t (peel 0 f)
         | _ -> t)
    | _ -> t
  in walk term

(** Beta2, O3-only ([CABOL_DEBUG_UPLC_DISABLE] name ["beta2"]): one
    [beta_reduce] round plus [eliminate_dead_bindings_fixpoint] after the
    single-shot passes ([pv11list]) and before [cse], preceded by the
    span-keeper rename pre-pass (inert unless the backend supplies the
    declaration-name set: without it no redex is claimed and the output
    is bit-identical to the keeper-less run). The single-shot
    passes build beta redexes [[(lam p (case p ...)) E]] after the
    fixpoint's beta already ran; a variable [E] is total, so the inherited
    [beta_reduce] soundness gates (strictness, capture, the Blaster rule
    against duplicating non-total multi-use decoders) already cover this
    round — no new gate is added. Disabled, the pipeline is bit-identical
    to the run without it. Measured against variant (b) (a full fixpoint
    rerun at this slot): byte-identical UPLC and fees on the whole cost
    corpus, so the smaller round ships. *)
let beta2_reduce term =
  let renamed, leftover =
    if SSet.is_empty !span_keeper_decls then (term, [])
    else keeper_rename_pass term
  in
  (match leftover with
  | [] -> ()
  | _ :: _ -> keeper_log "leftover requests: %d (binder never met)" (List.length leftover));
  renamed |> beta_reduce |> eliminate_dead_bindings_fixpoint


(** Default-off continuation statistics (lane 42 W1): with
    [CABOL_DEBUG_CONT_STATS=1], each pipeline stage below reports one
    [cont-stats uplc-pass ...] line with the UPLC node count and,
    on encodable programs, the exact byte size including the header.
    Normal builds (flag unset) only pay one environment lookup per
    stage. *)
let cont_stats_enabled () =
  Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_CONT_STATS" = Some "1"

let note_uplc_pass name term =
  if cont_stats_enabled () then (
    Printf.eprintf "cont-stats uplc-pass %s nodes=%d\n%!" name (node_count term);
    match Flat_encode.term_bits term with
    | None -> ()
    | Some bits ->
        (* Three version bytes plus the mandatory final filler bit. *)
        Printf.eprintf "cont-stats uplc-flat %s bytes=%d bits=%d\n%!" name
          (4 + bits / 8) bits);
  term

(** O3 pipeline body shared by [optimize_at_level] and
    [optimize_o3_without_factor]. The paired control runs every O3 pass
    except the final factoring pass, so other O3 savings cannot mask a
    factoring fee regression (round 5: the full-O3 comparisons are
    paired factor-disabled versus enabled). *)
let optimize_o3_term ~factor ?(data_roundtrips = false) ?(uplcrane_mode = false)
    ?depth_guard term =
  (* Depth-guarded tail (depth-rescue rung of [ensure_encodable_depth]):
     when [depth_guard] is supplied (the [depth_fits] predicate), a tail
     shaping pass that would push a fitting term over the encodable
     nesting limit is rolled back. The pv11pair/pv11list rewrites trade
     projections for Case+lambda nests and CSE/fbprelude trade terms for
     shared lets — each can re-deepen a spine that the earlier passes
     just compressed under the limit (CU-176: 1018 after lazycase, 1090
     after the tail). Rollback is semantics-free (skipping an optional
     rewrite) and, with no [depth_guard], the pipeline is unchanged. *)
  let guarded pass t =
    match depth_guard with
    | None -> pass t
    | Some fits ->
        let t' = pass t in
        if fits t && not (fits t') then t else t'
  in
  (* Maximum: all O2 passes + force/delay, eta, Z sharing, CSE.
     [timed] is the default-off per-pass timer (CABOL_PHASE_TIMINGS=1);
     round 0 is outside the fixpoint loop. Single-shot passes run in
     dependency order: choosedata before pv11case because R1 results
     are known-Bool conditions pv11case consumes (running after would
     miss the composition in this run — none of these passes loops),
     then lazycase on pv11case's output as before. *)
  let module PT = Cabol_common.Phase_timings in
  let timed ~round name pass term = PT.with_pass ~round name (fun () -> pass term) in
  (* Lane 86 r32 (review r30 B4): forcedelay/beta/constfold to a local
     fixpoint. Checked-statement join chains propagate constants one
     join per outer round (~5 rounds per join: each round's forcedelay
     cancels one pair, beta inlines the newly-constant guards,
     constfold folds and selects — but beta already ran). Looping the
     trio until it stops changing collapses the whole cascade into one
     round; the budget only guards against a pathological cycle and
     falling through to the outer round preserves convergence. *)
  (* Exact (uncapped) use counts with the same traversal as
     [build_use_map] (binders are globally unique, so name counts are
     exact). The fused round refreshes the map on count-changing
     steps instead of rebuilding it: an ifThenElse-select drops a
     branch (subtract its uses), a single-use move zeroes its binder
     (relocated uses preserve every other count), a multi-use dup
     sets dirty (exact walks thereafter). *)
  let rec use_counts acc = function
    | TLocated (_, t) -> use_counts acc t
    | Var n ->
        let c = try NameUseMap.find n acc with Not_found -> 0 in
        NameUseMap.add n (c + 1) acc
    | Lambda (_, body) -> use_counts acc body
    | Apply (f, x) -> use_counts (use_counts acc f) x
    | Delay t -> use_counts acc t
    | Force t -> use_counts acc t
    | Case (scrutinee, branches) ->
        List.fold_left use_counts (use_counts acc scrutinee) branches
    | Constr (_, fields) -> List.fold_left use_counts acc fields
    | _ -> acc
  in
  let build_use_map_exact term = use_counts NameUseMap.empty term in
  let note_dropped mapref dropped =
    let sub = use_counts NameUseMap.empty dropped in
    let map = !mapref in
    mapref :=
      NameUseMap.merge
        (fun _ old subc ->
          match old, subc with
          | None, _ -> None
          | Some c, None -> Some c
          | Some c, Some d -> Some (max 0 (c - d)))
        map sub
  in
  (* Lane 86 r32 (review r30 B4): root-to-use-site paths for the
     fused pass. After an inline, only the graft spine (result root
     down to each use site) can hold newly exposed redexes: sibling
     subtrees are unchanged with exact counts, and argument interiors
     keep their verdicts (single-use moves preserve every other
     count; multi-use leftovers fall through to the next round, which
     re-verifies). Reprocessing just the spine replaces the full
     result re-walk. *)
  let rec subst_shared_paths target arg body =
    let prefix step paths = List.map (fun p -> step :: p) paths in
    match body with
    | TLocated (loc, Var name) when name = target ->
        (relocate_variable_use loc arg, [ [] ])
    | TLocated (loc, t) ->
        let (t', paths) = subst_shared_paths target arg t in
        if t' == t then (body, []) else (TLocated (loc, t'), prefix SLoc paths)
    | Var name when name = target -> (arg, [ [] ])
    | Var _ -> (body, [])
    | Lambda (name, _) when name = target -> (body, [])
    | Lambda (name, b) ->
        let (b', paths) = subst_shared_paths target arg b in
        if b' == b then (body, []) else (Lambda (name, b'), prefix SLam paths)
    | Apply (f, x) ->
        let (f', pf) = subst_shared_paths target arg f in
        let (x', px) = subst_shared_paths target arg x in
        if f' == f && x' == x then (body, [])
        else (Apply (f', x'), prefix SAppF pf @ prefix SAppX px)
    | Delay t ->
        let (t', p) = subst_shared_paths target arg t in
        if t' == t then (body, []) else (Delay t', prefix SDelay p)
    | Force t ->
        let (t', p) = subst_shared_paths target arg t in
        if t' == t then (body, []) else (Force t', prefix SForce p)
    | Case (s, bs) ->
        let (s', ps) = subst_shared_paths target arg s in
        let (bs', pbs) =
          List.fold_right
            (fun (i, b) (acc, paths) ->
              let (b', p) = subst_shared_paths target arg b in
              (b' :: acc, prefix (SCaseB i) p @ paths))
            (List.mapi (fun i b -> (i, b)) bs)
            ([], [])
        in
        if s' == s && List.for_all2 ( == ) bs' bs then (body, [])
        else (Case (s', bs'), prefix SCaseS ps @ pbs)
    | Constr (tag, fs) ->
        let (fs', pfs) =
          List.fold_right
            (fun (i, f) (acc, paths) ->
              let (f', p) = subst_shared_paths target arg f in
              (f' :: acc, prefix (SConstrF i) p @ paths))
            (List.mapi (fun i f -> (i, f)) fs)
            ([], [])
        in
        if List.for_all2 ( == ) fs' fs then (body, [])
        else (Constr (tag, fs'), pfs)
    | term -> (term, [])
  in
  (* Path-tracking multi-use substitution: each use site gets its own
     alpha-freshened copy (mirrors [uplc_subst_name_fresh_copies'). *)
  let rec subst_fresh_paths target arg body =
    let prefix step paths = List.map (fun p -> step :: p) paths in
    match body with
    | TLocated (loc, t) ->
        let (t', paths) = subst_fresh_paths target arg t in
        if t' == t then (body, []) else (TLocated (loc, t'), prefix SLoc paths)
    | Var n when n = target -> (alpha_freshen_binders arg, [ [] ])
    | Var _ as var -> (var, [])
    | Lambda (n, _) when n = target -> (body, [])
    | Lambda (n, b) ->
        let (b', paths) = subst_fresh_paths target arg b in
        if b' == b then (body, []) else (Lambda (n, b'), prefix SLam paths)
    | Apply (f, x) ->
        let (f', pf) = subst_fresh_paths target arg f in
        let (x', px) = subst_fresh_paths target arg x in
        if f' == f && x' == x then (body, [])
        else (Apply (f', x'), prefix SAppF pf @ prefix SAppX px)
    | Delay t ->
        let (t', p) = subst_fresh_paths target arg t in
        if t' == t then (body, []) else (Delay t', prefix SDelay p)
    | Force t ->
        let (t', p) = subst_fresh_paths target arg t in
        if t' == t then (body, []) else (Force t', prefix SForce p)
    | Case (s, bs) ->
        let (s', ps) = subst_fresh_paths target arg s in
        let (bs', pbs) =
          List.fold_right
            (fun (i, b) (acc, paths) ->
              let (b', p) = subst_fresh_paths target arg b in
              (b' :: acc, prefix (SCaseB i) p @ paths))
            (List.mapi (fun i b -> (i, b)) bs)
            ([], [])
        in
        if s' == s && List.for_all2 ( == ) bs' bs then (body, [])
        else (Case (s', bs'), prefix SCaseS ps @ pbs)
    | Constr (tag, fs) ->
        let (fs', pfs) =
          List.fold_right
            (fun (i, f) (acc, paths) ->
              let (f', p) = subst_fresh_paths target arg f in
              (f' :: acc, prefix (SConstrF i) p @ paths))
            (List.mapi (fun i f -> (i, f)) fs)
            ([], [])
        in
        if List.for_all2 ( == ) fs' fs then (body, [])
        else (Constr (tag, fs'), pfs)
    | term -> (term, [])
  in
  (* Collect locally-bound names in a freshened copy so the fused
     round falls back to exact walks for them (their map counts do not
     exist yet). The walk is over a tiny profitable argument. *)
  let rec fresh_binders acc = function
    | TLocated (_, t) -> fresh_binders acc t
    | Lambda (n, b) -> fresh_binders (n :: acc) b
    | Apply (f, x) -> fresh_binders (fresh_binders acc f) x
    | Delay t | Force t -> fresh_binders acc t
    | Case (s, bs) ->
        List.fold_left fresh_binders (fresh_binders acc s) bs
    | Constr (_, fs) -> List.fold_left fresh_binders acc fs
    | _ -> acc
  in
  let child_at t step =
    match (t, step) with
    | (TLocated (_, t), SLoc) -> Some t
    | (Apply (f, _), SAppF) -> Some f
    | (Apply (_, x), SAppX) -> Some x
    | (Lambda (_, b), SLam) -> Some b
    | (Delay t, SDelay) -> Some t
    | (Force t, SForce) -> Some t
    | (Case (s, _), SCaseS) -> Some s
    | (Case (_, bs), SCaseB i) -> (
        try Some (List.nth bs i) with _ -> None)
    | (Constr (_, fs), SConstrF i) -> (
        try Some (List.nth fs i) with _ -> None)
    | _ -> None
  in
  let rebuild_child t step c c' =
    if c' == c then t
    else
      match (t, step) with
      | (TLocated (loc, _), SLoc) -> TLocated (loc, c')
      | (Apply (_, x), SAppF) -> Apply (c', x)
      | (Apply (f, _), SAppX) -> Apply (f, c')
      | (Lambda (n, _), SLam) -> Lambda (n, c')
      | (Delay _, SDelay) -> Delay c'
      | (Force _, SForce) -> Force c'
      | (Case (_, bs), SCaseS) -> Case (c', bs)
      | (Case (s, bs), SCaseB i) ->
          Case (s, List.mapi (fun j b -> if j = i then c' else b) bs)
      | (Constr (tag, fs), SConstrF i) ->
          Constr (tag, List.mapi (fun j f -> if j = i then c' else f) fs)
      | _ -> t
  in
  let beta_constfold_fixpoint_inner budget term =
    (* Lane 86 r32 (review r30 B4): FUSED scheduling for the trio.
       The rewrite decisions are exactly the three single passes'
       node-level rules in the same fd/beta/cf order with the same
       gates, but instead of re-traversing the whole term per round,
       each node retries the three single-node steps to stability and
       a beta inline recurses into its own result (like CPS
       [shrink_term]). A checked-statement join chain then collapses
       in one traversal instead of ~5 trio rounds per join; the round
       loop below only re-verifies convergence. [budget] now counts
       node firings (was: trio rounds); exhaustion returns the current
       term exactly as before, and the outer O3 loop still runs its
       own gated fixpoint. *)
    let fuel = ref budget in
    let fire () = if !fuel <= 0 then false else (decr fuel; true) in

    (* Node-level constfold step (children already processed): the
       [constant_fold] match arms without child recursion; results go
       back through the node loop. *)
    let folded_const left right value =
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
    let rec cf_step mapref = function
      | Apply (Apply ((Builtin op | TLocated (_, Builtin op)), left), right) as term -> (
          match op, view left, view right with
          | AddInteger, Constant (Integer a), Constant (Integer b) ->
              folded_const left right (Integer (Z.add a b))
          | SubtractInteger, Constant (Integer a), Constant (Integer b) ->
              folded_const left right (Integer (Z.sub a b))
          | MultiplyInteger, Constant (Integer a), Constant (Integer b) ->
              folded_const left right (Integer (Z.mul a b))
          | DivideInteger, Constant (Integer a), Constant (Integer b)
            when not (Z.equal b Z.zero)
                 && not
                      (Z.equal a (Z.pow (Z.of_int 2) 255)
                       && Z.equal b Z.minus_one) ->
              folded_const left right (Integer (Z.fdiv a b))
          | QuotientInteger, Constant (Integer a), Constant (Integer b)
            when not (Z.equal b Z.zero)
                 && not
                      (Z.equal a (Z.pow (Z.of_int 2) 255)
                       && Z.equal b Z.minus_one) ->
              folded_const left right (Integer (Z.div a b))
          | EqualsInteger, Constant (Integer a), Constant (Integer b) ->
              folded_const left right (Bool (Z.equal a b))
          | LessThanInteger, Constant (Integer a), Constant (Integer b) ->
              folded_const left right (Bool (Z.lt a b))
          | LessThanEqualsInteger, Constant (Integer a), Constant (Integer b)
            ->
              folded_const left right (Bool (Z.leq a b))
          | AppendByteString, Constant (ByteString a), Constant (ByteString b)
            ->
              folded_const left right (ByteString (Bytes.cat a b))
          | EqualsByteString, Constant (ByteString a), Constant (ByteString b)
            ->
              folded_const left right (Bool (Bytes.equal a b))
          | EqualsString, Constant (String a), Constant (String b) ->
              folded_const left right (Bool (String.equal a b))
          | EqualsData, Constant (Data a), Constant (Data b) ->
              folded_const left right (Bool (a = b))
          | AddInteger, Constant (Integer n), _ when Z.equal n Z.zero ->
              right
          | AddInteger, _, Constant (Integer n) when Z.equal n Z.zero ->
              left
          | MultiplyInteger, Constant (Integer n), _ when Z.equal n Z.one ->
              right
          | MultiplyInteger, _, Constant (Integer n) when Z.equal n Z.one ->
              left
          | SubtractInteger, _, Constant (Integer n) when Z.equal n Z.zero ->
              left
          | DivideInteger, _, Constant (Integer n) when Z.equal n Z.one ->
              left
          | _ -> term)
      | Force
          (Apply
             ( Apply (Apply (Force (Builtin IfThenElse), condition), then_branch),
               else_branch )) as term -> (
          match view condition with
          | Constant (Bool true) ->
              (note_dropped mapref else_branch;
               Force then_branch)
          | Constant (Bool false) ->
              (note_dropped mapref then_branch;
               Force else_branch)
          | _ -> term)
      | Case (scrutinee, branches) as term -> (
          (* CIP-85 SOP beta-fold: [Case (Constr (i, args), branches)]
             with total args steps to branch [i] applied to [args].
             Totality of every field keeps the strict left-to-right
             field evaluation (and any reordering against the branch
             evaluation) unobservable. Non-trivial args are let-bound
             once, in order, so no allocation is duplicated; trivial
             (value) args apply directly. *)
          match view scrutinee with
          | Constr (i, args)
            when i >= 0 && i < List.length branches
                 && List.for_all is_total args ->
              List.iteri
                (fun j b -> if j <> i then note_dropped mapref b)
                branches;
              let branch = List.nth branches i in
              if List.for_all is_value args then
                List.fold_left (fun f a -> Apply (f, a)) branch args
              else
                let vars = List.map (fun _ -> fresh_name "sop_arg") args in
                let applied =
                  List.fold_left (fun f v -> Apply (f, Var v)) branch vars
                in
                List.fold_right
                  (fun (v, a) acc -> Apply (Lambda (v, acc), a))
                  (List.combine vars args) applied
          | _ -> term)
      | term -> term
    and fd_step = function
      | Force (Delay t) -> t
      | term -> term
    and beta_firing mapref dirty = function
      | Apply (f, arg) as orig -> (
          match expose_lambda f with
          | None -> (orig, [], false)
          | Some (name, body) ->
          (* Identical gates to [beta_reduce_mapped]'s redex arm; the
             children are already processed by the traversal below, so
             no recursion here. [TLocated] wrappers around the lambda
             are provenance only. An inline returns its use-site paths;
             the node loop reprocesses just the graft spine. *)
          let uses =
            if ExactNameSet.mem name !dirty then
              (count_name_uses name) body
            else map_uses !mapref name
          in
          if uses < 1 then (orig, [], false)
          else if
            uses >= 2
            && not
                 (is_inline_profitable
                    ~weight:
                      (term_weight_capped (weight_cap_for_uses uses) arg)
                    ~uses)
          then (orig, [], false)
          else
            let strict_first =
              (occurs_strict_name name) body
            in
            let arg_is_total =
              if Totality.trace_active () then
                Totality.asked
                  (if strict_first then "beta_profit" else "beta_strict")
                  arg
              else is_total arg
            in
            let strictness_ok = arg_is_total || strict_first in
            let multi_ok = uses = 1 || arg_is_total in
            if
              multi_ok && strictness_ok
              && not (Uplc_ast.term_contains_impure arg)
              && not (captured_data_key name arg body)
              && subst_name_is_safe name arg body
            then (
              if uses = 1 then (
                let (r, paths) =
                  (subst_shared_paths name arg) body
                in
                if paths = [] then (r, [], false)
                else (
                  mapref := NameUseMap.add name 0 !mapref;
                  (r, paths, false)))
              else (
                (* Per-name dirty: only the argument's free names gain
                   uses, so only they fall back to exact walks; every
                   other name keeps its (refreshed) map count. *)
                dirty :=
                  ExactNameSet.union
                    (free_name_set arg) !dirty;
                (subst_fresh_paths name arg) body
                  |> fun (r, paths) -> (r, paths, true)))
            else (orig, [], false))
      | term -> (term, [], false)
    and fused mapref dirty term =
      (* Hoisted out of the per-node loop: [pass_enabled] reads the
         environment on every call. *)
      let fd_on = pass_enabled "forcedelay" in
      let rec go ctx t =
        (* Post-order: children first (share-preserving), then the
           node loop to stability. *)
        let t =
          match t with
          | TLocated (loc, t) as orig ->
              let t' = go ctx t in
              if t' == t then orig else TLocated (loc, t')
          | Apply (f, x) as orig ->
              let f' = go ctx f in
              let x' = go ctx x in
              if f' == f && x' == x then orig else Apply (f', x')
          | Lambda (name, body) as orig ->
              let body' = go ctx body in
              if body' == body then orig else Lambda (name, body')
          | Delay t as orig ->
              let t' = go ctx t in
              if t' == t then orig else Delay t'
          | Force t as orig ->
              let t' = go ctx t in
              if t' == t then orig else Force t'
          | Case (scrutinee, branches) as orig ->
              let scrutinee' = go ctx scrutinee in
              let branches' = List.map (go ctx) branches in
              if scrutinee' == scrutinee && List.for_all2 ( == ) branches' branches
              then orig
              else Case (scrutinee', branches')
          | Constr (tag, fields) as orig ->
              let fields' = List.map (go ctx) fields in
              if List.for_all2 ( == ) fields' fields then orig
              else Constr (tag, fields')
          | term -> term
        in
        loop ctx t
      and loop ctx t =
        if !fuel <= 0 then t
        else
          let t1 = if fd_on then fd_step t else t in
          let (t2, paths, dup) = beta_firing mapref dirty t1 in
          (* A beta inline exposes redexes along the graft spine only:
             reprocess result root down to each use site. fd/cf results
             only rewrap processed children, so the loop suffices. *)
          let t2 =
            if t2 == t1 then t2
            else (process_paths ctx t2 paths dup)
          in
          let t3 = cf_step mapref t2 in
          if t3 == t then t
          else (
            if fire () then loop ctx t3 else t3)

      and process_paths ctx t paths dup =
        List.fold_left (fun t p -> descend_into ctx t p dup) t paths
      and descend_into ctx t path dup =
        if !fuel <= 0 then t
        else
          match path with
          | [] ->
              if dup then (
                (* A freshened copy interior is new: exact walks for its
                   fresh binders, then normalize it fully. *)
                dirty :=
                  ExactNameSet.union
                    (ExactNameSet.of_list (fresh_binders [] t))
                    !dirty;
                go 1 t)
              else loop 1 t
          | step :: rest -> (
              match child_at t step with
              | None ->
                  t
              | Some c ->
                  let c' = descend_into ctx c rest dup in
                  let t' = rebuild_child t step c c' in
                  (* Always re-loop graft-spine nodes: a splice below can
                     make this node a redex even when the child itself is
                     stable (the use-site application becomes a beta
                     redex once its function is spliced). *)
                  loop ctx t')
      in
      go 0 term
    in
    let rec rounds term =
      if !fuel <= 0 then term
      else (
        let term' =
          fused (ref (build_use_map_exact term)) (ref ExactNameSet.empty) term
        in
        if term' == term then term
        else rounds term')
    in
    rounds term
  in
  let beta_constfold_fixpoint term = beta_constfold_fixpoint_inner 10000 term in

  let rec fixpoint round term =
    if PT.enabled () then PT.note_size ~round "fixpoint-in" (node_count term);
    let term =
      if cont_stats_enabled () then
        (Printf.eprintf "cont-stats uplc-pass o3-fixpoint round=%d nodes=%d\n%!"
           round (node_count term);
         term)
      else term
    in
    let term' =
      term
      |> timed ~round "identity" optimize_identity_applications
      |> timed ~round "forcedelay" (gate "forcedelay" eliminate_force_delay_fixpoint)
      |> timed ~round "deadbind" eliminate_dead_bindings_fixpoint
      |> timed ~round "beta-constfold" beta_constfold_fixpoint
      |> timed ~round "eta" (gate "eta" eta_reduce_fixpoint)
      |> timed ~round "float" (gate "float" float_lets_inward_fixpoint)
      |> timed ~round "deadbind2" eliminate_dead_bindings_fixpoint
    in
    if PT.with_pass ~round "fixpoint-compare" (fun () -> term = term') then term
    else fixpoint (round + 1) term'
  in
  let after_fb =
    term
    |> note_uplc_pass "o3-in"
    |> timed ~round:0 "zshare" (gate "zshare" share_z_combinator) (* Share Z combinator before other passes *)
    |> note_uplc_pass "o3-zshare"
    |> fixpoint 1               (* Run standard passes to fixpoint *)
    |> note_uplc_pass "o3-fixpoint-done"
    (* PV11: single-shot case/dropList shaping after the fixpoint and
       before CSE + share_forced_builtins (builtins still inline).
       choosedata runs first: its R1 results are known-Bool
       chooseData applications that pv11case consumes as ifThenElse
       conditions (single-shot, so running after would miss the
       composition). lazycase runs immediately after pv11case: it
       consumes the force-over-case-with-delays shape verbatim,
       before pv11pair and pv11list convert the pair/list-derived
       sites (whose branches are no longer bare delays). Neither pass
       requires delay branches, so both still fire on the elided
       shapes.
       choosedata must stay before pv11pair/pv11list for the other
       direction too: a 7-argument emission has no static type
       ([static_arity] gives chooseData arity 6), so pv11pair/pv11list
       cannot fire on it — only the choosedata R2 shape (five bare
       constants) is a known pair/list. A reorder cannot make whole
       O3 idempotent for such newly typed consumers: pv11pair/pv11list
       build a beta redex [[(lam p (case p ...)) E]] after the
       fixpoint beta loop already ran, so without more work a second
       O3 run would be needed to inline it (values equal, CPU/memory
       lower). The beta2 round below closes it: one beta_reduce plus
       dead-binding cleanup right after pv11list (see
       DEBT-UPLC-O3-SINGLE-SHOT-NONIDEMPOTENT). *)
    |> (if data_roundtrips then
          timed ~round:0 "data-roundtrip" (gate "data-roundtrip" cancel_data_roundtrips)
        else Fun.id)
    |> timed ~round:0 "choosedata" (gate "choosedata" choosedata_kind_test)
    |> note_uplc_pass "o3-choosedata"
    |> timed ~round:0 "pv11case" (gate "pv11case" ifthenelse_to_case)
    |> note_uplc_pass "o3-pv11case"
    |> timed ~round:0 "lazycase" (gate "lazycase" bool_case_delay_elision)
    |> note_uplc_pass "o3-lazycase"
    |> timed ~round:0 "casefuse" (gate "casefuse" case_scrutinee_fusion)
    |> note_uplc_pass "o3-casefuse"
    |> timed ~round:0 "pv11drop" (gate "pv11drop" taillist_chain_to_droplist)
    |> note_uplc_pass "o3-pv11drop"
    |> timed ~round:0 "pv11pair" (gate "pv11pair" (guarded pair_destructure_to_case))
    |> note_uplc_pass "o3-pv11pair"
    |> timed ~round:0 "pv11list" (gate "pv11list" (guarded nulltest_to_list_case))
    |> note_uplc_pass "o3-pv11list"
    |> timed ~round:0 "beta2" (gate "beta2" (guarded beta2_reduce))
    |> note_uplc_pass "o3-beta2"
    |> timed ~round:0 "curried" (gate "beta2" (guarded inline_curried))
    |> timed ~round:0 "bool-folds" (gate "bool-folds" (guarded
         (Compact.bool_folds ~is_z:is_z_combinator ~uses:count_name_uses
            ~is_bool:(is_known_bool_condition []) ~spine:apply_spine
            ~is_if:is_ifthenelse_head)))
    |> timed ~round:0 "joins" (gate "joins" (guarded
         (Compact.joins ~spine:apply_spine ~is_if:is_ifthenelse_head
            ~is_bool:(is_known_bool_condition [])
            ~free:(fun t -> NameSet.elements (free_name_set t)))))
    (* Projections substitutes aliases exposed by branch reuse. The beta2
       bisection control must preserve the variable-argument redexes. *)
    |> timed ~round:0 "projections"
         (gate "beta2" (gate "projections" (guarded Compact.projections)))
    (* Pair and list lowering can expose a boolean decoder after the
       first pv11case pass. Only revisit delayed calls on case results. *)
    |> timed ~round:0 "decoder-case" (gate "pv11case" (gate "lazycase" (guarded
         (map_with_env [] (fun env node ->
           match node with
           | Force app ->
               (match apply_spine app with
                | head, [c; _; _] when is_ifthenelse_head head &&
                     (match strip_outer_loc c with _, Case _ -> true | _ -> false) ->
                    Option.bind (try_ifthenelse_to_case env node)
                      (try_bool_case_delay_elision env)
                | _ -> None)
           | _ -> None)))))
    |> timed ~round:0 "booleans" (gate "pv11case" (gate "lazycase" (guarded
         (Compact.booleans ~uses:count_name_uses ~spine:apply_spine ~is_if:is_ifthenelse_head
            ~is_bool:(is_known_bool_condition [])))))
    (* Joins/booleans can expose scrutinee redexes and nested cases
       in final shape; fuse them before closed folding and CSE. *)
    |> timed ~round:0 "casefuse2" (gate "casefuse" case_scrutinee_fusion)
    |> note_uplc_pass "o3-casefuse2"
    (* Fold before sharing. Factoring a repeated closed call first can
       leave an adapter inside a loop even after the call disappears. *)
    |> timed ~round:0 "closed" (gate "closed" (guarded Literals.fold))
    |> note_uplc_pass "o3-closed"
    |> timed ~round:0 "cse" (gate "cse" (guarded Cse.apply_cse)) (* CSE on the fully reduced term *)
    |> note_uplc_pass "o3-cse"
    |> timed ~round:0 "deadbind-cse" (guarded eliminate_dead_bindings_fixpoint)  (* Clean up after CSE *)
    |> note_uplc_pass "o3-deadbind-cse"
    |> timed ~round:0 "fbprelude" (gate "fbprelude" (guarded share_forced_builtins)) (* Hoist forced builtins last — must be *)
                                (* outermost to avoid scope issues with CSE *)
    |> note_uplc_pass "o3-fbprelude"
  in
  (if factor then
    after_fb
    |> timed ~round:0 "factor" (gate "factor" (guarded factor_repeated_subtrees)) (* Size-driven code factoring last: *)
    |> note_uplc_pass "o3-factor" (* O0/O1/O2 never reach it *)
    |> timed ~round:0 "postshare" (gate "postshare" (guarded (Share_post_factor.share_post_factor ~is_z:is_z_combinator)))
    |> note_uplc_pass "o3-postshare" (* Post-factor UPLC sharing, lane 43; O0/O1/O2 never reach it *)
  else after_fb)
  |> timed ~round:0 "direct" (gate "direct" (guarded
       (Compact.direct ~is_z:is_z_combinator ~uses:count_name_uses ~subst:uplc_subst_name)))
  |> note_uplc_pass "o3-direct"
  |> timed ~round:0 "tuple" (gate "tuple" (guarded
       (Compact.prelude ~uplcrane_mode ~closed_lambda:(fun t -> NameSet.is_empty (free_name_set t)))))
  |> note_uplc_pass "o3-tuple"

(** Nesting-depth guard (lane 91 r9b, R2-B2): the pinned evaluator
    refuses terms nested past 1024 AST levels. The count covers the
    program wrapper plus every Apply, Case, Delay, Force, Lambda and
    constant node (var/builtin/error leaves are transparent), and
    [TLocated] is transparent (omitted from serialization) — calibrated
    against pluc (1022 nested lambdas around a constant parse, 1023 do
    not; the printer spells a left-nested Apply spine as one bracket
    but the encoder counts every Apply node, lane 94 r31: a 1022-wide
    flat bracket loads, a 1023-wide one fails "Term nesting too deep
    in flat encode").

    Sub-O2 levels run no depth compression (O1 is identity plus dead
    bindings only), so a long goal chain — a deployed CardaLog clause
    spine, the FC05 fold spine — can exceed the limit while its O2/O3
    twin compresses below it. The guard is level-agnostic: a term at or
    under the limit returns physically unchanged (zero byte impact on
    every encodable program in every language); a term over the limit
    climbs a semantics-preserving ladder (beta plus dead bindings, then
    constant folding, then the full O3 UPLC shaping, then a
    depth-guarded O3 rerun from the pre-optimization term that rolls
    back any tail pass re-deepening a fitting term past the limit)
    until it fits.
    Spans ride the rewritten nodes exactly as in the named passes, and
    the backend emits source maps after this step, so maps stay
    consistent. *)
let max_encodable_program_depth = 1024

(* Ruling 1 (lane 91 r10): the pinned evaluator counts type nesting in
   list/pair constants against the same 1024 budget. Calibrated
   2026-11-17 against pluc: `(con (list integer) …)` under 1021 lambdas
   fails "Type nesting too deep" (1020 loads); list-of-pair under 1019
   (1018 loads); pair under 1020 (1021 fails); atoms (unit, integer,
   bytestring, bool, string) and Data add nothing (1022 loads, 1023
   fails on term depth alone). A constant therefore contributes its
   full type-tree count with a list node counting 2 (list-of-int: 3;
   pair: 3; list-of-pair: 5; atoms: 1, the node itself). *)
let rec type_tree_nodes = function
  | TyList element -> 2 + type_tree_nodes element
  | TyPair (left, right) -> 1 + type_tree_nodes left + type_tree_nodes right
  | _ -> 1

let constant_depth = function
  | List (element_type, _) -> type_tree_nodes (TyList element_type)
  | Pair (left_type, right_type, _, _) ->
      type_tree_nodes (TyPair (left_type, right_type))
  | _ -> 1

(* Lane 94 r31: variables, builtins and error count 0, as the lane
   91 r12 calibration found (a leaf under 1023 lambdas loads at depth
   1024; a bound var under 1023 lambdas loads, re-verified 2026-11-26).
   Constants keep their full type-tree count above.
   The r14 spine-collapse assumption is refuted at the encode stage.
   A 1022-wide flat application bracket loads and a 1023-wide one
   fails "Term nesting too deep in flat encode": each application
   argument adds one nesting level, i.e. the encoder counts every
   Apply node with no spine collapsing (the printed one-bracket
   spelling does not survive into the encoded AST). Case counts one
   level over the max of scrutinee and branches (1022 nested cases
   load, 1023 fail). The metric therefore counts every Apply and Case
   node with constants contributing, matching the encoder exactly;
   var/builtin/error leaves are transparent; depth 1024 loads, 1025
   refuses. CIP-85 [Constr] counts one level over the max field,
   calibrated 2026-12-11 against pinned pluc: 1022 nested
   [(constr 0 …)] around an integer constant load, 1023 fail
   "Term nesting too deep" — the same boundary as Lambda/Case. *)
let rec term_nesting_depth = function
  | TLocated (_, t) -> term_nesting_depth t
  | Var _ | Error | Builtin _ -> 0
  | Constant constant -> constant_depth constant
  | Delay t | Force t | Lambda (_, t) -> 1 + term_nesting_depth t
  | Apply (f, x) -> 1 + max (term_nesting_depth f) (term_nesting_depth x)
  | Case (scrutinee, branches) ->
      1
      + List.fold_left
          (fun m b -> max m (term_nesting_depth b))
          (term_nesting_depth scrutinee)
          branches
  | Constr (_, fields) ->
      1
      + List.fold_left
          (fun m f -> max m (term_nesting_depth f))
          0 fields

let program_nesting_depth term = 1 + term_nesting_depth term

let depth_fits term =
  program_nesting_depth term <= max_encodable_program_depth

(* Ruling 1 (lane 91 r10): the rescue ladder may rewrite a term ONLY
   when the unguarded term cannot load in the evaluator (it then is not
   deployable at all); everywhere else the term returns physically
   unchanged. When the ladder ends still over the limit (e.g. CABOL
   CU-229), there is no artifact: [None] tells the backend to refuse
   with a located compile diagnostic instead of returning an unloadable
   term silently. *)
let depth_rescues = ref 0

(** Cut deep subterms of a closed, named program into closed functions.
    A call passes
    only already-bound values, and the body stays under a lambda (or
    a delay when closed), so errors and traces still run exactly at
    the original evaluation site. In particular, never float a strict
    computation out of a delayed branch. No binder is duplicated. *)
let outline_deep_term term =
  if factor_core_has_debruijn term || not (ExactNameSet.is_empty (free_name_set term))
  then None
  else
    let used = factor_all_names term in
    let cut_depth = 640 in
    (* Each enclosing let contributes an application and a lambda.
       Bound both captures and cuts before allocating fresh names.
       Their combined depth is checked on the finished program. *)
    let budget = (max_encodable_program_depth - cut_depth) / 2 in
    let definitions = ref [] in
    let cut body =
      let params = ExactNameSet.elements (free_name_set body) in
      if List.length params > budget || List.length !definitions >= budget then
        raise Exit;
      let fn = factor_fresh_name used "outline" in
      let def, call =
        match params with
        | [] -> Delay body, Force (Var fn)
        | _ ->
            let def = List.fold_left (fun body arg ->
              let p = factor_fresh_name used "capture" in
              Lambda (p, uplc_subst_name arg (Var p) body)) body params in
            let call = List.fold_right (fun arg f -> Apply (f, Var arg)) params (Var fn) in
            def, call
      in
      definitions := (fn, def) :: !definitions;
      call, term_nesting_depth call
    in
    let rec walk t =
      let unary build sub =
        let u, d = walk sub in build u, 1 + d
      in
      let many children =
        let cs = List.map walk children in
        List.map fst cs, List.fold_left (fun d (_, n) -> max d n) 0 cs
      in
      let t, depth = match t with
        | Var _ | Constant _ | Builtin _ | Error -> t, term_nesting_depth t
        | TLocated (loc, u) ->
            let u, d = walk u in TLocated (loc, u), d
        | Lambda (n, u) -> unary (fun u -> Lambda (n, u)) u
        | Delay u -> unary (fun u -> Delay u) u
        | Force u -> unary (fun u -> Force u) u
        | Apply (f, x) ->
            let f, df = walk f in
            let x, dx = walk x in Apply (f, x), 1 + max df dx
        | Case (u, branches) ->
            let u, d = walk u in
            let bs, db = many branches in Case (u, bs), 1 + max d db
        | Constr (tag, fields) ->
            let fs, d = many fields in Constr (tag, fs), 1 + d
      in
      if depth >= cut_depth then cut t else t, depth
    in
    try
      let body, _ = walk term in
      let shaped = List.fold_left (fun acc (fn, def) ->
        Apply (Lambda (fn, acc), def)) body !definitions in
      if depth_fits shaped && ExactNameSet.is_empty (free_name_set shaped)
      then Some shaped else None
    with Exit -> None

let ensure_encodable_depth ?(allow_outline = false) ?pre_opt term =
  if depth_fits term then Some term
  else
    let () = incr depth_rescues in
    (* At more than twice the limit, try cutting before repeating
       whole-program optimization on the same very deep spine. *)
    let early =
      allow_outline && program_nesting_depth term > 2 * max_encodable_program_depth
    in
    let rescue () =
      let rung1 =
        term
        |> beta_reduce
        |> eliminate_dead_bindings_fixpoint
      in
      if depth_fits rung1 then Some rung1
      else
        let rung2 =
          rung1
          |> constant_fold
          |> eliminate_dead_bindings_fixpoint
        in
        if depth_fits rung2 then Some rung2
        else
          let rung3 =
            optimize_o3_term ~factor:true rung2
          in
          if depth_fits rung3 then Some rung3
          else (
            (* Depth-guarded O3 rung: rerun the O3 shaping from the
               pre-optimization term, rolling back any tail pass that
               would push a fitting term back over the limit (see
               [guarded] in [optimize_o3_term]). This rescues terms the
               plain O3 tail re-deepens past the limit after the early
               passes compressed them under it (CU-176) without touching
               any term the earlier rungs already rescue. *)
            match pre_opt with
            | None -> None
            | Some pre_opt -> (
                let guarded =
                  optimize_o3_term ~factor:true ~depth_guard:depth_fits pre_opt
                in
                if depth_fits guarded then Some guarded
                else if allow_outline && not early then outline_deep_term term
                else None))
    in
    if early then
      match outline_deep_term term with
      | Some _ as result -> result
      | None -> rescue ()
    else rescue ()

(* Leave the rescue pass its original repeated subtrees. Sharing constants
   first can hide repetitions from the outliner on large scripts. Check
   each new binding against the final evaluator nesting limit. *)
let finish_o3 term =
  let step name pass t =
    let run t =
      let candidate = Cabol_common.Phase_timings.with_pass ~round:0 name (fun () -> pass t) in
      if candidate == t || depth_fits candidate then candidate else t
    in
    gate name run t |> note_uplc_pass ("o3-" ^ name)
  in
  term
  |> step "sections" Compact.sections
  |> step "constants" Literals.share
  |> step "pack" (Pack.run ~fits:depth_fits)

(** O3 with the factoring pass disabled (paired factoring control). *)
let optimize_o3_without_factor ?(uplcrane_mode = false) term =
  optimize_o3_term ~factor:false ~uplcrane_mode term |> finish_o3

(** Apply optimizations based on level *)
let optimize_at_level ?(data_roundtrips = false) ?(uplcrane_mode = false)
    ?size_rescue_threshold level term =
  match level with
  | Cabol_common.Optimization_level.O0 ->
      term  (* No optimizations *)
  | Cabol_common.Optimization_level.O1 ->
      (* Basic: identity elimination + dead binding elimination *)
      term
      |> note_uplc_pass "o1-in"
      |> optimize_identity_applications
      |> note_uplc_pass "o1-identity"
      |> eliminate_dead_bindings_fixpoint
      |> note_uplc_pass "o1-deadbind"
  | Cabol_common.Optimization_level.O2 ->
      (* Aggressive: all passes with dead binding elimination *)
      term
      |> note_uplc_pass "o2-in"
      |> optimize_identity_applications
      |> note_uplc_pass "o2-identity"
      |> eliminate_dead_bindings_fixpoint
      |> note_uplc_pass "o2-deadbind"
      |> beta_reduce
      |> note_uplc_pass "o2-beta"
      |> constant_fold
      |> note_uplc_pass "o2-constfold"
      |> eliminate_dead_bindings_fixpoint
      |> note_uplc_pass "o2-deadbind2"
  | Cabol_common.Optimization_level.O3 ->
      optimize_o3_term ~data_roundtrips ~uplcrane_mode ~factor:true term
      |> gate "size-rescue" (fun t ->
          Cabol_common.Phase_timings.with_pass ~round:0 "size-rescue"
            (fun () -> Size_rescue.shrink ~fits:depth_fits ?threshold:size_rescue_threshold t))
      |> finish_o3

(** Semantics-preserving UPLC optimization passes. *)

val optimize_identity_applications : Uplc_ast.term -> Uplc_ast.term
val is_name_used : Uplc_ast.name -> Uplc_ast.term -> bool
val uplc_subst : string -> Uplc_ast.term -> Uplc_ast.term -> Uplc_ast.term
val uplc_subst_name :
  Uplc_ast.name -> Uplc_ast.term -> Uplc_ast.term -> Uplc_ast.term
val count_name_uses : Uplc_ast.name -> Uplc_ast.term -> int

module SSet : Set.S with type elt = String.t
module ExactNameSet : Set.S with type elt = Uplc_ast.name

val free_name_set : Uplc_ast.term -> ExactNameSet.t
val free_var_names : Uplc_ast.term -> SSet.t
val uplc_would_capture : string -> Uplc_ast.term -> Uplc_ast.term -> bool
val subst_is_safe : string -> Uplc_ast.term -> Uplc_ast.term -> bool
val uplc_would_capture_name :
  Uplc_ast.name -> Uplc_ast.term -> Uplc_ast.term -> bool
val subst_name_is_safe :
  Uplc_ast.name -> Uplc_ast.term -> Uplc_ast.term -> bool
val builtin_may_fail : Uplc_ast.default_fun -> bool
val is_total : Uplc_ast.term -> bool
val occurs_strict : string -> Uplc_ast.term -> bool
val occurs_strict_name : Uplc_ast.name -> Uplc_ast.term -> bool
val term_weight : Uplc_ast.term -> int
val is_inline_profitable : weight:int -> uses:int -> bool
val beta_reduce : Uplc_ast.term -> Uplc_ast.term
(* O3-only post-single-shot round ([CABOL_DEBUG_UPLC_DISABLE] name
   ["beta2"]): one [beta_reduce] round plus
   [eliminate_dead_bindings_fixpoint], run after [pv11list] and before
   CSE. Inherits every [beta_reduce] soundness gate (strictness,
   capture, the Blaster rule against duplicating non-total multi-use
   decoders). *)
val beta2_reduce : Uplc_ast.term -> Uplc_ast.term
(* Beta2 span keeper (round 2, O3-only): install the explicit
   source-declaration keys of the backend's O3 name->loc table (base
   binder names; derived optimized-CPS bindings are excluded). Empty by
   default: the keeper pre-pass is then inert and [beta2_reduce] is
   bit-identical to the keeper-less run. *)
val set_span_keeper_decls : string list -> unit
val clear_span_keeper_decls : unit -> unit
val contains_error : Uplc_ast.term -> bool
val eliminate_dead_bindings : Uplc_ast.term -> Uplc_ast.term
val eliminate_dead_bindings_fixpoint : Uplc_ast.term -> Uplc_ast.term
val eliminate_force_delay : Uplc_ast.term -> Uplc_ast.term
val eliminate_force_delay_fixpoint : Uplc_ast.term -> Uplc_ast.term
val constant_fold : Uplc_ast.term -> Uplc_ast.term

module NameSet : Set.S with type elt = Uplc_ast.name

val free_vars_set : Uplc_ast.term -> NameSet.t
val is_value : Uplc_ast.term -> bool
val eta_reduce : Uplc_ast.term -> Uplc_ast.term
val eta_reduce_fixpoint : Uplc_ast.term -> Uplc_ast.term
val is_z_combinator : Uplc_ast.term -> bool
val count_z_combinators : Uplc_ast.term -> int

val replace_z_combinator :
  Uplc_ast.name -> Uplc_ast.term -> Uplc_ast.term

val share_z_combinator : Uplc_ast.term -> Uplc_ast.term
val float_lets_inward : Uplc_ast.term -> Uplc_ast.term
val float_lets_inward_fixpoint : Uplc_ast.term -> Uplc_ast.term

module BuiltinMap : Map.S with type key = Uplc_ast.term

val collect_forced_builtins : Uplc_ast.term -> int BuiltinMap.t

val replace_forced_builtins :
  Uplc_ast.name BuiltinMap.t -> Uplc_ast.term -> Uplc_ast.term

val share_forced_builtins : Uplc_ast.term -> Uplc_ast.term

val ifthenelse_to_case : Uplc_ast.term -> Uplc_ast.term
(** PV11 O3-only: [(force (builtin ifThenElse)) c t e] (possibly under
    an outer force) becomes [(case c e t)] when the branches are values
    whose evaluation cannot fail or diverge and [c] is known to
    evaluate to a Bool — a bool constant, a saturated Bool-returning
    builtin application, or (PV11b) a variable bound through beta
    redexes to such an expression. *)

val bool_case_delay_elision : Uplc_ast.term -> Uplc_ast.term
(** O3-only Bool-case delay elision (lazycase, CABOL_DEBUG_UPLC_DISABLE
    name ["lazycase"]): [(force (case C (delay A) (delay B)))] becomes
    [(case C A B)] (and the one-branch form [(force (case C (delay
    A)))] becomes [(case C A)]) exactly when [C] is statically known
    to evaluate to a Bool ([typeof_env], the PV11b static types) and
    every branch is a [Delay]. Sound because a Bool [case] passes no
    arguments to the selected branch and evaluates only that branch;
    refused for every other scrutinee shape (pair, list cons,
    Constr/SOP, Data, unknown types), any non-[Delay] branch, any
    other branch count, and any [Force] not directly over the [Case].
    Source locations move with the case and the unwrapped branches. *)

val case_scrutinee_fusion : Uplc_ast.term -> Uplc_ast.term
(** O3 case fusion (CABOL_DEBUG_UPLC_DISABLE name ["casefuse"]), three
    flat-size-guarded rules (fire only on a strict
    [factor_flat_bits] decrease): scrutinee beta [(lam x (case x bs))] A ->
    [(case A bs)] for single-use [x]; case-case fusion
    [(case (case s bs) ts)] -> [(case s bs')] with constant inner
    branches selecting their outer branch by tag and other branches
    becoming [(case bi ts)]; and single-use constr-field inlining
    [(lam x (constr k [..; x; ..]))] A when every preceding field is
    total. Each rule preserves strict evaluation order at its site.
    Source locations: the rewritten node keeps the outer location. *)

val choosedata_kind_test : Uplc_ast.term -> Uplc_ast.term
(** O3-only chooseData kind-test rewrite (choosedata,
    [CABOL_DEBUG_UPLC_DISABLE] name ["choosedata"]): an
    [equalsInteger] comparison of the in-tree 7-argument chooseData
    emission (six lambdas over integer constants, every ci i=0..5)
    against an integer constant folds to the real 6-argument
    chooseData over five Bool constants (R1, either argument
    order); any other 7-argument site whose six branches are
    lambdas over constants drops the lambdas (R2). Sound because
    the real builtin selects by Data kind and the selected lambda
    ignores its argument; the pass never changes [is_total] of a
    rewritten term. Refused shapes (a branch that is not a lambda
    over a constant — including a non-integer sixth body for R1 —,
    other argument counts, an unforced head, a non-constant [k])
    are left physically unchanged (a 7-argument site in head
    position of a further application — an over-applied spine — is
    likewise refused). Top-down (R1 before R2 at each node), one
    application idempotent. *)

val taillist_chain_to_droplist : Uplc_ast.term -> Uplc_ast.term
(** PV11 O3-only: k >= 3 directly nested tailList applications become
    one dropList plus the failure-preserving final tailList. *)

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
(** PV11b conservative scoped static types: [SList None] is a list of
    unknown element type. *)

val typeof_env : (Uplc_ast.name * static_ty) list -> Uplc_ast.term -> static_ty option
(** PV11b scoped static type judgement: [None] is unknown and never
    rewritten. The environment maps complete variable names (text and
    unique) to types and comes only from single-argument beta redexes
    with arguments of known type: same-text variables with different
    uniques stay distinct. *)

val pair_destructure_to_case : Uplc_ast.term -> Uplc_ast.term
(** PV11b round 2, O3-only: a beta redex [[(lam p B) E]] with [E] of
    known [Pair] type becomes [[(lam p (case p (lam a (lam b B')))) E]]
    with every [fstPair]/[sndPair] projection of the same unshadowed
    [p] replaced by [a]/[b], when [B] projects [p] at least twice in
    total with at least one projection at a position that runs
    unconditionally whenever [B] runs (not inside a case branch, a
    delay, or a lambda body). Case branches binding both components
    of a known pair are traversed with the components bound, so later
    passes still see through an introduced case. *)

val nulltest_to_list_case : Uplc_ast.term -> Uplc_ast.term
(** PV11b O3-only: a Bool case on [(force (builtin nullList)) xs] with
    [xs] a variable of known [List] type becomes a list case on [xs];
    the nonempty branch binds head and tail with [headList]/[tailList]
    reads on [xs] replaced. *)

val factor_flat_bits : Uplc_ast.term -> int
(** Estimated flat width in bits of a term. Bound variables use their
    de Bruijn depth; an estimator for profitability ranking inside the
    O3 factoring pass, not the encoder. (Lane 42 R7 used it plus a
    gate margin for the artifact gate; R8 decides on exact encoded
    bytes instead, so the margin and pick are gone.) *)

val factor_repeated_subtrees : Uplc_ast.term -> Uplc_ast.term
(** O3-only size-driven code factoring (last in the O3 pipeline, after
    CSE and [share_forced_builtins]): repeated alpha-equivalent
    subtrees (bound variables up to renaming, free variables up to
    consistent renaming, [TLocated] transparent) become one shared
    definition bound just inside the forced-builtin prelude, applied
    at each occurrence site with the occurrence's own variables.
    [CABOL_DEBUG_UPLC_DISABLE=factorfree] falls back to exact
    free-name identity grouping. O0/O1/O2 output is unchanged. *)

type factor_binder_facts = {
  lam_count : int;
  let_values : Uplc_ast.term list;
  heads : int;
  others : int;
  self_app : bool;
  escapes : bool;
  escape_callee : Uplc_ast.name option;
  escape_arg : int option;
}
(** Structural facts per bound name, read by the factoring
    multiplicity analysis (and by external analysis probes). *)

val factor_entry_mults :
  (Uplc_ast.name * factor_binder_facts) list ->
  ExactNameSet.t ->
  Uplc_ast.term ->
  (Uplc_ast.name -> Uplc_ast.term -> int option) ->
  (Uplc_ast.name * int option) list
(** Dynamic entry multiplicities per binder ([None] poisons: refuse).
    The bound function gives the policy iteration count per recursive
    binder and body. Kept exposed for the analysis probes;
    [best_factor_candidate] uses the full multiplicity record. *)

val factor_observe_candidates :
  ExactNameSet.t -> Uplc_ast.term -> (Uplc_ast.term * int * int option) list
(** Every repeated candidate (first occurrence, syntactic count,
    dynamic execution total; [None] refuses), largest first, for
    analysis diagnostics. *)

val factor_typical_loop_iterations : int
(** Typical-transaction policy bound (user decision 2026-10-24): factor
    inside re-entered code when the bytes saved cover the added steps
    for up to N = 32 iterations per loop level. *)

val factor_loop_contacts : int
(** Round-7 correction (R4-F4, controller ruling 2026-10-24): a loop
    level's step body is charged 33 contacts per evaluation of its
    site (32 iterations plus the terminal contact); nested levels
    multiply (33 x 33). *)

val factor_steps_per_call : int -> int
(** Measured added CEK steps per call of a [k]-parameter shared
    definition: 3k (fixed pluc, k = 1..8). *)

val factor_defn_binding_steps : int -> int
(** Measured added CEK steps for the shared definition's own binding:
    3, charged once in every profitability branch. *)

val factor_lovelace_per_cek_step : float
(** Pinned CEK-step price (6.9236 lovelace per step). *)

val factor_lovelace_per_byte : float
(** Pinned script-byte price (44 lovelace per byte). *)

val optimize_at_level :
  ?data_roundtrips:bool ->
  ?uplcrane_mode:bool ->
  ?size_rescue_threshold:int ->
  Cabol_common.Optimization_level.t ->
  Uplc_ast.term ->
  Uplc_ast.term
(** [~uplcrane_mode] (default [false], so Cardano V3 call sites are
    unchanged) threads to [Compact.prelude]: Z/self-pass loop
    bindings are not packed, preserving the loop shape the uplcrane
    JIT classifies as [FuncKind::Loop]. *)

val optimize_o3_without_factor :
  ?uplcrane_mode:bool -> Uplc_ast.term -> Uplc_ast.term
(** O3 with the factoring pass disabled (paired factoring control for
    the factoring regressions: every other O3 pass still runs). *)

val max_encodable_program_depth : int
(** AST nesting limit of the pinned evaluator (program wrapper plus
    every term node including leaves): deeper terms do not load.
    Calibrated against pluc (1022 nested lambdas parse, 1023 do not;
    every [Apply] node counts 1 with no spine collapsing, so a flat
    [...] application bracket of width n contributes n levels (lane 91
    r31 per-Apply ruling: the r14 spine-collapse assumption is refuted
    — a 1022-wide bracket loads and a 1023-wide one fails). *)

val term_nesting_depth : Uplc_ast.term -> int
(** Nesting depth of a term: [TLocated] is transparent (omitted from
    serialization), every other node adds 1 — except a variable,
    builtin or error, which count 0, a constant, which contributes
    its type-tree node count (atoms: 1, the node itself; list/pair
    constants count type nesting as the pinned evaluator does, lane 91
    r10 ruling 1; lane 91 r12 N2 made the var/builtin/error leaves
    exact), and every [Apply] node, which counts 1 with no spine
    collapsing (lane 91 r31 per-Apply ruling: the r14 spine-collapse
    assumption is refuted at the encode stage — a 1022-wide flat
    application bracket loads and a 1023-wide one fails, i.e. each
    application argument adds one nesting level; the printer's
    one-bracket spelling does not survive into the encoded AST). *)

val program_nesting_depth : Uplc_ast.term -> int
(** Nesting depth of a program with the given body: 1 (the program
    wrapper) plus [term_nesting_depth]. Encodable iff at most
    [max_encodable_program_depth]. *)

val depth_rescues : int ref
(** Instrumentation: how many times [ensure_encodable_depth] had to climb
    the rescue ladder (a term over [max_encodable_program_depth]) in this
    process. A real [-O1] lowering must leave it unchanged. *)

(** If the ordinary depth passes are exhausted, closed named programs
    may be split into closed functions at the original evaluation sites.
    The same evaluator depth limit applies to the complete result. *)
val ensure_encodable_depth :
  ?allow_outline:bool -> ?pre_opt:Uplc_ast.term -> Uplc_ast.term -> Uplc_ast.term option
(** Depth guard (lane 91 r9b, R2-B2; ruling 1, lane 91 r10): a term at
    or under [max_encodable_program_depth] returns physically unchanged
    ([Some] the identical value); a deeper term climbs a
    semantics-preserving ladder (beta plus dead bindings, then constant
    folding, then the full O3 UPLC shaping) until it fits. When
    [~pre_opt] (the term before [optimize_at_level]) is supplied and
    the plain ladder still ends over the limit, a further rung reruns
    the O3 shaping from [pre_opt] with the tail passes depth-guarded:
    any tail pass that would push a fitting term back over the limit
    is rolled back. With [allow_outline] the Cardano IR backend also
    tries splitting a closed named term into functions at depth cuts.
    Above twice the limit, it tries the cuts before repeating O3.
    The default is false to retain existing legacy refusal semantics.
    When the ladder ends still over the limit, the
    result is [None]: the backend refuses with a located compile
    diagnostic instead of emitting an artifact the evaluator cannot
    load. *)

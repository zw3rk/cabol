(** SPADA pure-OCaml verification-condition generator and prover
    (Waves S3): exact interval arithmetic over [Z.t], budgeted
    real-shadow Fourier-Motzkin LIA with GCD tightening,
    division-by-constant axioms, McCormick bilinear envelopes,
    alpha-equivalent term congruence, and Zarith-verified witness
    classification ([Proved]/[Unproved]/[Refuted]).

    The library is 100% pure OCaml over [zarith] (no [unix], no
    [yojson], no native Z3) so browser WASM stays clean. *)

open Spada_ast

type klass =
  | Range
  | Div0
  | Pow
  | Discriminant
  | Static_Pred
  | Dynamic_Pred
  | Type_Invariant
  | Pre
  | Post
  | CC_Disjoint
  | CC_Complete
  | Loop_Inv
  | Ingress

val string_of_klass : klass -> string

type status = Proved | Unproved | Refuted

val string_of_status : status -> string

type vc = {
  vc_id : int;
  vc_klass : klass;
  vc_sub : string;
  vc_span : span;
  vc_key : string;
  vc_status : status;
  vc_unreachable : bool;
  vc_mentions_ghost : bool;
  vc_budget_exceeded : bool;
  vc_counterexample : (string * Z.t) list option;
  vc_goal : string;
  vc_dedup_key : string;
}

type mode = Erase_proven | Audit | Strict

val mode_of_string : string -> (mode, string) result
val string_of_mode : mode -> string

(** Outcome of [generate_and_prove]: the classified VCs. Mode-dependent
    diagnostics (strict-mode errors) are produced by [mode_diags];
    [SPADA-E-GHOST-UNPROVED] and [SPADA-E-VC-REFUTED] errors and
    [SPADA-W-UNREACHABLE] warnings are already in [diags]. *)
type report = { vcs : vc list; diags : Cabol_backend.Diagnostic.t list }

val generate_and_prove : Spada_check.t -> report

(** Diagnostics that depend on the proof mode: under [Strict] every
    [Unproved] VC is an error; [Audit]/[Erase_proven] add none. *)
val mode_diags : mode -> report -> Cabol_backend.Diagnostic.t list

(** Effective mode: [--checked=all] implies [Audit]. *)
val effective_mode : checked_all:bool -> mode -> mode

(** Look up a VC by its stable key (see the key scheme in the .ml);
    [None] when no VC was generated for that site. *)
val find_vc : report -> string -> vc option

(** Status used for erasure decisions: [Proved] only when a VC exists
    and is [Proved]; [Unproved] otherwise (fail closed). *)
val status_of_key : report -> string -> status

(** The erasure predicate shared with the lowering: emit a runtime
    check iff [Audit], or the VC at [key] is [Unproved]. *)
val emit_check : mode -> report -> string -> bool

(** Canonical (alpha-equivalent) serialisation of an expression, used
    for congruence atoms and VC keys. Unknown/bound names are folded
    to lower case; quantified bound variables are alpha-renamed. *)
val key_of_expr : expr -> string

(** VC keys, shared verbatim with [Spada_lower]. *)
val range_key : string -> expr -> string
(** [range_key target_type_lower value_expr] *)

val div0_key : span -> expr -> string
(** [div0_key binary_expr_span divisor_expr] *)

val pow_key : span -> expr -> string
(** [pow_key binary_expr_span exponent_expr] *)

val discrim_key : expr -> string * string -> string
(** [discrim_key record_expr (field_lower, arm_lower)] *)

val pred_key : klass -> string -> expr -> string
(** [pred_key Static_Pred type_lower value_expr] etc. *)

val ingress_key : string -> string -> string
(** [ingress_key param_lower field_path] *)

val pre_key : string -> string -> string
(** [pre_key sub_lower caller_sub_lower] *)

val post_key : string -> span -> string
(** [post_key sub_lower return_span] *)

val cc_key : string -> string -> string
(** [cc_key sub_lower "disjoint"|"complete"] *)

val loop_inv_key : span -> string

val mentions_ghost : Spada_check.t -> expr -> bool

(** Interval bounds: [(lo, hi)] with [None] = unbounded. *)
type interval = Z.t option * Z.t option

(** Ada integer division semantics matching UPLC exactly:
    [/] truncates toward zero (QuotientInteger), [rem] takes the
    dividend's sign (RemainderInteger), [mod] takes the divisor's
    sign (ModInteger). [None] on a zero divisor. *)
val ada_quot : Z.t -> Z.t -> Z.t option
val ada_rem : Z.t -> Z.t -> Z.t option
val ada_mod_ : Z.t -> Z.t -> Z.t option

(** Exact interval evaluation of an integer expression. [intervals]
    maps lower-cased variable names to their known bounds. Non-integer
    or unprovable subterms widen to the full line. *)
val interval_of :
  ?ck:Spada_check.t ->
  intervals:(string * interval) list ->
  expr ->
  interval

(** Direct Zarith evaluation (the [REFUTED]/witness verifier).
    [env] maps lower-cased names and congruence atom keys to values.
    [None] when evaluation faults (e.g. division by zero) or the
    expression is not decidable from the environment. *)
val eval_int_Z : (string * Z.t) list -> expr -> Z.t option
val eval_bool_Z : (string * Z.t) list -> expr -> bool option

(** Prove [goal] from [hyps] (a conjunction). Returns
    [(status, unreachable, counterexample_hint, budget_exceeded)].
    [Proved] is checked first (dead branches are [Proved] with
    [unreachable=true], never [Refuted]); [Refuted] requires a
    Zarith-verified concrete witness. *)
val prove_formula :
  ?ck:Spada_check.t ->
  ?subst:(string * expr) list ->
  intervals:(string * interval) list ->
  hyps:expr list ->
  goal:expr ->
  status * bool * (string * Z.t) list option * bool

(** Human-readable proof report (text or JSON by flag). *)
val report_text : report -> string
val report_json : report -> string

(** Syntactic substitution / contract transforms shared with lowering. *)
val subst_expr : (string * expr) list -> expr -> expr
val replace_old : expr -> expr
val replace_result : string -> expr -> expr -> expr
val split_cc_entry : expr -> expr * expr
val validator_params : Spada_check.sub_info -> string option * string option

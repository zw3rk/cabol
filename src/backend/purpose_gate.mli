(** S-02: the ScriptInfo purpose gate, shared by every residual builder.

    A validator compiled for one script purpose must not be satisfiable by a
    ScriptContext carrying another. This module owns that check so it exists
    once rather than per builder: an independent review on 2026-08-17 found
    only 16 of 44 shipped family sources gated, precisely because the check
    lived inside one builder while the others assembled CPS by hand.

    The gate is a prefix that {e dominates} the body: it extracts ScriptContext
    field 2, requires the constructor tag and field count of the declared
    purpose, and only then reaches the original body, which is spliced beneath
    as an untouched subtree. No business logic runs before the purpose is
    proven. *)

(** Typed gate-construction failure ([spent_ref] misuse, binder-pool
    exhaustion). Replaces the raw [invalid_arg] raises so callers can
    map it to a coded internal-compiler-error [Diagnostic.t] instead
    of leaking [Invalid_argument(...)] to users (Wave P0). *)
exception Purpose_gate_error of string

(** All six V3 script purposes.

    Only Spending and Minting existed here at first, because they were the
    only ones a residual builder could reach. That left four of the six
    unstateable, and four frontends each grew their own located refusal for
    them — the same refusal, written four times, for a limitation that lives
    here. The gate checks a constructor tag and a field count, and every
    purpose has both, so there was never a reason for the type to be
    narrower than the ledger's. *)
type purpose =
  | Spending  (** [Constr 1 [TxOutRef; Maybe Datum]] *)
  | Minting  (** [Constr 0 [CurrencySymbol]] *)
  | Rewarding  (** [Constr 2 [Credential]] *)
  | Certifying  (** [Constr 3 [Integer; TxCert]] *)
  | Voting  (** [Constr 4 [Voter]] *)
  | Proposing  (** [Constr 5 [Integer; ProposalProcedure]] *)

val of_kernel_purpose :
  Cabol_kernel.Script_context.purpose -> purpose
(** Total conversion from the kernel purpose every frontend declares in
    [Backend_input.purpose]. Use it so the gate checks exactly the purpose
    the frontend declared — one translation, no drift. *)

(** Ledger-context opt-out for the purpose gate (lane 96 r4, ruling 18).
    [All] is the established gate: the context envelope, the TxInfo
    envelope, the purpose tag and arity, and (with [payload]) the
    per-purpose payload. [Purpose_tag_only] proves only the ScriptInfo
    purpose tag. *)
type ledger_checks =
  [ `All
  | `Purpose_tag_only
  ]

val gate_term :
  sp:Cps_builder.span ->
  context_var:string ->
  reject:string ->
  purpose:purpose ->
  body:Cabol_cps.Cps_ast.term ->
  Cabol_cps.Cps_ast.term
(** Wrap [body] in the purpose gate. Wrapper names are chosen against a census
    of [body], so they cannot collide with anything already bound there.
    Lane 48r3 N1: the context and the ScriptInfo head are null-proven and
    kind-tested before their unwraps, so a non-constructor there ends in
    the error term instead of faulting a builtin. *)

val gate_term_tag_only :
  sp:Cps_builder.span ->
  context_var:string ->
  reject:string ->
  reject_tag:string ->
  purpose:purpose ->
  body:Cabol_cps.Cps_ast.term ->
  Cabol_cps.Cps_ast.term
(** The purpose-tag-only gate: the context is unwrapped raw,
    ScriptContext field 2 is projected raw, the ScriptInfo is unwrapped
    raw, and its tag must equal the purpose tag — every other envelope,
    arity, payload and spent-reference check is dropped, so a malformed
    envelope faults a builtin or runs the body instead of ending in an
    error term, exactly like the general route's unchecked projection.
    The tag mismatch itself still ends in [reject_tag], at every level. *)

val gate_term_core :
  sp:Cps_builder.span ->
  context_var:string ->
  reject:string ->
  reject_tag:string ->
  purpose:purpose ->
  payload:bool ->
  spent_ref:(Cps_builder.span * string) option ->
  ?reject_term_opt:Cabol_cps.Cps_ast.term ->
  body:Cabol_cps.Cps_ast.term ->
  Cabol_cps.Cps_ast.term
(** Lane 63: [gate_term] with an explicit payload switch. [payload] is
    required (not optional) so no unerasable optional stands before the
    labeled body; [gate_term] fixes it to [false], and the term
    finalizer's [~payload:true] selects the fused payload walk. Lane
    63r2: [reject] is the payload-leg error text (the lane-61 pre-walk's
    set: context tag/arity, TxInfo envelope, payload fields);
    [reject_tag] is the tag-leg error text (the old outer tag gate's
    set: context kind/walk, ScriptInfo kind/tag/arity). Pass the same
    text twice for a single-message gate. Lane 96 r4 item 2b: [spent_ref]
    ([None] is the established gate; [Some (sp, message)] fuses the
    spent-output-reference check into the plain walk: after the ScriptInfo
    arity is proven, the head of the ScriptInfo fields (the spent TxOutRef)
    is proven well-formed with the [PP.Txoutref] check set, failing in
    [message] at [sp], instead of a separate fragment re-decoding
    ScriptContext/ScriptInfo around the gate. Spending only, and never with
    [payload]: anything else is [Purpose_gate_error]). Lane 88 (B1):
    [?reject_term_opt], when [Some t], runs [t] on every guard failure
    instead (leg-false routing for connectives); [None] keeps the error
    terms. *)

val gate_program :
  reject:string ->
  purpose:purpose ->
  Cabol_cps.Cps_ast.program ->
  Cabol_cps.Cps_ast.program
(** Gate a whole program on its first parameter, the ScriptContext. A program
    with no parameters is returned unchanged: it binds no context, so there is
    nothing to gate. *)

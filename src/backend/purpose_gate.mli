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

val gate_term_core :
  sp:Cps_builder.span ->
  context_var:string ->
  reject:string ->
  purpose:purpose ->
  payload:bool ->
  body:Cabol_cps.Cps_ast.term ->
  Cabol_cps.Cps_ast.term
(** Lane 63: [gate_term] with an explicit payload switch. [payload] is
    required (not optional) so no unerasable optional stands before the
    labeled body; [gate_term] fixes it to [false], [gate_payload_term]
    to [true]. *)

val gate_program :
  reject:string ->
  purpose:purpose ->
  Cabol_cps.Cps_ast.program ->
  Cabol_cps.Cps_ast.program
(** Gate a whole program on its first parameter, the ScriptContext. A program
    with no parameters is returned unchanged: it binds no context, so there is
    nothing to gate. *)

val gate_payload_term :
  sp:Cps_builder.span ->
  context_var:string ->
  reject:string ->
  purpose:purpose ->
  body:Cabol_cps.Cps_ast.term ->
  Cabol_cps.Cps_ast.term

(** The binder pool [gate_payload_term] uses for [body]: the same names a
    source map must attribute to the payload wrapper. *)
val payload_binder_names : body:Cabol_cps.Cps_ast.term -> string list
(** Lane 48r2 S3: wrap [body] in the payload gate. On top of [gate_term]'s
    tag and arity, every payload field is checked against the shared
    purpose-payload table (first-level Data kinds, TxOutRef/Credential/
    Maybe shapes, TxCert/Voter/GovernanceAction tag bounds, full
    ProposalProcedure); every failure is the error term. The wrapper is
    unconditional — its only caller refuses [--unchecked] outright, so it
    runs under default checks alone. Wrapper names are chosen against a
    census of [body], so they cannot collide with anything already bound
    there (including a [gate_term] wrapper). *)

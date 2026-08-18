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

type purpose =
  | Spending  (** ScriptInfo is [Constr 1 [TxOutRef; Maybe Datum]]. *)
  | Minting  (** ScriptInfo is [Constr 0 [CurrencySymbol]]. *)

val gate_term :
  sp:Cps_builder.span ->
  context_var:string ->
  reject:string ->
  purpose:purpose ->
  body:Cabol_cps.Cps_ast.term ->
  Cabol_cps.Cps_ast.term
(** Wrap [body] in the purpose gate. Wrapper names are chosen against a census
    of [body], so they cannot collide with anything already bound there. *)

val gate_program :
  reject:string ->
  purpose:purpose ->
  Cabol_cps.Cps_ast.program ->
  Cabol_cps.Cps_ast.program
(** Gate a whole program on its first parameter, the ScriptContext. A program
    with no parameters is returned unchanged: it binds no context, so there is
    nothing to gate. *)

(** Lane 48 (G1/G2): policy-aware purpose gate for CardaLog
    purpose-gated always-accept programs.

    See the [.ml] for the checked law. *)

module K = Cabol_kernel.Script_context

val binder_names : Cabol_cps.Cps_ast.term -> string list
(** All gate binders in a gate term, for source-map evidence. *)

val gate_term :
  ?skip_txinfo_envelope:bool ->
  policy:Cabol_common.Check_policy.t ->
  purpose:K.purpose ->
  context_var:string ->
  reject:string ->
  body:Cabol_cps.Cps_ast.term ->
  sp:Cabol_backend.Cps_builder.span ->
  unit ->
  Cabol_cps.Cps_ast.term
(** [gate_term ~policy ~purpose ~context_var ~reject ~body ~sp ()]
    validates the ScriptInfo at field 2 of [context_var] and runs
    [body]. Every failure is [reject] (the script error term) when
    [policy] keeps the checks; with [ledger-context] off only the
    purpose tag is checked. With [~skip_txinfo_envelope:true] the
    TxInfo envelope is not proven (for routes that never decode the
    transaction); the ScriptContext triple and the payload still are. *)

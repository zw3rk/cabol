(** Structural CONTEXT validator lowering for FC05/FC06-style ports.

    Recognises the checked [With_as] / [Match_as] nest — not contract names —
    and composes [Cabol_backend.Residual_sc_fragment] legs bound to datum and
    redeemer fields.

    Residual-closure 2026-10-05 stage R4 wave 1 lane A (ABA-35, citing
    SUB-PARAM-1): a validator's declared PARAMETER section rides
    [?script_params] — the bound [Backend_config.script_param]s from the
    deployment sidecar. The declared names become the CPS program's LEADING
    entry binders (declaration order, `ctx` last); all-valued declarations
    compile to the APPLIED instance (hash-after-apply), unvalued ones keep
    the curried audit form with the backend's BE-PARAM-AUDIT warning. An
    omitted list compiles byte-identically to the pre-lane route. *)

type error = Syntax.error

val error_to_string : error -> string

(** The lowering refusal code (shared with the check post-pass so check
    refuses exactly what compile refuses). *)
val malformed_core : string

(** The non-SPENDING purpose-gate message (shared with the check
    post-pass for the same reason). *)
val purpose_gate_message : string

(** The admitted nest shape (opaque here; the check post-pass only needs
    the admission verdict, never the nest itself). *)
type nest

(** R4-P1 lane A (ABA-35): one decode step per declared script parameter.
    Lane 99 r31 C2 shares this plan with the factory (no-CONTEXT)
    parameterised routes: the program's leading binder holds the raw
    Plutus Data constant (the originals' applyCode encoding); the legs
    consume the decoded value. *)
type parameter_decode = {
  param_binding : Basic_core.binding;
  param_binder : string;
  param_decoded : string;
  param_cont : string;
  param_op : Cabol_cps.Cps_ast.primop;
  param_span : Syntax.span;
}

val parameter_decode_plan :
  Basic_core.validator -> (parameter_decode list, error) result

(** The route's own nest admission: [Ok nest] when a route owns the
    body, [Error error] with the exact triple compile gives otherwise.
    Shared with the check post-pass ([Basic_purpose_read]) for the
    LD-A2 check==compile rows. *)
val parse_nest :
  allow_direct_datum:bool ->
  Basic_core.contract ->
  Basic_core.statement list ->
  (nest, error) result

(** Flat paid legs (all top-level REQUIREs are VALUE_PAID_TO_AT_LEAST,
    then ACCEPT): the shapes the flat path decides. Shared with the
    check post-pass for the same reason. *)
val flat_legs_body :
  Basic_core.statement list ->
  (Basic_core.statement list * Syntax.span) option

(** Lane 99 r2 item 3 (q2 d1): the nest paid-leg admission for
    check==compile (paid legs must name visible beneficiary/minimum
    bindings). Shared with the check post-pass. *)
val nest_paid_legs_admitted :
  Basic_core.validator -> nest -> (unit, error) result

val compile_source :
  ?check_policy:Cabol_common.Check_policy.t ->
  ?script_params:Cabol_backend.Backend_config.script_param list ->
  filename:string ->
  source:string ->
  Basic_core.contract ->
  (Cabol_backend.Compile.compile_outcome, error) result

(** [compile_source] with an explicit optimization request for this call. *)
val compile_source_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?check_policy:Cabol_common.Check_policy.t ->
  ?script_params:Cabol_backend.Backend_config.script_param list ->
  filename:string ->
  source:string ->
  Basic_core.contract ->
  (Cabol_backend.Compile.compile_outcome, error) result

(** Like [compile_source], but stamps Source Map v3 top-level [file] with the
    exact UPLC publication path before backend compilation. *)
val compile_source_for_output :
  ?check_policy:Cabol_common.Check_policy.t ->
  ?script_params:Cabol_backend.Backend_config.script_param list ->
  output_file:string ->
  filename:string ->
  source:string ->
  Basic_core.contract ->
  (Cabol_backend.Compile.compile_outcome, error) result

(** [compile_source_for_output] with an explicit optimization request for this call. *)
val compile_source_for_output_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?check_policy:Cabol_common.Check_policy.t ->
  ?script_params:Cabol_backend.Backend_config.script_param list ->
  output_file:string ->
  filename:string ->
  source:string ->
  Basic_core.contract ->
  (Cabol_backend.Compile.compile_outcome, error) result

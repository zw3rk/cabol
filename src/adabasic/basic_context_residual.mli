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

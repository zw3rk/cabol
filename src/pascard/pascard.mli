(** PasCard — authentic Wirthian Pascal over Plutus V3 (Wave 2a).

    One route: source → [Pascard_parse] → [Pascard_lower] (types and
    elaboration in [Pascard_check]) → [Cabol_backend.Cardano_ir.program] →
    [Cardano_ir_lower.compile] → UPLC + Source Map v3. PasCard is a
    compositional compiler over user Plutus Data schemas, not a recognizer
    of fixed policy shapes. Loops are statically bounded folds over ledger
    collections; calls are acyclic. *)

val language_id : string
val language_version : string

(** {1 Smoke helpers} *)

val smoke_program : unit -> Cabol_cps.Cps_ast.program

val make_input :
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  Cabol_cps.Cps_ast.program ->
  Cabol_backend.Backend_input.t

val default_spending_view : unit -> Cabol_kernel.Spending.spending_view
val default_config : unit -> Cabol_backend.Backend_config.t

val compile_smoke :
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

val compile_smoke_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 Check policy} *)

(** Scan [{$LEDGERCHECKS OFF}]-style switches and merge them with the
    command line. The string is a refusal: the open-world route implements
    none of the legacy opt-out classes, so a class that is off is refused
    rather than silently ignored. *)
val resolve_check_policy :
  filename:string ->
  string ->
  Cabol_common.Check_policy.cli ->
  ( Cabol_common.Check_policy.t * string option,
    Cabol_backend.Diagnostic.t )
  result

val refusal_diagnostic :
  filename:string ->
  Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Diagnostic.t

(** {1 Compile} *)

(** Parse and lower to the shared IR (no backend compile). *)
val lower_source :
  filename:string ->
  ?check_lengths:Cabol_backend.Cardano_ir.check_policy ->
  string ->
  (Cabol_backend.Cardano_ir.program, Cabol_backend.Diagnostic.t) result

(** Compile source text. [?debug_labels] (test batteries only) makes every
    error term trace the check that fired; the artifact is not deployable.
    [?check_lengths] (default [Strict_lengths]) selects the FAM-2 byte-length
    policy of decoded hash/asset-name fields. The ScriptInfo purpose comes from the entry cast
    ([Ctx.ScriptInfo as TSpendingScript] ...); [?purpose] is accepted for
    API compatibility and ignored. [params_sidecar] is the deployment
    sidecar [(path, text)] valuing the program's [params] script
    parameters (SUB-PARAM-1); without it a parameterised program compiles
    as the curried audit form with a [BE-PARAM-AUDIT] warning. *)
val compile_source_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  ?filename:string ->
  ?output_file:string ->
  ?debug_labels:bool ->
  ?check_lengths:Cabol_backend.Cardano_ir.check_policy ->
  string ->
  Cabol_backend.Compile.compile_outcome

val compile_source :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  ?filename:string ->
  string ->
  Cabol_backend.Compile.compile_outcome

val compile_file_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?output_file:string ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Compile.compile_outcome

val compile_file :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?output_file:string ->
  ?params_sidecar:string * string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Compile.compile_outcome

(** Parse + lower + validate. No artifacts. *)
val check_source :
  ?filename:string -> string -> Cabol_backend.Diagnostic.t list

val check_file : string -> Cabol_backend.Diagnostic.t list

(** Syntax-only parse. *)
val parse_file :
  string -> (Pascard_ast.compilation, Cabol_backend.Diagnostic.t) result

(** {1 Artifacts} *)

val pluc_costs : string -> (int * int) option
val cost_report_json : Cabol_backend.Compile.compile_outcome -> string

val blueprint_stub_json :
  title:string -> Cabol_backend.Compile.compile_outcome -> string option

val blueprint_json :
  title:string -> Cabol_backend.Compile.compile_outcome -> string option

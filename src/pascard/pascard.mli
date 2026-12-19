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

(** Scan [{$LEDGERCHECKS|FAULTGUARDS|PURPOSECHECKS OFF}]-style switches
    and merge them with the command line ([--checked] beats source and
    [--unchecked]). Returns the merged policy and the
    [?cabol_checks] value to forward: [Some] only when a class flag was
    named or a class is off, so an unflagged compile keeps the backend's
    default preamble bytes. [resolve_check_policy] itself only fails on
    a malformed switch. *)
val resolve_check_policy :
  filename:string ->
  string ->
  Cabol_common.Check_policy.cli ->
  ( Cabol_common.Check_policy.t * Cabol_common.Check_policy.t option,
    Cabol_backend.Diagnostic.t )
  result

(** Apply [Check_policy.with_d2_for_level] at [level]. *)
val cabol_checks_for_level :
  Cabol_common.Optimization_level.t ->
  Cabol_common.Check_policy.t option ->
  Cabol_common.Check_policy.t option

(** Authentic foreign program probe: [Some] iff the source declares
    [external] functions/procedures, compiling via the shared uplcrane
    FFI lowering ([FFI-E4001] on a Cardano target). [None] means the
    ordinary Cardano route applies. *)
val ffi_outcome :
  ?config:Cabol_backend.Backend_config.t ->
  filename:string ->
  string ->
  (Cabol_backend.Compile.compile_outcome, Cabol_backend.Diagnostic.t list)
  result option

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
    policy of decoded hash/asset-name fields; it is independent of
    [?cabol_checks] (the run-time check classes, forwarded to
    [Cardano_ir_lower.compile] with the D2 bit keyed to the effective
    optimization level; legacy [?check_policy] with a class off forwards
    the same way). With neither, source switches are resolved and
    reported here. The ScriptInfo purpose comes from the entry cast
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
  ?cabol_checks:Cabol_common.Check_policy.t ->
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
  ?cabol_checks:Cabol_common.Check_policy.t ->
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
  ?cabol_checks:Cabol_common.Check_policy.t ->
  ?check_policy:Cabol_common.Check_policy.t ->
  string ->
  Cabol_backend.Compile.compile_outcome

val compile_file :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  ?output_file:string ->
  ?params_sidecar:string * string ->
  ?cabol_checks:Cabol_common.Check_policy.t ->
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

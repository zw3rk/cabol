(** Canonical CONTRACT-only CLI routing (surface retirement 2026-08-27).

    Ordinary [adabasic compile|check|eval|cost|parse|explain|format] enter
    through [Syntax_parser] + [Basic_check]. Legacy [PROGRAM] input is rejected
    with an explicit migration diagnostic. *)

open Cabol_backend

type surface_route =
  | Canonical
  | Narrowing
  | Legacy_program
  | Not_adabasic
(** RT-A1: lexically-broken garbage that is not AdaBasic at all gets its
    own verdict instead of the legacy-retire narrative. *)

val route_source : filename:string -> string -> surface_route

val legacy_retire_message : command:string -> string

val not_adabasic_message : command:string -> string

(** FAM-1 (lane 89): located retirement diagnostic for the narrowing
    surface, naming the forward CONTRACT surface. [narrowing_retire_outcome]
    carries it as a Parser-origin [ABAS-SURFACE-RETIRED] error with no
    artifacts; narrowing sources never compile on any route. *)
val narrowing_retire_message : command:string -> string

val narrowing_retire_outcome :
  ?command:string -> filename:string -> string -> Compile.compile_outcome

val parse_summary : Syntax_ast.program -> string

val check_source :
  filename:string ->
  ?skip_single_validator_rule:bool ->
  string ->
  (Basic_core.contract, Syntax.error) result

(** Parser-phase diagnostic wrapper: one Parser-origin Error carrying the
    precise [ABAS-E*] code and no artifacts. (MENV: these outcomes used to
    be wrapped in a generic [ABAS-CHECK] envelope; the envelope was retired
    so precise codes win on every route.) Basic-check failures must use
    {!typing_error_outcome}. *)
val check_error_outcome : Syntax.error -> Compile.compile_outcome

(** The semantic-check counterpart to {!check_error_outcome}: same precise
    [ABAS-E*] code and located error, but records [Diagnostic.Typing]
    origin. *)
val typing_error_outcome : Syntax.error -> Compile.compile_outcome

(** The `check` subcommand's rendering of a semantic-check failure: the
    chain-equivalent wrap for the single-hint class, the contract-route
    wrap (ABAS-LOWER + message + command notes) for the multi-hint class,
    the exact echo otherwise. Shared with the `compile` check-echo path
    so the two subcommands agree triple-for-triple. *)
val check_subcommand_outcome :
  filename:string -> Syntax_ast.program -> Basic_check.detailed_error -> Compile.compile_outcome

(** The canonical parse-error rendering shared by the `check` and
    `compile` subcommands (Lane 99 r10, review r9 N1): the
    CONTRACT-with-no-VALIDATOR error reports the lowering triple
    ([ABAS-LOWER] [ABAS-E2401] at the CONTRACT tail), every other parse
    error its precise [ABAS-E*] triple — the same admission order
    [compile] uses, so the two subcommands agree triple-for-triple. *)
val canonical_parse_error_outcome : Syntax.error -> Compile.compile_outcome

val format_source :
  filename:string -> string -> (string, Syntax.error) result

val explain_source :
  filename:string -> string -> (string, Syntax.error) result

val compile_source :
  ?script_params_path:string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  filename:string -> string -> Compile.compile_outcome

(** [compile_source] with an explicit optimization request for this call. *)
val compile_source_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?script_params_path:string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  filename:string -> string -> Compile.compile_outcome

(** Like [compile_source], but stamps Source Map v3 top-level [file] with the
    exact UPLC publication path chosen by the CLI ([-o] or default
    [--source-map] path) before backend compilation.

    R4-P1 lane A (ABA-35, citing SUB-PARAM-1): [~script_params_path] names
    the deployment sidecar file for the canonical CONTEXT PARAMETER section
    — JSON {{"params":[{{"name":…,"data":"<cbor hex>"}}]}} in declaration
    order. The sidecar is read and bound against the validator's declared
    parameter names at compile time; BE-PARAM-* sidecar diagnostics are
    located in the sidecar file. With no sidecar, a declared section keeps
    the curried audit form under the backend's BE-PARAM-AUDIT warning (not
    deployable); a sidecar with nothing to bind is a hard refusal, never a
    silent ignore. *)
val compile_source_for_output :
  ?script_params_path:string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  output_file:string ->
  filename:string ->
  string ->
  Compile.compile_outcome

(** [compile_source_for_output] with an explicit optimization request for this call.
    [check_policy], when passed, is already merged: this function does not
    report it again. Omitted, the source directives are merged with every
    class on and reported once. *)
val compile_source_for_output_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?script_params_path:string ->
  ?check_policy:Cabol_common.Check_policy.t ->
  output_file:string ->
  filename:string ->
  string ->
  Compile.compile_outcome

(** Lane 99 r31 C2: the contract route's application entry for factory
    (no-CONTEXT) parameterised validators. The value list carries one
    Plutus Data value per declared PARAMETER, in declaration order; the
    values are decoded per declared type and baked as constants, so the
    emitted program is the deployable applied instance. A validator that
    matches no factory plan is an [Error] refusal. *)
val compile_contract_parameterized :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  output_file:string ->
  filename:string ->
  string ->
  Basic_core.contract ->
  Basic_core.validator ->
  (string * Cabol_uplc.Uplc_ast.data) list ->
  (Compile.compile_outcome, string) result

type eval_context = {
  eval_signatories : string list;
  eval_validity_lower : int;
}

val eval_context_data : eval_context -> Cabol_uplc.Uplc_ast.data

val eval_source :
  ?script_params_path:string ->
  filename:string ->
  string ->
  eval_context ->
  (Eval_reference.t, string) result

(** [eval_source] with an explicit optimization request for this call. *)
val eval_source_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?script_params_path:string ->
  filename:string ->
  string ->
  eval_context ->
  (Eval_reference.t, string) result

(** M29: a [cost] run's single kept compile outcome plus the measured cost. *)
type cost_result = {
  cost_outcome : Compile.compile_outcome;
  cost_cpu : int option;
  cost_mem : int option;
}

val cost_source :
  filename:string -> string -> eval_context ->
  (cost_result, string * Compile.compile_outcome option) result

(** [cost_source] with an explicit optimization request for this call. *)
val cost_source_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  filename:string -> string -> eval_context ->
  (cost_result, string * Compile.compile_outcome option) result
(** M29: measure ledger cost with a single compile whose outcome is kept.
    [Ok r] reports the measured cost over [r.cost_outcome] — the exact
    compile outcome the CLI then summarizes (mode label/stamp), never a
    second compile. [Error (message, outcome)] carries the reason and, when
    a compile ran, the failing outcome so its diagnostics reach the user
    instead of being discarded. Messages are unprefixed; the CLI adds the
    single ["adabasic cost: "] prefix. *)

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

val parse_summary : Syntax_ast.program -> string

val check_source :
  filename:string -> string -> (Basic_core.contract, Syntax.error) result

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

val format_source :
  filename:string -> string -> (string, Syntax.error) result

val explain_source :
  filename:string -> string -> (string, Syntax.error) result

val compile_source :
  filename:string -> string -> Compile.compile_outcome

(** Like [compile_source], but stamps Source Map v3 top-level [file] with the
    exact UPLC publication path chosen by the CLI ([-o] or default
    [--source-map] path) before backend compilation. *)
val compile_source_for_output :
  output_file:string ->
  filename:string ->
  string ->
  Compile.compile_outcome

type eval_context = {
  eval_signatories : string list;
  eval_validity_lower : int;
}

val eval_context_data : eval_context -> Cabol_uplc.Uplc_ast.data

val eval_source :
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
(** M29: measure ledger cost with a single compile whose outcome is kept.
    [Ok r] reports the measured cost over [r.cost_outcome] — the exact
    compile outcome the CLI then summarizes (mode label/stamp), never a
    second compile. [Error (message, outcome)] carries the reason and, when
    a compile ran, the failing outcome so its diagnostics reach the user
    instead of being discarded. Messages are unprefixed; the CLI adds the
    single ["adabasic cost: "] prefix. *)

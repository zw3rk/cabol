(** Additive CardaLog tooling. *)

type flagship = Fc01 | Fc03 | Fc05
type native = Bounded_auth

type compile_options = {
  input_file : string;
  output_file : string option;
  source_map : bool;
  flagship : flagship option;
  native : native option;
  (** R4-P1 (CLG-28): the deployment sidecar path ([--params FILE]).
      Parameter values come ONLY from this file (SUB-PARAM-1). *)
  params_sidecar : string option;
  (** CIP-57 blueprint path ([--blueprint FILE]), annotated with the
      effective check policy. *)
  blueprint : string option;
}

type compile_artifact = {
  uplc_text : string;
  compact_uplc : string;
  source_map : string;
  build_fingerprint : string;
  residual_mode : Cabol_backend.Backend_artifacts.residual_mode option;
  fail_closed_stub : string option;
      (** Lane 48 (G3): set when the locked compile produced the
          fail-closed always-reject stub (entryless module); the message
          names the entry rule. [None] on every other route. *)
}

val annotate_fail_closed_stub : string -> string -> string
(** Lane 48 (G3): record the fail-closed stub message in a map/blueprint
    JSON document under ["fail_closed"], following the ruling-20
    [Check_policy.annotate_json] pattern. *)

(** Structured public-route failure retained through the CLI boundary.
    Ownership decisions use [phase], never string-code parsing. *)
type failure_phase =
  | Phase_io
  | Phase_parse
  | Phase_checked
  | Phase_planner
  | Phase_recursion
  | Phase_specialization
  | Phase_surface
  | Phase_bounded_auth

type compile_failure = {
  phase : failure_phase;
  code : string;
  span : Syntax.span;
  message : string;
}

(** L47 (defect campaign 2026-09-13): the bounded-auth manifest builder used
    to [failwith] on an internal manifest encoding error with no top-level
    handler, crashing the CLI with an unhandled exception. It now raises
    this typed error, which the CLI boundary converts into a diagnostic
    (CLOG-E-INTERNAL) and a non-zero exit. *)
exception Manifest_internal_error of string

(** One immutable, retained preparation of a native bounded-auth source file. *)
type prepared_bounded_auth

val format_compile_failure : compile_failure -> string
val compile_failure_diagnostics :
  compile_failure -> Cabol_backend.Diagnostic.t list

(** Closed [cabol.family.diagnostic/v1] stderr line (schema+code+span), including
    the trailing newline from [Family_diagnostic_v1.encode_stderr]. *)
val family_diagnostic_json : compile_failure -> string
val phase_name : failure_phase -> string

val parse_compile_args : string list -> (compile_options, string) result
val compile_flagship : input_file:string -> flagship -> (compile_artifact, string) result

(** [compile_flagship] with an explicit optimization request for this call. *)
val compile_flagship_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  input_file:string -> flagship -> (compile_artifact, string) result
val compile_bounded_auth : input_file:string -> (compile_artifact, string) result

(** [compile_bounded_auth] with an explicit optimization request for this call (None = as before). *)
val compile_bounded_auth_with :
  requested_optimization:Cabol_common.Optimization_level.t option ->
  input_file:string -> (compile_artifact, string) result
val compile_bounded_auth_structured :
  params_sidecar:string option ->
  input_file:string ->
  (compile_artifact, compile_failure) result

(** [compile_bounded_auth_structured] with an explicit optimization request for this call (None = as before). *)
val compile_bounded_auth_structured_with :
  requested_optimization:Cabol_common.Optimization_level.t option ->
  params_sidecar:string option ->
  input_file:string ->
  (compile_artifact, compile_failure) result
(** [compile_bounded_auth_structured ~input_file] compiles through the
    default route (bounded-auth, then family ports / the general surface).
    [~params_sidecar] (R4-P1, CLG-28) binds the deployment sidecar against
    the source's declared [PARAM name/1.] binders (SUB-PARAM-1: values come
    only from the sidecar; unknown/missing/out-of-order names, count
    mismatches and non-Data values are final located [BE-PARAM-*]
    refusals). A program that declares no parameters refuses a non-empty
    sidecar; a program that declares parameters and gets no sidecar
    compiles to the declared-unvalued AUDIT form (not deployable) —
    [declared_param_names] tells the caller when to print that audit
    warning. *)

(** The canonical [PARAM name/1.] declarations of a source, in declaration
    order (R4-P1, CLG-28). Empty for programs the canonical grammar cannot
    parse. *)
val declared_param_names : string -> string list

(** The locked [:- param(name/1).] declarations of a source, in
    declaration order as bare binder names (R4-P1, CLG-28, lane 91 r9).
    Empty for non-locked sources and for sources that do not check. *)
val locked_declared_param_names : string -> string list

(** [Some failure] when [cost] cannot run on the source: a locked module
    that declares deployment parameters only has the curried AUDIT form
    without a sidecar, which is not evaluable — the caller must compile
    with [--params] first. [None] otherwise. *)
val locked_cost_refusal : input_file:string -> source:string -> compile_failure option

val read_file : string -> (string, string) result
(** Read a file whole ([Error message] on IO failure). Shared by the CLI
    audit-warning check and the sidecar reader. *)

(** Exact public compile route.  [output_file] is the generated-file identity
    retained by the Source Map v3 artifact. *)
val compile_public_structured :
  input_file:string -> output_file:string ->
  (compile_artifact, compile_failure) result

(** [compile_public_structured] with an explicit optimization request for this call (None = as before). *)
val compile_public_structured_with :
  requested_optimization:Cabol_common.Optimization_level.t option ->
  input_file:string -> output_file:string ->
  (compile_artifact, compile_failure) result

(** Merge [--unchecked]/[--checked] with in-source [:- unchecked] directives.
    [refusal] is set when [where] is not the locked product route and a
    class stays off. The caller prints the warning; this does not. *)
val prepare_check_policy :
  where:[ `Product | `Public ] ->
  filename:string ->
  source:string ->
  Cabol_common.Check_policy.cli ->
  (Cabol_common.Check_policy.t * compile_failure option, compile_failure) result

(** L53 / LD-D2 bounded first step: the ONE canonical general-route plan
    builder. [plan] renders its full evidence; [compile] prints its stamp
    from the same builder — the plan prints exactly what compile lowers,
    inventing no new evidence. *)
type general_plan = {
  input_file : string;
  stamp : string;
  residual_mode : string;
  uplc_bytes : int;
  compact_bytes : int;
  source_map_bytes : int;
  build_fingerprint : string;
}

val general_plan_of_artifact : input_file:string -> compile_artifact -> general_plan
val general_plan_stamp : general_plan -> string
val general_plan_render : general_plan -> string

(** Direct bounded-auth projections.  The evidence operations return compact,
    deterministic JSON; [format_bounded_auth] and [map_bounded_auth] return
    the exact retained source and source-map text. *)
val prepare_bounded_auth : input_file:string -> (prepared_bounded_auth, string) result

(** [prepare_bounded_auth] with an explicit optimization request for this call (None = as before). *)
val prepare_bounded_auth_with :
  requested_optimization:Cabol_common.Optimization_level.t option ->
  input_file:string -> (prepared_bounded_auth, string) result
val prepare_bounded_auth_structured :
  input_file:string -> (prepared_bounded_auth, compile_failure) result

(** [prepare_bounded_auth_structured] with an explicit optimization request for this call (None = as before). *)
val prepare_bounded_auth_structured_with :
  requested_optimization:Cabol_common.Optimization_level.t option ->
  input_file:string -> (prepared_bounded_auth, compile_failure) result
val check_bounded_auth : prepared_bounded_auth -> string

(** Q-R route landing (gap-closure 2026-10-04): the base `check` route.
    Locked-surface module programs (first statement `:- module(`) run the
    locked checker and render [cardalog.locked.manifest.v1]; every other
    source runs the bounded-auth preparation and renders its manifest
    exactly as before. *)
val check_route_structured :
  input_file:string -> (string, compile_failure) result
val format_bounded_auth : prepared_bounded_auth -> string
val plan_bounded_auth : prepared_bounded_auth -> string
val explain_bounded_auth : prepared_bounded_auth -> string
val eval_bounded_auth : prepared_bounded_auth -> string list -> string
val cost_bounded_auth : prepared_bounded_auth -> string list -> string
type bounded_auth_status =
  | Bounded_auth_accept
  | Bounded_auth_reject
  | Bounded_auth_unsupported

val eval_bounded_auth_with_status :
  prepared_bounded_auth -> string list -> string * bounded_auth_status
val cost_bounded_auth_with_status :
  prepared_bounded_auth -> string list -> string * bounded_auth_status
val map_bounded_auth : prepared_bounded_auth -> string

(** EP-F1 M2: the locked route. [prepare_locked_if_module] compiles a
    locked module ([None] when the file is not one); [cost_locked] and
    [map_locked] project it like their bounded-auth twins. *)
type locked_prepared

val prepare_locked_if_module :
  input_file:string -> (locked_prepared option, compile_failure) result
val cost_locked_with_status :
  locked_prepared -> string list -> string * bounded_auth_status
val map_locked : locked_prepared -> string
val run_plan : string list -> int

module For_test : sig
  type decoded = Cabol_backend.Source_map_v3_reader.decoded

  val decode_source_map : string -> (decoded, string) result
  (* Test seam for the validated public source-map provenance rewrite. *)
  val rewrite_source_map_provenance :
    canonical_sources:string list -> actual_source:string -> string -> (string, string) result
  (* Match stable name, exact source filename, and exact source coordinate.
     [original_line + 1] is compared with [Ast.loc.line_start]; columns are
     compared directly. Repeated leading [./] path components are removed
     from both filenames before the exact source comparison; empty filenames
     and invalid one-based line/zero-based column coordinates do not match. *)
  val source_map_site_status : decoded -> string -> Cabol_common.Ast.loc -> string
  val semantic_checked_program : Checked.program -> string
  val require_source_map_locs : flagship:string -> 'a option -> ('a, string) result
  val reference_json : Reference_executor.t -> Yojson.Safe.t
  val candidate : prepared_bounded_auth -> Bounded_auth_plan.candidate
  val with_candidate : prepared_bounded_auth -> Bounded_auth_plan.candidate -> prepared_bounded_auth
  val compiled : prepared_bounded_auth -> Bounded_auth_cps.compiled
end

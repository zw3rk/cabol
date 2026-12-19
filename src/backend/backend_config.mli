(** Configuration for [Compile.compile_from_cps].

    Pure compile policy only: no evaluator / pluc / cost-collection flags
    that would pull external processes into the backend service. *)

(** Compilation target ledger version.

    Only [Cardano_uplc_v3] compiles. The older versions are representable so
    that a frontend can carry what its source actually declared and be
    refused with a diagnostic naming the version, rather than the version
    being unsayable and the refusal having to be invented in four frontends.

    The difference is not cosmetic. A V1/V2 script is applied to
    [(datum, redeemer, context)] as three arguments for spending and two for
    everything else, with [ScriptContext = {txInfo, purpose}]. V3 takes one
    argument: [ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]], with
    the datum moved inside the Spending variant of [ScriptInfo]. Every
    projection in this backend assumes the V3 shape, so admitting a V1/V2
    target would not be a flag change — it would be a second set of walks. *)
type target =
  | Cardano_uplc_v1
  | Cardano_uplc_v2
  | Cardano_uplc_v3
  | Uplcrane_v1
      (** Unmodified upstream [SeungheonOh/uplcrane] (tags 101..110). *)
  | Uplcrane_v1_ext
      (** Companion patchset columns (tags 101..126). *)
  | Uplcrane_v2
      (** uplcrane FFI + v1-ext + v2 extended builtins (tag 127). *)

val string_of_target : target -> string
val target_of_string_opt : string -> target option
val target_of_string : string -> target
(** Parse [cardano-uplc-v3] / [uplcrane-v1] / [uplcrane-v1-ext] and the
    in-source selector spellings ([UPLCRANE-V1], [UPLCRANE_V1], ...). *)

val is_uplcrane_target : target -> bool
val allows_uplcrane_ext : target -> bool
(** True for [Uplcrane_v1_ext] and [Uplcrane_v2] (tags 111..126). *)

val allows_uplcrane_v2 : target -> bool
(** True only for [Uplcrane_v2] (tag 127 + LEB128 ext_id 0..30). *)

(** Entry shape. [Validator_v3] is the Cardano path (ScriptContext
    preamble, unit-result check, depth cap). [Main_zero] / [Main_string]
    are the uplcrane native entry forms and bypass those checks. *)
type entry_mode = Validator_v3 | Main_zero | Main_string

val string_of_entry_mode : entry_mode -> string
val entry_mode_of_string_opt : string -> entry_mode option
val entry_mode_of_string : string -> entry_mode

(** One declared compile-time script parameter (R4-P0; design-review option
    i-a: compile-time parameter application from a deployment sidecar).

    - [sp_name] is the DECLARED leading binder name. The ordered
      [script_params] list of a compile call must equal the leading entries
      of the CPS program's [Cps_ast.program.params] (binder-order law:
      parameter binders are LEADING; application removes leading binders;
      the program's remaining entry binders follow).
    - [sp_data] is the parameter's deployment value:
      - [Some d] — apply [d] (raw Plutus Data) to this binder at compile
        time, PRE-optimize; the emitted instance is the deployable artifact
        and its hash (hash-after-apply) is the deployment hash.
      - [None] — declared but unvalued: the compile emits the full curried
        audit form with a [BE-PARAM-AUDIT] warning that it is not
        deployable.
    - Values ride the deployment sidecar ([Apply_params.parse_sidecar] /
      [Apply_params.bind]; CLI flag wiring lands with the R4-P1 language
      spellings). They are deployment configuration, NEVER source text —
      the parameter channel carries values only and must not become a
      channel for identity literals (FAM-2 stays context-only). *)
type script_param = {
  sp_name : string;
  sp_data : Cabol_uplc.Uplc_ast.data option;
}

type t = {
  target : target;
  entry_mode : entry_mode;
  optimization : Cabol_common.Optimization_level.t;
  pretty : bool;
  (** Prefer multi-line UPLC pretty-print when true. *)
  validate_semantics : bool;
  (** When true, run the optional UPLC semantic validator after structural
      checks (CLI [--validate]). Structural pre/post checks always run. *)
  emit_source_map : bool;
  emit_blueprint : bool;
  (** Reserved: blueprint JSON is assembled outside pure codegen today
      (needs pluc flat-encode). Kept for config shape stability. *)
  emit_manifest : bool;
  language_id : string;
  (** Expected language id echoed into diagnostics / artifacts. *)
  language_version : string;
  compiler_version : string;
  deterministic_seed : string;
  (** Reserved for per-call name supply seeding once globals are removed. *)
  residual_mode : Backend_artifacts.residual_mode option;
  (** W5-014 residual honesty mode stamped onto artifacts ([None] = unknown). *)
  script_params : script_param list;
  (** Ordered compile-time script parameters ([] = plain compile,
      byte-identical to the pre-R4-P0 routes). See [script_param]. *)
}

(** Default Cardano V3 config: O1, pretty print, no optional emits. *)
val default : unit -> t

(** Strip [-O LEVEL] and [--no-optimize] from a language compiler's
    [compile] arguments (CABOL spelling and messages), at flag positions
    only: [value_options] lists the options of the selected route that take
    a value; the token after each is copied untouched, and nothing after a
    literal [--] is examined. Returns the requested level, if any, and the
    remaining arguments. [Error (status, message)]: status 2 for a missing
    level, 1 for an invalid one (CABOL's statuses). *)
val extract_optimization_flags :
  value_options:string list ->
  string list ->
  (Cabol_common.Optimization_level.t option * string list, int * string) result

(** [parse_optimization_flags ~tool ~legacy_values args]: choose the route's
    value-taking options (the five-output public profile when [--source]
    occurs at a flag position, else [legacy_values]), extract the flags, and
    on error print [tool: message] and return [Error status]. *)
val parse_optimization_flags :
  tool:string ->
  legacy_values:string list ->
  string list ->
  (Cabol_common.Optimization_level.t option * string list, int) result

(** Strip [--target VAL] / [--target=VAL] and [--flat] from a language
    compiler's arguments at flag positions (same discipline as
    [extract_optimization_flags]). Returns [(target option, flat,
    rest)] or [(status, message)]: status 2 for a missing target value,
    1 for an unknown target. *)
val public_profile_value_options : string list
(** Public-profile (five-output) value-taking options, shared by all
    language CLIs. *)

val extract_target_flags :
  value_options:string list ->
  string list ->
  (target option * bool * string list, int * string) result

(** Print a stderr warning when [requested] is set and the artifacts report
    another effective level (the route did not honour the request). *)

val warn_if_not_applied :
  tool:string ->
  requested:Cabol_common.Optimization_level.t option ->
  Backend_artifacts.t option ->
  unit

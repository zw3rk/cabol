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

val string_of_target : target -> string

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

(** The explicit optimization level requested for the enclosing
    {!with_requested_optimization} scope, if any. *)
val requested_optimization : unit -> Cabol_common.Optimization_level.t option

(** [with_requested_optimization (Some l) f] runs [f]; every
    [Compile.compile_from_cps] inside it compiles at exactly level [l],
    replacing the route's own level and the [BE-OPT-FORCE] raise (an
    explicit request is honoured, not raised). [None] runs [f] unchanged. *)
val with_requested_optimization :
  Cabol_common.Optimization_level.t option -> (unit -> 'a) -> 'a

(** Called by [Compile.compile_from_cps] when it honoured the request. *)
val note_request_applied : unit -> unit

(** True once a compile inside the most recent request scope honoured it. *)
val request_was_applied : unit -> bool

(** Strip [-O LEVEL] and [--no-optimize] from a language compiler's
    [compile] arguments (CABOL spelling and messages). Returns the requested
    level, if any, and the remaining arguments; [Error message] for an
    invalid or missing level. *)
val extract_optimization_flags :
  string list ->
  (Cabol_common.Optimization_level.t option * string list, string) result

(** [run_with_optimization_flags ~tool ~error_exit args k] strips the
    optimization flags from [args] and runs [k] on the rest inside the
    request scope. An invalid flag prints [tool: message] and returns
    [error_exit]. A request that no compile consumed is reported on stderr. *)
val run_with_optimization_flags :
  tool:string -> error_exit:int -> string list -> (string list -> int) -> int

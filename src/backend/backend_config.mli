(** Configuration for [Compile.compile_from_cps].

    Pure compile policy only: no evaluator / pluc / cost-collection flags
    that would pull external processes into the backend service. *)

(** Compilation target. Only Cardano UPLC V3 is admitted in M1. *)
type target = Cardano_uplc_v3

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
}

(** Default Cardano V3 config: O1, pretty print, no optional emits. *)
val default : unit -> t

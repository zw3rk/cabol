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

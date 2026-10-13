(** C4i — attributed live ScriptContext residual lowering for FC01. *)

type error = Fc01_live_plan.error

type artifact_metrics = {
  pretty_bytes : int;
  compact_bytes : int;
  source_map_bytes : int;
  build_fingerprint : string;
}

type artifact_view = {
  uplc_text : string;
  compact_uplc : string;
  source_map : string;
  build_fingerprint : string;
}

type metadata = {
  program_name : string;
  program_params : string list;
  source_files : (string * string option) list;
  language_id : string;
  language_version : string;
  purpose : Cabol_kernel.Script_context.purpose option;
  no_fields : bool;
}

type compiled

val language_id : string
val language_version : string
val c4i_scope : string
val c4i_seed : string

val build_program :
  Fc01_live_plan.candidate -> (Cabol_cps.Cps_ast.program, error) result

val lower :
  Fc01_live_plan.candidate -> (Cabol_cps.Cps_ast.program, error) result

val compile : Fc01_live_plan.candidate -> (compiled, error) result

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  Fc01_live_plan.candidate -> (compiled, error) result
val compile_plan : Fc01_live_plan.candidate -> (compiled, error) result

(** [compile_plan] with an explicit optimization request for this call. *)
val compile_plan_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  Fc01_live_plan.candidate -> (compiled, error) result

(** The plan is immutable: its beneficiary is the canonical atom string and
    no field contains [Bytes.t]. *)
val plan : compiled -> Fc01_live_plan.candidate
val metrics : compiled -> artifact_metrics
val artifacts : compiled -> artifact_view
val metadata : compiled -> metadata
val program_text : compiled -> string
val source_map_locs : compiled -> Cabol_backend.Backend_input.source_map_locs option
val residual_mode : compiled -> Cabol_backend.Backend_artifacts.residual_mode option

(** Evaluation is deliberately separate from compilation: every caller passes
    live Data to the same compiled artifact. *)
val evaluate : compiled -> Cabol_uplc.Uplc_ast.data -> Cabol_backend.Eval_reference.t

(** Cost the artifact held by this opaque compiled value; callers cannot
    substitute an unrelated backend outcome. *)
val pluc_cost :
  ?apply:string -> compiled -> (Relcore.pluc_cost, string) result

val format_error : error -> string
val string_of_error : error -> string

(** C7 — one native bounded live FC03 residual. *)

type error = Fc03_live_plan.error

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

type serialization = { flat_bytes : int option; double_cbor_bytes : int option }

type metadata = {
  program_name : string;
  program_params : string list;
  source_files : (string * string option) list;
  language_id : string;
  language_version : string;
  purpose : Cabol_kernel.Script_context.purpose option;
  no_fields : bool;
  residual_mode : Cabol_backend.Backend_artifacts.residual_mode option;
}

type compiled

val language_id : string
val language_version : string
val c7_scope : string
val c7_seed : string
val compile : Fc03_live_plan.candidate -> (compiled, error) result

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  Fc03_live_plan.candidate -> (compiled, error) result
val compile_plan : Fc03_live_plan.candidate -> (compiled, error) result

(** [compile_plan] with an explicit optimization request for this call. *)
val compile_plan_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  Fc03_live_plan.candidate -> (compiled, error) result
val build_program : Fc03_live_plan.candidate -> (Cabol_cps.Cps_ast.program, error) result
val lower : Fc03_live_plan.candidate -> (Cabol_cps.Cps_ast.program, error) result
val plan : compiled -> Fc03_live_plan.candidate
val metrics : compiled -> artifact_metrics
val artifacts : compiled -> artifact_view
val serialization : compiled -> serialization
val metadata : compiled -> metadata
val program_text : compiled -> string
val source_map_locs : compiled -> Cabol_backend.Backend_input.source_map_locs option
val evaluate : compiled -> Cabol_uplc.Uplc_ast.data -> Cabol_backend.Eval_reference.t
val pluc_cost : ?apply:string -> compiled -> (Relcore.pluc_cost, string) result
val format_error : error -> string
val string_of_error : error -> string

(** L-C2 native CPS/backend bridge for [Bounded_auth_plan]. *)

type error = Bounded_auth_plan.error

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

type compiled

val compile_outcome : compiled -> Cabol_backend.Compile.compile_outcome

val build_program : Bounded_auth_plan.candidate -> (Cabol_cps.Cps_ast.program, error) result
val lower : Bounded_auth_plan.candidate -> (Cabol_cps.Cps_ast.program, error) result
val compile : Bounded_auth_plan.candidate -> (compiled, error) result

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  Bounded_auth_plan.candidate -> (compiled, error) result
val compile_plan : Bounded_auth_plan.candidate -> (compiled, error) result

(** [compile_plan] with an explicit optimization request for this call. *)
val compile_plan_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  Bounded_auth_plan.candidate -> (compiled, error) result
val plan : compiled -> Bounded_auth_plan.candidate
val artifacts : compiled -> artifact_view
val metrics : compiled -> artifact_metrics
val program_text : compiled -> string
val source_map_locs : compiled -> Cabol_backend.Backend_input.source_map_locs option
val residual_mode : compiled -> Cabol_backend.Backend_artifacts.residual_mode option
val evaluate : compiled -> Cabol_uplc.Uplc_ast.data -> Cabol_backend.Eval_reference.t
val format_error : error -> string
val string_of_error : error -> string

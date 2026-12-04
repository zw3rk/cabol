(** C5 — native FC05 claim lowering through the live ScriptContext fragment. *)

type error = Fc05_claim_plan.error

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
val c5_scope : string
val c5_seed : string
val build_fragment :
  scope:Cabol_backend.Residual_sc_fragment.scope ->
  context_var:string ->
  Fc05_claim_plan.candidate ->
  (Cabol_backend.Residual_sc_fragment.fragment, error) result
(* Internal dispatch branch constructor.  The returned fragment remains owned
   by the supplied decoded context and must only be consumed by an
   in-context adapter or the matching outer wrapper. *)
val build_decoded_fragment_internal :
  context:Cabol_backend.Residual_sc_fragment.decoded_context ->
  scope:Cabol_backend.Residual_sc_fragment.scope ->
  minimum:int ->
  deadline:int ->
  Fc05_claim_plan.candidate ->
  (Cabol_backend.Residual_sc_fragment.fragment,
   Cabol_backend.Residual_sc_fragment.error) result
val build_program :
  Fc05_claim_plan.candidate -> (Cabol_cps.Cps_ast.program, error) result
val lower :
  Fc05_claim_plan.candidate -> (Cabol_cps.Cps_ast.program, error) result
val compile : Fc05_claim_plan.candidate -> (compiled, error) result

(** [compile] with an explicit optimization request for this call. *)
val compile_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  Fc05_claim_plan.candidate -> (compiled, error) result
val compile_plan : Fc05_claim_plan.candidate -> (compiled, error) result

(** [compile_plan] with an explicit optimization request for this call. *)
val compile_plan_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  Fc05_claim_plan.candidate -> (compiled, error) result
val plan : compiled -> Fc05_claim_plan.candidate
val metrics : compiled -> artifact_metrics
val artifacts : compiled -> artifact_view
val metadata : compiled -> metadata
val program_text : compiled -> string
val source_map_locs :
  compiled -> Cabol_backend.Backend_input.source_map_locs option
val evaluate :
  compiled -> Cabol_uplc.Uplc_ast.data -> Cabol_backend.Eval_reference.t
val pluc_cost :
  ?apply:string -> compiled -> (Relcore.pluc_cost, string) result
val format_error : error -> string
val string_of_error : error -> string

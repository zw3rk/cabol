(** Deterministic, evidence-preserving audit reports for canonical K5 plans. *)

type error = { code : string; message : string }
val string_of_error : error -> string

val checked_expr_text : Typed.checked_expr -> string
(** Rendered text of one checked expression, as an audit row's [text] field
    spells it. Exported for the lane's regression suite; [operation_rows]
    owns the row shape that embeds it. *)

type source_granularity = Named_language | Coarse_program
type fusion_status = Not_applied
type duplicate_policy = Duplicate_rejected | Multiplicity_preserved | Not_applicable
type key_policy = Keyed_lookup_not_applicable
type missing_policy = Missing_default_not_applicable

type axis_shape = {
  names : string list;
  element : Typed.element_type;
  axis : Typed.axis;
  bound : Typed.bound;
  type_text : string;
}

type operation_row = {
  name : string;
  constructor : string;
  text : string;
  type_text : string;
  span : string;
}

type materialization = { phase : string; description : string }
type source_map_report = {
  status : Flagship_envelope.source_map;
  granularity : source_granularity;
}
type symbolic_cost = { label : string; operation_counts : (string * int) list }

type artifact_evidence = {
  uplc_text_bytes : int;
  uplc_compact_text_bytes : Flagship_envelope.artifact_size;
  flat_serialized : Flagship_envelope.artifact_size;
  double_cbor : Flagship_envelope.artifact_size;
  fingerprint : string;
}

type cost_evidence = {
  exunits : Flagship_envelope.exunits;
  tool : string;
  detected_version : string;
  supported_target : string;
  protocol_target : string;
  cost_model : string;
  execution_input : string;
}

type t = {
  flagship : Flagship_envelope.flagship;
  scenario : string;
  honesty_mode : string;
  observed_decision : Flagship_envelope.decision;
  expected_decision : Flagship_envelope.decision;
  expected_decision_agrees : bool;
  axis_shapes : axis_shape list;
  bounds : Typed.bound list;
  pre_fusion : operation_row list;
  post_fusion : operation_row list;
  fusion : fusion_status;
  materializations : materialization list;
  key_policy : key_policy;
  duplicate_policy : duplicate_policy;
  missing_policy : missing_policy;
  source_map : source_map_report;
  ceiling_checks : Flagship_envelope.ceiling_check list;
  symbolic_cost : symbolic_cost;
  artifact : artifact_evidence;
  cost : cost_evidence;
}

val fc01 :
  checked:Fc01_residual.checked_plan ->
  plan:Array_ir.plan ->
  artifact:Fc01_residual.artifact ->
  evidence:Flagship_envelope.evidence ->
  (t, error) result

val fc03 :
  extracted:Fc03_residual.extracted ->
  artifact:Fc03_residual.compiled_artifact ->
  evidence:Flagship_envelope.evidence ->
  (t, error) result

val fc05 :
  checked:Fc05_residual.checked_plan ->
  plan:Array_ir.plan ->
  artifact:Fc05_residual.artifact ->
  evidence:Flagship_envelope.evidence ->
  (t, error) result

(** Deterministic views shared by additive live tooling.  These functions only
    inspect the supplied retained Array IR; they do not compile or evaluate. *)
val axis_shapes_and_bounds : Array_ir.plan -> axis_shape list * Typed.bound list
val operation_rows : Array_ir.plan -> operation_row list
val symbolic_operation_counts : Array_ir.plan -> (string * int) list

val to_compact_json : t -> string
val to_text : t -> string

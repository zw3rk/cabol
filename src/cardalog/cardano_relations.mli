(** C4g external relation registry.

    The exact reserved declarations are [tx_signatory],
    [tx_validity_lower], [tx_output], and [tx_redeemer_int]. Fixture indices are zero-based;
    external IDs are fixture-index/value-bound, not source-location-bound.
    Typed tables retain complete [Fact_catalog] tuples. Source facts and
    external fixture rows remain separate. This module does not decode
    [ScriptContext], lower residuals/UPLC, execute queries, or decide
    validator outcomes. *)

type relation_kind =
  | Tx_signatory
  | Tx_validity_lower
  | Tx_output
  | Tx_redeemer_int

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type reserved_declaration = {
  kind : relation_kind;
  declaration : Checked.declaration;
}

type external_origin = {
  relation : relation_kind;
  fixture_index : Z.t;
  opaque_value : Cabol_kernel.Types.Pub_key_hash.t;
}

type external_row = {
  id : string;
  value : Fact_catalog.value;
  origin : external_origin;
}

type external_duplicate = {
  origin : external_origin;
  retained_row_id : string;
}

type external_relation = {
  kind : relation_kind;
  finite_bound : Z.t;
  source_occurrence_count : Z.t;
  admitted_count : Z.t;
  rows : external_row list;
  duplicates : external_duplicate list;
}

type typed_external_origin = {
  relation : relation_kind;
  fixture_index : Z.t;
  fixture_values : Fact_catalog.tuple;
}

type typed_external_row = {
  id : string;
  values : Fact_catalog.tuple;
  origin : typed_external_origin;
}

type typed_external_duplicate = {
  origin : typed_external_origin;
  retained_row_id : string;
}

type typed_external_relation = {
  kind : relation_kind;
  finite_bound : Z.t;
  source_occurrence_count : Z.t;
  admitted_count : Z.t;
  rows : typed_external_row list;
  duplicates : typed_external_duplicate list;
}

type external_table =
  | Signatory_table of external_relation
  | Typed_table of typed_external_relation

type semantic_status = Supported | Deferred

type limitations = {
  tx_signatory_fixture_row_identity : semantic_status;
  tx_validity_lower_fixture_row_identity : semantic_status;
  tx_output_fixture_row_identity : semantic_status;
  tx_redeemer_int_fixture_row_identity : semantic_status;
  (* [Supported] since the S1 ABI migration: the shared on-chain residual
     paid-value walk deduplicates byte-identical outputs (a PEqualsData
     seen-list threaded through the outputs fold), matching this model,
     which materializes tx_output as a Set. *)
  tx_output_residual_sum_multiplicity : semantic_status;
  duplicate_rule_derivation_analysis : semantic_status;
  script_context_data_decoding : semantic_status;
  rule_query_execution : semantic_status;
  residual_uplc_lowering : semantic_status;
  determinism_solution_validation : semantic_status;
}

type t = {
  checked_program : Checked.program;
  planner : Planner.t;
  configured_bounds : Planner.finite_bound list;
  reserved : reserved_declaration;
  reserved_relations : reserved_declaration list;
  signatories : external_relation;
  validity_lower : typed_external_relation;
  outputs : typed_external_relation;
  redeemer_int : typed_external_relation;
  limitations : limitations;
}

val validate_checked_program :
  Checked.program -> (reserved_declaration, error) result

type reserved_registry = {
  signatory : reserved_declaration;
  validity_lower : reserved_declaration option;
  output : reserved_declaration option;
  redeemer_int : reserved_declaration option;
  all : reserved_declaration list;
}

val validate_registry : Checked.program -> (reserved_registry, error) result

val analyze_source :
  ?filename:string ->
  bounds:Planner.finite_bound list ->
  ?signatories:Cabol_kernel.Types.Pub_key_hash.t list ->
  ?validity_lower:Z.t ->
  ?outputs:(Cabol_kernel.Types.Pub_key_hash.t * Z.t) list ->
  ?redeemer_int:Z.t ->
  string -> (t, error) result

module For_tooling : sig
  (** Analyze an already parsed and checked program. *)
  val analyze_checked :
    bounds:Planner.finite_bound list ->
    ?signatories:Cabol_kernel.Types.Pub_key_hash.t list ->
    ?validity_lower:Z.t ->
    ?outputs:(Cabol_kernel.Types.Pub_key_hash.t * Z.t) list ->
    ?redeemer_int:Z.t ->
    Checked.program -> (t, error) result
end

val relation_name : relation_kind -> string

(** Rebuild every external table from its ordered raw origins and compare it
    with the supplied analysis.  This is the fail-closed seam used before
    Reference execution. *)
val validate_external_tables : t -> (unit, error) result

val explain : t -> string
val format_error : error -> string
val string_of_error : error -> string

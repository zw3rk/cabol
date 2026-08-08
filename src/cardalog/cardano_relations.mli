(** C4a external relation registry.

    The canonical source spelling is exactly
    [tx_signatory(payment_key_hash::out) is nondet.] with SET multiplicity.
    Fixture indices are zero-based; external IDs are fixture-index/value-bound,
    not source-location-bound. In contrast, [Fact_catalog] row IDs are
    location-bound to source facts. Source facts and external fixture rows
    remain separate. This module does not decode [ScriptContext], execute
    rules or queries, lower residuals/UPLC, or decide validator outcomes. *)

type relation_kind = Tx_signatory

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

type semantic_status = Supported | Deferred

type limitations = {
  tx_signatory_fixture_row_identity : semantic_status;
  duplicate_rule_derivation_analysis : semantic_status;
  script_context_data_decoding : semantic_status;
  rule_query_execution : semantic_status;
  residual_uplc_lowering : semantic_status;
  determinism_solution_validation : semantic_status;
}

type t = {
  checked_program : Checked.program;
  planner : Planner.t;
  reserved : reserved_declaration;
  signatories : external_relation;
  limitations : limitations;
}

val validate_checked_program :
  Checked.program -> (reserved_declaration, error) result

val analyze_source :
  ?filename:string ->
  bounds:Planner.finite_bound list ->
  signatories:Cabol_kernel.Types.Pub_key_hash.t list ->
  string -> (t, error) result

val explain : t -> string
val format_error : error -> string
val string_of_error : error -> string

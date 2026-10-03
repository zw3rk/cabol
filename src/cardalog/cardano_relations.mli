(** C4g external relation registry.

    The exact reserved declarations are [tx_signatory],
    [tx_validity_lower], [tx_output], [tx_redeemer_int], and — V-L
    (gap-closure 2026-10-03) — the bounded value relations
    [tx_output_value], [tx_output_lovelace], [tx_input_value], [tx_mint],
    [sum_output_asset], and [sum_input_asset], and — T-L
    (gap-closure 2026-10-03) — the validity upper-bound views
    [tx_validity_end] (the finite-case readable bound) and
    [tx_validity_strict_before] (the strict upper-bound fence). Fixture
    indices are zero-based; external IDs are fixture-index/value-bound,
    not source-location-bound. Typed tables retain complete
    [Fact_catalog] tuples. Source facts and external fixture rows remain
    separate. The enumerated value relations materialize fixture rows with
    Set semantics; the summed-asset relations are computed by the
    reference executor (exactly one det solution per ground key, absent
    assets totaling zero) and carry no fixture rows. Bounds are POSIX ms;
    the closed bound [u] means "valid through u"; an infinite (absent)
    upper bound fails every upper-bound view closed. This module does not
    decode [ScriptContext], lower residuals/UPLC, execute queries, or
    decide validator outcomes. *)

type relation_kind =
  | Tx_signatory
  | Tx_validity_lower
  | Tx_validity_end
  | Tx_validity_strict_before
  | Tx_output
  | Tx_redeemer_int
  | Tx_output_value
  | Tx_output_lovelace
  | Tx_input_value
  | Tx_mint
  | Sum_output_asset
  | Sum_input_asset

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
  (* T-L (gap-closure 2026-10-03): the finite upper-bound view
     materializes its 0-or-1-row fixture table with the same typed Set
     semantics as the lower bound. *)
  validity_end_fixture_row_identity : semantic_status;
  (* T-L: the strict upper-bound fence is computed at call time; an
     infinite upper bound is FALSE for every bound. *)
  validity_strict_before_fence_semantics : semantic_status;
  tx_output_fixture_row_identity : semantic_status;
  tx_redeemer_int_fixture_row_identity : semantic_status;
  (* V-L (gap-closure 2026-10-03): the enumerated value relations
     (tx_output_value, tx_output_lovelace, tx_input_value, tx_mint)
     materialize fixture rows with the same typed Set semantics as
     tx_output — duplicate identical tuples collapse with provenance. *)
  enumerated_value_fixture_row_identity : semantic_status;
  (* V-L: sum_output_asset / sum_input_asset are computed det relations:
     the reference executor derives exactly one solution per ground key by
     summing the corresponding enumeration table, with absent assets
     totaling zero. Supported records that this computed semantics is
     implemented and validated, not fixture-materialized. *)
  summed_asset_computed_semantics : semantic_status;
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
  (** T-L: the interval's effective upper bound as fixed by the fixture —
      [Some u] is the finite closed bound "valid through u"; [None] is the
      infinite upper bound (and the absent-fixture case), which fails
      every upper-bound view closed. *)
  validity_upper : Z.t option;
  validity_end : typed_external_relation;
  outputs : typed_external_relation;
  redeemer_int : typed_external_relation;
  output_assets : typed_external_relation;
  output_lovelace : typed_external_relation;
  input_assets : typed_external_relation;
  mint : typed_external_relation;
  limitations : limitations;
}

val validate_checked_program :
  Checked.program -> (reserved_declaration, error) result

type reserved_registry = {
  signatory : reserved_declaration;
  validity_lower : reserved_declaration option;
  validity_end : reserved_declaration option;
  validity_strict_before : reserved_declaration option;
  output : reserved_declaration option;
  redeemer_int : reserved_declaration option;
  output_value : reserved_declaration option;
  output_lovelace : reserved_declaration option;
  input_value : reserved_declaration option;
  mint : reserved_declaration option;
  sum_output : reserved_declaration option;
  sum_input : reserved_declaration option;
  all : reserved_declaration list;
}

val validate_registry : Checked.program -> (reserved_registry, error) result

(** An asset fixture row is (party, currency_symbol, token_name, quantity)
    with the currency symbol exactly 56 hex characters (28 bytes) and the
    token name 0-64 hex characters (0-32 bytes); a mint fixture row is
    (currency_symbol, token_name, quantity) where a negative quantity is a
    burn. Malformed structure fails the analyze step (CLOG-E2513).

    T-L: [validity_upper] is the interval's upper bound in POSIX ms —
    [Some u] the finite closed bound ("valid through u"), [None] the
    infinite upper bound. It is admissible only when the program declares
    [tx_validity_end] or [tx_validity_strict_before] (CLOG-E2512
    otherwise); both views fail closed when it is absent. *)
val analyze_source :
  ?filename:string ->
  bounds:Planner.finite_bound list ->
  ?signatories:Cabol_kernel.Types.Pub_key_hash.t list ->
  ?validity_lower:Z.t ->
  ?validity_upper:Z.t ->
  ?outputs:(Cabol_kernel.Types.Pub_key_hash.t * Z.t) list ->
  ?redeemer_int:Z.t ->
  ?output_assets:(Cabol_kernel.Types.Pub_key_hash.t * string * string * Z.t) list ->
  ?input_assets:(Cabol_kernel.Types.Pub_key_hash.t * string * string * Z.t) list ->
  ?mint:(string * string * Z.t) list ->
  string -> (t, error) result

val relation_name : relation_kind -> string

(** Rebuild every external table from its ordered raw origins and compare it
    with the supplied analysis.  This is the fail-closed seam used before
    Reference execution. *)
val validate_external_tables : t -> (unit, error) result

val explain : t -> string
val format_error : error -> string
val string_of_error : error -> string

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type comparison_check = {
  left : Z.t;
  right : Z.t;
  operator : Syntax.comparison_operator;
  goal_span : Syntax.span;
  comparison_span : Syntax.span;
  source_index : int;
  passed : bool;
}

(* M-L (gap-closure 2026-10-03): observed evidence of one executed integer
   arithmetic evaluation goal. Unlike a comparison, an arithmetic goal never
   "fails": either it computes the result and binds it (this record), or the
   execution errors fail-closed (division/modulo by zero → CLOG-E2918), so
   there is no [passed] flag. *)
type arithmetic_check = {
  operator : Syntax.arithmetic_operator;
  left : Z.t;
  right : Z.t;
  result : Z.t;
  result_name : string;
  goal_span : Syntax.span;
  arithmetic_span : Syntax.span;
  source_index : int;
}

type proof =
  | Source_fact of { predicate : string; row_id : string; span : Syntax.span }
  | External_signatory of { row_id : string; fixture_index : Z.t }
  | External_typed of {
      relation : string;
      row_id : string;
      fixture_index : Z.t;
    }
  | Negative_absence of {
      predicate : string;
      grounded_tuple : Fact_catalog.tuple;
      source_index : int;
      scheduled_index : int;
      goal_span : Syntax.span;
      finite_bound : Z.t;
      caller_stratum : int;
      callee_stratum : int;
      inspected_row_ids : string list;
    }
  | Rule_application of {
      predicate : string;
      rule_span : Syntax.span;
      goals : goal_witness list;
    }
  (* V-L (gap-closure 2026-10-03): provenance of a computed summed-asset
     row. The row is not fixture-materialized; it is derived at call time
     by summing the enumeration table over the ground key, so its
     provenance names the summing relation, the enumeration it walked, the
     key, and the total. *)
  | Computed_sum of {
      relation : string;
      enumeration : string;
      key : Fact_catalog.tuple;
      total : Z.t;
    }
  (* T-L (gap-closure 2026-10-03): provenance of a computed strict
     upper-bound fence solution. The fence holds for ground bound [t]
     exactly when the interval's captured finite upper bound [u] satisfies
     [u < t] (strictly before t). A solution exists only in that case, so
     [upper] is always finite here; the infinite corner produces no row
     and no proof at all (fail-closed). *)
  | Validity_strict_before of { relation : string; bound : Z.t; upper : Z.t }

and goal_witness = {
  scheduled_index : int;
  source_index : int;
  goal_span : Syntax.span;
  predicate : string;
  row_id : string;
  proof : proof;
  count_observation : aggregate_check option;
  comparison_observation : comparison_check option;
  arithmetic_observation : arithmetic_check option;
}

and count_match = {
  matched_row_id : string;
  matched_proof : proof;
}

and aggregate_check = {
  operation : Planner.aggregate_operation;
  relation : string;
  key : Fact_catalog.tuple;
  result_name : string;
  count : Z.t;
  result : Z.t;
  match_count : Z.t;
  multiplicity : Checked.multiplicity;
  finite_bound : Z.t;
  aggregate_source_index : int;
  aggregate_span : Syntax.span;
  matched : count_match list;
  yielded_solutions : Z.t;
  passed : bool;
}

type row = {
  id : string;
  predicate : string;
  values : Fact_catalog.tuple;
  proof : proof;
  discarded_derivations : proof list;
}

type relation = {
  declaration : Checked.declaration;
  rows : row list;
  (* V-L: a computed relation carries no extensional rows; its solutions
     are derived at call time from the named enumeration relation.
     [Computed_sum_assets enumeration] yields exactly one det solution per
     ground key: the sum of that enumeration's quantities for the key, with
     absent assets totaling zero (fail-closed law: the enumeration table
     itself was fail-closed materialized). *)
  computed : computed_semantics option;
}

and computed_semantics =
  | Computed_sum_assets of string
  (* T-L: the strict upper-bound fence carries the interval's effective
     upper bound captured at build time: [None] is the infinite upper
     bound — the fence is FALSE for every bound (fail-closed, never
     wall-clock, never a sentinel); [Some u] is the finite closed bound
     "valid through u", and the fence holds exactly for ground bound
     [t] with [u < t]. *)
  | Computed_validity_strict_before of Z.t option

type semantic_status = Supported | Deferred

type limitations = {
  extensional_tables : semantic_status;
  positive_rule_execution : semantic_status;
  source_query_execution : semantic_status;
  negation : semantic_status;
  recursion : semantic_status;
  compound_terms : semantic_status;
  call_determinism : semantic_status;
  aggregates : semantic_status;
  script_context_decoding : semantic_status;
  residual_uplc_lowering : semantic_status;
  (* Mirrored from Cardano_relations.limitations: both sides now treat
     duplicate identical outputs as one entry (the reference model
     materializes tx_output with SET semantics; since the S1 ABI migration
     the shared on-chain residual paid-value walk deduplicates
     byte-identical outputs via a PEqualsData seen-list), so the status is
     Supported. Carried here so the CLI plan JSON (the only consumer-facing
     view of the reference model) reports it. *)
  tx_output_residual_sum_multiplicity : semantic_status;
}

type call_check = {
  predicate : string;
  determinism : Checked.determinism;
  goal_span : Syntax.span;
  inputs : Fact_catalog.tuple;
  match_count : Z.t;
  passed : bool;
}

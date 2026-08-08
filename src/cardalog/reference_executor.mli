(** C4b reference tables, provenance, scheduled Set rules, and observed calls. *)

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

type proof =
  | Source_fact of { predicate : string; row_id : string; span : Syntax.span }
  | External_signatory of { row_id : string; fixture_index : Z.t }
  | Rule_application of {
      predicate : string;
      rule_span : Syntax.span;
      goals : goal_witness list;
    }

and goal_witness = {
  scheduled_index : int;
  source_index : int;
  goal_span : Syntax.span;
  predicate : string;
  row_id : string;
  proof : proof;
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
}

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
}

(** Observed-call determinism evidence gathered by post-fixpoint replay over
    the completed stable tables. [determinism] is the declared mode; [passed]
    records whether [match_count] satisfies it
    ([Det]=exactly 1, [Semidet]≤1, [Multi]≥1, [Nondet]=any). This validates
    determinism only for concrete calls actually observed in this executed
    positive subset; predicates/call keys never observed and general Mercury
    totality remain explicitly [Deferred]. *)
type call_check = {
  predicate : string;
  determinism : Checked.determinism;
  goal_span : Syntax.span;
  inputs : Fact_catalog.tuple;
  match_count : Z.t;
  passed : bool;
}

type t = {
  analysis : Planner.t;
  cardano_analysis : Cardano_relations.t;
  relations : relation list;
  call_checks : call_check list;
  limitations : limitations;
}

val execute : Cardano_relations.t -> (t, error) result

val lookup_by_inputs :
  t -> predicate:string -> inputs:Fact_catalog.value list -> (row list, error) result

val explain : t -> string
val format_error : error -> string
val string_of_error : error -> string

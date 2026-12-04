type polarity =
  | Positive
  | Negative

type dependency = {
  caller : string;
  callee : string;
  polarity : polarity;
  goal_span : Syntax.span;
}

type recursion =
  | Acyclic
  | Positive_recursion_deferred

type finite_bound = {
  predicate : string;
  maximum : Z.t;
}

type aggregate_operation =
  | Count
  | Sum of {
      value_name : string;
      value_selector : Checked.term;
      value_span : Syntax.span;
      value_target_span : Syntax.span;
      value_column : int;
      value_type : Checked.typ;
    }

type aggregate_evidence = {
  operation : aggregate_operation;
  aggregate_span : Syntax.span;
  target_span : Syntax.span;
  result_span : Syntax.span;
  counted_relation : string;
  counted_declaration : Checked.declaration;
  multiplicity : Checked.multiplicity;
  finite_bound : Z.t;
  predicate_plan_identity : string;
  predicate_plan_name : string;
  predicate_plan_declaration_span : Syntax.span;
  predicate_plan_scc_id : int;
  predicate_plan_stratum : int;
  result_name : string;
  result_type : Checked.typ;
}

type comparison_evidence = {
  comparison_span : Syntax.span;
  left_span : Syntax.span;
  operator_span : Syntax.span;
  right_span : Syntax.span;
  operator : Syntax.comparison_operator;
  left : Checked.term;
  right : Checked.term;
  left_type : Checked.typ;
  right_type : Checked.typ;
}

(* M-L (gap-closure 2026-10-03): planner certification for a scheduled
   arithmetic evaluation goal. Mirrors [comparison_evidence]: located spans
   for the whole goal and each sub-term, the operator, the checked operand
   terms with their certified Integer types, and the fresh result variable
   the goal binds (by name, so the scheduler can extend the binding state). *)
type arithmetic_evidence = {
  arithmetic_span : Syntax.span;
  left_span : Syntax.span;
  operator_span : Syntax.span;
  right_span : Syntax.span;
  result_span : Syntax.span;
  operator : Syntax.arithmetic_operator;
  left : Checked.term;
  right : Checked.term;
  result : Checked.term;
  left_type : Checked.typ;
  right_type : Checked.typ;
  result_type : Checked.typ;
  result_name : string;
}

type scheduled_goal = {
  source_index : int;
  goal : Checked.goal;
  binding_before : Checked.binding_state;
  binding_after : Checked.binding_state;
  aggregate_evidence : aggregate_evidence option;
  comparison_evidence : comparison_evidence option;
  arithmetic_evidence : arithmetic_evidence option;
}

type rule_plan = {
  span : Syntax.span;
  head : Checked.atom;
  goals : scheduled_goal list;
}

type scc = {
  id : int;
  members : string list;
  stratum : int;
}

type predicate_plan = {
  name : string;
  determinism : Checked.determinism;
  multiplicity : Checked.multiplicity;
  source_occurrence_count : Z.t;
  admitted_count : Z.t;
  scc_id : int;
  stratum : int;
  finite_bound : Z.t;
  recursion : recursion;
  declaration_span : Syntax.span;
}

type semantic_status =
  | Supported
  | Deferred

type semantic_limitations = {
  relation_multiplicity : semantic_status;
  rule_solution_multiplicity : semantic_status;
  stable_row_identity : semantic_status;
  source_fact_row_identity : semantic_status;
  transaction_ledger_row_identity : semantic_status;
  duplicate_derivation_analysis : semantic_status;
}

type t = {
  catalog : Fact_catalog.t;
  predicates : predicate_plan list;
  dependencies : dependency list;
  sccs : scc list;
  rules : rule_plan list;
  limitations : semantic_limitations;
}

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

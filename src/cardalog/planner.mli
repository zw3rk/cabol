(** C3c finite analysis planner for the typed CardaLog IR.

    The normal source pipeline is Syntax.parse -> declarative Checked ->
    Planner. The planner also accepts [Checked.program] values directly for
    lower-level callers and hardening tests. It performs no lowering,
    evaluation, recursion execution, or validator decision-making. Neutral
    declarative rule snapshots are non-authoritative and only valid as input
    to Planner scheduling; callers must use the scheduled-goal bindings in
    [rule_plan.goals]. *)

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

(** M-L (gap-closure 2026-10-03): certification record of a scheduled
    [mul]/[div]/[mod] evaluation goal — located spans, the operator, the
    checked Integer operand terms, and the fresh Integer result variable the
    goal binds. *)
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

(** [plan ~bounds program] validates the supplied finite cardinalities and
    computes a deterministic graph, stratification, and mode-safe rule plan.
    Among independently runnable goals, the earliest original source index
    wins the scheduler tie-break.

    [computed_relations] (T-L, gap-closure 2026-10-03 round-2 review F2)
    names relations whose rows are derived at call time rather than
    materialized; a negated goal over such a relation has no inspectable
    absence and is refused at scheduling (fail-closed), mirroring the
    existing "negative goal has an out argument" refusal. *)
val plan :
  ?computed_relations:string list ->
  bounds:finite_bound list -> Checked.program -> (t, error) result

(** [schedule_single_rule program rule] resolves declarations from [program]
    and runs the existing generic scheduler for one non-aggregate rule.  It
    is the shared mode/safety seam for narrow route admission; callers should
    reject aggregate and comparison markers before using it. *)
val schedule_single_rule :
  Checked.program -> Checked.rule -> (rule_plan, error) result

val plan_source :
  ?filename:string ->
  bounds:finite_bound list ->
  string ->
  (t, error) result

(** [analyze] is [plan] under another name (lower-level callers and
    hardening tests); it carries the same [computed_relations] refusal. *)
val analyze :
  ?computed_relations:string list ->
  bounds:finite_bound list -> Checked.program -> (t, error) result

(** Classify positive recursion from the dependency SCCs without requiring
    finite bounds or admitted-cardinality checks. *)
val positive_recursion_predicates :
  Checked.program -> ((string * Syntax.span) list, error) result

val format_error : error -> string
val string_of_error : error -> string

(** Render only analysis facts. The output explicitly records C3c's
    extensional catalog and the remaining multiplicity/identity limitations. *)
val explain : t -> string

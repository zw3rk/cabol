(** C3b finite analysis planner for the typed CardaLog IR.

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

type scheduled_goal = {
  source_index : int;
  goal : Checked.goal;
  binding_before : Checked.binding_state;
  binding_after : Checked.binding_state;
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
  scc_id : int;
  stratum : int;
  finite_bound : Z.t;
  recursion : recursion;
  declaration_span : Syntax.span;
}

type semantic_status =
  | Deferred

type semantic_limitations = {
  relation_multiplicity : semantic_status;
  stable_row_identity : semantic_status;
  duplicate_derivation_analysis : semantic_status;
}

type t = {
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
    wins the scheduler tie-break. *)
val plan :
  bounds:finite_bound list -> Checked.program -> (t, error) result

val plan_source :
  ?filename:string ->
  bounds:finite_bound list ->
  string ->
  (t, error) result

val analyze :
  bounds:finite_bound list -> Checked.program -> (t, error) result

val format_error : error -> string
val string_of_error : error -> string

(** Render only analysis facts. The output explicitly records C3b's deferred
    recursion and semantic multiplicity/identity conclusions. *)
val explain : t -> string

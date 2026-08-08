(** C3a finite analysis planner for the typed CardaLog IR.

    The planner consumes [Checked.program] values only. It performs no parsing,
    lowering, evaluation, recursion execution, or validator decision-making.
    In particular, it does not weaken the source-order checks performed by
    [Checked.check_program]. A test or later frontend may transform a located
    checked body in memory to exercise the planner's declarative scheduling. *)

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
    computes a deterministic graph, stratification, and mode-safe rule plan. *)
val plan :
  bounds:finite_bound list -> Checked.program -> (t, error) result

val analyze :
  bounds:finite_bound list -> Checked.program -> (t, error) result

val format_error : error -> string
val string_of_error : error -> string

(** Render only analysis facts. The output explicitly records C3a's deferred
    recursion and semantic multiplicity/identity conclusions. *)
val explain : t -> string

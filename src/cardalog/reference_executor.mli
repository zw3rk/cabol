(** C4e planner-certified terminal Count/Sum, typed Integer [>=]/[<=], and
    finite ground negation-as-failure over completed lower strata in C4b
    reference tables. M-L (gap-closure 2026-10-03) adds planner-certified
    integer [mul]/[div]/[mod] evaluation goals: ground operands, a fresh
    Integer result, truncating division, dividend-sign remainder, and a
    fail-closed located rejection (CLOG-E2918) on a zero divisor at runtime.
    Residual UPLC lowering and mixed aggregate/negation execution remain
    deferred. *)

include module type of Reference_types

type t = {
  analysis : Planner.t;
  cardano_analysis : Cardano_relations.t;
  relations : relation list;
  call_checks : call_check list;
  aggregate_checks : aggregate_check list;
  comparison_checks : comparison_check list;
  arithmetic_checks : arithmetic_check list;
  limitations : limitations;
}

val execute : Cardano_relations.t -> (t, error) result

val lookup_by_inputs :
  t -> predicate:string -> inputs:Fact_catalog.value list -> (row list, error) result

val explain : t -> string
val format_error : error -> string
val string_of_error : error -> string

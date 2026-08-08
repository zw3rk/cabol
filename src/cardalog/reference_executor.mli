(** C4d planner-certified terminal Count execution over C4b reference tables. *)

include module type of Reference_types

type t = {
  analysis : Planner.t;
  cardano_analysis : Cardano_relations.t;
  relations : relation list;
  call_checks : call_check list;
  aggregate_checks : aggregate_check list;
  limitations : limitations;
}

val execute : Cardano_relations.t -> (t, error) result

val lookup_by_inputs :
  t -> predicate:string -> inputs:Fact_catalog.value list -> (row list, error) result

val explain : t -> string
val format_error : error -> string
val string_of_error : error -> string

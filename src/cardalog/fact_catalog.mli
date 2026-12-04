(** Pure finite catalog of extensional, ground CardaLog facts.

    This module does not execute rules. Row identity is location-bound and
    stable only within the source facts used to build one catalog. *)

type value =
  | Integer of Z.t
  | String of string
  | Named of {
      type_name : string;
      atom : string;
    }

type tuple = value list

type admitted_row = {
  id : string;
  predicate : string;
  values : tuple;
  span : Syntax.span;
}

type deduplication = {
  predicate : string;
  values : tuple;
  duplicate_span : Syntax.span;
  duplicate_row_id : string;
  retained_row_id : string;
}

type predicate_catalog = {
  predicate : string;
  multiplicity : Checked.multiplicity;
  source_occurrence_count : Z.t;
  admitted_count : Z.t;
  admitted_rows : admitted_row list;
  deduplications : deduplication list;
}

type t = {
  predicates : predicate_catalog list;
}

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

val build : Checked.program -> (t, error) result
val string_of_value : value -> string
val string_of_tuple : tuple -> string
val multiplicity_name : Checked.multiplicity -> string
val format_error : error -> string
val string_of_error : error -> string

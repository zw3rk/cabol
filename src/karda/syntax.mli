(** Located, additive canonical Karda expression syntax.

    This module is deliberately not connected to [Surface.compile_auto] or
    the command-line frontend. *)

type position = {
  line : int;
  column : int;
}

type span = {
  start_pos : position;
  end_pos : position;
}
(** Span endpoints use one-based, half-open positions: [start_pos] points at
    the first character and [end_pos] points immediately after the last one. *)

type 'a located = {
  node : 'a;
  span : span;
}

type reduction =
  | Sum

type expr =
  | String_literal of string
  | Integer_literal of Z.t
  | Projection of string list
  | Membership of expr located * expr located
  | Reduction of reduction * expr located
  | Lookup of expr located * expr located * expr located option

type binding = {
  name : string located;
  value : expr located;
}

type program = binding located list

type parse_error = {
  span : span;
  message : string;
}

val parse : string -> (program, parse_error) result
val pretty : program -> string
val string_of_position : position -> string
val string_of_span : span -> string
val string_of_parse_error : parse_error -> string

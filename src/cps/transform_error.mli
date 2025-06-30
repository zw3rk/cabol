(** CPS transformation errors *)

type t =
  | EmptyQualifierList
  | InvalidGobackStatement of string
  | InvalidEvaluateTrueValue
  | UnsupportedPattern of string
  | UnsupportedInspectTarget of string
  | FieldNotFound of string
  | UndefinedCondition of string * string
  | InvalidCallUsage of string

exception Error of t

val to_string : t -> string

val raise : t -> 'a
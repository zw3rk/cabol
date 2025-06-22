(** Code generation errors *)

type t =
  | UnboundVariable of string
  | UnboundContinuation of string
  | UnknownBuiltin of string
  | InvalidPrimitiveArgs of { op : string; expected : int; got : int }
  | UnsupportedPrimitive of string
  | UnimplementedFeature of string
  | InvalidFieldAccess of { field : string; record : string option }

exception Error of t

val to_string : t -> string

val raise : t -> 'a
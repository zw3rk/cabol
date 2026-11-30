(** PasCard general-purpose non-goal classifier (OX-E11). *)

module S = Surface_ast

type hit = {
  code : string;
  message : string;
  span : S.span;
}

val pointer : string
val file_of : string
val object_class : string
val exception_raise : string
val unrestricted_recursion : string

val detect : filename:string -> string -> hit option

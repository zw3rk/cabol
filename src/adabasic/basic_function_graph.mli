(** Private call-graph traversal for checked AdaBasic functions. *)

type call_edge = {
  callee : string;
  span : Syntax.span;
}

val first_recursive_edge :
  Basic_core.function_definition list -> call_edge option

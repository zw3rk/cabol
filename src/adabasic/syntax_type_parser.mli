(** Focused parser for canonical top-level TYPE declarations. *)

val parse :
  Syntax.logical_line array ->
  int ->
  (Syntax_ast.type_declaration * int, Syntax.error) result

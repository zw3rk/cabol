(** Parser for the canonical typed, pure-function declaration form. *)

type expression_parser =
  fallback:Syntax.span ->
  Syntax.token list ->
  (Syntax_ast.expr, Syntax.error) result

val malformed : string
val invalid_body : string
val missing_return : string
val duplicate_return : string
val missing_end : string

val parse :
  Syntax.logical_line array ->
  index:int ->
  parse_expression:expression_parser ->
  (Syntax_ast.function_declaration * int, Syntax.error) result

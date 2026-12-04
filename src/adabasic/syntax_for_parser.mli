type parse_block =
  Syntax.logical_line array -> int ->
  (Syntax_ast.item list * int, Syntax.error) result

val parse :
  lines:Syntax.logical_line array ->
  index:int ->
  eof:Syntax.span ->
  parse_block:parse_block ->
  (Syntax_ast.statement * int, Syntax.error) result

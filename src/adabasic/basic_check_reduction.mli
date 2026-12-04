module String_set = Basic_check_function.String_set

type environment = Basic_core.binding Basic_check_function.String_map.t
type function_environment =
  Basic_core.function_signature Basic_check_function.String_map.t

type check_expr =
  environment -> String_set.t -> Syntax_ast.expr ->
  (Basic_core.expr, Syntax.error) result

type result = {
  statement : Basic_core.statement;
  assigned : String_set.t;
  next_id : int;
}

val check :
  check_expr:check_expr ->
  functions:function_environment ->
  environment:environment ->
  assigned:String_set.t ->
  next_id:int ->
  source:Syntax_ast.statement ->
  name:Syntax_ast.identifier ->
  iterable_source:Syntax_ast.expr ->
  body:Syntax_ast.block ->
  (result, Syntax.error) Stdlib.result

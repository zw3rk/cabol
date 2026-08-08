(** Private expression and literal parser used by the structured AdaBasic parser. *)

type error = Syntax.error

val parse_full_expression :
  fallback:Syntax.span -> Syntax.token list -> (Syntax_ast.expr, error) result

val parse_literal :
  fallback:Syntax.span -> Syntax.token list -> (Syntax_ast.literal * Syntax.span, error) result

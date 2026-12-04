(** Explicit compatibility interface for {!module:Desugar}. *)

val negate_comparison :
  Cabol_common.Ast.comparison_op -> Cabol_common.Ast.comparison_op
val desugar_condition :
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.condition Cabol_common.Ast.node
val desugar_negated :
  Cabol_common.Ast.condition Cabol_common.Ast.node ->
  Cabol_common.Ast.condition Cabol_common.Ast.node
val desugar_value_or_condition :
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node ->
  Cabol_common.Ast.value_or_condition Cabol_common.Ast.node
val desugar_stmt :
  Cabol_common.Ast.statement Cabol_common.Ast.node ->
  Cabol_common.Ast.statement Cabol_common.Ast.node
val desugar_perform :
  Cabol_common.Ast.perform_stmt -> Cabol_common.Ast.perform_stmt
val desugar_program : Cabol_common.Ast.program -> Cabol_common.Ast.program

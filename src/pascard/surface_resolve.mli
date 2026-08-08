(** Pure resolver and type checker for [Surface_ast]. *)

val resolve :
  Surface_ast.program -> (Pascore.program, Surface_ast.diagnostic list) result

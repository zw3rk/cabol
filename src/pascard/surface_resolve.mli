(** Pure resolver and type checker for [Surface_ast]. *)

val resolve :
  Surface_ast.program -> (Pascore.program, Surface_ast.diagnostic list) result

val resolve_v2 :
  Surface_ast.v2_program ->
  (Pascore.v2_program, Surface_ast.diagnostic list) result

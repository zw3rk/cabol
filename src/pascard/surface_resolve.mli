(** Pure resolver and type checker for [Surface_ast]. *)

val resolve :
  Surface_ast.program -> (Pascore.program, Surface_ast.diagnostic list) result

val resolve_v2 :
  Surface_ast.v2_program ->
  (Pascore.v2_program, Surface_ast.diagnostic list) result

(** Additive entry: carry exact aggregate [set(...)] spans into
    [Pascore.set_value.span]. Existing [resolve_v2] remains source-compatible
    and falls back to the constant declaration span. *)
val resolve_v2_with_set_expr_spans :
  set_expr_spans:(string * Surface_ast.span) list ->
  Surface_ast.v2_program ->
  (Pascore.v2_program, Surface_ast.diagnostic list) result

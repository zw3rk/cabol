(** Pure resolver and type checker for [Surface_ast]. *)

val resolve :
  Surface_ast.program -> (Pascore.program, Surface_ast.diagnostic list) result

(** [resolve_v2] returns the typed program with its located teaching-atom
    warnings (P1 diagnostics lane, 2026-11-03): unbound non-hex identifiers
    that bake as UTF-8 teaching atoms ([PASC-P5-W001], naming PAS-08).
    Warnings never block: they travel with [Ok] and the caller surfaces
    them as [Warning] diagnostics alongside a successful outcome. *)
val resolve_v2 :
  Surface_ast.v2_program ->
  ( (Pascore.v2_program * Surface_ast.diagnostic list),
    Surface_ast.diagnostic list )
  result

(** Additive entry: carry exact aggregate [set(...)] spans into
    [Pascore.set_value.span]. Existing [resolve_v2] remains source-compatible
    and falls back to the constant declaration span. *)
val resolve_v2_with_set_expr_spans :
  set_expr_spans:(string * Surface_ast.span) list ->
  Surface_ast.v2_program ->
  ( (Pascore.v2_program * Surface_ast.diagnostic list),
    Surface_ast.diagnostic list )
  result

(** CBL-77/CBL-84 reference pre-pass over every PROCEDURE DIVISION
    statement, in source order. [decls] is the
    [Transform_context.cbl77_collect_decls] snapshot. Raises
    [Transform_error.Error] ([AmbiguousName] / CBL-84 [StringRule]). *)
val check_program :
  decls:Transform_context.cbl77_decl list -> Cabol_common.Ast.program -> unit

(** CBL-57: refuse the first procedure write to LINKAGE storage
    (Cardano target only; the caller gates). Raises
    [Transform_error.Error LinkageWrite]. *)
val check_linkage_writes :
  decls:Transform_context.cbl77_decl list -> Cabol_common.Ast.program -> unit

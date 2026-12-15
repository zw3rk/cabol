(** Last-resort code sharing for O3 scripts at or above 16 KiB. *)
val shrink :
  fits:(Uplc_ast.term -> bool) -> ?threshold:int -> Uplc_ast.term -> Uplc_ast.term

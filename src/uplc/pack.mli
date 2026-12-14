(** Pack exact, saturated applications and independent named bindings,
    then shorten expensive de Bruijn references in the resulting scopes.
    Refuses an unencodable term or a larger Flat program. [fits] enforces
    the backend nesting limit before committing each complete candidate. *)
val run : fits:(Uplc_ast.term -> bool) -> Uplc_ast.term -> Uplc_ast.term

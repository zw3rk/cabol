(** Parse the ISO C surface after phase-2 line splicing, object macros and
    includes. Pragmas retain their active, macro-expanded payloads. *)
val parse :
  filename:string -> ?include_dirs:string list -> string ->
  (Uplc_c_ast.program, Cabol_backend.Diagnostic.t) result

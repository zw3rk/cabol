(** AdaBasic parser: source text to [Basic_ast.contract]. The first
    syntax error is returned as a located [ABAS-E21xx] diagnostic. *)

val parse :
  filename:string ->
  string ->
  (Basic_ast.contract, Cabol_backend.Diagnostic.t list) result

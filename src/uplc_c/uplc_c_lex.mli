type kind = Id of string | Integer of Z.t | Float of float | Str of string | Symbol of string | Eof
type token = { kind : kind; at : Uplc_c_ast.Loc.t }
val lex : Uplc_c_preprocess.source ->
  (token array, Cabol_backend.Diagnostic.t) result

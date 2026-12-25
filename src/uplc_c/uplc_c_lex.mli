type int_base = Dec | Hex | Oct | Bin
type int_suffix = No_suffix | U_suffix | L_suffix | UL_suffix | LL_suffix | ULL_suffix
type kind = Id of string | Integer of Z.t * int_base * int_suffix | Float of float | Str of string | Symbol of string | Eof
type token = { kind : kind; at : Uplc_c_ast.Loc.t }
val lex : Uplc_c_preprocess.source ->
  (token array, Cabol_backend.Diagnostic.t) result

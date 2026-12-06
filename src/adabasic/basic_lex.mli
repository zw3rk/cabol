(** AdaBasic lexer (see [basic_lex.ml] for the lexical rules and the
    paradigm guardrail it enforces). *)

type tok =
  | Ident of string
  | Int of Z.t
  | Str of string
  | Sym of string
  | Newline
  | Eof

type token = { tok : tok; loc : Cabol_backend.Diagnostic.loc }

val language_id : string

(** Located parser-origin error. *)
val error :
  code:string -> message:string -> Cabol_backend.Diagnostic.loc ->
  Cabol_backend.Diagnostic.t

(** Tokenise a source. Fails with [ABAS-E2101]/[E2102] (lexical) and the
    guardrail refusals [ABAS-E2301] (LINQ/SQL words), [E2302]
    ([GOTO]/[GOSUB]) and [E2303] (bare [SELECT]). *)
val tokenize :
  filename:string -> string -> (token array, Cabol_backend.Diagnostic.t list) result

(** Recursive-descent parser for the AdaBasic surface forms.

    [parse] performs lexical analysis and parsing in one invocation.
    [parse_lines] is useful to callers that already have [Syntax.lex] output.

    [PROGRAM] and the compact A2 [CONTRACT] form retain the legacy,
    file-wide A2 validation, including forward references.

    Canonical [CONTRACT]/[TARGET]/[VALIDATOR] input is parsed into located
    structure and parameters, then delegates scoped type, name, and definite-
    assignment authority to [Basic_check].  The parser locates syntax; it does
    not type-check source itself.

    Canonical input requires strict [END VALIDATOR] and [END CONTRACT]
    terminators.  [PROGRAM] is typed-core single-validator sugar for the
    canonical form. *)

type error = Syntax.error

val malformed : string

val parse :
  filename:string -> string ->
  (Syntax_ast.program, error) result

val parse_lines :
  filename:string -> Syntax.logical_line list ->
  (Syntax_ast.program, error) result

val error_to_string : error -> string

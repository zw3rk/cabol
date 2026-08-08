(** Recursive-descent parser for the located structured AdaBasic subset.

    [parse] performs lexical analysis and parsing in one invocation.
    [parse_lines] is useful to callers that already have [Syntax.lex] output.

    Semantic validation is a deterministic per-parse two-pass analysis over
    the complete parsed tree, with a fresh map local to each [parse] call:

    {ul
    {- Pass 1 ([collect_items]) recursively gathers every DIM/LET/CONST
       declaration from all nested IF/SELECT branches into a single
       ASCII-lowercased map, rejecting the later duplicate at its own name
       span as [ABAS-E2102].}
    {- Pass 2 ([validate_items]) checks every LET/CONST initializer, REQUIRE
       condition, IF condition, and SELECT scrutinee identifier against that
       complete map, reporting [ABAS-E2103] at the offending identifier span.}}

    Because pass 1 collects the whole file before pass 2 resolves references,
    forward references are accepted (a REQUIRE may name a LET declared later
    in the source). Type names are never treated as value references. *)

type error = Syntax.error

val parse :
  filename:string -> string ->
  (Syntax_ast.program, error) result

val parse_lines :
  filename:string -> Syntax.logical_line list ->
  (Syntax_ast.program, error) result

val error_to_string : error -> string

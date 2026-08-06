(** Minimal line-oriented PasCard surface (C01 step 5).

    Keywords are case-insensitive. Blank lines and [#] comments are skipped.
    First non-empty line must be [program <Name>]. Optional [params <id>...]
    (default [["ctx"]]). Exactly one body statement for v1:

    {ul
     {- [accept]}
     {- [reject <message...>]}
     {- [require-eq <int> <int>]}
     {- [require-lt <int> <int>]}
     {- [require-true] / [require-false]}
     {- [if-true-accept]}
     {- [lovelace-leq <need> <have>]}}

    Not the dossier Pascal-like surface — just enough for golden smoke. *)

val of_string : string -> (Ast.program, string) result
(** Parse source text into a host [Ast.program]. *)

val of_file : string -> (Ast.program, string) result
(** Read [path] and parse; I/O failure → [Error]. *)

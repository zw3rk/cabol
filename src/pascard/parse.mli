(** Minimal line-oriented PasCard surface (C01 step 5+).

    Keywords are case-insensitive. Blank lines and [#] comments are skipped.
    First non-empty line must be [program <Name>]. Optional headers (any
    order, each at most once):

    {ul
     {- [params <id>...] — default [["ctx"]]}
     {- [purpose spending|minting|rewarding|certifying|voting|proposing]
        — default [None] (compile treats as [Spending])}}

    Body: one or more statement lines, right-folded into [Seq]:

    {ul
     {- [accept]}
     {- [reject <message...>]}
     {- [require-eq <int> <int>]}
     {- [require-lt <int> <int>]}
     {- [require-true] / [require-false]}
     {- [if-true-accept]}
     {- [lovelace-leq <need> <have>]}
     {- [require-value-leq <need_lovelace> <have_lovelace>] — simple form
        (empty asset lists → multi-asset [RequireValueLeq])}}

    Parse leaves [spending_view = None]; attach via
    [with_default_spending_view] after parse.

    Example multi-require program:

    {[
      program Foo
      params ctx
      require-eq 1 1
      require-lt 0 1
      accept
    ]}

    Not the dossier Pascal-like surface — just enough for golden smoke. *)

val of_string : string -> (Ast.program, string) result
(** Parse source text into a host [Ast.program]. *)

val of_file : string -> (Ast.program, string) result
(** Read [path] and parse; I/O failure → [Error]. *)

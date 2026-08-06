(** Minimal line-oriented PasCard surface (C01 step 5+).

    Keywords are case-insensitive. Blank lines and [#] comments are skipped.
    First non-empty line must be [program <Name>]. Optional headers (any
    order, each at most once):

    {ul
     {- [params <id>...] — default [["ctx"]]}
     {- [purpose spending|minting|rewarding|certifying|voting|proposing]
        — default [None] (compile treats as [Spending])}
     {- [redeemer unit|true|false|<int>|opaque] — host tag metadata
        (not Plutus Data; not in CPS); default [None]}}

    Body: one or more statement lines. [let <id> = <int>] binders wrap the
    remainder as [Ast.Let]; other lines right-fold into [Seq]:

    {ul
     {- [let <id> = <int>] — desugars to [Let (id, Int n, <rest>)]}
     {- [accept]}
     {- [reject <message...>]}
     {- [require-eq <int|id> <int|id>] — both int → host-fold; any id →
        residual CPS [PEq] (id must be param or [let]-bound)}
     {- [require-lt <int> <int>]}
     {- [require-true] / [require-false]}
     {- [if-true-accept]}
     {- [lovelace-leq <need> <have>]}
     {- [require-value-leq <need_lovelace> <have_lovelace>] — simple form
        (empty asset lists → multi-asset [RequireValueLeq])}}

    Parse leaves [spending_view = None]; attach via
    [with_default_spending_view] after parse. [redeemer] is set only when
    a [redeemer …] header is present.

    Example multi-require program:

    {[
      program Foo
      params ctx
      redeemer unit
      let x = 1
      require-eq x 1
      require-lt 0 1
      accept
    ]}

    Not the dossier Pascal-like surface — just enough for golden smoke. *)

val of_string : string -> (Ast.program, string) result
(** Parse source text into a host [Ast.program]. *)

val of_file : string -> (Ast.program, string) result
(** Read [path] and parse; I/O failure → [Error]. *)

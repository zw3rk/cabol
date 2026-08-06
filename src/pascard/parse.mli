(** PasCard line-oriented surface (PASC-0 progressive grammar).

    Keywords are case-insensitive. Blank lines and [#] comments are skipped.
    Errors include [line N:] when a physical line is known.

    First non-empty line must be [program <Name>]. Optional headers (any
    order, each at most once):

    {ul
     {- [params <id>...] — default [["ctx"]]}
     {- [purpose spending|minting|rewarding|certifying|voting|proposing]
        — default [None] (compile treats as [Spending])}
     {- [redeemer unit|true|false|<int>|opaque] — host tag metadata
        (not Plutus Data; not in CPS); default [None]}
     {- [schema Name Ver field:Type …] — optional PASC-1 schema header}}

    Body statements (single-line or multi-line blocks). [let <id> = <int>]
    binders wrap the remainder as [Ast.Let]; other lines right-fold into
    [Seq]:

    {ul
     {- [let <id> = <int>]}
     {- [accept] / [reject <message...>]}
     {- [require-eq|require-lt|require-le <int|id> <int|id>]}
     {- [require-true] / [require-false]}
     {- [if-true-accept] / [if-eq-accept a b] — single-line}
     {- multi-line [if-eq|if-lt|if-le a b] … [else] … [end-if]
        (desugars to [If])}
     {- multi-line [case scrut] [when pat] … [otherwise] … [end-case]
        (desugars to nested [If (Eq scrut pat, …)])}
     {- [lovelace-leq] / [require-value-leq]}}

    Example with case (C01 redeemer dispatch):

    {[
      program Vest
      params ctx
      redeemer 0
      case redeemer_tag
      when 0
        accept
      otherwise
        reject bad
      end-case
    ]}

    {b PASC-0 Menhir path:} primary parse uses ocamllex + Menhir
    ([Lexer]/[Parser]); recursive-descent ([Parse_rd]) is the fallback
    for residual edge cases and richer located diagnostics. *)

val of_string : string -> (Ast.program, string) result
(** Parse source text into a host [Ast.program] (Menhir primary). *)

val of_file : string -> (Ast.program, string) result
(** Read [path] and parse; I/O failure → [Error]. *)

val menhir_of_string : string -> (Ast.program, string) result
(** Menhir-only parse (no RD fallback). For parity tests. *)

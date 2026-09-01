(** Test-only PasCard line-oriented surface (PASC-0 progressive grammar).

    Keywords are case-insensitive. Blank lines and [#]/[//] line comments are
    skipped.
    Errors include [line N:] when a physical line is known.

    First non-empty line must be [program <Name>]. Optional headers (any
    order; [params]/[purpose]/[redeemer]/[schema] at most once;
    [type]/[bound] repeatable):

    {ul
     {- [params <id>...] — default [["ctx"]]}
     {- [purpose spending|minting|rewarding|certifying|voting|proposing]
        — default [None] (compile treats as [Spending])}
     {- [redeemer unit|true|false|<int>|opaque] — host tag metadata}
     {- [schema Name Ver field:Type …] — optional PASC-1 schema header}
     {- [type Name enum|variant Tag…] / [type Name record f:T …]}
     {- [bound Name MaxLen] — PASC-4 static collection bound}}

    Body statements. [let <id> = <expr>] binders wrap the remainder as
    [Ast.Let]; other lines right-fold into [Seq]. Requires may be chained
    with [and] on one line.

    {ul
     {- [let <id> = <int|id|true|false|add …|call …>]}
     {- [function] pure [= expr] or block [… end-function]; [call]}
     {- [accept] / [reject <message...>]}
     {- [require-eq|ne|lt|le|gt|ge <a> <b>]}
     {- [require-between <lo> <x> <hi>] — [lo ≤ x ≤ hi]}
     {- [require-true] / [require-false] / [require-schema-lock <hex>]}
     {- [require-len <bound> <n>] / [threshold <need> of <present>]}
     {- [list <bound> <int>…] — injects [<bound>_len] and [present]}
     {- [if-*-accept] single-line; multi-line [if-eq|ne|lt|le|gt|ge]
        … [else] … [end-if]}
     {- [case scrut] [when pat|Tag(bind)] … [otherwise] … [end-case]}
     {- [lovelace-leq] / [require-value-leq]}}

    Example (C01 teaching, residual fixture Vars after [with_sc_fixture]):

    {[
      program Vest
      params ctx
      purpose spending
      require-eq redeemer_tag 0 and require-lt 500 deadline_ms
        and require-le lovelace_need lovelace_have
      accept
    ]}

    {b PASC-0 Menhir path:} internal host parse uses ocamllex + Menhir
    ([Lexer]/[Parser]) for regression tests; the public CLI uses v2 Pascal
    via [Canonical_v2] instead. *)

val of_string : string -> (Ast.program, string) result
(** Parse source text into a host [Ast.program] (Menhir primary). *)

val of_file : string -> (Ast.program, string) result
(** Read [path] and parse; I/O failure → [Error]. *)

val menhir_of_string : string -> (Ast.program, string) result
(** Menhir-only parse (no RD fallback). For parity tests. *)

val line_number_from_loc : string -> int option
(** First "line N" location embedded in a parse-error message, if any.
    Consumed by [Smoke.compile_source] to decide whether a grammar failure
    or the residual scanner's complaint best matches the source and should
    own the reported diagnostic. *)

val desugar_cardano_bools : Ast.stmt -> Ast.stmt
(** Inline let-bound Cardano membership expressions and rewrite
    [if not SignedBy then reject] / [require (SignedBy)] to
    [Require_cardano] followed by [accept], so the residual compile
    route fires. Idempotent. *)

val parse_fc05_recovery :
  ?filename:string ->
  string ->
  (Pascore.program, Surface_bridge.error) result
(** Private FC05 recovery-vault admission (Wirth/Menhir then located
    surface). Not installed. Arbitrary v1/FC01/FC03 source is [Error]. *)

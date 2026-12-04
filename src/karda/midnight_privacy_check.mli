(** Resolve and check Karda Midnight privacy sources into the shared
    typed privacy boundary.

    The frontend owns lexing-adjacent parsing ({!Midnight_privacy_syntax}),
    ordinary typed-declaration resolution (ledger cells, byte constants,
    callback descriptors, entry arguments, entry-local witness/derived
    names — never board names, domains, or fixture text), and Karda-side
    admission laws. The shared value/effect laws (exact widths and
    policies, scalar bounds, definite assignment, taint and
    program-counter taint, rejecting-guard admission, read-after-write
    order, fallthrough) stay in [Cabol_midnight.Privacy_input.check],
    which every accepted contract passes through.

    Karda privacy laws enforced here:

    - target is the [imports:`MidnightV1] import; any other import parses
      but falls outside the subset;
    - ledger cells are [ledgerBoolean] (Boolean), [ledgerBytesN] (fixed
      bytes; width 64 is the zero-padded message cell, every other width
      is exact), and [ledgerUint64] (bounded unsigned with explicit init
      and picture-bound max). The status cell is Boolean like everywhere
      in the family: numerics never widen into Boolean positions;
    - [bytesN["..."]] constants are exact-width locals; [zeroBytesN[]]
      are zero-filled locals; [witnessCallback32[]] descriptors enroll
      the single pinned [GET-LOCAL-WITNESS] callback (any other callback
      width is refused, never learned); byte widths are parsed and
      bounded (1..1024) before any allocation, and oversized widths are
      refused with a located diagnostic;
    - [persistentHash] takes one or more byte-typed arguments of any
      typed byte domain and derives a [Bytes32] local; hashing never
      declassifies;
    - [disclosedWrite] is the only public-write form (a bare [write] is
      missing disclosure and is refused); publishing a raw
      fetch-introduced witness value is refused at this frontend even
      though disclosure itself is the boundary's explicit declassifier;
    - each lambda's [seq3] tail consumes exactly its bound disclosed
      writes once, in binding order, and returns unit; a bare
      [disclosedWrite] tail admits the single-write circuit;
    - entry parameters bind every lambda parameter exactly once by name:
      [ledgerParam] aliases a ledger cell (no new declaration, so the
      reference board keeps one post argument and zero clear arguments),
      [publicBoolean]/[publicBytesN] introduce public arguments;
      unsigned public arguments stay refused;
    - entry parameters and entry-local witness/derived names are
      lexically scoped per entry: each entry assigns fresh declaration
      IDs preserving the original name and declaration span, top-level
      constants and callback descriptors stay shared, and the same local
      spelling may appear in different entries with different types.
      The shared boundary disambiguates colliding non-ledger native
      names by ID. Every lambda is used by exactly one entry, and every
      entry is exported exactly once with an agreeing export symbol.
      Guards are rejecting [require]s only, so private control over
      public writes or early successful returns is inexpressible; the
      shared program-counter law remains the enforcement point.

    Diagnostic codes from this frontend start with [KARDA-MIDNIGHT-];
    diagnostics from the shared boundary keep their [MIDNIGHT-] codes. *)

type result =
  | Outside_subset
  | Invalid of Cabol_midnight.Privacy_input.diagnostic list
  | Checked of Cabol_midnight.Privacy_input.checked

val check : Midnight_privacy_syntax.program -> result

val claims_source : filename:string -> source:string -> bool
(** Lexical selector; delegates to {!Midnight_privacy_syntax.claims_source}. *)

val check_source :
  filename:string ->
  source:string ->
  (Cabol_midnight.Privacy_input.checked,
   Cabol_midnight.Checked_input.diagnostic list)
  Stdlib.result
(** Parse, resolve, and check one source unit directly into the typed
    privacy boundary, preserving exact source spans and declaration
    identities. Diagnostics surface in the common
    [Cabol_midnight.Checked_input.diagnostic] shape with faithfully
    converted spans. Parse failures, resolution failures, Karda admission
    refusals, and shared-boundary rejections all surface as [Error]
    diagnostics; sources outside the subset surface as one
    [KARDA-MIDNIGHT-OUTSIDE-SUBSET] diagnostic (never a silent
    fallback to another route). *)

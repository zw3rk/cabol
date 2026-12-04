(** Resolve and check CardaLog's approved Midnight privacy source form into
    the shared typed privacy boundary.

    The resolver reads ordinary typed declarations only: ledger cells,
    callback descriptors, per-entry locals, post-success requirements and
    ordered disclosed writes. Board names, hash domain contents, guard codes
    and public names are never admission rules; they appear only as carried
    values (hash bytes literals, requirement codes) or not at all.

    Admitted source subset (general, not fixture-bound):

    - [:- module(Name, [Entry/1, ...]).]: contract name and entry exports
      (every entry has arity 1: one ledger-bound Boolean status argument).
    - [:- use_module(midnight_zkir_v1).], [:- target(midnight_zkir_v1).]
    - [:- new_ledger(Cell, Type, Init).]: [boolean] cells init [true]/[false];
      [bytes<N>] cells (N >= 1) init [zero<N>] of matching width or a string
      literal within the cell policy. [bytes64] is the zero-right-padded
      message policy; every other [bytes<N>] is exact. Scalar/wider/map
      types are refused and stay on their own routes (no numeric widening).
    - [:- host_callback(Callback, 0, bytes32).]: the single zero-argument
      witness callback descriptor, reused across entries. The enrolled set
      itself is enforced by {!Cabol_midnight.Privacy_input}: declaring another
      identifier parses but fails admission there (circuits cannot
      self-enroll).
    - [:- predicate(E/1).], [:- argument(E/1, 1, boolean, in).],
      [:- determinism(E/1, semidet).], [:- ledger_argument(E/1, 1, Cell).]:
      the pure Boolean status guard per entry.
    - [:- entry_local(E/1, Local, Type, Source).]: per-entry locals in
      declaration order. [Source] is [public_input] (a public argument),
      [witness(Callback)] (a zero-argument fetch into fixed bytes), or
      [derived(persistent_hash(Domain, ...))] where every hash argument is a
      string literal of any bytes length, a bare earlier-declared local atom
      in the sanctioned spelling [persistent_hash("bboard:pk:", secret_key)],
      [local(Name)] or [ledger(Cell)]. A bare atom naming a ledger cell is
      refused (write [ledger(Cell)] explicitly) so a misspelled local cannot
      silently bind a cell; non-bytes locals are refused as hash arguments.
      Locals never cross entries; a derived source may only use
      earlier-declared locals of the same entry (use before assignment is
      refused).
    - [:- require_after_success(E/1, equal(A, B), "CODE").]: a rejecting
      Boolean guard checked after locals resolve and before ordered writes.
      Sides are [local(Name)], [ledger(Cell)] or [constant(Literal)]. The
      declared string is carried as the requirement code; a two-argument
      form without a code uses a generic code. Rejecting guards over
      witness-tainted values are admitted; the subset has no private
      branching or early return, so private control over public writes or
      the continuation is inexpressible here and remains refused by the
      shared boundary.
    - [:- write_after_success(E/1, Cell, Value, once, disclosed).]: explicit
      ordered disclosures in source order. [Value] is [constant(Literal)],
      [local(Name)] or [ledger(Cell)]. The fifth argument must be
      [disclosed]; a missing fifth argument is refused. Publishing a raw
      witness fetch ([local(Secret)] where [Secret] comes from [witness(...)])
      is refused by this frontend; hash-derived values are disclosed
      explicitly like any other tainted value. Duplicate writes to one cell
      with the same value collapse (set semantics); contradictory writes to
      one cell are refused.
    - Ground Boolean facts [entry(false).]/[entry(true).] per entry,
      order-independent. Failed relations use the generic relation-failure
      diagnostic; no predicate name supplies a board-specific code.

    Entry-scoped directives ([predicate], [argument], [determinism],
    [ledger_argument], [entry_local], [require_after_success],
    [write_after_success], [entry]) are ownership-validated before any
    per-entry filtering: an unknown entry name, a wrong-arity indicator or a
    malformed indicator is a refusal, so a misspelled guard or write can
    never be silently dropped. Fixed-bytes and [zero<N>] widths are validated
    before any allocation (bound 4096 bytes); oversized or malformed widths
    are located refusals.

    There is no fallback from this typed route to CABOL text or the legacy
    MIR: a claimed source that leaves the subset is an error. No new
    cryptography is introduced; hashing is the typed boundary's
    persistent-hash effect. *)

val check_source :
  filename:string ->
  source:string ->
  (Cabol_midnight.Privacy_input.checked,
   Cabol_midnight.Checked_input.diagnostic list)
  result
(** Parse, resolve and type-check a privacy source directly into
    {!Cabol_midnight.Privacy_input.check}. Spans are converted faithfully
    (1-based lines kept, 1-based columns shifted to the 0-based checked
    convention); declaration identities use frontend ["cardalog"] with
    deterministic ordinals (ledger cells in source order, then per-entry
    locals in declaration order per export, then entries). Boundary
    diagnostics are converted field-wise into checked-input diagnostics. *)

val claims_source : filename:string -> source:string -> bool
(** Lexical privacy grammar identification; see
    {!Midnight_privacy_syntax.claims_source}. *)

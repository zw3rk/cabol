(** Resolve and type-check CardaLog's approved C1/C2/C4/C5 public map form
    into the shared Midnight typed map boundary.

    The resolver accepts one or two initially empty
    [map(bytes32, uint64)] ledger cells and per-entry public inputs. Ordinary
    entries stage one disclosed insert or adjustment and a present read.
    C4 accepts a typed unequal-key rejection and lowers debit/credit to the
    shared [Transfer_disclosed] effect. C5 lowers an ordered two-cell
    debit/credit and target read to [Cross_cell_transfer_disclosed]. Contract,
    cell, entry, role and argument names are never admission rules; only
    directive/term structure is.

    Exports may be arity 1 (read-only), arity 2 (insert/adjust then read, or
    C5 transfer), or arity 3 (C4 transfer). C1/C2/C4 use one ledger; C5 uses
    exactly two ordered empty ledgers. C4 inputs are [(1, bytes32),
    (2, bytes32), (3, uint64)]; C5 inputs are [(1, bytes32), (2, uint64)].
    Every input has one matching [public_input] alias and is declared once.

    Ordinary entries stage one insert or adjustment. C4 stages a debit of
    argument 1, a credit of argument 2, and amount argument 3 on its sole
    map; its [require_after_success] guard must reject equal public keys.
    C5 debits argument 1 in cell 0 and credits that same key by argument 2 in
    cell 1. Both transfer forms return the appropriate target map read.
    Writes and reads use [once, disclosed] as applicable; exact duplicate
    effects collapse. Ordinary write directives precede reads textually,
    while transfer directive order does not define execution order. Transfer
    effects lower in their required order after validation.

    Every entry has one [entry(E, uint64)] result. Universal Horn facts are
    specialized at validated ground entry calls: exactly one
    alpha-equivalence class per export of empty-body facts with distinct named
    variables covering all [in] positions. Anonymous variables, constants,
    repeated variables, clause bodies, unexported predicates and missing
    facts are refused. The generic finite planner is never invoked and the
    Uint64 domain is never enumerated. There is no fallback from a claimed map
    source to Boolean, privacy or legacy admission. C3 composition selection
    uses actual [host_callback] or [entry_local] tokens. *)

val check_source :
  filename:string ->
  source:string ->
  (Cabol_midnight.Map_input.checked,
   Cabol_midnight.Checked_input.diagnostic list)
  result
(** Parse, resolve and type-check a map source directly into
    {!Cabol_midnight.Map_input.check}. Declaration identities use frontend
    ["cardalog"] with deterministic ordinals (map cell first, then per-entry
    arguments in export order, then entries); [source_metadata] is [None]
    for this generic frontend. Every declaration, reference, effect and
    return span is an original source span. Boundary diagnostics are
    converted field-wise into checked-input diagnostics. *)

val claims_source : filename:string -> source:string -> bool
(** Lexical map grammar identification; see
    {!Midnight_map_syntax.claims_source}. *)

val claims_composition_source : filename:string -> source:string -> bool
val check_composition_source : filename:string -> source:string ->
  (Cabol_midnight.Map_privacy_input.checked,
   Cabol_midnight.Checked_input.diagnostic list) Stdlib.result

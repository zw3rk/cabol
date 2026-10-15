(** Resolve and type-check CardaLog's approved C1/C2 public map form into the
    shared Midnight typed map boundary.

    The resolver reads ordinary typed declarations only: one empty
    [map(bytes32, uint64)] ledger cell, per-entry public key/value inputs,
    one disclosed same-key insert or adjustment (insert/credit/debit entries)
    and one present same-key read per entry returning [uint64]. Contract, cell, entry, role and
    argument names are never admission rules; only directive/term structure
    is.

    Admitted source subset (general, not fixture-bound):

    - [:- module(Name, [Entry/1, ...]).]: contract name and a nonempty set
      of entry exports. Every export has arity 1 (read-only) or 2
      (insert-then-read); repeated shapes across distinct entries are
      legal, duplicate exports are refused.
    - [:- use_module(midnight_zkir_v1).], [:- target(midnight_zkir_v1).]
    - [:- new_ledger(Cell, map(bytes32, uint64), empty_map).]: exactly one
      initially empty public map cell. Every other type/init shape stays on
      its own route.
    - [:- predicate(E).] with exactly one indicator argument,
      [:- argument(E, Pos, Type, in).],
      [:- determinism(E, det).]: per-entry ownership; positions are exactly
      [(1, bytes32)] for arity 1 and [(1, bytes32), (2, uint64)] for arity
      2, each declared once, all [in].
    - [:- public_input(E, Pos, Alias, Type).]: one alias per argument
      position with matching type. Aliases are entry-scoped: the same
      spelling across entries resolves to distinct declaration IDs, while
      duplicate aliases within one entry are refused.
    - [:- write_after_success(E, Cell, insert/add/subtract(argument(1),
      argument(2)), once, disclosed).]: exactly one disclosed insert or
      adjustment per arity-2 entry (identical duplicates collapse); never on
      arity-1 entries. Key/value/amount
      sources are bare [argument(N)] references, never constants, computed
      terms, witnesses or private values.
    - [:- read_after_success(E, Cell, key(argument(1)), once).]: exactly
      one present read per entry. The insert directive must precede the
      read directive in source order (identical duplicates collapse before
      the order check); reversed effects are refused.
    - [:- entry(E, uint64).]: the entry result is the read value, never an
      input.
    - Universal Horn facts, specialized at validated ground entry calls:
      exactly one alpha-equivalence class per export of empty-body fact
      with distinct named variables covering all [in] positions
      (alpha-renamed duplicates collapse). The anonymous variable [_] is
      not a named variable and is refused; a named underscore-prefixed
      variable such as [_Key] remains admitted per language convention.
      Constants, repeated variables, clause bodies, facts on unexported
      predicates and missing/empty fact sets are refused.

    The existing generic finite planner is never invoked here: it starts
    unbound and rejects these universal heads, and the Uint64 domain is
    never enumerated. This narrow call-grounded admission validates facts
    against the declared input bindings instead. A pure fact succeeds once
    on a valid ground call; a subsequent absent map read can reject without
    relation failure (genuine SDK preparation rejection, no proof/provider
    work). There is no fallback from this typed route to Boolean, privacy
    or legacy admission: a claimed map source that leaves the subset is an
    error. *)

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

(** Located Karda map checker (2026-10-14 approved forms).

    This resolves a {!Midnight_map_syntax} program into the immutable
    frontend-neutral [Cabol_midnight.Map_input] contract: one initially
    empty public [Map<Bytes32, Uint64>] cell, entries that either read
    one public key or disclose one same-key insert before reading it
    back, and a [Uint64] result. It never manufactures CABOL AST,
    renders Midnight IR strings, or exposes a private lowering for
    tests; tests exercise the public [check_source] and
    [Product_service.prepare_map] route.

    Admission summary:

    - any nonempty set of supported entries is legal, including
      repeated shapes; independently scoped parameter names keep
      distinct declaration IDs across entries;
    - the disclosed-insert binding is an action consumed exactly once
      by [insertThenRead] for the same cell and key; unused or reused
      actions, free array/dictionary uses, and immediate-mutation
      readings refuse;
    - constants and computed keys/values, witnesses, private values,
      branches, loops, extra queries, raw Data, multiple cells, and
      duplicate aliases within one entry refuse with original,
      actionable source spans. *)

type result =
  | Outside_subset
  | Invalid of Cabol_midnight.Map_input.diagnostic list
  | Checked of Cabol_midnight.Map_input.checked

val check : Midnight_map_syntax.program -> result

val claims_source : filename:string -> source:string -> bool
(** Language-owned map grammar selector; see
    {!Midnight_map_syntax.claims_source}. *)

val check_source :
  filename:string -> source:string ->
  (Cabol_midnight.Map_input.checked,
   Cabol_midnight.Checked_input.diagnostic list)
  Stdlib.result
(** Parse and check a map source. A claimed map source never falls back
    to Boolean or privacy admission: every refusal, including
    [Outside_subset], surfaces as a map diagnostic. *)

val claims_composition_source : filename:string -> source:string -> bool
val check_composition_source : filename:string -> source:string ->
  (Cabol_midnight.Map_privacy_input.checked,
   Cabol_midnight.Checked_input.diagnostic list) Stdlib.result

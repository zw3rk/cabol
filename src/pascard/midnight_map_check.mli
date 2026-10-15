(** PasCard map source admission.

    Resolver and type/effect checker for {!Midnight_map_syntax}:
    ordinary ledger/parameter names (never fixture patterns) resolve by
    declaration identity to the shared typed {!Cabol_midnight.Map_input}
    boundary with original source spans. The checker admits exactly one
    initially empty public [Map<Bytes32, Uint64>] cell and entries that
    are either a disclosed same-key insert followed by a read or a
    read-only lookup, each returning the exact [Uint64] read. *)

type diagnostic = Cabol_midnight.Checked_input.diagnostic

val check_source :
  filename:string ->
  source:string ->
  (Cabol_midnight.Map_input.checked, diagnostic list) result
(** Parse, resolve and check a complete map source. Spans are converted
    faithfully; shared-boundary codes pass through unchanged. A claimed
    map source never falls back to privacy, Boolean or legacy CABOL
    admission: every refusal surfaces here. *)

val claims_source : filename:string -> source:string -> bool
(** Lexical map-grammar dispatch (see {!Midnight_map_syntax}). *)

val claims_composition_source : filename:string -> source:string -> bool
(** Lexical dispatch for the composed private-map grammar. *)

val check_composition_source :
  filename:string ->
  source:string ->
  (Cabol_midnight.Map_privacy_input.checked, diagnostic list) result
(** Check a complete private-map source through the shared typed map/privacy
    boundary. *)

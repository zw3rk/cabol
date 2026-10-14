(** PasCard privacy source admission.

    Resolver and type/effect checker for
    {!Midnight_privacy_syntax}: ordinary typed declarations (never board
    names, domains or fixture patterns) lower directly to the shared
    typed {!Cabol_midnight.Privacy_input} boundary with original source
    spans and declaration identities. *)

type diagnostic = Cabol_midnight.Checked_input.diagnostic

val check_source :
  filename:string ->
  source:string ->
  (Cabol_midnight.Privacy_input.checked, diagnostic list) result
(** Parse, resolve and check a complete privacy source. Spans are
    converted faithfully; shared-boundary codes pass through unchanged. *)

val claims_source : filename:string -> source:string -> bool
(** Lexical privacy-grammar dispatch (see {!Midnight_privacy_syntax}). *)

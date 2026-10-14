(** Type check and resolve AdaBasic's approved Midnight C1 map subset,
    then run the frontend-neutral map-input admission. *)
type diagnostic = Cabol_midnight.Checked_input.diagnostic

val check_source : filename:string -> source:string ->
  (Cabol_midnight.Map_input.checked, diagnostic list) result
(** Parse, resolve by declaration identity (never fixture names), lower to
    the immutable frontend-neutral checked map input with
    [source_metadata=None], original spans throughout, and run the shared
    admission. A claimed-but-bad map source reports map diagnostics here;
    it never falls back to Boolean or privacy admission. *)

val claims_source : filename:string -> source:string -> bool
(** Language-owned map grammar selection. Claims sources whose live code
    carries a [MAP<] type phrase or [EMPTY-MAP], independent of the declared
    target and of lex success, so mistargeted or lex-broken map sources
    surface as located map errors. Comment/string markers never claim. *)

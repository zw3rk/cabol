(** Type check and resolve AdaBasic's approved Midnight C1/C2 map subset,
    then run the frontend-neutral map-input admission. *)
type diagnostic = Cabol_midnight.Checked_input.diagnostic

val check_source : filename:string -> source:string ->
  (Cabol_midnight.Map_input.checked, diagnostic list) result
val claims_composition_source : filename:string -> source:string -> bool
val check_composition_source : filename:string -> source:string ->
  (Cabol_midnight.Map_privacy_input.checked, diagnostic list) result
(** Parse, resolve by declaration identity (never fixture names), lower to
    the immutable frontend-neutral checked map input with
    [source_metadata=None], original spans throughout, and run the shared
    admission. A claimed-but-bad map source reports map diagnostics here;
    it never falls back to Boolean or privacy admission. *)

val claims_source : filename:string -> source:string -> bool
(** Language-owned map grammar selection. Claims sources whose live code
    carries a [LEDGER name AS MAP<] type phrase or [INITIAL EMPTY-MAP],
    matched at token boundaries independent of the declared target and of
    lex success, so mistargeted or lex-broken map sources surface as
    located map errors. Cardano phrases such as [PARAMETER RoadMap AS
    Integer] with [REQUIRE RoadMap < 3] never claim. Comment/string
    markers never claim. *)

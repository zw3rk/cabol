(** Type check and resolve AdaBasic's approved Midnight scalar-state subset,
    then run the frontend-neutral checked-input admission. *)
type diagnostic = Cabol_midnight.Checked_input.diagnostic

val check_source : filename:string -> source:string ->
  (Cabol_midnight.Checked_input.checked, diagnostic list) result

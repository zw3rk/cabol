val claims_source : filename:string -> source:string -> bool

val check_source : filename:string -> source:string ->
  (Cabol_midnight.Checked_input.checked,
   Cabol_midnight.Checked_input.diagnostic list) result

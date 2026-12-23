type diagnostic = Cabol_midnight.Checked_input.diagnostic

val check_source :
  filename:string -> source:string ->
  (Cabol_midnight.Bounded_vector_input.checked, diagnostic list) result
val claims_source : filename:string -> source:string -> bool

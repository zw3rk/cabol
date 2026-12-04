val claims_source : filename:string -> source:string -> bool
val check_source : filename:string -> source:string ->
  (Cabol_midnight.Bounded_vector_input.checked,
   Cabol_midnight.Checked_input.diagnostic list) result

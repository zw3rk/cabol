type diagnostic = Cabol_midnight.Checked_input.diagnostic

val check :
  Midnight_syntax.program ->
  (Cabol_midnight.Checked_input.checked, diagnostic list) result

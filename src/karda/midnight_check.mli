type result =
  | Outside_subset
  | Invalid of Cabol_midnight.Checked_input.diagnostic list
  | Checked of Cabol_midnight.Checked_input.checked

val check : Midnight_syntax.program -> result

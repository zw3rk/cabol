(** Trusted CABOL source bridge for the narrowly checked private map guard.
    It partitions the parser-produced Midnight IR into typed privacy and map
    inputs, preserving the original declarations and statement spans. *)
type result =
  | Outside_subset
  | Invalid of Map_privacy_input.diagnostic list
  | Checked of Map_privacy_input.checked

val of_ir : target:Map_input.target -> Midnight_ir.t -> result

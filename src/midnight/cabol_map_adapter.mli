(** Translate real CABOL checked Midnight IR into the typed map boundary. *)
type result = Outside_subset | Invalid of Map_input.diagnostic list | Checked of Map_input.checked
val of_ir : target:Map_input.target -> Midnight_ir.t -> result

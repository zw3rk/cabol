(** The sole compatibility lowering from checked map input to Midnight_ir. *)
val lower : Map_input.checked -> Midnight_ir.t

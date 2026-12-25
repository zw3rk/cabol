(** The sole compatibility lowering from checked map input to Midnight_ir. *)
val lower : ?extra_used_names:string list -> Map_input.checked -> Midnight_ir.t

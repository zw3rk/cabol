(** The sole compatibility lowering from checked bounded-vector input. *)
val lower : Bounded_vector_input.checked -> Midnight_ir.t

(** Resolve and type-check the approved finite Boolean CardaLog relation form
    into the shared Midnight checked-input boundary. *)

val check_source :
  filename:string ->
  source:string ->
  (Cabol_midnight.Checked_input.checked,
   Cabol_midnight.Checked_input.diagnostic list)
  result

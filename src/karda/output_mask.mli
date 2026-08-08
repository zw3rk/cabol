(** Canonical checked-plan validation for the output-mask program. *)

val validate_checked_plan :
  Typed.checked_program -> (unit, Typed.error) result

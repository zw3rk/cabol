(** Canonical fixture-only FC01 checked-plan validator and lowerer.

    The validity scalar is finite and already normalized.  Optional or
    unbounded interval semantics and live ScriptContext decoding are not
    implemented or claimed. *)

val validate_checked_plan :
  Typed.checked_program -> (unit, Typed.error) result

val require_message :
  Typed.checked_program -> (string, Typed.error) result

val lower :
  Typed.checked_program -> (Array_ir.plan, Typed.error) result

val validate_plan :
  Array_ir.plan -> (unit, Typed.error) result

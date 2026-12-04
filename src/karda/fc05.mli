(** Exact FC05 claim/cancel source graph and Array_ir plan. *)

type checked_plan
type error = Typed.error

val lower_source :
  output_guard_id:string ->
  signer_guard_id:string ->
  output_source:string ->
  signer_source:string ->
  ?output_maximum:Z.t ->
  ?signer_maximum:Z.t ->
  string ->
  (checked_plan, error) result

val validate_checked_plan : Typed.checked_program -> (unit, error) result
val validate_plan : Array_ir.plan -> (unit, error) result
val lower : Typed.checked_program -> (Array_ir.plan, error) result
val checked : checked_plan -> Typed.checked_program
val plan : checked_plan -> Array_ir.plan
val source_span : checked_plan -> Syntax.span
val source : checked_plan -> string

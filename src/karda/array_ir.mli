(** The small, language-owned typed IR for Karda's canonical signer vector. *)

type operation

type node =
  | Constant of Typed.checked_expr
  | Projection of string list
  | Reference of string
  | Let of string * operation
  | Membership_each of operation * operation
  | Bool_to_int_each of operation
  | Sum of operation
  | Greater_equal of operation * operation
  | Require of string * operation

val node : operation -> node
val typ : operation -> Typed.typ
val span : operation -> Syntax.span

type plan

val lower : Typed.checked_program -> (plan, Typed.error) result
val operations : plan -> operation list
val operation_sequence : plan -> string list
val string_of_operation : operation -> string
val checked_program : plan -> Typed.checked_program

(** Evaluate every IR node with the pure language-owned plan interpreter. *)
val evaluate :
  Reference.environment ->
  plan ->
  (Reference.program_result, Reference.error) result

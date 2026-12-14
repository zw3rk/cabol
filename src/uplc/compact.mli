(** Final PV11 rewrites on named UPLC. *)
open Uplc_ast

val direct :
  is_z:(term -> bool) ->
  uses:(name -> term -> int) ->
  subst:(name -> term -> term -> term) ->
  term -> term

val prelude : ?closed_lambda:(term -> bool) -> term -> term
val projections : term -> term

val bool_folds :
  is_z:(term -> bool) ->
  is_bool:(term -> bool) ->
  uses:(name -> term -> int) ->
  spine:(term -> term * term list) ->
  is_if:(term -> bool) ->
  term -> term

val joins :
  spine:(term -> term * term list) ->
  is_if:(term -> bool) ->
  is_bool:(term -> bool) ->
  free:(term -> name list) ->
  term -> term

val booleans :
  uses:(name -> term -> int) ->
  spine:(term -> term * term list) ->
  is_if:(term -> bool) ->
  is_bool:(term -> bool) ->
  term -> term

(** Share invariant builtin prefixes inside the operand's declaring scope. *)
val sections : term -> term

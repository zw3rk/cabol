(** Deterministic, evidence-preserving audit reports for canonical K5 plans. *)

val checked_expr_text : Typed.checked_expr -> string
(** Rendered text of one checked expression, as an audit row's [text] field
    spells it. Exported for the lane's regression suite; [operation_rows]
    owns the row shape that embeds it. *)

type axis_shape = {
  names : string list;
  element : Typed.element_type;
  axis : Typed.axis;
  bound : Typed.bound;
  type_text : string;
}

type operation_row = {
  name : string;
  constructor : string;
  text : string;
  type_text : string;
  span : string;
}

(** Deterministic views shared by additive live tooling.  These functions only
    inspect the supplied retained Array IR; they do not compile or evaluate. *)
val axis_shapes_and_bounds : Array_ir.plan -> axis_shape list * Typed.bound list
val operation_rows : Array_ir.plan -> operation_row list
val symbolic_operation_counts : Array_ir.plan -> (string * int) list

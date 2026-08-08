(** K2's additive type and shape checker for [Karda.Syntax]. *)

type axis =
  | Output
  | Signer
  | Asset
  | Declared_row of string

type element_type =
  | Integer
  | Boolean
  | String
  | Address
  | Value
  | Payment_key_hash

type typ =
  | Scalar of element_type
  | Array of element_type * axis

val string_of_axis : axis -> string
val string_of_element_type : element_type -> string
val string_of_type : typ -> string

type schema

type schema_error = {
  code : string;
  path : string;
  message : string;
}

val default_schema : schema

val add_projection :
  schema ->
  path:string list ->
  element:element_type ->
  axis:axis ->
  (schema, schema_error) result

type checked_expr = {
  source : Syntax.expr Syntax.located;
  typ : typ;
  form : checked_form;
}

and checked_form =
  | Checked_string_literal of string
  | Checked_projection
  | Checked_reduction of Syntax.reduction * checked_expr
  | Checked_membership of checked_expr * checked_expr

type checked_binding = {
  source_binding : Syntax.binding Syntax.located;
  value : checked_expr;
}

type checked_program = checked_binding list

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

val check_expr :
  ?schema:schema ->
  Syntax.expr Syntax.located ->
  (checked_expr, error) result

val check_binding :
  ?schema:schema ->
  Syntax.binding Syntax.located ->
  (checked_binding, error) result

val check_program :
  ?schema:schema ->
  Syntax.program ->
  (checked_program, error) result

val string_of_schema_error : schema_error -> string
val string_of_error : error -> string

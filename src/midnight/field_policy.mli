(** Midnight scalar-field bounds and artifact boundary metadata.

    This interface preserves the first reviewed portion of the installed
    [cabol.midnight] surface. *)

val maximum_value : string
val modulus : string
val range_policy : string
val scalar_payload_shape : string
val raw_data_payload_kind : string
val scalar_payload_kind : string

val is_decimal_digit : char -> bool
val normalized_decimal_string : string -> string option
val decimal_compare : string -> string -> int
val decimal_string_is_nonnegative : string -> bool
val decimal_string_in_scalar_field_range : string -> bool

val field_payload_kind :
  ?usage:Cabol_common.Ast.usage -> String.t -> string option

val boundary_metadata_fields :
  ?usage:Cabol_common.Ast.usage ->
  String.t ->
  (string * [> `Null | `String of string ]) list

val bytes_per_field_element : int
val field_elements_for_bytes : int -> int
val is_canonical_scalar_z : Z.t -> bool
val decimal_string_is_canonical_scalar : string -> bool

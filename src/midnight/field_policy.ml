open Cabol_common.Ast

let maximum_value =
  "52435875175126190479447740508185965837690552500527637822603658699938581184512"

let modulus =
  "52435875175126190479447740508185965837690552500527637822603658699938581184513"

let range_policy = "compact-v1-scalar-field"

let scalar_payload_shape = "decimal-integer-string"

let raw_data_payload_kind = "raw-data"

let scalar_payload_kind = "scalar-field"

let is_decimal_digit = function '0' .. '9' -> true | _ -> false

let normalized_decimal_string value =
  let value = String.trim value in
  if value = "" || value.[0] = '-' then None
  else if not (String.for_all is_decimal_digit value) then None
  else
    let len = String.length value in
    let rec first_nonzero index =
      if index >= len then None
      else if value.[index] = '0' then first_nonzero (index + 1)
      else Some index
    in
    match first_nonzero 0 with
    | None -> Some "0"
    | Some index -> Some (String.sub value index (len - index))

let decimal_compare left right =
  match (normalized_decimal_string left, normalized_decimal_string right) with
  | Some left, Some right -> (
      match compare (String.length left) (String.length right) with
      | 0 -> String.compare left right
      | other -> other)
  | None, Some _ -> -1
  | Some _, None -> 1
  | None, None -> 0

let decimal_string_is_nonnegative value =
  Option.is_some (normalized_decimal_string value)

let decimal_string_in_scalar_field_range value =
  match normalized_decimal_string value with
  | None -> false
  | Some normalized -> decimal_compare normalized modulus < 0

let field_payload_kind ?usage compact_type =
  if not (String.equal compact_type "Field") then None
  else
    match usage with
    | Some Data -> Some raw_data_payload_kind
    | _ -> Some scalar_payload_kind

let boundary_metadata_fields ?usage compact_type =
  match field_payload_kind ?usage compact_type with
  | None -> []
  | Some kind when String.equal kind raw_data_payload_kind ->
      [
        ("fieldPayloadKind", `String raw_data_payload_kind);
        ("fieldPayloadShape", `String "non-empty-data-payload");
        ("fieldRangePolicy", `Null);
        ("fieldMinimumInteger", `Null);
        ("fieldMaximumInteger", `Null);
        ("fieldModulus", `Null);
      ]
  | Some _ ->
      [
        ("fieldPayloadKind", `String scalar_payload_kind);
        ("fieldPayloadShape", `String scalar_payload_shape);
        ("fieldRangePolicy", `String range_policy);
        ("fieldMinimumInteger", `String "0");
        ("fieldMaximumInteger", `String maximum_value);
        ("fieldModulus", `String modulus);
      ]

(* WP3/WP4: ZKIR v3 field framing (midnight-zkir 3.x, BYTES_PER_FIELD_ELEMENT=31).
   Bytes<n> values frame as ceil(n / 31) field elements; the 32-byte key
   case splits [1; 31] exactly as the transcript layer already does. *)
let bytes_per_field_element = 31

let field_elements_for_bytes width =
  if width <= 0 then 0 else (width + bytes_per_field_element - 1) / bytes_per_field_element

(* Canonical BLS12-381 scalar check: 0 <= x < field_modulus.
   Non-canonical encodings are rejected as InvalidBuiltinDecode on ledger-v9. *)
let is_canonical_scalar_z value =
  let modulus = Z.of_string modulus in
  Z.geq value Z.zero && Z.lt value modulus

let decimal_string_is_canonical_scalar value =
  match normalized_decimal_string value with
  | None -> false
  | Some normalized -> decimal_compare normalized modulus < 0

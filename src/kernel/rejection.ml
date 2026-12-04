(** KERN-009a — rejection taxonomy subset (implementation). *)

(** KERN-009b — fixed variants + [Other] escape (ADR-036 categories). *)
type category =
  | Auth
  | Value
  | Time
  | Datum
  | Redeemer
  | Phase1
  | Schema
      (** Schema / lock identity failures (KERN-007). *)
  | Bounds
      (** Static/param bound violations (KERN-008). *)
  | Purpose
      (** Purpose mismatch at ScriptInfo boundary. *)
  | Other of string

type t = {
  category : category;
  code : string;
  message : string;
}

let make category ~code ~message = { category; code; message }

let category_to_string = function
  | Auth -> "Auth"
  | Value -> "Value"
  | Time -> "Time"
  | Datum -> "Datum"
  | Redeemer -> "Redeemer"
  | Phase1 -> "Phase1"
  | Schema -> "Schema"
  | Bounds -> "Bounds"
  | Purpose -> "Purpose"
  | Other tag -> "Other(" ^ tag ^ ")"

let category_equal a b =
  match (a, b) with
  | Auth, Auth
  | Value, Value
  | Time, Time
  | Datum, Datum
  | Redeemer, Redeemer
  | Phase1, Phase1
  | Schema, Schema
  | Bounds, Bounds
  | Purpose, Purpose ->
      true
  | Other x, Other y -> String.equal x y
  | ( Auth
    | Value
    | Time
    | Datum
    | Redeemer
    | Phase1
    | Schema
    | Bounds
    | Purpose
    | Other _ ),
    _ ->
      false

let to_string t =
  category_to_string t.category ^ ":" ^ t.code ^ ": " ^ t.message

let equal a b =
  category_equal a.category b.category
  && String.equal a.code b.code
  && String.equal a.message b.message

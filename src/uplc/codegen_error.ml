(** Code generation errors *)

type t =
  | UnboundVariable of string
  | UnboundContinuation of string
  | UnknownBuiltin of string
  | InvalidPrimitiveArgs of { op : string; expected : int; got : int }
  | UnsupportedPrimitive of string
  | UnimplementedFeature of string
  | InvalidFieldAccess of { field : string; record : string option }

exception Error of t

let to_string = function
  | UnboundVariable var ->
      Printf.sprintf "Unbound variable: %s" var
  | UnboundContinuation k ->
      Printf.sprintf "Unbound continuation: %s" k
  | UnknownBuiltin name ->
      Printf.sprintf "Unknown builtin: %s" name
  | InvalidPrimitiveArgs { op; expected; got } ->
      Printf.sprintf "Primitive operation %s expects %d arguments, got %d" 
        op expected got
  | UnsupportedPrimitive op ->
      Printf.sprintf "Unsupported primitive operation: %s" op
  | UnimplementedFeature feature ->
      Printf.sprintf "Unimplemented feature: %s" feature
  | InvalidFieldAccess { field; record } ->
      match record with
      | Some r -> Printf.sprintf "Invalid field access: %s.%s" r field
      | None -> Printf.sprintf "Invalid field access: %s" field

let raise err = raise (Error err)
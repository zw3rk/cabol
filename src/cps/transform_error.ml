(** CPS transformation errors *)

type t =
  | EmptyQualifierList
  | InvalidGobackStatement of string
  | InvalidEvaluateTrueValue
  | UnsupportedPattern of string
  | UnsupportedInspectTarget of string

exception Error of t

let to_string = function
  | EmptyQualifierList ->
      "Empty qualifier list in multi-level qualified reference"
  | InvalidGobackStatement msg ->
      Printf.sprintf "Invalid GOBACK statement: %s" msg
  | InvalidEvaluateTrueValue ->
      "Cannot use literal values with EVALUATE TRUE"
  | UnsupportedPattern pattern ->
      Printf.sprintf "Unsupported pattern in EVALUATE: %s" pattern
  | UnsupportedInspectTarget target ->
      Printf.sprintf "Unsupported target in INSPECT: %s" target

let raise err = raise (Error err)
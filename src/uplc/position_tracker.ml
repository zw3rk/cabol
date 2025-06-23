(** Track positions while generating UPLC code *)

open Cabol_common

type position = {
  line: int;
  column: int;
}

type mapping = {
  generated_pos: position;
  source_loc: Ast.loc;
  name: string option;
}

type t = {
  mutable line: int;
  mutable column: int;
  mutable mappings: mapping list;
}

let create () = {
  line = 1;
  column = 1;
  mappings = [];
}

let current_position t = {
  line = t.line;
  column = t.column;
}

let advance t str =
  String.iter (function
    | '\n' -> 
        t.line <- t.line + 1;
        t.column <- 1
    | _ -> 
        t.column <- t.column + 1
  ) str

let add_mapping t ?name loc =
  let mapping = {
    generated_pos = current_position t;
    source_loc = loc;
    name;
  } in
  t.mappings <- mapping :: t.mappings

let add_mapping_at t pos ?name loc =
  let mapping = {
    generated_pos = pos;
    source_loc = loc;
    name;
  } in
  t.mappings <- mapping :: t.mappings

let get_mappings t = List.rev t.mappings
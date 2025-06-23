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
  column = 0;  (* Start at 0 for 0-based columns *)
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
        t.column <- 0  (* Reset to 0 for 0-based columns *)
    | _ -> 
        t.column <- t.column + 1
  ) str

let add_mapping t ?name loc =
  let mapping = {
    generated_pos = current_position t;
    source_loc = loc;
    name;
  } in
  (* Debug output *)
  if Sys.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then begin
    (* Try to read source line for context *)
    let source_context = 
      try
        let ic = open_in loc.filename in
        let rec skip_lines n =
          if n <= 1 then ()
          else (ignore (input_line ic); skip_lines (n-1))
        in
        skip_lines loc.line_start;
        let line = input_line ic in
        close_in ic;
        let start = max 0 (loc.col_start - 1) in
        let len = min 30 (String.length line - start) in
        let excerpt = 
          if start < String.length line then
            String.sub line start len
          else ""
        in
        Printf.sprintf " \"%s%s\"" 
          (String.trim excerpt)
          (if len >= 30 then "..." else "")
      with _ -> ""
    in
    Printf.eprintf "SOURCE MAP: %s:%d:%d%s → generated:%d:%d%s\n"
      loc.filename
      loc.line_start
      loc.col_start
      source_context
      t.line
      t.column
      (match name with Some n -> Printf.sprintf " (name: %s)" n | None -> "")
  end;
  t.mappings <- mapping :: t.mappings

let add_mapping_at t pos ?name loc =
  let mapping = {
    generated_pos = pos;
    source_loc = loc;
    name;
  } in
  t.mappings <- mapping :: t.mappings

let add_termination_mapping t =
  (* Add a column-only mapping to terminate the previous segment *)
  let mapping = {
    generated_pos = current_position t;
    source_loc = Ast.dummy_loc;  (* No source location for termination *)
    name = None;
  } in
  t.mappings <- mapping :: t.mappings

let get_mappings t = List.rev t.mappings
(** Enhanced position tracker with span support *)

open Span_tree

type t = {
  mutable position: position;
  mutable current_span: span option;
  mutable root_span: span option;
}

let create () = {
  position = { line = 1; column = 0 };
  current_span = None;
  root_span = None;
}

let current_position t = t.position

let advance t str =
  String.iter (function
    | '\n' -> 
        t.position <- { line = t.position.line + 1; column = 0 }
    | _ -> 
        t.position <- { t.position with column = t.position.column + 1 }
  ) str

let start_span t ?source_loc ?name () =
  let span = create_span ?source_loc ?name t.position t.position in
  (match t.current_span with
   | Some parent -> add_child ~parent ~child:span
   | None -> 
       (* This is the root span *)
       t.root_span <- Some span);
  t.current_span <- Some span;
  span

let end_span t span =
  span.end_pos <- t.position;
  t.current_span <- span.parent

let get_root_span t = t.root_span

let add_with_span t ?source_loc ?name str =
  let span = start_span t ?source_loc ?name () in
  advance t str;
  end_span t span;
  span
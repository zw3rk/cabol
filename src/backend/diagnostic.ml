(** Backend diagnostic envelope (ADR-034-shaped). *)

type severity =
  | Error
  | Warning
  | Info
  | Hint

type origin =
  | Parser
  | Resolver
  | Typing
  | Domain
  | Lowering
  | Backend
  | Artifact

type loc = {
  filename : string;
  line_start : int;
  line_end : int;
  col_start : int;
  col_end : int;
}

type related_span = {
  loc : loc;
  message : string;
}

type t = {
  code : string;
  severity : severity;
  message : string;
  primary : loc option;
  related : related_span list;
  notes : string list;
  help : string option;
  origin : origin;
  language_id : string option;
}

let make ~severity ~code ~message ?primary ?(related = []) ?(notes = [])
    ?help ?(origin = Backend) ?language_id () =
  { code; severity; message; primary; related; notes; help; origin
  ; language_id }

let error ~code ~message ?primary ?related ?notes ?help ?origin
    ?language_id () =
  make ~severity:Error ~code ~message ?primary ?related ?notes ?help
    ?origin ?language_id ()

let warning ~code ~message ?primary ?related ?notes ?help ?origin
    ?language_id () =
  make ~severity:Warning ~code ~message ?primary ?related ?notes ?help
    ?origin ?language_id ()

let info ~code ~message ?primary ?related ?notes ?help ?origin
    ?language_id () =
  make ~severity:Info ~code ~message ?primary ?related ?notes ?help
    ?origin ?language_id ()

let hint ~code ~message ?primary ?related ?notes ?help ?origin
    ?language_id () =
  make ~severity:Hint ~code ~message ?primary ?related ?notes ?help
    ?origin ?language_id ()

let has_error diags =
  List.exists (fun d -> d.severity = Error) diags

let string_of_severity = function
  | Error -> "error"
  | Warning -> "warning"
  | Info -> "info"
  | Hint -> "hint"

(** Canonical display column: stored columns are 0-based for every
    language in the family; display is 1-based, unconditionally. *)
let display_col col = max 0 col + 1

let loc_string (loc : loc) =
  Printf.sprintf "%s:%d:%d" loc.filename loc.line_start
    (display_col loc.col_start)

let to_string d =
  let head =
    match d.primary with
    | None ->
        Printf.sprintf "%s: [%s] %s" (string_of_severity d.severity)
          d.code d.message
    | Some loc ->
        Printf.sprintf "%s:%d:%d: %s: [%s] %s" loc.filename
          loc.line_start (display_col loc.col_start)
          (string_of_severity d.severity) d.code d.message
  in
  let lines = ref [ head ] in
  List.iter
    (fun (r : related_span) ->
      lines :=
        !lines
        @ [ Printf.sprintf "note: %s: %s" (loc_string r.loc) r.message ])
    d.related;
  List.iter (fun n -> lines := !lines @ [ "note: " ^ n ]) d.notes;
  (match d.help with
  | Some h -> lines := !lines @ [ "help: " ^ h ]
  | None -> ());
  String.concat "\n" !lines

(** The [n]-th (1-based) line of [source], or [None] when out of
    range. Iterative so a deep line number cannot overflow the
    stack. *)
let source_line source n =
  if n < 1 then None
  else
    let lines = String.split_on_char '\n' source in
    let rec go i = function
      | [] -> None
      | l :: _ when i = n -> Some l
      | _ :: rest -> go (i + 1) rest
    in
    go 1 lines

let caret_line col_start col_end =
  let start = max 0 col_start in
  let width = max 1 (col_end - col_start) in
  String.make start ' ' ^ String.make width '^'

let excerpt_lines ?source loc =
  match source with
  | None -> []
  | Some source -> (
      match source_line source loc.line_start with
      | None -> []
      | Some text ->
          [ Printf.sprintf "  %d | %s" loc.line_start text
          ; "    | " ^ caret_line loc.col_start loc.col_end
          ])

let render_with_source ?source d =
  let primary_excerpt =
    match (source, d.primary) with
    | Some _, Some loc -> excerpt_lines ?source loc
    | _ -> []
  in
  let has_related_excerpt =
    List.exists
      (fun (r : related_span) -> excerpt_lines ?source r.loc <> [])
      d.related
  in
  if primary_excerpt = [] && not has_related_excerpt then to_string d
  else
    let lines = ref [] in
    let push line = lines := !lines @ [ line ] in
    (match d.primary with
    | None ->
        push
          (Printf.sprintf "%s: [%s] %s" (string_of_severity d.severity)
             d.code d.message)
    | Some loc ->
        push
          (Printf.sprintf "%s:%d:%d: %s: [%s] %s" loc.filename
             loc.line_start (display_col loc.col_start)
             (string_of_severity d.severity) d.code d.message));
    List.iter push primary_excerpt;
    List.iter
      (fun (r : related_span) ->
        push (Printf.sprintf "note: %s: %s" (loc_string r.loc) r.message);
        List.iter push (excerpt_lines ?source r.loc))
      d.related;
    List.iter (fun n -> push ("note: " ^ n)) d.notes;
    (match d.help with
    | Some h -> push ("help: " ^ h)
    | None -> ());
    String.concat "\n" !lines

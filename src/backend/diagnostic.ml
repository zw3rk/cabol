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

type t = {
  code : string;
  severity : severity;
  message : string;
  primary : loc option;
  notes : string list;
  help : string option;
  origin : origin;
  language_id : string option;
}

let make ~severity ~code ~message ?primary ?(notes = []) ?help
    ?(origin = Backend) ?language_id () =
  { code; severity; message; primary; notes; help; origin; language_id }

let error ~code ~message ?primary ?notes ?help ?origin ?language_id () =
  make ~severity:Error ~code ~message ?primary ?notes ?help ?origin
    ?language_id ()

let warning ~code ~message ?primary ?notes ?help ?origin ?language_id () =
  make ~severity:Warning ~code ~message ?primary ?notes ?help ?origin
    ?language_id ()

let info ~code ~message ?primary ?notes ?help ?origin ?language_id () =
  make ~severity:Info ~code ~message ?primary ?notes ?help ?origin
    ?language_id ()

let has_error diags =
  List.exists (fun d -> d.severity = Error) diags

let string_of_severity = function
  | Error -> "error"
  | Warning -> "warning"
  | Info -> "info"
  | Hint -> "hint"

let to_string d =
  let head =
    match d.primary with
    | None ->
        Printf.sprintf "%s: [%s] %s" (string_of_severity d.severity) d.code
          d.message
    | Some loc ->
        Printf.sprintf "%s:%d:%d: %s: [%s] %s" loc.filename loc.line_start
          (if d.language_id = Some "cardaql" || (d.language_id = Some "cabol" &&
              (d.origin = Lowering || String.starts_with ~prefix:"CBL-" d.code)
             )
           then loc.col_start + 1 else loc.col_start)
          (string_of_severity d.severity) d.code d.message
  in
  match d.notes with
  | [] -> head
  | notes ->
      String.concat "\n"
        (head :: List.map (fun n -> "note: " ^ n) notes)

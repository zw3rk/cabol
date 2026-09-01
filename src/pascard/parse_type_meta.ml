(** Private parse-time type/field location table for OX-E10 Typing spans.

    Filled only while the Menhir parse lock is held. [Parse_checked] resets before
    [Parser.main], then [take]s immediately after success (or [reset]s on
    every error path) before releasing the lock. Callers outside that
    window must never [take]/[reset]/[snapshot] ambient state — they
    receive an explicit [t] from the private detailed parse seam. *)

type loc = {
  filename : string;
  line : int;
  col_start : int;
  col_end : int;
}

type pending = {
  code : string;
  message : string;
  loc : loc;
}

type t = {
  (* Declaration name spans in source order (duplicates retained). *)
  type_name_locs : (string * loc) list;
  (* Record field type-name use spans: (record, field, type_name, loc). *)
  field_type_locs : (string * string * string * loc) list;
  (* Deferred Typing issues discovered while parsing requires (not syntax). *)
  pending : pending list;
  (* Real [plutus vN] header span from comment-aware tokens. *)
  plutus_loc : loc option;
}

let empty : t =
  {
    type_name_locs = [];
    field_type_locs = [];
    pending = [];
    plutus_loc = None;
  }

let current : t ref = ref empty

(** Active record name while [schema_fields] reduces under [type R record …].
    Owned with the type-meta table so a syntax error cannot leak into the
    next locked parse. *)
let current_record_for_fields : string option ref = ref None

let reset () =
  current := empty;
  current_record_for_fields := None

let loc_of_positions ~(start_p : Lexing.position) ~(end_p : Lexing.position) :
    loc =
  let col p = p.Lexing.pos_cnum - p.Lexing.pos_bol + 1 in
  let filename =
    if String.trim start_p.Lexing.pos_fname = "" then "<input>"
    else start_p.Lexing.pos_fname
  in
  {
    filename;
    line = start_p.Lexing.pos_lnum;
    col_start = col start_p;
    col_end = col end_p;
  }

let add_type_name ~(name : string) ~(start_p : Lexing.position)
    ~(end_p : Lexing.position) : unit =
  let loc = loc_of_positions ~start_p ~end_p in
  current :=
    { !current with type_name_locs = !current.type_name_locs @ [ (name, loc) ] }

let add_field_type ~(record : string) ~(field : string) ~(typ : string)
    ~(start_p : Lexing.position) ~(end_p : Lexing.position) : unit =
  let loc = loc_of_positions ~start_p ~end_p in
  current :=
    {
      !current with
      field_type_locs =
        !current.field_type_locs @ [ (record, field, typ, loc) ];
    }

let add_pending ~(code : string) ~(message : string) ~(loc : loc) : unit =
  current :=
    { !current with pending = !current.pending @ [ { code; message; loc } ] }

let set_plutus_loc ~(start_p : Lexing.position) ~(end_p : Lexing.position) :
    unit =
  current :=
    { !current with plutus_loc = Some (loc_of_positions ~start_p ~end_p) }

(** Only for use under the parse lock, immediately after [Parser.main]. *)
let take () : t =
  let t = !current in
  reset ();
  t

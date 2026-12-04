(** Private parse-time type/field location table for OX-E10 Typing spans.

    Filled only while the Menhir parse lock is held. [Parse_checked] resets before
    [Parser.main], then [take]s immediately after success (or [reset]s on
    every error path) before releasing the lock. Callers outside that
    window must never [take]/[reset]/[snapshot] ambient state — they
    receive an explicit [t] from the private detailed parse seam.

    L27 invariant (2026-09-12 defect campaign): the ambient [current] and
    [current_record_for_fields] refs are genuinely required — they are
    written from Menhir semantic actions, which cannot thread a table
    parameter through the grammar. The lock is the parse lock itself: one
    [reset] before [Parser.main], one [take]/[reset] after, on every path,
    owned by [Parse_checked]. Two sequential parses therefore cannot leak
    state into each other; the ordering-independence regression test
    (reg_L27) pins this through the public compile route. *)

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

(** A parsed script predicate's context occurrence and optional datum context
    occurrence. Kept in the existing locked detailed-parse metadata, never in
    the public host AST or in an ambient compile-time lookup table. *)
type script_owner = Expression of Ast.expr | Statement of Ast.stmt

type script_use = {
  owner : script_owner option;
  role : string;
  context : loc;
  operand : loc;
  datum_context : loc option;
}

type t = {
  script_uses : script_use list;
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
    script_uses = [];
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

let add_script_use ~role ~context ~operand ~datum_context =
  current := { !current with script_uses = !current.script_uses @ [{owner=None; role; context; operand; datum_context}] }

let set_script_owner ~context ~owner =
  current := { !current with script_uses = List.map (fun use ->
    if use.context = context then {use with owner=Some owner} else use) !current.script_uses }

let replace_script_owner ~original ~replacement =
  let same = function
    | Some (Expression a), Expression b -> a == b
    | Some (Statement a), Statement b -> a == b
    | _ -> false
  in
  current := { !current with script_uses = List.map (fun use ->
    if same (use.owner, original) then {use with owner=Some replacement} else use) !current.script_uses }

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

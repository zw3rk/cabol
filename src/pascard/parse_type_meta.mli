(** Private Menhir type/field location metadata.

    Lifecycle is owned by [Parse_checked]'s serialized Menhir entry: [reset] before
    [Parser.main], [take] on success / [reset] on every error path, always
    before the parse lock is released. Outside that window the table must
    stay empty; compile/check receive an explicit [t]. *)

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
  type_name_locs : (string * loc) list;
  field_type_locs : (string * string * string * loc) list;
  pending : pending list;
  plutus_loc : loc option;
}

val empty : t
val reset : unit -> unit
(** Clears type-meta and [current_record_for_fields]. *)

val current_record_for_fields : string option ref
val loc_of_positions :
  start_p:Lexing.position -> end_p:Lexing.position -> loc

val add_type_name :
  name:string -> start_p:Lexing.position -> end_p:Lexing.position -> unit

val add_field_type :
  record:string ->
  field:string ->
  typ:string ->
  start_p:Lexing.position ->
  end_p:Lexing.position ->
  unit

val add_pending : code:string -> message:string -> loc:loc -> unit

val set_plutus_loc :
  start_p:Lexing.position -> end_p:Lexing.position -> unit

(** Capture and clear ambient state. Call only under the parse lock. *)
val take : unit -> t

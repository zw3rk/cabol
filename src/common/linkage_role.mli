(** Resolve the ScriptContext roles represented by LINKAGE records. *)

open Ast

type pieces = {
  context : string option;
  txinfo : string option;
  redeemer : string option;
  script_info : string option;
  datum : string option;
}

val empty : pieces
val is_filler : string -> bool
val same : string -> string -> bool
val groups : data_entry node list -> data_description list
val name_of : data_description -> identifier option
val named : data_description -> bool
val payload_name : data_description -> identifier option

val of_records :
  skip:string list ->
  (string * 'a * data_entry node list) list ->
  pieces

val find_group_in_entries :
  string ->
  data_entry node list ->
  (identifier * loc * data_entry node list) option

val find_group :
  string ->
  (identifier * loc * data_entry node list) list ->
  (identifier * loc * data_entry node list) option

val script_info_desc :
  (identifier * loc * data_entry node list) list ->
  pieces -> data_description option

val si_child_descs :
  (identifier * loc * data_entry node list) list ->
  pieces -> data_description list

val si_tagged :
  (identifier * loc * data_entry node list) list ->
  pieces -> bool

val explode_field_roots :
  (identifier * loc * data_entry node list) list ->
  pieces ->
  (identifier * loc * data_entry node list) list

type ledger_table = {
  field : int;
  item : data_description;
  at : loc;
  minimum : int;
  maximum : int;
  is_map : bool;
}

(* Only direct TxInfo children bind ledger collections. A FIELD-INDEX on
   a payload or on a nested record belongs to a different coordinate system. *)
val ledger_tables : program -> ledger_table list

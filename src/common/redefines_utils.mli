(** Explicit compatibility interface for {!module:Redefines_utils}. *)

type field_info = {
  name : string;
  pic : string option;
  offset : int;
  length : int;
  level : int;
  redefines : string option;
}
val pic_length : string -> int
val level_to_int : Ast.level_number -> int
val build_field_map :
  Ast.data_entry Ast.node list ->
  (string * field_info) list
val build_redefines_map :
  (string * field_info) list ->
  (string * (string * Redefines_types.redefines_info)) list

(** DEF-B-03: elementary subordinates of group REDEFINES entries,
    registered against the group's base field. *)
val build_group_redefines_map :
  Ast.data_entry Ast.node list ->
  (string * field_info) list ->
  (string * (string * Redefines_types.redefines_info)) list

(** Own-REDEFINES entries followed by group-subordinate entries
    (DEF-B-03). *)
val build_full_redefines_map :
  Ast.data_entry Ast.node list ->
  (string * (string * Redefines_types.redefines_info)) list

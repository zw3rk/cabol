(** Explicit compatibility interface for {!module:Redefines_utils}. *)

type field_info = {
  name : string;
  pic : string option;
  offset : int;
  length : int;
  level : int;
  redefines : string option;
  occurs : int option;
  occurs_dynamic : bool;
}
val pic_length : string -> int
val pic_repeat_cap : int
val level_to_int : Cabol_common.Ast.level_number -> int
val build_field_map :
  Cabol_common.Ast.data_entry Cabol_common.Ast.node list ->
  (string * field_info) list
val build_redefines_map :
  (string * field_info) list ->
  (string * (string * Redefines_types.redefines_info)) list

(** DEF-B-03: elementary subordinates of group REDEFINES entries,
    registered against the group's base field. *)
val build_group_redefines_map :
  Cabol_common.Ast.data_entry Cabol_common.Ast.node list ->
  (string * field_info) list ->
  (string * (string * Redefines_types.redefines_info)) list

(** Own-REDEFINES entries followed by group-subordinate entries
    (DEF-B-03). *)
val build_full_redefines_map :
  Cabol_common.Ast.data_entry Cabol_common.Ast.node list ->
  (string * (string * Redefines_types.redefines_info)) list

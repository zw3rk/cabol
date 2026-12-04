(** Expansion of blockchain usage types into ordinary CABOL data shapes. *)

open Ast

val expand_blockchain_type : blockchain_usage -> string * int * usage option
val blockchain_to_picture_and_usage : blockchain_usage -> string * usage option
val expand_data_description : data_description -> data_description
val expand_data_entry : data_entry node -> data_entry node
val expand_working_storage : data_entry node list -> data_entry node list

val expand_linkage_records :
  ('a * 'b * data_entry node list) list ->
  ('a * 'b * data_entry node list) list

val expand_program : program -> program

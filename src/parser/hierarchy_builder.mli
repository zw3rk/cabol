(** Build hierarchical data structures from flat parsed entries *)

open Cabol_common.Ast

(** Convert a flat list of data entries into a hierarchical structure based on level numbers *)
val build_hierarchy : data_entry node list -> data_entry node list

(** Process a linkage record to build hierarchy *)
val process_linkage_record : string * loc * data_entry node list -> string * loc * data_entry node list

(** Process all data entries in a data division to build hierarchies *)
val process_data_division : data_division -> data_division
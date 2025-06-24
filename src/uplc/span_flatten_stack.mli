(** Stack-based span flattening with proper reset handling *)

open Span_tree_enhanced
open Cabol_common

(** Mapping entry types *)
type mapping_entry =
  | SourceMapping of {
      pos: position;
      loc: Ast.loc;
      name: string option;
      span_type: span_type;
    }
  | ResetMapping of {
      pos: position;
      parent_span: span;
    }

(** Generate mappings from a span tree using stack-based algorithm *)
val flatten_with_stack : source_file:string -> span -> mapping_entry list

(** Convert mapping entries to position tracker format *)
val to_position_tracker_mappings : mapping_entry list -> Position_tracker.mapping list

(** Debug print mappings *)
val debug_print_mappings : mapping_entry list -> unit
(** Hierarchical span tree for source mapping
    
    This module provides a tree-based representation of source spans that
    preserves the hierarchical structure of expressions during code generation.
    Each span represents a region of generated code and its corresponding
    source location.
*)

open Cabol_common

(** Position in generated output *)
type position = {
  line: int;
  column: int;
}

(** A span represents a region of generated code *)
type span = {
  start_pos: position;
  mutable end_pos: position;
  source_loc: Ast.loc option;
  name: string option;
  mutable children: span list;
  mutable parent: span option;  (* Back-reference for tree traversal *)
}

(** Create a new span *)
val create_span : ?source_loc:Ast.loc -> ?name:string -> position -> position -> span

(** Add a child span to a parent *)
val add_child : parent:span -> child:span -> unit

(** Find all spans at a given position *)
val spans_at_position : span -> position -> span list

(** Flatten span tree to a list of non-overlapping spans *)
val flatten_spans : span -> span list

(** Pretty-print span tree for debugging *)
val pp_span_tree : Format.formatter -> span -> unit

(** Compare positions *)
val position_before : position -> position -> bool
val position_equal : position -> position -> bool

(** Check if a position is within a span *)
val position_in_span : position -> span -> bool
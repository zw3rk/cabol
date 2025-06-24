(** Complete span-based source mapping with all features
    
    This module provides:
    - COMPUTE expression mapping
    - Reset mappings that indicate context
    - Proper encoding of all mappings in source map
*)

open Uplc_ast

(** Enhanced mapping with context information *)
type enhanced_mapping = Span_flatten_stack.mapping_entry

(** Generate UPLC with complete mappings *)
val generate_complete : 
  loc_map:(string * Cabol_common.Ast.loc) list -> 
  term -> 
  string * enhanced_mapping list

(** Convert enhanced mappings to source map format *)
val enhanced_to_source_map : 
  enhanced_mapping list -> 
  Position_tracker.mapping list
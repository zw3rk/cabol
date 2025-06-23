(** Enhanced span-based UPLC code generation with better color management
    
    This module generates UPLC code while building a hierarchical span tree
    that assigns colors to all spans (including no-loc spans) and properly
    resets colors when moving between spans.
*)

open Uplc_ast
open Cabol_common
open Span_tree

(** Code generation context with color management *)
type context = {
  buffer: Buffer.t;
  mutable position: position;
  mutable current_span: span option;
  loc_map: (string * Ast.loc) list;
  mutable color_index: int;
  color_map: (string, string) Hashtbl.t;  (* Key to color mapping *)
}

(** Generate UPLC code with enhanced span tree *)
val generate_with_enhanced_spans : loc_map:(string * Ast.loc) list -> term -> string * span

(** Pretty-print a term with enhanced span tracking *)
val pp_term : context -> term -> span
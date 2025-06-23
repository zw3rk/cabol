(** Span-based UPLC code generation with hierarchical source mapping
    
    This module generates UPLC code while building a hierarchical span tree
    that preserves the structure of expressions for accurate source mapping.
*)

open Uplc_ast
open Cabol_common
open Span_tree

(** Code generation context *)
type context = {
  buffer: Buffer.t;
  mutable position: position;
  mutable current_span: span option;
  loc_map: (string * Ast.loc) list;
}

(** Generate UPLC code with span tree *)
val generate_with_spans : loc_map:(string * Ast.loc) list -> term -> string * span

(** Pretty-print a term with span tracking *)
val pp_term : context -> term -> span
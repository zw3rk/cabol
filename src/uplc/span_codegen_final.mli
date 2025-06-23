(** Final span-based UPLC code generation with proper reset mappings
    
    This module generates UPLC code with:
    - Proper mapping of COMPUTE expressions
    - Correct GOBACK RETURNING tracking
    - Reset mappings between spans
    - Accurate operator location tracking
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
  mutable color_index: int;
  color_map: (string, string) Hashtbl.t;
}

(** Generate UPLC code with proper span tracking *)
val generate_final : loc_map:(string * Ast.loc) list -> term -> string * span

(** Pretty-print a term with reset mappings *)
val pp_term : context -> term -> span
(** Source map generation with reset mapping support
    
    This module extends source maps to include reset mappings that
    indicate scope transitions in the generated code.
*)

open Position_tracker

(** Extended mapping that can represent resets *)
type extended_mapping =
  | Regular of mapping
  | Reset of {
      pos: position;
      parent_loc: Cabol_common.Ast.loc option;
      context: string;
    }

(** Generate source map with reset mappings *)
val generate_with_resets : 
  input_file:string -> 
  output_file:string -> 
  mappings:extended_mapping list -> 
  string
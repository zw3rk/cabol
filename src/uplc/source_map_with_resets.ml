(** Source map generation with reset mapping support *)

open Position_tracker
open Cabol_common

type extended_mapping =
  | Regular of mapping
  | Reset of {
      pos: position;
      parent_loc: Ast.loc option;
      context: string;
    }

(** Convert extended mappings to regular mappings with reset encoding *)
let encode_resets extended_mappings =
  (* In source maps, we can encode resets as mappings that point to:
     1. The same generated position (column)
     2. A special marker in the source (e.g., column 0 of the parent line)
     3. Or by creating a zero-width mapping
  *)
  List.map (function
    | Regular m -> m
    | Reset { pos; parent_loc; context } ->
        (* Create a mapping that indicates a reset *)
        let source_loc = match parent_loc with
          | Some loc -> 
              (* Point to the start of the parent location *)
              { loc with col_start = 0; col_end = 0 }
          | None ->
              (* No parent - create a dummy location at line 0 *)
              { filename = ""; line_start = 0; line_end = 0; 
                col_start = 0; col_end = 0 }
        in
        { generated_pos = pos;
          source_loc;
          name = Some (Printf.sprintf "[RESET: %s]" context) }
  ) extended_mappings

(** Generate source map with reset mappings *)
let generate_with_resets ~input_file ~output_file ~mappings =
  let regular_mappings = encode_resets mappings in
  Source_map_gen.generate ~input_file ~output_file ~mappings:regular_mappings
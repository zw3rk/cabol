(** Final UPLC pretty printer with complete source mapping *)

open Span_codegen_final
open Span_flatten_with_resets

let pp_term_final ~loc_map term =
  (* Generate code with final span tree *)
  let (code, root_span) = generate_final ~loc_map term in
  
  (* Flatten with reset mappings *)
  let flattened = flatten_with_resets root_span in
  
  (* Convert to position mappings *)
  let mappings = to_position_mappings flattened in
  
  (* Debug output if requested *)
  if Sys.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then begin
    Printf.eprintf "\n=== Final Span Tree ===\n";
    Format.eprintf "%a@." Span_tree.pp_span_tree root_span;
    
    Printf.eprintf "\n=== Flattened Mappings with Resets ===\n";
    List.iter (fun fm ->
      if fm.is_reset then
        Printf.eprintf "  %d:%d -> [RESET]\n"
          fm.position.line fm.position.column
      else
        match fm.mapping with
        | Some m ->
            let open Position_tracker in
            Printf.eprintf "  %d:%d -> %s:%d:%d%s\n"
              m.generated_pos.line
              m.generated_pos.column
              m.source_loc.Cabol_common.Ast.filename
              m.source_loc.line_start
              m.source_loc.col_start
              (match m.name with Some n -> Printf.sprintf " [%s]" n | None -> "")
        | None -> ()
    ) flattened
  end;
  
  (code, mappings)
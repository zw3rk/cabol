(** Enhanced UPLC pretty printer with comprehensive span-based source mapping *)

open Span_codegen_enhanced
open Span_to_sourcemap
open Span_viz_enhanced

let pp_term_enhanced ~loc_map term =
  (* Generate code with enhanced span tree *)
  let (code, root_span) = generate_with_enhanced_spans ~loc_map term in
  
  (* Convert span tree to mappings *)
  let mappings = span_tree_to_mappings root_span in
  
  (* Debug output if requested *)
  if Sys.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then begin
    Printf.eprintf "\n=== Enhanced Span Tree ===\n";
    print_span_tree_with_colors root_span;
    
    Printf.eprintf "\n=== Colored Output ===\n";
    let color_infos = build_span_colors root_span in
    let colored = colorize_with_spans code color_infos in
    Printf.eprintf "%s\n" colored;
    
    Printf.eprintf "\n=== Flattened Mappings ===\n";
    List.iter (fun m ->
      let open Position_tracker in
      Printf.eprintf "  %d:%d -> %s:%d:%d%s\n"
        m.generated_pos.line
        m.generated_pos.column
        m.source_loc.Cabol_common.Ast.filename
        m.source_loc.line_start
        m.source_loc.col_start
        (match m.name with Some n -> Printf.sprintf " [%s]" n | None -> "")
    ) mappings
  end;
  
  (code, mappings)
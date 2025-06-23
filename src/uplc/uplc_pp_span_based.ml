(** Span-based UPLC pretty printer with hierarchical source mapping *)

open Span_codegen
open Span_to_sourcemap

let pp_term_span_based ~loc_map term =
  (* Generate code with span tree *)
  let (code, root_span) = generate_with_spans ~loc_map term in
  
  (* Convert span tree to mappings *)
  let mappings = span_tree_to_mappings root_span in
  
  (* Debug output if requested *)
  if Sys.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then begin
    Printf.eprintf "\n=== Span Tree ===\n";
    Format.eprintf "%a@." Span_tree.pp_span_tree root_span;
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
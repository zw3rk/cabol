(** Stack-based span flattening with proper reset handling *)

open Span_tree_enhanced
open Cabol_common

type mapping_entry =
  | SourceMapping of {
      pos: position;
      loc: Ast.loc;
      name: string option;
      span_type: span_type;
    }
  | ResetMapping of {
      pos: position;
      parent_span: span;
    }

(* Stack entry for tracking context *)
type stack_entry = {
  span: span;
  entered_at: position;
}

(* Generate mappings from a span tree using stack-based algorithm *)
let flatten_with_stack root =
  let mappings = ref [] in
  let stack = ref [] in
  
  (* Add a mapping *)
  let add_mapping entry =
    mappings := entry :: !mappings
  in
  
  (* Enter a span *)
  let enter_span span pos =
    debug_print (Printf.sprintf "Entering span #%d at %s" 
      span.id (position_to_string pos));
    
    (* Add source mapping if span has source location and is not a bracket *)
    (match span.span_type with
     | Bracket _ -> ()  (* Don't create mappings for brackets *)
     | _ ->
         (match span.source_loc with
          | Some loc ->
              let name = match span.span_type with
                | Variable n -> Some n
                | Constant v -> Some (Printf.sprintf "const_%s" v)
                | Operator n -> Some n
                | _ -> None
              in
              add_mapping (SourceMapping {
                pos;
                loc;
                name;
                span_type = span.span_type;
              })
          | None -> ()));
    
    (* Push to stack *)
    stack := { span; entered_at = pos } :: !stack
  in
  
  (* Exit a span *)
  let exit_span span pos =
    debug_print (Printf.sprintf "Exiting span #%d at %s" 
      span.id (position_to_string pos));
    
    (* Pop from stack *)
    (match !stack with
     | [] -> 
         debug_print "Warning: exit_span called with empty stack"
     | entry :: rest when entry.span.id = span.id ->
         stack := rest;
         (* Add reset mapping only for meaningful spans with source locations *)
         (match span.span_type, rest with
          | Bracket _, _ -> ()  (* No reset for brackets *)
          | _, [] -> ()  (* Back to root, no reset needed *)
          | _, parent_entry :: _ when span.source_loc <> None ->
              (* Only add reset if this span had a source location *)
              add_mapping (ResetMapping {
                pos;
                parent_span = parent_entry.span;
              })
          | _, _ -> ())
     | _ ->
         debug_print (Printf.sprintf "Warning: span mismatch on exit (expected #%d)" 
           span.id))
  in
  
  (* Process spans in order *)
  let rec process_spans spans current_pos =
    match spans with
    | [] -> current_pos
    | span :: rest ->
        (* Check if we need to exit any spans before this one starts *)
        let rec exit_expired_spans pos =
          match !stack with
          | [] -> ()
          | entry :: _ when position_to_string entry.span.end_pos <= position_to_string pos 
                         && entry.span.end_pos <> entry.span.start_pos ->
              exit_span entry.span pos;
              exit_expired_spans pos
          | _ -> ()
        in
        
        (* Exit spans that end before this one starts *)
        exit_expired_spans span.start_pos;
        
        (* Enter this span *)
        enter_span span span.start_pos;
        
        (* Process children if any *)
        let next_pos = 
          if span.children <> [] then
            process_spans span.children span.start_pos
          else
            span.end_pos
        in
        
        (* Exit this span *)
        exit_span span span.end_pos;
        
        (* Continue with remaining spans *)
        process_spans rest next_pos
  in
  
  (* Start processing from root *)
  enter_span root root.start_pos;
  let _ = process_spans root.children root.start_pos in
  exit_span root root.end_pos;
  
  (* Return mappings in order *)
  List.rev !mappings

(* Convert mapping entries to position tracker format *)
let to_position_tracker_mappings entries =
  List.filter_map (function
    | SourceMapping { pos; loc; name; _ } ->
        Some {
          Position_tracker.generated_pos = {
            Position_tracker.line = pos.line;
            column = pos.column;
          };
          source_loc = loc;
          name;
        }
    | ResetMapping _ -> None  (* Resets are encoded differently *)
  ) entries

(* Debug print mappings *)
let debug_print_mappings entries =
  if Sys.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then begin
    Printf.eprintf "\n=== Flattened Mappings ===\n";
    List.iter (function
      | SourceMapping { pos; loc; name; span_type } ->
          Printf.eprintf "  %s -> %s:%d:%d [%s]%s\n"
            (position_to_string pos)
            loc.filename loc.line_start loc.col_start
            (span_type_to_string span_type)
            (match name with Some n -> Printf.sprintf " name=%s" n | None -> "")
      | ResetMapping { pos; parent_span } ->
          Printf.eprintf "  %s -> [RESET to span #%d: %s]\n"
            (position_to_string pos)
            parent_span.id
            (span_type_to_string parent_span.span_type)
    ) entries;
    Printf.eprintf "==========================\n\n"
  end
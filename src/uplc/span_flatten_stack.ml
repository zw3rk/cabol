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
let flatten_with_stack ~source_file:_ root =
  let mappings = ref [] in
  let stack = ref [] in
  
  (* Add a mapping *)
  let add_mapping entry =
    mappings := entry :: !mappings
  in
  
  (* Walk the active stack to find the nearest ancestor with a
     known source location. Used as a last-resort fallback when
     neither the span itself nor any of its descendants carried a
     loc through [propagate_locations]. *)
  let rec ancestor_loc = function
    | [] -> None
    | entry :: rest ->
        (match entry.span.source_loc with
         | Some _ as l -> l
         | None -> ancestor_loc rest)
  in
  (* Enter a span *)
  let enter_span span pos =
    debug_print (Printf.sprintf "Entering span #%d at %s"
      span.id (position_to_string pos));

    (* Add source mapping if not a bracket *)
    (match span.span_type with
     | Bracket _ -> ()  (* Don't create mappings for brackets *)
     | _ ->
         let loc = match span.source_loc with
           | Some loc -> loc
           | None ->
               (* Final fallback: borrow from an enclosing span. If
                  even the root has no loc, fall back to dummy — this
                  produces a column-only mapping that the encoder
                  treats as a continuation of the surrounding
                  segment, which is harmless. *)
               (match ancestor_loc !stack with
                | Some loc -> loc
                | None -> Ast.dummy_loc)
         in
         let name = match span.span_type with
           | Variable n -> Some n
           | Constant _ -> None  (* Don't generate const_ names *)
           | Operator n -> Some n
           | Expression "GOBACK RETURNING" -> Some "GOBACK RETURNING"
           | _ -> None
         in
         add_mapping (SourceMapping {
           pos;
           loc;
           name;
           span_type = span.span_type;
         }));
    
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
         (* Add reset mapping for meaningful spans *)
         (match span.span_type, rest with
          | Bracket _, _ -> ()  (* No reset for brackets *)
          | _, [] -> ()  (* Back to root, no reset needed *)
          | _, parent_entry :: _ ->
              (* Add reset to parent context *)
              add_mapping (ResetMapping {
                pos;
                parent_span = parent_entry.span;
              }))
     | _ ->
         debug_print (Printf.sprintf "Warning: span mismatch on exit (expected #%d)" 
           span.id))
  in
  
  (* Process spans in order *)
  let rec process_spans spans =
    match spans with
    | [] -> ()
    | span :: rest ->
        (* Enter this span *)
        enter_span span span.start_pos;
        
        (* Process children if any *)
        if span.children <> [] then
          process_spans span.children;
        
        (* Exit this span *)
        exit_span span span.end_pos;
        
        (* Continue with remaining spans *)
        process_spans rest
  in
  
  (* Start processing from root *)
  enter_span root root.start_pos;
  process_spans root.children;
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
          let parent_loc_str = match parent_span.source_loc with
            | Some loc -> Printf.sprintf "%s:%d:%d" loc.filename loc.line_start loc.col_start
            | None -> 
                (* For no-loc spans, try to infer the source file from other mappings *)
                match List.find_opt (function SourceMapping { loc; _ } -> loc.filename <> "" | _ -> false) entries with
                | Some (SourceMapping { loc; _ }) -> Printf.sprintf "%s:0:0" loc.filename
                | _ -> "unknown:0:0"
          in
          Printf.eprintf "  %s -> %s [RESET to span #%d: %s]\n"
            (position_to_string pos)
            parent_loc_str
            parent_span.id
            (span_type_to_string parent_span.span_type)
    ) entries;
    Printf.eprintf "==========================\n\n"
  end
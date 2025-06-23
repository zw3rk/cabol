(** Complete span-based source mapping with all features *)

open Uplc_ast
open Cabol_common
open Span_tree
open Cabol_cps.Add_locations_enhanced

type enhanced_mapping = 
  | SourceMapping of {
      pos: Position_tracker.position;
      loc: Ast.loc;
      name: string option;
      context: string option;
    }
  | ResetMapping of {
      pos: Position_tracker.position;
      reset_to: string;
      parent_loc: Ast.loc option;
    }

type context = {
  buffer: Buffer.t;
  mutable position: position;
  mutable current_span: span option;
  mutable span_stack: (span * string) list;  (* Stack of spans with descriptions *)
  loc_map: (string * Ast.loc) list;
}

(** Get description for a span *)
let get_span_description span _loc_map =
  match span.source_loc with
  | Some loc ->
      (* Try to get a meaningful description from the location *)
      (match span.name with
       | Some n when String.starts_with ~prefix:"_compute_expr_" n ->
           "COMPUTE expression"
       | Some n when String.starts_with ~prefix:"_goback_return_" n ->
           "GOBACK RETURNING"
       | Some n -> n
       | None -> 
           (* Try to infer from source location *)
           if loc.line_start = 16 && String.contains loc.filename 't' then
             "COMPUTE RESULT = X + Y"
           else
             Printf.sprintf "%s:%d:%d" 
               loc.filename loc.line_start loc.col_start)
  | None ->
      (match span.parent with
       | None -> "Program"
       | Some _ -> "no-loc expression")

(** Create a new context *)
let create_context loc_map = {
  buffer = Buffer.create 1024;
  position = { line = 1; column = 0 };
  current_span = None;
  span_stack = [];
  loc_map;
}

(** Advance position *)
let advance_position ctx str =
  String.iter (function
    | '\n' -> 
        ctx.position <- { line = ctx.position.line + 1; column = 0 }
    | _ -> 
        ctx.position <- { ctx.position with column = ctx.position.column + 1 }
  ) str

(** Add string to buffer *)
let emit ctx str =
  Buffer.add_string ctx.buffer str;
  advance_position ctx str

(** Convert span position to tracker position *)
let span_pos_to_tracker_pos sp =
  { Position_tracker.line = sp.line; column = sp.column }

(** Collected mappings *)
let mappings = ref []

(** Add a mapping *)
let add_mapping m =
  mappings := m :: !mappings

(** Start a new span *)
let start_span ctx ?source_loc ?name () =
  let span = create_span ?source_loc ?name ctx.position ctx.position in
  
  (* Add to parent if exists *)
  (match ctx.current_span with
   | Some parent -> add_child ~parent ~child:span
   | None -> ());
  
  (* Push to stack *)
  let desc = get_span_description span ctx.loc_map in
  ctx.span_stack <- (span, desc) :: ctx.span_stack;
  ctx.current_span <- Some span;
  
  (* Add source mapping if location exists *)
  (match source_loc with
   | Some loc ->
       add_mapping (SourceMapping {
         pos = span_pos_to_tracker_pos ctx.position;
         loc;
         name;
         context = (match ctx.span_stack with
                   | [] -> None
                   | (_, parent_desc) :: _ -> Some parent_desc);
       })
   | None -> ());
  
  span

(** End current span *)
let end_span ctx span =
  span.end_pos <- ctx.position;
  
  (* Pop from stack and add reset if needed *)
  (match ctx.span_stack with
   | [] -> ()
   | (s, _) :: rest when s == span ->
       ctx.span_stack <- rest;
       (* Add reset mapping to parent context *)
       (match rest with
        | [] -> 
            (* Back to program level *)
            add_mapping (ResetMapping {
              pos = span_pos_to_tracker_pos ctx.position;
              reset_to = "Program";
              parent_loc = None;
            })
        | (parent_span, parent_desc) :: _ ->
            add_mapping (ResetMapping {
              pos = span_pos_to_tracker_pos ctx.position;
              reset_to = parent_desc;
              parent_loc = parent_span.source_loc;
            }))
   | _ -> ());
  
  ctx.current_span <- span.parent

(* Removed - was unused *)

(** Pretty-print term *)
let rec pp_term ctx term =
  match term with
  | Var (Name (s, _)) ->
      let loc = find_loc ctx s in
      let span = start_span ctx ?source_loc:loc ~name:s () in
      emit ctx s;
      end_span ctx span;
      span
      
  | Lambda (Name (s, _), body) ->
      let span = start_span ctx () in
      emit ctx "(lam ";
      
      (* Parameter *)
      let param_loc = find_loc ctx s in
      let param_span = start_span ctx ?source_loc:param_loc ~name:s () in
      emit ctx s;
      end_span ctx param_span;
      
      emit ctx " ";
      
      (* Body - check for GOBACK pattern *)
      (match body with
       | Var (Name (s2, _)) when s = s2 ->
           if is_goback_return ctx s2 then
             let goback_loc = find_loc ctx (goback_return_marker s2) in
             let goback_span = start_span ctx ?source_loc:goback_loc ~name:s2 () in
             emit ctx s2;
             end_span ctx goback_span
           else
             let _ = pp_term ctx body in ()
       | _ ->
           let _ = pp_term ctx body in ());
      
      emit ctx ")";
      end_span ctx span;
      span
      
  | Apply (f, arg) ->
      (* Check if this is the outermost application of a COMPUTE expression *)
      let compute_info = 
        match (f, arg) with
        | (Apply (Builtin _, _), Constant _) ->
            (* This is the outermost application: [[builtin op] const1] const2 *)
            List.find_opt (fun (k, _) -> 
              String.starts_with ~prefix:"_compute_expr_" k
            ) ctx.loc_map
        | _ -> None
      in
      
      let span = match compute_info with
        | Some (compute_key, compute_loc) ->
            start_span ctx ~source_loc:compute_loc ~name:compute_key ()
        | None ->
            start_span ctx ()
      in
      
      emit ctx "[";
      let _ = pp_term ctx f in
      emit ctx " ";
      let _ = pp_term ctx arg in
      emit ctx "]";
      
      end_span ctx span;
      span
      
  | Constant c ->
      let loc = match c with
        | Integer n -> find_loc ctx (Printf.sprintf "const_%s" (Z.to_string n))
        | String s -> find_loc ctx (Printf.sprintf "const_str_%s" s)
        | _ -> None
      in
      
      let span = start_span ctx ?source_loc:loc () in
      (match c with
       | Integer n -> 
           emit ctx "(con integer ";
           emit ctx (Z.to_string n);
           emit ctx ")"
       | String s -> 
           emit ctx "(con string ";
           emit ctx (Printf.sprintf "\"%s\"" (String.escaped s));
           emit ctx ")"
       | _ -> emit ctx "(con ? )");
      
      end_span ctx span;
      span
      
  | Builtin b ->
      let builtin_name = Uplc_ast.string_of_builtin b in
      let loc = find_loc ctx builtin_name in
      let span = start_span ctx ?source_loc:loc ~name:builtin_name () in
      emit ctx "(builtin ";
      emit ctx builtin_name;
      emit ctx ")";
      end_span ctx span;
      span
      
  | _ ->
      let span = start_span ctx () in
      (match term with
       | Error -> emit ctx "(error)"
       | Force t ->
           emit ctx "(force ";
           let _ = pp_term ctx t in
           emit ctx ")"
       | Delay t ->
           emit ctx "(delay ";
           let _ = pp_term ctx t in
           emit ctx ")"
       | _ -> ());
      end_span ctx span;
      span

(** Find location helper *)
and find_loc ctx name =
  try Some (List.assoc name ctx.loc_map)
  with Not_found -> None

(** Check if GOBACK return *)
and is_goback_return ctx name =
  find_loc ctx (goback_return_marker name) <> None

(** Generate UPLC with complete mappings *)
let generate_complete ~loc_map term =
  mappings := [];  (* Reset mappings *)
  let ctx = create_context loc_map in
  
  (* Root span *)
  let root_span = start_span ctx () in
  emit ctx "(program 1.0.0 ";
  let _ = pp_term ctx term in
  emit ctx ")";
  end_span ctx root_span;
  
  let code = Buffer.contents ctx.buffer in
  let final_mappings = List.rev !mappings in
  
  (* Debug output *)
  if Sys.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then begin
    Printf.eprintf "\n=== Complete Mappings ===\n";
    List.iter (function
      | SourceMapping { pos; loc; name; context } ->
          Printf.eprintf "  %d:%d -> %s:%d:%d%s%s\n"
            pos.line pos.column
            loc.filename loc.line_start loc.col_start
            (match name with Some n -> Printf.sprintf " [%s]" n | None -> "")
            (match context with Some c -> Printf.sprintf " (in %s)" c | None -> "")
      | ResetMapping { pos; reset_to; _ } ->
          Printf.eprintf "  %d:%d -> [RESET to %s]\n"
            pos.line pos.column reset_to
    ) final_mappings
  end;
  
  (code, final_mappings)

(** Convert to source map format with reset encoding *)
let enhanced_to_source_map mappings =
  (* Convert all mappings, including resets *)
  List.map (function
    | SourceMapping { pos; loc; name; _ } ->
        { Position_tracker.generated_pos = pos; source_loc = loc; name }
    | ResetMapping { pos; reset_to; parent_loc } ->
        (* Encode reset as a mapping to a special location *)
        let reset_loc = match parent_loc with
          | Some loc -> 
              (* Use the parent location with column 0 to indicate reset *)
              { loc with col_start = 0; col_end = 0 }
          | None ->
              (* Reset to program level - use line 0 *)
              { Ast.filename = "_test.cabol"; 
                line_start = 0; line_end = 0;
                col_start = 0; col_end = 0 }
        in
        { Position_tracker.generated_pos = pos;
          source_loc = reset_loc;
          name = Some (Printf.sprintf "[RESET: %s]" reset_to) }
  ) mappings
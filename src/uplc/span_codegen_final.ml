(** Final span-based UPLC code generation with proper reset mappings *)

open Uplc_ast
open Cabol_common
open Span_tree
open Cabol_cps.Add_locations_enhanced

type context = {
  buffer: Buffer.t;
  mutable position: position;
  mutable current_span: span option;
  loc_map: (string * Ast.loc) list;
  mutable color_index: int;
  color_map: (string, string) Hashtbl.t;
}

(** Create a new context *)
let create_context loc_map = {
  buffer = Buffer.create 1024;
  position = { line = 1; column = 0 };
  current_span = None;
  loc_map;
  color_index = 0;
  color_map = Hashtbl.create 32;
}

(** Advance position based on string content *)
let advance_position ctx str =
  String.iter (function
    | '\n' -> 
        ctx.position <- { line = ctx.position.line + 1; column = 0 }
    | _ -> 
        ctx.position <- { ctx.position with column = ctx.position.column + 1 }
  ) str

(** Add string to buffer and update position *)
let emit ctx str =
  Buffer.add_string ctx.buffer str;
  advance_position ctx str

(** Start a new span *)
let start_span ctx ?source_loc ?name () =
  let span = create_span ?source_loc ?name ctx.position ctx.position in
  (match ctx.current_span with
   | Some parent -> add_child ~parent ~child:span
   | None -> ());
  ctx.current_span <- Some span;
  span

(** End the current span and create reset span if needed *)
let end_span ctx span =
  span.end_pos <- ctx.position;
  ctx.current_span <- span.parent;
  
  (* Create a reset span to return to parent color *)
  match span.parent with
  | Some _ ->
      (* Create a zero-width reset span *)
      let reset_span = create_span ctx.position ctx.position in
      (match span.parent with
       | Some p -> add_child ~parent:p ~child:reset_span
       | None -> ())
  | None -> ()

(** Emit with span tracking *)
let emit_with_span ctx ?source_loc ?name str =
  let span = start_span ctx ?source_loc ?name () in
  emit ctx str;
  end_span ctx span;
  span

(** Find location for an identifier *)
let find_loc ctx name =
  try Some (List.assoc name ctx.loc_map)
  with Not_found -> None

(** Find location for a constant *)
let find_const_loc ctx value =
  match value with
  | Integer n -> find_loc ctx (Printf.sprintf "const_%s" (Z.to_string n))
  | String s -> find_loc ctx (Printf.sprintf "const_str_%s" s)
  | _ -> None

(** Check if we're in a GOBACK RETURNING context *)
let is_goback_return ctx name =
  find_loc ctx (goback_return_marker name) <> None

(** Pretty-print a term with span tracking *)
let rec pp_term ctx term =
  match term with
  | Var (Name (s, _)) ->
      let loc = find_loc ctx s in
      emit_with_span ctx ?source_loc:loc ~name:s s
      
  | Var (DeBruijn i) ->
      emit_with_span ctx (Printf.sprintf "_%d" i)
      
  | Lambda (Name (s, _), body) ->
      let span = start_span ctx () in
      emit ctx "(lam ";
      
      (* First occurrence - parameter declaration *)
      let param_loc = find_loc ctx s in
      let _param_span = emit_with_span ctx ?source_loc:param_loc ~name:s s in
      
      emit ctx " ";
      
      (* Handle body - check for GOBACK RETURNING pattern *)
      (match body with
       | Var (Name (s2, _)) when s = s2 ->
           (* This is (lam RESULT RESULT) pattern *)
           if is_goback_return ctx s2 then
             (* Use GOBACK RETURNING location *)
             let goback_loc = find_loc ctx (goback_return_marker s2) in
             let _ = emit_with_span ctx ?source_loc:goback_loc ~name:s2 s2 in
             ()
           else
             (* Regular variable reference *)
             let _ = pp_term ctx body in
             ()
       | _ ->
           let _ = pp_term ctx body in
           ());
      
      emit ctx ")";
      end_span ctx span;
      span
      
  | Lambda (DeBruijn i, body) ->
      let span = start_span ctx () in
      emit ctx "(lam ";
      emit ctx (Printf.sprintf "_%d" i);
      emit ctx " ";
      let _ = pp_term ctx body in
      emit ctx ")";
      end_span ctx span;
      span
      
  | Apply (f, arg) ->
      (* Check if this is a COMPUTE expression *)
      let compute_loc = 
        match f with
        | Apply (Apply (Builtin _, _), _) ->
            (* This might be part of a COMPUTE expression *)
            List.find_opt (fun (k, _) -> 
              String.starts_with ~prefix:"_compute_expr_" k
            ) ctx.loc_map
        | _ -> None
      in
      
      let span = start_span ctx ?source_loc:(Option.map snd compute_loc) () in
      emit ctx "[";
      let _ = pp_term ctx f in
      emit ctx " ";
      let _ = pp_term ctx arg in
      emit ctx "]";
      end_span ctx span;
      span
      
  | Constant c ->
      let loc = find_const_loc ctx c in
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
       | Bool b -> 
           emit ctx "(con bool ";
           emit ctx (if b then "True" else "False");
           emit ctx ")"
       | Unit -> 
           emit ctx "(con unit ())"
       | _ -> 
           emit ctx "(con ? )");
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
      
  | Error ->
      emit_with_span ctx "(error)"
      
  | Force t ->
      let span = start_span ctx () in
      emit ctx "(force ";
      let _ = pp_term ctx t in
      emit ctx ")";
      end_span ctx span;
      span
      
  | Delay t ->
      let span = start_span ctx () in
      emit ctx "(delay ";
      let _ = pp_term ctx t in
      emit ctx ")";
      end_span ctx span;
      span

(** Generate UPLC code with proper span tracking *)
let generate_final ~loc_map term =
  let ctx = create_context loc_map in
  
  (* Create root span for the entire program *)
  let root_span = start_span ctx () in
  
  emit ctx "(program 1.0.0 ";
  let _ = pp_term ctx term in
  emit ctx ")";
  
  end_span ctx root_span;
  
  (Buffer.contents ctx.buffer, root_span)
(** Span-based UPLC code generation with hierarchical source mapping *)

open Uplc_ast
open Cabol_common
open Span_tree

type context = {
  buffer: Buffer.t;
  mutable position: position;
  mutable current_span: span option;
  loc_map: (string * Ast.loc) list;
}

(** Create a new context *)
let create_context loc_map = {
  buffer = Buffer.create 1024;
  position = { line = 1; column = 0 };
  current_span = None;
  loc_map;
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

(** End the current span *)
let end_span ctx span =
  span.end_pos <- ctx.position;
  ctx.current_span <- span.parent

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
      emit ctx s;
      emit ctx " ";
      let _ = pp_term ctx body in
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
      let span = start_span ctx () in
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

(** Generate UPLC code with span tree *)
let generate_with_spans ~loc_map term =
  let ctx = create_context loc_map in
  
  (* Create root span for the entire program *)
  let root_span = start_span ctx () in
  
  emit ctx "(program 1.0.0 ";
  let _ = pp_term ctx term in
  emit ctx ")";
  
  end_span ctx root_span;
  
  (Buffer.contents ctx.buffer, root_span)
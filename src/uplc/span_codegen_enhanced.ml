(** Enhanced span-based UPLC code generation with better color management *)

open Uplc_ast
open Cabol_common
open Span_tree

type context = {
  buffer: Buffer.t;
  mutable position: position;
  mutable current_span: span option;
  loc_map: (string * Ast.loc) list;
  mutable color_index: int;
  color_map: (string, string) Hashtbl.t;
}

(** ANSI colors for visualization *)
let colors = [|
  "\027[91m"; (* bright red *)
  "\027[92m"; (* bright green *)
  "\027[93m"; (* bright yellow *)
  "\027[94m"; (* bright blue *)
  "\027[95m"; (* bright magenta *)
  "\027[96m"; (* bright cyan *)
  "\027[31m"; (* red *)
  "\027[32m"; (* green *)
  "\027[33m"; (* yellow *)
  "\027[34m"; (* blue *)
  "\027[35m"; (* magenta *)
  "\027[36m"; (* cyan *)
|]

let get_color idx = colors.(idx mod Array.length colors)

(** Get or create a color for a span *)
let get_span_color ctx span =
  let key = match span.source_loc with
    | Some loc -> Printf.sprintf "%s:%d:%d" 
        loc.Cabol_common.Ast.filename loc.Cabol_common.Ast.line_start loc.Cabol_common.Ast.col_start
    | None -> Printf.sprintf "no-loc-%d-%d-%d-%d" 
        span.start_pos.line span.start_pos.column 
        span.end_pos.line span.end_pos.column
  in
  try Hashtbl.find ctx.color_map key
  with Not_found ->
    let color = get_color ctx.color_index in
    ctx.color_index <- ctx.color_index + 1;
    Hashtbl.add ctx.color_map key color;
    color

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
  (* Assign color immediately *)
  let _color = get_span_color ctx span in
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
      
      (* Check if this is a GOBACK RETURNING case *)
      let param_loc = find_loc ctx s in
      let _param_span = emit_with_span ctx ?source_loc:param_loc ~name:s s in
      
      emit ctx " ";
      
      (* Special handling for (lam RESULT RESULT) pattern from GOBACK *)
      (match body with
       | Var (Name (s2, _)) when s = s2 ->
           (* This is the return value from GOBACK RETURNING *)
           let return_loc = find_loc ctx s2 in
           let _ = emit_with_span ctx ?source_loc:return_loc ~name:s2 s2 in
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

(** Generate UPLC code with enhanced span tree *)
let generate_with_enhanced_spans ~loc_map term =
  let ctx = create_context loc_map in
  
  (* Create root span for the entire program *)
  let root_span = start_span ctx () in
  
  emit ctx "(program 1.0.0 ";
  let _ = pp_term ctx term in
  emit ctx ")";
  
  end_span ctx root_span;
  
  (Buffer.contents ctx.buffer, root_span)
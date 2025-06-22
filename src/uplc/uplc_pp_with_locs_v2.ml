(** UPLC pretty printer with location tracking from UPLC AST with locations *)

open Uplc_ast
open Uplc_loc_ast
open Cabol_cps

let pp_uplc_with_locs term_with_locs =
  let tracker = Position_tracker.create () in
  let buf = Buffer.create 1024 in
  
  (* Helper to add string and track position *)
  let add_string s =
    Buffer.add_string buf s;
    Position_tracker.advance tracker s
  in
  
  (* Pretty print with tracking, using locations from the AST *)
  let rec pp_term_loc term =
    (* Add mapping if location is available *)
    (match Loc_wrapper.loc_of term with
     | Some loc -> 
         (* Debug: print location info *)
         Printf.eprintf "Found location: line %d-%d, col %d-%d\n" 
            loc.Cabol_common.Ast.line_start loc.Cabol_common.Ast.line_end
            loc.Cabol_common.Ast.col_start loc.Cabol_common.Ast.col_end;
         Position_tracker.add_mapping tracker loc
     | None -> ());
    
    match Loc_wrapper.value_of term with
    | Var (Name (s, _)) ->
        add_string s
    | Var (DeBruijn i) ->
        add_string (Printf.sprintf "_%d" i)
    | Lambda (Name (s, _), body) ->
        add_string "(lam ";
        add_string s;
        add_string " ";
        pp_term_loc body;
        add_string ")"
    | Lambda (DeBruijn i, body) ->
        add_string "(lam ";
        add_string (Printf.sprintf "_%d" i);
        add_string " ";
        pp_term_loc body;
        add_string ")"
    | Apply (f, arg) ->
        add_string "[";
        pp_term_loc f;
        add_string " ";
        pp_term_loc arg;
        add_string "]"
    | Constant c ->
        add_string (match c with
          | Integer n -> Printf.sprintf "(con integer %s)" (Z.to_string n)
          | String s -> Printf.sprintf "(con string \"%s\")" (String.escaped s)
          | Bool b -> Printf.sprintf "(con bool %s)" (if b then "True" else "False")
          | Unit -> "(con unit ())"
          | _ -> "(con ?)")
    | Builtin b ->
        add_string "(builtin ";
        add_string (string_of_builtin b);
        add_string ")"
    | Error ->
        add_string "(error)"
    | Force t ->
        add_string "(force ";
        pp_term_loc t;
        add_string ")"
    | Delay t ->
        add_string "(delay ";
        pp_term_loc t;
        add_string ")"
  in
  
  add_string "(program 1.0.0\n";
  pp_term_loc term_with_locs;
  add_string ")";
  
  (Buffer.contents buf, Position_tracker.get_mappings tracker)
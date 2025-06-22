(** UPLC pretty printer with location tracking *)

open Uplc_ast

let pp_term_with_locs ~loc_map term =
  let tracker = Position_tracker.create () in
  let buf = Buffer.create 1024 in
  
  (* Helper to add string and track position *)
  let add_string s =
    Buffer.add_string buf s;
    Position_tracker.advance tracker s
  in
  
  (* Try to find location for a name *)
  let find_loc name_str =
    try Some (List.assoc name_str loc_map)
    with Not_found -> None
  in
  
  (* Pretty print with tracking *)
  let rec pp_term = function
    | Var (Name (s, _)) ->
        (* Track variable reference *)
        (match find_loc s with
         | Some loc -> Position_tracker.add_mapping tracker ~name:s loc
         | None -> ());
        add_string s
    | Var (DeBruijn i) ->
        add_string (Printf.sprintf "_%d" i)
    | Lambda (Name (s, _), body) ->
        add_string "(lam ";
        add_string s;
        add_string " ";
        pp_term body;
        add_string ")"
    | Lambda (DeBruijn i, body) ->
        add_string "(lam ";
        add_string (Printf.sprintf "_%d" i);
        add_string " ";
        pp_term body;
        add_string ")"
    | Apply (f, arg) ->
        add_string "[";
        pp_term f;
        add_string " ";
        pp_term arg;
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
        add_string (Uplc_ast.string_of_builtin b);
        add_string ")"
    | Error ->
        add_string "(error)"
    | Force t ->
        add_string "(force ";
        pp_term t;
        add_string ")"
    | Delay t ->
        add_string "(delay ";
        pp_term t;
        add_string ")"
  in
  
  add_string "(program 1.0.0\n";
  pp_term term;
  add_string ")";
  
  (Buffer.contents buf, Position_tracker.get_mappings tracker)
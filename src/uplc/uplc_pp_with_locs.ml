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
  
  (* Track locations for special markers *)
  let track_special_markers s =
    (* Check if this is a statement marker *)
    if String.length s > 7 && String.sub s 0 7 = "_stmt_" then
      match find_loc s with
      | Some loc -> Position_tracker.add_mapping tracker ~name:s loc
      | None -> ()
    else if String.length s > 9 && String.sub s 0 9 = "_compute_" then
      match find_loc s with
      | Some loc -> Position_tracker.add_mapping tracker ~name:s loc  
      | None -> ()
    else if String.length s > 6 && String.sub s 0 6 = "_move_" then
      match find_loc s with
      | Some loc -> Position_tracker.add_mapping tracker ~name:s loc
      | None -> ()
  in
  
  (* Pretty print with tracking *)
  let rec pp_term = function
    | Var (Name (s, _)) ->
        (* Track variable reference *)
        (match find_loc s with
         | Some loc -> Position_tracker.add_mapping tracker ~name:s loc
         | None -> ());
        track_special_markers s;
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
        (* Track builtin operations *)
        add_string "(builtin ";
        let builtin_name = Uplc_ast.string_of_builtin b in
        (* Check if we have a location for this builtin *)
        (match find_loc builtin_name with
         | Some loc -> 
             Position_tracker.add_mapping tracker ~name:builtin_name loc
         | None -> ());
        add_string builtin_name;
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
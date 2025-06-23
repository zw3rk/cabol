(** Comprehensive UPLC pretty printer with full position tracking *)

open Uplc_ast
open Cabol_common

type token_type =
  | TokOpenParen
  | TokCloseParen
  | TokOpenBracket
  | TokCloseBracket
  | TokKeyword of string
  | TokIdentifier of string
  | TokInteger of Z.t
  | TokString of string

(** Context for tracking statement origins *)
type tracking_context = {
  loc_map : (string * Ast.loc) list;
  current_stmt_loc : Ast.loc option;
}

let pp_term_comprehensive ~loc_map term =
  let tracker = Position_tracker.create () in
  let buf = Buffer.create 1024 in
  
  (* Track the current statement location based on context *)
  let ctx = ref { loc_map; current_stmt_loc = None } in
  
  (* Helper to add string and track position *)
  let add_string s =
    Buffer.add_string buf s;
    Position_tracker.advance tracker s
  in
  
  (* Add string with location tracking *)
  let add_with_loc s loc =
    Position_tracker.add_mapping tracker loc;
    (* Debug output *)
    if Sys.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then
      Printf.eprintf "  → generating text: \"%s\"\n" s;
    add_string s
  in
  
  (* Add string with location and name tracking *)
  let add_with_loc_and_name s loc name =
    Position_tracker.add_mapping tracker ~name loc;
    (* Debug output *)
    if Sys.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then
      Printf.eprintf "  → generating text: \"%s\" with name: %s\n" s name;
    add_string s
  in
  
  (* Try to find location for an identifier *)
  let find_loc name =
    try Some (List.assoc name !ctx.loc_map)
    with Not_found -> None
  in
  
  (* Track tokens based on context *)
  let track_token tok =
    match tok with
    | TokKeyword "addInteger" | TokKeyword "subtractInteger" 
    | TokKeyword "multiplyInteger" | TokKeyword "divideInteger" ->
        (* Arithmetic operations - try to find from loc_map *)
        let builtin_name = match tok with TokKeyword s -> s | _ -> "" in
        (match find_loc builtin_name with
         | Some loc -> add_with_loc_and_name builtin_name loc builtin_name
         | None -> add_string builtin_name)
    | TokIdentifier name ->
        (* Variable reference *)
        (match find_loc name with
         | Some loc -> add_with_loc name loc
         | None -> add_string name)
    | TokInteger n -> 
        (* Check if this constant has a source location *)
        let const_key = Printf.sprintf "const_%s" (Z.to_string n) in
        (match find_loc const_key with
         | Some loc -> 
             (* This constant came from a MOVE statement *)
             Position_tracker.add_mapping tracker loc;
             if Sys.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then
               Printf.eprintf "  → generating integer: \"%s\" (key: %s)\n" (Z.to_string n) const_key;
             add_string (Z.to_string n)
         | None -> 
             if Sys.getenv_opt "CABOL_DEBUG_SOURCEMAP" <> None then
               Printf.eprintf "  → generating integer: \"%s\" (no location for key: %s)\n" (Z.to_string n) const_key;
             add_string (Z.to_string n))
    | TokString s -> 
        (* Check if this string constant has a source location *)
        let const_key = Printf.sprintf "const_str_%s" s in
        (match find_loc const_key with
         | Some loc -> 
             Position_tracker.add_mapping tracker loc;
             add_string (Printf.sprintf "\"%s\"" (String.escaped s))
         | None -> add_string (Printf.sprintf "\"%s\"" (String.escaped s)))
    | TokKeyword s -> add_string s
    | TokOpenParen -> add_string "("
    | TokCloseParen -> add_string ")"
    | TokOpenBracket -> add_string "["
    | TokCloseBracket -> add_string "]"
  in
  
  (* Pretty print with comprehensive tracking *)
  let rec pp_term = function
    | Var (Name (s, _)) ->
        track_token (TokIdentifier s)
    | Var (DeBruijn i) ->
        add_string (Printf.sprintf "_%d" i)
    | Lambda (Name (s, _), body) ->
        track_token TokOpenParen;
        track_token (TokKeyword "lam");
        add_string " ";
        track_token (TokIdentifier s);
        add_string " ";
        pp_term body;
        track_token TokCloseParen
    | Lambda (DeBruijn i, body) ->
        track_token TokOpenParen;
        track_token (TokKeyword "lam");
        add_string " ";
        add_string (Printf.sprintf "_%d" i);
        add_string " ";
        pp_term body;
        track_token TokCloseParen
    | Apply (f, arg) ->
        track_token TokOpenBracket;
        pp_term f;
        add_string " ";
        pp_term arg;
        track_token TokCloseBracket
    | Constant c ->
        (match c with
         | Integer n -> 
             (* Check if this integer constant has a source location *)
             let const_key = Printf.sprintf "const_%s" (Z.to_string n) in
             (match find_loc const_key with
              | Some loc ->
                  (* Map the entire (con integer n) expression *)
                  Position_tracker.add_mapping tracker loc;
                  add_string "(con integer ";
                  add_string (Z.to_string n);
                  add_string ")";
                  (* Add termination mapping after the expression *)
                  Position_tracker.add_termination_mapping tracker
              | None ->
                  track_token TokOpenParen;
                  track_token (TokKeyword "con");
                  add_string " ";
                  track_token (TokKeyword "integer");
                  add_string " ";
                  add_string (Z.to_string n);
                  track_token TokCloseParen)
         | String s -> 
             (* Check if this string constant has a source location *)
             let const_key = Printf.sprintf "const_str_%s" s in
             (match find_loc const_key with
              | Some loc ->
                  Position_tracker.add_mapping tracker loc;
                  add_string "(con string ";
                  add_string (Printf.sprintf "\"%s\"" (String.escaped s));
                  add_string ")";
                  (* Add termination mapping after the expression *)
                  Position_tracker.add_termination_mapping tracker
              | None ->
                  track_token TokOpenParen;
                  track_token (TokKeyword "con");
                  add_string " ";
                  track_token (TokKeyword "string");
                  add_string " ";
                  add_string (Printf.sprintf "\"%s\"" (String.escaped s));
                  track_token TokCloseParen)
         | Bool b -> 
             track_token TokOpenParen;
             track_token (TokKeyword "con");
             add_string " ";
             track_token (TokKeyword "bool");
             add_string " ";
             add_string (if b then "True" else "False");
             track_token TokCloseParen
         | Unit -> 
             track_token TokOpenParen;
             track_token (TokKeyword "con");
             add_string " ";
             track_token (TokKeyword "unit");
             add_string " ";
             track_token TokOpenParen;
             track_token TokCloseParen;
             track_token TokCloseParen
         | _ -> 
             track_token TokOpenParen;
             track_token (TokKeyword "con");
             add_string " ? ";
             track_token TokCloseParen)
    | Builtin b ->
        let builtin_name = Uplc_ast.string_of_builtin b in
        (* Check if this builtin has a source location *)
        (match find_loc builtin_name with
         | Some loc ->
             (* Map the entire (builtin ...) expression to the source location *)
             Position_tracker.add_mapping tracker ~name:builtin_name loc;
             add_string "(builtin ";
             add_string builtin_name;
             add_string ")";
             (* Add termination mapping after the expression *)
             Position_tracker.add_termination_mapping tracker
         | None ->
             track_token TokOpenParen;
             track_token (TokKeyword "builtin");
             add_string " ";
             add_string builtin_name;
             track_token TokCloseParen)
    | Error ->
        track_token TokOpenParen;
        track_token (TokKeyword "error");
        track_token TokCloseParen
    | Force t ->
        track_token TokOpenParen;
        track_token (TokKeyword "force");
        add_string " ";
        pp_term t;
        track_token TokCloseParen
    | Delay t ->
        track_token TokOpenParen;
        track_token (TokKeyword "delay");
        add_string " ";
        pp_term t;
        track_token TokCloseParen
  in
  
  add_string "(program 1.0.0 ";
  pp_term term;
  add_string ")";
  
  (Buffer.contents buf, Position_tracker.get_mappings tracker)
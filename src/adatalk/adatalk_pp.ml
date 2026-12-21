let is_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')

(** AdaTalk pretty-printer. Always prints disambiguating parentheses
    around binary/keyword sub-expressions so the output re-parses to
    the same tree under Smalltalk-80 precedence. *)
open Adatalk_ast

let prec_of = function
  | EAssign _ -> 0
  | ECascade _ -> 1
  | ESend { sel; _ } ->
      if sel <> "" && String.contains sel ':' then 2
      else if sel <> "" && not (is_alpha sel.[0] || sel.[0] = '_')
      then 3
      else 4
  | EReturn _ -> 0
  | _ -> 5

let rec pp_expr ctx e =
  let s = pp_node e in
  if prec_of e.e_node < ctx then "(" ^ s ^ ")" else s

and pp_node e =
  match e.e_node with
  | EInt n -> Z.to_string n
  | EStr s ->
      "'" ^ (String.split_on_char '\'' s |> String.concat "''") ^ "'"
  | ESym s ->
      let plain =
        let is_id_start c = is_alpha c || c = '_'
        and is_id_char c = is_alpha c || (c >= '0' && c <= '9') || c = '_'
        in
        let part_ok t =
          let n = String.length t in
          n > 0
          && is_id_start t.[0]
          && (let rec go i = i >= n || (is_id_char t.[i] && go (i + 1)) in
              go 1)
        in
        (match String.split_on_char ':' s with
        | [] -> false
        | parts ->
            let core =
              match List.rev parts with
              | "" :: rev_parts -> List.rev rev_parts
              | _ -> parts
            in
            core <> [] && List.for_all part_ok core)
        && not (String.contains s ' ')
      in
      if plain then "#" ^ s
      else "#'" ^ (String.split_on_char '\'' s |> String.concat "''") ^ "'"
  | EBool b -> if b then "true" else "false"
  | ENil -> "nil"
  | EChar n -> "$" ^ String.make 1 (Char.chr n)
  | EVar n -> n
  | ESelf -> "self"
  | ESuper -> "super"
  | EBlockLit blk ->
      let params =
        match blk.blk_params with
        | [] -> ""
        | ps -> String.concat " " (List.map (fun p -> ":" ^ p) ps) ^ " | "
      in
      let body = pp_stmts blk.blk_body in
      "[ " ^ params ^ body ^ " ]"
  | EArrayLit xs ->
      "{ " ^ String.concat ". " (List.map (pp_expr 0) xs) ^ " }"
  | ESend { recv; sel; args } -> pp_send recv sel args
  | ECascade { recv; first_sel; first_args; rest } ->
      let first =
        if first_sel = "" then pp_expr 5 recv else pp_send recv first_sel first_args
      in
      let tail =
        List.map
          (fun (sel, args, _) ->
            if args = [] && not (selector_is_binary sel) then sel
            else if selector_is_binary sel then
              sel ^ " " ^ pp_expr 4 (List.hd args)
            else pp_keyword_tail sel args)
          rest
      in
      String.concat "; " (first :: tail)
  | EAssign (name, rhs) -> name ^ " := " ^ pp_expr 0 rhs
  | EReturn inner -> "^ " ^ pp_expr 0 inner

and selector_is_binary sel =
  sel <> "" && not (is_alpha sel.[0] || sel.[0] = '_')

and pp_keyword_tail sel args =
  (* sel like "checkPaidTo:atLeast:" with args in order *)
  let parts = String.split_on_char ':' sel in
  let parts = List.filter (fun p -> p <> "") parts in
  let rec go ps xs =
    match ps, xs with
    | [], [] -> ""
    | p :: ps', x :: xs' ->
        let sep = if ps' = [] && xs' = [] then " " else " " in
        p ^ ": " ^ pp_expr 3 x ^ sep ^ go ps' xs'
    | _ -> ""
  in
  String.trim (go parts args)

and pp_send recv sel args =
  let r = pp_expr 5 recv in
  if args = [] then
    (if selector_is_binary sel then r ^ " " ^ sel
     else if sel = "" then r
     else r ^ " " ^ sel)
  else if selector_is_binary sel then
    r ^ " " ^ sel ^ " " ^ pp_expr 4 (List.hd args)
  else r ^ " " ^ pp_keyword_tail sel args

and pp_stmts stmts =
  match stmts with
  | [] -> ""
  | [ s ] -> pp_expr 0 s
  | s :: rest -> pp_expr 0 s ^ ". " ^ pp_stmts rest

let pp_method m =
  let header =
    if m.m_params = [] then m.m_selector
    else if selector_is_binary m.m_selector then
      m.m_selector ^ " " ^ List.hd m.m_params
    else begin
      let parts =
        String.split_on_char ':' m.m_selector
        |> List.filter (fun p -> p <> "")
      in
      String.concat " "
        (List.map2 (fun p a -> p ^ ":" ^ a) parts m.m_params)
    end
  in
  let temps =
    match m.m_temps with
    | [] -> ""
    | ts -> " | " ^ String.concat " " ts ^ " |"
  in
  let body = pp_stmts m.m_body in
  header ^ temps
  ^ (if body = "" then "" else "\n    " ^ body)
  ^ "\n"

let pp_class c =
  let ivars = String.concat " " c.c_ivars in
  let uses =
    match c.c_uses with
    | [] -> ""
    | us ->
        String.concat ""
          (List.map (fun u -> "\n    uses: #" ^ u) us)
  in
  Printf.sprintf "%s subclass: #%s%s\n    instanceVariableNames: '%s'\n    classVariableNames: ''\n    poolDictionaries: ''\n    category: 'AdaTalk'\n!\n"
    c.c_super c.c_name uses ivars

let pp_protocol p =
  let sels =
    String.concat ". " (List.map (fun s -> "#" ^ s) p.p_selectors)
  in
  Printf.sprintf "Trait %s protocol: #%s requires: { %s } !\n"
    p.p_name p.p_name sels

let to_string prog =
  let buf = Buffer.create 1024 in
  List.iter (fun c -> Buffer.add_string buf (pp_class c)) prog.prog_classes;
  List.iter (fun p -> Buffer.add_string buf (pp_protocol p)) prog.prog_protocols;
  List.iter
    (fun group ->
      match group with
      | [] -> ()
      | m :: _ ->
          Buffer.add_string buf
            (Printf.sprintf "!%s methodsFor: '%s'!\n" m.m_class m.m_category);
          let rec print_methods = function
            | [] -> ()
            | [ mm ] -> Buffer.add_string buf (pp_method mm)
            | mm :: rest ->
                Buffer.add_string buf (pp_method mm);
                Buffer.add_string buf "!\n";
                print_methods rest
          in
          print_methods group;
          Buffer.add_string buf "! !\n")
    prog.prog_methods;
  Buffer.contents buf

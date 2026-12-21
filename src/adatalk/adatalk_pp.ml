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
  | ESend { recv; sel = "->"; args = [ arg ] } -> (
      match recv.e_node with
      | EBlockLit blk when blk.blk_params = [] -> (
          match blk.blk_body with
          | [ { e_node = ESym n; _ } ] -> "#" ^ n ^ " -> " ^ pp_expr 4 arg
          | [ { e_node = EVar n; _ } ] -> "#" ^ n ^ " -> " ^ pp_expr 4 arg
          | _ -> pp_send recv "->" [ arg ])
      | ESym n -> "#" ^ n ^ " -> " ^ pp_expr 4 arg
      | EVar n -> "#" ^ n ^ " -> " ^ pp_expr 4 arg
      | _ -> pp_send recv "->" [ arg ])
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

let pp_method_header m =
  if m.m_params = [] then m.m_selector
  else if selector_is_binary m.m_selector then
    m.m_selector ^ " " ^ List.hd m.m_params
  else begin
    let parts =
      String.split_on_char ':' m.m_selector
      |> List.filter (fun p -> p <> "")
    in
    String.concat " " (List.map2 (fun p a -> p ^ ":" ^ a) parts m.m_params)
  end

let pp_stmts_lines stmts =
  String.concat ".\n        " (List.map (pp_expr 0) stmts)

(** Modern block method: [header [ | temps | body ]], indented. *)
let pp_method_block m =
  let temps =
    match m.m_temps with
    | [] -> ""
    | ts -> "| " ^ String.concat " " ts ^ " |\n        "
  in
  let body = pp_stmts_lines m.m_body in
  "    " ^ pp_method_header m ^ " [\n        " ^ temps ^ body ^ "\n    ]\n"

let pp_method m =
  let temps =
    match m.m_temps with
    | [] -> ""
    | ts -> " | " ^ String.concat " " ts ^ " |"
  in
  let body = pp_stmts m.m_body in
  pp_method_header m ^ temps
  ^ (if body = "" then "" else "\n    " ^ body)
  ^ "\n"

(* ---- spec-method extraction for modern datum/redeemer/params ---- *)

let sym_of = function
  | { e_node = ESym s; _ } -> Some s
  | { e_node = EVar s; _ } -> Some s
  | _ -> None

let int_of = function
  | { e_node = EInt n; _ } ->
      (try Some (Z.to_int n) with _ -> None)
  | _ -> None

let builder_msgs e =
  let rest_msgs rest = List.map (fun (s, a, _) -> (s, a)) rest in
  match e.e_node with
  | ECascade { recv; first_sel; first_args; rest } -> (
      let tail =
        (if first_sel = "" then [] else [ (first_sel, first_args) ])
        @ rest_msgs rest
      in
      (match recv.e_node with
      | EVar b -> Some (b, tail)
      | ESend { recv = { e_node = EVar b; _ }; sel = s0; args = a0; _ } ->
          Some (b, (s0, a0) :: tail)
      | _ -> None))
  | ESend { recv = { e_node = EVar b; _ }; sel; args; _ } ->
      Some (b, [ (sel, args) ])
  | _ -> None

type spec_decl =
  | DatumRecord of string * int * (string * expr) list
  | DatumOpaque of string
  | RedeemerVariant of string * (string * int * (string * expr) list) list
  | RedeemerOpaque of string
  | ParamsDecl of (string * expr) list

let extract_spec m =
  if m.m_params <> [] || m.m_temps <> [] then None
  else
    let body_e =
      match m.m_body with
      | [ { e_node = EReturn e; _ } ] -> Some e
      | [ e ] -> Some e
      | _ -> None
    in
    match body_e with
    | None -> None
    | Some e -> (
        match builder_msgs e with
        | None -> None
        | Some (builder, msgs) -> (
            let field_of sel args =
              match sel, args with
              | "field:type:", [ f; t ] -> (
                  match sym_of f with Some fn -> Some (fn, t) | None -> None)
              | "param:type:", [ f; t ] -> (
                  match sym_of f with Some fn -> Some (fn, t) | None -> None)
              | _ -> None
            in
            let ok_tail = function
              | [] -> true
              | [ ("yourself", []) ] -> true
              | _ -> false
            in
            match m.m_selector, builder with
            | "datumSpec", "RecordSpec" -> (
                let rec fields_of = function
                  | [] -> Some []
                  | [ ("yourself", []) ] -> Some []
                  | (sel, args) :: rest -> (
                      match field_of sel args with
                      | Some f -> (
                          match fields_of rest with
                          | Some fs -> Some (f :: fs)
                          | None -> None)
                      | None -> None)
                in
                (match msgs with
                | ("named:tag:", [ n; t ]) :: rest -> (
                    match sym_of n, int_of t, fields_of rest with
                    | Some name, Some tag, Some fields ->
                        Some (DatumRecord (name, tag, fields))
                    | _ -> None)
                | ("named:", [ n ]) :: ("tag:", [ t ]) :: rest -> (
                    match sym_of n, int_of t, fields_of rest with
                    | Some name, Some tag, Some fields ->
                        Some (DatumRecord (name, tag, fields))
                    | _ -> None)
                | _ -> None))
            | "datumSpec", "OpaqueSpec" -> (
                match msgs with
                | ("named:", [ n ]) :: rest when ok_tail rest -> (
                    match sym_of n with
                    | Some name -> Some (DatumOpaque name)
                    | None -> None)
                | _ -> None)
            | "redeemerSpec", "VariantSpec" -> (
                let rec arms_of acc cur = function
                  | [] -> (
                      match cur with
                      | None -> None
                      | Some (an, tag, fs) -> Some (List.rev ((an, tag, fs) :: acc)))
                  | [ ("yourself", []) ] -> (
                      match cur with
                      | None -> None
                      | Some (an, tag, fs) -> Some (List.rev ((an, tag, fs) :: acc)))
                  | ("arm:tag:", [ a; t ]) :: rest -> (
                      match sym_of a, int_of t with
                      | Some an, Some tag ->
                          arms_of
                            (match cur with
                            | None -> acc
                            | Some (an0, tag0, fs0) -> (an0, tag0, fs0) :: acc)
                            (Some (an, tag, [])) rest
                      | _ -> None)
                  | ("arm:tag:field:type:", [ a; t; f; ft ]) :: rest -> (
                      match sym_of a, int_of t, field_of "field:type:" [ f; ft ] with
                      | Some an, Some tag, Some fld ->
                          arms_of
                            (match cur with
                            | None -> acc
                            | Some (an0, tag0, fs0) -> (an0, tag0, fs0) :: acc)
                            (Some (an, tag, [ fld ])) rest
                      | _ -> None)
                  | ("arm:", [ a ]) :: rest -> (
                      match sym_of a with
                      | Some an ->
                          arms_of
                            (match cur with
                            | None -> acc
                            | Some (an0, tag0, fs0) -> (an0, tag0, fs0) :: acc)
                            (Some (an, List.length acc, [])) rest
                      | None -> None)
                  | (sel, args) :: rest -> (
                      match cur, field_of sel args with
                      | Some (an, tag, fs), Some fld ->
                          arms_of acc (Some (an, tag, fs @ [ fld ])) rest
                      | _ -> None)
                in
                (match msgs with
                | ("named:", [ n ]) :: rest -> (
                    match sym_of n, arms_of [] None rest with
                    | Some name, Some arms when arms <> [] ->
                        Some (RedeemerVariant (name, arms))
                    | _ -> None)
                | ("named:tag:", [ n; _t ]) :: rest -> (
                    match sym_of n, arms_of [] None rest with
                    | Some name, Some arms when arms <> [] ->
                        Some (RedeemerVariant (name, arms))
                    | _ -> None)
                | _ -> None))
            | "redeemerSpec", "OpaqueSpec" -> (
                match msgs with
                | ("named:", [ n ]) :: rest when ok_tail rest -> (
                    match sym_of n with
                    | Some name -> Some (RedeemerOpaque name)
                    | None -> None)
                | _ -> None)
            | "paramsSpec", "ParamSpec" -> (
                let rec params_of = function
                  | [] -> Some []
                  | [ ("yourself", []) ] -> Some []
                  | (sel, args) :: rest -> (
                      match field_of sel args with
                      | Some f -> (
                          match params_of rest with
                          | Some fs -> Some (f :: fs)
                          | None -> None)
                      | None -> None)
                in
                (match msgs with
                | ("named:", [ _n ]) :: rest -> (
                    match params_of rest with
                    | Some fields -> Some (ParamsDecl fields)
                    | None -> None)
                | ("named:tag:", [ _n; _t ]) :: rest -> (
                    match params_of rest with
                    | Some fields -> Some (ParamsDecl fields)
                    | None -> None)
                | _ -> None))
            | _ -> None))

let pp_spec_type e =
  match e.e_node with
  | ESym s -> s
  | EVar s -> s
  | _ -> "(" ^ pp_expr 0 e ^ ")"

let pp_typed_fields fields =
  String.concat ""
    (List.map
       (fun (fn, ft) -> "        " ^ fn ^ " : " ^ pp_spec_type ft ^ ".\n")
       fields)

let pp_spec_decl = function
  | DatumRecord (name, tag, fields) ->
      "    datum " ^ name ^ " tag: " ^ string_of_int tag ^ " [\n        "
      ^ pp_typed_fields fields ^ "    ]\n"
  | DatumOpaque name -> "    datum " ^ name ^ " opaque.\n"
  | RedeemerVariant (name, arms) ->
      let pp_arm (an, tag, fields) =
        let fs =
          match fields with
          | [] -> ""
          | _ ->
              " fields: ("
              ^ String.concat ", "
                  (List.map (fun (fn, ft) -> fn ^ " : " ^ pp_spec_type ft) fields)
              ^ ")"
        in
        "        " ^ an ^ " tag: " ^ string_of_int tag ^ fs ^ ".\n"
      in
      "    redeemer " ^ name ^ " [\n" ^ String.concat "" (List.map pp_arm arms)
      ^ "    ]\n"
  | RedeemerOpaque name -> "    redeemer " ^ name ^ " opaque.\n"
  | ParamsDecl fields ->
      "    params [\n        " ^ pp_typed_fields fields ^ "    ]\n"

let pp_protocol p =
  let sels =
    String.concat ". " (List.map (fun s -> "#" ^ s) p.p_selectors)
  in
  Printf.sprintf "Trait %s protocol: #%s requires: { %s } !\n"
    p.p_name p.p_name sels

let to_string prog =
  let buf = Buffer.create 1024 in
  let all = all_methods prog in
  let class_names =
    let from_classes = List.map (fun c -> c.c_name) prog.prog_classes in
    let orphans =
      List.fold_left
        (fun acc m ->
          if List.mem m.m_class from_classes || List.mem m.m_class acc then acc
          else acc @ [ m.m_class ])
        [] all
    in
    from_classes @ orphans
  in
  List.iter
    (fun cname ->
      let cdef = List.find_opt (fun c -> c.c_name = cname) prog.prog_classes in
      let (super_name, uses) =
        match cdef with
        | Some c -> (c.c_super, c.c_uses)
        | None -> ("Validator", [])
      in
      let methods = List.filter (fun m -> m.m_class = cname) all in
      let classified =
        List.map (fun m -> (m, extract_spec m)) methods
      in
      let pick = function
        | Some (ParamsDecl _) -> 0
        | Some (DatumRecord _ | DatumOpaque _) -> 1
        | Some (RedeemerVariant _ | RedeemerOpaque _) -> 2
        | _ -> 3
      in
      let ordered =
        List.stable_sort
          (fun (_, a) (_, b) -> compare (pick a) (pick b))
          classified
      in
      Buffer.add_string buf
        (super_name ^ " subclass: " ^ cname ^ " [\n");
      List.iter
        (fun u -> Buffer.add_string buf ("    uses: #" ^ u ^ "\n")) uses;
      let emitted_spec = ref false in
      List.iter
        (fun (m, spec) ->
          match spec with
          | Some decl ->
              emitted_spec := true;
              Buffer.add_string buf (pp_spec_decl decl)
          | None -> Buffer.add_string buf (pp_method_block m))
        ordered;
      ignore !emitted_spec;
      Buffer.add_string buf "]\n")
    class_names;
  List.iter (fun p -> Buffer.add_string buf (pp_protocol p)) prog.prog_protocols;
  Buffer.contents buf

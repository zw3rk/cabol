(** Minimal Obj-uplC pretty printer for the [parse] verb. *)
open Obj_uplc_ast

let rec string_of_expr e =
  match e.e_kind with
  | EInt z -> Z.to_string z
  | EHex h -> "0x" ^ h
  | EStr s -> Printf.sprintf "%S" s
  | EBool true -> "true"
  | EBool false -> "false"
  | EVar n -> n
  | EField (r, f) -> string_of_expr r ^ "." ^ f
  | EMsgSend (r, parts, args, _) ->
      let sel =
        match parts with
        | [ p ] when args = [] -> p
        | _ -> String.concat ":" parts ^ ":"
      in
      let _ = sel in
      let rec go parts args =
        match (parts, args) with
        | [ p ], [] -> p
        | p :: ps, a :: rest -> p ^ ":" ^ string_of_expr a ^ " " ^ go ps rest
        | [], [] -> ""
        | p :: ps, [] -> p ^ go ps []
        | [], _ :: _ -> ""
      in
      "[" ^ string_of_expr r ^ " " ^ go parts args ^ "]"
  | EEncode a -> "@encode(" ^ string_of_expr a ^ ")"
  | EDecode (ty, a) -> "@decode(" ^ string_of_ty ty ^ ", " ^ string_of_expr a ^ ")"
  | ERecordLit (n, fs) ->
      "@" ^ n ^ " { "
      ^ String.concat ", "
          (List.map (fun (f, fe) -> "." ^ f ^ " = " ^ string_of_expr fe) fs)
      ^ " }"
  | EVariantLit (n, _, args) ->
      if args = [] then "@" ^ n
      else
        "@" ^ n ^ "("
        ^ String.concat ", " (List.map string_of_expr args)
        ^ ")"
  | EUnop (Neg, a) -> "-" ^ string_of_expr a
  | EUnop (Not, a) -> "!" ^ string_of_expr a
  | EBinop (op, a, b) ->
      let s =
        match op with
        | Add -> "+"
        | Sub -> "-"
        | Mul -> "*"
        | Div -> "/"
        | Mod -> "%"
        | Eq -> "=="
        | Neq -> "!="
        | Lt -> "<"
        | Lte -> "<="
        | Gt -> ">"
        | Gte -> ">="
        | And -> "&&"
        | Or -> "||"
      in
      "(" ^ string_of_expr a ^ " " ^ s ^ " " ^ string_of_expr b ^ ")"

let rec string_of_stmt s =
  match s.s_kind with
  | SDecl (ty, n, e) -> string_of_ty ty ^ " " ^ n ^ " = " ^ string_of_expr e ^ ";\n"
  | SAssign (n, e, _) -> n ^ " = " ^ string_of_expr e ^ ";\n"
  | SRequire e -> "require(" ^ string_of_expr e ^ ");\n"
  | SReturn None -> "return;\n"
  | SReturn (Some e) -> "return " ^ string_of_expr e ^ ";\n"
  | SExpr e -> string_of_expr e ^ ";\n"
  | SBlock ss ->
      "{\n" ^ String.concat "" (List.map string_of_stmt ss) ^ "}\n"
  | SBreak -> "break;\n"
  | SContinue -> "continue;\n"
  | SIf (c, t, e) ->
      "if (" ^ string_of_expr c ^ ") {\n"
      ^ String.concat "" (List.map string_of_stmt t)
      ^ "}"
      ^ (match e with
         | Some e ->
             " else {\n" ^ String.concat "" (List.map string_of_stmt e) ^ "}"
         | None -> "")
      ^ "\n"
  | SSwitch (c, arms, def) ->
      "switch (" ^ string_of_expr c ^ ") {\n"
      ^ String.concat ""
          (List.map
             (fun a ->
                let binders =
                  match a.sa_binders with
                  | [] -> ""
                  | bs ->
                      "("
                      ^ String.concat ", "
                          (List.map
                             (fun (b : switch_binder) ->
                               (match b.sb_ty with
                               | Some t -> string_of_ty t ^ " "
                               | None -> "")
                               ^ b.sb_name)
                             bs)
                      ^ ")"
                in
                "case @" ^ a.sa_name ^ binders ^ ": "
                ^ String.concat "" (List.map string_of_stmt a.sa_body)
                ^ "\n")
             arms)
      ^ (match def with
         | Some ds ->
             "default: " ^ String.concat "" (List.map string_of_stmt ds) ^ "\n"
         | None -> "")
      ^ "}\n"
  | SForIn (ty, n, c, body) ->
      "for (" ^ string_of_ty ty ^ " " ^ n ^ " in " ^ string_of_expr c ^ ") {\n"
      ^ String.concat "" (List.map string_of_stmt body)
      ^ "}\n"

let string_of_method m =
  let params =
    match m.m_params with
    | [] -> ""
    | _ ->
        let rec go parts params =
          match (parts, params) with
          | [ p ], [ (ty, n, _) ] -> p ^ ":(" ^ string_of_ty ty ^ ")" ^ n
          | p :: ps, (ty, n, _) :: rest ->
              p ^ ":(" ^ string_of_ty ty ^ ")" ^ n ^ " " ^ go ps rest
          | _ -> ""
        in
        go m.m_parts m.m_params
  in
  let sel =
    if m.m_params = [] then
      (match m.m_parts with p :: _ -> p | [] -> "")
    else params
  in
  "- (" ^ string_of_ty m.m_ret ^ ")" ^ sel ^ " {\n"
  ^ String.concat "" (List.map string_of_stmt m.m_body)
  ^ "}\n"

let string_of_decl = function
  | TType td -> (
      match td.d_kind with
      | DRecord { tag; fields } ->
          Printf.sprintf "@record(%d) %s {\n%s}\n" tag td.d_name
            (String.concat ""
               (List.map
                  (fun f ->
                     "  " ^ string_of_ty f.f_ty ^ " " ^ f.f_name ^ ";\n")
                  fields))
      | DVariant { arms } ->
          "@variant " ^ td.d_name ^ " {\n"
          ^ String.concat ""
              (List.map
                 (fun a ->
                    "  " ^ a.a_name
                    ^ (if a.a_fields = [] then ""
                       else
                         "("
                         ^ String.concat ", "
                             (List.map
                                (fun f ->
                                   string_of_ty f.f_ty ^ " " ^ f.f_name)
                                a.a_fields)
                         ^ ")")
                    ^ " = " ^ string_of_int a.a_tag ^ "\n")
                 arms)
          ^ "}\n"
      | DOpaque -> "@opaque " ^ td.d_name ^ ";\n")
  | TParams (fs, _) ->
      "@params {\n"
      ^ String.concat ""
          (List.map (fun f -> "  " ^ string_of_ty f.f_ty ^ " " ^ f.f_name ^ ";\n") fs)
      ^ "}\n"
  | TValidator v ->
      "@validator("
      ^ (match v.v_purpose with Some p -> p | None -> "")
      ^ ") " ^ v.v_name ^ "\n"
      ^ (if v.v_methods = [] then ""
         else
           "@implementation " ^ v.v_name ^ "\n"
           ^ String.concat "" (List.map string_of_method v.v_methods)
           ^ "@end\n")
  | TImpl (name, ms, _) ->
      "@implementation " ^ name ^ "\n"
      ^ String.concat "" (List.map string_of_method ms)
      ^ "@end\n"

let program_to_string prog =
  String.concat "" (List.map string_of_decl prog.prog_decls)

let to_string = program_to_string

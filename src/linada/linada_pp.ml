(** LinAda pretty-printer (round-trip: pp output re-parses). *)
open Linada_ast

let cap_str = function
  | None -> ""
  | Some CapLinear -> "linear "
  | Some CapAffine -> "affine "
  | Some CapCopy -> "copy "

let ty_str = string_of_ty

let escape_str s =
  let b = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | '\n' -> Buffer.add_string b "\\n"
      | '\t' -> Buffer.add_string b "\\t"
      | '\r' -> Buffer.add_string b "\\r"
      | c ->
          let n = Char.code c in
          if n < 0x20 || n >= 0x7f then
            Buffer.add_string b
              (Printf.sprintf "\\x%02x" n)
          else Buffer.add_char b c)
    s;
  Buffer.contents b

let rec expr_str e =
  let rec go e =
    match e.e_kind with
    | EInt z -> Z.to_string z
    | EHex s -> "0x" ^ s
    | EStr s -> "\"" ^ escape_str s ^ "\""
    | EBool true -> "true"
    | EBool false -> "false"
    | EVar n -> n
    | ENone _ -> "None"
    | ESome x -> "Some(" ^ go x ^ ")"
    | EField (b, f) -> go b ^ "." ^ f
    | ECall (f, args) ->
        go f ^ "(" ^ String.concat ", " (List.map go args) ^ ")"
    | EDecode (t, x) -> "decode<" ^ ty_str t ^ ">(" ^ go x ^ ")"
    | EListLit xs -> "[" ^ String.concat ", " (List.map go xs) ^ "]"
    | ETupleLit xs -> "(" ^ String.concat ", " (List.map go xs) ^ ")"
    | ERecordLit (n, fs) ->
        n ^ " { "
        ^ String.concat ", "
            (List.map (fun (f, x) -> f ^ ": " ^ go x) fs)
        ^ " }"
    | EBinop (op, l, r) ->
        let s =
          match op with
          | Add -> " + " | Sub -> " - " | Mul -> " * " | Div -> " / "
          | Mod -> " % " | Eq -> " == " | Neq -> " != " | Lt -> " < "
          | Lte -> " <= " | Gt -> " > " | Gte -> " >= " | And -> " && "
          | Or -> " || "
        in
        "(" ^ go l ^ s ^ go r ^ ")"
    | EUnop (Neg, x) -> "(-" ^ go x ^ ")"
    | EUnop (Not, x) -> "(!" ^ go x ^ ")"
    | EUnop (Borrow, x) -> "(&" ^ go x ^ ")"
    | EIf (c, t, el) ->
        "if " ^ go c ^ " " ^ block_str t ^ " else " ^ block_str el
    | ERange (lo, hi, incl) ->
        go lo ^ (if incl then "..=" else "..") ^ go hi
  and block_str ss = "{ " ^ String.concat " " (List.map stmt_str ss) ^ " }"
  and stmt_str s =
    match s.s_kind with
    | SLet { name; annot; is_mut; value } ->
        "let " ^ (if is_mut then "mut " else "") ^ name
        ^ (match annot with Some t -> ": " ^ ty_str t | None -> "")
        ^ " = " ^ expr_str value ^ ";"
    | SDestructure { type_name; binders; value } ->
        "let " ^ type_name ^ " { "
        ^ String.concat ", "
            (List.map
               (fun (f, b) -> if f = b then f else f ^ " as " ^ b)
               binders)
        ^ " } = " ^ expr_str value ^ ";"
    | SRequire e -> "require(" ^ expr_str e ^ ");"
    | SReturn e -> "return " ^ expr_str e ^ ";"
    | SExpr e -> expr_str e ^ ";"
    | SAssign (n, e) -> n ^ " := " ^ expr_str e ^ ";"
    | SIf (c, t, None) -> "if " ^ expr_str c ^ " " ^ block_str t
    | SIf (c, t, Some el) ->
        "if " ^ expr_str c ^ " " ^ block_str t ^ " else " ^ block_str el
    | SMatch (scrut, arms) ->
        "match " ^ expr_str scrut ^ " { "
        ^ String.concat " "
            (List.map
               (fun a ->
                 a.ma_name
                 ^ (if a.ma_binders = [] then ""
                    else "(" ^ String.concat ", " a.ma_binders ^ ")")
                 ^ " => " ^ block_str a.ma_body)
               arms)
        ^ " }"
    | SFor (v, coll, body) ->
        "for " ^ v ^ " in " ^ expr_str coll ^ " " ^ block_str body
  in
  go e

let rec stmt_str s =
  (* re-bind through the same printer used inside expressions *)
  match s.s_kind with
  | SLet { name; annot; is_mut; value } ->
      "let " ^ (if is_mut then "mut " else "") ^ name
      ^ (match annot with Some t -> ": " ^ ty_str t | None -> "")
      ^ " = " ^ expr_str value ^ ";"
  | SDestructure { type_name; binders; value } ->
      "let " ^ type_name ^ " { "
      ^ String.concat ", "
          (List.map (fun (f, b) -> if f = b then f else f ^ " as " ^ b) binders)
      ^ " } = " ^ expr_str value ^ ";"
  | SRequire e -> "require(" ^ expr_str e ^ ");"
  | SReturn e -> "return " ^ expr_str e ^ ";"
  | SExpr e -> expr_str e ^ ";"
  | SAssign (n, e) -> n ^ " := " ^ expr_str e ^ ";"
  | SIf (c, t, None) -> "if " ^ expr_str c ^ " { " ^ String.concat " " (List.map stmt_str t) ^ " }"
  | SIf (c, t, Some el) ->
      "if " ^ expr_str c ^ " { " ^ String.concat " " (List.map stmt_str t)
      ^ " } else { " ^ String.concat " " (List.map stmt_str el) ^ " }"
  | SMatch (scrut, arms) ->
      "match " ^ expr_str scrut ^ " { "
      ^ String.concat " "
          (List.map
             (fun a ->
               a.ma_name
               ^ (if a.ma_binders = [] then ""
                  else "(" ^ String.concat ", " a.ma_binders ^ ")")
               ^ " => { " ^ String.concat " " (List.map stmt_str a.ma_body) ^ " }")
             arms)
      ^ " }"
  | SFor (v, coll, body) ->
      "for " ^ v ^ " in " ^ expr_str coll ^ " { "
      ^ String.concat " " (List.map stmt_str body) ^ " }"

let block_str ss = "{ " ^ String.concat " " (List.map stmt_str ss) ^ " }"

let param_str p =
  (if p.p_borrow then "&" else "") ^ p.p_name ^ ": " ^ ty_str p.p_ty

let field_str f = f.f_name ^ ": " ^ ty_str f.f_ty

let type_decl_str d =
  match d.d_kind with
  | DRecord { tag; fields; cap } ->
      cap_str cap ^ "record " ^ d.d_name ^ " @" ^ string_of_int tag ^ " { "
      ^ String.concat ", " (List.map field_str fields) ^ " }"
  | DVariant { arms; cap } ->
      cap_str cap ^ "variant " ^ d.d_name ^ " { "
      ^ String.concat ", "
          (List.map
             (fun a ->
               a.a_name ^ " @" ^ string_of_int a.a_tag
               ^ (if a.a_fields = [] then ""
                  else "(" ^ String.concat ", " (List.map field_str a.a_fields) ^ ")"))
             arms)
      ^ " }"
  | DAlias { aliased; range } ->
      "type " ^ d.d_name ^ " = " ^ ty_str aliased
      ^ (match range with
        | Some (lo, hi) ->
            " range " ^ Z.to_string lo ^ ".." ^ Z.to_string hi
        | None -> "")
      ^ ";"
  | DOpaque -> "opaque " ^ d.d_name ^ ";"

let fn_str f =
  "fn " ^ f.fn_name ^ "("
  ^ String.concat ", " (List.map param_str f.fn_params) ^ ")"
  ^ (match f.fn_return with Some t -> " -> " ^ ty_str t | None -> "")
  ^ " " ^ block_str f.fn_body

let const_str c =
  "const " ^ c.c_name
  ^ (match c.c_ty with Some t -> ": " ^ ty_str t | None -> "")
  ^ " = " ^ expr_str c.c_value ^ ";"

let entry_str e =
  e.e_purpose ^ " " ^ e.e_name ^ "("
  ^ String.concat ", " (List.map param_str e.e_params) ^ ") -> Bool "
  ^ block_str e.e_body

let validator_str v =
  "validator " ^ v.v_name ^ " {\n"
  ^ (if v.v_params = [] then ""
     else "params { "
          ^ String.concat ", " (List.map param_str v.v_params) ^ " }\n")
  ^ String.concat "\n"
      (List.map type_decl_str v.v_types
       @ List.map fn_str v.v_fns
       @ List.map const_str v.v_consts
       @ List.map entry_str v.v_entries
       @ List.map
           (fun i ->
             "invariant " ^ i.i_name ^ "("
             ^ String.concat ", " (List.map param_str i.i_params)
             ^ ") -> Bool " ^ block_str i.i_body)
           v.v_invariants)
  ^ "\n}\n"

let program_to_string prog =
  String.concat "\n"
    (List.map
       (function
         | TValidator v -> validator_str v
         | TType d -> type_decl_str d
         | TFn f -> fn_str f
         | TConst c -> const_str c)
       prog.prog_decls)
  ^ "\n"

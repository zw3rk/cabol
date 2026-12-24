(** SPADA canonical pretty-printer. [parse -> pp -> parse] is idempotent
    and token-identical up to parentheses. *)
open Spada_ast

let prec_of = function
  | E_binary (("and" | "or" | "xor" | "and then" | "or else"), _, _) -> 1
  | E_binary (("=" | "/=" | "<" | "<=" | ">" | ">="), _, _) -> 2
  | E_membership _ -> 2
  | E_binary ("&", _, _) -> 3
  | E_binary (("+" | "-"), _, _) -> 4
  | E_binary (("*" | "/" | "mod" | "rem"), _, _) -> 5
  | E_unary (("-" | "+"), _) -> 4
  | E_unary _ -> 7
  | E_binary ("**", _, _) -> 8
  | _ -> 9

let is_logical e =
  match e.e_node with
  | E_binary (("and" | "or" | "xor" | "and then" | "or else"), _, _) -> true
  | _ -> false

let rec pp_expr outer e =
  let s = pp_expr_inner e in
  if prec_of e.e_node < outer then "(" ^ s ^ ")" else s

and pp_arg a =
  match a.arg_name with
  | Some n -> n ^ " => " ^ pp_expr 0 a.arg_expr
  | None -> pp_expr 0 a.arg_expr

and pp_args args = String.concat ", " (List.map pp_arg args)

and pp_choice = function
  | M_range (lo, hi) -> pp_expr 0 lo ^ " .. " ^ pp_expr 0 hi
  | M_expr e -> pp_expr 0 e

and pp_expr_inner e =
  match e.e_node with
  | E_int z -> Z.to_string z
  | E_str s -> "\"" ^ String.concat "\"\"" (String.split_on_char '"' s) ^ "\""
  | E_name n -> n
  | E_hex h -> "Hex (\"" ^ h ^ "\")"
  | E_field (b, f, _) -> pp_expr 9 b ^ "." ^ f
  | E_apply (f, args) -> pp_expr 9 f ^ " (" ^ pp_args args ^ ")"
  | E_qualified_agg { q_ty; q_args } -> q_ty.tn_name ^ "'(" ^ pp_args q_args ^ ")"
  | E_aggregate args -> "(" ^ pp_args args ^ ")"
  | E_unary (op, x) ->
      let p = if op = "-" || op = "+" then 5 else 7 in
      op ^ " " ^ pp_expr p x
  | E_binary (op, l, r) ->
      let p = prec_of e.e_node in
      let wrap_logical sub = if is_logical sub then "(" ^ pp_expr 0 sub ^ ")" else pp_expr p sub in
      wrap_logical l ^ " " ^ op ^ " " ^ pp_expr (p + 1) r
  | E_membership { m_expr; m_neg; m_choices } ->
      pp_expr 3 m_expr ^ (if m_neg then " not in " else " in ")
      ^ String.concat " | " (List.map pp_choice m_choices)
  | E_attr { at_base; at_attr; _ } -> pp_expr 9 at_base ^ "'" ^ at_attr
  | E_if_expr (branches, els) ->
      let parts =
        match branches with
        | [] -> "if True then " ^ pp_expr 0 els
        | (c0, v0) :: rest ->
            let head = "(if " ^ pp_expr 0 c0 ^ " then " ^ pp_expr 0 v0 in
            let tail =
              List.fold_left
                (fun acc (c, v) -> acc ^ " elsif " ^ pp_expr 0 c ^ " then " ^ pp_expr 0 v)
                head rest
            in
            tail ^ " else " ^ pp_expr 0 els ^ ")"
      in
      parts
  | E_case_expr { ce_scrut; ce_arms } ->
      "(case " ^ pp_expr 0 ce_scrut ^ " is "
      ^ String.concat " "
          (List.map
             (fun (chs, v, _) ->
               "when " ^ String.concat " | " (List.map pp_choice chs) ^ " => " ^ pp_expr 0 v)
             ce_arms)
      ^ ")"
  | E_quant q ->
      let hdr =
        if q.q_all then "(for all " else "(for some "
      in
      let range =
        match q.q_range, q.q_coll with
        | Some (lo, hi), _ -> " in " ^ pp_expr 0 lo ^ " .. " ^ pp_expr 0 hi ^ " => "
        | None, Some c -> " of " ^ pp_expr 0 c ^ " => "
        | None, None -> " => "
      in
      hdr ^ q.q_var ^ range ^ pp_expr 0 q.q_body ^ ")"

let rec pp_stmt_list indent stmts =
  String.concat "\n" (List.map (pp_stmt indent) stmts)

and pp_stmt indent s =
  let pad = String.make (indent * 2) ' ' in
  match s.s_node with
  | S_null -> pad ^ "null;"
  | S_return None -> pad ^ "return;"
  | S_return (Some e) -> pad ^ "return " ^ pp_expr 0 e ^ ";"
  | S_assign { target; value } -> pad ^ pp_expr 0 target ^ " := " ^ pp_expr 0 value ^ ";"
  | S_call e -> pad ^ pp_expr 0 e ^ ";"
  | S_pragma (n, args, _) ->
      pad ^ "pragma " ^ n
      ^ (match args with [] -> "" | _ -> " (" ^ String.concat ", " (List.map (pp_expr 0) args) ^ ")")
      ^ ";"
  | S_if { branches; else_body } ->
      let btxt =
        match branches with
        | [] -> pad ^ "null;"
        | (c0, b0) :: rest ->
            let head = pad ^ "if " ^ pp_expr 0 c0 ^ " then\n" ^ pp_stmt_list (indent + 1) b0 in
            let mid =
              List.fold_left
                (fun acc (c, b) ->
                  acc ^ "\n" ^ pad ^ "elsif " ^ pp_expr 0 c ^ " then\n" ^ pp_stmt_list (indent + 1) b)
                head rest
            in
            (match else_body with
             | Some eb ->
                 mid ^ "\n" ^ pad ^ "else\n" ^ pp_stmt_list (indent + 1) eb ^ "\n" ^ pad ^ "end if;"
             | None -> mid ^ "\n" ^ pad ^ "end if;")
      in
      btxt
  | S_case { scrut; arms } ->
      pad ^ "case " ^ pp_expr 0 scrut ^ " is\n"
      ^ String.concat "\n"
          (List.map
             (fun a ->
               let ch =
                 String.concat " | "
                   (List.map
                      (function
                        | C_lit (n, _) -> n
                        | C_range (lo, hi) -> pp_expr 0 lo ^ " .. " ^ pp_expr 0 hi
                        | C_others _ -> "others")
                      a.ca_choices)
               in
               pad ^ "  when " ^ ch ^ " =>\n" ^ pp_stmt_list (indent + 2) a.ca_body)
             arms)
      ^ "\n" ^ pad ^ "end case;"
  | S_for_range { var; var_span = _; reverse; lo; hi; body } ->
      pad ^ "for " ^ var ^ " in " ^ (if reverse then "reverse " else "")
      ^ pp_expr 0 lo ^ " .. " ^ pp_expr 0 hi ^ " loop\n"
      ^ pp_stmt_list (indent + 1) body ^ "\n" ^ pad ^ "end loop;"
  | S_for_of { var; var_span = _; coll; body } ->
      pad ^ "for " ^ var ^ " of " ^ pp_expr 0 coll ^ " loop\n"
      ^ pp_stmt_list (indent + 1) body ^ "\n" ^ pad ^ "end loop;"

let dummy_expr : expr =
  { e_node = E_int Z.zero;
    e_span =
      { Cabol_backend.Diagnostic.filename = ""; line_start = 0; col_start = 0;
        line_end = 0; col_end = 0 } }

let pp_aspect_value = function
  | A_none -> ""
  | A_expr e -> " => " ^ pp_expr 0 e
  | A_list es -> " => (" ^ String.concat ", " (List.map (pp_expr 0) es) ^ ")"
  | A_named entries ->
      " => ("
      ^ String.concat ", "
          (List.map
             (fun (k, v, _) ->
               k
               ^ (match v with
                  | A_none -> ""
                  | A_expr e -> " => " ^ pp_expr 0 e
                  | A_list es -> " => (" ^ String.concat ", " (List.map (pp_expr 0) es) ^ ")"
                  | A_named _ -> " => " ^ pp_expr 0 dummy_expr))
             entries)
      ^ ")"

let pp_aspects aspects =
  match aspects with
  | [] -> ""
  | _ ->
      " with "
      ^ String.concat ", "
          (List.map (fun a -> a.asp_name ^ pp_aspect_value a.asp_value) aspects)

let pp_field_decl f =
  String.concat ", " f.f_names ^ " : " ^ f.f_ty.tn_name ^ ";"

let rec pp_decl d =
  match d with
  | Type_decl { t_name; t_def; t_disc; t_aspects; _ } ->
      let disc =
        match t_disc with
        | Some (dn, dty, _) -> " (" ^ dn ^ " : " ^ dty.tn_name ^ ")"
        | None -> ""
      in
      let body =
        match t_def with
        | Range_def { lo; hi } -> "range " ^ pp_expr 0 lo ^ " .. " ^ pp_expr 0 hi
        | Enum_def lits -> "(" ^ String.concat ", " lits ^ ")"
        | Record_def { fields; is_null } ->
            if is_null then "null record"
            else
              "record\n"
              ^ String.concat "\n" (List.map (fun f -> "  " ^ pp_field_decl f) fields)
              ^ "\nend record"
        | Discriminated_def { disc_name; common_fields; arms; _ } ->
            let head =
              match common_fields with
              | [] -> "record\n"
              | _ ->
                  "record\n"
                  ^ String.concat "\n" (List.map (fun f -> "  " ^ pp_field_decl f) common_fields)
                  ^ "\n"
            in
            head ^ "  case " ^ disc_name ^ " is\n"
            ^ String.concat "\n"
                (List.map
                   (fun a ->
                     "    when "
                     ^ (if a.va_is_others then "others"
                        else String.concat " | " a.va_choices)
                     ^ " =>\n"
                     ^ (match a.va_fields with
                        | [] -> "      null;"
                        | fs ->
                            String.concat "\n"
                              (List.map (fun f -> "      " ^ pp_field_decl f) fs)))
                   arms)
            ^ "\n  end case;\nend record"
        | Derived_def { base; lo; hi } ->
            "new " ^ base.tn_name
            ^ (match lo, hi with
               | Some l, Some h -> " range " ^ pp_expr 0 l ^ " .. " ^ pp_expr 0 h
               | _ -> "")
        | Array_def { index_ty; index_lo; index_hi; elem_ty } ->
            "array (" ^ index_ty.tn_name
            ^ (match index_lo, index_hi with
              | Some l, Some h ->
                  " range " ^ pp_expr 0 l ^ " .. " ^ pp_expr 0 h
              | _ -> "")
            ^ ") of " ^ elem_ty.tn_name
      in
      "type " ^ t_name ^ disc ^ " is " ^ body ^ pp_aspects t_aspects ^ ";"
  | Subtype_decl { s_name; s_base; s_range; s_aspects; _ } ->
      "subtype " ^ s_name ^ " is " ^ s_base.tn_name
      ^ (match s_range with
         | Some (lo, hi) -> " range " ^ pp_expr 0 lo ^ " .. " ^ pp_expr 0 hi
         | None -> "")
      ^ pp_aspects s_aspects ^ ";"
  | Enum_use_decl { eu_ty; eu_map; _ } ->
      "for " ^ eu_ty.tn_name ^ " use ("
      ^ String.concat ", "
          (List.map (fun (orig, _, v, _) -> orig ^ " => " ^ Z.to_string v) eu_map)
      ^ ");"
  | Const_decl { c_names; c_ty; c_init; _ } ->
      String.concat ", " c_names ^ " : constant "
      ^ (match c_ty with Some tn -> tn.tn_name ^ " " | None -> "")
      ^ ":= " ^ pp_expr 0 c_init ^ ";"
  | Var_decl { v_names; v_ty; v_init; _ } ->
      String.concat ", " v_names ^ " : " ^ v_ty.tn_name
      ^ (match v_init with Some e -> " := " ^ pp_expr 0 e | None -> "") ^ ";"
  | Subprogram sp -> pp_subprogram sp

and pp_params params =
  if params = [] then ""
  else
    " ("
    ^ String.concat "; "
        (List.map
           (fun p ->
             String.concat ", " p.p_names ^ " : "
             ^ (match p.p_mode with In -> "in " | Out -> "out " | InOut -> "in out ")
             ^ p.p_ty.tn_name
             ^ (match p.p_default with Some e -> " := " ^ pp_expr 0 e | None -> ""))
           params)
    ^ ")"

and pp_subprogram sp =
  let kind = match sp.sp_kind with `Function -> "function" | `Procedure -> "procedure" in
  let head =
    kind ^ " " ^ sp.sp_name ^ pp_params sp.sp_params
    ^ (match sp.sp_return with Some r -> " return " ^ r.tn_name | None -> "")
    ^ pp_aspects sp.sp_aspects
  in
  match sp.sp_body with
  | None -> head ^ ";"
  | Some body ->
      head ^ " is\n"
      ^ (match sp.sp_decls with
         | [] -> ""
         | ds -> String.concat "\n" (List.map (fun d -> "  " ^ pp_decl d) ds) ^ "\n")
      ^ "begin\n" ^ pp_stmt_list 1 body ^ "\nend " ^ sp.sp_name ^ ";"

let pp_package pkg =
  let spec_txt =
    match pkg.pkg_spec with
    | [] -> ""
    | ds -> String.concat "\n" (List.map pp_decl ds) ^ "\n"
  in
  let head = "package " ^ pkg.pkg_name ^ " is\n" ^ spec_txt ^ "end " ^ pkg.pkg_name ^ ";\n" in
  if not pkg.pkg_has_body then head
  else (
    let decls_txt =
      match pkg.pkg_body_decls with
      | [] -> ""
      | ds -> String.concat "\n" (List.map pp_decl ds) ^ "\n"
    in
    let subs_txt =
      match pkg.pkg_body_subs with
      | [] -> ""
      | ss -> String.concat "\n" (List.map pp_subprogram ss) ^ "\n"
    in
    head ^ "package body " ^ pkg.pkg_name ^ " is\n" ^ decls_txt ^ subs_txt
    ^ "end " ^ pkg.pkg_name ^ ";\n")

let to_string pkg = pp_package pkg

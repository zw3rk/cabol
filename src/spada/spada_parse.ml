(** SPADA recursive-descent parser (Ada 2012 precedence, RM 4.5 logical
    mixing refusal, bounded constructs only). *)
open Spada_ast
open Spada_lex

type t = { toks : token array; pos : int ref }

let cur t = t.toks.(min !(t.pos) (Array.length t.toks - 1))
let bump t = t.pos := !(t.pos) + 1
let at t k = match (cur t).kind with k' -> k' = k
let is_kw t s = match (cur t).kind with Kw s' -> s' = s | _ -> false
let is_sym t s = match (cur t).kind with Sym s' -> s' = s | _ -> false
let span t = (cur t).span
let err t code msg = raise (Refuse (code, span t, msg))
let err_at code sp msg = raise (Refuse (code, sp, msg))

let eat_kw t s = if is_kw t s then (bump t; true) else false
let eat_sym t s = if is_sym t s then (bump t; true) else false
(* Wave P1: render the found token for [expect_*] messages. *)
let found_token t = match (cur t).kind with
  | Ident s -> "'" ^ s ^ "'"
  | Kw s -> "keyword '" ^ s ^ "'"
  | Sym s -> "'" ^ s ^ "'"
  | Int z -> "'" ^ Z.to_string z ^ "'"
  | Str _ -> "a string literal"
  | _ -> "end of input"
let expect_kw t s =
  if not (eat_kw t s) then
    err t "SPADA-E-PARSE"
      (Printf.sprintf "expected keyword '%s', found %s" s (found_token t))
let expect_sym t s =
  if not (eat_sym t s) then
    err t "SPADA-E-PARSE"
      (Printf.sprintf "expected '%s', found %s" s (found_token t))

let ident t =
  match (cur t).kind with
  | Ident s -> bump t; s
  | _ -> err t "SPADA-E-PARSE" "expected identifier"

let ident_span t =
  match (cur t).kind with
  | Ident s -> let sp = span t in bump t; (s, sp)
  | _ -> err t "SPADA-E-PARSE" "expected identifier"

let type_name t =
  let s, sp = ident_span t in
  { tn_name = s; tn_span = sp }

let mk_expr node sp = { e_node = node; e_span = sp }

let signed_int t =
  let neg = eat_sym t "-" in
  match (cur t).kind with
  | Int z -> bump t; if neg then Z.neg z else z
  | _ -> err t "SPADA-E-PARSE" "expected integer literal"

(* [parse_expr] and friends are mutually recursive through these refs. *)
let parse_expr_ref : (t -> expr) ref = ref (fun _ -> failwith "uninit")

let check_unbounded_attr base attr sp =
  match base.e_node with
  | E_name n ->
      let ln = lower n and la = lower attr in
      if List.mem ln [ "integer"; "natural"; "positive" ]
         && List.mem la [ "first"; "last" ]
      then
        err_at "SPADA-E-UNBOUNDED-ATTR" sp
          (Printf.sprintf
             "%s'%s is refused: the type is unbounded in UPLC arbitrary-precision \
              integers; use a bounded subtype (e.g. Lovelace'Last)" n attr)
  | _ -> ()

let parse_args t =
  let rec loop acc =
    let sp = span t in
    (* named argument: Ident => expr *)
    let save = !(t.pos) in
    let named =
      match (cur t).kind with
      | Ident name ->
          bump t;
          if is_sym t "=>" then (bump t; Some name) else (t.pos := save; None)
      | _ -> None
    in
    let e2 = !parse_expr_ref t in
    let arg = { arg_name = named; arg_expr = e2; arg_span = sp } in
    if eat_sym t "," then loop (arg :: acc) else List.rev (arg :: acc)
  in
  loop []

let rec parse_primary t =
  let sp = span t in
  match (cur t).kind with
  | Int z -> bump t; mk_expr (E_int z) sp
  | Str s -> bump t; mk_expr (E_str s) sp
  | Ident name ->
      bump t;
      let base = mk_expr (E_name name) sp in
      let rec postfix e =
        let esp = span t in
        if is_sym t "." then (
          bump t;
          let f, fsp = ident_span t in
          postfix (mk_expr (E_field (e, f, fsp)) esp))
        else if at t Tick then (
          bump t;
          if is_sym t "(" then (
            bump t;
            let args = if is_sym t ")" then [] else parse_args t in
            expect_sym t ")";
            (* qualified aggregate T'(...) *)
            (match e.e_node with
             | E_name tn ->
                 postfix
                   (mk_expr
                      (E_qualified_agg
                         { q_ty = { tn_name = tn; tn_span = esp }; q_args = args })
                      esp)
             | _ -> err t "SPADA-E-PARSE" "qualified aggregate needs a type name"))
          else (
            let a, asp = ident_span t in
            check_unbounded_attr e a esp;
            postfix (mk_expr (E_attr { at_base = e; at_attr = a; at_span = asp }) esp)))
        else if is_sym t "(" then (
          bump t;
          let args = if is_sym t ")" then [] else parse_args t in
          expect_sym t ")";
          postfix (mk_expr (E_apply (e, args)) esp))
        else e
      in
      postfix base
  | Sym "(" ->
      bump t;
      if is_kw t "if" then (
        bump t;
        let rec branches acc =
          let c = !parse_expr_ref t in
          expect_kw t "then";
          let v = !parse_expr_ref t in
          if eat_kw t "elsif" then branches ((c, v) :: acc)
          else if eat_kw t "else" then
            let els = !parse_expr_ref t in
            expect_sym t ")";
            mk_expr (E_if_expr (List.rev ((c, v) :: acc), els)) sp
          else err t "SPADA-E-PARSE" "conditional expression needs else"
        in
        branches [])
      else if is_kw t "case" then (
        bump t;
        let scrut = !parse_expr_ref t in
        expect_kw t "is";
        let rec arms acc =
          if is_sym t ")" then List.rev acc
          else if eat_kw t "when" then (
            let choices = parse_choices t in
            expect_sym t "=>";
            let v = !parse_expr_ref t in
            let asp = span t in
            arms ((choices, v, asp) :: acc))
          else err t "SPADA-E-PARSE" "expected when in case expression"
        in
        let arms = arms [] in
        expect_sym t ")";
        mk_expr (E_case_expr { ce_scrut = scrut; ce_arms = arms }) sp)
      else if is_kw t "for" then (
        bump t;
        let q_all =
          if eat_kw t "all" then true
          else if eat_kw t "some" then false
          else err t "SPADA-E-PARSE" "quantifier needs all or some"
        in
        let var = ident t in
        let q_range, q_coll =
          if eat_kw t "in" then (
            let lo = !parse_expr_ref t in
            if eat_sym t ".." then (Some (lo, !parse_expr_ref t), None)
            else (None, Some lo))
          else if eat_kw t "of" then (None, Some (!parse_expr_ref t))
          else err t "SPADA-E-PARSE" "quantifier needs in or of"
        in
        expect_sym t "=>";
        let body = !parse_expr_ref t in
        expect_sym t ")";
        mk_expr (E_quant { q_all; q_var = var; q_range; q_coll; q_body = body }) sp)
      else (
        let e = !parse_expr_ref t in
        if is_sym t "," then (
          let rec rest acc =
            bump t;
            let e2 = !parse_expr_ref t in
            let a2 = { arg_name = None; arg_expr = e2; arg_span = e2.e_span } in
            if is_sym t "," then rest (a2 :: acc) else List.rev (a2 :: acc)
          in
          let first =
            { arg_name = None; arg_expr = e; arg_span = e.e_span }
          in
          let args = first :: rest [] in
          expect_sym t ")";
          mk_expr (E_aggregate args) sp)
        else (expect_sym t ")"; e))
  | _ -> err t "SPADA-E-PARSE" "expected expression"

and parse_choices t =
  let rec loop acc =
    let sp = span t in
    if is_kw t "others" then (bump t; (M_expr (mk_expr (E_name "others") sp) :: acc |> List.rev))
    else (
      let lo = parse_primary t in
      let choice =
        if eat_sym t ".." then M_range (lo, parse_primary t) else M_expr lo
      in
      if eat_sym t "|" then loop (choice :: acc) else List.rev (choice :: acc))
  in
  loop []

let parse_power t =
  let base = parse_primary t in
  if eat_sym t "**" then
    let sp = base.e_span in
    let ex = parse_primary t in
    mk_expr (E_binary ("**", base, ex)) sp
  else base

let rec parse_unary_tight t =
  let sp = span t in
  if eat_kw t "not" then
    mk_expr (E_unary ("not", parse_unary_tight t)) sp
  else if eat_kw t "abs" then
    mk_expr (E_unary ("abs", parse_unary_tight t)) sp
  else parse_power t

let parse_mult t =
  let rec loop left =
    let sp = left.e_span in
    let op =
      if eat_sym t "*" then Some "*"
      else if eat_sym t "/" then Some "/"
      else if is_kw t "mod" then (bump t; Some "mod")
      else if is_kw t "rem" then (bump t; Some "rem")
      else None
    in
    match op with
    | None -> left
    | Some o -> loop (mk_expr (E_binary (o, left, parse_unary_tight t)) sp)
  in
  loop (parse_unary_tight t)

let parse_signed t =
  let sp = span t in
  if eat_sym t "-" then mk_expr (E_unary ("-", parse_mult t)) sp
  else if eat_sym t "+" then parse_mult t
  else parse_mult t

let parse_add t =
  let rec loop left =
    let sp = left.e_span in
    if eat_sym t "+" then loop (mk_expr (E_binary ("+", left, parse_signed t)) sp)
    else if eat_sym t "-" then
      loop (mk_expr (E_binary ("-", left, parse_signed t)) sp)
    else left
  in
  loop (parse_signed t)

let parse_concat t =
  let rec loop left =
    if eat_sym t "&" then
      loop (mk_expr (E_binary ("&", left, parse_add t)) left.e_span)
    else left
  in
  loop (parse_add t)

let parse_comparison t =
  let left = parse_concat t in
  let sp = left.e_span in
  let cmp_op =
    if eat_sym t "=" then Some "="
    else if eat_sym t "/=" then Some "/="
    else if eat_sym t "<=" then Some "<="
    else if eat_sym t ">=" then Some ">="
    else if eat_sym t "<" then Some "<"
    else if eat_sym t ">" then Some ">"
    else None
  in
  match cmp_op with
  | Some o -> mk_expr (E_binary (o, left, parse_concat t)) sp
  | None ->
      let neg =
        if is_kw t "not" then (
          let save = !(t.pos) in
          bump t;
          if is_kw t "in" then (bump t; true) else (t.pos := save; false))
        else false
      in
      if neg || is_kw t "in" then (
        if not neg then bump t;
        let choices = parse_choices t in
        mk_expr (E_membership { m_expr = left; m_neg = neg; m_choices = choices }) sp)
      else left

let logical_cat = function
  | "and" | "and then" -> `And
  | "or" | "or else" -> `Or
  | "xor" -> `Xor
  | _ -> `Other

let parse_logical t =
  let rec loop first_cat left =
    let sp = left.e_span in
    let op =
      if is_kw t "and" then (
        bump t;
        if eat_kw t "then" then Some "and then" else Some "and")
      else if is_kw t "or" then (
        bump t;
        if eat_kw t "else" then Some "or else" else Some "or")
      else if is_kw t "xor" then (bump t; Some "xor")
      else None
    in
    match op with
    | None -> left
    | Some o ->
        (match first_cat with
         | Some c when c <> logical_cat o ->
             err t "SPADA-E-MIXED-LOGICAL"
               "SPADA (Ada RM 4.5) forbids mixing and/or/xor without parentheses; parenthesize each logical operand"
         | _ -> ());
        let cat = match first_cat with Some c -> c | None -> logical_cat o in
        loop (Some cat) (mk_expr (E_binary (o, left, parse_comparison t)) sp)
  in
  loop None (parse_comparison t)

let () = parse_expr_ref := parse_logical

(* ---------- aspects ---------- *)

let rec parse_aspect_value t : aspect_value =
  if is_sym t "(" then (
    let save = !(t.pos) in
    bump t;
    if eat_sym t ")" then A_list []
    else (
      (* speculative named-list parse: key => value *)
      let key () =
        let sp0 = span t in
        let first =
          match (cur t).kind with
          | Ident s -> bump t; s
          | Kw "null" -> bump t; "null"
          | Kw "others" -> bump t; "others"
          | _ -> err t "SPADA-E-PARSE" "expected aspect entry name"
        in
        let rec cont acc =
          if at t Tick then (
            bump t;
            let a = ident t in
            cont (acc ^ "'" ^ a))
          else if is_sym t "." then (
            bump t;
            let a = ident t in
            cont (acc ^ "." ^ a))
          else (acc, sp0)
        in
        cont first
      in
      let save2 = !(t.pos) in
      (try
         let k, ksp = key () in
         if is_sym t "=>" then (
           bump t;
           let rec entries acc k ksp =
             let v = parse_aspect_value t in
             let acc = (k, v, ksp) :: acc in
             if eat_sym t "," then
               let k2, ksp2 = key () in
               if is_sym t "=>" then (bump t; entries acc k2 ksp2)
               else raise Not_found
             else if eat_sym t ")" then A_named (List.rev acc)
             else raise Not_found
           in
           entries [] k ksp)
         else raise Not_found
       with reraise when false -> raise reraise | _ -> (
         ignore save2;
         t.pos := save;
         let first = parse_logical t in
         match first.e_node with
         | E_aggregate args ->
             let _ = save2 in
             A_list (List.map (fun a -> a.arg_expr) args)
         | _ -> A_expr first))))
  else A_expr (parse_logical t)

let parse_aspects_opt t : aspect list =
  if not (is_kw t "with") then []
  else (
    bump t;
    let rec loop acc =
      let sp = span t in
      let name =
        match (cur t).kind with
        | Ident s -> bump t; s
        | Kw s -> bump t; s
        | _ -> err t "SPADA-E-PARSE" "expected aspect name"
      in
      let value =
        if eat_sym t "=>" then parse_aspect_value t else A_none
      in
      let a =
        { asp_name = name; asp_name_lower = lower name; asp_value = value; asp_span = sp }
      in
      if eat_sym t "," then loop (a :: acc) else List.rev (a :: acc)
    in
    loop [])

(* ---------- declarations ---------- *)

let parse_field_decl t : field_decl =
  let sp = span t in
  let rec names acc =
    let n = ident t in
    if eat_sym t "," then names (n :: acc) else List.rev (n :: acc)
  in
  let ns = names [] in
  expect_sym t ":";
  let ty = type_name t in
  let init =
    if eat_sym t ":=" then Some (parse_logical t) else None
  in
  expect_sym t ";";
  { f_names = ns; f_ty = ty; f_default = init; f_span = sp }

let parse_record_fields t =
  let rec loop acc =
    if is_kw t "case" || is_kw t "end" || is_kw t "when" then List.rev acc
    else loop (parse_field_decl t :: acc)
  in
  loop []

let parse_type_def t (disc : (string * type_name * span) option) =
  let sp = span t in
  if eat_kw t "range" then (
    let lo = parse_logical t in
    expect_sym t "..";
    let hi = parse_logical t in
    Range_def { lo; hi })
  else if eat_kw t "new" then (
    let base = type_name t in
    let lo, hi =
      if eat_kw t "range" then (
        let lo = parse_logical t in
        expect_sym t "..";
        (Some lo, Some (parse_logical t)))
      else (None, None)
    in
    Derived_def { base; lo; hi })
  else if eat_kw t "array" then (
    expect_sym t "(";
    let ity = type_name t in
    let (ilo, ihi) =
      if eat_kw t "range" then (
        let lo = parse_logical t in
        expect_sym t "..";
        let hi = parse_logical t in
        (Some lo, Some hi))
      else (None, None)
    in
    expect_sym t ")";
    expect_kw t "of";
    let ety = type_name t in
    Array_def { index_ty = ity; index_lo = ilo; index_hi = ihi; elem_ty = ety })
  else if eat_kw t "null" then (
    expect_kw t "record";
    Record_def { fields = []; is_null = true })
  else if eat_kw t "record" then (
    if eat_kw t "null" then (
      expect_sym t ";";
      expect_kw t "end";
      expect_kw t "record";
      Record_def { fields = []; is_null = true })
    else (
      let common = parse_record_fields t in
      if is_kw t "case" then (
        bump t;
        let dname, dsp =
          match disc with
          | Some (n, _, s) -> (n, s)
          | None -> err_at "SPADA-E-PARSE" sp "discriminated record needs (Kind : Enum) discriminant"
        in
        ignore (ident t);
        expect_kw t "is";
        let rec arms acc =
          if is_kw t "end" then List.rev acc
          else (
            let asp = span t in
            expect_kw t "when";
            let is_others = is_kw t "others" in
            if is_others then (
              if true then
                err t "SPADA-E-OTHERS-VARIANT"
                  "when others is refused inside a variant record; list every discriminant arm explicitly";
              bump t)
            else ();
            let rec choices cacc =
              let c = ident t in
              if eat_sym t "|" then choices (c :: cacc) else List.rev (c :: cacc)
            in
            let chs = if is_others then [] else choices [] in
            expect_sym t "=>";
            let fields =
              if is_kw t "null" then (bump t; expect_sym t ";"; [])
              else parse_record_fields t
            in
            arms
              ({ va_choices = chs; va_is_others = is_others; va_fields = fields; va_span = asp }
               :: acc))
        in
        let arms = arms [] in
        expect_kw t "end";
        expect_kw t "case";
        expect_sym t ";";
        expect_kw t "end";
        expect_kw t "record";
        Discriminated_def
          { disc_name = dname; disc_ty = (match disc with Some (_, ty, _) -> ty | None -> assert false);
            disc_span = dsp; common_fields = common; arms })
      else (
        expect_kw t "end";
        expect_kw t "record";
        Record_def { fields = common; is_null = false })))
  else if is_sym t "(" then (
    bump t;
    let rec lits acc =
      let n = ident t in
      if eat_sym t "," then lits (n :: acc) else List.rev (n :: acc)
    in
    let ls = lits [] in
    expect_sym t ")";
    Enum_def ls)
  else if is_kw t "delta" then
    err t "SPADA-E-REFUSE" "delta fixed-point types are deferred to SPADA v2"
  else err t "SPADA-E-PARSE" "expected type definition"

let parse_params_opt t : param list =
  if not (is_sym t "(") then []
  else (
    bump t;
    if eat_sym t ")" then []
    else (
      let rec groups acc =
        let sp = span t in
        let rec names nacc =
          let n = ident t in
          if eat_sym t "," then names (n :: nacc) else List.rev (n :: nacc)
        in
        let ns = names [] in
        expect_sym t ":";
        let has_in = eat_kw t "in" in
        let has_out = eat_kw t "out" in
        let mode = if has_in && has_out then InOut else if has_out then Out else In in
        let ty = type_name t in
        let def = if eat_sym t ":=" then Some (parse_logical t) else None in
        let p = { p_names = ns; p_mode = mode; p_ty = ty; p_default = def; p_span = sp } in
        if eat_sym t ";" then groups (p :: acc) else List.rev (p :: acc)
      in
      let ps = groups [] in
      expect_sym t ")";
      ps))

let parse_stmt_list_ref : (t -> stmt list) ref = ref (fun _ -> failwith "uninit")

let rec parse_decl t ~allow_sub : decl =
  let sp = span t in
  if eat_kw t "type" then (
    let name = ident t in
    let disc =
      if is_sym t "(" then (
        bump t;
        let dn, dsp = ident_span t in
        expect_sym t ":";
        let dty = type_name t in
        expect_sym t ")";
        Some (dn, dty, dsp))
      else None
    in
    expect_kw t "is";
    let def = parse_type_def t disc in
    let aspects = parse_aspects_opt t in
    expect_sym t ";";
    Type_decl { t_name = name; t_def = def; t_disc = disc; t_aspects = aspects; t_span = sp })
  else if eat_kw t "subtype" then (
    let name = ident t in
    expect_kw t "is";
    let base = type_name t in
    let range =
      if eat_kw t "range" then (
        let lo = parse_logical t in
        expect_sym t "..";
        Some (lo, parse_logical t))
      else None
    in
    let aspects = parse_aspects_opt t in
    expect_sym t ";";
    Subtype_decl { s_name = name; s_base = base; s_range = range; s_aspects = aspects; s_span = sp })
  else if is_kw t "for" then (
    bump t;
    let ty = type_name t in
    expect_kw t "use";
    expect_sym t "(";
    let rec entries acc =
      let lit, lsp = ident_span t in
      expect_sym t "=>";
      let v = signed_int t in
      let e = (lit, lower lit, v, lsp) in
      if eat_sym t "," then entries (e :: acc) else List.rev (e :: acc)
    in
    let m = entries [] in
    expect_sym t ")";
    expect_sym t ";";
    Enum_use_decl { eu_ty = ty; eu_map = m; eu_span = sp })
  else if is_kw t "function" || is_kw t "procedure" then (
    if not allow_sub then err t "SPADA-E-PARSE" "nested subprogram declaration not allowed here";
    let kind = if is_kw t "function" then `Function else `Procedure in
    bump t;
    let name = ident t in
    let params = parse_params_opt t in
    let ret =
      if kind = `Function then (expect_kw t "return"; Some (type_name t)) else None
    in
    let aspects = parse_aspects_opt t in
    (* body or spec ended by ; handled by caller variants below *)
    if eat_kw t "is" then (
      let rec decls acc =
        if is_kw t "begin" then List.rev acc else decls (parse_decl t ~allow_sub:false :: acc)
      in
      let decls = decls [] in
      expect_kw t "begin";
      let body = !parse_stmt_list_ref t in
      expect_kw t "end";
      let end_name = if at t Tick then None else (match (cur t).kind with Ident _ -> Some (ident t) | _ -> None) in
      expect_sym t ";";
      Subprogram
        { sp_kind = kind; sp_name = name; sp_params = params; sp_return = ret;
          sp_aspects = aspects; sp_span = sp; sp_decls = decls; sp_body = Some body;
          sp_end_name = end_name })
    else (
      expect_sym t ";";
      Subprogram
        { sp_kind = kind; sp_name = name; sp_params = params; sp_return = ret;
          sp_aspects = aspects; sp_span = sp; sp_decls = []; sp_body = None;
          sp_end_name = None }))
  else (
    (* constant / variable declaration *)
    let rec names acc =
      let n = ident t in
      if eat_sym t "," then names (n :: acc) else List.rev (n :: acc)
    in
    let ns = names [] in
    expect_sym t ":";
    let is_const = eat_kw t "constant" in
    let is_var = eat_kw t "variable" in
    let ty = if is_sym t ":=" || is_sym t ";" then None else Some (type_name t) in
    let init = if eat_sym t ":=" then Some (parse_logical t) else None in
    expect_sym t ";";
    if is_const then
      (match init with
       | Some e -> Const_decl { c_names = ns; c_ty = ty; c_init = e; c_span = sp }
       | None -> err t "SPADA-E-PARSE" "constant declaration needs := initializer")
    else if is_var then
      (match ty with
       | Some tn -> Var_decl { v_names = ns; v_ty = tn; v_init = init; v_span = sp }
       | None -> err t "SPADA-E-PARSE" "variable declaration needs a type")
    else
      (match ty, init with
       | Some tn, _ -> Var_decl { v_names = ns; v_ty = tn; v_init = init; v_span = sp }
       | None, Some e ->
           (match init with
            | Some _ -> Const_decl { c_names = ns; c_ty = None; c_init = e; c_span = sp }
            | None -> assert false)
       | None, None -> err t "SPADA-E-PARSE" "declaration needs a type or initializer"))

(* ---------- statements ---------- *)

let rec parse_stmt_list t : stmt list =
  let rec loop acc =
    match (cur t).kind with
    | Kw ("end" | "elsif" | "else" | "when") -> List.rev acc
    | Eof -> List.rev acc
    | _ -> loop (parse_stmt t :: acc)
  in
  loop []

and parse_stmt t : stmt =
  let sp = span t in
  let mk node = { s_node = node; s_span = sp } in
  if eat_kw t "null" then (expect_sym t ";"; mk S_null)
  else if eat_kw t "return" then (
    if eat_sym t ";" then mk (S_return None)
    else (
      let e = parse_logical t in
      expect_sym t ";";
      mk (S_return (Some e))))
  else if eat_kw t "pragma" then (
    let name, nsp = ident_span t in
    let args =
      if eat_sym t "(" then (
        if eat_sym t ")" then []
        else (
          let rec loop acc =
            let a = parse_logical t in
            if eat_sym t "," then loop (a :: acc) else List.rev (a :: acc)
          in
          let a = loop [] in
          expect_sym t ")";
          a))
      else []
    in
    expect_sym t ";";
    mk (S_pragma (name, args, nsp)))
  else if is_kw t "if" then (
    bump t;
    let rec branches acc =
      let cond = parse_logical t in
      expect_kw t "then";
      let body = parse_stmt_list t in
      let acc = (cond, body) :: acc in
      if eat_kw t "elsif" then branches acc
      else if eat_kw t "else" then (
        let eb = parse_stmt_list t in
        expect_kw t "end";
        expect_kw t "if";
        expect_sym t ";";
        mk (S_if { branches = List.rev acc; else_body = Some eb }))
      else (
        expect_kw t "end";
        expect_kw t "if";
        expect_sym t ";";
        mk (S_if { branches = List.rev acc; else_body = None }))
    in
    branches [])
  else if is_kw t "case" then (
    bump t;
    let scrut = parse_logical t in
    expect_kw t "is";
    let rec arms acc =
      if is_kw t "end" then List.rev acc
      else (
        let asp = span t in
        expect_kw t "when";
        let rec choices cacc =
          let csp = span t in
          if eat_kw t "others" then (
            let cacc = C_others csp :: cacc in
            if eat_sym t "|" then choices cacc else List.rev cacc)
          else (
            let lo = parse_logical t in
            let c =
              if eat_sym t ".." then C_range (lo, parse_logical t)
              else
                (match lo.e_node with
                 | E_name n -> C_lit (n, csp)
                 | E_int z -> C_lit (Z.to_string z, csp)
                 | E_unary ("-", inner) ->
                     (match inner.e_node with
                      | E_int z -> C_lit ("-" ^ Z.to_string z, csp)
                      | _ -> err t "SPADA-E-PARSE" "unsupported case choice")
                 | _ -> err t "SPADA-E-PARSE" "case choice must be a literal or range")
            in
            if eat_sym t "|" then choices (c :: cacc) else List.rev (c :: cacc))
        in
        let chs = choices [] in
        expect_sym t "=>";
        let body = parse_stmt_list t in
        arms ({ ca_choices = chs; ca_body = body; ca_span = asp } :: acc))
    in
    let arms = arms [] in
    expect_kw t "end";
    expect_kw t "case";
    expect_sym t ";";
    mk (S_case { scrut; arms }))
  else if is_kw t "for" then (
    bump t;
    let var, vsp = ident_span t in
    if eat_kw t "in" then (
      let reverse = eat_kw t "reverse" in
      let lo = parse_logical t in
      expect_sym t "..";
      let hi = parse_logical t in
      expect_kw t "loop";
      let body = parse_stmt_list t in
      expect_kw t "end";
      expect_kw t "loop";
      expect_sym t ";";
      mk (S_for_range { var; var_span = vsp; reverse; lo; hi; body }))
    else if eat_kw t "of" then (
      let coll = parse_logical t in
      expect_kw t "loop";
      let body = parse_stmt_list t in
      expect_kw t "end";
      expect_kw t "loop";
      expect_sym t ";";
      mk (S_for_of { var; var_span = vsp; coll; body }))
    else err t "SPADA-E-PARSE" "for loop needs in or of")
  else (
    let e = parse_logical t in
    if eat_sym t ":=" then (
      let v = parse_logical t in
      expect_sym t ";";
      mk (S_assign { target = e; value = v }))
    else (
      expect_sym t ";";
      mk (S_call e)))

let () = parse_stmt_list_ref := parse_stmt_list

(* ---------- package ---------- *)

let parse_package t : package =
  let sp = span t in
  expect_kw t "package";
  let name, _ = ident_span t in
  expect_kw t "is";
  let rec spec acc =
    if is_kw t "end" then List.rev acc else spec (parse_decl t ~allow_sub:true :: acc)
  in
  let spec_decls = spec [] in
  expect_kw t "end";
  let end_name, _ = ident_span t in
  if lower end_name <> lower name then
    err t "SPADA-E-PARSE" "package end name does not match package name";
  expect_sym t ";";
  let has_body = is_kw t "package" in
  let body_decls, body_subs =
    if not has_body then ([], [])
    else (
      bump t;
      expect_kw t "body";
      let bname, _ = ident_span t in
      if lower bname <> lower name then
        err t "SPADA-E-PARSE" "package body name does not match package name";
      expect_kw t "is";
      let rec items dacc sacc =
        if is_kw t "end" then (List.rev dacc, List.rev sacc)
        else (
          let d = parse_decl t ~allow_sub:true in
          match d with
          | Subprogram s when s.sp_body <> None -> items dacc (s :: sacc)
          | _ -> items (d :: dacc) sacc)
      in
      let r = items [] [] in
      expect_kw t "end";
      let en, _ = ident_span t in
      if lower en <> lower name then
        err t "SPADA-E-PARSE" "package body end name mismatch";
      expect_sym t ";";
      r)
  in
  (match (cur t).kind with Eof -> () | _ -> err t "SPADA-E-PARSE" "trailing tokens after package");
  { pkg_name = name; pkg_span = sp; pkg_spec = spec_decls;
    pkg_body_decls = body_decls; pkg_body_subs = body_subs; pkg_has_body = has_body }

let parse_source ~path source : package =
  let toks = tokenize ~path source in
  parse_package { toks = Array.of_list toks; pos = ref 0 }

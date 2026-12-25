(* PasCard parser — recursive descent over [Pascard_lex] tokens.

   Authentic Wirthian Pascal: [program]/[unit], [uses], [plutus v3;],
   [type] (records, variant/sum types, enumerations, [list]/[option]/[map]),
   [const], [var], [params], [function]/[procedure], [begin ... end],
   [:=], [if], [case ... of], [for ... in ... do], [require], [accept],
   [reject]. The first syntax error is returned as a located
   [PASC-EP-E002] diagnostic; lexical errors keep their lexer code. C-style
   drift never reaches this module: [Pascard_lex] refuses [==], [!=], [&&],
   [||] and stray braces, and [require-...] directives are refused here. *)

open Pascard_ast
module L = Pascard_lex
module D = Cabol_backend.Diagnostic

let language_id = "pascard"

exception Syntax of span * string

type st = { toks : L.token array; mutable i : int }

let cur st = st.toks.(st.i)
let peek st n = st.toks.(min (st.i + n) (Array.length st.toks - 1))
let advance st = if st.i < Array.length st.toks - 1 then st.i <- st.i + 1

let fail_at at msg = raise (Syntax (at, msg))

(** R2 PasCard: checked integer-token decode. Raw [int_of_string]
    crashed with uncaught [Failure "int_of_string"] (surfacing as
    [BE-INTERNAL]) on magnitudes beyond host [int]; decode via [Z]
    and refuse out-of-range tags/counts with a located syntax
    diagnostic instead. *)
let checked_int (at : span) (s : string) : int =
  let z =
    try Z.of_string s with _ -> fail_at at (Printf.sprintf "expected an integer, found '%s'" s)
  in
  if z > Z.of_int max_int || z < Z.of_int min_int then
    fail_at at
      (Printf.sprintf "integer literal %s is out of range" s)
  else Z.to_int z

let unexpected st what =
  let t = cur st in
  fail_at t.L.span
    (Printf.sprintf "expected %s, found %s" what (L.kind_name t.L.kind))

let expect st kind =
  let t = cur st in
  if t.L.kind = kind then (advance st; t) else unexpected st (L.kind_name kind)

let accept_kind st kind =
  if (cur st).L.kind = kind then (advance st; true) else false

let is_word (t : L.token) w =
  match t.L.kind with
  | L.K_ident s -> String.lowercase_ascii s = w
  | _ -> false

let expect_word st w =
  if is_word (cur st) w then advance st else unexpected st ("'" ^ w ^ "'")

let parse_ident st : ident =
  let t = cur st in
  match t.L.kind with
  | L.K_ident s -> advance st; { text = s; at = t.L.span }
  | _ -> unexpected st "an identifier"

(* ------------------------------------------------------------------ *)
(* Types                                                               *)
(* ------------------------------------------------------------------ *)

let rec parse_type st : ty_expr =
  let t = cur st in
  match t.L.kind with
  | L.K_list ->
      advance st;
      expect st L.K_of |> ignore;
      let e = parse_type st in
      T_list (e, join t.L.span (ty_span e))
  | L.K_ident s
    when String.lowercase_ascii s = "fn" && (peek st 1).L.kind = L.K_lparen ->
      advance st;
      advance st;
      let fs =
        let rec go acc =
          if (cur st).L.kind = L.K_rparen then List.rev acc
          else
            let n = parse_ident st in
            expect st L.K_colon |> ignore;
            let ty = parse_type st in
            let acc = (n, ty) :: acc in
            if accept_kind st L.K_semi || accept_kind st L.K_comma then go acc
            else if (cur st).L.kind = L.K_rparen then List.rev acc
            else unexpected st "';'"
        in
        go []
      in
      let r = expect st L.K_rparen in
      let ret =
        if accept_kind st L.K_colon then Some (parse_type st) else None
      in
      T_fn
        ( fs,
          ret,
          join t.L.span (match ret with Some rt -> ty_span rt | None -> r.L.span)
        )
  | L.K_ident s
    when String.lowercase_ascii s = "option" && (peek st 1).L.kind = L.K_of ->
      advance st;
      advance st;
      let e = parse_type st in
      T_option (e, join t.L.span (ty_span e))
  | L.K_ident s
    when String.lowercase_ascii s = "map" && (peek st 1).L.kind = L.K_of ->
      advance st;
      advance st;
      let k = parse_type st in
      expect_word st "to";
      let v = parse_type st in
      T_map (k, v, join t.L.span (ty_span v))
  | L.K_ident _ ->
      let first = parse_ident st in
      let rec more acc =
        if (cur st).L.kind = L.K_dot then (
          advance st;
          more (parse_ident st :: acc))
        else List.rev acc
      in
      let parts = more [ first ] in
      let last = List.nth parts (List.length parts - 1) in
      T_name (parts, join first.at last.at)
  | L.K_array -> fail_at t.L.span "array types are not supported (use 'list of T')"
  | L.K_int _ ->
      fail_at t.L.span "subrange types are not supported (use Integer)"
  | _ -> unexpected st "a type"

and ty_span = function
  | T_name (_, s) | T_list (_, s) | T_option (_, s) | T_map (_, _, s) | T_fn (_, _, s) -> s

(** [[constr N]] or [constr N]. *)
let parse_constr_tag_opt st : int option =
  let tag () =
    expect st L.K_constr |> ignore;
    let t = cur st in
    match t.L.kind with
    | L.K_int n -> advance st; checked_int t.L.span n
    | _ -> unexpected st "a constructor tag"
  in
  match (cur st).L.kind with
  | L.K_lbracket ->
      advance st;
      let n = tag () in
      expect st L.K_rbracket |> ignore;
      Some n
  | L.K_constr -> Some (tag ())
  | _ -> None

(** Pascal field groups: [a, b: T; c: U] up to (not including) [stop]. *)
let parse_fields st ~stop : field list =
  let rec go acc =
    if (cur st).L.kind = stop then List.rev acc
    else
      let rec names ns =
        let n = parse_ident st in
        if accept_kind st L.K_comma then names (n :: ns) else List.rev (n :: ns)
      in
      let ns = names [] in
      expect st L.K_colon |> ignore;
      let ty = parse_type st in
      let fs = List.map (fun n -> { f_name = n; f_ty = ty }) ns in
      let acc = List.rev_append fs acc in
      if accept_kind st L.K_semi then go acc
      else if (cur st).L.kind = stop then List.rev acc
      else unexpected st "';'"
  in
  go []

let parse_arm st : arm_decl =
  let a_name = parse_ident st in
  let a_tag = parse_constr_tag_opt st in
  let a_fields =
    if accept_kind st L.K_lparen then (
      let fs = parse_fields st ~stop:L.K_rparen in
      expect st L.K_rparen |> ignore;
      fs)
    else []
  in
  { a_name; a_tag; a_fields }

let parse_type_decl st : type_decl =
  let t_name = parse_ident st in
  expect st L.K_eq |> ignore;
  let t_def =
    match (cur st).L.kind with
    | L.K_record ->
        advance st;
        let tag = parse_constr_tag_opt st in
        let fields = parse_fields st ~stop:L.K_end in
        expect st L.K_end |> ignore;
        D_record { tag; fields }
    | L.K_lparen ->
        advance st;
        let rec arms acc =
          let a = parse_arm st in
          if accept_kind st L.K_comma then arms (a :: acc)
          else List.rev (a :: acc)
        in
        let arms = arms [] in
        expect st L.K_rparen |> ignore;
        D_variant arms
    | _ -> D_alias (parse_type st)
  in
  expect st L.K_semi |> ignore;
  { t_name; t_def }

(* ------------------------------------------------------------------ *)
(* Expressions                                                         *)
(* ------------------------------------------------------------------ *)

let rec parse_expr st : expr = parse_rel st

and parse_rel st =
  let l = parse_add st in
  let rec go l =
    let t = cur st in
    let op =
      match t.L.kind with
      | L.K_eq -> Some B_eq
      | L.K_ne -> Some B_ne
      | L.K_lt -> Some B_lt
      | L.K_le -> Some B_le
      | L.K_gt -> Some B_gt
      | L.K_ge -> Some B_ge
      | L.K_ident _ when is_word t "in" -> Some B_in
      | _ -> None
    in
    match op with
    | None -> l
    | Some op ->
        advance st;
        let r = parse_add st in
        go (E_binop (op, l, r, join (span_of_expr l) (span_of_expr r)))
  in
  go l

and parse_add st =
  let l = parse_mul st in
  let rec go l =
    let t = cur st in
    let op =
      match t.L.kind with
      | L.K_plus -> Some B_add
      | L.K_minus -> Some B_sub
      | L.K_or -> Some B_or
      | _ -> None
    in
    match op with
    | None -> l
    | Some op ->
        advance st;
        let r = parse_mul st in
        go (E_binop (op, l, r, join (span_of_expr l) (span_of_expr r)))
  in
  go l

and parse_mul st =
  let l = parse_unary st in
  let rec go l =
    let t = cur st in
    let op =
      match t.L.kind with
      | L.K_star -> Some B_mul
      | L.K_and -> Some B_and
      | L.K_ident _ when is_word t "div" -> Some B_div
      | L.K_ident _ when is_word t "mod" -> Some B_mod
      | _ -> None
    in
    match op with
    | None -> l
    | Some op ->
        advance st;
        let r = parse_unary st in
        go (E_binop (op, l, r, join (span_of_expr l) (span_of_expr r)))
  in
  go l

and parse_unary st =
  let t = cur st in
  match t.L.kind with
  | L.K_not ->
      advance st;
      let e = parse_unary st in
      E_unop (U_not, e, join t.L.span (span_of_expr e))
  | L.K_minus ->
      advance st;
      let e = parse_unary st in
      E_unop (U_neg, e, join t.L.span (span_of_expr e))
  | _ -> parse_postfix st

and parse_postfix st =
  let e = parse_primary st in
  let rec go e =
    let t = cur st in
    match t.L.kind with
    | L.K_dot ->
        advance st;
        let f =
          (* [Validity.End]: the field name collides with the [end]
             keyword, so accept it after a dot. *)
          if (cur st).L.kind = L.K_end then (
            let t = cur st in
            advance st;
            { text = "end"; at = t.L.span })
          else parse_ident st
        in
        go (E_field (e, f, join (span_of_expr e) f.at))
    | L.K_lparen ->
        advance st;
        let args = parse_args st in
        let r = expect st L.K_rparen in
        go (E_call (e, args, join (span_of_expr e) r.L.span))
    | L.K_as ->
        advance st;
        let ty = parse_type st in
        go (E_cast (e, ty, join (span_of_expr e) (ty_span ty)))
    | _ -> e
  in
  go e

and parse_args st =
  if (cur st).L.kind = L.K_rparen then []
  else
    let rec go acc =
      let e = parse_expr st in
      if accept_kind st L.K_comma then go (e :: acc) else List.rev (e :: acc)
    in
    go []

and parse_primary st =
  let t = cur st in
  match t.L.kind with
  | L.K_int s -> advance st; E_int (Z.of_string s, t.L.span)
  | L.K_string s -> advance st; E_str (s, t.L.span)
  | L.K_function -> parse_lambda st
  | L.K_ident _
    when is_word t "fold" && (peek st 1).L.kind = L.K_case ->
      parse_foldcase st
  | L.K_ident _ -> E_name (parse_ident st)
  | L.K_lparen ->
      advance st;
      let e = parse_expr st in
      expect st L.K_rparen |> ignore;
      e
  | _ -> unexpected st "an expression"

(* ------------------------------------------------------------------ *)
(* Statements                                                          *)
(* ------------------------------------------------------------------ *)

(** True at the start of a [case] arm label. *)
and is_label_start st =
  let t = cur st in
  match t.L.kind with
  | L.K_constr -> true
  | L.K_int _ -> (peek st 1).L.kind = L.K_colon
  | L.K_ident _ -> (
      match (peek st 1).L.kind with
      | L.K_colon -> true
      | L.K_lparen ->
          (* scan to the matching ')' and look for ':' *)
          let rec scan n depth =
            let k = (peek st n).L.kind in
            match k with
            | L.K_eof -> false
            | L.K_lparen -> scan (n + 1) (depth + 1)
            | L.K_rparen ->
                if depth = 1 then (peek st (n + 1)).L.kind = L.K_colon
                else scan (n + 1) (depth - 1)
            | _ -> scan (n + 1) depth
          in
          scan 1 0
      | _ -> false)
  | _ -> false

and parse_stmt st : stmt =
  let t = cur st in
  match t.L.kind with
  | L.K_begin ->
      advance st;
      let ss = parse_stmt_list st ~stop:(fun k -> k = L.K_end) in
      let e = expect st L.K_end in
      S_block (ss, join t.L.span e.L.span)
  | L.K_if ->
      advance st;
      let c = parse_expr st in
      expect st L.K_then |> ignore;
      let th = parse_stmt st in
      let el =
        if accept_kind st L.K_else then Some (parse_stmt st) else None
      in
      S_if (c, th, el, t.L.span)
  | L.K_case -> parse_case st
  | L.K_ident _ when is_word t "for" ->
      advance st;
      let v = parse_ident st in
      if (cur st).L.kind = L.K_assign then (
        (* Bounded index loop: [for i := lo to hi do body]. *)
        advance st;
        let lo = parse_expr st in
        expect_word st "to";
        let hi = parse_expr st in
        expect st L.K_do |> ignore;
        let body = parse_stmt st in
        S_for_range (v, lo, hi, body, t.L.span))
      else (
        expect_word st "in";
        let coll = parse_expr st in
        expect st L.K_do |> ignore;
        let body = parse_stmt st in
        S_for (v, coll, body, t.L.span))
  | L.K_require ->
      if (peek st 1).L.kind = L.K_minus then
        fail_at (peek st 1).L.span
          "hyphenated 'require-...' directives are not Pascal: write \
           require(<boolean expression>)";
      advance st;
      expect st L.K_lparen |> ignore;
      let e = parse_expr st in
      let r = expect st L.K_rparen in
      S_require (e, join t.L.span r.L.span)
  | L.K_accept -> advance st; S_accept t.L.span
  | L.K_reject ->
      advance st;
      let msg =
        if (cur st).L.kind = L.K_lparen then (
          advance st;
          let m =
            match (cur st).L.kind with
            | L.K_string s -> advance st; Some s
            | _ -> unexpected st "a string"
          in
          expect st L.K_rparen |> ignore;
          m)
        else None
      in
      S_reject (msg, t.L.span)
  | L.K_semi | L.K_end | L.K_else -> S_empty
  | L.K_ident _ ->
      let lhs = parse_postfix st in
      if (cur st).L.kind = L.K_assign then (
        advance st;
        let rhs = parse_expr st in
        S_assign (lhs, rhs, join (span_of_expr lhs) (span_of_expr rhs)))
      else S_call (lhs, span_of_expr lhs)
  | L.K_with ->
      fail_at t.L.span "'with' statements are not supported"
  | _ -> unexpected st "a statement"

(** Statements separated by [;] until [stop] (not consumed). *)
and parse_stmt_list st ~stop : stmt list =
  let rec go acc =
    while accept_kind st L.K_semi do () done;
    if stop (cur st).L.kind then List.rev acc
    else
      let s = parse_stmt st in
      let acc = match s with S_empty -> acc | _ -> s :: acc in
      if accept_kind st L.K_semi then go acc
      else if stop (cur st).L.kind then List.rev acc
      else unexpected st "';'"
  in
  go []

and parse_fold_fields st : fold_field list =
  (* [x: T] leaf / [child x] / [children xs] / bare [x], separated by ';'. *)
  let one () =
    let t = cur st in
    if is_word t "child" then (
      advance st;
      let n = parse_ident st in
      { ff_name = n; ff_kind = F_child; ff_at = join t.L.span n.at })
    else if is_word t "children" then (
      advance st;
      let n = parse_ident st in
      { ff_name = n; ff_kind = F_childlist; ff_at = join t.L.span n.at })
    else (
      let n = parse_ident st in
      if accept_kind st L.K_colon then
        let ty = parse_type st in
        { ff_name = n; ff_kind = F_leaf (Some ty); ff_at = join n.at (ty_span ty) }
      else { ff_name = n; ff_kind = F_auto; ff_at = n.at })
  in
  let rec go acc =
    if (cur st).L.kind = L.K_rparen then List.rev acc
    else
      let f = one () in
      if accept_kind st L.K_semi || accept_kind st L.K_comma then go (f :: acc)
      else if (cur st).L.kind = L.K_rparen then List.rev (f :: acc)
      else unexpected st "';'"
  in
  go []

and parse_foldcase st : expr =
  let t = cur st in
  advance st (* fold *);
  expect st L.K_case |> ignore;
  let root = parse_expr st in
  expect st L.K_colon |> ignore;
  let ret = parse_type st in
  expect st L.K_of |> ignore;
  let rec arms acc =
    while accept_kind st L.K_semi do () done;
    match (cur st).L.kind with
    | L.K_end -> List.rev acc
    | _ ->
        let lt = cur st in
        let fa_ctor, fa_tag =
          match (cur st).L.kind with
          | L.K_constr ->
              advance st;
              let n = cur st in
              (match n.L.kind with
              | L.K_int s -> advance st; (None, Some (checked_int n.L.span s))
              | _ -> unexpected st "a constructor tag")
          | L.K_ident _ -> (Some (parse_ident st), None)
          | _ -> unexpected st "a fold arm constructor"
        in
        let fa_fields =
          if accept_kind st L.K_lparen then (
            let fs = parse_fold_fields st in
            expect st L.K_rparen |> ignore;
            fs)
          else []
        in
        expect st L.K_colon |> ignore;
        let fa_body = parse_expr st in
        arms
          ({ fa_ctor; fa_tag; fa_fields; fa_body; fa_at = join lt.L.span (span_of_expr fa_body) }
           :: acc)
  in
  let arms = arms [] in
  let e = expect st L.K_end in
  E_foldcase (root, ret, arms, join t.L.span e.L.span)

and parse_lambda st : expr =
  let t = cur st in
  advance st (* function *);
  let params =
    if accept_kind st L.K_lparen then (
      let fs = parse_fields st ~stop:L.K_rparen in
      expect st L.K_rparen |> ignore;
      List.map (fun f -> (f.f_name, f.f_ty)) fs)
    else []
  in
  expect st L.K_colon |> ignore;
  let ret = parse_type st in
  let rec vars acc =
    if (cur st).L.kind = L.K_var then (
      advance st;
      let rec go acc =
        match (cur st).L.kind with
        | L.K_ident _ ->
            let rec names ns =
              let n = parse_ident st in
              if accept_kind st L.K_comma then names (n :: ns)
              else List.rev (n :: ns)
            in
            let ns = names [] in
            expect st L.K_colon |> ignore;
            let ty = parse_type st in
            expect st L.K_semi |> ignore;
            go (List.rev_append (List.map (fun n -> (n, ty)) ns) acc)
        | _ -> List.rev acc
      in
      vars (go acc))
    else List.rev acc
  in
  let la_vars = vars [] in
  expect st L.K_begin |> ignore;
  let la_body = parse_stmt_list st ~stop:(fun k -> k = L.K_end) in
  let e = expect st L.K_end in
  E_lambda { la_params = params; la_ret = ret; la_vars; la_body; la_at = join t.L.span e.L.span }

and parse_case st : stmt =
  let t = expect st L.K_case in
  let scrut = parse_expr st in
  expect st L.K_of |> ignore;
  (* Arm bodies end at the next label, so they need the label lookahead. *)
  let rec arms acc =
    while accept_kind st L.K_semi do () done;
    match (cur st).L.kind with
    | L.K_end | L.K_else -> List.rev acc
    | _ ->
        let lt = cur st in
        let pat = parse_pattern st in
        expect st L.K_colon |> ignore;
        let rec body acc =
          while accept_kind st L.K_semi do () done;
          match (cur st).L.kind with
          | L.K_end | L.K_else -> List.rev acc
          | _ when is_label_start st -> List.rev acc
          | _ ->
              let s = parse_stmt st in
              body (match s with S_empty -> acc | _ -> s :: acc)
        in
        let body = body [] in
        arms ({ pat; body; arm_at = join lt.L.span (cur st).L.span } :: acc)
  in
  let arms = arms [] in
  let default =
    if accept_kind st L.K_else then
      Some
        (parse_stmt_list st ~stop:(fun k -> k = L.K_end))
    else None
  in
  let e = expect st L.K_end in
  S_case (scrut, arms, default, join t.L.span e.L.span)

and parse_pattern st : pattern =
  let t = cur st in
  match t.L.kind with
  | L.K_constr -> (
      advance st;
      match (cur st).L.kind with
      | L.K_int n ->
          advance st;
          let fields =
            if accept_kind st L.K_lparen then (
              let fs = parse_fields st ~stop:L.K_rparen in
              expect st L.K_rparen |> ignore;
              fs)
            else []
          in
          P_constr (checked_int t.L.span n, fields, t.L.span)
      | _ -> unexpected st "a constructor tag")
  | L.K_int n -> advance st; P_int (Z.of_string n, t.L.span)
  | L.K_ident _ ->
      let name = parse_ident st in
      let binders =
        if accept_kind st L.K_lparen then (
          let rec go acc =
            let b = parse_ident st in
            if accept_kind st L.K_comma then go (b :: acc)
            else List.rev (b :: acc)
          in
          let bs = go [] in
          expect st L.K_rparen |> ignore;
          bs)
        else []
      in
      P_ctor (name, binders)
  | _ -> unexpected st "a case label"

(* ------------------------------------------------------------------ *)
(* Declarations                                                        *)
(* ------------------------------------------------------------------ *)

let parse_names st =
  let rec go acc =
    let n = parse_ident st in
    if accept_kind st L.K_comma then go (n :: acc) else List.rev (n :: acc)
  in
  go []

let parse_var_section st : var_decl list =
  expect st L.K_var |> ignore;
  let rec go acc =
    match (cur st).L.kind with
    | L.K_ident _ ->
        let ns = parse_names st in
        expect st L.K_colon |> ignore;
        let ty = parse_type st in
        expect st L.K_semi |> ignore;
        go (List.rev_append (List.map (fun n -> { v_name = n; v_ty = ty }) ns) acc)
    | _ -> List.rev acc
  in
  go []

let parse_param_list st : param_decl list =
  (* ( [const] a, b: T; ... ) *)
  if not (accept_kind st L.K_lparen) then []
  else
    let rec go acc =
      if (cur st).L.kind = L.K_rparen then List.rev acc
      else (
        if (cur st).L.kind = L.K_var then
          fail_at (cur st).L.span
            "'var' parameters are not supported: routines are pure";
        ignore (accept_kind st L.K_const);
        let ns = parse_names st in
        expect st L.K_colon |> ignore;
        let ty = parse_type st in
        let ps = List.map (fun n -> { p_name = n; p_ty = ty }) ns in
        let acc = List.rev_append ps acc in
        if accept_kind st L.K_semi then go acc
        else if (cur st).L.kind = L.K_rparen then List.rev acc
        else unexpected st "';'")
    in
    let ps = go [] in
    expect st L.K_rparen |> ignore;
    ps

let parse_routine st : routine =
  let kw = cur st in
  let is_fn = kw.L.kind = L.K_function in
  advance st;
  let r_name = parse_ident st in
  let r_params = parse_param_list st in
  let r_ret =
    if is_fn then (
      expect st L.K_colon |> ignore;
      Some (parse_type st))
    else None
  in
  expect st L.K_semi |> ignore;
  let rec vars acc =
    if (cur st).L.kind = L.K_var then vars (acc @ parse_var_section st)
    else acc
  in
  let r_vars = vars [] in
  expect st L.K_begin |> ignore;
  let r_body = parse_stmt_list st ~stop:(fun k -> k = L.K_end) in
  let e = expect st L.K_end in
  expect st L.K_semi |> ignore;
  { r_name; r_params; r_ret; r_vars; r_body; r_at = join kw.L.span e.L.span }

let parse_const_section st : const_decl list =
  expect st L.K_const |> ignore;
  let rec go acc =
    match (cur st).L.kind with
    | L.K_ident _ ->
        let c_name = parse_ident st in
        let c_ty =
          if accept_kind st L.K_colon then Some (parse_type st) else None
        in
        expect st L.K_eq |> ignore;
        let c_val = parse_expr st in
        expect st L.K_semi |> ignore;
        go ({ c_name; c_ty; c_val } :: acc)
    | _ -> List.rev acc
  in
  go []

let parse_params_section st : param_decl list =
  expect st L.K_params |> ignore;
  let rec go acc =
    match (cur st).L.kind with
    | L.K_ident _ ->
        let n = parse_ident st in
        expect st L.K_colon |> ignore;
        let ty = parse_type st in
        expect st L.K_semi |> ignore;
        go ({ p_name = n; p_ty = ty } :: acc)
    | _ -> List.rev acc
  in
  go []

let parse_type_section st : type_decl list =
  expect st L.K_type |> ignore;
  let rec go acc =
    match (cur st).L.kind with
    | L.K_ident _ -> go (parse_type_decl st :: acc)
    | _ -> List.rev acc
  in
  go []

(** Declaration sections up to [begin]/[end]; [uses]/[plutus] header items
    are collected through [on_header]. *)
let parse_decls st ~on_header : decl list =
  let rec go acc =
    match (cur st).L.kind with
    | L.K_type -> go (List.rev_append (List.map (fun t -> D_type t) (parse_type_section st)) acc)
    | L.K_const -> go (List.rev_append (List.map (fun c -> D_const c) (parse_const_section st)) acc)
    | L.K_var -> go (List.rev_append (List.map (fun v -> D_var v) (parse_var_section st)) acc)
    | L.K_params -> go (D_params (parse_params_section st) :: acc)
    | L.K_function | L.K_procedure -> go (D_routine (parse_routine st) :: acc)
    | L.K_uses | L.K_plutus | L.K_interface | L.K_implementation ->
        on_header ();
        go acc
    | _ -> List.rev acc
  in
  go []

let parse_compilation st : compilation =
  let t = cur st in
  match t.L.kind with
  | L.K_program ->
      advance st;
      let name = parse_ident st in
      expect st L.K_semi |> ignore;
      let uses = ref [] and plutus = ref false in
      let on_header () =
        match (cur st).L.kind with
        | L.K_uses ->
            advance st;
            uses := !uses @ parse_names st;
            expect st L.K_semi |> ignore
        | L.K_plutus ->
            advance st;
            if is_word (cur st) "v3" then advance st
            else unexpected st "'v3' (PasCard targets Plutus V3)";
            expect st L.K_semi |> ignore;
            plutus := true
        | _ -> advance st
      in
      let decls = parse_decls st ~on_header in
      expect st L.K_begin |> ignore;
      let body = parse_stmt_list st ~stop:(fun k -> k = L.K_end) in
      let e = expect st L.K_end in
      expect st L.K_dot |> ignore;
      if (cur st).L.kind <> L.K_eof then unexpected st "end of input";
      Program
        { name; uses = !uses; plutus = !plutus; decls; body;
          at = join t.L.span e.L.span }
  | L.K_unit ->
      advance st;
      let u_name = parse_ident st in
      expect st L.K_semi |> ignore;
      let u_decls = parse_decls st ~on_header:(fun () -> advance st) in
      expect st L.K_end |> ignore;
      expect st L.K_dot |> ignore;
      if (cur st).L.kind <> L.K_eof then unexpected st "end of input";
      Unit { u_name; u_decls }
  | _ -> unexpected st "'program' or 'unit'"

let syntax_diagnostic (at : span) message =
  D.error ~code:"PASC-EP-E002" ~message ~primary:(to_loc at)
    ~origin:D.Parser ~language_id ()

(** Parse a whole source file. Theorem annotations are blanked first,
    same length, newlines kept, so a file with and without them lowers
    to the same UPLC. *)
let parse ~filename (src : string) : (compilation, D.t) result =
  match
    Cabol_blaster.Blaster_family.extract_surface ~language:Pascard ~filename
      src
  with
  | Error msg ->
      Error (syntax_diagnostic (span filename (pos 1 1) (pos 1 1)) msg)
  | Ok surface ->
  match L.tokenize ~file:filename surface.stripped with
  | Error e ->
      Error
        (D.error ~code:e.L.code ~message:e.L.message ~primary:(to_loc e.L.at)
           ~origin:D.Parser ~language_id ())
  | Ok toks -> (
      let st = { toks = Array.of_list toks; i = 0 } in
      try Ok (parse_compilation st)
      with Syntax (at, msg) -> Error (syntax_diagnostic at msg))

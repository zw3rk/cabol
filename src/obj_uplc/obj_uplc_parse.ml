(** Obj-uplC parser: Objective-C message sends are the only bracket
    form (C postfix subscript is banned), selectors are keyed by their
    full canonical string, and unparenthesized ternary is not in v1. *)
open Obj_uplc_ast
module Lex = Obj_uplc_lex

type t = { toks : Lex.token array; idx : int ref; path : string }

let peek_at p n =
  let i = !(p.idx) + n in
  if i < Array.length p.toks then Some p.toks.(i) else None

let peek p = peek_at p 0
let cur_span p =
  match peek p with Some tk -> tk.Lex.span | None -> dummy_span p.path
let bump p = incr p.idx
let at_eof p =
  match peek p with None -> true | Some { Lex.kind = Lex.Eof; _ } -> true | _ -> false

let fail p ?help code msg = refuse ?help code (cur_span p) msg
let fail_at _p sp ?help code msg = refuse ?help code sp msg

let is_sym p s =
  match peek p with
  | Some { Lex.kind = Lex.Sym s'; _ } -> String.equal s s'
  | _ -> false

let is_ident p s =
  match peek p with
  | Some { Lex.kind = Lex.Ident s'; _ } -> String.equal s s'
  | _ -> false

let eat_sym p s = if is_sym p s then (bump p; true) else false
let eat_ident p s = if is_ident p s then (bump p; true) else false

let expect_sym p s =
  if eat_sym p s then () else
    fail p "OU-E-PARSE" (Printf.sprintf "expected '%s'" s)

let expect_ident p =
  match peek p with
  | Some { Lex.kind = Lex.Ident name; span } -> bump p; (name, span)
  | _ -> fail p "OU-E-PARSE" "expected identifier"

let expect_keyword p kw =
  if eat_ident p kw then () else
    fail p "OU-E-PARSE" (Printf.sprintf "expected '%s'" kw)

let rec parse_type p =
  let (name, _sp) = expect_ident p in
  if eat_sym p "<" then begin
    let inner = parse_type p in
    expect_sym p ">";
    match name with
    | "List" -> TListOf inner
    | "Option" -> TOptionOf inner
    | _ ->
        fail p "OU-E-PARSE"
          (Printf.sprintf "generic type '%s<...>' is not supported (only List/Option)" name)
  end else TNamed name

let try_parse_type p =
  let saved = !(p.idx) in
  try Some (parse_type p)
  with Refuse _ -> p.idx := saved; None

let parse_int_token p =
  match peek p with
  | Some { Lex.kind = Lex.Int z; _ } -> bump p; z
  | _ -> fail p "OU-E-PARSE" "expected integer literal (constr tag / decimal)"

let rec parse_expr p = parse_or p

and parse_or p =
  let lhs = parse_and p in
  let rec go lhs =
    if eat_sym p "||" then
      let rhs = parse_and p in
      go (mk_expr lhs.e_span (EBinop (Or, lhs, rhs)))
    else lhs
  in
  go lhs

and parse_and p =
  let lhs = parse_eq p in
  let rec go lhs =
    if eat_sym p "&&" then
      let rhs = parse_eq p in
      go (mk_expr lhs.e_span (EBinop (And, lhs, rhs)))
    else lhs
  in
  go lhs

and parse_eq p =
  let lhs = parse_cmp p in
  let rec go lhs =
    if eat_sym p "==" then
      let rhs = parse_cmp p in
      go (mk_expr lhs.e_span (EBinop (Eq, lhs, rhs)))
    else if eat_sym p "!=" then
      let rhs = parse_cmp p in
      go (mk_expr lhs.e_span (EBinop (Neq, lhs, rhs)))
    else lhs
  in
  go lhs

and parse_cmp p =
  let lhs = parse_add p in
  let rec go lhs =
    let op =
      if eat_sym p "<=" then Some Lte
      else if eat_sym p ">=" then Some Gte
      else if eat_sym p "<" then Some Lt
      else if eat_sym p ">" then Some Gt
      else None
    in
    match op with
    | Some op ->
        let rhs = parse_add p in
        go (mk_expr lhs.e_span (EBinop (op, lhs, rhs)))
    | None -> lhs
  in
  go lhs

and parse_add p =
  let lhs = parse_mul p in
  let rec go lhs =
    if eat_sym p "+" then
      let rhs = parse_mul p in
      go (mk_expr lhs.e_span (EBinop (Add, lhs, rhs)))
    else if eat_sym p "-" then
      let rhs = parse_mul p in
      go (mk_expr lhs.e_span (EBinop (Sub, lhs, rhs)))
    else lhs
  in
  go lhs

and parse_mul p =
  let lhs = parse_unary p in
  let rec go lhs =
    if eat_sym p "*" then
      let rhs = parse_unary p in
      go (mk_expr lhs.e_span (EBinop (Mul, lhs, rhs)))
    else if eat_sym p "/" then
      let rhs = parse_unary p in
      go (mk_expr lhs.e_span (EBinop (Div, lhs, rhs)))
    else if eat_sym p "%" then
      let rhs = parse_unary p in
      go (mk_expr lhs.e_span (EBinop (Mod, lhs, rhs)))
    else lhs
  in
  go lhs

and parse_unary p =
  let sp = cur_span p in
  if eat_sym p "!" then mk_expr sp (EUnop (Not, parse_unary p))
  else if eat_sym p "-" then mk_expr sp (EUnop (Neg, parse_unary p))
  else parse_postfix p

and parse_postfix p =
  let rec go e =
    if eat_sym p "." then begin
      let (name, _sp) = expect_ident p in
      go (mk_expr e.e_span (EField (e, name)))
    end else if is_sym p "[" then
      fail p ~help:"C postfix subscript expr[idx] is banned in Obj-uplC; \
                    '[' always starts a message send, e.g. [xs objectAtIndex:i]"
        "OU-E-PARSE"
        "postfix subscript is not Obj-uplC syntax (use a message send)"
    else e
  in
  go (parse_primary p)

and parse_primary p =
  let sp = cur_span p in
  match peek p with
  | Some { Lex.kind = Lex.Int z; _ } -> bump p; mk_expr sp (EInt z)
  | Some { Lex.kind = Lex.Hex h; _ } -> bump p; mk_expr sp (EHex h)
  | Some { Lex.kind = Lex.Str s; _ } -> bump p; mk_expr sp (EStr s)
  | Some { Lex.kind = Lex.Ident "true"; _ } ->
      bump p; mk_expr sp (EBool true)
  | Some { Lex.kind = Lex.Ident "false"; _ } ->
      bump p; mk_expr sp (EBool false)
  | Some { Lex.kind = Lex.Ident name; _ } ->
      bump p; mk_expr sp (EVar name)
  | Some { Lex.kind = Lex.Sym "("; _ } ->
      bump p;
      let e = parse_expr p in
      expect_sym p ")";
      e
  | Some { Lex.kind = Lex.Sym "@"; _ } -> bump p; parse_at_expr p sp
  | Some { Lex.kind = Lex.Sym "["; _ } -> bump p; parse_msg_send p sp
  | Some { Lex.kind = Lex.Sym "?"; _ } ->
      fail p ~help:"ternary ?: is omitted from Obj-uplC v1"
        "OU-E-PARSE" "the ?: operator is not part of Obj-uplC v1"
  | _ -> fail p "OU-E-PARSE" "expected expression"

and parse_at_expr p sp =
  match peek p with
  | Some { Lex.kind = Lex.Str s; _ } ->
      bump p; mk_expr sp (EStr s)
  | Some { Lex.kind = Lex.Ident "encode"; _ } ->
      bump p; expect_sym p "(";
      let e = parse_expr p in
      expect_sym p ")";
      mk_expr sp (EEncode e)
  | Some { Lex.kind = Lex.Ident "decode"; _ } ->
      bump p; expect_sym p "(";
      let ty = parse_type p in
      expect_sym p ",";
      let e = parse_expr p in
      expect_sym p ")";
      mk_expr sp (EDecode (ty, e))
  | Some { Lex.kind = Lex.Ident name; _ } ->
      bump p;
      if eat_sym p "{" then begin
        let rec fields acc =
          if eat_sym p "}" then List.rev acc
          else begin
            expect_sym p ".";
            let (fname, _fsp) = expect_ident p in
            expect_sym p "=";
            let fe = parse_expr p in
            let acc = (fname, fe) :: acc in
            if eat_sym p "," then fields acc else begin
              expect_sym p "}";
              List.rev acc
            end
          end
        in
        mk_expr sp (ERecordLit (name, fields []))
      end else if eat_sym p "(" then begin
        let rec args acc =
          if eat_sym p ")" then List.rev acc
          else begin
            let a = parse_expr p in
            let acc = a :: acc in
            if eat_sym p "," then args acc else begin
              expect_sym p ")";
              List.rev acc
            end
          end
        in
        mk_expr sp (EVariantLit (name, None, args []))
      end else mk_expr sp (EVariantLit (name, None, []))
  | _ -> fail p "OU-E-PARSE" "expected '@encode', '@decode', record or variant literal after '@'"

and parse_msg_send p sp =
  (* receiver is a unary-level expression; selector keywords follow *)
  let recv = parse_unary p in
  let is_keyword =
    match peek p, peek_at p 1 with
    | Some { Lex.kind = Lex.Ident _; _ }, Some { Lex.kind = Lex.Sym ":"; _ } -> true
    | _ -> false
  in
  if not is_keyword then begin
    let (first, fspan) = expect_ident p in
    expect_sym p "]";
    mk_expr sp (EMsgSend (recv, [ first ], [], [ fspan ]))
  end else begin
    let rec keyword_args parts spans args =
      let (part, pspan) = expect_ident p in
      expect_sym p ":";
      (* The argument ends at the next top-level IDENT ':' keyword or
         at ']'; ternary is absent in v1 so ':' is unambiguous here. *)
      let arg = parse_expr p in
      let parts = part :: parts and spans = pspan :: spans and args = arg :: args in
      match peek p, peek_at p 1 with
      | Some { Lex.kind = Lex.Ident _; _ }, Some { Lex.kind = Lex.Sym ":"; _ } ->
          keyword_args parts spans args
      | _ -> (List.rev parts, List.rev spans, List.rev args)
    in
    let (parts, spans, args) = keyword_args [] [] [] in
    expect_sym p "]";
    mk_expr sp (EMsgSend (recv, parts, args, spans))
  end

let at_switch_boundary p =
  is_sym p "}"
  || (match peek p with
      | Some { Lex.kind = Lex.Ident ("case" | "default"); _ } -> true
      | _ -> false)

let rec parse_stmts p =
  if at_eof p || is_sym p "}" then []
  else
    let ss = parse_stmt p in
    ss @ parse_stmts p

and parse_stmt_or_block p =
  if eat_sym p "{" then begin
    let ss = parse_stmts p in
    expect_sym p "}";
    ss
  end else parse_stmt p

and parse_stmt p =
  let sp = cur_span p in
  if eat_sym p "{" then begin
    (* R2: a standalone brace block is a scoped SBlock, not inline
       stmts — declarations inside must not leak out. *)
    let ss = parse_stmts p in
    expect_sym p "}";
    [ mk_stmt sp (SBlock ss) ]
  end else if is_ident p "if" then begin
    bump p; expect_sym p "(";
    let cond = parse_expr p in
    expect_sym p ")";
    let then_ss = parse_stmt_or_block p in
    let else_ss =
      if eat_ident p "else" then Some (parse_stmt_or_block p) else None
    in
    [ mk_stmt sp (SIf (cond, then_ss, else_ss)) ]
  end else if is_ident p "switch" then begin
    bump p; expect_sym p "(";
    let scrut = parse_expr p in
    expect_sym p ")"; expect_sym p "{";
    let rec arms acc def =
      if eat_sym p "}" then (List.rev acc, def)
      else if eat_ident p "default" then begin
        (match def with
        | Some _ ->
            fail p "OU-E-PARSE" "duplicate 'default:' in switch"
        | None -> ());
        expect_sym p ":";
        let rec body acc2 =
          if at_switch_boundary p then List.rev acc2
          else body (List.rev_append (parse_stmt p) acc2)
        in
        arms acc (Some (body []))
      end else if eat_ident p "case" then begin
        expect_sym p "@";
        let (aname, _asp) = expect_ident p in
        let binders =
          if eat_sym p "(" then begin
            let rec bs acc =
              if eat_sym p ")" then List.rev acc
              else begin
                let bsp = cur_span p in
                let saved = !(p.idx) in
                let b =
                  match try_parse_type p with
                  | Some ty -> (
                      match peek p with
                      | Some { Lex.kind = Lex.Ident _; _ } ->
                          let (n, _s) = expect_ident p in
                          { sb_ty = Some ty; sb_name = n; sb_span = bsp }
                      | _ ->
                          p.idx := saved;
                          let (n, _s) = expect_ident p in
                          { sb_ty = None; sb_name = n; sb_span = bsp })
                  | None ->
                      let (n, _s) = expect_ident p in
                      { sb_ty = None; sb_name = n; sb_span = bsp }
                in
                let acc = b :: acc in
                if eat_sym p "," then bs acc
                else begin
                  expect_sym p ")";
                  List.rev acc
                end
              end
            in
            bs []
          end else []
        in
        expect_sym p ":";
        let rec body acc2 =
          if at_switch_boundary p then List.rev acc2
          else body (List.rev_append (parse_stmt p) acc2)
        in
        arms
          ({ sa_name = aname; sa_binders = binders; sa_body = body []; sa_span = sp } :: acc)
          def
      end else fail p "OU-E-PARSE" "expected 'case', 'default' or '}' in switch"
    in
    let (arms, def) = arms [] None in
    [ mk_stmt sp (SSwitch (scrut, arms, def)) ]
  end else if is_ident p "for" then begin
    bump p; expect_sym p "(";
    let ty = parse_type p in
    let (name, _nsp) = expect_ident p in
    expect_keyword p "in";
    let coll = parse_expr p in
    expect_sym p ")";
    let body = parse_stmt_or_block p in
    [ mk_stmt sp (SForIn (ty, name, coll, body)) ]
  end else if is_ident p "return" then begin
    bump p;
    if eat_sym p ";" then [ mk_stmt sp (SReturn None) ]
    else begin
      let e = parse_expr p in
      expect_sym p ";";
      [ mk_stmt sp (SReturn (Some e)) ]
    end
  end else if is_ident p "require" then begin
    bump p; expect_sym p "(";
    let e = parse_expr p in
    expect_sym p ")"; expect_sym p ";";
    [ mk_stmt sp (SRequire e) ]
  end else if is_ident p "break" then begin
    bump p; expect_sym p ";";
    [ mk_stmt sp SBreak ]
  end else if is_ident p "continue" then begin
    bump p; expect_sym p ";";
    [ mk_stmt sp SContinue ]
  end else begin
    (* declaration? speculative: Type name (= | ;) *)
    let saved = !(p.idx) in
    match try_parse_type p with
    | Some ty -> (
        match peek p with
        | Some { Lex.kind = Lex.Ident name; _ } -> (
            bump p;
            if eat_sym p "=" then begin
              let e = parse_expr p in
              expect_sym p ";";
              [ mk_stmt sp (SDecl (ty, name, e)) ]
            end else if is_sym p ";" then
              fail_at p sp ~help:"declare with an initializer, e.g. Int count = 0;"
                "OU-E-INIT"
                "uninitialized declaration is forbidden in Obj-uplC (definite initialization)"
            else begin
              p.idx := saved;
              parse_expr_stmt p sp
            end)
        | _ ->
            p.idx := saved;
            parse_expr_stmt p sp)
    | None -> parse_expr_stmt p sp
  end

and parse_expr_stmt p sp =
  let e = parse_expr p in
  if eat_sym p "=" then begin
    let rhs = parse_expr p in
    expect_sym p ";";
    let lhs_name =
      match e.e_kind with
      | EVar n -> n
      | EField (root, f) -> (
          match root.e_kind with
          | EVar n -> n ^ "\x00" ^ f
          | _ -> fail_at p sp "OU-E-PARSE" "assignment target must be a variable or its field")
      | _ -> fail_at p sp "OU-E-PARSE" "assignment target must be a variable"
    in
    [ mk_stmt sp (SAssign (lhs_name, rhs, sp)) ]
  end else begin
    expect_sym p ";";
    [ mk_stmt sp (SExpr e) ]
  end

let parse_field_decls p =
  let rec go acc =
    if eat_sym p "}" then List.rev acc
    else begin
      let fsp = cur_span p in
      let ty = parse_type p in
      let (name, _sp) = expect_ident p in
      expect_sym p ";";
      go ({ f_name = name; f_ty = ty; f_span = fsp } :: acc)
    end
  in
  go []

let parse_method p =
  let sp = cur_span p in
  expect_sym p "-";
  expect_sym p "(";
  let ret = parse_type p in
  expect_sym p ")";
  let (first, fspan) = expect_ident p in
  let is_kw =
    match peek p with
    | Some { Lex.kind = Lex.Sym ":"; _ } -> true
    | _ -> false
  in
  let (parts, spans, params) =
    if not is_kw then ([ first ], [ fspan ], [])
    else begin
      let rec go parts spans params =
        expect_sym p ":";
        expect_sym p "(";
        let ty = parse_type p in
        expect_sym p ")";
        let (pname, pspan) = expect_ident p in
        let parts = parts in
        (* binder name belongs to the part just consumed *)
        match peek p with
        | Some { Lex.kind = Lex.Ident _; _ } when
              (match peek_at p 1 with
               | Some { Lex.kind = Lex.Sym ":"; _ } -> true
               | _ -> false) ->
            let (npart, nspan) = expect_ident p in
            go (parts @ [ npart ]) (spans @ [ nspan ]) (params @ [ (ty, pname, pspan) ])
        | _ -> (parts, spans, params @ [ (ty, pname, pspan) ])
      in
      go [ first ] [ fspan ] []
    end
  in
  expect_sym p "{";
  let body = parse_stmts p in
  expect_sym p "}";
  { m_ret = ret; m_parts = parts; m_params = params; m_body = body; m_span = sp; m_part_spans = spans }

let parse_source ~path source =
  let toks = Lex.tokenize ~path source in
  let p = { toks = Array.of_list toks; idx = ref 0; path } in
  let prog_span =
    match toks with [] -> dummy_span path | tk :: _ -> tk.Lex.span
  in
  let rec top acc =
    if at_eof p then List.rev acc
    else if eat_sym p "@" then begin
      let dsp = cur_span p in
      let (kw, _ksp) = expect_ident p in
      match kw with
      | "record" -> (
          let tag =
            if eat_sym p "(" then begin
              let z = parse_int_token p in
              expect_sym p ")";
              Z.to_int z
            end else 0
          in
          let (name, _sp) = expect_ident p in
          expect_sym p "{";
          let fields = parse_field_decls p in
          top
            (TType
               { d_name = name; d_kind = DRecord { tag; fields }; d_span = dsp }
             :: acc))
      | "variant" -> (
          let (name, _sp) = expect_ident p in
          expect_sym p "{";
          let rec arms acc2 =
            if eat_sym p "}" then List.rev acc2
            else begin
              let asp = cur_span p in
              let (aname, _asp2) = expect_ident p in
              let fields =
                if eat_sym p "(" then begin
                  let rec fs acc3 =
                    if eat_sym p ")" then List.rev acc3
                    else begin
                      let fsp = cur_span p in
                      let ty = parse_type p in
                      let (fname, _fsp2) = expect_ident p in
                      let acc3 =
                        { f_name = fname; f_ty = ty; f_span = fsp } :: acc3
                      in
                      if eat_sym p "," then fs acc3
                      else begin
                        expect_sym p ")";
                        List.rev acc3
                      end
                    end
                  in
                  fs []
                end else []
              in
              expect_sym p "=";
              let tag = Z.to_int (parse_int_token p) in
              ignore (eat_sym p ",");
              arms
                ({ a_name = aname; a_tag = tag; a_fields = fields; a_span = asp }
                 :: acc2)
            end
          in
          let arms = arms [] in
          top
            (TType
               { d_name = name; d_kind = DVariant { arms }; d_span = dsp }
             :: acc))
      | "opaque" ->
          let (name, _sp) = expect_ident p in
          expect_sym p ";";
          top (TType { d_name = name; d_kind = DOpaque; d_span = dsp } :: acc)
      | "params" ->
          expect_sym p "{";
          let fields = parse_field_decls p in
          top (TParams (fields, dsp) :: acc)
      | "target" ->
          expect_sym p "(";
          let (_t, _tsp) = expect_ident p in
          (* target names may contain '-' lexed separately; accept *)
          while is_sym p "-" do
            bump p;
            ignore (expect_ident p)
          done;
          expect_sym p ")";
          ignore (eat_sym p ";");
          top acc
      | "validator" -> (
          let purpose =
            if eat_sym p "(" then begin
              let (pur, _psp) = expect_ident p in
              expect_sym p ")";
              Some pur
            end else None
          in
          let (name, _sp) = expect_ident p in
          if eat_sym p "{" then begin
            let rec inner methods types params =
              if eat_sym p "}" then (methods, types, params)
              else if is_sym p "-" then
                inner (parse_method p :: methods) types params
              else if eat_sym p "@" then begin
                let (ikw, _iksp) = expect_ident p in
                match ikw with
                | "record" -> (
                    let tag =
                      if eat_sym p "(" then begin
                        let z = parse_int_token p in
                        expect_sym p ")";
                        Z.to_int z
                      end else 0
                    in
                    let (tname, _tsp) = expect_ident p in
                    expect_sym p "{";
                    let fields = parse_field_decls p in
                    inner methods
                      (TType { d_name = tname; d_kind = DRecord { tag; fields }; d_span = dsp }
                       :: types)
                      params)
                | "variant" | "opaque" | "params" ->
                    fail p "OU-E-PARSE"
                      "only @record blocks nest inside @validator { ... }; \
                       declare variants/opaques/params at top level"
                | _ ->
                    fail p "OU-E-PARSE"
                      (Printf.sprintf "unknown directive '@%s' inside validator" ikw)
              end else fail p "OU-E-PARSE" "expected a method or @record inside @validator block"
            in
            let (methods, types, params) = inner [] [] None in
            ignore params;
            top
              (TValidator
                 { v_name = name; v_purpose = purpose;
                   v_methods = List.rev methods; v_span = dsp }
               :: (List.rev types @ acc))
          end else begin
            ignore (eat_sym p ";");
            top
              (TValidator
                 { v_name = name; v_purpose = purpose; v_methods = []; v_span = dsp }
               :: acc)
          end)
      | "implementation" -> (
          let (name, _sp) = expect_ident p in
          ignore (eat_sym p "{");
          let rec methods acc =
            if eat_sym p "@" then begin
              let (ekw, _esp) = expect_ident p in
              if String.equal ekw "end" then List.rev acc
              else fail p "OU-E-PARSE" "expected '@end' to close @implementation"
            end else if at_eof p then
              fail p "OU-E-PARSE" "unterminated @implementation (expected '@end')"
            else methods (parse_method p :: acc)
          in
          let ms = methods [] in
          let _ = eat_sym p "}" in
          top (TImpl (name, ms, dsp) :: acc))
      | "ledger" | "argument" ->
          fail_at p dsp ~help:"use: objuplc midnight FILE (Midnight ZKIR adapter)"
            "OU-E-TARGET"
            "Midnight declarations require the midnight adapter; use 'objuplc midnight'"
      | "end" -> fail_at p dsp "OU-E-PARSE" "'@end' without '@implementation'"
      | other ->
          fail_at p dsp "OU-E-PARSE"
            (Printf.sprintf "unknown directive '@%s'" other)
    end else if is_sym p "-" then
      fail p "OU-E-PARSE"
        "methods belong inside '@implementation Name ... @end'"
    else
      fail p "OU-E-PARSE"
        "expected a declaration starting with '@' (@record/@variant/@opaque/@params/@validator/@implementation)"
  in
  let decls = top [] in
  { prog_decls = decls; prog_span }

let parse_source' = parse_source




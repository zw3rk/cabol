(** LinAda parser (recursive descent over [Linada_lex] tokens). *)
open Linada_ast

module Lex = Linada_lex

type parser = {
  toks : Lex.token array;
  idx : int ref;
  path : string;
}

let cur p =
  let i = !(p.idx) in
  p.toks.(i)
let peek_at p n =
  let i = min (!(p.idx) + n) (Array.length p.toks - 1) in
  p.toks.(i)
let bump p = p.idx := !(p.idx) + 1
let span_of p = (cur p).Lex.span
let err p msg = raise (Refuse ("LINA-E-PARSE", span_of p, msg, None, []))

let at_eof p = match (cur p).Lex.kind with Lex.Eof -> true | _ -> false

let accept_sym p s =
  match (cur p).Lex.kind with
  | Lex.Sym s' when s' = s -> bump p; true
  | _ -> false

let accept_kw p s =
  match (cur p).Lex.kind with
  | Lex.Kw s' when s' = s -> bump p; true
  | _ -> false

let found_token p = match (cur p).Lex.kind with
  | Lex.Ident n -> "'" ^ n ^ "'"
  | Lex.Kw n -> "keyword '" ^ n ^ "'"
  | Lex.Sym n -> "'" ^ n ^ "'"
  | Lex.Int z -> "'" ^ Z.to_string z ^ "'"
  | Lex.Str _ -> "a string literal"
  | Lex.Hex _ -> "a hex literal"
  | Lex.Eof -> "end of input"

let expect_sym p s =
  if not (accept_sym p s) then
    err p (Printf.sprintf "expected '%s', found %s" s (found_token p))

let expect_ident p =
  match (cur p).Lex.kind with
  | Lex.Ident n -> bump p; n
  | _ -> err p "expected identifier"

let tag_of_int_at sp z =
  if Z.compare z Z.zero < 0 || Z.compare z (Z.of_string "1073741823") > 0 then
    raise
      (Refuse
         ( "LINA-E-PARSE-TAG", sp,
           "constructor tag out of range 0..1073741823 (js_of_ocaml-safe)", None, [] ));
  Z.to_int z

let expect_tag p =
  let sp = span_of p in
  match (cur p).Lex.kind with
  | Lex.Int z -> bump p; tag_of_int_at sp z
  | _ -> err p "expected integer constructor tag after '@'"

let builtin_ty = function
  | "Int" -> Some TInt
  | "Bool" -> Some TBool
  | "Bytes" -> Some TBytes
  | "Pkh" -> Some TPkh
  | "PolicyId" -> Some TPolicyId
  | "ScriptHash" -> Some TScriptHash
  | "Hash32" -> Some THash32
  | "AssetName" -> Some TAssetName
  | "TokenName" -> Some TTokenName
  | "PosixTime" -> Some TPosix
  | "Lovelace" -> Some TLovelace
  | "Bps" -> Some TBps
  | "Unit" -> Some TUnit
  | "Data" -> Some TOpaque
  | "OpaqueData" -> Some TOpaque
  | "BlsG1" -> Some TBlsG1
  | "BlsG2" -> Some TBlsG2
  | "BlsMlResult" -> Some TBlsMl
  | _ -> None

let rec parse_ty p =
  if accept_sym p "&" then TBorrow (parse_ty p)
  else if accept_sym p "(" then begin
    let t1 = parse_ty p in
    if accept_sym p "," then begin
      let rec more acc =
        let t = parse_ty p in
        let acc = t :: acc in
        if accept_sym p "," then more acc else List.rev acc
      in
      let ts = more [ t1 ] in
      expect_sym p ")";
      TTuple ts
    end else begin
      expect_sym p ")";
      t1
    end
  end else begin
    let sp = span_of p in
    ignore sp;
    let name = expect_ident p in
    match name with
    | "List" ->
        expect_sym p "<";
        let t = parse_ty p in
        expect_sym p ">";
        TList t
    | "Option" ->
        expect_sym p "<";
        let t = parse_ty p in
        expect_sym p ">";
        TOption t
    | "Map" ->
        expect_sym p "<";
        let k = parse_ty p in
        expect_sym p ",";
        let v = parse_ty p in
        expect_sym p ">";
        TMap (k, v)
    | _ -> (
        match builtin_ty name with
        | Some t -> t
        | None -> TNamed name)
  end

let parse_param p =
  let sp = span_of p in
  let borrow = accept_sym p "&" in
  let name = expect_ident p in
  expect_sym p ":";
  let ty = parse_ty p in
  let (ty, borrow) =
    match ty with TBorrow t -> (t, true) | t -> (t, borrow)
  in
  { p_name = name; p_ty = ty; p_borrow = borrow; p_span = sp }

let parse_params p =
  expect_sym p "(";
  let rec loop acc =
    if accept_sym p ")" then List.rev acc
    else begin
      let par = parse_param p in
      if accept_sym p "," then loop (par :: acc) else begin
        expect_sym p ")";
        List.rev (par :: acc)
      end
    end
  in
  loop []

let parse_fields p =
  let rec loop acc =
    let sp = span_of p in
    let name = expect_ident p in
    expect_sym p ":";
    let ty = parse_ty p in
    let f = { f_name = name; f_ty = ty; f_span = sp } in
    if accept_sym p "," then
      if
        (match (cur p).Lex.kind with
        | Lex.Sym "}" | Lex.Sym ")" | Lex.Sym "]" -> true
        | _ -> false)
      then List.rev (f :: acc)
      else loop (f :: acc)
    else List.rev (f :: acc)
  in
  loop []

let rec parse_type_decl_body p =
  let sp = span_of p in
  let cap =
    if accept_kw p "linear" then Some CapLinear
    else if accept_kw p "affine" then Some CapAffine
    else if accept_kw p "copy" then Some CapCopy
    else None
  in
  match (cur p).Lex.kind with
  | Lex.Kw "record" ->
      bump p;
      let name = expect_ident p in
      let tag = if accept_sym p "@" then expect_tag p else 0 in
      expect_sym p "{";
      let fields =
        if accept_sym p "}" then []
        else begin
          let fs = parse_fields p in
          expect_sym p "}";
          fs
        end
      in
      let _ = accept_sym p ";" in
      { d_name = name; d_span = sp;
        d_kind = DRecord { tag; fields; cap } }
  | Lex.Kw "variant" ->
      bump p;
      let name = expect_ident p in
      expect_sym p "{";
      let rec arm acc =
        let asp = span_of p in
        let aname = expect_ident p in
        expect_sym p "@";
        let atag = expect_tag p in
        let afields =
          if accept_sym p "(" then begin
            if accept_sym p ")" then []
            else begin
              let fs = parse_fields p in
              expect_sym p ")";
              fs
            end
          end else if accept_sym p "[" then begin
            if accept_sym p "]" then []
            else begin
              let fs = parse_fields p in
              expect_sym p "]";
              fs
            end
          end else []
        in
        let a = { a_name = aname; a_tag = atag; a_fields = afields; a_span = asp } in
        if accept_sym p "," then
          if (match (cur p).Lex.kind with Lex.Sym "}" -> true | _ -> false) then
            List.rev (a :: acc)
          else arm (a :: acc)
        else List.rev (a :: acc)
      in
      let arms =
        if accept_sym p "}" then []
        else begin
          let ars = arm [] in
          expect_sym p "}";
          ars
        end
      in
      let _ = accept_sym p ";" in
      { d_name = name; d_span = sp; d_kind = DVariant { arms; cap } }
  | Lex.Kw "opaque" ->
      bump p;
      let name = expect_ident p in
      expect_sym p ";";
      { d_name = name; d_span = sp; d_kind = DOpaque }
  | Lex.Kw "type" ->
      bump p;
      let name = expect_ident p in
      expect_sym p "=";
      let aliased = parse_ty p in
      let range =
        if accept_kw p "range" then begin
          let bound () =
            let neg = accept_sym p "-" in
            match (cur p).Lex.kind with
            | Lex.Int z -> bump p; if neg then Z.neg z else z
            | _ -> err p "range bounds must be integer literals"
          in
          let lo = bound () in
          expect_sym p "..";
          let hi = bound () in
          Some (lo, hi)
        end else None
      in
      expect_sym p ";";
      { d_name = name; d_span = sp; d_kind = DAlias { aliased; range } }
  | _ -> err p "expected record, variant, opaque, or type declaration"

and parse_expr p = parse_or p

and parse_or p =
  let rec go lhs =
    let sp = span_of p in
    if accept_sym p "||" then begin
      let rhs = parse_and p in
      go (mk_expr sp (EBinop (Or, lhs, rhs)))
    end else lhs
  in
  go (parse_and p)

and parse_and p =
  let rec go lhs =
    let sp = span_of p in
    if accept_sym p "&&" then begin
      let rhs = parse_cmp p in
      go (mk_expr sp (EBinop (And, lhs, rhs)))
    end else lhs
  in
  go (parse_cmp p)

and parse_cmp p =
  let lhs = parse_add p in
  let sp = span_of p in
  let op =
    if accept_sym p "==" then Some Eq
    else if accept_sym p "!=" then Some Neq
    else if accept_sym p "<=" then Some Lte
    else if accept_sym p ">=" then Some Gte
    else if accept_sym p "<" then Some Lt
    else if accept_sym p ">" then Some Gt
    else if (match (cur p).Lex.kind with Lex.Sym "=" -> true | _ -> false) then
      raise
        (Refuse
           ( "LINA-E-PARSE-EQ",
             sp,
             "LinAda refuses bare '=' in expressions; use '==' for equality \
              (declaration bindings let/const/type still use '=')",
             None, [] ))
    else None
  in
  match op with
  | None -> lhs
  | Some op ->
      let rhs = parse_add p in
      mk_expr sp (EBinop (op, lhs, rhs))

and parse_add p =
  let rec go lhs =
    let sp = span_of p in
    if accept_sym p "+" then go (mk_expr sp (EBinop (Add, lhs, parse_mul p)))
    else if accept_sym p "-" then go (mk_expr sp (EBinop (Sub, lhs, parse_mul p)))
    else lhs
  in
  go (parse_mul p)

and parse_mul p =
  let rec go lhs =
    let sp = span_of p in
    if accept_sym p "*" then go (mk_expr sp (EBinop (Mul, lhs, parse_unary_expr p)))
    else if accept_sym p "/" then go (mk_expr sp (EBinop (Div, lhs, parse_unary_expr p)))
    else if accept_sym p "%" then go (mk_expr sp (EBinop (Mod, lhs, parse_unary_expr p)))
    else lhs
  in
  go (parse_unary_expr p)

and parse_unary_expr p =
  let sp = span_of p in
  if accept_sym p "!" then
    mk_expr sp (EUnop (Not, parse_unary_expr p))
  else if accept_sym p "-" then
    mk_expr sp (EUnop (Neg, parse_unary_expr p))
  else if accept_sym p "&" then
    mk_expr sp (EUnop (Borrow, parse_unary_expr p))
  else parse_postfix p

and parse_postfix p =
  let rec go base =
    let sp = span_of p in
    if accept_sym p "." then begin
      let name = expect_ident p in
      go (mk_expr sp (EField (base, name)))
    end else if accept_sym p "(" then begin
      let rec args acc =
        if accept_sym p ")" then List.rev acc
        else begin
          let a = parse_expr p in
          if accept_sym p "," then args (a :: acc)
          else begin
            expect_sym p ")";
            List.rev (a :: acc)
          end
        end
      in
      go (mk_expr sp (ECall (base, args [])))
    end else base
  in
  go (parse_primary p)

and parse_primary p =
  let sp = span_of p in
  match (cur p).Lex.kind with
  | Lex.Int z -> bump p; mk_expr sp (EInt z)
  | Lex.Hex s -> bump p; mk_expr sp (EHex s)
  | Lex.Str s -> bump p; mk_expr sp (EStr s)
  | Lex.Kw "true" -> bump p; mk_expr sp (EBool true)
  | Lex.Kw "false" -> bump p; mk_expr sp (EBool false)
  | Lex.Kw "if" ->
      bump p;
      let cond = parse_expr p in
      let then_b = parse_block p in
      (* H4: expression-position if requires an else branch *)
      if not (accept_kw p "else") then
        err p "expression if requires an 'else' branch (LINA-E-PARSE)";
      let else_b =
        match (cur p).Lex.kind with
        | Lex.Kw "if" ->
            let e = parse_primary p in
            (match e.e_kind with
            | EIf (c2, t2, el2) -> [ mk_stmt e.e_span (SIf (c2, t2, Some el2)) ]
            | _ -> [])
        | _ -> parse_block p
      in
      mk_expr sp (EIf (cond, then_b, else_b))
  | Lex.Ident name -> (
      bump p;
      if name = "decode" && (match (cur p).Lex.kind with Lex.Sym "<" -> true | _ -> false) then (
        bump p;
        let t = parse_ty p in
        expect_sym p ">";
        expect_sym p "(";
        let e = parse_expr p in
        expect_sym p ")";
        mk_expr sp (EDecode (t, e)))
      else if name = "None" then mk_expr sp (ENone None)
      else if
        (match (cur p).Lex.kind with Lex.Sym "{" -> true | _ -> false)
        && (match (peek_at p 1).Lex.kind with Lex.Sym "}" -> true | _ -> false)
      then begin
        (* N9: empty record literal [Empty {}] *)
        bump p;
        bump p;
        mk_expr sp (ERecordLit (name, []))
      end else if
        (match (cur p).Lex.kind with Lex.Sym "{" -> true | _ -> false)
        && (match (peek_at p 1).Lex.kind with Lex.Ident _ -> true | _ -> false)
        && (match (peek_at p 2).Lex.kind with Lex.Sym ":" -> true | _ -> false)
      then begin
        bump p;
        let rec fields acc =
          let fname = expect_ident p in
          expect_sym p ":";
          let fe = parse_expr p in
          if accept_sym p "," then
            if (match (cur p).Lex.kind with Lex.Sym "}" -> true | _ -> false) then
              List.rev ((fname, fe) :: acc)
            else fields ((fname, fe) :: acc)
          else List.rev ((fname, fe) :: acc)
        in
        let fs = fields [] in
        expect_sym p "}";
        mk_expr sp (ERecordLit (name, fs))
      end else mk_expr sp (EVar name))
  | Lex.Sym "(" ->
      bump p;
      if accept_sym p ")" then mk_expr sp (ETupleLit [])
      else begin
        let e1 = parse_expr p in
        if accept_sym p "," then begin
          let rec more acc =
            let e = parse_expr p in
            if accept_sym p "," then more (e :: acc) else List.rev (e :: acc)
          in
          let es = more [ e1 ] in
          expect_sym p ")";
          mk_expr sp (ETupleLit es)
        end else begin
          expect_sym p ")";
          e1
        end
      end
  | Lex.Sym "[" ->
      bump p;
      if accept_sym p "]" then mk_expr sp (EListLit [])
      else begin
        let rec elems acc =
          let e = parse_expr p in
          if accept_sym p "," then elems (e :: acc)
          else begin
            expect_sym p "]";
            List.rev (e :: acc)
          end
        in
        mk_expr sp (EListLit (elems []))
      end
  | _ -> err p "expected expression"

and parse_block p =
  expect_sym p "{";
  let rec loop acc =
    if accept_sym p "}" then List.rev acc
    else if at_eof p then err p "unterminated block"
    else loop (parse_stmt p :: acc)
  in
  loop []

and parse_stmt p =
  let sp = span_of p in
  match (cur p).Lex.kind with
  | Lex.Kw "let" ->
      bump p;
      (* destructure: let R { a, b } = e; *)
      let is_destructure =
        (match (cur p).Lex.kind with Lex.Ident _ -> true | _ -> false)
        && (match (peek_at p 1).Lex.kind with Lex.Sym "{" -> true | _ -> false)
      in
      if is_destructure then begin
        let tname = expect_ident p in
        expect_sym p "{";
        let rec binders acc =
          let f = expect_ident p in
          let b =
            if accept_kw p "as" then expect_ident p else f
          in
          if accept_sym p "," then
            if (match (cur p).Lex.kind with Lex.Sym "}" -> true | _ -> false) then
              List.rev ((f, b) :: acc)
            else binders ((f, b) :: acc)
          else List.rev ((f, b) :: acc)
        in
        (* N9: empty destructure [let Empty {} = e;] *)
        let bs =
          if accept_sym p "}" then []
          else begin
            let bs = binders [] in
            expect_sym p "}";
            bs
          end
        in
        expect_sym p "=";
        let v = parse_expr p in
        expect_sym p ";";
        mk_stmt sp (SDestructure { type_name = tname; binders = bs; value = v })
      end else begin
        let is_mut = accept_kw p "mut" in
        let name = expect_ident p in
        let annot =
          if accept_sym p ":" then Some (parse_ty p) else None
        in
        expect_sym p "=";
        let v = parse_expr p in
        expect_sym p ";";
        mk_stmt sp (SLet { name; annot; is_mut; value = v })
      end
  | Lex.Kw "require" ->
      bump p;
      expect_sym p "(";
      let e = parse_expr p in
      expect_sym p ")";
      expect_sym p ";";
      mk_stmt sp (SRequire e)
  | Lex.Kw "return" ->
      bump p;
      let e = parse_expr p in
      expect_sym p ";";
      mk_stmt sp (SReturn e)
  | Lex.Kw "if" ->
      bump p;
      let cond = parse_expr p in
      let then_b = parse_block p in
      let else_b =
        if accept_kw p "else" then begin
          match (cur p).Lex.kind with
          | Lex.Kw "if" -> Some [ parse_stmt p ]
          | _ -> Some (parse_block p)
        end else None
      in
      mk_stmt sp (SIf (cond, then_b, else_b))
  | Lex.Kw "match" ->
      bump p;
      let scrut = parse_expr p in
      expect_sym p "{";
      let rec arms acc =
        if accept_sym p "}" then List.rev acc
        else begin
          let asp = span_of p in
          let aname = expect_ident p in
          let binders =
            if accept_sym p "(" then begin
              let rec bs bacc =
                if accept_sym p ")" then List.rev bacc
                else begin
                  let b = expect_ident p in
                  if accept_sym p "," then
                    if accept_sym p ")" then List.rev (b :: bacc)
                    else bs (b :: bacc)
                  else begin
                    expect_sym p ")";
                    List.rev (b :: bacc)
                  end
                end
              in
              bs []
            end else []
          in
          expect_sym p "=>";
          let body = parse_block p in
          arms ({ ma_name = aname; ma_binders = binders; ma_body = body; ma_span = asp } :: acc)
        end
      in
      mk_stmt sp (SMatch (scrut, arms []))
  | Lex.Kw "for" ->
      bump p;
      let var = expect_ident p in
      if not (accept_kw p "in") then err p "expected 'in' in for statement";
      let lo = parse_expr p in
      let coll =
        if accept_sym p ".." then begin
          let hi = parse_expr p in
          mk_expr sp (ERange (lo, hi, false))
        end else if accept_sym p "..=" then begin
          let hi = parse_expr p in
          mk_expr sp (ERange (lo, hi, true))
        end else lo
      in
      let body = parse_block p in
      mk_stmt sp (SFor (var, coll, body))
  | Lex.Ident name
    when (match (peek_at p 1).Lex.kind with Lex.Sym ":=" -> true | _ -> false) ->
      bump p; bump p;
      let v = parse_expr p in
      expect_sym p ";";
      mk_stmt sp (SAssign (name, v))
  | _ ->
      let e = parse_expr p in
      expect_sym p ";";
      mk_stmt sp (SExpr e)

let parse_fn p =
  let sp = span_of p in
  bump p; (* fn *)
  let name = expect_ident p in
  let params = parse_params p in
  let ret =
    if accept_sym p "->" then Some (parse_ty p) else None
  in
  let body = parse_block p in
  { fn_name = name; fn_params = params; fn_return = ret; fn_body = body; fn_span = sp }

let parse_const_decl p =
  let sp = span_of p in
  bump p; (* const *)
  let name = expect_ident p in
  let ty = if accept_sym p ":" then Some (parse_ty p) else None in
  expect_sym p "=";
  let v = parse_expr p in
  expect_sym p ";";
  { c_name = name; c_ty = ty; c_value = v; c_span = sp }

let purposes =
  [ "spending"; "minting"; "certifying"; "rewarding"; "voting"; "proposing" ]

let parse_validator p =
  let sp = span_of p in
  bump p; (* validator *)
  let name = expect_ident p in
  expect_sym p "{";
  let params = ref [] and types = ref [] and fns = ref [] and consts = ref []
  and entries = ref [] and invariants = ref [] in
  let params_seen = ref false in
  let rec members () =
    if accept_sym p "}" then ()
    else if at_eof p then err p "unterminated validator"
    else begin
      (match (cur p).Lex.kind with
      | Lex.Kw "params" ->
          if !params_seen then err p "duplicate params block (LINA-E-PARSE)";
          params_seen := true;
          bump p;
          expect_sym p "{";
          let rec loop acc =
            if accept_sym p "}" then List.rev acc
            else begin
              let par = parse_param p in
              if accept_sym p "," then loop (par :: acc)
              else begin
                expect_sym p "}";
                List.rev (par :: acc)
              end
            end
          in
          params := loop [];
          let _ = accept_sym p ";" in
          ()
      | Lex.Ident "datum" | Lex.Ident "redeemer" ->
          bump p;
          let d = parse_type_decl_body p in
          types := d :: !types;
          ()
      | Lex.Kw "fn" -> fns := parse_fn p :: !fns
      | Lex.Kw "const" -> consts := parse_const_decl p :: !consts
      | Lex.Kw "invariant" ->
          let isp = span_of p in
          bump p;
          let iname = expect_ident p in
          let iparams = parse_params p in
          if not (accept_sym p "->") then
            err p "invariant requires '-> Bool'";
          let rt = parse_ty p in
          (match rt with
          | TBool -> ()
          | _ -> err p "invariant must return Bool");
          let ibody = parse_block p in
          invariants :=
            { i_name = iname; i_params = iparams; i_body = ibody; i_span = isp }
            :: !invariants
      | Lex.Kw purp when List.mem purp purposes ->
          let esp = span_of p in
          bump p;
          let ename = expect_ident p in
          let eparams = parse_params p in
          if not (accept_sym p "->") then
            err p "entrypoint requires '-> Bool'";
          let rt = parse_ty p in
          (match rt with
          | TBool -> ()
          | _ -> err p "entrypoint must return Bool");
          let ebody = parse_block p in
          entries :=
            { e_purpose = purp; e_name = ename; e_params = eparams;
              e_body = ebody; e_span = esp }
            :: !entries
      | Lex.Kw "record" | Lex.Kw "variant" | Lex.Kw "opaque" | Lex.Kw "type"
      | Lex.Kw "linear" | Lex.Kw "affine" | Lex.Kw "copy" ->
          types := parse_type_decl_body p :: !types
      | _ -> err p "unexpected validator member");
      members ()
    end
  in
  members ();
  {
    v_name = name;
    v_span = sp;
    v_params = !params;
    v_types = List.rev !types;
    v_fns = List.rev !fns;
    v_consts = List.rev !consts;
    v_entries = List.rev !entries;
    v_invariants = List.rev !invariants;
  }

let parse_source ~path source =
  let toks = Array.of_list (Lex.tokenize ~path source) in
  let p = { toks; idx = ref 0; path } in
  let prog_span =
    if Array.length toks > 0 then toks.(0).Lex.span else dummy_span path
  in
  let rec decls acc =
    if at_eof p then List.rev acc
    else
      let d =
        match (cur p).Lex.kind with
        | Lex.Kw "validator" -> TValidator (parse_validator p)
        | Lex.Kw "fn" -> TFn (parse_fn p)
        | Lex.Kw "const" -> TConst (parse_const_decl p)
        | Lex.Kw "record" | Lex.Kw "variant" | Lex.Kw "opaque" | Lex.Kw "type"
        | Lex.Kw "linear" | Lex.Kw "affine" | Lex.Kw "copy" ->
            TType (parse_type_decl_body p)
        | _ -> err p "expected validator, type, fn, or const declaration"
      in
      decls (d :: acc)
  in
  { prog_decls = decls []; prog_span }

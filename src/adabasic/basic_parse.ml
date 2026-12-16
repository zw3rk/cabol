(** AdaBasic recursive-descent parser.

    Block-structured only ([IF .. END IF], [SELECT CASE .. END SELECT],
    [FOR .. NEXT], [FOR EACH .. NEXT], [FUNCTION/SUB/VALIDATOR .. END ..]);
    there is no single-line [IF]. The first syntax error is reported with a
    located [ABAS-E21xx] diagnostic. *)

open Basic_ast
module D = Cabol_backend.Diagnostic
module L = Basic_lex

exception Parse_error of D.t

type st = { toks : L.token array; mutable pos : int }

let fail_at loc code message =
  raise (Parse_error (L.error ~code ~message loc))

let peek st = st.toks.(st.pos)
let advance st =
  if st.pos < Array.length st.toks - 1 then st.pos <- st.pos + 1

let describe = function
  | L.Ident w -> Printf.sprintf "'%s'" w
  | L.Int z -> Z.to_string z
  | L.Str s -> Printf.sprintf "\"%s\"" s
  | L.Sym s -> Printf.sprintf "'%s'" s
  | L.Newline -> "end of line"
  | L.Eof -> "end of file"

let fail_expected st what =
  let t = peek st in
  fail_at t.loc "ABAS-E2103"
    (Printf.sprintf "expected %s, found %s" what (describe t.tok))

let is_kw st k =
  match (peek st).tok with
  | L.Ident w -> norm w = k
  | _ -> false

let is_sym st s = (peek st).tok = L.Sym s

let accept_kw st k =
  if is_kw st k then (
    advance st;
    true)
  else false

let accept_sym st s =
  if is_sym st s then (
    advance st;
    true)
  else false

let expect_kw st k =
  if not (accept_kw st k) then fail_expected st (String.uppercase_ascii k)

let expect_sym st s = if not (accept_sym st s) then fail_expected st ("'" ^ s ^ "'")

let reserved =
  [ "end"; "then"; "else"; "elseif"; "to"; "step"; "as"; "case"; "next";
    "if"; "for"; "each"; "in"; "dim"; "let"; "require"; "accept"; "reject";
    "return"; "call"; "select"; "and"; "or"; "not"; "mod"; "true"; "false";
    "function"; "sub"; "validator"; "contract"; "target"; "const"; "type";
    "enum"; "choice"; "constr"; "parameter"; "context"; "at"; "option";
    "list"; "of"; "map"; "fold"; "callback"; "children"; "addressof"; "match" ]

let ident st =
  match (peek st).tok with
  | L.Ident w when w.[0] = '_' ->
      fail_at (peek st).loc "ABAS-E2104"
        (Printf.sprintf
           "'%s': names starting with '_' are reserved for compiler temporaries" w)
  | L.Ident w when not (List.mem (norm w) reserved) ->
      let t = peek st in
      advance st;
      (w, t.loc)
  | L.Ident w ->
      fail_at (peek st).loc "ABAS-E2104"
        (Printf.sprintf "'%s' is a reserved word and cannot be used as a name" w)
  | _ -> fail_expected st "a name"

let skip_newlines st =
  while (peek st).tok = L.Newline do
    advance st
  done

let end_of_line st =
  match (peek st).tok with
  | L.Newline ->
      skip_newlines st
  | L.Eof -> ()
  | _ -> fail_expected st "end of line"

let span (a : D.loc) (b : D.loc) : D.loc =
  { a with line_end = b.line_end; col_end = b.col_end }

(* ---------------------------------------------------------------- *)
(* Types.                                                            *)
(* ---------------------------------------------------------------- *)

let rec parse_type st : tyref =
  let t = peek st in
  if accept_kw st "list" then (
    expect_kw st "of";
    let el = parse_type st in
    TyList (el, t.loc))
  else if accept_kw st "option" then (
    expect_kw st "of";
    let el = parse_type st in
    TyOption (el, t.loc))
  else if accept_kw st "map" then (
    expect_kw st "of";
    let k = parse_type st in
    expect_kw st "to";
    let v = parse_type st in
    TyMap (k, v, t.loc))
  else if accept_kw st "callback" then (
    (* [CALLBACK(T1, ...) AS R] *)
    expect_sym st "(";
    let rec args () =
      if is_sym st ")" then []
      else
        let a = parse_type st in
        if accept_sym st "," then a :: args () else [ a ]
    in
    let ats = args () in
    expect_sym st ")";
    expect_kw st "as";
    let rt = parse_type st in
    TyCallback (ats, rt, t.loc))
  else
    let w, loc = ident st in
    TyName (w, loc)

(* ---------------------------------------------------------------- *)
(* Expressions.                                                      *)
(* ---------------------------------------------------------------- *)

let rec parse_expr st = parse_or st

and parse_or st =
  let l = parse_and st in
  let rec go l =
    if is_kw st "or" then (
      advance st;
      let r = parse_and st in
      go { e = Binop ("or", l, r); loc = span l.loc r.loc })
    else l
  in
  go l

and parse_and st =
  let l = parse_not st in
  let rec go l =
    if is_kw st "and" then (
      advance st;
      let r = parse_not st in
      go { e = Binop ("and", l, r); loc = span l.loc r.loc })
    else l
  in
  go l

and parse_not st =
  if is_kw st "not" then (
    let t = peek st in
    advance st;
    let x = parse_not st in
    { e = Not x; loc = span t.loc x.loc })
  else parse_cmp st

and parse_cmp st =
  let l = parse_add st in
  match (peek st).tok with
  | L.Sym (("=" | "<>" | "<" | "<=" | ">" | ">=") as op) ->
      advance st;
      let r = parse_add st in
      { e = Binop (op, l, r); loc = span l.loc r.loc }
  | L.Ident w when norm w = "in" ->
      advance st;
      let r = parse_add st in
      { e = In (l, r); loc = span l.loc r.loc }
  | _ -> l

and parse_add st =
  let l = parse_mul st in
  let rec go l =
    match (peek st).tok with
    | L.Sym (("+" | "-" | "&") as op) ->
        advance st;
        let r = parse_mul st in
        go { e = Binop (op, l, r); loc = span l.loc r.loc }
    | _ -> l
  in
  go l

and parse_mul st =
  let l = parse_unary st in
  let rec go l =
    match (peek st).tok with
    | L.Sym (("*" | "\\") as op) ->
        advance st;
        let r = parse_unary st in
        go { e = Binop (op, l, r); loc = span l.loc r.loc }
    | L.Ident w when norm w = "mod" ->
        advance st;
        let r = parse_unary st in
        go { e = Binop ("mod", l, r); loc = span l.loc r.loc }
    | _ -> l
  in
  go l

and parse_unary st =
  if is_sym st "-" then (
    let t = peek st in
    advance st;
    let x = parse_unary st in
    { e = Neg x; loc = span t.loc x.loc })
  else parse_postfix st

and parse_postfix st =
  let p = parse_primary st in
  let rec go p =
    if is_sym st "." then (
      advance st;
      (* [.End] of [Validity.End] spells the reserved block keyword. *)
      let f, floc =
        if is_kw st "end" then
          let t = peek st in
          advance st;
          ("End", t.loc)
        else ident st
      in
      go { e = Field (p, f); loc = span p.loc floc })
    else p
  in
  go p

and parse_primary st =
  let t = peek st in
  match t.tok with
  | L.Int z ->
      advance st;
      { e = Int z; loc = t.loc }
  | L.Str s ->
      advance st;
      { e = Str s; loc = t.loc }
  | L.Sym "(" ->
      advance st;
      let x = parse_expr st in
      let close = peek st in
      expect_sym st ")";
      { x with loc = span t.loc close.loc }
  | L.Ident w when norm w = "true" ->
      advance st;
      { e = Bool true; loc = t.loc }
  | L.Ident w when norm w = "false" ->
      advance st;
      { e = Bool false; loc = t.loc }
  | L.Ident w when norm w = "addressof" ->
      advance st;
      let n, _ = ident st in
      { e = AddressOf n; loc = t.loc }
  | L.Ident w when norm w = "fold" ->
      advance st;
      expect_kw st "select";
      let root = parse_expr st in
      expect_kw st "as";
      let ret = parse_type st in
      end_of_line st;
      let arms = parse_fold_arms st in
      expect_kw st "end";
      expect_kw st "fold";
      let endt = peek st in
      { e = FoldTree (root, ret, arms); loc = span t.loc endt.loc }
  | L.Ident _ ->
      let w, loc = ident st in
      if is_sym st "(" then (
        advance st;
        let args = parse_args st in
        let close = peek st in
        expect_sym st ")";
        { e = Call (w, args); loc = span loc close.loc })
      else { e = Var w; loc }
  | _ -> fail_expected st "an expression"

and parse_args st =
  if is_sym st ")" then []
  else
    let a = parse_expr st in
    if accept_sym st "," then a :: parse_args st else [ a ]

(* ---------------------------------------------------------------- *)
(* Statements.                                                       *)
(* ---------------------------------------------------------------- *)

and block_end st =
  match (peek st).tok with
  | L.Eof -> true
  | L.Ident w ->
      List.mem (norm w) [ "end"; "else"; "elseif"; "case"; "next" ]
  | _ -> false

and parse_block st : stmt list =
  skip_newlines st;
  if block_end st then []
  else
    let s = parse_stmt st in
    s :: parse_block st

and parse_stmt st : stmt =
  let t = peek st in
  let mk s = { s; sloc = t.loc } in
  match t.tok with
  | L.Ident w -> (
      match norm w with
      | "dim" ->
          advance st;
          let name, _ = ident st in
          expect_kw st "as";
          let ty = parse_type st in
          if not (accept_sym st "=") then
            fail_at (peek st).loc "ABAS-E2105"
              (Printf.sprintf
                 "DIM %s must be initialised (DIM %s AS T = expr): there is \
                  no default Variant value" name name);
          let e = parse_expr st in
          end_of_line st;
          mk (Dim (name, ty, e))
      | "let" ->
          advance st;
          let name, _ = ident st in
          expect_sym st "=";
          let e = parse_expr st in
          end_of_line st;
          mk (Assign (name, e))
      | "if" ->
          advance st;
          parse_if st t
      | "select" ->
          advance st;
          if accept_kw st "list" then (
            let scrut = parse_expr st in
            end_of_line st;
            let arms = parse_list_arms st in
            expect_kw st "end";
            expect_kw st "select";
            end_of_line st;
            mk (MatchList (scrut, arms)))
          else (
            expect_kw st "case";
            let scrut = parse_expr st in
            end_of_line st;
            let arms = parse_cases st in
            expect_kw st "end";
            expect_kw st "select";
            end_of_line st;
            mk (Select (scrut, arms)))
      | "match" ->
          advance st;
          expect_kw st "list";
          let scrut = parse_expr st in
          end_of_line st;
          let arms = parse_list_arms st in
          expect_kw st "end";
          if not (accept_kw st "match") then expect_kw st "select";
          end_of_line st;
          mk (MatchList (scrut, arms))
      | "for" ->
          advance st;
          if accept_kw st "each" then (
            let x, _ = ident st in
            let at =
              if accept_kw st "at" then Some (fst (ident st)) else None
            in
            expect_kw st "in";
            let coll = parse_expr st in
            end_of_line st;
            let body = parse_block st in
            expect_kw st "next";
            (match (peek st).tok with
            | L.Ident n when norm n = norm x -> advance st
            | _ -> ());
            end_of_line st;
            mk (ForEach (x, at, coll, body)))
          else
            let i, _ = ident st in
            expect_sym st "=";
            let a = parse_expr st in
            expect_kw st "to";
            let b = parse_expr st in
            let step = if accept_kw st "step" then Some (parse_expr st) else None in
            end_of_line st;
            let body = parse_block st in
            expect_kw st "next";
            (match (peek st).tok with
            | L.Ident n when norm n = norm i -> advance st
            | _ -> ());
            end_of_line st;
            mk (For (i, a, b, step, body))
      | "require" ->
          advance st;
          let e = parse_expr st in
          end_of_line st;
          mk (Require e)
      | "accept" ->
          advance st;
          end_of_line st;
          mk Accept
      | "reject" ->
          advance st;
          let msg =
            match (peek st).tok with
            | L.Str s ->
                advance st;
                Some s
            | _ -> None
          in
          end_of_line st;
          mk (Reject msg)
      | "return" ->
          advance st;
          let e =
            match (peek st).tok with
            | L.Newline | L.Eof -> None
            | _ -> Some (parse_expr st)
          in
          end_of_line st;
          mk (Return e)
      | "call" ->
          advance st;
          let name, _ = ident st in
          expect_sym st "(";
          let args = parse_args st in
          expect_sym st ")";
          end_of_line st;
          mk (CallSub (name, args))
      | k when List.mem k reserved ->
          fail_at t.loc "ABAS-E2106"
            (Printf.sprintf "unexpected %s at the start of a statement" w)
      | _ ->
          let name, _ = ident st in
          if is_sym st "=" then (
            advance st;
            let e = parse_expr st in
            end_of_line st;
            mk (Assign (name, e)))
          else
            fail_at t.loc "ABAS-E2107"
              (Printf.sprintf
                 "'%s' is not a statement: assign with '%s = expr' or invoke a \
                  SUB with CALL %s(...)" name name name))
  | _ -> fail_expected st "a statement"

and parse_if st t : stmt =
  let cond = parse_expr st in
  expect_kw st "then";
  if (peek st).tok <> L.Newline then
    fail_at (peek st).loc "ABAS-E2108"
      "single-line IF is not part of AdaBasic: put the body on following \
       lines and close with END IF";
  end_of_line st;
  let then_b = parse_block st in
  let rec arms acc =
    if is_kw st "elseif" then (
      advance st;
      let c = parse_expr st in
      expect_kw st "then";
      end_of_line st;
      let b = parse_block st in
      arms ((c, b) :: acc))
    else List.rev acc
  in
  let branches = (cond, then_b) :: arms [] in
  let els =
    if accept_kw st "else" then (
      end_of_line st;
      Some (parse_block st))
    else None
  in
  expect_kw st "end";
  expect_kw st "if";
  end_of_line st;
  { s = If (branches, els); sloc = t.loc }

and parse_cases st : case_arm list =
  skip_newlines st;
  if is_kw st "case" then (
    let c = peek st in
    advance st;
    let pats =
      if accept_kw st "else" then []
      else
        let rec pats () =
          let p = parse_pattern st in
          if accept_sym st "," then p :: pats () else [ p ]
        in
        pats ()
    in
    end_of_line st;
    let body = parse_block st in
    { pats; body; arm_loc = c.loc } :: parse_cases st)
  else []

and parse_pattern st : pattern =
  let t = peek st in
  match t.tok with
  | L.Int z ->
      advance st;
      PInt (z, t.loc)
  | _ ->
      let c, loc = ident st in
      let binders =
        if accept_sym st "(" then (
          let rec go () =
            let b, _ = ident st in
            if accept_sym st "," then b :: go () else [ b ]
          in
          let bs = if is_sym st ")" then [] else go () in
          expect_sym st ")";
          bs)
        else []
      in
      PCtor (c, binders, loc)

and parse_fold_arms st : fold_arm list =
  skip_newlines st;
  if is_kw st "case" then (
    let c = peek st in
    advance st;
    let name, _ = ident st in
    let fields =
      if accept_sym st "(" then (
        let field () =
          if accept_kw st "children" then (
            let v, l = ident st in
            TfChildListS (v, l))
          else (
            let v, l = ident st in
            if accept_kw st "as" then
              let ty = parse_type st in
              TfLeafS (v, ty, l)
            else TfChildS (v, l))
        in
        let rec go () =
          let f = field () in
          if accept_sym st "," then f :: go () else [ f ]
        in
        let fs = if is_sym st ")" then [] else go () in
        expect_sym st ")";
        fs)
      else []
    in
    end_of_line st;
    let body = parse_block st in
    { fa_name = name; fa_fields = fields; fa_body = body; fa_loc = c.loc }
    :: parse_fold_arms st)
  else []

and parse_list_arms st : list_arm list =
  skip_newlines st;
  if is_kw st "case" then (
    let c = peek st in
    advance st;
    let kind, head, tail =
      if accept_kw st "else" then (`Else, None, None)
      else if accept_kw st "cons" then (
        let hd, _ = ident st in
        expect_sym st ",";
        let tl, _ = ident st in
        (`Cons, Some hd, Some tl))
      else if accept_kw st "empty" then (`Empty, None, None)
      else fail_expected st "EMPTY, CONS hd, tl or ELSE"
    in
    end_of_line st;
    let body = parse_block st in
    { la_kind = kind; la_head = head; la_tail = tail; la_body = body;
      la_loc = c.loc }
    :: parse_list_arms st)
  else []

(* ---------------------------------------------------------------- *)
(* Declarations.                                                     *)
(* ---------------------------------------------------------------- *)

let parse_field st : field_decl =
  let n, loc = ident st in
  expect_kw st "as";
  let ty = parse_type st in
  { fname = n; fty = ty; floc = loc }

let parse_params st : param list =
  expect_sym st "(";
  let rec go () =
    let n, loc = ident st in
    expect_kw st "as";
    let ty = parse_type st in
    let p = { pname = n; pty = ty; ploc = loc } in
    if accept_sym st "," then p :: go () else [ p ]
  in
  let ps = if is_sym st ")" then [] else go () in
  expect_sym st ")";
  ps

let int_lit st =
  match (peek st).tok with
  | L.Int z ->
      advance st;
      Z.to_int z
  | _ -> fail_expected st "an integer"

let purposes =
  [ "spending"; "minting"; "certifying"; "rewarding"; "voting"; "proposing" ]

let parse_decl st : decl =
  let t = peek st in
  match t.tok with
  | L.Ident w -> (
      match norm w with
      | "const" ->
          advance st;
          let n, _ = ident st in
          expect_kw st "as";
          let ty = parse_type st in
          expect_sym st "=";
          let e = parse_expr st in
          end_of_line st;
          Const (n, ty, e, t.loc)
      | "type" ->
          advance st;
          let n, _ = ident st in
          let tag = if accept_kw st "constr" then int_lit st else 0 in
          let open_ = accept_kw st "open" in
          end_of_line st;
          let rec fields () =
            skip_newlines st;
            if is_kw st "end" then []
            else
              let f = parse_field st in
              end_of_line st;
              f :: fields ()
          in
          let fs = fields () in
          expect_kw st "end";
          expect_kw st "type";
          end_of_line st;
          Type (n, tag, open_, fs, t.loc)
      | "enum" ->
          advance st;
          let n, _ = ident st in
          end_of_line st;
          let rec members next =
            skip_newlines st;
            if is_kw st "end" then []
            else
              let m, loc = ident st in
              let tag = if accept_sym st "=" then int_lit st else next in
              end_of_line st;
              (m, tag, loc) :: members (tag + 1)
          in
          let ms = members 0 in
          expect_kw st "end";
          expect_kw st "enum";
          end_of_line st;
          Enum (n, ms, t.loc)
      | "choice" ->
          advance st;
          let n, _ = ident st in
          end_of_line st;
          let rec arms ordinal =
            skip_newlines st;
            if is_kw st "case" then (
              let ct = peek st in
              advance st;
              let c, _ = ident st in
              let fs =
                if accept_sym st "(" then (
                  let rec go () =
                    let f = parse_field st in
                    if accept_sym st "," then f :: go () else [ f ]
                  in
                  let fs = if is_sym st ")" then [] else go () in
                  expect_sym st ")";
                  fs)
                else []
              in
              let tag = if accept_kw st "constr" then int_lit st else ordinal in
              end_of_line st;
              { cname = c; cfields = fs; ctag = tag; cloc = ct.loc }
              :: arms (ordinal + 1))
            else []
          in
          let a = arms 0 in
          expect_kw st "end";
          expect_kw st "choice";
          end_of_line st;
          Choice (n, a, t.loc)
      | ("function" | "sub") as kind ->
          advance st;
          let name, _ = ident st in
          let params = parse_params st in
          let ret =
            if kind = "function" then (
              expect_kw st "as";
              Some (parse_type st))
            else None
          in
          end_of_line st;
          let body = parse_block st in
          expect_kw st "end";
          expect_kw st kind;
          end_of_line st;
          Function { name; params; ret; body; loc = t.loc }
      | "validator" ->
          advance st;
          let name, _ = ident st in
          let multi =
            match (peek st).tok with
            | L.Ident p when norm p = "multi" ->
                advance st;
                true
            | _ -> false
          in
          let purpose =
            match (peek st).tok with
            | L.Ident p when List.mem (norm p) purposes ->
                advance st;
                Some (String.uppercase_ascii p)
            | _ -> None
          in
          if multi && purpose <> None then
            fail_at (peek st).loc "ABAS-E2106"
              "a MULTI validator carries no single purpose: write VALIDATOR \
               Name MULTI, not VALIDATOR Name MULTI <PURPOSE>";
          let ctx =
            if accept_kw st "context" then Some (fst (ident st)) else None
          in
          end_of_line st;
          let rec sparams () =
            skip_newlines st;
            if is_kw st "parameter" then (
              advance st;
              let n, loc = ident st in
              expect_kw st "as";
              let ty = parse_type st in
              end_of_line st;
              { pname = n; pty = ty; ploc = loc } :: sparams ())
            else []
          in
          let script_params = sparams () in
          let body = parse_block st in
          expect_kw st "end";
          expect_kw st "validator";
          end_of_line st;
          Validator { name; purpose; multi; ctx; script_params; body; loc = t.loc }
      | _ ->
          fail_at t.loc "ABAS-E2109"
            (Printf.sprintf
               "expected CONST, TYPE, ENUM, CHOICE, FUNCTION, SUB or VALIDATOR, \
                found '%s'" w))
  | _ -> fail_expected st "a declaration"

let parse_contract st : contract =
  skip_newlines st;
  let t = peek st in
  expect_kw st "contract";
  let cname, _ = ident st in
  end_of_line st;
  expect_kw st "target";
  let tgt = Buffer.create 16 in
  let rec dotted () =
    let w, _ = ident st in
    Buffer.add_string tgt w;
    if accept_sym st "." then (
      Buffer.add_char tgt '.';
      dotted ())
  in
  dotted ();
  end_of_line st;
  let lenient = ref false in
  let checks = ref [] in
  let rec header () =
    if is_kw st "option" then (
      advance st;
      (match (peek st).tok with
      | L.Ident w when norm w = "lenient" -> lenient := true
      | L.Ident w when norm w = "strict" -> lenient := false
      | _ -> fail_expected st "STRICT or LENIENT");
      advance st;
      end_of_line st;
      header ())
    else if is_kw st "pragma" then (
      let pragma_tok = peek st in
      advance st;
      expect_kw st "suppress";
      let name_tok = peek st in
      (match name_tok.tok with
      | L.Ident w -> (
          let klass =
            match String.uppercase_ascii w with
            | "LEDGER_CONTEXT_CHECK" ->
                Cabol_common.Check_policy.Ledger_context
            | "FAULT_GUARD_CHECK" ->
                Cabol_common.Check_policy.Fault_guards
            | "PURPOSE_CHECK" -> Cabol_common.Check_policy.Purpose
            | other ->
                fail_at name_tok.loc "ABAS-E2103"
                  (Printf.sprintf
                     "unknown check class %s (known: LEDGER_CONTEXT_CHECK, \
                      FAULT_GUARD_CHECK, PURPOSE_CHECK)"
                     other)
          in
          (* D4: the token column is 1-based; the shared directive
             stores it 0-based. *)
          checks :=
            {
              Cabol_common.Check_policy.klass;
              file = pragma_tok.loc.D.filename;
              line = pragma_tok.loc.D.line_start;
              column = pragma_tok.loc.D.col_start - 1;
            }
            :: !checks)
      | _ -> fail_expected st "a check class name");
      advance st;
      end_of_line st;
      header ())
  in
  header ();
  let rec decls () =
    skip_newlines st;
    if is_kw st "end" then []
    else
      let d = parse_decl st in
      d :: decls ()
  in
  let ds = decls () in
  expect_kw st "end";
  expect_kw st "contract";
  skip_newlines st;
  if (peek st).tok <> L.Eof then
    fail_at (peek st).loc "ABAS-E2110" "text after END CONTRACT";
  { cname; target = Buffer.contents tgt; lenient = !lenient;
    checks = List.rev !checks; decls = ds; contract_loc = t.loc }

let parse ~filename source : (contract, D.t list) result =
  match
    Cabol_blaster.Blaster_family.extract_surface ~language:Adabasic ~filename
      source
  with
  | Error msg ->
      Error
        [ L.error ~code:"ABAS-E2103" ~message:msg
            { D.filename; line_start = 1; line_end = 1; col_start = 1;
              col_end = 1 } ]
  | Ok surface ->
  match L.tokenize ~filename surface.stripped with
  | Error ds -> Error ds
  | Ok toks -> (
      try Ok (parse_contract { toks; pos = 0 }) with Parse_error d -> Error [ d ])

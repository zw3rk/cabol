(** Karda parser: K3/K4 expressions.

    K evaluates right to left with no verb precedence: [x op y] is
    [x op (y)] for the whole remaining chain. One documented deviation,
    needed so conjunctions of comparisons read as written (§2.4:
    [(tx.out.lovelace @ ci) >= na & ... >= 1 & nextDat ~ Datum $ ...]): the
    dyadic [&] and [|] between whole terms bind loosest and associate left.
    A [&] or [|] at the start of a term is the K monad ([& mask]: indices of
    ones). Terms keep K's right-to-left rule, so
    [+/ tx.out.lovelace * tx.out.pkh = who] is
    [+/ (lovelace * (pkh = who))]. *)

open Karda_ast
open Karda_lex

type st = { toks : token array; mutable pos : int }

let peek st = st.toks.(st.pos)
let peek2 st = st.toks.(min (st.pos + 1) (Array.length st.toks - 1))
let advance st = if st.pos < Array.length st.toks - 1 then st.pos <- st.pos + 1

let describe = function
  | T_int _ -> "integer"
  | T_bool _ -> "boolean"
  | T_bytes _ -> "byte literal"
  | T_str _ -> "string"
  | T_sym _ -> "symbol"
  | T_name p -> String.concat "." p
  | T_verb v -> "`" ^ v ^ "`"
  | T_adverb a -> "adverb `" ^ a ^ "`"
  | T_lparen -> "`(`"
  | T_rparen -> "`)`"
  | T_lbrack -> "`[`"
  | T_rbrack -> "`]`"
  | T_lbrace -> "`{`"
  | T_rbrace -> "`}`"
  | T_semi -> "`;`"
  | T_colon -> "`:`"
  | T_eof -> "end of input"

let err (t : token) msg =
  refuse "KARD-E1002" t.sp
    (Printf.sprintf "%s (found %s)" msg (describe t.tok))

let expect st tok what =
  let t = peek st in
  if t.tok = tok then advance st else err t ("expected " ^ what)

let noun_start = function
  | T_int _ | T_bool _ | T_bytes _ | T_str _ | T_sym _ | T_name _ | T_lparen
  | T_lbrace ->
      true
  | _ -> false

let rec stmt st : expr =
  let t = peek st in
  match (t.tok, (peek2 st).tok) with
  | T_name [ n ], T_colon ->
      advance st;
      advance st;
      let e = expr st in
      Assign (n, e, join t.sp (span_of e))
  | _ -> expr st

and expr st : expr =
  let l = ref (term st) in
  let rec loop () =
    match (peek st).tok with
    | T_verb (("&" | "|") as v) ->
        advance st;
        let r = term st in
        l := Dyad (v, !l, r, join (span_of !l) (span_of r));
        loop ()
    | _ -> ()
  in
  loop ();
  !l

and cond_start st =
  match ((peek st).tok, peek2 st) with
  | T_verb "$", { tok = T_lbrack; spc = false; _ } -> true
  | _ -> false

and term st : expr =
  let t = peek st in
  match t.tok with
  | T_verb "|" when (peek2 st).tok = T_colon ->
      (* [|: xs]: list reverse (the K [|:] verb). *)
      advance st;
      advance st;
      let x = term st in
      Monad ("|:", x, join t.sp (span_of x))
  | T_verb v when not (cond_start st) -> (
      advance st;
      match (peek st).tok with
      | T_adverb a when not (peek st).spc ->
          advance st;
          let x = term st in
          Derived (v, a, x, join t.sp (span_of x))
      | _ ->
          let x = term st in
          Monad (v, x, join t.sp (span_of x)))
  | _ -> (
      let n = noun st in
      let nt = peek st in
      match nt.tok with
      | T_verb (("&" | "|")) -> n
      | T_verb v ->
          advance st;
          let r = term st in
          Dyad (v, n, r, join (span_of n) (span_of r))
      | T_adverb "'" ->
          advance st;
          let x = term st in
          Each (n, x, join (span_of n) (span_of x))
      | T_adverb _ ->
          err nt "an adverb needs a verb or a lambda to its left (`+/`, `f'`)"
      | tk when noun_start tk || cond_start st ->
          let x = term st in
          App (n, [ x ], join (span_of n) (span_of x))
      | _ -> n)

and args st close : expr list =
  (* After the opening bracket: expr (';' expr)* close. *)
  let rec go acc =
    let e = stmt st in
    match (peek st).tok with
    | T_semi ->
        advance st;
        go (e :: acc)
    | tk when tk = close ->
        advance st;
        List.rev (e :: acc)
    | _ -> err (peek st) "expected `;` or a closing bracket"
  in
  if (peek st).tok = close then (
    advance st;
    [])
  else go []

and noun st : expr =
  let a = atom st in
  let rec post a =
    let t = peek st in
    match t.tok with
    | T_lbrack when not t.spc ->
        advance st;
        let xs = args st T_rbrack in
        let last = st.toks.(st.pos - 1) in
        post (App (a, xs, join (span_of a) last.sp))
    | _ -> a
  in
  post a

and atom st : expr =
  let t = peek st in
  match t.tok with
  | T_int z -> advance st; Int (z, t.sp)
  | T_bool b -> advance st; Bool (b, t.sp)
  | T_bytes b -> advance st; Bytes (b, t.sp)
  | T_str s -> advance st; Str (s, t.sp)
  | T_sym s -> advance st; Sym (s, t.sp)
  | T_name p -> advance st; Name (p, t.sp)
  | T_lparen ->
      advance st;
      if (peek st).tok = T_rparen then (
        let c = peek st in
        advance st;
        Empty (join t.sp c.sp))
      else
        let e = stmt st in
        if (peek st).tok = T_semi then (
          let rec more acc =
            match (peek st).tok with
            | T_semi ->
                advance st;
                more (stmt st :: acc)
            | _ -> List.rev acc
          in
          let xs = more [ e ] in
          let c = peek st in
          expect st T_rparen "`)`";
          List (xs, join t.sp c.sp))
        else (
          expect st T_rparen "`)`";
          e)
  | T_lbrace ->
      advance st;
      let params =
        match (peek st).tok with
        | T_lbrack ->
            advance st;
            let rec ps acc =
              match (peek st).tok with
              | T_name [ n ] ->
                  advance st;
                  (match (peek st).tok with
                  | T_semi -> advance st; ps (n :: acc)
                  | T_rbrack -> advance st; List.rev (n :: acc)
                  | _ -> err (peek st) "expected `;` or `]` in lambda parameters")
              | T_rbrack -> advance st; List.rev acc
              | _ -> err (peek st) "expected a parameter name"
            in
            ps []
        | _ -> [ "x" ]
      in
      let rec body acc =
        match (peek st).tok with
        | T_rbrace -> List.rev acc
        | T_semi -> advance st; body acc
        | T_eof -> err (peek st) "unterminated lambda: expected `}`"
        | _ ->
            let s = stmt st in
            body (s :: acc)
      in
      let stmts = body [] in
      let c = peek st in
      expect st T_rbrace "`}`";
      if stmts = [] then
        refuse "KARD-E1002" (join t.sp c.sp) "empty lambda body";
      Lambda (params, stmts, join t.sp c.sp)
  | T_lbrack ->
      advance st;
      let xs = args st T_rbrack in
      let c = st.toks.(st.pos - 1) in
      Block (xs, join t.sp c.sp)
  | T_verb "$" when cond_start st ->
      advance st;
      advance st;
      let xs = args st T_rbrack in
      let c = st.toks.(st.pos - 1) in
      if List.length xs < 3 || List.length xs mod 2 = 0 then
        refuse "KARD-E1003" (join t.sp c.sp)
          "$[c;t;f] needs a condition, a then and an else (an odd number of \
           arguments, at least three)";
      Cond (xs, join t.sp c.sp)
  | _ -> err t "expected an expression"

let parse_module ~(path : string) (src : string) : module_ =
  let src =
    match
      Cabol_blaster.Blaster_family.extract_surface ~language:Karda
        ~filename:path src
    with
    | Error msg ->
        let here : span =
          { Cabol_backend.Diagnostic.filename = path; line_start = 1;
            line_end = 1; col_start = 1; col_end = 1 }
        in
        refuse "KARD-E1001" here msg
    | Ok surface -> surface.stripped
  in
  let toks = Array.of_list (lex ~path src) in
  let st = { toks; pos = 0 } in
  let imports = ref [] in
  let stmts = ref [] in
  let rec go () =
    match (peek st).tok with
    | T_eof -> ()
    | T_semi -> advance st; go ()
    | _ ->
        let s = stmt st in
        (match s with
        | Assign ("imports", Sym (names, _), _) -> imports := names
        | _ -> stmts := s :: !stmts);
        (match (peek st).tok with
        | T_semi | T_eof -> ()
        | _ -> err (peek st) "expected `;` after the statement");
        go ()
  in
  go ();
  { imports = !imports; stmts = List.rev !stmts; source_path = path }

(** AdaTalk lexer: Smalltalk-80 comments ["..."], strings ['...'] with
    ['] escape, [#symbol], radix integers [16rFF], keyword parts
    ([ident:]), and binary operator tokens. Lines are 1-based, columns
    0-based. Every branch strictly advances or raises [Refuse]. *)
open Adatalk_ast

type kind =
  | Ident of string
  | KwPart of string
  | Binop of string
  | IntTok of Z.t
  | StrTok of string
  | SymTok of string
  | CharTok of int
  | AssignTok
  | ColonTok
  | SemiTok
  | DotTok
  | CaretTok
  | BangTok
  | BarTok
  | LBrackTok
  | RBrackTok
  | LParenTok
  | RParenTok
  | LBraceTok
  | RBraceTok
  | HashTok
  | EofTok

type token = { kind : kind; span : span }

let is_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
let is_digit c = c >= '0' && c <= '9'
let is_alnum c = is_alpha c || is_digit c
let is_ident_first c = is_alpha c || c = '_'
let is_ident_rest c = is_alnum c || c = '_'

let is_binop_char = function
  | '+' | '-' | '*' | '/' | '\\' | '<' | '>' | '=' | '~' | '&' | '|' | '@'
  | '%' | '?' | ',' ->
      true
  | _ -> false

let tokenize ~path source =
  let len = String.length source in
  let pos = ref 0 and line = ref 1 and col = ref 0 in
  let peek n = if !pos + n < len then Some source.[!pos + n] else None in
  let advance () =
    if !pos < len then begin
      if source.[!pos] = '\n' then (incr line; col := 0) else incr col;
      incr pos
    end
  in
  let loc l c =
    { Cabol_backend.Diagnostic.filename = path; line_start = l; col_start = c;
      line_end = !line; col_end = !col }
  in
  let fail_at l c code msg = raise (Refuse (code, loc l c, msg, None, [])) in
  let rec skip_ws_comments () =
    match peek 0 with
    | Some (' ' | '\t' | '\r' | '\n') -> advance (); skip_ws_comments ()
    | Some '"' ->
        (* Smalltalk comment: ends at the next quote (no nesting). *)
        let (cl, cc) = (!line, !col) in
        advance ();
        let rec till_quote () =
          match peek 0 with
          | None -> fail_at cl cc "TALK-E-LEX" "unterminated comment"
          | Some '"' -> advance ()
          | Some _ -> advance (); till_quote ()
        in
        till_quote (); skip_ws_comments ()
    | _ -> ()
  in
  let quoted l c terminator what =
    advance ();
    let b = Buffer.create 32 in
    let rec body () =
      match peek 0 with
      | None -> fail_at l c "TALK-E-LEX" ("unterminated " ^ what)
      | Some ch when ch = terminator ->
          advance ();
          if peek 0 = Some terminator then begin
            advance (); Buffer.add_char b terminator; body ()
          end
          else Buffer.contents b
      | Some ch -> Buffer.add_char b ch; advance (); body ()
    in
    body ()
  in
  let number l c =
    let start = !pos in
    let rec take_digits () =
      match peek 0 with
      | Some ch when is_digit ch || ch = '_' -> advance (); take_digits ()
      | _ -> ()
    in
    take_digits ();
    match peek 0, peek 1 with
    | Some 'r', Some _ when is_alnum (Option.get (peek 1)) || peek 1 = Some '_' ->
        let base_s =
          String.sub source start (!pos - start)
          |> String.split_on_char '_' |> String.concat ""
        in
        let base_int =
          try int_of_string base_s
          with _ -> fail_at l c "TALK-E-LEX" "invalid radix base"
        in
        if base_int < 2 || base_int > 36 then
          fail_at l c "TALK-E-LEX" "radix base out of range (2..36)";
        advance ();
        let dstart = !pos in
        let rec digs () =
          match peek 0 with
          | Some ch when is_alnum ch || ch = '_' -> advance (); digs ()
          | _ -> ()
        in
        digs ();
        let ds =
          String.sub source dstart (!pos - dstart)
          |> String.split_on_char '_' |> String.concat ""
        in
        if ds = "" then fail_at l c "TALK-E-LEX" "radix literal has no digits";
        (try Z.of_string_base base_int ("+" ^ ds)
         with _ -> fail_at l c "TALK-E-LEX" "invalid radix literal")
    | _ ->
        let s =
          String.sub source start (!pos - start)
          |> String.split_on_char '_' |> String.concat ""
        in
        (try Z.of_string s with _ -> fail_at l c "TALK-E-LEX" "invalid integer")
  in
  let rec loop acc =
    skip_ws_comments ();
    let l = !line and c = !col in
    let finish k = loop ({ kind = k; span = loc l c } :: acc) in
    match peek 0 with
    | None -> List.rev ({ kind = EofTok; span = loc l c } :: acc)
    | Some ch ->
        (match ch with
        | '=' when peek 1 = Some '=' ->
            fail_at l c "TALK-E-PARSE01"
              "== is refused in AdaTalk; use = for value equality"
        | ':' ->
            if peek 1 = Some '=' then begin
              advance (); advance (); finish AssignTok
            end
            else begin
              advance (); finish ColonTok
            end
        | ';' -> advance (); finish SemiTok
        | '.' -> advance (); finish DotTok
        | '^' -> advance (); finish CaretTok
        | '!' -> advance (); finish BangTok
        | '|' -> advance (); finish BarTok
        | '[' -> advance (); finish LBrackTok
        | ']' -> advance (); finish RBrackTok
        | '(' -> advance (); finish LParenTok
        | ')' -> advance (); finish RParenTok
        | '{' -> advance (); finish LBraceTok
        | '}' -> advance (); finish RBraceTok
        | '#' ->
            advance ();
            (match peek 0 with
            | Some '(' ->
                let b = Buffer.create 16 in
                let depth = ref 1 in
                let in_str = ref false in
                let rec go () =
                  match peek 0 with
                  | None ->
                      fail_at l c "TALK-E-LEX" "unterminated #(...) symbol"
                  | Some '\'' ->
                      Buffer.add_char b '\''; advance ();
                      if !in_str && peek 0 = Some '\'' then begin
                        Buffer.add_char b '\''; advance ()
                      end
                      else in_str := not !in_str;
                      go ()
                  | Some '(' when not !in_str ->
                      incr depth; Buffer.add_char b '('; advance (); go ()
                  | Some ')' when not !in_str ->
                      advance (); decr depth;
                      if !depth = 0 then ()
                      else begin Buffer.add_char b ')'; go () end
                  | Some x -> Buffer.add_char b x; advance (); go ()
                in
                advance (); go ();
                finish (SymTok (Buffer.contents b))
            | Some x when is_ident_first x ->
                let buf = Buffer.create 16 in
                let rec go () =
                  match peek 0 with
                  | Some y when is_ident_rest y ->
                      Buffer.add_char buf y; advance (); go ()
                  | Some ':' when peek 1 <> Some '=' ->
                      (* keyword symbol part, e.g. #atLeast: *)
                      Buffer.add_char buf ':'; advance (); go ()
                  | _ -> ()
                in
                go ();
                finish (SymTok (Buffer.contents buf))
            | Some '\'' ->
                finish (SymTok (quoted l c '\'' "symbol string"))
            | _ ->
                fail_at l c "TALK-E-LEX"
                  "expected identifier, string, or ( after #")
        | '\'' -> finish (StrTok (quoted l c '\'' "string literal"))
        | '$' ->
            advance ();
            (match peek 0 with
            | Some x -> advance (); finish (CharTok (Char.code x))
            | None -> fail_at l c "TALK-E-LEX" "character literal needs a character")
        | '-' when (match peek 1 with Some d -> is_digit d | None -> false)
            && not (match acc with
                    | { kind = (IntTok _ | StrTok _ | SymTok _ | CharTok _
                                  | Ident _ | RParenTok | RBrackTok
                                  | RBraceTok | SemiTok); _ } :: _ -> true
                    | _ -> false) ->
            (* Smalltalk-80: '-' immediately before digits (and not
               after a value-ending token) starts a negative literal. *)
            advance ();
            let n = number l c in
            if Z.numbits n > 256 then
              fail_at l c "TALK-E-LEX" "integer literal exceeds 256 bits";
            finish (IntTok (Z.neg n))
        | _ when is_digit ch ->
            let n = number l c in
            if Z.numbits n > 256 then
              fail_at l c "TALK-E-LEX" "integer literal exceeds 256 bits";
            finish (IntTok n)
        | _ when is_ident_first ch ->
            let buf = Buffer.create 16 in
            while (match peek 0 with
                   | Some y when is_ident_rest y ->
                       Buffer.add_char buf y; advance (); true
                   | _ -> false)
            do
              ()
            done;
            let text = Buffer.contents buf in
            if peek 0 = Some ':' && peek 1 <> Some '=' then begin
              advance ();
              finish (KwPart (text ^ ":"))
            end
            else finish (Ident text)
        | _ when is_binop_char ch ->
            let buf = Buffer.create 4 in
            let rec go () =
              match peek 0 with
              | Some ('-' ) when peek 1 = Some '>' && Buffer.length buf = 0 ->
                  Buffer.add_char buf '-'; advance ();
                  Buffer.add_char buf '>'; advance ()
              | Some x when is_binop_char x ->
                  Buffer.add_char buf x; advance (); go ()
              | _ -> ()
            in
            go ();
            finish (Binop (Buffer.contents buf))
        | _ -> fail_at l c "TALK-E-LEX" (Printf.sprintf "unexpected character %C" ch))
  in
  loop []

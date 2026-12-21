(** LinAda lexer: 1-based lines, 0-based columns. Every branch either
    strictly advances or raises [Refuse]. *)
open Linada_ast

type kind =
  | Ident of string
  | Kw of string
  | Int of Z.t
  | Hex of string
  | Str of string
  | Sym of string
  | Eof

type token = { kind : kind; span : span }

let keywords =
  [
    "validator"; "params"; "spending"; "minting";
    "certifying"; "rewarding"; "voting"; "proposing"; "record"; "variant";
    "opaque"; "linear"; "affine"; "copy"; "let"; "mut"; "match"; "require";
    "return"; "in"; "for"; "if"; "else"; "fn"; "const"; "type"; "range";
    "true"; "false"; "invariant"; "as";
  ]

let tokenize ~path source =
  let len = String.length source in
  let pos = ref 0 and line = ref 1 and col = ref 0 in
  let peek n = if !pos + n < len then Some source.[!pos + n] else None in
  let advance () =
    if !pos < len then (
      if source.[!pos] = '\n' then (incr line; col := 0) else incr col;
      incr pos)
  in
  let location l c =
    {
      Cabol_backend.Diagnostic.filename = path;
      line_start = l;
      line_end = !line;
      col_start = c;
      col_end = !col;
    }
  in
  let fail_at l c code msg = raise (Refuse (code, location l c, msg, None, [])) in
  let rec spaces () =
    match peek 0 with
    | Some (' ' | '\t' | '\r' | '\n') -> advance (); spaces ()
    | Some '/' ->
        if peek 1 = Some '/' then (
          while !pos < len && source.[!pos] <> '\n' do
            advance ()
          done;
          spaces ())
        else if peek 1 = Some '*' then begin
          advance (); advance ();
          let rec body () =
            match peek 0, peek 1 with
            | Some '*', Some '/' -> advance (); advance ()
            | Some _, _ -> advance (); body ()
            | None, _ -> fail_at !line !col "LINA-E-LEX" "unterminated block comment"
          in
          body ();
          spaces ()
        end else ()
    | _ -> ()
  in
  let quoted l c =
    advance ();
    let b = Buffer.create 32 in
    let hexval ch =
      match ch with
      | '0'..'9' -> Char.code ch - Char.code '0'
      | 'a'..'f' -> 10 + Char.code ch - Char.code 'a'
      | 'A'..'F' -> 10 + Char.code ch - Char.code 'A'
      | _ -> -1
    in
    let rec body () =
      match peek 0 with
      | None -> fail_at l c "LINA-E-LEX" "unterminated string literal"
      | Some '"' -> advance (); Buffer.contents b
      | Some '\\' -> (
          advance ();
          match peek 0 with
          | Some '"' -> Buffer.add_char b '"'; advance (); body ()
          | Some '\\' -> Buffer.add_char b '\\'; advance (); body ()
          | Some 'n' -> Buffer.add_char b '\n'; advance (); body ()
          | Some 't' -> Buffer.add_char b '\t'; advance (); body ()
          | Some 'r' -> Buffer.add_char b '\r'; advance (); body ()
          | Some 'x' ->
              advance ();
              let h1 = peek 0 and h2 = peek 1 in
              (match (h1, h2) with
              | Some ca, Some cb ->
                  let va = hexval ca and vb = hexval cb in
                  if va < 0 || vb < 0 then
                    fail_at l c "LINA-E-LEX" "invalid \\x escape in string literal"
                  else (
                    Buffer.add_char b (Char.chr ((va * 16) + vb));
                    advance (); advance (); body ())
              | _ -> fail_at l c "LINA-E-LEX" "truncated \\x escape in string literal")
          | Some ch ->
              fail_at l c "LINA-E-LEX"
                (Printf.sprintf "invalid escape \\%c in string literal" ch)
          | None -> fail_at l c "LINA-E-LEX" "unterminated string literal")
      | Some '\n' -> fail_at l c "LINA-E-LEX" "newline in string literal"
      | Some ch -> Buffer.add_char b ch; advance (); body ()
    in
    body ()
  in
  let is_first = function 'a'..'z' | 'A'..'Z' | '_' -> true | _ -> false in
  let is_rest = function 'a'..'z' | 'A'..'Z' | '_' | '0'..'9' -> true | _ -> false in
  let is_digit = function '0'..'9' -> true | _ -> false in
  let is_hex = function
    | '0'..'9' | 'a'..'f' | 'A'..'F' -> true
    | _ -> false
  in
  let number l c =
    let start = !pos in
    if peek 0 = Some '0' && (peek 1 = Some 'x' || peek 1 = Some 'X') then (
      advance (); advance ();
      let hstart = !pos in
      while (match peek 0 with Some ch -> is_hex ch | None -> false) do
        advance ()
      done;
      if !pos = hstart then fail_at l c "LINA-E-LEX" "invalid hex literal";
      let text = String.sub source hstart (!pos - hstart) in
      if String.length text mod 2 = 1 then
        (* odd digit count: integer hex literal *)
        (try Int (Z.of_string_base 16 text) with _ ->
         fail_at l c "LINA-E-LEX" "invalid hex integer literal")
      else Hex text
    ) else begin
      while
        (match peek 0 with
        | Some ch -> is_digit ch || ch = '_'
        | None -> false)
      do
        advance ()
      done;
      let s =
        String.sub source start (!pos - start)
        |> String.split_on_char '_' |> String.concat ""
      in
      (try Int (Z.of_string s) with _ ->
       fail_at l c "LINA-E-LEX" "invalid numeric literal")
    end
  in
  let two_char_syms =
    [ ":="; "=>"; "->"; "&&"; "||"; "=="; "!="; "<="; ">="; ".." ]
  in
  let rec loop acc =
    spaces ();
    let l = !line and c = !col in
    let finish k = loop ({ kind = k; span = location l c } :: acc) in
    let sym2 s =
      advance (); advance (); finish (Sym s)
    in
    match peek 0, peek 1 with
    | None, _ -> List.rev ({ kind = Eof; span = location l c } :: acc)
    | Some '.', Some '.' ->
        if peek 2 = Some '=' then (advance (); advance (); advance (); finish (Sym "..="))
        else sym2 ".."
    | Some ch, Some ch2 ->
        let pair = String.make 1 ch ^ String.make 1 ch2 in
        if List.mem pair two_char_syms then sym2 pair
        else if is_first ch then ident_token l c finish
        else if is_digit ch then finish (number l c)
        else single_char l c finish ch
    | Some ch, _ ->
        if is_first ch then ident_token l c finish
        else if is_digit ch then finish (number l c)
        else single_char l c finish ch
  and ident_token l c finish =
    let start = !pos in
    while !pos < len && is_rest source.[!pos] do
      advance ()
    done;
    let text = String.sub source start (!pos - start) in
    if text = "while" then
      fail_at l c "LINA-E-WHILE"
        "while loops are refused in LinAda; use a bounded for loop (for x in xs { ... })"
    else if text = "goto" then
      fail_at l c "LINA-E-GOTO"
        "goto is refused in LinAda; use structured if/match/for control flow"
    else if List.mem text keywords then finish (Kw text)
    else finish (Ident text)
  and single_char l c finish = function
    | '"' -> finish (Str (quoted l c))
    | ch
      when List.mem ch
             [ '('; ')'; ','; ';'; ':'; '.'; '+'; '-'; '*'; '/'; '%'; '<'; '>';
               '&'; '!'; '@'; '{'; '}'; '['; ']'; '|'; '=' ] ->
        advance (); finish (Sym (String.make 1 ch))
    | ch ->
        fail_at l c "LINA-E-LEX" (Printf.sprintf "unexpected character %C" ch)
  in
  loop []

module D = Cabol_backend.Diagnostic

type loc = D.loc

type kind =
  | Atom of string
  | Quoted of string
  | Var of string
  | Int of Z.t
  | Str of string
  | Lparen
  | Rparen
  | Lbracket
  | Rbracket
  | Comma
  | Bar
  | Semi
  | Cut
  | End
  | Eof

type token = { kind : kind; loc : loc; layout_before : bool }

exception Lex_error of D.t

let is_lower c = c >= 'a' && c <= 'z'
let is_upper c = c >= 'A' && c <= 'Z'
let is_digit c = c >= '0' && c <= '9'
let is_alnum c = is_lower c || is_upper c || is_digit c || c = '_'

(* Symbol characters that glue into one operator atom (ISO 6.4.2). *)
let is_symbol c =
  match c with
  | '+' | '-' | '*' | '/' | '\\' | '^' | '<' | '>' | '=' | '~' | ':' | '.'
  | '?' | '@' | '#' | '&' | '$' ->
      true
  | _ -> false

let lex ~filename source =
  let n = String.length source in
  let toks = ref [] in
  let line = ref 1 in
  let col = ref 0 in
  let i = ref 0 in
  let layout = ref false in
  let loc_at l c0 c1 =
    { D.filename; line_start = l; line_end = l; col_start = c0; col_end = c1 }
  in
  let fail l c0 c1 code msg =
    raise
      (Lex_error
         (D.error ~code ~message:msg ~primary:(loc_at l c0 c1)
            ~origin:D.Parser ~language_id:"cardalog" ()))
  in
  let push kind l c0 c1 =
    toks := { kind; loc = loc_at l c0 c1; layout_before = !layout } :: !toks;
    layout := false
  in
  let adv () =
    if !i < n then (
      if source.[!i] = '\n' then (
        incr line;
        col := 0)
      else incr col;
      incr i)
  in
  let peek k = if !i + k < n then source.[!i + k] else '\000' in
  (* Quoted text up to [q]; doubled quote is a literal quote. *)
  let quoted q =
    let l = !line and c0 = !col in
    adv ();
    let b = Buffer.create 16 in
    let rec go () =
      if !i >= n then fail l c0 (c0 + 1) "CLOG-E1001" "unterminated quoted text"
      else
        let c = source.[!i] in
        if c = q then
          if peek 1 = q then (
            Buffer.add_char b q;
            adv ();
            adv ();
            go ())
          else adv ()
        else if c = '\\' && !i + 1 < n then (
          (match peek 1 with
          | 'n' -> Buffer.add_char b '\n'
          | 't' -> Buffer.add_char b '\t'
          | '\\' -> Buffer.add_char b '\\'
          | ch -> Buffer.add_char b ch);
          adv ();
          adv ();
          go ())
        else (
          Buffer.add_char b c;
          adv ();
          go ())
    in
    go ();
    (Buffer.contents b, l, c0)
  in
  try
    while !i < n do
      let c = source.[!i] in
      if c = ' ' || c = '\t' || c = '\r' || c = '\n' then (
        adv ();
        layout := true)
      else if c = '%' then (
        while !i < n && source.[!i] <> '\n' do
          adv ()
        done;
        layout := true)
      else if c = '/' && peek 1 = '*' then (
        let l = !line and c0 = !col in
        adv ();
        adv ();
        while !i < n && not (source.[!i] = '*' && peek 1 = '/') do
          adv ()
        done;
        if !i >= n then fail l c0 (c0 + 2) "CLOG-E1001" "unterminated comment";
        adv ();
        adv ();
        layout := true)
      else
        let l = !line and c0 = !col in
        if is_digit c then (
          let start = !i in
          if c = '0' && (peek 1 = 'x' || peek 1 = 'X') then (
            adv ();
            adv ();
            let hs = !i in
            while
              !i < n
              && (is_digit source.[!i]
                 || (source.[!i] >= 'a' && source.[!i] <= 'f')
                 || (source.[!i] >= 'A' && source.[!i] <= 'F'))
            do
              adv ()
            done;
            if !i = hs then
              fail l c0 !col "CLOG-E1001" "hexadecimal literal without digits";
            push
              (Int (Z.of_string_base 16 (String.sub source hs (!i - hs))))
              l c0 !col)
          else (
            while !i < n && (is_digit source.[!i] || source.[!i] = '_') do
              adv ()
            done;
            let text =
              String.concat ""
                (String.split_on_char '_' (String.sub source start (!i - start)))
            in
            push (Int (Z.of_string text)) l c0 !col))
        else if is_lower c then (
          let start = !i in
          while !i < n && is_alnum source.[!i] do
            adv ()
          done;
          push (Atom (String.sub source start (!i - start))) l c0 !col)
        else if is_upper c || c = '_' then (
          let start = !i in
          while !i < n && is_alnum source.[!i] do
            adv ()
          done;
          push (Var (String.sub source start (!i - start))) l c0 !col)
        else if c = '\'' then (
          let text, l0, c00 = quoted '\'' in
          push (Quoted text) l0 c00 !col)
        else if c = '"' then (
          let text, l0, c00 = quoted '"' in
          push (Str text) l0 c00 !col)
        else if c = '(' then (adv (); push Lparen l c0 !col)
        else if c = ')' then (adv (); push Rparen l c0 !col)
        else if c = '[' then (adv (); push Lbracket l c0 !col)
        else if c = ']' then (adv (); push Rbracket l c0 !col)
        else if c = ',' then (adv (); push Comma l c0 !col)
        else if c = '|' then (adv (); push Bar l c0 !col)
        else if c = ';' then (adv (); push Semi l c0 !col)
        else if c = '!' then (adv (); push Cut l c0 !col)
        else if c = '.'
                && (peek 1 = '\000' || peek 1 = ' ' || peek 1 = '\n'
                   || peek 1 = '\t' || peek 1 = '\r' || peek 1 = '%')
        then (adv (); push End l c0 !col)
        else if is_symbol c then (
          let start = !i in
          while !i < n && is_symbol source.[!i] do
            adv ()
          done;
          push (Atom (String.sub source start (!i - start))) l c0 !col)
        else
          fail l c0 (c0 + 1) "CLOG-E1001"
            (Printf.sprintf "unexpected character %C" c)
    done;
    push Eof !line !col !col;
    Ok (List.rev !toks)
  with Lex_error d -> Error d

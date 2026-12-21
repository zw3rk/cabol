(** Forthano lexer.

    - [( ... )] is emitted as a structured [TParen] token (raw inner words)
      so the parser can read mandatory [( in -- out )] stack effects after
      [: <name>] while skipping other parenthesised comments (F-H4).
    - [\ ... ] to end-of-line is a line comment (include [@test] / [\@set]
      annotations, carried as comment text for Wave 3).
    - Tokens are whitespace-delimited words; record/variant field tokens
      such as [BENEFICIARY:PKH] and [list<pkh>], signed ints ([-42],
      distinct from the [-] word), [0x...] hex bytes and ["..."] strings
      are single tokens (F-H4). *)
open Forthano_ast

type tok =
  | TWord of string
  | TInt of Z.t
  | THex of bytes
  | TStr of bytes
  | TParen of string list

type token = { tok : tok; tok_span : span }

let is_space = function ' ' | '\t' | '\n' | '\r' -> true | _ -> false

let hexval c =
  if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
  else if c >= 'a' && c <= 'f' then Some (Char.code c - Char.code 'a' + 10)
  else if c >= 'A' && c <= 'F' then Some (Char.code c - Char.code 'A' + 10)
  else None

let decode_hex ~path ~line ~col s span =
  let fail msg = raise (Refuse ("FRTH-E-HEX", span, msg)) in
  let _ = (path, line, col) in
  if String.length s mod 2 <> 0 then
    fail "hex byte literal needs an even number of digits";
  let n = String.length s / 2 in
  Bytes.init n (fun i ->
    match hexval s.[i * 2], hexval s.[i * 2 + 1] with
    | Some a, Some b -> Char.chr (a * 16 + b)
    | _ -> fail "invalid hex digit in byte literal")

let is_int_token s =
  let n = String.length s in
  if n = 0 then false
  else
    let i0 = if s.[0] = '-' then 1 else 0 in
    if i0 >= n then false
    else
      let rec go i =
        i >= n || ((s.[i] >= '0' && s.[i] <= '9') || s.[i] = '_') && go (i + 1)
      in
      go i0 && s.[i0] >= '0' && s.[i0] <= '9'

let int_of_token s =
  Z.of_string (String.concat "" (String.split_on_char '_' s))

let lex ~path source =
  let n = String.length source in
  let toks = ref [] in
  let i = ref 0 and line = ref 1 and col = ref 0 in
  let adv () =
    if !i < n then begin
      if source.[!i] = '\n' then (incr line; col := 0) else incr col;
      incr i
    end
  in
  let span_of l0 c0 l1 c1 =
    { Cabol_backend.Diagnostic.filename = path; line_start = l0; line_end = l1;
      col_start = c0; col_end = c1 }
  in
  let peek_at k = if !i + k < n then Some source.[!i + k] else None in
  while !i < n do
    let c = source.[!i] in
    if is_space c then adv ()
    else if c = '\\' && (match peek_at 1 with None -> true | Some d -> is_space d) then begin
      (* line comment: consume to (not including) newline *)
      while !i < n && source.[!i] <> '\n' do adv () done
    end else if c = '(' then begin
      let (l0, c0) = (!line, !col) in
      adv ();
      let buf = Buffer.create 32 in
      let closed = ref false in
      while !i < n && not !closed do
        if source.[!i] = ')' then (adv (); closed := true)
        else (Buffer.add_char buf source.[!i]; adv ())
      done;
      if not !closed then
        raise (Refuse ("FRTH-E-LEX", span_of l0 c0 !line !col,
                         "unterminated ( comment"));
      let inner = Buffer.contents buf in
      let words =
        List.filter (fun s -> s <> "") (String.split_on_char ' ' inner)
        |> List.concat_map (String.split_on_char '\t')
        |> List.concat_map (String.split_on_char '\n')
        |> List.concat_map (String.split_on_char '\r')
        |> List.filter (fun s -> s <> "")
      in
      toks := { tok = TParen words; tok_span = span_of l0 c0 !line !col } :: !toks
    end else if c = '"' then begin
      let (l0, c0) = (!line, !col) in
      adv ();
      let buf = Buffer.create 16 in
      let closed = ref false in
      while !i < n && not !closed do
        let d = source.[!i] in
        if d = '"' then (adv (); closed := true)
        else if d = '\\' && !i + 1 < n then begin
          adv ();
          let e = source.[!i] in
          (match e with
          | 'n' -> Buffer.add_char buf '\n'; adv ()
          | 't' -> Buffer.add_char buf '\t'; adv ()
          | 'r' -> Buffer.add_char buf '\r'; adv ()
          | '\\' -> Buffer.add_char buf '\\'; adv ()
          | '"' -> Buffer.add_char buf '"'; adv ()
          | 'x' ->
              adv ();
              let bad () =
                raise (Refuse ("FRTH-E-HEX", span_of l0 c0 !line !col,
                                 "invalid or truncated \\xHH escape in string"))
              in
              if !i + 1 >= n then bad ();
              let h1 = source.[!i] in
              adv ();
              let h2 = source.[!i] in
              adv ();
              (match hexval h1, hexval h2 with
              | Some a, Some b -> Buffer.add_char buf (Char.chr (a * 16 + b))
              | _ -> bad ())
          | other -> Buffer.add_char buf other; adv ())
        end else (Buffer.add_char buf d; adv ())
      done;
      if not !closed then
        raise (Refuse ("FRTH-E-LEX", span_of l0 c0 !line !col,
                         "unterminated string literal"));
      toks :=
        { tok = TStr (Bytes.of_string (Buffer.contents buf));
          tok_span = span_of l0 c0 !line !col }
        :: !toks
    end else if c = ')' then begin
      let (l0, c0) = (!line, !col) in
      adv ();
      raise (Refuse ("FRTH-E-LEX", span_of l0 c0 !line !col, "unexpected ')'"))
    end else begin
      let (l0, c0) = (!line, !col) in
      let buf = Buffer.create 16 in
      let stop () =
        !i >= n || is_space source.[!i] || source.[!i] = '('
        || source.[!i] = ')' || source.[!i] = '"'
      in
      while not (stop ()) do
        Buffer.add_char buf source.[!i];
        adv ()
      done;
      let s = Buffer.contents buf in
      let sp = span_of l0 c0 !line !col in
      if String.length s >= 2 && s.[0] = '0' && (s.[1] = 'x' || s.[1] = 'X') then
        toks :=
          { tok = THex (decode_hex ~path ~line:l0 ~col:c0
                          (String.sub s 2 (String.length s - 2)) sp);
            tok_span = sp }
          :: !toks
      else if is_int_token s then
        toks := { tok = TInt (int_of_token s); tok_span = sp } :: !toks
      else if s <> "" then toks := { tok = TWord s; tok_span = sp } :: !toks
    end
  done;
  List.rev !toks

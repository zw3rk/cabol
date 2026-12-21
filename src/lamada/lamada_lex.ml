open Lamada_ast
module D = Cabol_backend.Diagnostic

let refuse code sp msg = Lamada_ast.refuse code sp msg

let hex_val c =
  match c with
  | '0' .. '9' -> Char.code c - Char.code '0'
  | 'a' .. 'f' -> 10 + Char.code c - Char.code 'a'
  | 'A' .. 'F' -> 10 + Char.code c - Char.code 'A'
  | _ -> -1

let hex_decode s =
  let n = String.length s / 2 in
  Bytes.init n (fun i ->
      Char.chr
        ((hex_val s.[2 * i] * 16) + hex_val s.[2 * i + 1]))

let bytes_of_hex sp s =
  if String.length s mod 2 <> 0 then
    refuse "LAMA-E-HEX" sp "odd-length hex byte string";
  if String.exists (fun c -> hex_val c < 0) s then
    refuse "LAMA-E-HEX" sp "non-hex character in byte string";
  hex_decode s

let reserved_prefix name =
  let starts p =
    String.length name >= String.length p
    && String.sub name 0 (String.length p) = p
  in
  starts "lama$" || starts "lamada$" || starts "cir_" || starts "cirjoin_"

type state = {
  src : string;
  path : string;
  mutable pos : int;
  mutable line : int;
  mutable col : int;
}

let cur st = if st.pos < String.length st.src then Some st.src.[st.pos] else None
let peek st n =
  if st.pos + n < String.length st.src then Some st.src.[st.pos + n] else None
let starts st s =
  let n = String.length s in
  st.pos + n <= String.length st.src && String.sub st.src st.pos n = s

let bump st =
  match cur st with
  | None -> ()
  | Some '\n' ->
      st.pos <- st.pos + 1;
      st.line <- st.line + 1;
      st.col <- 0
  | Some _ ->
      st.pos <- st.pos + 1;
      st.col <- st.col + 1

let bump_n st n = for _ = 1 to n do bump st done

let loc_at st line col line2 col2 =
  {
    D.filename = st.path;
    line_start = line;
    line_end = line2;
    col_start = col;
    col_end = col2;
  }

let span_here st =
  loc_at st st.line st.col st.line st.col

let is_delim = function
  | '(' | ')' | '[' | ']' | '{' | '}' | ' ' | '\t' | '\n' | '\r' | ';' | '"'
    | '\'' | '`' | ',' ->
      true
  | _ -> false

let rec skip_ws_comments st =
  match cur st with
  | None -> ()
  | Some c when c = ' ' || c = '\t' || c = '\n' || c = '\r' ->
      bump st;
      skip_ws_comments st
  | Some ';' ->
      while (match cur st with Some '\n' | None -> false | Some _ -> true) do
        bump st
      done;
      skip_ws_comments st
  | Some '#' when peek st 1 = Some '|' ->
      let sp = span_here st in
      bump_n st 2;
      let depth = ref 1 in
      while !depth > 0 do
        if starts st "#|" then begin
          incr depth;
          bump_n st 2
        end else if starts st "|#" then begin
          decr depth;
          bump_n st 2
        end else
          match cur st with
          | None -> refuse "LAMA-E-LEX" sp "unterminated block comment #| ... |#"
          | Some _ -> bump st
      done;
      skip_ws_comments st
  | _ -> ()

let read_string_body st sp =
  (* opening quote consumed *)
  let buf = Buffer.create 32 in
  let rec go () =
    match cur st with
    | None -> refuse "LAMA-E-LEX" sp "unterminated string"
    | Some '"' ->
        bump st;
        Buffer.contents buf
    | Some '\\' -> (
        bump st;
        match cur st with
        | None -> refuse "LAMA-E-LEX" sp "unterminated string escape"
        | Some 'n' ->
            Buffer.add_char buf '\n';
            bump st
        | Some 't' ->
            Buffer.add_char buf '\t';
            bump st
        | Some 'r' ->
            Buffer.add_char buf '\r';
            bump st
        | Some '"' ->
            Buffer.add_char buf '"';
            bump st
        | Some '\\' ->
            Buffer.add_char buf '\\';
            bump st
        | Some 'x' -> (
            bump st;
            match peek st 0, peek st 1 with
            | Some a, Some b when hex_val a >= 0 && hex_val b >= 0 ->
                Buffer.add_char buf
                  (Char.chr ((hex_val a * 16) + hex_val b));
                bump_n st 2
            | _ -> refuse "LAMA-E-LEX" sp "bad \\x escape in string")
        | Some c ->
            Buffer.add_char buf c;
            bump st);
        go ()
    | Some c ->
        Buffer.add_char buf c;
        bump st;
        go ()
  in
  go ()

let read_bytes_literal st sp =
  (* hash-quote consumed *)
  let buf = Buffer.create 32 in
  let add_byte buf b = Buffer.add_char buf (Char.chr (b land 0xff)) in
  let rec go () =
    match cur st with
    | None -> refuse "LAMA-E-LEX" sp "unterminated byte string"
    | Some '"' ->
        bump st;
        Bytes.of_string (Buffer.contents buf)
    | Some '\\' -> (
        bump st;
        match cur st with
        | None -> refuse "LAMA-E-LEX" sp "unterminated byte escape"
        | Some 'x' -> (
            bump st;
            match peek st 0, peek st 1 with
            | Some a, Some b when hex_val a >= 0 && hex_val b >= 0 ->
                add_byte buf ((hex_val a * 16) + hex_val b);
                bump_n st 2
            | _ -> refuse "LAMA-E-LEX" sp "bad \\x escape in byte string")
        | Some 'n' ->
            add_byte buf 10;
            bump st
        | Some 't' ->
            add_byte buf 9;
            bump st
        | Some '"' ->
            add_byte buf 34;
            bump st
        | Some '\\' ->
            add_byte buf 92;
            bump st
        | Some c ->
            add_byte buf (Char.code c);
            bump st);
        go ()
    | Some c ->
        add_byte buf (Char.code c);
        bump st;
        go ()
  in
  go ()

let starts_with s p =
  String.length s >= String.length p && String.sub s 0 (String.length p) = p

let is_digit c = c >= '0' && c <= '9'
let is_hexdig c = hex_val c >= 0

let read_atom st =
  let sp0 = (st.line, st.col) in
  let buf = Buffer.create 16 in
  while
    (match cur st with
    | None -> false
    | Some c -> not (is_delim c))
  do
    (match cur st with Some c -> Buffer.add_char buf c | None -> ());
    bump st
  done;
  let text = Buffer.contents buf in
  let sp = loc_at st (fst sp0) (snd sp0) st.line st.col in
  if text = "" then refuse "LAMA-E-LEX" sp "unexpected character";
  if starts_with text "0x" || starts_with text "0X" then begin
    let hexs = String.sub text 2 (String.length text - 2) in
    if hexs = "" || not (String.for_all is_hexdig hexs) then
      refuse "LAMA-E-HEX" sp ("bad hex byte literal " ^ text);
    mk sp (SBytes (bytes_of_hex sp hexs))
  end else if
    (text.[0] = '-' && String.length text > 1 && is_digit text.[1])
    || is_digit text.[0]
  then begin
    let clean = String.concat "" (String.split_on_char '_' text) in
    if (String.length clean > 0 && String.for_all is_digit clean)
       || (String.length clean > 1 && clean.[0] = '-' && String.for_all is_digit (String.sub clean 1 (String.length clean - 1)))
    then
      (try mk sp (SInt (Z.of_string clean))
       with _ -> refuse "LAMA-E-LEX" sp ("bad integer " ^ text))
    else refuse "LAMA-E-LEX" sp ("bad integer " ^ text)
  end else begin
    if reserved_prefix text then
      refuse "LAMA-E-RESERVED" sp
        ("identifier " ^ text ^ " uses a reserved compiler prefix");
    mk sp (SIdent text)
  end

let rec read_datum st =
  skip_ws_comments st;
  let l0, c0 = (st.line, st.col) in
  let finish node =
    let sp = loc_at st l0 c0 st.line st.col in
    mk sp node
  in
  match cur st with
  | None -> refuse "LAMA-E-PARSE" (loc_at st l0 c0 l0 c0) "unexpected end of input"
  | Some '(' | Some '[' | Some '{' ->
      let close =
        match cur st with Some '(' -> ')' | Some '[' -> ']' | _ -> '}'
      in
      bump st;
      let rec go acc =
        skip_ws_comments st;
        match cur st with
        | Some '#' when peek st 1 = Some ';' ->
            bump_n st 2;
            ignore (read_datum st);
            go acc
        | Some c when c = close ->
            bump st;
            List.rev acc
        | Some (')' | ']' | '}') ->
            refuse "LAMA-E-PARSE" (loc_at st l0 c0 st.line st.col)
              "mismatched closing delimiter"
        | None -> refuse "LAMA-E-PARSE" (loc_at st l0 c0 l0 c0) "unterminated list"
        | Some _ -> go (read_datum st :: acc)
      in
      let xs = go [] in
      finish (SList xs)
  | Some ')' | Some ']' | Some '}' ->
      refuse "LAMA-E-PARSE" (loc_at st l0 c0 l0 c0) "unexpected closing delimiter"
  | Some '"' ->
      bump st;
      let sp = loc_at st l0 c0 l0 c0 in
      finish (SStr (read_string_body st sp))
  | Some '#' when peek st 1 = Some ';' ->
      bump_n st 2;
      ignore (read_datum st);
      skip_ws_comments st;
      (match cur st with
      | None -> refuse "LAMA-E-PARSE" (loc_at st l0 c0 l0 c0) "datum comment with no following datum"
      | Some (')' | ']' | '}') ->
          refuse "LAMA-E-PARSE" (loc_at st l0 c0 st.line st.col) "datum comment with no following datum"
      | Some _ -> read_datum st)
  | Some '#' when peek st 1 = Some '"' ->
      bump_n st 2;
      let sp = loc_at st l0 c0 l0 c0 in
      finish (SBytes (read_bytes_literal st sp))
  | Some '#' when peek st 1 = Some 'x' || peek st 1 = Some 'X' ->
      bump_n st 2;
      let buf = Buffer.create 8 in
      while (match cur st with Some c -> is_hexdig c | None -> false) do
        (match cur st with Some c -> Buffer.add_char buf c | None -> ());
        bump st
      done;
      let hexs = Buffer.contents buf in
      if hexs = "" then
        refuse "LAMA-E-HEX" (loc_at st l0 c0 st.line st.col) "#x needs hex digits";
      (match cur st with
      | Some c when not (is_delim c) ->
          refuse "LAMA-E-HEX" (loc_at st l0 c0 st.line st.col)
            "#x literal must be followed by a delimiter"
      | _ -> ());
      finish (SInt (Z.of_string ("0x" ^ hexs)))
  | Some '#' when peek st 1 = Some '\\' ->
      bump_n st 2;
      let code =
        match cur st with
        | Some 's' when starts st "space" ->
            bump_n st 5;
            32
        | Some 'n' when starts st "newline" ->
            bump_n st 7;
            10
        | Some 't' when starts st "tab" ->
            bump_n st 3;
            9
        | Some c ->
            bump st;
            let n = Char.code c in
            if n > 255 then
              refuse "LAMA-E-LEX" (loc_at st l0 c0 st.line st.col)
                "char literal out of range";
            n
        | None ->
            refuse "LAMA-E-LEX" (loc_at st l0 c0 l0 c0) "unterminated char literal"
      in
      (match cur st with
      | Some c when not (is_delim c) ->
          refuse "LAMA-E-LEX" (loc_at st l0 c0 st.line st.col)
            "#\\ literal must be followed by a delimiter"
      | _ -> ());
      finish (SInt (Z.of_int code))
  | Some '#' ->
      (* #t #f #true #false *)
      bump st;
      let buf = Buffer.create 4 in
      while
        (match cur st with
        | Some c -> not (is_delim c)
        | None -> false)
      do
        (match cur st with Some c -> Buffer.add_char buf c | None -> ());
        bump st
      done;
      let w = Buffer.contents buf in
      if w = "t" || w = "true" then finish (SBool true)
      else if w = "f" || w = "false" then finish (SBool false)
      else
        refuse "LAMA-E-LEX" (loc_at st l0 c0 st.line st.col)
          ("bad boolean literal #" ^ w)
  | Some '\'' ->
      bump st;
      let inner = read_datum st in
      let sp = loc_at st l0 c0 st.line st.col in
      mk sp
        (SList
           [
             { (ident sp "quote") with sx_span = sp };
             inner;
           ])
  | Some '`' ->
      bump st;
      let inner = read_datum st in
      let sp = loc_at st l0 c0 st.line st.col in
      mk sp
        (SList
           [
             { (ident sp "quasiquote") with sx_span = sp };
             inner;
           ])
  | Some ',' ->
      bump st;
      let name =
        if peek st 0 = Some '@' then begin
          bump st;
          "unquote-splicing"
        end else "unquote"
      in
      let inner = read_datum st in
      let sp = loc_at st l0 c0 st.line st.col in
      mk sp
        (SList
           [
             { (ident sp name) with sx_span = sp };
             inner;
           ])
  | Some '\\' ->
      refuse "LAMA-E-LEX" (loc_at st l0 c0 l0 c0) "bare backslash outside string"
  | Some _ ->
      let a = read_atom st in
      { a with sx_span = loc_at st l0 c0 st.line st.col }

let read_all ~path source =
  let st = { src = source; path; pos = 0; line = 1; col = 0 } in
  let rec go acc =
    skip_ws_comments st;
    match cur st with
    | None -> List.rev acc
    | Some '#' when peek st 1 = Some ';' ->
        bump_n st 2;
        ignore (read_datum st);
        go acc
    | Some _ -> go (read_datum st :: acc)
  in
  go []

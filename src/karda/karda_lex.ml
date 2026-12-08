(** Karda lexer: K3/K4 tokens with spans.

    Hard SQL / [q] ban ([KARD-E1008]): the bare words [select from where by
    group order join table row schema in] are refused in every case
    ([where], [Where], [WHERE]); the first segment of a dotted path is a bare
    word, later segments ([tx.in.pkh]) are field names and stay legal.
    Comments: [/] at line start or after whitespace runs to end of line; an
    attached [/] is the over adverb. *)

open Karda_ast

type tok =
  | T_int of Z.t
  | T_bool of bool
  | T_bytes of bytes
  | T_str of string
  | T_sym of string list
  | T_name of string list
  | T_verb of string
  | T_adverb of string
  | T_lparen
  | T_rparen
  | T_lbrack
  | T_rbrack
  | T_lbrace
  | T_rbrace
  | T_semi
  | T_colon
  | T_eof

type token = {
  tok : tok;
  sp : span;
  spc : bool;  (** Whitespace (or line start) precedes the token. *)
}

let banned =
  [ "select"; "from"; "where"; "by"; "group"; "order"; "join"; "table";
    "row"; "schema"; "in" ]

let migration_hint word =
  match word with
  | "where" ->
      Some
        "filter with the K monadic `&` (indices of ones): `xs @ & mask`, or \
         sum with a mask product: `+/ xs * mask`"
  | "in" ->
      Some "membership is K's find `?` against the count `#`: \
            `(xs ? x) < #xs`"
  | "select" | "from" | "by" | "group" | "order" | "join" ->
      Some "Karda is pure K3/K4 vector algebra: use `&` `@` `+/` `?` `#` \
            over the ledger columns, not SQL / q query words"
  | "table" | "row" | "schema" ->
      Some "the tabular dialect is retired: ledger data are Struct-of-Arrays \
            column vectors (tx.out.lovelace, tx.sigs, ...)"
  | _ -> None

let is_ident_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let is_digit c = c >= '0' && c <= '9'
let is_ident_char c = is_ident_start c || is_digit c

let is_hex c =
  is_digit c || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')

let hex_val c =
  if is_digit c then Char.code c - 48
  else if c >= 'a' && c <= 'f' then Char.code c - 87
  else Char.code c - 55

let verb_chars = "+-*%&|<>=~!@.?#_,^$"

let lex ~(path : string) (src : string) : token list =
  let n = String.length src in
  let toks = ref [] in
  let line = ref 1 and line_start = ref 0 in
  let spc = ref true in
  let last_operand_end = ref false in
  let sp_of i j : span =
    { D.filename = path; line_start = !line; line_end = !line;
      col_start = i - !line_start; col_end = j - !line_start }
  in
  let push ?(operand = false) tok i j =
    toks := { tok; sp = sp_of i j; spc = !spc } :: !toks;
    spc := false;
    last_operand_end := operand
  in
  let bad i msg = refuse "KARD-E1001" (sp_of i (i + 1)) msg in
  let rec go i =
    if i >= n then ()
    else
      let c = src.[i] in
      if c = '\n' then (
        incr line;
        line_start := i + 1;
        spc := true;
        go (i + 1))
      else if c = ' ' || c = '\t' || c = '\r' then (
        spc := true;
        go (i + 1))
      else if c = '/' && !spc then (
        (* Comment to end of line. *)
        let j = ref i in
        while !j < n && src.[!j] <> '\n' do incr j done;
        go !j)
      else if c = '"' then (
        let b = Buffer.create 16 in
        let rec str j =
          if j >= n then bad i "unterminated string literal"
          else
            match src.[j] with
            | '"' -> j + 1
            | '\\' when j + 1 < n ->
                (match src.[j + 1] with
                | 'n' -> Buffer.add_char b '\n'
                | 't' -> Buffer.add_char b '\t'
                | c2 -> Buffer.add_char b c2);
                str (j + 2)
            | '\n' -> bad i "unterminated string literal"
            | ch ->
                Buffer.add_char b ch;
                str (j + 1)
        in
        let j = str (i + 1) in
        push ~operand:true (T_str (Buffer.contents b)) i j;
        go j)
      else if c = '`' then (
        (* Adjacent symbols form one symbol list. *)
        let syms = ref [] in
        let rec sym j =
          if j < n && src.[j] = '`' then (
            let k = ref (j + 1) in
            while !k < n && is_ident_char src.[!k] do incr k done;
            if !k = j + 1 then bad j "empty symbol";
            syms := String.sub src (j + 1) (!k - j - 1) :: !syms;
            sym !k)
          else j
        in
        let j = sym i in
        push ~operand:true (T_sym (List.rev !syms)) i j;
        go j)
      else if is_digit c then (
        if c = '0' && i + 1 < n && (src.[i + 1] = 'x' || src.[i + 1] = 'X')
        then (
          let j = ref (i + 2) in
          while !j < n && is_hex src.[!j] do incr j done;
          let digits = !j - (i + 2) in
          if digits mod 2 <> 0 then
            bad i "hex byte literal needs an even number of digits";
          let b = Bytes.create (digits / 2) in
          for k = 0 to (digits / 2) - 1 do
            Bytes.set b k
              (Char.chr
                 ((hex_val src.[i + 2 + (2 * k)] * 16)
                 + hex_val src.[i + 3 + (2 * k)]))
          done;
          push ~operand:true (T_bytes b) i !j;
          go !j)
        else
          let j = ref i in
          while !j < n && is_digit src.[!j] do incr j done;
          if
            !j < n && src.[!j] = 'b'
            && (!j + 1 >= n || not (is_ident_char src.[!j + 1]))
            && !j - i = 1 && (c = '0' || c = '1')
          then (
            push ~operand:true (T_bool (c = '1')) i (!j + 1);
            go (!j + 1))
          else (
            push ~operand:true (T_int (Z.of_string (String.sub src i (!j - i)))) i !j;
            go !j))
      else if c = '-' && i + 1 < n && is_digit src.[i + 1]
              && not !last_operand_end then (
        let j = ref (i + 1) in
        while !j < n && is_digit src.[!j] do incr j done;
        push ~operand:true (T_int (Z.of_string (String.sub src i (!j - i)))) i !j;
        go !j)
      else if c = '_' && (i + 1 >= n || not (is_ident_char src.[i + 1])) then (
        (* A bare `_` is the K verb (drop on byte strings); a leading `_`
           followed by an identifier character still starts a name. *)
        push (T_verb "_") i (i + 1);
        go (i + 1))
      else if is_ident_start c then (
        let segs = ref [] in
        let rec seg j =
          let k = ref j in
          while !k < n && is_ident_char src.[!k] do incr k done;
          segs := String.sub src j (!k - j) :: !segs;
          if !k + 1 < n && src.[!k] = '.' && is_ident_start src.[!k + 1] then
            seg (!k + 1)
          else !k
        in
        let j = seg i in
        let path_segs = List.rev !segs in
        let first = List.hd path_segs in
        if List.mem (String.lowercase_ascii first) banned then (
          let word = first in
          let hint =
            migration_hint (String.lowercase_ascii word)
          in
          refuse ?help:hint "KARD-E1008"
            (sp_of i (i + String.length word))
            (Printf.sprintf
               "SQL/q word `%s` is not Karda (pure K3/K4 vector algebra, no \
                SQL, no q)%s"
               word
               (match hint with Some h -> "; " ^ h | None -> "")));
        push ~operand:true (T_name path_segs) i j;
        go j)
      else
        match c with
        | '(' -> push T_lparen i (i + 1); go (i + 1)
        | ')' -> push ~operand:true T_rparen i (i + 1); go (i + 1)
        | '[' -> push T_lbrack i (i + 1); go (i + 1)
        | ']' -> push ~operand:true T_rbrack i (i + 1); go (i + 1)
        | '{' -> push T_lbrace i (i + 1); go (i + 1)
        | '}' -> push ~operand:true T_rbrace i (i + 1); go (i + 1)
        | ';' -> push T_semi i (i + 1); go (i + 1)
        | ':' when i + 1 < n && src.[i + 1] = '=' ->
            refuse "KARD-E1009" (sp_of i (i + 2))
              "`:=` is a Pascal assignment, not K"
              ~help:"K assigns with `name: expr`"
        | ':' -> push T_colon i (i + 1); go (i + 1)
        | '/' | '\\' | '\'' ->
            push (T_adverb (String.make 1 c)) i (i + 1);
            go (i + 1)
        | _ when String.contains verb_chars c ->
            let two =
              if i + 1 < n then String.sub src i 2 else ""
            in
            if List.mem two [ "&&"; "||"; "=="; "!=" ] then
              refuse "KARD-E1009" (sp_of i (i + 2))
                (Printf.sprintf
                   "`%s` is a C-family operator, not K" two)
                ~help:
                  "K spells conjunction `&`, disjunction `|`, atomic equality \
                   `=` and deep match `~` (negate with monadic `~`)";
            if two = "<=" || two = ">=" || two = "<>" then (
              push (T_verb two) i (i + 2);
              go (i + 2))
            else (
              push (T_verb (String.make 1 c)) i (i + 1);
              go (i + 1))
        | _ -> bad i (Printf.sprintf "unexpected character %C" c)
  in
  go 0;
  push T_eof n n;
  List.rev !toks

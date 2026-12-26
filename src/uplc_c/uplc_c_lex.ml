(* Tokenisation over the preprocessor's location-preserving character stream. *)
open Uplc_c_ast
module P = Uplc_c_preprocess
module D = Cabol_backend.Diagnostic

type int_base = Dec | Hex | Oct | Bin
type int_suffix = No_suffix | U_suffix | L_suffix | UL_suffix | LL_suffix | ULL_suffix
type kind = Id of string | Integer of Z.t * int_base * int_suffix | Float of float | Str of string | Symbol of string | Eof
type token = { kind : kind; at : Loc.t }
exception Error of D.t
let ident_start = function 'a'..'z' | 'A'..'Z' | '_' -> true | _ -> false
let ident_char = function '0'..'9' -> true | c -> ident_start c
let space = function ' ' | '\t' | '\r' | '\n' -> true | _ -> false

let fail ?(code = "UPLC-E3001") at message =
  raise (Error (D.error ~code ~message ~primary:at ~origin:D.Parser
                  ~language_id:"uplc_c" ()))

let lex (source : P.source) =
  let text = source.text and n = String.length source.text in
  let tokens = ref [] in
  let location i j =
    let first = source.origins.(i) in
    if j <= i then first else
      let last = source.origins.(j-1) in
      if first.D.filename = last.D.filename then
        { first with line_end = last.line_end; col_end = last.col_end }
      else first
  in
  let emit kind i j = tokens := { kind; at = location i j } :: !tokens in
  let hex_value = function
    | '0'..'9' as c -> Char.code c - Char.code '0'
    | 'a'..'f' as c -> Char.code c - Char.code 'a' + 10
    | 'A'..'F' as c -> Char.code c - Char.code 'A' + 10
    | _ -> -1
  in
  let quoted quote start =
    let out = Buffer.create 32 in
    let rec scan i =
      if i >= n || text.[i] = '\n' then fail (location start i) "Unterminated string or character literal";
      if text.[i] = quote then Buffer.contents out, i+1
      else if text.[i] <> '\\' then (Buffer.add_char out text.[i]; scan (i+1))
      else if i+1 >= n then fail (location start i) "Unterminated escape"
      else
        let simple = match text.[i+1] with
          | 'n' -> Some '\n' | 'r' -> Some '\r' | 't' -> Some '\t'
          | 'b' -> Some '\b' | 'f' -> Some '\012' | 'v' -> Some '\011'
          | 'a' -> Some '\007' | '\\' -> Some '\\' | '\'' -> Some '\''
          | '"' -> Some '"' | '?' -> Some '?' | _ -> None in
        match simple with
        | Some c -> Buffer.add_char out c; scan (i+2)
        | None when text.[i+1] = 'x' ->
            let j = ref (i+2) and value = ref 0 in
            while !j < n && hex_value text.[!j] >= 0 do
              value := !value * 16 + hex_value text.[!j];
              if !value > 255 then fail (location i (!j+1)) "Hex escape does not fit in one byte";
              incr j
            done;
            if !j = i+2 then fail (location i !j) "Expected hexadecimal escape digits";
            Buffer.add_char out (Char.chr !value); scan !j
        | None when text.[i+1] >= '0' && text.[i+1] <= '7' ->
            let j = ref (i+1) and value = ref 0 in
            while !j < n && !j < i+4 && text.[!j] >= '0' && text.[!j] <= '7' do
              value := !value * 8 + Char.code text.[!j] - Char.code '0'; incr j
            done;
            if !value > 255 then fail (location i !j) "Octal escape does not fit in one byte";
            Buffer.add_char out (Char.chr !value); scan !j
        | None -> fail (location i (i+2)) "Unknown C escape sequence"
    in scan (start+1)
  in
  let symbols = ["<<="; ">>="; "..."; "[["; "]]"; "::"; "->";
                 "++"; "--"; "=="; "!="; "<="; ">="; "&&"; "||";
                 "<<"; ">>"; "+="; "-="; "*="; "/="; "%="; "&="; "|="; "^="] in
  let rec scan i =
    if i >= n then emit Eof n n
    else if space text.[i] then scan (i+1)
    else if ident_start text.[i] then begin
      let j = ref (i+1) in
      while !j < n && ident_char text.[!j] do incr j done;
      emit (Id (String.sub text i (!j-i))) i !j; scan !j
    end else if text.[i] >= '0' && text.[i] <= '9' then begin
      let j = ref (i+1) in
      let exponent_sign j =
        !j > i && (text.[!j-1] = 'e' || text.[!j-1] = 'E' || text.[!j-1] = 'p' || text.[!j-1] = 'P')
      in
      while !j < n && (ident_char text.[!j] || text.[!j] = '.'
                      || ((text.[!j] = '-' || text.[!j] = '+') && exponent_sign j)) do incr j done;
      let raw = String.sub text i (!j-i) in
      let hex = String.starts_with ~prefix:"0x" raw || String.starts_with ~prefix:"0X" raw in
      if hex && (String.contains raw 'p' || String.contains raw 'P'
                 || String.contains raw '.') then
        fail ~code:"UPLC-E3018" (location i !j)
          "Hexadecimal floating-point literals are unavailable for the on-chain target"
      else if not hex && (String.contains raw '.' || String.contains raw 'e' || String.contains raw 'E') then begin
        let len = String.length raw in
        let cleaned = if len > 0 && List.mem raw.[len-1] ['f'; 'F'; 'l'; 'L']
          then String.sub raw 0 (len-1) else raw in
        let value = try float_of_string cleaned with Invalid_argument _ ->
          fail (location i !j) ("Invalid floating-point literal: " ^ raw) in
        emit (Float value) i !j; scan !j
      end else begin
      (* C99 6.4.4.1: classify base, validate the suffix grammar
         (u|ul|lu|ull|llu|l|ll, case-insensitive) and every digit
         against the base, and preserve (base, suffix) on the token
         so frontends can apply C99 literal typing instead of
         discarding the suffix. *)
      let bin = String.starts_with ~prefix:"0b" raw || String.starts_with ~prefix:"0B" raw in
      let oct = not hex && not bin && String.length raw > 1 && raw.[0] = '0'
                && raw.[1] >= '0' && raw.[1] <= '9' in
      let base = if hex then Hex else if bin then Bin else if oct then Oct else Dec in
      let last = ref (String.length raw) in
      while !last > 0 && List.mem raw.[!last-1] ['u'; 'U'; 'l'; 'L'] do decr last done;
      let digits = String.sub raw 0 !last in
      let suffix_raw = String.sub raw !last (String.length raw - !last) in
      let suffix =
        match String.lowercase_ascii suffix_raw with
        | "" -> No_suffix
        | "u" -> U_suffix
        | "l" -> L_suffix
        | "ul" | "lu" -> UL_suffix
        | "ll" -> LL_suffix
        | "ull" | "llu" -> ULL_suffix
        | _ -> fail (location i !j) ("Invalid integer literal suffix: " ^ raw)
      in
      let digit_str =
        match base with
        | Hex -> String.sub digits 2 (String.length digits - 2)
        | Bin -> String.sub digits 2 (String.length digits - 2)
        | Oct -> String.sub digits 1 (String.length digits - 1)
        | Dec -> digits
      in
      let radix = match base with Dec -> 10 | Hex -> 16 | Oct -> 8 | Bin -> 2 in
      if digit_str = "" then
        fail (location i !j) ("Invalid integer literal: " ^ raw);
      let value = ref Z.zero in
      String.iter
        (fun c ->
          let d = hex_value c in
          if d < 0 || d >= radix then
            fail (location i !j) ("Invalid integer literal: " ^ raw);
          value := Z.add (Z.mul !value (Z.of_int radix)) (Z.of_int d))
        digit_str;
      emit (Integer (!value, base, suffix)) i !j; scan !j
      end
    end else if text.[i] = '"' || text.[i] = '\'' then begin
      let value, next = quoted text.[i] i in
      if text.[i] = '\'' then begin
        (* C99 6.4.4.4 multi-character constants: 1 to 4 bytes packed
           big-endian (GCC/Clang), e.g. 'NFSP' = 0x4E465350.  The
           quoted scanner has already decoded escapes to bytes. *)
        let len = String.length value in
        if len < 1 || len > 4 then
          fail (location i next) "Character literal must contain one to four bytes";
        let v = ref Z.zero in
        String.iter
          (fun c -> v := Z.add (Z.mul !v (Z.of_int 256)) (Z.of_int (Char.code c)))
          value;
        emit (Integer (!v, Dec, No_suffix)) i next
      end else emit (Str value) i next;
      scan next
    end else
      match List.find_opt (fun sym -> i + String.length sym <= n
          && String.sub text i (String.length sym) = sym) symbols with
      | Some sym -> emit (Symbol sym) i (i+String.length sym); scan (i+String.length sym)
      | None when String.contains "{}()[];,.?:+-*/%&|^~!<>=@" text.[i] ->
          emit (Symbol (String.make 1 text.[i])) i (i+1); scan (i+1)
      | None -> fail (location i (i+1)) (Printf.sprintf "Unexpected character %C" text.[i])
  in
  try scan 0; Ok (Array.of_list (List.rev !tokens)) with Error d -> Error d

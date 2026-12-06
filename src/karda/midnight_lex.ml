(* Midnight-route lexer: the whole-file, position-tracked lexer shared by the
   [midnight_*] syntax modules (the Cardano frontend has its own [Karda_lex];
   this one serves only the Midnight check routes). *)

module S = struct
  type pos = { line : int; column : int }
  type span = { start_pos : pos; end_pos : pos }
end

let is_ident_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let is_ident_char c = is_ident_start c || (c >= '0' && c <= '9')

let span_of ~line ~start_col ~end_col : S.span =
  { S.start_pos = { S.line; column = start_col };
    S.end_pos = { S.line; column = end_col } }

let point_span ~line ~col = span_of ~line ~start_col:col ~end_col:col
(* ------------------------------------------------------------------ *)
(* Lexer                                                               *)
(* ------------------------------------------------------------------ *)

type token =
  | TIdent of string
  | TInt of Z.t
  | TStr of string
  | THash of string (* 0x<hex> — a PubKeyHash literal; the parser validates
                       the 28-byte length (FAM-2) *)
  | TSym of string  (* `name — a backtick symbol *)
  | TBool of bool   (* 1b / 0b *)
  | TLbrace | TRbrace | TLbrack | TRbrack | TLParen | TRParen
  | TSemi | TColon | TDot | TDollar
  | TGe | TGt | TLe | TLt | TEq | TNe
  | TAmp | TBar | TPlus | TStar | TDiv
  | TSumRed  (* +/ *)
  | TAllRed  (* &/ *)
  | TIn      (* in *)
  | TWhere   (* where — the masked-list selector (extension F) *)
  | TMod     (* mod *)
  | TBang    (* ! — the constrType key dictionary (M3 libraries) *)

type ltoken = { tok : token; line : int; col : int; end_col : int }

let token_of_keyword = function
  | "in" -> Some TIn
  | "where" -> Some TWhere
  | "mod" -> Some TMod
  | _ -> None

(** The locked-surface lexer: whole-file, position-tracked.  Slash comments
    per KRD-02: [/] at line start or after whitespace comments to EOL;
    [//] after whitespace likewise; an attached slash (the [+/]/[&/]
    iterators, or an infix position) is never a comment.  [%] is NOT a
    comment on the locked surface (KRD-02's DON'T) and refuses located. *)
let lex (src : string) : (ltoken list, S.span * string) result =
  let n = String.length src in
  let tokens = ref [] in
  let line = ref 1 and col = ref 1 in
  let saw_ws = ref true in
  (* only whitespace since line start *)
  let push tok ~l ~c ~e =
    tokens := { tok; line = l; col = c; end_col = e } :: !tokens
  in
  let fail ~l ~c message = Error (point_span ~line:l ~col:c, message) in
  let rec loop i =
    if i >= n then Ok ()
    else
      let ch = src.[i] in
      if ch = '\n' then (
        incr line;
        col := 1;
        saw_ws := true;
        loop (i + 1))
      else if ch = ' ' || ch = '\t' || ch = '\r' then (
        incr col;
        loop (i + 1))
      else begin
        let l = !line and c0 = !col in
        let was_ws = !saw_ws in
        saw_ws := false;
        let continue ?(len = 1) tok =
          push tok ~l ~c:c0 ~e:(c0 + len);
          col := c0 + len;
          loop (i + len)
        in
        if ch = '/' && (was_ws || (i + 1 < n && src.[i + 1] = '/')) then begin
          (* Slash comment (KRD-02): skip to end of line. *)
          let rec eol j =
            if j >= n || src.[j] = '\n' then j else eol (j + 1)
          in
          let j = eol i in
          col := c0 + (j - i);
          loop j
        end
        else
          match ch with
          | '/' -> continue TDiv
          | '%' ->
              fail ~l ~c:c0
                "unexpected character `%`: the locked surface's comments are \
                 q slashes (`/` at line start or after whitespace), never \
                 percent (KRD-02)"
          | '{' -> continue TLbrace
          | '}' -> continue TRbrace
          | '[' -> continue TLbrack
          | ']' -> continue TRbrack
          | '(' -> continue TLParen
          | ')' -> continue TRParen
          | ';' -> continue TSemi
          | ':' -> continue TColon
          | '.' -> continue TDot
          | '$' -> continue TDollar
          | '*' -> continue TStar
          | '+' ->
              if i + 1 < n && src.[i + 1] = '/' then continue ~len:2 TSumRed
              else continue TPlus
          | '&' ->
              if i + 1 < n && src.[i + 1] = '/' then continue ~len:2 TAllRed
              else continue TAmp
          | '|' -> continue TBar
          | '!' -> continue TBang
          | '>' ->
              if i + 1 < n && src.[i + 1] = '=' then continue ~len:2 TGe
              else continue TGt
          | '<' ->
              if i + 1 < n && src.[i + 1] = '>' then continue ~len:2 TNe
              else if i + 1 < n && src.[i + 1] = '=' then continue ~len:2 TLe
              else continue TLt
          | '=' ->
              if i + 1 < n && src.[i + 1] = '=' then
                fail ~l ~c:c0 "unexpected `==`; use single `=`"
              else continue TEq
          | '`' ->
              let rec name_end j =
                if j < n && is_ident_char src.[j] then name_end (j + 1)
                else j
              in
              let j = name_end (i + 1) in
              if j = i + 1 then
                fail ~l ~c:c0 "a backtick symbol needs a name after the backtick"
              else begin
                let name = String.sub src (i + 1) (j - i - 1) in
                push (TSym name) ~l ~c:c0 ~e:(c0 + (j - i));
                col := c0 + (j - i);
                loop j
              end
          | '1' | '0'
            when i + 1 < n && src.[i + 1] = 'b'
                 && (i + 2 >= n || not (is_ident_char src.[i + 2])) ->
              continue ~len:2 (TBool (ch = '1'))
          | '-' when i + 1 < n && src.[i + 1] >= '0' && src.[i + 1] <= '9'
            ->
              let rec digits j =
                if j < n && src.[j] >= '0' && src.[j] <= '9' then digits (j + 1)
                else j
              in
              let j = digits (i + 1) in
              let text = String.sub src i (j - i) in
              push (TInt (Z.of_string text)) ~l ~c:c0 ~e:(c0 + (j - i));
              col := c0 + (j - i);
              loop j
          | '0' .. '9' ->
              let rec digits j =
                if j < n && src.[j] >= '0' && src.[j] <= '9' then digits (j + 1)
                else j
              in
              let j = digits i in
              let text = String.sub src i (j - i) in
              (* k-style PubKeyHash literal: an exact [0] followed by [x] and
                 a hex digit lexes as one THash token. Anything else ([10xab],
                 a bare [0x], [0xzz]) keeps the old tokens, so every program
                 that lexed before lexes exactly as before unless it spells
                 0x<hex> (which never lexed to a value). *)
              let is_hex = function
                | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
                | _ -> false
              in
              if
                text = "0" && j + 1 < n && src.[j] = 'x' && is_hex src.[j + 1]
              then (
                let rec hexes k =
                  if k < n && is_hex src.[k] then hexes (k + 1) else k
                in
                let k = hexes (j + 1) in
                let hex = String.sub src (j + 1) (k - j - 1) in
                push (THash hex) ~l ~c:c0 ~e:(c0 + (k - i));
                col := c0 + (k - i);
                loop k)
              else (
                push (TInt (Z.of_string text)) ~l ~c:c0 ~e:(c0 + (j - i));
                col := c0 + (j - i);
                loop j)
          | '"' ->
              let buffer = Buffer.create 16 in
              let rec string_loop j =
                if j >= n then fail ~l ~c:c0 "unterminated string literal"
                else
                  match src.[j] with
                  | '"' ->
                      let text = Buffer.contents buffer in
                      push (TStr text) ~l ~c:c0 ~e:(c0 + (j + 1 - i));
                      col := c0 + (j + 1 - i);
                      loop (j + 1)
                  | '\\' when j + 1 < n -> (
                      match src.[j + 1] with
                      | ('"' | '\\') as escaped ->
                          Buffer.add_char buffer escaped;
                          string_loop (j + 2)
                      | _ ->
                          fail ~l ~c:(c0 + (j - i))
                            "only \\\" and \\\\ escapes are supported")
                  | other ->
                      Buffer.add_char buffer other;
                      string_loop (j + 1)
              in
              string_loop (i + 1)
          | ch when is_ident_start ch ->
              let rec name_end j =
                if j < n && is_ident_char src.[j] then name_end (j + 1)
                else j
              in
              let j = name_end (i + 1) in
              let text = String.sub src i (j - i) in
              (match token_of_keyword text with
               | Some kw ->
                   push kw ~l ~c:c0 ~e:(c0 + (j - i));
                   col := c0 + (j - i);
                   loop j
               | None ->
                   push (TIdent text) ~l ~c:c0 ~e:(c0 + (j - i));
                   col := c0 + (j - i);
                   loop j)
          | other ->
              fail ~l ~c:c0
                (Printf.sprintf "unexpected character %C on the locked surface"
                   other)
      end
  in
  match loop 0 with
  | Error _ as error -> error
  | Ok () -> Ok (List.rev !tokens)


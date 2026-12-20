(** SPADA lexer: case-insensitive Ada keywords (original casing kept for
    identifiers), [--] comments, underscored and based ([16#...#])
    numeric literals. [==]/[!=] get friendly refusal diagnostics. *)
open Spada_ast

type kind =
  | Ident of string
  | Kw of string
  | Int of Z.t
  | Str of string
  | Sym of string
  | Tick
  | Eof

type token = { kind : kind; span : span }

let keywords =
  [ "package"; "body"; "is"; "end"; "type"; "subtype"; "range"; "record";
    "null"; "case"; "when"; "others"; "for"; "use"; "function"; "procedure";
    "return"; "if"; "then"; "elsif"; "else"; "loop"; "in"; "out";
    "constant"; "variable"; "with"; "all"; "some"; "of"; "not"; "and"; "or";
    "xor"; "mod"; "rem"; "abs"; "reverse"; "pragma"; "new"; "array";
    "delta"; "digits"; "begin" ]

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
    { Cabol_backend.Diagnostic.filename = path; line_start = l; col_start = c;
      line_end = !line; col_end = !col }
  in
  let fail_at l c code msg = raise (Refuse (code, location l c, msg)) in
  let rec spaces () =
    match peek 0, peek 1 with
    | Some (' ' | '\t' | '\r' | '\n'), _ -> advance (); spaces ()
    | Some '-', Some '-' ->
        while !pos < len && source.[!pos] <> '\n' do advance () done;
        spaces ()
    | _ -> ()
  in
  let quoted l c =
    advance ();
    let b = Buffer.create 32 in
    let rec body () =
      match peek 0 with
      | None -> fail_at l c "SPADA-E-LEX" "unterminated string literal"
      | Some '"' ->
          advance ();
          if peek 0 = Some '"' then (advance (); Buffer.add_char b '"'; body ())
          else Buffer.contents b
      | Some ch -> Buffer.add_char b ch; advance (); body ()
    in
    body ()
  in
  let is_first = function 'a'..'z' | 'A'..'Z' | '_' -> true | _ -> false in
  let is_rest = function 'a'..'z' | 'A'..'Z' | '_' | '0'..'9' -> true | _ -> false in
  let is_digit = function '0'..'9' -> true | _ -> false in
  let number l c =
    let start = !pos in
    let rec take_digits () =
      match peek 0 with
      | Some ch when is_digit ch || ch = '_' -> advance (); take_digits ()
      | _ -> ()
    in
    take_digits ();
    match peek 0 with
    | Some '#' ->
        let base_s =
          String.sub source start (!pos - start) |> String.split_on_char '_'
          |> String.concat ""
        in
        let base = try Z.of_string base_s with _ -> fail_at l c "SPADA-E-LEX" "invalid literal base" in
        advance ();
        let hstart = !pos in
        let rec hexdig () =
          match peek 0 with
          | Some ch when is_digit ch || ('a' <= ch && ch <= 'f') || ('A' <= ch && ch <= 'F') || ch = '_' ->
              advance (); hexdig ()
          | _ -> ()
        in
        hexdig ();
        (match peek 0 with
         | Some '#' -> advance ()
         | _ -> fail_at l c "SPADA-E-LEX" "based literal must end with #");
        let digits =
          String.sub source hstart (!pos - 1 - hstart) |> String.split_on_char '_' |> String.concat ""
        in
        let bi = if Z.compare base Z.zero <= 0 || Z.compare base (Z.of_string "36") > 0 then
          fail_at l c "SPADA-E-LEX" "based literal base out of range" else base in
        (try Z.of_string_base (Z.to_int bi) ("+" ^ digits)
         with _ -> fail_at l c "SPADA-E-LEX" "invalid based literal")
    | _ ->
        let s =
          String.sub source start (!pos - start) |> String.split_on_char '_' |> String.concat ""
        in
        (try Z.of_string s with _ -> fail_at l c "SPADA-E-LEX" "invalid numeric literal")
  in
  let rec loop acc =
    spaces ();
    let l = !line and c = !col in
    let finish k = loop ({ kind = k; span = location l c } :: acc) in
    match peek 0, peek 1 with
    | None, _ -> List.rev ({ kind = Eof; span = location l c } :: acc)
    | Some '=', Some '=' ->
        fail_at l c "SPADA-E-EQEQ"
          "SPADA does not use ==; write = for Ada equality (use /= for inequality)"
    | Some '!', Some '=' ->
        fail_at l c "SPADA-E-BANGEQ"
          "SPADA does not use !=; write /= for Ada inequality"
    | Some ch, _ when is_first ch ->
        let start = !pos in
        while !pos + 0 < len && is_rest source.[!pos] do advance () done;
        let text = String.sub source start (!pos - start) in
        let lw = lower text in
        if lw = "while" then
          fail_at l c "SPADA-E-WHILE"
            "while loops are refused in SPADA; use a bounded for loop (for I in Lo .. Hi loop ... end loop;)"
        else if lw = "goto" then
          fail_at l c "SPADA-E-GOTO"
            "goto statements are refused in SPADA; use structured if/case/for control flow"
        else if List.mem lw keywords then finish (Kw lw)
        else finish (Ident text)
    | Some ch, _ when is_digit ch -> finish (Int (number l c))
    | Some '"', _ -> finish (Str (quoted l c))
    | Some '\'', _ -> advance (); finish Tick
    | Some ':', Some '=' -> advance (); advance (); finish (Sym ":=")
    | Some '=', Some '>' -> advance (); advance (); finish (Sym "=>")
    | Some '/', Some '=' -> advance (); advance (); finish (Sym "/=")
    | Some '*', Some '*' -> advance (); advance (); finish (Sym "**")
    | Some '.', Some '.' -> advance (); advance (); finish (Sym "..")
    | Some '<', Some '=' -> advance (); advance (); finish (Sym "<=")
    | Some '>', Some '=' -> advance (); advance (); finish (Sym ">=")
    | Some ('(' | ')' | ',' | ';' | ':' | '.' | '+' | '-' | '*' | '/' | '=' | '<' | '>' | '&' | '|'), _ ->
        let s = String.make 1 (Option.get (peek 0)) in
        advance (); finish (Sym s)
    | Some ch, _ ->
        fail_at l c "SPADA-E-LEX" (Printf.sprintf "unexpected character %C" ch)
  in
  loop []

(** Obj-uplC lexer: 1-based lines, 0-based columns. *)
open Obj_uplc_ast

type kind =
  | Ident of string
  | Int of Z.t
  | Hex of string
  | Str of string
  | Sym of string
  | Eof

type token = { kind : kind; span : span }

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
  let is_alpha c =
    (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || c = '_'
  in
  let is_alnum c =
    is_alpha c || (c >= '0' && c <= '9')
  in
  let is_digit c = c >= '0' && c <= '9' in
  let is_hex c =
    is_digit c || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
  in
  let two_char = [ "=="; "!="; "<="; ">="; "&&"; "||" ] in
  let rec loop acc =
    match peek 0 with
    | None ->
        let sp = location !line !col in
        List.rev ({ kind = Eof; span = sp } :: acc)
    | Some (' ' | '\t' | '\r' | '\n') -> advance (); loop acc
    | Some '/' when peek 1 = Some '/' ->
        while !pos < len && source.[!pos] <> '\n' do
          advance ()
        done;
        loop acc
    | Some '/' when peek 1 = Some '*' ->
        advance (); advance ();
        let rec body () =
          match peek 0, peek 1 with
          | Some '*', Some '/' -> advance (); advance ()
          | Some _, _ -> advance (); body ()
          | None, _ ->
              fail_at !line !col "OU-E-LEX" "unterminated block comment"
        in
        body (); loop acc
    | Some c when is_alpha c ->
        let l1 = !line and c1 = !col in
        let buf = Buffer.create 16 in
        let cont = ref true in
        while !cont do
          match peek 0 with
          | Some ch when is_alnum ch -> Buffer.add_char buf ch; advance ()
          | _ -> cont := false
        done;
        let sp = location l1 c1 in
        loop ({ kind = Ident (Buffer.contents buf); span = sp } :: acc)
    | Some c when is_digit c ->
        let l1 = !line and c1 = !col in
        let sp_of () = location l1 c1 in
        if c = '0' && peek 1 = Some 'x' then begin
          advance (); advance ();
          let buf = Buffer.create 16 in
          let cont = (!pos < len && is_hex source.[!pos]) in
          while !pos < len && is_hex source.[!pos] do
            Buffer.add_char buf source.[!pos]; advance ()
          done;
          if not cont then
            fail_at l1 c1 "OU-E-LEX" "hex literal needs at least one digit after 0x";
          (* hex int vs bytes decided by length parity at lowering;
             keep a leading marker so odd-length hex stays an int *)
          let digits = Buffer.contents buf in
          loop ({ kind = Hex digits; span = sp_of () } :: acc)
        end else begin
          let buf = Buffer.create 16 in
          while !pos < len && (is_digit source.[!pos] || source.[!pos] = '_')
          do
            if source.[!pos] <> '_' then Buffer.add_char buf source.[!pos];
            advance ()
          done;
          let text = Buffer.contents buf in
          (try
             let z = Z.of_string text in
             loop ({ kind = Int z; span = sp_of () } :: acc)
           with _ -> fail_at l1 c1 "OU-E-LEX" ("bad integer literal " ^ text))
        end
    | Some '"' ->
        let l1 = !line and c1 = !col in
        advance ();
        let buf = Buffer.create 32 in
        let rec body () =
          match peek 0 with
          | None -> fail_at l1 c1 "OU-E-LEX" "unterminated string literal"
          | Some '"' -> advance ()
          | Some '\\' -> (
              advance ();
              match peek 0 with
              | None -> fail_at l1 c1 "OU-E-LEX" "unterminated escape in string"
              | Some 'n' -> Buffer.add_char buf '\n'; advance (); body ()
              | Some 't' -> Buffer.add_char buf '\t'; advance (); body ()
              | Some 'r' -> Buffer.add_char buf '\r'; advance (); body ()
              | Some '\\' -> Buffer.add_char buf '\\'; advance (); body ()
              | Some '"' -> Buffer.add_char buf '"'; advance (); body ()
              | Some '0' -> Buffer.add_char buf '\000'; advance (); body ()
              | Some ch -> Buffer.add_char buf ch; advance (); body ())
          | Some ch -> Buffer.add_char buf ch; advance (); body ()
        in
        body ();
        let sp = location l1 c1 in
        loop ({ kind = Str (Buffer.contents buf); span = sp } :: acc)
    | Some c ->
        let l1 = !line and c1 = !col in
        let sp = location l1 c1 in
        let s2 =
          match peek 1 with
          | Some c2 ->
              let s = Bytes.make 2 c in
              Bytes.set s 1 c2; Bytes.to_string s
          | None -> String.make 1 c
        in
        if List.mem s2 two_char then begin
          advance (); advance ();
          loop ({ kind = Sym s2; span = location l1 c1 } :: acc)
        end else if
          List.mem c
            [ '('; ')'; '{'; '}'; '['; ']'; ';'; ','; ':'; '.'; '='
            ; '<'; '>'; '!'; '+'; '-'; '*'; '/'; '%'; '@'; '?'; '#' ]
        then begin
          advance ();
          loop ({ kind = Sym (String.make 1 c); span = sp } :: acc)
        end else fail_at l1 c1 "OU-E-LEX"
                 (Printf.sprintf "unexpected character %S" (String.make 1 c))
  in
  loop []

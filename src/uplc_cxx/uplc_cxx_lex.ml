[@@@warning "-26-27-32"]
(* Lexer + minimal freestanding preprocessor for uplC++.
   System headers (<cstdint>, <new>, ...) are recognised and skipped
   (the parser predeclares their names); quoted headers and headers
   found in -I dirs (including the shipped freestanding include dir)
   are inlined.  With [--cpp], clang++ -E output (linemarkers) is
   consumed directly.  Object- and function-like macros are expanded
   at token level; conditional directives handle the common idioms. *)
open Uplc_cxx_ast
module D = Cabol_backend.Diagnostic

exception Error of D.t

let fail code at message =
  raise (Error (D.error ~code ~message ~primary:at ~origin:D.Parser ~language_id:"uplcxx" ()))

type kind =
  | Id of string
  | Integer of Z.t * string
  | FloatTok of string
  | Str of string
  | CharTok of int
  | Symbol of string
  | Eof_tok

type token = { kind : kind; at : loc }

let mk_loc filename line col : loc =
  { D.filename; line_start = line; line_end = line; col_start = col; col_end = col }

type line_src = { text : string; file : string; lno : int }

let known_system_headers =
  [ "cstdint"; "cstddef"; "cstring"; "cassert"; "new"; "algorithm"; "utility";
    "limits"; "type_traits"; "cstdarg"; "cctype"; "cmath"; "cstdlib"; "cstdio";
    "stdint.h"; "stddef.h"; "stdbool.h"; "string.h"; "stdlib.h"; "stdio.h";
    "limits.h"; "climits"; "inttypes.h"; "stdarg.h"; "ctype.h"; "math.h";
    "assert.h"; "float.h"; "iso646.h"; "wchar.h" ]

let file_exists p = try Sys.file_exists p with _ -> false

let read_file_lines path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
    let rec go acc n =
      match In_channel.input_line ic with
      | None -> List.rev acc
      | Some l -> go ({ text = l; file = path; lno = n } :: acc) (n + 1) in
    go [] 1)

type prep_state = {
  include_dirs : string list;
  mutable defines_obj : (string * string) list;
  mutable defines_fn : (string * string list * string) list;
  mutable pragma_once : (string, unit) Hashtbl.t;
  mutable included_once : (string, unit) Hashtbl.t;
}

let trim = String.trim

let starts_with s p = String.starts_with ~prefix:p s

let eval_cond (st : prep_state) (expr : string) : bool =
  let is_def name = List.mem_assoc name st.defines_obj || name = "__UPLCXX__" || name = "__UPLC_V2__" || name = "__cplusplus" || name = "__GNUC__" in
  let s = ref (trim expr) in
  let subst_defined () =
    let changed = ref true in
    while !changed do
      changed := false;
      (* defined(X) and defined X *)
      let walk_mac f txt =
        let out = Buffer.create 32 in let i = ref 0 and n = String.length txt in
        let did = ref false in
        while !i < n do
          (match f txt !i with
           | Some (v, ni) -> Buffer.add_string out v; i := ni; did := true
           | None -> Buffer.add_char out txt.[!i]; incr i)
        done;
        (Buffer.contents out, !did) in
      let f1 txt i =
        let rest = String.sub txt i (String.length txt - i) in
        if starts_with rest "defined" then begin
          let j = ref 7 in
          while !j < String.length rest && rest.[!j] = ' ' do incr j done;
          let paren = !j < String.length rest && rest.[!j] = '(' in
          if paren then incr j;
          while !j < String.length rest && rest.[!j] = ' ' do incr j done;
          let k = ref !j in
          while !k < String.length rest && (rest.[!k] = '_' || (rest.[!k] >= 'a' && rest.[!k] <= 'z') || (rest.[!k] >= 'A' && rest.[!k] <= 'Z') || (rest.[!k] >= '0' && rest.[!k] <= '9')) do incr k done;
          let name = String.sub rest !j (!k - !j) in
          let e = ref !k in
          while !e < String.length rest && rest.[!e] = ' ' do incr e done;
          if paren && !e < String.length rest && rest.[!e] = ')' then incr e;
          if name <> "" then Some ((if is_def name then "1" else "0"), i + !e) else None
        end else None in
      let (t1, d1) = walk_mac f1 !s in s := t1; if d1 then changed := true;
      ignore (walk_mac)
    done in
  subst_defined ();
  (* identifiers -> object define values or 1/0 by definedness-ish *)
  let txt = !s in
  let out = Buffer.create (String.length txt) in
  let i = ref 0 and n = String.length txt in
  while !i < n do
    let c = txt.[!i] in
    if (c = '_' || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')) then begin
      let j = ref !i in
      while !j < n && (txt.[!j] = '_' || (txt.[!j] >= 'a' && txt.[!j] <= 'z') || (txt.[!j] >= 'A' && txt.[!j] <= 'Z') || (txt.[!j] >= '0' && txt.[!j] <= '9')) do incr j done;
      let name = String.sub txt !i (!j - !i) in
      (match List.assoc_opt name st.defines_obj with
       | Some v -> Buffer.add_string out ("(" ^ v ^ ")")
       | None -> Buffer.add_string out "0");
      i := !j
    end else begin Buffer.add_char out c; incr i end
  done;
  let cleaned = Buffer.contents out in
  (* tiny evaluator via OCaml: translate && || ! == != to values *)
  let tokens = String.split_on_char ' ' (String.concat " " (List.map (fun ch ->
    if List.mem ch ['&'; '|'; '!'; '='; '<'; '>'; '('; ')'] then String.make 1 ch ^ " " ^ String.make 1 ch else String.make 1 ch) (List.of_seq (String.to_seq cleaned)))) |> List.filter (fun t -> trim t <> "") in
  let rec parse_or ts =
    let v, ts = parse_and ts in
    let rec loop v ts = match ts with "|" :: "|" :: r -> let v2, r = parse_and r in loop (v || v2) r | _ -> (v, ts) in
    loop v ts
  and parse_and ts =
    let v, ts = parse_cmp ts in
    let rec loop v ts = match ts with "&" :: "&" :: r -> let v2, r = parse_cmp r in loop (v && v2) r | _ -> (v, ts) in
    loop v ts
  and parse_cmp ts =
    let v, ts = parse_un ts in
    match ts with
    | "=" :: "=" :: r -> let v2, r = parse_un r in (v && v2, r) (* equality on booleans suffices for defined() idioms *)
    | "!" :: "=" :: r -> let v2, r = parse_un r in (v <> v2, r)
    | _ -> (v, ts)
  and parse_un ts =
    match ts with
    | "!" :: r -> let v, r = parse_un r in (not v, r)
    | "(" :: r -> let v, r = parse_or r in (v, match r with ")" :: r -> r | _ -> r)
    | t :: r -> (match int_of_string_opt t with Some n -> (n <> 0, r) | None -> (false, r))
    | [] -> (false, []) in
  fst (parse_or tokens) || cleaned = "1"

let resolve_include st ~quoted current_file name =
  let dirs =
    if quoted then Filename.dirname current_file :: st.include_dirs else st.include_dirs in
  let rec try_dirs = function
    | [] -> None
    | d :: r ->
        let p = if d = "" then name else Filename.concat d name in
        if file_exists p then Some p else try_dirs r in
  try_dirs dirs

let rec process_lines st ~current_file lines depth =
  if depth > 64 then fail "UPLCXX-E3001" (mk_loc current_file 1 1) "Include nesting too deep";
  let out = ref [] in
  let cond_stack : bool list ref = ref [] in
  let active () = match !cond_stack with [] -> true | b :: _ -> b in
  let push_cond v = cond_stack := v :: !cond_stack in
  let flip () = match !cond_stack with b :: r -> cond_stack := (not b) :: r | [] -> () in
  List.iter (fun (ln : line_src) ->
    let text = ln.text in
    let t = trim text in
    let at = mk_loc ln.file ln.lno 1 in
    if starts_with t "#" then begin
      let rest = trim (String.sub t 1 (String.length t - 1)) in
      let word = let i = ref 0 in while !i < String.length rest && rest.[!i] <> ' ' && rest.[!i] <> '\t' do incr i done; String.sub rest 0 !i in
      let arg = trim (String.sub rest (String.length word) (String.length rest - String.length word)) in
      let parent_active = match !cond_stack with _ :: p :: _ -> p | _ :: [] -> true | [] -> true in
      (match word with
       | "ifdef" | "ifndef" ->
           let name = trim arg in
           let def = List.mem_assoc name st.defines_obj || name = "__UPLCXX__" || name = "__UPLC_V2__" || name = "__cplusplus" in
           let v = (if word = "ifdef" then def else not def) && parent_active in
           push_cond v
       | "if" ->
           let v = parent_active && eval_cond st arg in push_cond v
       | "elif" ->
           let cur = match !cond_stack with b :: _ -> b | [] -> false in
           ignore cur;
           (match !cond_stack with
            | b :: r ->
                let was = match r with p :: _ -> p | [] -> true in
                cond_stack := ((not b) && was && eval_cond st arg) :: r
            | [] -> ())
       | "else" -> if parent_active || true then flip ()
       | "endif" -> (match !cond_stack with _ :: r -> cond_stack := r | [] -> ())
       | "define" when active () ->
           let i = ref 0 in while !i < String.length arg && arg.[!i] <> ' ' && arg.[!i] <> '\t' && arg.[!i] <> '(' do incr i done;
           let name = String.sub arg 0 !i in
           if !i < String.length arg && arg.[!i] = '(' then begin
             let close = String.index_opt arg ')' in
             (match close with
              | Some ci ->
                  let params = String.split_on_char ',' (String.sub arg (!i + 1) (ci - !i - 1)) |> List.map trim |> List.filter ((<>) "") in
                  let body = trim (String.sub arg (ci + 1) (String.length arg - ci - 1)) in
                  st.defines_fn <- (name, params, body) :: List.filter (fun (n, _, _) -> n <> name) st.defines_fn
              | None -> ())
           end else begin
             let body = trim (String.sub arg !i (String.length arg - !i)) in
             st.defines_obj <- (name, body) :: List.remove_assoc name st.defines_obj
           end
       | "undef" when active () ->
           st.defines_obj <- List.remove_assoc (trim arg) st.defines_obj;
           st.defines_fn <- List.filter (fun (n, _, _) -> n <> trim arg) st.defines_fn
       | "include" when active () ->
           let inc_name, quoted =
             if starts_with arg "\"" then begin
               let e = String.index_from arg 1 '"' in (String.sub arg 1 (e - 1), true)
             end else if starts_with arg "<" then begin
               let e = String.index arg '>' in (String.sub arg 1 (e - 1), false)
             end else (arg, true) in
           (match resolve_include st ~quoted ln.file inc_name with
            | Some path ->
                let canon = path in
                if not (Hashtbl.mem st.pragma_once canon) then begin
                  Hashtbl.replace st.included_once canon ();
                  let sub = process_lines st ~current_file:path (read_file_lines path) (depth + 1) in
                  out := List.rev_append sub !out;
                  (* pragma-once files are registered during their processing;
                     the check above already ran before processing, record after *)
                  ()
                end
            | None ->
                if quoted then fail "UPLCXX-E3004" at ("include file not found: " ^ inc_name)
                else if List.mem inc_name known_system_headers then ()
                else ()
                (* unknown system header: skipped; predeclared names cover the freestanding surface *))
       | "pragma" when active () ->
           if starts_with arg "once" then Hashtbl.replace st.pragma_once ln.file ();
           ()
       | "error" when active () -> fail "UPLCXX-E3005" at ("#error " ^ arg)
       | _ when word <> "" && (word.[0] >= '0' && word.[0] <= '9') ->
           (* clang linemarker: "# 12 \"file\" flags" *)
           fully_apply_linemarker ln arg
       | _ -> ())
    end else if active () then out := ln :: !out
  ) lines;
  List.rev !out

and fully_apply_linemarker _ln _arg = ()
  (* handled in lex_lines via per-line file overrides embedded in [text] lines
     produced by the --cpp path; see lex function *)

let lex_lines (lines : line_src list) =
  let tokens = ref [] in
  let emit kind file lno col = tokens := { kind; at = mk_loc file lno col } :: !tokens in
  let cur_file = ref "" and cur_line = ref 1 in
  let hexv = function '0'..'9' as c -> Char.code c - 48 | 'a'..'f' as c -> Char.code c - 87 | 'A'..'F' as c -> Char.code c - 55 | _ -> -1 in
  let symbols = ["<<="; ">>="; "..."; "->*"; ".*"; "++"; "--"; "=="; "!="; "<="; ">="; "&&"; "||"; "->"; "::"; "<<"; ">>"; "+="; "-="; "*="; "/="; "%="; "&="; "|="; "^="; "[["; "]]"] in
  List.iter (fun (ln : line_src) ->
    let text = ln.text in
    let t = trim text in
    if starts_with t "#" && not (starts_with t "# " || (String.length t > 1 && t.[1] >= '0' && t.[1] <= '9')) then begin
      (* [#pragma ...] and any other directive surviving --cpp
         preprocessing: skipped cleanly (pack semantics are ignored,
         matching the wrapper behaviour); the line still advances the
         linemarker line counter by one. *)
      cur_line := !cur_line + 1
    end else if starts_with t "# " || starts_with t "#" && String.length t > 1 && t.[1] >= '0' && t.[1] <= '9' then begin
      (* linemarker *)
      let rest = trim t in
      let rest = if starts_with rest "# " then trim (String.sub rest 2 (String.length rest - 2)) else trim (String.sub rest 1 (String.length rest - 1)) in
      (match String.split_on_char ' ' rest with
       | num :: quoted :: _ ->
           (match int_of_string_opt num with Some n -> cur_line := n | None -> ());
           let q = trim quoted in
           if String.length q >= 2 then cur_file := String.sub q 1 (String.length q - 2)
       | _ -> ());
      if !cur_file = "" then cur_file := ln.file;
      cur_line := !cur_line
    end else begin
      let file = if !cur_file <> "" then !cur_file else ln.file in
      let lno = if !cur_file <> "" then !cur_line else ln.lno in
      let n = String.length text in
      let i = ref 0 in
      let at col = mk_loc file lno col in
      let fail_here msg = fail "UPLCXX-E3001" (at (!i + 1)) msg in
      while !i < n do
        let c = text.[!i] in
        if c = ' ' || c = '\t' || c = '\r' then incr i
        else if starts_with (String.sub text !i (n - !i)) "//" then i := n
        else if starts_with (String.sub text !i (n - !i)) "/*" then begin
          let depth = ref 1 in i := !i + 2;
          while !depth > 0 && !i < n do
            if starts_with (String.sub text !i (n - !i)) "/*" then begin depth := !depth + 1; i := !i + 2 end
            else if starts_with (String.sub text !i (n - !i)) "*/" then begin depth := !depth - 1; i := !i + 2 end
            else incr i
          done
        end
        else if (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_' || c = '$' then begin
          let j = ref (!i + 1) in
          while !j < n && (text.[!j] = '_' || text.[!j] = '$' || (text.[!j] >= 'a' && text.[!j] <= 'z') || (text.[!j] >= 'A' && text.[!j] <= 'Z') || (text.[!j] >= '0' && text.[!j] <= '9')) do incr j done;
          let word = String.sub text !i (!j - !i) in
          (* raw string R"delim(...)delim" *)
          if word = "R" && !j < n && text.[!j] = '"' then begin
            let dstart = !j + 1 in
            let openp = String.index_from text dstart '(' in
            let delim = String.sub text dstart (openp - dstart) in
            let close_pat = ")" ^ delim ^ "\"" in
            let close_idx = String.index_from text (openp + 1) ')' in
            ignore close_idx;
            let pat_len = String.length close_pat in
            let rec find k =
              if k + pat_len > n then n else if String.sub text k pat_len = close_pat then k else find (k + 1) in
            let k = find (openp + 1) in
            let content = String.sub text (openp + 1) (k - openp - 1) in
            let esc = Buffer.create (String.length content) in
            String.iter (fun ch -> if ch = '"' then Buffer.add_string esc "\\\"" else if ch = '\\' then Buffer.add_string esc "\\\\" else Buffer.add_char esc ch) content;
            emit (Str (Buffer.contents esc)) file lno (!i + 1);
            i := k + pat_len
          end else begin
            emit (Id word) file lno (!i + 1); i := !j
          end
        end else if (c >= '0' && c <= '9') || (c = '.' && !i + 1 < n && text.[!i + 1] >= '0' && text.[!i + 1] <= '9') then begin
          let j = ref !i in
          let is_hex = !i + 1 < n && c = '0' && (text.[!i + 1] = 'x' || text.[!i + 1] = 'X') in
          if is_hex then begin
            j := !i + 2;
            while !j < n && (hexv text.[!j] >= 0 || text.[!j] = '.') do incr j done;
            if !j < n && (text.[!j] = 'p' || text.[!j] = 'P') then begin
              incr j;
              if !j < n && (text.[!j] = '-' || text.[!j] = '+') then incr j;
              while !j < n && text.[!j] >= '0' && text.[!j] <= '9' do incr j done;
              while !j < n && List.mem text.[!j] ['f'; 'F'; 'l'; 'L'] do incr j done;
              let raw = String.sub text !i (!j - !i) in
              emit (FloatTok raw) file lno (!i + 1); i := !j
            end else begin
              while !j < n && List.mem text.[!j] ['u'; 'U'; 'l'; 'L'] do incr j done;
              let raw = String.sub text !i (!j - !i) in
              let last = ref (String.length raw) in
              while !last > 0 && List.mem raw.[!last - 1] ['u'; 'U'; 'l'; 'L'] do decr last done;
              let digits = String.sub raw 2 (!last - 2) in
              let z = ref Z.zero in
              String.iter (fun ch -> z := Z.add (Z.mul !z (Z.of_int 16)) (Z.of_int (hexv ch))) digits;
              emit (Integer (!z, raw)) file lno (!i + 1); i := !j
            end
          end else begin
            while !j < n && ((text.[!j] >= '0' && text.[!j] <= '9') || text.[!j] = '.' || text.[!j] = 'e' || text.[!j] = 'E' || ((text.[!j] = '-' || text.[!j] = '+') && !j > !i && (text.[!j - 1] = 'e' || text.[!j - 1] = 'E'))) do incr j done;
            let raw0 = String.sub text !i (!j - !i) in
            if String.contains raw0 '.' || String.contains raw0 'e' || String.contains raw0 'E' then begin
              while !j < n && List.mem text.[!j] ['f'; 'F'; 'l'; 'L'] do incr j done;
              let raw = String.sub text !i (!j - !i) in
              emit (FloatTok raw) file lno (!i + 1); i := !j
            end else if starts_with raw0 "0b" || starts_with raw0 "0B" then begin
              while !j < n && List.mem text.[!j] ['u'; 'U'; 'l'; 'L'] do incr j done;
              let raw = String.sub text !i (!j - !i) in
              let last = ref (String.length raw) in
              while !last > 0 && List.mem raw.[!last - 1] ['u'; 'U'; 'l'; 'L'] do decr last done;
              let digits = String.sub raw 2 (!last - 2) in
              let z = ref Z.zero in String.iter (fun ch -> z := Z.add (Z.mul !z (Z.of_int 2)) (Z.of_int (Char.code ch - 48))) digits;
              emit (Integer (!z, raw)) file lno (!i + 1); i := !j
            end else begin
              while !j < n && List.mem text.[!j] ['u'; 'U'; 'l'; 'L'] do incr j done;
              let raw = String.sub text !i (!j - !i) in
              let last = ref (String.length raw) in
              while !last > 0 && List.mem raw.[!last - 1] ['u'; 'U'; 'l'; 'L'] do decr last done;
              let digits = String.sub raw 0 !last in
              let radix = if String.length digits > 1 && digits.[0] = '0' then 8 else 10 in
              let digs = if radix = 8 then String.sub digits 1 (String.length digits - 1) else digits in
              let z = ref Z.zero in
              String.iter (fun ch -> z := Z.add (Z.mul !z (Z.of_int radix)) (Z.of_int (hexv ch))) digs;
              emit (Integer (!z, raw)) file lno (!i + 1); i := !j
            end
          end
        end else if c = '"' || c = '\'' then begin
          let quote = c in let start = !i in incr i;
          let buf = Buffer.create 32 in
          let closed = ref false in
          while !i < n && not !closed do
            let ch = text.[!i] in
            if ch = quote then begin closed := true; incr i end
            else if ch = '\\' && !i + 1 < n then begin
              Buffer.add_char buf ch; Buffer.add_char buf text.[!i + 1]; i := !i + 2
            end else begin Buffer.add_char buf ch; incr i end
          done;
          if not !closed then fail_here "Unterminated literal";
          let content = Buffer.contents buf in
          if quote = '\'' then begin
            (* decode char literal value *)
            let v =
              if String.length content = 1 then Char.code content.[0]
              else if String.length content >= 2 && content.[0] = '\\' then begin
                match content.[1] with
                | 'n' -> 10 | 't' -> 9 | 'r' -> 13 | '0' -> 0 | '\\' -> 92 | '\'' -> 39 | '"' -> 34 | 'a' -> 7 | 'b' -> 8 | 'f' -> 12 | 'v' -> 11
                | 'x' -> let h = String.sub content 2 (String.length content - 2) in (try int_of_string ("0x" ^ h) with _ -> 0)
                | d when d >= '0' && d <= '7' -> (try int_of_string ("0o" ^ String.sub content 1 (String.length content - 1)) with _ -> 0)
                | other -> Char.code other
              end else 0 in
            emit (CharTok v) file lno (start + 1)
          end else emit (Str content) file lno (start + 1)
        end else begin
          let rest = String.sub text !i (n - !i) in
          (match List.find_opt (fun sym -> starts_with rest sym) symbols with
           | Some sym -> emit (Symbol sym) file lno (!i + 1); i := !i + String.length sym
           | None ->
               if String.contains "{}()[];,.?:+-*/%&|^~!<>=@#\\" text.[!i] then begin
                 emit (Symbol (String.make 1 text.[!i])) file lno (!i + 1); incr i
               end else fail_here (Printf.sprintf "Unexpected character %C" text.[!i]))
        end
      done;
      cur_line := !cur_line + 1
    end
  ) lines;
  let eof = { kind = Eof_tok; at = mk_loc (if !cur_file <> "" then !cur_file else "") !cur_line 1 } in
  Array.of_list (List.rev (eof :: !tokens))

let expand_macros (st : prep_state) (toks : token array) : token array =
  let rec expand_list depth toks =
    if depth > 64 then toks else
    let out = ref [] in
    let i = ref 0 in
    let changed = ref false in
    while !i < Array.length toks do
      let t = toks.(!i) in
      match t.kind with
      | Id name ->
          (match List.assoc_opt name st.defines_obj with
           | Some body when not (starts_with (trim body) "(") || true ->
               let body_toks = lex_lines [{ text = body; file = t.at.filename; lno = t.at.line_start }] in
               let body_toks = Array.sub body_toks 0 (Array.length body_toks - 1) in
               List.iter (fun bt -> out := { bt with at = t.at } :: !out) (List.rev (Array.to_list body_toks));
               changed := true; incr i
           | _ ->
               (match List.find_opt (fun (n, _, _) -> n = name) st.defines_fn with
                | Some (_, params, body) when !i + 1 < Array.length toks && (match toks.(!i + 1).kind with Symbol "(" -> true | _ -> false) ->
                    let args = ref [] in let depth_p = ref 0 in let cur = ref [] in
                    i := !i + 2;
                    let done_args = ref false in
                    while !i < Array.length toks && not !done_args do
                      let at = toks.(!i) in
                      (match at.kind with
                       | Symbol "(" -> incr depth_p; cur := at :: !cur
                       | Symbol ")" -> if !depth_p = 0 then begin done_args := true end else begin decr depth_p; cur := at :: !cur end
                       | Symbol "," when !depth_p = 0 -> args := List.rev !cur :: !args; cur := []
                       | _ -> cur := at :: !cur);
                      incr i
                    done;
                    args := List.rev !cur :: !args;
                    let argmap = List.combine params (List.rev !args) in
                    let body_toks = lex_lines [{ text = body; file = t.at.filename; lno = t.at.line_start }] in
                    let body_toks = Array.sub body_toks 0 (Array.length body_toks - 1) in
                    Array.iter (fun bt ->
                      (match bt.kind with
                       | Id pname ->
                           (match List.assoc_opt pname argmap with
                            | Some atoks -> List.iter (fun x -> out := { x with at = t.at } :: !out) (List.rev atoks); changed := true
                            | None -> out := { bt with at = t.at } :: !out)
                       | _ -> out := { bt with at = t.at } :: !out)) body_toks;
                    changed := true
                | _ -> out := t :: !out; incr i))
      | _ -> out := t :: !out; incr i
    done;
    let result = Array.of_list (List.rev !out) in
    if !changed then expand_list (depth + 1) result else result in
  expand_list 0 toks

let lex_source ~filename ~include_dirs ~cpp ?(defines = []) source : token array =
  let extra_defines =
    List.map (fun d ->
      match String.split_on_char '=' d with
      | [] -> (d, "1")
      | [ name ] -> (name, "1")
      | name :: rest -> (name, String.concat "=" rest)) defines in
  let st = { include_dirs; defines_obj = extra_defines @ [ "__UPLCXX__", "1"; "__UPLC_V2__", "1"; "__cplusplus", "201703L" ];
             defines_fn = []; pragma_once = Hashtbl.create 16; included_once = Hashtbl.create 16 } in
  let src_lines = String.split_on_char '\n' source |> List.mapi (fun i l -> { text = l; file = filename; lno = i + 1 }) in
  (* With --cpp the text is already preprocessed: only consume linemarkers
     (handled in lex_lines); still honour project-header-free input. *)
  let lines = if cpp then src_lines else process_lines st ~current_file:filename src_lines 0 in
  let toks = lex_lines lines in
  (* macro expansion only for the non---cpp route (clang -E already expanded) *)
  if cpp then toks else expand_macros st toks

let lex_string_for_macro filename body =
  lex_lines [{ text = body; file = filename; lno = 1 }]

(** AdaBasic lexer.

    Case-insensitive structured BASIC: [']/[REM] comments, [_] line
    continuation, ["..."] strings with [""] escapes, decimal integers.
    Identifiers keep their spelling; keywords are recognised by
    [Basic_ast.norm]. The paradigm guardrail (OPEN-WORLD-GOLDEN-SPEC §3) is
    enforced here, before parsing: VB.NET LINQ / SQL words ([FROM], [WHERE],
    [JOIN], [GROUP], [ORDER], [HAVING]), a bare [SELECT] (only [SELECT CASE]
    and [END SELECT] exist), and [GOTO]/[GOSUB] are refused with located
    diagnostics wherever they appear. *)

module D = Cabol_backend.Diagnostic

type tok =
  | Ident of string
  | Int of Z.t
  | Str of string
  | Sym of string  (** punctuation and operators *)
  | Newline
  | Eof

type token = { tok : tok; loc : D.loc }

let language_id = "adabasic"

let error ~code ~message loc =
  D.error ~code ~message ~primary:loc ~origin:D.Parser
    ~language_id ()

(** Words that exist only in LINQ/SQL dialects. *)
let linq_words = [ "from"; "where"; "join"; "group"; "order"; "having" ]

let jump_words = [ "goto"; "gosub" ]

let is_ident_start c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let is_ident_char c = is_ident_start c || (c >= '0' && c <= '9')
let is_digit c = c >= '0' && c <= '9'

let tokenize ~filename source : (token array, D.t list) result =
  let n = String.length source in
  let toks = ref [] in
  let errors = ref [] in
  let line = ref 1 in
  let line_start = ref 0 in
  let loc_at ?(len = 1) i =
    {
      D.filename;
      line_start = !line;
      line_end = !line;
      col_start = i - !line_start + 1;
      col_end = i - !line_start + 1 + len;
    }
  in
  let push tok loc = toks := { tok; loc } :: !toks in
  let newline i =
    push Newline (loc_at i);
    incr line;
    line_start := i + 1
  in
  let rec skip_to_eol i =
    if i >= n || source.[i] = '\n' then i else skip_to_eol (i + 1)
  in
  (* Is [_] at [i] a continuation (only blanks until EOL)? *)
  let continuation i =
    let rec go j =
      if j >= n || source.[j] = '\n' then true
      else if source.[j] = ' ' || source.[j] = '\t' || source.[j] = '\r' then
        go (j + 1)
      else if source.[j] = '\'' then true
      else false
    in
    go (i + 1)
  in
  let at_statement_start () =
    match !toks with [] -> true | { tok = Newline; _ } :: _ -> true | _ -> false
  in
  let rec go i =
    if i >= n then ()
    else
      match source.[i] with
      | ' ' | '\t' | '\r' -> go (i + 1)
      | '\n' ->
          newline i;
          go (i + 1)
      | '\'' -> go (skip_to_eol i)
      | '_' when continuation i ->
          let e = skip_to_eol i in
          if e < n then (
            incr line;
            line_start := e + 1;
            go (e + 1))
          else ()
      | '"' ->
          let b = Buffer.create 16 in
          let rec str j =
            if j >= n || source.[j] = '\n' then (
              errors :=
                error ~code:"ABAS-E2101" ~message:"unterminated string literal"
                  (loc_at i)
                :: !errors;
              j)
            else if source.[j] = '"' then
              if j + 1 < n && source.[j + 1] = '"' then (
                Buffer.add_char b '"';
                str (j + 2))
              else j + 1
            else (
              Buffer.add_char b source.[j];
              str (j + 1))
          in
          let j = str (i + 1) in
          push (Str (Buffer.contents b)) (loc_at ~len:(j - i) i);
          go j
      | c when is_digit c ->
          let j = ref i in
          while !j < n && is_digit source.[!j] do
            incr j
          done;
          push (Int (Z.of_string (String.sub source i (!j - i))))
            (loc_at ~len:(!j - i) i);
          go !j
      | c when is_ident_start c ->
          let j = ref i in
          while !j < n && is_ident_char source.[!j] do
            incr j
          done;
          let word = String.sub source i (!j - i) in
          let lw = String.lowercase_ascii word in
          let loc = loc_at ~len:(!j - i) i in
          if lw = "rem" && at_statement_start () then go (skip_to_eol !j)
          else (
            push (Ident word) loc;
            go !j)
      | '<' when i + 1 < n && (source.[i + 1] = '=' || source.[i + 1] = '>') ->
          push (Sym (String.sub source i 2)) (loc_at ~len:2 i);
          go (i + 2)
      | '>' when i + 1 < n && source.[i + 1] = '=' ->
          push (Sym ">=") (loc_at ~len:2 i);
          go (i + 2)
      | ('(' | ')' | ',' | '.' | '=' | '<' | '>' | '+' | '-' | '*' | '\\'
        | '&' | ':') as c ->
          push (Sym (String.make 1 c)) (loc_at i);
          go (i + 1)
      | c ->
          errors :=
            error ~code:"ABAS-E2102"
              ~message:(Printf.sprintf "unexpected character %C" c)
              (loc_at i)
            :: !errors;
          go (i + 1)
  in
  go 0;
  push Newline (loc_at n);
  push Eof (loc_at n);
  let arr = Array.of_list (List.rev !toks) in
  (* Paradigm guardrail over the token stream. *)
  let word k =
    match arr.(k).tok with Ident w -> Some (String.lowercase_ascii w) | _ -> None
  in
  Array.iteri
    (fun k t ->
      match word k with
      | Some w when List.mem w linq_words ->
          errors :=
            error ~code:"ABAS-E2301"
              ~message:
                (Printf.sprintf
                   "'%s' is a LINQ/SQL word; AdaBasic is structured BASIC. \
                    Use FOR EACH ... IF ... NEXT to filter and accumulate"
                   (String.uppercase_ascii w))
              t.loc
            :: !errors
      | Some w when List.mem w jump_words ->
          errors :=
            error ~code:"ABAS-E2302"
              ~message:
                (Printf.sprintf
                   "'%s' is refused: control flow is structured \
                    (IF/SELECT CASE/FOR/FOR EACH) and statically bounded"
                   (String.uppercase_ascii w))
              t.loc
            :: !errors
      | Some "select" ->
          let after_end = k > 0 && word (k - 1) = Some "end" in
          let before_case = word (k + 1) = Some "case" in
          (* [SELECT LIST x] and [FOLD SELECT root AS T] are AdaBasic
             structured forms, never bare LINQ/SQL [SELECT]. *)
          let before_list = word (k + 1) = Some "list" in
          let after_fold = k > 0 && word (k - 1) = Some "fold" in
          if not (after_end || before_case || before_list || after_fold) then
            errors :=
              error ~code:"ABAS-E2303"
                ~message:
                  "bare SELECT is a LINQ/SQL clause; only SELECT CASE ... \
                   END SELECT exists in AdaBasic"
                t.loc
              :: !errors
      | _ -> ())
    arr;
  match List.rev !errors with [] -> Ok arr | errs -> Error errs

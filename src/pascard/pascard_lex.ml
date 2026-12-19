(* PasCard tokenizer (Wirthian Pascal).

   Hand-written, no global state: [tokenize] folds over the input and
   returns either the token list or the first located lex error. Keywords
   match case-insensitively (Pascal); comments are [//], [#], [{…}] and
   [( * … * )] (single-level, like the Menhir lexer). *)

open Pascard_ast

type kind =
  | K_program | K_uses | K_plutus | K_params | K_var | K_begin | K_end
  | K_require | K_accept | K_reject | K_as | K_type | K_record | K_array | K_of
  | K_const | K_if | K_then | K_else | K_and | K_or | K_not | K_function
  | K_procedure | K_unit | K_interface | K_implementation | K_purpose
  | K_with | K_do
  | K_variant | K_case | K_constr | K_list | K_primitive
  | K_ident of string
  | K_int of string
  | K_string of string
  | K_semi | K_colon | K_assign | K_dot | K_dotdot | K_comma
  | K_lparen | K_rparen | K_lbracket | K_rbracket
  | K_eq | K_ne | K_lt | K_le | K_gt | K_ge | K_plus | K_minus | K_star
  | K_eof

type token = { kind : kind; span : span }

(** [code] is [PASC-EP-E001] for a lexical error and [PASC-EP-E002] for
    a hard-refused C-style token ([==]). *)
type error = { message : string; at : span; code : string }

exception Lex_failure of string * pos * string

let keywords =
  [
    ("program", K_program); ("uses", K_uses); ("plutus", K_plutus);
    ("params", K_params); ("var", K_var); ("begin", K_begin);
    ("end", K_end); ("require", K_require); ("accept", K_accept); ("reject", K_reject);
    ("as", K_as); ("type", K_type); ("record", K_record);
    ("array", K_array); ("of", K_of); ("const", K_const); ("if", K_if);
    ("then", K_then); ("else", K_else); ("and", K_and); ("or", K_or);
    ("not", K_not); ("function", K_function); ("procedure", K_procedure);
    ("unit", K_unit); ("interface", K_interface);
    ("implementation", K_implementation); ("purpose", K_purpose);
    ("with", K_with); ("do", K_do);
    ("variant", K_variant); ("case", K_case); ("constr", K_constr);
    ("list", K_list); ("primitive", K_primitive);
  ]

let keyword_of word = List.assoc_opt (String.lowercase_ascii word) keywords

let is_alpha = function 'a' .. 'z' | 'A' .. 'Z' | '_' -> true | _ -> false
let is_digit = function '0' .. '9' -> true | _ -> false
let is_alnum c = is_alpha c || is_digit c

let kind_name = function
  | K_program -> "'program'" | K_uses -> "'uses'" | K_plutus -> "'plutus'"
  | K_params -> "'params'" | K_var -> "'var'" | K_begin -> "'begin'"
  | K_end -> "'end'" | K_require -> "'require'" | K_accept -> "'accept'" | K_reject -> "'reject'"
  | K_as -> "'as'" | K_type -> "'type'" | K_record -> "'record'"
  | K_array -> "'array'" | K_of -> "'of'" | K_const -> "'const'"
  | K_if -> "'if'" | K_then -> "'then'" | K_else -> "'else'"
  | K_and -> "'and'" | K_or -> "'or'" | K_not -> "'not'"
  | K_function -> "'function'" | K_procedure -> "'procedure'"
  | K_unit -> "'unit'" | K_interface -> "'interface'"
  | K_implementation -> "'implementation'" | K_purpose -> "'purpose'"
  | K_with -> "'with'" | K_do -> "'do'"
  | K_variant -> "'variant'" | K_case -> "'case'" | K_constr -> "'constr'"
  | K_list -> "'list'" | K_primitive -> "'primitive'"
  | K_ident s -> "identifier '" ^ s ^ "'"
  | K_int s -> "integer '" ^ s ^ "'"
  | K_string s -> "string '" ^ s ^ "'"
  | K_semi -> "';'" | K_colon -> "':'" | K_assign -> "':='"
  | K_dot -> "'.'" | K_dotdot -> "'..'" | K_comma -> "','"
  | K_lparen -> "'('" | K_rparen -> "')'" | K_lbracket -> "'['"
  | K_rbracket -> "']'" | K_eq -> "'='" | K_ne -> "'<>'"
  | K_lt -> "'<'" | K_le -> "'<='" | K_gt -> "'>'" | K_ge -> "'>='"
  | K_plus -> "'+'" | K_minus -> "'-'" | K_star -> "'*'"
  | K_eof -> "end of input"

(** Hard-refused C-style drift gets a message that names the Pascal
    spelling; any other stray character is a plain lexical error. *)
let unexpected_message c =
  match c with
  | '!' -> "unexpected character '!': '!=' is C syntax, Pascal inequality is '<>'"
  | '&' -> "unexpected character '&': '&&' is C syntax, Pascal conjunction is 'and'"
  | '|' -> "unexpected character '|': '||' is C syntax, Pascal disjunction is 'or'"
  | '}' | '{' ->
      Printf.sprintf
        "unexpected character '%c': '{' '}' are Pascal comment delimiters, \
         not C blocks (use begin ... end)"
        c
  | _ -> Printf.sprintf "unexpected character '%c'" c

let tokenize_generic ~lenient ~file (src : string) :
    (token list, error) result =
  let n = String.length src in
  let line = ref 1 and col = ref 1 in
  let here () = { line = !line; col = !col } in
  let advance c = if c = '\n' then (incr line; col := 1) else incr col in
  let span_of start = span file start (here ()) in
  let rec skip i =
    if i >= n then i
    else
      match src.[i] with
      | ' ' | '\t' | '\r' | '\n' -> advance src.[i]; skip (i + 1)
      | '/' when i + 1 < n && src.[i + 1] = '/' ->
          advance '/'; advance '/'; skip_line (i + 2)
      | '#' -> advance '#'; skip_line (i + 1)
      | '{' -> advance '{'; skip_brace (i + 1)
      | '(' when i + 1 < n && src.[i + 1] = '*' ->
          advance '('; advance '*'; skip_paren (i + 2)
      | _ -> i
  and skip_line i =
    if i >= n then i
    else if src.[i] = '\n' then (advance '\n'; skip (i + 1))
    else (advance src.[i]; skip_line (i + 1))
  and skip_brace i =
    if i >= n then
      if lenient then n
      else raise (Lex_failure ("unterminated '{' comment", here (), "PASC-EP-E001"))
    else if src.[i] = '}' then (advance '}'; skip (i + 1))
    else (advance src.[i]; skip_brace (i + 1))
  and skip_paren i =
    if i >= n then
      if lenient then n
      else raise (Lex_failure ("unterminated '(*' comment", here (), "PASC-EP-E001"))
    else if src.[i] = '*' && i + 1 < n && src.[i + 1] = ')' then (
      advance '*'; advance ')'; skip (i + 2))
    else (advance src.[i]; skip_paren (i + 1))
  in
  let lex_ident_or_keyword i =
    let j = ref i in
    while !j < n && is_alnum src.[!j] do advance src.[!j]; incr j done;
    String.sub src i (!j - i)
  in
  let lex_int i =
    let j = ref i in
    while !j < n && is_digit src.[!j] do advance src.[!j]; incr j done;
    String.sub src i (!j - i)
  in
  let lex_string quote i =
    let buf = Buffer.create 16 in
    let rec go k =
      if k >= n then raise (Lex_failure ("unterminated string", here (), "PASC-EP-E001"))
      else if src.[k] = quote then (
        (* Pascal '' escape inside '-strings. *)
        if quote = '\'' && k + 1 < n && src.[k + 1] = '\'' then (
          Buffer.add_char buf '\''; advance '\''; advance '\''; go (k + 2))
        else (advance quote; Buffer.contents buf, k + 1))
      else (Buffer.add_char buf src.[k]; advance src.[k]; go (k + 1))
    in
    go i
  in
  let rec loop i acc =
    let i = skip i in
    if i >= n then
      List.rev ({ kind = K_eof; span = span_of (here ()) } :: acc)
    else
      let start = here () in
      let c = src.[i] in
      let tok kind next = loop next ({ kind; span = span_of start } :: acc) in
      if is_alpha c then (
        let word = lex_ident_or_keyword i in
        let kind =
          match keyword_of word with Some k -> k | None -> K_ident word
        in
        tok kind (i + String.length word))
      else if is_digit c then (
        let digits = lex_int i in
        tok (K_int digits) (i + String.length digits))
      else
        match c with
        | '\'' | '"' as q ->
            advance q;
            (match
               (try Some (lex_string q (i + 1))
                with Lex_failure _ when lenient -> None)
             with
             | None ->
                 (* Unterminated string: the rest of the file is string
                    content, so the scan ends here with the tokens lexed
                    so far. Strict mode keeps raising above. *)
                 List.rev ({ kind = K_eof; span = span_of (here ()) } :: acc)
             | Some (s, next) -> tok (K_string s) next)
        | ';' -> advance c; tok K_semi (i + 1)
        | ',' -> advance c; tok K_comma (i + 1)
        | '(' -> advance c; tok K_lparen (i + 1)
        | ')' -> advance c; tok K_rparen (i + 1)
        | '[' -> advance c; tok K_lbracket (i + 1)
        | ']' -> advance c; tok K_rbracket (i + 1)
        | '+' -> advance c; tok K_plus (i + 1)
        | '-' -> advance c; tok K_minus (i + 1)
        | '*' -> advance c; tok K_star (i + 1)
        | '=' ->
            advance c;
            if i + 1 < n && src.[i + 1] = '=' && not lenient then
              raise
                (Lex_failure
                   ( "'==' is C syntax: Pascal equality is '='",
                     here (),
                     "PASC-EP-E002" ))
            else tok K_eq (i + 1)
        | ':' ->
            advance c;
            if i + 1 < n && src.[i + 1] = '=' then (
              advance '='; tok K_assign (i + 2))
            else tok K_colon (i + 1)
        | '.' ->
            advance c;
            if i + 1 < n && src.[i + 1] = '.' then (
              advance '.'; tok K_dotdot (i + 2))
            else tok K_dot (i + 1)
        | '<' ->
            advance c;
            if i + 1 < n && src.[i + 1] = '=' then (
              advance '='; tok K_le (i + 2))
            else if i + 1 < n && src.[i + 1] = '>' then (
              advance '>'; tok K_ne (i + 2))
            else tok K_lt (i + 1)
        | '>' ->
            advance c;
            if i + 1 < n && src.[i + 1] = '=' then (
              advance '='; tok K_ge (i + 2))
            else tok K_gt (i + 1)
        | _ ->
            if lenient then (advance c; loop (i + 1) acc)
            else
              raise
                (Lex_failure (unexpected_message c, start, "PASC-EP-E001"))
  in
  try Ok (loop 0 []) with
  | Lex_failure (message, p, code) ->
      Error
        { message; at = span file p { line = p.line; col = p.col + 1 }; code }

let tokenize ~file src = tokenize_generic ~lenient:false ~file src

(** Best-effort tokenize for route dispatch (R16): like [tokenize] but
    never fails — an unexpected character is skipped, and an
    unterminated string or comment ends the scan with the tokens lexed
    so far. Whitespace, line comments, brace/paren comments, and string
    literals are still skipped exactly as in strict mode, so
    marker-like text inside them never produces marker tokens. *)
let tokenize_lenient ~file src : token list =
  match tokenize_generic ~lenient:true ~file src with
  | Ok tokens -> tokens
  | Error _ -> []

let known_switch_names = "LEDGERCHECKS, FAULTGUARDS, PURPOSECHECKS"

let switch_class name =
  match String.uppercase_ascii name with
  | "LEDGERCHECKS" -> Ok Cabol_common.Check_policy.Ledger_context
  | "FAULTGUARDS" -> Ok Cabol_common.Check_policy.Fault_guards
  | "PURPOSECHECKS" -> Ok Cabol_common.Check_policy.Purpose
  | other ->
      Error
        (Printf.sprintf "unknown check class %S (known: %s)" other
           known_switch_names)

(** [{$NAME ON|OFF}] where a [{…}] comment would start. ON suppresses
    nothing but still validates the name. OFF is a source directive
    located at the '{'. An unknown name is an error that lists the three
    switches. The tokenizer still treats the braces as a comment, so the
    token stream is unchanged. *)
let compiler_switches ~file src =
  let n = String.length src in
  let line = ref 1 and col = ref 1 in
  let advance c = if c = '\n' then (incr line; col := 1) else incr col in
  let here () = { line = !line; col = !col } in
  let fail p message =
    Error
      {
        message;
        at = span file p { line = p.line; col = p.col + 1 };
        code = "PASC-CHECK-CLASS";
      }
  in
  let rec skip_line i =
    if i >= n then i
    else if src.[i] = '\n' then (advance '\n'; i + 1)
    else (advance src.[i]; skip_line (i + 1))
  in
  (* An unclosed comment or string hides the rest of the file from
     switch scanning. That is not a compile error: the real tokenizer
     reports its own lex errors, and a switch-free source must keep
     compiling. *)
  let rec skip_brace i =
    if i >= n then Ok n
    else if src.[i] = '}' then (advance '}'; Ok (i + 1))
    else (advance src.[i]; skip_brace (i + 1))
  in
  let rec skip_paren i =
    if i >= n then Ok n
    else if src.[i] = '*' && i + 1 < n && src.[i + 1] = ')' then (
      advance '*';
      advance ')';
      Ok (i + 2))
    else (advance src.[i]; skip_paren (i + 1))
  in
  let rec skip_string quote i =
    if i >= n then Ok n
    else if src.[i] = quote then
      if quote = '\'' && i + 1 < n && src.[i + 1] = '\'' then (
        advance '\'';
        advance '\'';
        skip_string quote (i + 2))
      else (advance quote; Ok (i + 1))
    else (advance src.[i]; skip_string quote (i + 1))
  in
  let skip_ws i =
    let rec go i =
      if
        i < n
        && (src.[i] = ' ' || src.[i] = '\t' || src.[i] = '\r' || src.[i] = '\n')
      then (
        advance src.[i];
        go (i + 1))
      else i
    in
    go i
  in
  let read_word i =
    let start = i in
    let rec go i =
      if i < n && is_alnum src.[i] then (
        advance src.[i];
        go (i + 1))
      else i
    in
    let j = go i in
    if j = start then None else Some (String.sub src start (j - start), j)
  in
  let read_switch i start_pos =
    advance '$';
    let i = skip_ws (i + 1) in
    match read_word i with
    | None -> fail start_pos "compiler switch needs a name"
    | Some (name, i) -> (
        let i = skip_ws i in
        match read_word i with
        | None -> fail start_pos "compiler switch needs ON or OFF"
        | Some (state, i) -> (
            let i = skip_ws i in
            if i >= n || src.[i] <> '}' then
              fail start_pos "compiler switch must end with '}'"
            else (
              advance '}';
              if String.uppercase_ascii name = "TARGET" then
                (* [{$TARGET ...}]: the uplcrane target selector, owned
                   by the foreign-declaration scan in [Pascard], not a
                   check-class switch. *)
                Ok (None, i + 1)
              else
              match String.uppercase_ascii state with
              | "ON" -> (
                  match switch_class name with
                  | Error message -> fail start_pos message
                  | Ok _ -> Ok (None, i + 1))
              | "OFF" -> (
                  match switch_class name with
                  | Error message -> fail start_pos message
                  | Ok klass ->
                      (* D4 (lane 36 R3): [start_pos.col] is the 1-based
                         `{` column; the shared directive stores it
                         0-based. *)
                      Ok
                        ( Some
                            {
                              Cabol_common.Check_policy.klass;
                              file;
                              line = start_pos.line;
                              column = start_pos.col - 1;
                            },
                          i + 1 ))
              | other ->
                  fail start_pos
                    (Printf.sprintf
                       "compiler switch state must be ON or OFF, got %s" other)
              )))
  in
  let rec go i acc =
    if i >= n then Ok (List.rev acc)
    else
      match src.[i] with
      | ' ' | '\t' | '\r' | '\n' ->
          advance src.[i];
          go (i + 1) acc
      | '/' when i + 1 < n && src.[i + 1] = '/' ->
          advance '/';
          advance '/';
          go (skip_line (i + 2)) acc
      | '#' ->
          advance '#';
          go (skip_line (i + 1)) acc
      | '{' when i + 1 < n && src.[i + 1] = '$' -> (
          let start_pos = here () in
          advance '{';
          match read_switch (i + 1) start_pos with
          | Error _ as err -> err
          | Ok (None, next) -> go next acc
          | Ok (Some directive, next) -> go next (directive :: acc))
      | '{' -> (
          advance '{';
          match skip_brace (i + 1) with
          | Error _ as err -> err
          | Ok next -> go next acc)
      | '(' when i + 1 < n && src.[i + 1] = '*' -> (
          advance '(';
          advance '*';
          match skip_paren (i + 2) with
          | Error _ as err -> err
          | Ok next -> go next acc)
      | ('\'' | '"') as quote -> (
          advance quote;
          match skip_string quote (i + 1) with
          | Error _ as err -> err
          | Ok next -> go next acc)
      | _ ->
          advance src.[i];
          go (i + 1) acc
  in
  go 0 []

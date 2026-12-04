type position = {
  filename : string;
  line : int;
  column : int;
}

type span = {
  start : position;
  stop : position;
}

type keyword =
  | Program
  | Contract
  | Target
  | Validator
  | Parameter
  | Dim
  | Let
  | Const
  | If
  | Then
  | Else
  | End
  | Select
  | Case
  | For
  | Each
  | In
  | Transaction
  | Outputs
  | Up
  | Sum
  | Into
  | Next
  | Function
  | Return
  | Require
  | Accept
  | Reject
  | As
  | To
  | Step
  | Purpose
  | Type
  | Is
  | Enum
  | Record
  | Constr
  | List
  | Of
  | Max
  | Context
  | With
  | Match
  | When
  | True
  | False
  | And
  | Or
  | Not

type punctuation =
  | LParen
  | RParen
  | Comma
  | Colon
  | Dot
  | Semicolon

type operator =
  | Equal
  | Plus
  | Minus
  | Star
  | Slash
  | Less
  | Less_equal
  | Greater
  | Greater_equal
  | Not_equal

type token_kind =
  | Keyword of keyword
  | Identifier of string
  | Integer of string
  | String of string
  | Punctuation of punctuation
  | Operator of operator

type token = {
  kind : token_kind;
  span : span;
}

type logical_line = {
  tokens : token list;
  physical_spans : span list;
  (* EP-ADABASIC M5: the comment on a single-segment line, if any —
     the raw text from the comment marker, right-trimmed. Continued
     lines never carry one. *)
  comment : string option;
}

type error = {
  code : string;
  message : string;
  span : span;
}

let token_kind (token : token) = token.kind
let token_span (token : token) = token.span
let logical_tokens (line : logical_line) = line.tokens

let keyword_name = function
  | Program -> "PROGRAM"
  | Contract -> "CONTRACT"
  | Target -> "TARGET"
  | Validator -> "VALIDATOR"
  | Parameter -> "PARAMETER"
  | Dim -> "DIM"
  | Let -> "LET"
  | Const -> "CONST"
  | If -> "IF"
  | Then -> "THEN"
  | Else -> "ELSE"
  | End -> "END"
  | Select -> "SELECT"
  | Case -> "CASE"
  | For -> "FOR"
  | Each -> "EACH"
  | In -> "IN"
  | Transaction -> "TRANSACTION"
  | Outputs -> "OUTPUTS"
  | Up -> "UP"
  | Sum -> "SUM"
  | Into -> "INTO"
  | Next -> "NEXT"
  | Function -> "FUNCTION"
  | Return -> "RETURN"
  | Require -> "REQUIRE"
  | Accept -> "ACCEPT"
  | Reject -> "REJECT"
  | As -> "AS"
  | To -> "TO"
  | Step -> "STEP"
  | Purpose -> "PURPOSE"
  | Type -> "TYPE"
  | Is -> "IS"
  | Enum -> "ENUM"
  | Record -> "RECORD"
  | Constr -> "CONSTR"
  | List -> "LIST"
  | Of -> "OF"
  | Max -> "MAX"
  | Context -> "CONTEXT"
  | With -> "WITH"
  | Match -> "MATCH"
  | When -> "WHEN"
  | True -> "TRUE"
  | False -> "FALSE"
  | And -> "AND"
  | Or -> "OR"
  | Not -> "NOT"

let keyword_of_word word =
  match String.uppercase_ascii word with
  | "PROGRAM" -> Some Program
  | "CONTRACT" -> Some Contract
  | "TARGET" -> Some Target
  | "VALIDATOR" -> Some Validator
  | "PARAMETER" -> Some Parameter
  | "DIM" -> Some Dim
  | "LET" -> Some Let
  | "CONST" -> Some Const
  | "IF" -> Some If
  | "THEN" -> Some Then
  | "ELSE" -> Some Else
  | "END" -> Some End
  | "SELECT" -> Some Select
  | "CASE" -> Some Case
  | "FOR" -> Some For
  | "EACH" -> Some Each
  | "IN" -> Some In
  | "TRANSACTION" -> Some Transaction
  | "OUTPUTS" -> Some Outputs
  | "UP" -> Some Up
  | "INTO" -> Some Into
  | "NEXT" -> Some Next
  | "FUNCTION" -> Some Function
  | "RETURN" -> Some Return
  | "REQUIRE" -> Some Require
  | "ACCEPT" -> Some Accept
  | "REJECT" -> Some Reject
  | "AS" -> Some As
  | "TO" -> Some To
  | "STEP" -> Some Step
  | "PURPOSE" -> Some Purpose
  | "TYPE" -> Some Type
  | "IS" -> Some Is
  | "ENUM" -> Some Enum
  | "RECORD" -> Some Record
  | "CONSTR" -> Some Constr
  | "LIST" -> Some List
  | "OF" -> Some Of
  | "MAX" -> Some Max
  | "CONTEXT" -> Some Context
  | "WITH" -> Some With
  | "MATCH" -> Some Match
  | "WHEN" -> Some When
  | "TRUE" -> Some True
  | "FALSE" -> Some False
  | "AND" -> Some And
  | "OR" -> Some Or
  | "NOT" -> Some Not
  | _ -> None

let position filename line column = { filename; line; column }

let make_span filename line first last =
  { start = position filename line (first + 1);
    stop = position filename line (last + 1) }

let error_to_string error =
  let p = error.span.start in
  Printf.sprintf "%s:%d:%d: [%s] %s" p.filename p.line p.column error.code
    error.message

let is_space c = c = ' ' || c = '\t'
let is_digit c = c >= '0' && c <= '9'
let is_letter c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')

let is_word_start c = is_letter c || c = '_'
let is_word_char c = is_letter c || is_digit c || c = '_'

let error_at filename line first last code message =
  Error { code; message; span = make_span filename line first last }

let lex_segment ~filename ~line ~line_text ~code_end =
  let length = code_end in
  let rec loop i acc =
    if i >= length then Ok (List.rev acc)
    else
      let c = line_text.[i] in
      if is_space c then loop (i + 1) acc
      else
        let start = i in
        let finish kind next =
          loop next ({ kind; span = make_span filename line start next } :: acc)
        in
        match c with
        | c when is_word_start c ->
          let j = ref (i + 1) in
          while !j < length && is_word_char line_text.[!j] do
            incr j
          done;
          let word = String.sub line_text i (!j - i) in
          let kind =
            match keyword_of_word word with
            | Some keyword -> Keyword keyword
            | None -> Identifier word
          in
          finish kind !j
        | c when is_digit c ->
          let j = ref (i + 1) in
          while !j < length && is_digit line_text.[!j] do
            incr j
          done;
          finish (Integer (String.sub line_text i (!j - i))) !j
        | '"' ->
          let buffer = Buffer.create 16 in
          let rec string_end j =
            if j >= length then
              error_at filename line start length "ABAS-E-UNTERMINATED-STRING"
                "unterminated string literal"
            else if line_text.[j] = '"' then
              if j + 1 < length && line_text.[j + 1] = '"' then (
                Buffer.add_char buffer '"';
                string_end (j + 2))
              else
                finish (String (Buffer.contents buffer)) (j + 1)
            else (
              Buffer.add_char buffer line_text.[j];
              string_end (j + 1))
          in
          string_end (i + 1)
        | '(' -> finish (Punctuation LParen) (i + 1)
        | ')' -> finish (Punctuation RParen) (i + 1)
        | ',' -> finish (Punctuation Comma) (i + 1)
        | ':' -> finish (Punctuation Colon) (i + 1)
        | '.' -> finish (Punctuation Dot) (i + 1)
        | ';' -> finish (Punctuation Semicolon) (i + 1)
        | '=' -> finish (Operator Equal) (i + 1)
        | '+' -> finish (Operator Plus) (i + 1)
        | '-' -> finish (Operator Minus) (i + 1)
        | '*' -> finish (Operator Star) (i + 1)
        | '/' -> finish (Operator Slash) (i + 1)
        | '<' when i + 1 < length && line_text.[i + 1] = '=' ->
          finish (Operator Less_equal) (i + 2)
        | '<' when i + 1 < length && line_text.[i + 1] = '>' ->
          finish (Operator Not_equal) (i + 2)
        | '<' -> finish (Operator Less) (i + 1)
        | '>' when i + 1 < length && line_text.[i + 1] = '=' ->
          finish (Operator Greater_equal) (i + 2)
        | '>' -> finish (Operator Greater) (i + 1)
        | _ ->
          error_at filename line start (start + 1) "ABAS-E-UNSUPPORTED-CHAR"
            (Printf.sprintf "unsupported character %C" c)
  in
  loop 0 []

let apostrophe_comment_start text =
  let length = String.length text in
  let rec loop i in_string =
    if i >= length then None
    else if text.[i] = '"' then
      if in_string && i + 1 < length && text.[i + 1] = '"' then
        loop (i + 2) in_string
      else loop (i + 1) (not in_string)
    else if text.[i] = '\'' && not in_string then Some i
    else loop (i + 1) in_string
  in
  loop 0 false

let rem_comment_start text code_end =
  let rec skip i =
    if i < code_end && is_space text.[i] then skip (i + 1) else i
  in
  let i = skip 0 in
  if i + 3 <= code_end
     && String.uppercase_ascii (String.sub text i 3) = "REM"
     && (i + 3 = code_end || is_space text.[i + 3])
  then Some i
  else None

let continuation_start text code_end =
  let rec trim i =
    if i > 0 && is_space text.[i - 1] then trim (i - 1) else i
  in
  let end_pos = trim code_end in
  if end_pos > 0 && text.[end_pos - 1] = '_' then
    let underscore = end_pos - 1 in
    if underscore = 0 || is_space text.[underscore - 1] then Some underscore
    else None
  else None

let physical_line_span filename line text =
  make_span filename line 0 (String.length text)

(* EP-ADABASIC M5: the comment text of one physical segment, if the
   segment carries one — raw from the marker, right-trimmed. *)
let line_comment text code_end =
  let length = String.length text in
  if code_end >= length then None
  else
    let raw = String.sub text code_end (length - code_end) in
    let rec rtrim i =
      if i > 0 && is_space raw.[i - 1] then rtrim (i - 1) else i
    in
    let trimmed = String.sub raw 0 (rtrim (String.length raw)) in
    let rec meaningful i =
      i < String.length trimmed
      && (not (is_space trimmed.[i]) || meaningful (i + 1))
    in
    if String.length trimmed = 0 || not (meaningful 0) then None
    else Some trimmed

let split_lines source =
  let length = String.length source in
  let rec collect start line acc =
    if start > length || (start = length && length > 0) then List.rev acc
    else
      match String.index_from_opt source start '\n' with
      | None ->
          let text = String.sub source start (length - start) in
          List.rev ((line, if String.length text > 0 && text.[String.length text - 1] = '\r'
                           then String.sub text 0 (String.length text - 1)
                           else text) :: acc)
      | Some newline ->
          let raw = String.sub source start (newline - start) in
          let text =
            if String.length raw > 0 && raw.[String.length raw - 1] = '\r' then
              String.sub raw 0 (String.length raw - 1)
            else raw
          in
          collect (newline + 1) (line + 1) ((line, text) :: acc)
  in
  collect 0 1 []

(* EP-ADABASIC fix-up B-2: every comment in [source] with its physical
   line, continued lines included (the lexer keeps comments only on
   single-segment lines). [format] uses it to prove no comment was lost. *)
let source_comments source =
  List.filter_map
    (fun (line, text) ->
      let apostrophe_end =
        match apostrophe_comment_start text with
        | Some i -> i
        | None -> String.length text
      in
      let code_end =
        match rem_comment_start text apostrophe_end with
        | Some i -> i
        | None -> apostrophe_end
      in
      Option.map (fun comment -> (line, comment)) (line_comment text code_end))
    (split_lines source)

let lex ~filename source =
  let lines = split_lines source in
  let rec physical (remaining : (int * string) list) =
    match remaining with
    | [] -> Ok []
    | (line, text) :: rest ->
        let apostrophe_end =
          match apostrophe_comment_start text with
          | Some i -> i
          | None -> String.length text
        in
        let code_end =
          match rem_comment_start text apostrophe_end with
          | Some i -> i
          | None -> apostrophe_end
        in
        (match continuation_start text code_end with
        | Some underscore ->
            let segment_end = underscore in
            (match lex_segment ~filename ~line ~line_text:text
                     ~code_end:segment_end with
            | Error error -> Error error
            | Ok first_tokens ->
                (match rest with
                | [] ->
                    error_at filename line underscore (underscore + 1)
                      "ABAS-E-DANGLING-CONTINUATION"
                      "continuation marker has no following physical line"
                | _ ->
                    let rec continued acc_tokens acc_spans marker_line
                        marker_column = function
                      | [] ->
                          error_at filename marker_line marker_column
                            (marker_column + 1)
                            "ABAS-E-DANGLING-CONTINUATION"
                            "continuation marker has no following physical line"
                      | (next_line, next_text) :: tail ->
                          let next_apostrophe_end =
                            match apostrophe_comment_start next_text with
                            | Some i -> i
                            | None -> String.length next_text
                          in
                          let next_code_end =
                            match rem_comment_start next_text next_apostrophe_end with
                            | Some i -> i
                            | None -> next_apostrophe_end
                          in
                          (match continuation_start next_text next_code_end with
                          | Some next_underscore ->
                              (match lex_segment ~filename ~line:next_line
                                       ~line_text:next_text
                                       ~code_end:next_underscore with
                              | Error error -> Error error
                              | Ok tokens ->
                                  continued (acc_tokens @ tokens)
                                    (acc_spans @
                                     [ physical_line_span filename next_line next_text ])
                                    next_line next_underscore
                                    tail)
                          | None ->
                              (match lex_segment ~filename ~line:next_line
                                       ~line_text:next_text
                                       ~code_end:next_code_end with
                              | Error error -> Error error
                              | Ok tokens ->
                                  let logical =
                                    { tokens = acc_tokens @ tokens;
                                      physical_spans =
                                        acc_spans @
                                        [ physical_line_span filename next_line next_text ];
                                      comment = None }
                                  in
                                  (match physical tail with
                                  | Error error -> Error error
                                  | Ok lines -> Ok (logical :: lines))))
                    in
                    continued first_tokens
                      [ physical_line_span filename line text ] line underscore rest))
        | None ->
            (match lex_segment ~filename ~line ~line_text:text
                     ~code_end with
            | Error error -> Error error
            | Ok tokens ->
                let comment = line_comment text code_end in
                (match physical rest with
                | Error error -> Error error
                | Ok lines ->
                    Ok ({ tokens;
                          physical_spans =
                            [ physical_line_span filename line text ];
                          comment }
                        :: lines))))
  in
  physical lines

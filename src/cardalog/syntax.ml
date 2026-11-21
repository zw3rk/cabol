(** A small, deterministic, located Prolog/Datalog syntax foundation.

    The lexer and parser are deliberately private. The public AST is source
    oriented and does not imply any RelCore evaluation or safety semantics. *)

type position = {
  filename : string;
  line : int;
  column : int;
}

type span = {
  start_pos : position;
  end_pos : position;
}

type 'a located = {
  node : 'a;
  span : span;
}

type type_name =
  | Integer
  | String
  | Named of string

type mode =
  | In
  | Out

type determinism =
  | Det
  | Semidet
  | Multi
  | Nondet

type multiplicity_annotation =
  | Bag

type argument = {
  typ : type_name located;
  mode : mode located;
}

type term =
  | Atom of string
  | Variable of string
  | Integer_literal of Z.t
  | String_literal of string
  | Compound of {
      name : string located;
      arguments : term located list;
    }

type atom = {
  predicate : string located;
  arguments : term located list;
}
type aggregate =
  | Count of {
      name : string located;
      result : term located;
    }
  | Sum of {
      name : string located;
      value : term located;
      result : term located;
    }
type comparison_operator = Greater_equal | Less_equal
type comparison = {
  left : term located;
  operator : comparison_operator located;
  right : term located;
}
(* M-L (gap-closure 2026-10-03): the reserved integer arithmetic evaluation
   builtins [mul/3], [div/3], [mod/3]. Functional arithmetic after grounding
   (CLG-07): [mul(Left, Right, Product)] binds the fresh [Result] variable to
   [Left * Right] (resp. truncating division, remainder-with-dividend-sign),
   so fee/price/bond math derives a value that a later [>=]/[<=] comparison
   consumes. No Prolog `is/2` import: the form is a checked evaluation goal,
   not an expression evaluator. *)
type arithmetic_operator = Mul | Div | Mod
type arithmetic = {
  left : term located;
  operator : arithmetic_operator located;
  right : term located;
  result : term located;
}
type goal = {
  negated : bool;
  atom : atom located;
  aggregate : aggregate located option;
  comparison : comparison located option;
  arithmetic : arithmetic located option;
}
type predicate_decl = {
  name : string located;
  arguments : argument located list;
  determinism : determinism located;
  multiplicity : multiplicity_annotation located option;
}
type rule = {
  head : atom located;
  body : goal located list;
}
type statement =
  | Predicate of predicate_decl
  | Fact of atom located
  | Rule of rule
  | Query of goal located list
type program = statement located list
type parse_error = {
  span : span;
  message : string;
}
exception Lex_failure of parse_error
exception Syntax_failure of parse_error

type token_kind =
  | Ident of string
  | Integer_token of string
  | String_token of string
  (* Q-R route landing (gap-closure 2026-10-04): the locked module surface
     spells export lists `[claim/1]`, predicate indicators `claim/1`, the
     strict comparison `From > Deadline` (CLG-16), and single-quoted atom
     constants inside `pkh('...')` (CLG-10 / LD-D4). These tokens are
     additive: every program that lexed before keeps its tokens; the tokens
     below were previously lexical refusals ("invalid character"). The
     pre-lock readers ([parse_term], [parse_comparison_goal], ...) do not
     consume them, so a pre-lock-route program carrying one still rejects,
     now with a located parser error instead of a lexer error. *)
  | Left_bracket
  | Right_bracket
  | Slash
  | Greater
  | Quoted_atom of string
  | Left_paren
  | Right_paren
  | Comma
  | Dot
  | Neck
  | Query_mark
  | Colon
  | Double_colon
  | Question
  | Greater_equal_token
  | Less_equal_token
  | Equals_token
  | Eof
type token = {
  kind : token_kind;
  span : span;
}
let make_position ~filename ~line ~column = { filename; line; column }
let make_span ~filename ~start_line ~start_column ~end_line ~end_column =
  {
    start_pos =
      make_position ~filename ~line:start_line ~column:start_column;
    end_pos = make_position ~filename ~line:end_line ~column:end_column;
  }

let point_span filename line column =
  make_span ~filename ~start_line:line ~start_column:column ~end_line:line
    ~end_column:column

let located node span = { node; span }
let fail span message = raise (Syntax_failure { span; message })
let lex_fail span message = raise (Lex_failure { span; message })

let is_lowercase c = c >= 'a' && c <= 'z'
let is_uppercase c = c >= 'A' && c <= 'Z'
let is_digit c = c >= '0' && c <= '9'
let is_ident_start c = is_lowercase c || is_uppercase c || c = '_'
let is_ident_char c = is_ident_start c || is_digit c
let is_lower_identifier s =
  let length = String.length s in
  let rec scan index =
    if index = length then true
    else if s.[index] = '_' then
      index > 0 && index + 1 < length && s.[index + 1] <> '_'
      && scan (index + 1)
    else if is_lowercase s.[index] || is_digit s.[index] then
      scan (index + 1)
    else false
  in
  length > 0 && is_lowercase s.[0] && scan 1

let invalid_lower_identifier_message ~kind name =
  Printf.sprintf
    "invalid %s `%s`: expected lower_snake_case (lowercase ASCII words separated by single underscores; digits allowed)"
    kind name

let is_variable_identifier s =
  String.length s > 0 && (is_uppercase s.[0] || s.[0] = '_')

let token ~filename ~start_line ~start_column ~end_line ~end_column kind =
  { kind; span = make_span ~filename ~start_line ~start_column ~end_line ~end_column }

let lex ?(filename = "<string>") source =
  let length = String.length source in
  let lex_string i line column start_line start_column =
    let buffer = Buffer.create 16 in
    let rec loop j current_line current_column =
      if j >= length then
        lex_fail
          (make_span ~filename ~start_line ~start_column ~end_line:current_line
             ~end_column:current_column)
          "unterminated string literal"
      else
        match source.[j] with
        | '"' ->
            ( String_token (Buffer.contents buffer),
              j + 1,
              current_line,
              current_column + 1 )
        | '\n' ->
            lex_fail
              (make_span ~filename ~start_line ~start_column
                 ~end_line:current_line ~end_column:current_column)
              "unterminated string literal"
        | '\\' ->
            if j + 1 >= length then
              lex_fail
                (make_span ~filename ~start_line ~start_column
                   ~end_line:current_line ~end_column:current_column)
                "unterminated string escape"
            else
              let escaped =
                match source.[j + 1] with
                | '"' -> '"'
                | '\\' -> '\\'
                | 'n' -> '\n'
                | 'r' -> '\r'
                | 't' -> '\t'
                | _ ->
                    lex_fail
                      (point_span filename current_line (current_column + 1))
                      "unsupported string escape; use \\\" \\\\ \\n \\r or \\t"
              in
              Buffer.add_char buffer escaped;
              loop (j + 2) current_line (current_column + 2)
        | c ->
            Buffer.add_char buffer c;
            loop (j + 1) current_line (current_column + 1)
    in
    loop i line column
  in
  let lex_quoted_atom i line column start_line start_column =
    (* Q-R route landing: a Prolog single-quoted atom (`pkh('a3f4…')`).
       `''` is the escaped quote; a newline or end of input is an
       unterminated literal. The locked-surface reader consumes these as
       atom terms; [parse_term] refuses them so the typed AST never
       carries one. *)
    let buffer = Buffer.create 16 in
    let rec loop j current_line current_column =
      if j >= length then
        lex_fail
          (make_span ~filename ~start_line ~start_column ~end_line:current_line
             ~end_column:current_column)
          "unterminated quoted atom"
      else
        match source.[j] with
        | '\'' when j + 1 < length && source.[j + 1] = '\'' ->
            Buffer.add_char buffer '\'';
            loop (j + 2) current_line (current_column + 2)
        | '\'' ->
            ( Quoted_atom (Buffer.contents buffer),
              j + 1,
              current_line,
              current_column + 1 )
        | '\n' ->
            lex_fail
              (make_span ~filename ~start_line ~start_column
                 ~end_line:current_line ~end_column:current_column)
              "unterminated quoted atom"
        | c ->
            Buffer.add_char buffer c;
            loop (j + 1) current_line (current_column + 1)
    in
    loop i line column
  in
  let rec scan i line column acc =
    if i >= length then
      List.rev
        (token ~filename ~start_line:line ~start_column:column ~end_line:line
           ~end_column:column Eof
         :: acc)
    else
      match source.[i] with
      | ' ' | '\t' | '\r' -> scan (i + 1) line (column + 1) acc
      | '\n' -> scan (i + 1) (line + 1) 1 acc
      | '%' ->
          let rec skip_line j =
            if j < length && source.[j] <> '\n' then skip_line (j + 1)
            else j
          in
          let next = skip_line (i + 1) in
          scan next line (column + (next - i)) acc
      | '"' ->
          let kind, next_i, next_line, next_column =
            lex_string (i + 1) line (column + 1) line column
          in
          let tok =
            token ~filename ~start_line:line ~start_column:column
              ~end_line:next_line ~end_column:next_column kind
          in
          scan next_i next_line next_column (tok :: acc)
      | '\'' ->
          let kind, next_i, next_line, next_column =
            lex_quoted_atom (i + 1) line (column + 1) line column
          in
          let tok =
            token ~filename ~start_line:line ~start_column:column
              ~end_line:next_line ~end_column:next_column kind
          in
          scan next_i next_line next_column (tok :: acc)
      | '[' ->
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + 1) Left_bracket
          in
          scan (i + 1) line (column + 1) (tok :: acc)
      | ']' ->
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + 1) Right_bracket
          in
          scan (i + 1) line (column + 1) (tok :: acc)
      | '/' ->
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + 1) Slash
          in
          scan (i + 1) line (column + 1) (tok :: acc)
      | '(' ->
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + 1) Left_paren
          in
          scan (i + 1) line (column + 1) (tok :: acc)
      | ')' ->
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + 1) Right_paren
          in
          scan (i + 1) line (column + 1) (tok :: acc)
      | ',' ->
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + 1) Comma
          in
          scan (i + 1) line (column + 1) (tok :: acc)
      | '.' ->
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + 1) Dot
          in
          scan (i + 1) line (column + 1) (tok :: acc)
      | ':' ->
          let kind, width =
            if i + 1 < length && source.[i + 1] = '-' then Neck, 2
            else if i + 1 < length && source.[i + 1] = ':' then Double_colon, 2
            else Colon, 1
          in
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + width) kind
          in
          scan (i + width) line (column + width) (tok :: acc)
      | '?' ->
          let kind, width =
            if i + 1 < length && source.[i + 1] = '-' then Query_mark, 2
            else Question, 1
          in
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + width) kind
          in
          scan (i + width) line (column + width) (tok :: acc)
      | '>' when i + 1 < length && source.[i + 1] = '=' ->
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + 2) Greater_equal_token
          in
          scan (i + 2) line (column + 2) (tok :: acc)
      | '>' ->
          (* Q-R route landing: the strict comparison `From > Deadline`
             (CLG-16, locked surface). The pre-lock comparison parser only
             knows `>=`/`<=`, so a typed-route source with a lone `>` still
             rejects — now as a located parse error, not a lexer error. *)
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + 1) Greater
          in
          scan (i + 1) line (column + 1) (tok :: acc)
      | '<' when i + 1 < length && source.[i + 1] = '=' ->
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + 2) Less_equal_token
          in
          scan (i + 2) line (column + 2) (tok :: acc)
      | '<' ->
          lex_fail (point_span filename line column)
            "invalid character `<`: expected the `<=` comparison operator"
      | '=' ->
          (* G6 (lane 91): the equality goal `Left = Right` on the
             locked surface. Previously a lexical refusal; the
             pre-lock readers still reject it, now with a located
             parse error instead of a lexer error. *)
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + 1) Equals_token
          in
          scan (i + 1) line (column + 1) (tok :: acc)
      | '-' when i + 1 < length && is_digit source.[i + 1] ->
          let rec digits j =
            if j < length && is_digit source.[j] then digits (j + 1) else j
          in
          let next = digits (i + 2) in
          if next < length && is_ident_char source.[next] then
            lex_fail
              (make_span ~filename ~start_line:line ~start_column:column
                 ~end_line:line ~end_column:(column + (next - i)))
              "invalid integer literal: digits must not be followed by an identifier"
          else
            let tok =
              token ~filename ~start_line:line ~start_column:column ~end_line:line
                ~end_column:(column + (next - i))
                (Integer_token (String.sub source i (next - i)))
            in
            scan next line (column + (next - i)) (tok :: acc)
      | '-' ->
          lex_fail
            (point_span filename line column)
            "invalid term: `-` must be followed by decimal digits"
      | c when is_digit c ->
          let rec digits j =
            if j < length && is_digit source.[j] then digits (j + 1) else j
          in
          let next = digits (i + 1) in
          if next < length && is_ident_char source.[next] then
            lex_fail
              (make_span ~filename ~start_line:line ~start_column:column
                 ~end_line:line ~end_column:(column + (next - i)))
              "invalid integer literal: digits must not be followed by an identifier"
          else
            let tok =
              token ~filename ~start_line:line ~start_column:column ~end_line:line
                ~end_column:(column + (next - i))
                (Integer_token (String.sub source i (next - i)))
            in
            scan next line (column + (next - i)) (tok :: acc)
      | c when is_ident_start c ->
          let rec identifier j =
            if j < length && is_ident_char source.[j] then identifier (j + 1)
            else j
          in
          let next = identifier (i + 1) in
          let tok =
            token ~filename ~start_line:line ~start_column:column ~end_line:line
              ~end_column:(column + (next - i))
              (Ident (String.sub source i (next - i)))
          in
          scan next line (column + (next - i)) (tok :: acc)
      | '!' ->
          lex_fail (point_span filename line column) Nongoal.cut_message
      | c ->
          lex_fail
            (point_span filename line column)
            (Printf.sprintf "invalid character %C" c)
  in
  scan 0 1 1 []

type parser = {
  tokens : token array;
  mutable index : int;
}

let current parser = parser.tokens.(parser.index)
let advance parser =
  let tok = current parser in
  if parser.index < Array.length parser.tokens - 1 then
    parser.index <- parser.index + 1;
  tok
let token_name = function
  | Ident s -> Printf.sprintf "identifier `%s`" s
  | Integer_token s -> Printf.sprintf "integer `%s`" s
  | String_token _ -> "string"
  | Quoted_atom s -> Printf.sprintf "quoted atom `%s`" s
  | Left_bracket -> "`[`"
  | Right_bracket -> "`]`"
  | Slash -> "`/`"
  | Greater -> "`>`"
  | Left_paren -> "`(`"
  | Right_paren -> "`)`"
  | Comma -> "`,`"
  | Dot -> "`.`"
  | Neck -> "`:-`"
  | Query_mark -> "`?-`"
  | Colon -> "colon `:`"
  | Double_colon -> "`::`"
  | Question -> "question mark `?`"
  | Greater_equal_token -> "`>=`"
  | Less_equal_token -> "`<=`"
  | Equals_token -> "`=`"
  | Eof -> "end of input"
let expect parser predicate description =
  let tok = current parser in
  if predicate tok.kind then advance parser
  else fail tok.span (Printf.sprintf "expected %s, found %s" description
                        (token_name tok.kind))
let expect_ident parser description =
  match (current parser).kind with
  | Ident value ->
      let tok = advance parser in
      (value, tok.span)
  | _ ->
      let tok = current parser in
      fail tok.span
        (Printf.sprintf "expected %s, found %s" description
           (token_name tok.kind))
let expect_word parser word description =
  match (current parser).kind with
  | Ident value when String.equal value word ->
      advance parser
  | _ ->
      let tok = current parser in
      fail tok.span
        (Printf.sprintf "expected %s `%s`, found %s" description word
           (token_name tok.kind))
(* L51 (defect campaign 2026-09-13): the three line-sniffers —
   [Surface.typed_declaration_line], [Family_ports.typed_shape], and
   [Cardalog_tooling.legacy_line_surface] — each carried a near-identical
   "does this line look like a typed `pred` declaration" predicate. This is
   the one shared spelling: lowercased, trimmed, `pred ` or `pred<TAB>`
   prefix. *)
let looks_like_typed_declaration (line : string) : bool =
  let t = String.lowercase_ascii (String.trim line) in
  String.length t >= 5
  && (String.sub t 0 5 = "pred " || String.sub t 0 5 = "pred\t")

let expect_dot parser context =
  expect parser
    (function Dot -> true | _ -> false)
    (Printf.sprintf "`.` after %s" context)
let is_token kind wanted =
  match (kind, wanted) with
  | Left_paren, Left_paren
  | Right_paren, Right_paren
  | Comma, Comma
  | Dot, Dot
  | Neck, Neck
  | Query_mark, Query_mark
  | Colon, Colon
  | Double_colon, Double_colon
  | Question, Question
  | Greater_equal_token, Greater_equal_token
  | Less_equal_token, Less_equal_token
  | Eof, Eof -> true
  | _ -> false
let parse_integer span text =
  try Integer_literal (Z.of_string text)
  with Invalid_argument _ ->
    fail span (Printf.sprintf "invalid integer term `%s`" text)
let type_name_of_string = function
  | "integer" -> Integer
  | "string" -> String
  | name -> Named name
let mode_of_string = function
  | "in" -> Some In
  | "out" -> Some Out
  | _ -> None
let determinism_of_string = function
  | "det" -> Some Det
  | "semidet" -> Some Semidet
  | "multi" -> Some Multi
  | "nondet" -> Some Nondet
  | _ -> None
let token_at parser offset =
  let index = parser.index + offset in
  if index < Array.length parser.tokens then Some parser.tokens.(index).kind
  else None
let rec parse_term parser =
  match (current parser).kind with
  | Integer_token text ->
      let tok = advance parser in
      located (parse_integer tok.span text) tok.span
  | String_token value ->
      let tok = advance parser in
      located (String_literal value) tok.span
  | Ident name when is_lower_identifier name ->
      let name_tok = advance parser in
      if is_token (current parser).kind Left_paren then
        let _ = advance parser in
        let arguments, close_span = parse_terms parser in
        let compound =
          Compound
            {
              name = located name name_tok.span;
              arguments;
            }
        in
        located compound
          {
            start_pos = name_tok.span.start_pos;
            end_pos = close_span.end_pos;
          }
      else
        located (Atom name) name_tok.span
  | Ident name when is_variable_identifier name
                  && (match token_at parser 1 with
                      | Some Left_paren -> true
                      | _ -> false) ->
      let tok = current parser in
      fail tok.span
        (invalid_lower_identifier_message ~kind:"compound term name" name)
  | Ident name when is_variable_identifier name ->
      let tok = advance parser in
      located (Variable name) tok.span
  | Ident name ->
      let tok = advance parser in
      fail tok.span (invalid_lower_identifier_message ~kind:"term name" name)
  | _ ->
      let tok = current parser in
      fail tok.span
        (Printf.sprintf
           "invalid term: expected a lower-case atom, variable, integer, string, or compound term; found %s"
           (token_name tok.kind))

and parse_terms parser =
  if is_token (current parser).kind Right_paren then
    let close_tok = advance parser in
    ([], close_tok.span)
  else
    let rec more acc =
      match (current parser).kind with
      | Comma ->
          ignore (advance parser);
          if is_token (current parser).kind Right_paren then
            let tok = current parser in
            fail tok.span "expected a term after `,`"
          else
            let term = parse_term parser in
            more (term :: acc)
      | Right_paren ->
          let close_tok = advance parser in
          (List.rev acc, close_tok.span)
      | _ ->
          let tok = current parser in
          fail tok.span "expected `,` or `)` between terms"
    in
    more [ parse_term parser ]
let parse_atom ?(allow_bare = false) parser =
  let name, name_span = expect_ident parser "a lower-case predicate name" in
  if not (is_lower_identifier name) then
    fail name_span (invalid_lower_identifier_message ~kind:"predicate name" name)
  else ();
  if allow_bare && not (is_token (current parser).kind Left_paren) then
    located
      { predicate = located name name_span; arguments = [] }
      name_span
  else begin
    let () =
      if not (is_token (current parser).kind Left_paren) then
        let tok = current parser in
        fail tok.span
          (Printf.sprintf "expected `(` after predicate `%s`, found %s" name
             (token_name tok.kind))
      else ()
    in
    let _open = advance parser in
    let arguments, close_span = parse_terms parser in
    located
      {
        predicate = located name name_span;
        arguments;
      }
      {
        start_pos = name_span.start_pos;
        end_pos = close_span.end_pos;
      }
  end
let parse_aggregate_goal parser ~negated ~start_span =
  let builtin_tok =
    expect parser
      (function Ident ("count" | "sum") -> true | _ -> false)
      "aggregate builtin `count` or `sum`"
  in
  let builtin =
    match builtin_tok.kind with
    | Ident name -> name
    | _ -> fail builtin_tok.span "expected aggregate builtin `count` or `sum`"
  in
  let _ = expect parser (function Left_paren -> true | _ -> false)
      ("`(` after `" ^ builtin ^ "`") in
  let relation = parse_atom parser in
  let _ = expect parser (function Comma -> true | _ -> false)
      "`,` after aggregate target" in
  let value, result =
    match builtin with
    | "count" -> (None, parse_term parser)
    | "sum" ->
        let value = parse_term parser in
        let _ =
          expect parser (function Comma -> true | _ -> false) "`,` after sum value selector" in
        (Some value, parse_term parser)
    | _ ->
        fail builtin_tok.span "expected aggregate builtin `count` or `sum`"
  in
  let close_tok = expect parser (function Right_paren -> true | _ -> false)
      ("`)` after " ^ builtin ^ " result") in
  let aggregate_span =
    { start_pos = builtin_tok.span.start_pos; end_pos = close_tok.span.end_pos }
  in
  let aggregate =
    located
      (match value with
       | None -> Count { name = located builtin builtin_tok.span; result }
       | Some value -> Sum { name = located builtin builtin_tok.span; value; result })
      aggregate_span
  in
  let goal_span =
    { start_pos = start_span.start_pos; end_pos = close_tok.span.end_pos }
  in
  located
    { negated; atom = relation; aggregate = Some aggregate; comparison = None;
      arithmetic = None }
    goal_span
let looks_like_aggregate parser =
  match (token_at parser 0, token_at parser 1, token_at parser 2, token_at parser 3) with
  | Some (Ident ("count" | "sum")), Some Left_paren, Some (Ident _), Some Left_paren ->
      true
  | _ -> false
let looks_like_relation_goal parser =
  match (token_at parser 0, token_at parser 1) with
  | Some (Ident _), Some Left_paren -> true
  | _ -> false
let looks_like_compound_comparison parser =
  let rec scan offset depth =
    match token_at parser offset with
    | Some Left_paren -> scan (offset + 1) (depth + 1)
    | Some Right_paren when depth = 1 ->
        (match Option.value (token_at parser (offset + 1)) ~default:Eof with
         | Greater_equal_token | Less_equal_token -> true
         | _ -> false)
    | Some Right_paren when depth > 1 -> scan (offset + 1) (depth - 1)
    | Some _ when depth > 0 -> scan (offset + 1) depth
    | _ -> false
  in
  match (token_at parser 0, token_at parser 1) with
  | Some (Ident name), Some Left_paren when is_lower_identifier name -> scan 1 0
  | _ -> false
let comparison_placeholder span =
  located { predicate = located "<comparison>" span; arguments = [] } span
let arithmetic_placeholder span =
  located { predicate = located "<arithmetic>" span; arguments = [] } span
(* M-L: [looks_like_arithmetic] mirrors [looks_like_aggregate] — a reserved
   builtin name applied with an argument list in goal position. The three
   comma-separated terms are parsed generically afterwards; wrong arity is a
   located parse error naming the exact form. *)
let looks_like_arithmetic parser =
  match (token_at parser 0, token_at parser 1) with
  | Some (Ident ("mul" | "div" | "mod")), Some Left_paren -> true
  | _ -> false
let parse_arithmetic_goal parser ~negated ~start_span =
  let operator_tok =
    expect parser
      (function Ident ("mul" | "div" | "mod") -> true | _ -> false)
      "arithmetic evaluation builtin `mul`, `div`, or `mod`"
  in
  let operator : arithmetic_operator =
    match operator_tok.kind with
    | Ident "mul" -> Mul
    | Ident "div" -> Div
    | Ident "mod" -> Mod
    | _ ->
        fail operator_tok.span
          "expected arithmetic evaluation builtin `mul`, `div`, or `mod`"
  in
  let name = match operator with Mul -> "mul" | Div -> "div" | Mod -> "mod" in
  let _open =
    expect parser (function Left_paren -> true | _ -> false)
      (Printf.sprintf "`(` after the arithmetic builtin `%s`" name)
  in
  let left = parse_term parser in
  let _comma1 =
    expect parser (function Comma -> true | _ -> false)
      (Printf.sprintf
         "`,` after the left operand: `%s(Left, Right, Result)` takes exactly \
          three arguments"
         name)
  in
  let right = parse_term parser in
  let _comma2 =
    expect parser (function Comma -> true | _ -> false)
      (Printf.sprintf
         "`,` after the right operand: `%s(Left, Right, Result)` takes exactly \
          three arguments"
         name)
  in
  let result = parse_term parser in
  let close_tok =
    expect parser (function Right_paren -> true | _ -> false)
      (Printf.sprintf "`)` closing the `%s(Left, Right, Result)` arguments" name)
  in
  let arithmetic_span =
    { start_pos = operator_tok.span.start_pos; end_pos = close_tok.span.end_pos }
  in
  let arithmetic =
    located
      { left; operator = located operator operator_tok.span; right; result }
      arithmetic_span
  in
  let goal_span =
    { start_pos = start_span.start_pos; end_pos = arithmetic_span.end_pos }
  in
  located
    {
      negated;
      atom = arithmetic_placeholder goal_span;
      aggregate = None;
      comparison = None;
      arithmetic = Some arithmetic;
    }
    goal_span
let parse_comparison_goal parser ~negated ~start_span =
  let left = parse_term parser in
  let operator_tok =
    expect parser
      (function Greater_equal_token | Less_equal_token -> true | _ -> false)
      "`>=` or `<=` comparison operator"
  in
  let operator : comparison_operator =
    match operator_tok.kind with
    | Greater_equal_token -> Greater_equal
    | Less_equal_token -> Less_equal
    | _ -> fail operator_tok.span "expected a comparison operator"
  in
  let right = parse_term parser in
  let comparison_span =
    { start_pos = left.span.start_pos; end_pos = right.span.end_pos }
  in
  let comparison =
    located
      {
        left;
        operator = located operator operator_tok.span;
        right;
      }
      comparison_span
  in
  let goal_span =
    { start_pos = start_span.start_pos; end_pos = comparison_span.end_pos }
  in
  located
    {
      negated;
      atom = comparison_placeholder goal_span;
      aggregate = None;
      comparison = Some comparison;
      arithmetic = None;
    }
    goal_span
let parse_goal parser =
  let start_span = (current parser).span in
  let negated =
    match (current parser).kind with
    | Ident "not" ->
        ignore (advance parser);
        true
    | _ -> false
  in
  match (current parser).kind with
  | Ident ("count" | "sum") when looks_like_aggregate parser ->
      parse_aggregate_goal parser ~negated ~start_span
  | _ when looks_like_arithmetic parser ->
      parse_arithmetic_goal parser ~negated ~start_span
  | _ when looks_like_relation_goal parser
           && not (looks_like_compound_comparison parser) ->
      let atom = parse_atom parser in
      let span =
        if negated then
          { start_pos = start_span.start_pos; end_pos = atom.span.end_pos }
        else atom.span
      in
      located
        { negated; atom; aggregate = None; comparison = None; arithmetic = None }
        span
  | Ident name
    when is_lower_identifier name
         && (match token_at parser 1 with
            | Some (Comma | Dot) -> true
            | _ -> false) ->
      let atom = parse_atom ~allow_bare:true parser in
      let span =
        if negated then
          { start_pos = start_span.start_pos; end_pos = atom.span.end_pos }
        else atom.span
      in
      located
        { negated; atom; aggregate = None; comparison = None; arithmetic = None }
        span
  | _ -> parse_comparison_goal parser ~negated ~start_span

let parse_goals_after_first parser first =
  let rec more acc =
    match (current parser).kind with
    | Comma ->
        let comma = advance parser in
        if is_token (current parser).kind Dot then
          let tok = current parser in
          fail tok.span "expected a goal after `,`"
        else if is_token (current parser).kind Neck then
          (first :: List.rev acc, comma.span)
        else
          let goal = parse_goal parser in
          more (goal :: acc)
    | Dot ->
        (first :: List.rev acc, (current parser).span)
    | _ ->
        let tok = current parser in
        fail tok.span "expected `,` or `.` between goals"
  in
  more []

let parse_goals parser =
  parse_goals_after_first parser (parse_goal parser)

let goal_of_atom (atom : atom located) : goal located =
  located
    { negated = false; atom; aggregate = None; comparison = None;
      arithmetic = None }
    atom.span

let finish_goal_list parser context fallback_span =
  match (current parser).kind with
  | Dot -> (advance parser).span
  | Neck -> fallback_span
  | _ -> expect_dot parser context |> fun token -> token.span

let parse_arguments parser =
  if is_token (current parser).kind Right_paren then
    let close_tok = advance parser in
    ([], close_tok.span)
  else
    let rec one acc =
      let type_name, type_span =
        expect_ident parser "a type name in a predicate declaration"
      in
      if not (is_lower_identifier type_name) then
        fail type_span
          (invalid_lower_identifier_message ~kind:"type name" type_name)
      else ();
      if not (is_token (current parser).kind Double_colon) then
        let tok = current parser in
        fail tok.span
          "expected `::` before argument mode (`integer::in` or `string::out`)"
      else ();
      ignore (advance parser);
      let mode_name, mode_span = expect_ident parser "`in` or `out` mode" in
      let mode =
        match mode_of_string mode_name with
        | Some mode -> mode
        | None ->
            fail mode_span
              (Printf.sprintf
                 "invalid mode `%s`: expected `in` or `out`" mode_name)
      in
      let argument =
        located
          {
            typ = located (type_name_of_string type_name) type_span;
            mode = located mode mode_span;
          }
          {
            start_pos = type_span.start_pos;
            end_pos = mode_span.end_pos;
          }
      in
      match (current parser).kind with
      | Comma ->
          ignore (advance parser);
          if is_token (current parser).kind Right_paren then
            let tok = current parser in
            fail tok.span "expected a typed argument after `,`"
          else one (argument :: acc)
      | Right_paren ->
          let close_tok = advance parser in
          (List.rev (argument :: acc), close_tok.span)
      | _ ->
          let tok = current parser in
          fail tok.span "expected `,` or `)` between declaration arguments"
    in
    one []

let parse_predicate_decl parser =
  let pred_tok =
    expect parser
      (function Ident "pred" -> true | _ -> false)
      "predicate declaration keyword `pred`"
  in
  let name, name_span = expect_ident parser "a predicate name after `pred`" in
  if not (is_lower_identifier name) then
    fail name_span (invalid_lower_identifier_message ~kind:"predicate name" name)
  else ();
  if not (is_token (current parser).kind Left_paren) then
    let tok = current parser in
    fail tok.span
      (Printf.sprintf "predicate declaration `%s`: expected `(`, found %s"
         name (token_name tok.kind))
  else ();
  ignore (advance parser);
  let arguments, _close_span = parse_arguments parser in
  ignore (expect_word parser "is" "the declaration keyword");
  let determinism_name, determinism_span =
    expect_ident parser "a determinism token (`det`, `semidet`, `multi`, or `nondet`)"
  in
  let determinism =
    match determinism_of_string determinism_name with
    | Some value -> value
    | None ->
        fail determinism_span
          (Printf.sprintf
             "invalid determinism `%s`: expected `det`, `semidet`, `multi`, or `nondet`"
             determinism_name)
  in
  let multiplicity =
    match (current parser).kind with
    | Ident "bag" ->
        let bag_span = (advance parser).span in
        Some (located Bag bag_span)
    | Ident suffix ->
        let suffix_span = (current parser).span in
        fail suffix_span
          (Printf.sprintf
             "invalid predicate declaration suffix `%s`: only `bag` is supported; SET is the default"
             suffix)
    | _ -> None
  in
  (match (current parser).kind with
  | Ident "bag" ->
      let suffix_span = (current parser).span in
      fail suffix_span "duplicate predicate multiplicity annotation `bag`"
  | Ident suffix ->
      let suffix_span = (current parser).span in
      fail suffix_span
        (Printf.sprintf
           "unexpected predicate declaration suffix `%s`: expected `.` after multiplicity annotation"
           suffix)
  | _ -> ());
  let dot = expect_dot parser "predicate declaration" in
  located
    (Predicate
       {
         name = located name name_span;
         arguments;
         determinism = located determinism determinism_span;
         multiplicity;
       })
    {
      start_pos = pred_tok.span.start_pos;
      end_pos = dot.span.end_pos;
    }

let parse_clause parser =
  let atom = parse_atom ~allow_bare:true parser in
  match (current parser).kind with
  | Dot ->
      let dot = advance parser in
      located (Fact atom)
        { start_pos = atom.span.start_pos; end_pos = dot.span.end_pos }
  | Neck ->
      ignore (advance parser);
      if is_token (current parser).kind Dot then
        let tok = current parser in
        fail tok.span "expected a goal after `:-`"
      else ();
      let body, _next_span = parse_goals parser in
      let dot = finish_goal_list parser "rule" _next_span in
      located (Rule { head = atom; body })
        { start_pos = atom.span.start_pos; end_pos = dot.end_pos }
  | Comma ->
      let goals, next_span = parse_goals_after_first parser (goal_of_atom atom) in
      let dot = finish_goal_list parser "relational goal list" next_span in
      located (Query goals)
        { start_pos = atom.span.start_pos; end_pos = dot.end_pos }
  | Colon ->
      let tok = current parser in
      fail tok.span "expected `:-` neck after rule head, found lone `:`"
  | _ ->
      let tok = current parser in
      fail tok.span "expected `.` for a fact or `:-` for a rule"

let parse_query parser =
  let query_tok =
    expect parser
      (function Query_mark -> true | _ -> false)
      "query punctuation `?-`"
  in
  if is_token (current parser).kind Dot then
    let tok = current parser in
    fail tok.span "expected a goal after `?-`"
  else ();
  let goals, next_span = parse_goals parser in
  let dot = finish_goal_list parser "source query" next_span in
  located (Query goals)
    { start_pos = query_tok.span.start_pos; end_pos = dot.end_pos }

let parse_directive parser =
  let directive_tok =
    expect parser
      (function Neck -> true | _ -> false)
      "directive punctuation `:-`"
  in
  if is_token (current parser).kind Dot then
    let tok = current parser in
    fail tok.span "expected a goal after `:-`"
  else ();
  let goals, next_span = parse_goals parser in
  let dot = finish_goal_list parser "source directive" next_span in
  located (Query goals)
    { start_pos = directive_tok.span.start_pos; end_pos = dot.end_pos }

let parse_statement parser =
  match (current parser).kind with
  | Ident "pred" -> parse_predicate_decl parser
  | Query_mark -> parse_query parser
  | Question ->
      let tok = current parser in
      fail tok.span "expected `?-` query punctuation, found `?`"
  | Neck -> parse_directive parser
  | Eof ->
      let tok = current parser in
      fail tok.span "expected a predicate declaration, fact, rule, or query"
  | _ -> parse_clause parser

let parse_tokens tokens =
  let parser = { tokens = Array.of_list tokens; index = 0 } in
  let rec statements acc =
    if is_token (current parser).kind Eof then List.rev acc
    else statements (parse_statement parser :: acc)
  in
  statements []

exception Validation_failure of parse_error

let narrowing_goal_name = function
  | "script" | "datum" | "redeemer" | "tx" | "signatories" | "member"
  | "validity_from" -> true
  | _ -> false

let program_has_narrowing_header program =
  List.exists
    (fun (statement : statement located) ->
      match statement.node with
      | Query goals ->
          List.exists
            (fun goal ->
              match goal.node.comparison with
              | Some _ -> false
              | None ->
                  let name = goal.node.atom.node.predicate.node in
                  String.equal name "context" || String.equal name "script")
            goals
      | Fact atom -> String.equal atom.node.predicate.node "script"
      | Predicate _ | Rule _ -> false)
    program

let normalize_narrowing_goal_statements program =
  if not (program_has_narrowing_header program) then program
  else
    List.map
      (fun (statement : statement located) ->
        match statement.node with
        | Fact atom when narrowing_goal_name atom.node.predicate.node ->
            { statement with node = Query [ goal_of_atom atom ] }
        | Predicate _ | Fact _ | Rule _ | Query _ -> statement)
      program

let validate_program program =
  let arities = Hashtbl.create 16 in
  let declarations = Hashtbl.create 16 in
  let conflict name_span name arity =
    match Hashtbl.find_opt arities name with
    | None -> Hashtbl.add arities name arity
    | Some previous when previous = arity -> ()
    | Some previous ->
        raise
          (Validation_failure
             {
               span = name_span;
               message =
                 Printf.sprintf
                   "predicate `%s` has arity %d here, conflicting with previously observed arity %d"
                   name arity previous;
             })
  in
  let check_atom atom =
    let name = atom.node.predicate.node in
    conflict atom.node.predicate.span name (List.length atom.node.arguments)
  in
  let check_goal goal =
    match goal.node.comparison, goal.node.arithmetic with
    | Some _, _ | _, Some _ -> ()
    | None, None -> check_atom goal.node.atom
  in
  let check_statement statement =
    match statement.node with
    | Predicate declaration ->
        let name = declaration.name.node in
        if Hashtbl.mem declarations name then
          raise
            (Validation_failure
               {
                 span = declaration.name.span;
                 message = Printf.sprintf "duplicate predicate declaration `%s`" name;
               });
        Hashtbl.add declarations name ();
        conflict declaration.name.span name (List.length declaration.arguments)
    | Fact atom -> check_atom atom
    | Rule rule ->
        check_atom rule.head;
        List.iter check_goal rule.body
    | Query goals -> List.iter check_goal goals
  in
  try
    List.iter check_statement program;
    Ok program
  with Validation_failure error -> Error error

let parse ?(filename = "<string>") source =
  try
    let program =
      parse_tokens (lex ~filename source) |> normalize_narrowing_goal_statements
    in
    validate_program program
  with
  | Lex_failure error -> Error error
  | Syntax_failure error -> Error error

(* Q-R route landing (gap-closure 2026-10-04): result-wrapped lexing for the
   locked-surface reader, which drives its own parser over the shared token
   stream. *)
let lex_tokens ?(filename = "<string>") source =
  try Ok (lex ~filename source) with Lex_failure error -> Error error

let parse_string = parse

let escape_string value =
  let buffer = Buffer.create (String.length value + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buffer "\\\""
      | '\\' -> Buffer.add_string buffer "\\\\"
      | '\n' -> Buffer.add_string buffer "\\n"
      | '\r' -> Buffer.add_string buffer "\\r"
      | '\t' -> Buffer.add_string buffer "\\t"
      | c -> Buffer.add_char buffer c)
    value;
  Buffer.contents buffer
let string_of_type_name = function
  | Integer -> "integer"
  | String -> "string"
  | Named name -> name
let string_of_mode = function In -> "in" | Out -> "out"

let string_of_determinism = function
  | Det -> "det"
  | Semidet -> "semidet"
  | Multi -> "multi"
  | Nondet -> "nondet"
let string_of_comparison_operator (operator : comparison_operator) =
  match operator with
  | Greater_equal -> ">="
  | Less_equal -> "<="
let string_of_arithmetic_operator (operator : arithmetic_operator) =
  match operator with Mul -> "mul" | Div -> "div" | Mod -> "mod"
let rec string_of_term term =
  match term.node with
  | Atom name -> name
  | Variable name -> name
  | Integer_literal value -> Z.to_string value
  | String_literal value -> Printf.sprintf "\"%s\"" (escape_string value)
  | Compound { name; arguments } ->
      Printf.sprintf "%s(%s)" name.node
        (String.concat ", " (List.map string_of_term arguments))

let string_of_atom atom =
  Printf.sprintf "%s(%s)" atom.node.predicate.node
    (String.concat ", " (List.map string_of_term atom.node.arguments))

let string_of_goal goal =
  let prefix = if goal.node.negated then "not " else "" in
  match goal.node.comparison with
  | Some { node = { left; operator; right }; _ } ->
      Printf.sprintf "%s%s %s %s" prefix (string_of_term left)
        (string_of_comparison_operator operator.node) (string_of_term right)
  | None -> (
      match goal.node.arithmetic with
      | Some { node = { operator; left; right; result }; _ } ->
          Printf.sprintf "%s%s(%s, %s, %s)" prefix
            (string_of_arithmetic_operator operator.node)
            (string_of_term left) (string_of_term right)
            (string_of_term result)
      | None -> (
          match goal.node.aggregate with
          | None -> prefix ^ string_of_atom goal.node.atom
          | Some { node = Count { name; result }; _ } ->
              Printf.sprintf "%s%s(%s, %s)" prefix name.node
                (string_of_atom goal.node.atom) (string_of_term result)
          | Some { node = Sum { name; value; result }; _ } ->
              Printf.sprintf "%s%s(%s, %s, %s)" prefix name.node
                (string_of_atom goal.node.atom) (string_of_term value)
                (string_of_term result)))

let string_of_statement statement =
  match statement.node with
  | Predicate declaration ->
      Printf.sprintf "pred %s(%s) is %s%s."
        declaration.name.node
        (String.concat ", "
           (List.map
              (fun argument ->
                Printf.sprintf "%s::%s"
                  (string_of_type_name argument.node.typ.node)
                  (string_of_mode argument.node.mode.node))
              declaration.arguments))
        (string_of_determinism declaration.determinism.node)
        (match declaration.multiplicity with
        | None -> ""
        | Some { node = Bag; _ } -> " bag")
  | Fact atom -> string_of_atom atom ^ "."
  | Rule rule ->
      Printf.sprintf "%s :- %s." (string_of_atom rule.head)
        (String.concat ", " (List.map string_of_goal rule.body))
  | Query goals ->
      Printf.sprintf "?- %s." (String.concat ", " (List.map string_of_goal goals))

let pretty program =
  String.concat "\n" (List.map string_of_statement program)

let string_of_position position =
  Printf.sprintf "%s:%d:%d" position.filename position.line position.column

let string_of_span span =
  Printf.sprintf "%s-%d:%d" (string_of_position span.start_pos)
    span.end_pos.line span.end_pos.column

let format_error (error : parse_error) =
  Printf.sprintf "%s: %s" (string_of_position error.span.start_pos)
    error.message

let string_of_parse_error = format_error

type span = Syntax.span
type position = Syntax.position
type 'a located = 'a Syntax.located

type term =
  | Atom of string
  | Variable of string
  | Integer of Z.t
  | String of string
  | Indicator of string * Z.t
  | Call of string located * term located list
  | List of term located list

type directive = {
  name : string located;
  arguments : term located list;
  span : span;
}

type clause = {
  head : term located;
  body : term located list;
  span : span;
}

type statement =
  | Directive of directive
  | Clause of clause
  | Query of term located list * span
type program = statement located list
type parse_error = Syntax.parse_error
let is_lower_identifier = Syntax.is_lower_identifier

type parser = { tokens : Syntax.token array; mutable index : int }

exception Failure of parse_error

let current parser = parser.tokens.(parser.index)

let advance parser =
  let token = current parser in
  if parser.index < Array.length parser.tokens - 1 then
    parser.index <- parser.index + 1;
  token

let fail span message = raise (Failure { Syntax.span = span; message })

let merge_span (first : span) (last : span) =
  { Syntax.start_pos = first.start_pos; end_pos = last.end_pos }

let located node span : _ located = { Syntax.node = node; span }

let expect parser kind description =
  let token = current parser in
  if token.Syntax.kind = kind then advance parser
  else
    fail token.span
      (Printf.sprintf "expected %s in Midnight relation source" description)

let rec parse_term parser =
  let token = advance parser in
  match token.Syntax.kind with
  | Syntax.Ident name -> parse_identifier parser token name
  | Syntax.Quoted_atom name -> located (Atom name) token.span
  | Syntax.Integer_token text ->
      (try located (Integer (Z.of_string text)) token.span
       with Invalid_argument _ -> fail token.span "invalid integer literal")
  | Syntax.String_token value -> located (String value) token.span
  | Syntax.Left_bracket -> parse_list parser token
  | _ -> fail token.span "expected a CardaLog term"

and parse_identifier parser token name =
  match (current parser).Syntax.kind with
  | Syntax.Left_paren ->
      if not (Syntax.is_lower_identifier name) then
        fail token.span "predicate names must use lowercase CardaLog identifiers";
      advance parser |> ignore;
      let arguments, last = parse_arguments parser Syntax.Right_paren in
      located (Call (located name token.Syntax.span, arguments))
        (merge_span token.span last.Syntax.span)
  | Syntax.Slash ->
      if not (Syntax.is_lower_identifier name) then
        fail token.span "predicate names must use lowercase CardaLog identifiers";
      advance parser |> ignore;
      let arity = advance parser in
      (match arity.Syntax.kind with
       | Syntax.Integer_token value ->
           (try
              located (Indicator (name, Z.of_string value))
                (merge_span token.span arity.span)
            with Invalid_argument _ -> fail arity.span "invalid predicate arity")
       | _ -> fail arity.span "predicate indicator arity must be an integer")
  | _ ->
      if String.length name > 0
         && (match name.[0] with 'A' .. 'Z' | '_' -> true | _ -> false)
      then located (Variable name) token.span
      else located (Atom name) token.span

and parse_list parser opening =
  match (current parser).Syntax.kind with
  | Syntax.Right_bracket ->
      let close = advance parser in
      located (List []) (merge_span opening.span close.span)
  | _ ->
      let rec items acc =
        let item = parse_term parser in
        match (current parser).Syntax.kind with
        | Syntax.Comma -> advance parser |> ignore; items (item :: acc)
        | Syntax.Right_bracket ->
            let close = advance parser in
            located (List (List.rev (item :: acc)))
              (merge_span opening.span close.span)
        | _ ->
            fail (current parser).span
              "expected `,` or `]` in export list"
      in
      items []

and parse_arguments parser closing =
  match (current parser).Syntax.kind with
  | kind when kind = closing -> [], advance parser
  | _ ->
      let rec items acc =
        let item = parse_term parser in
        match (current parser).Syntax.kind with
        | Syntax.Comma -> advance parser |> ignore; items (item :: acc)
        | kind when kind = closing -> List.rev (item :: acc), advance parser
        | _ ->
            fail (current parser).span
              "expected `,` or closing delimiter in argument list"
      in
      items []

let parse_directive parser opening =
  let value = parse_term parser in
  let name, arguments =
    match value.Syntax.node with
    | Call (name, arguments) -> name, arguments
    | _ -> fail value.span "a directive must have a predicate call"
  in
  let dot = expect parser Syntax.Dot "`.` after directive" in
  located
    (Directive { name; arguments; span = merge_span opening.Syntax.span dot.span })
    (merge_span opening.span dot.span)

let parse_clause parser start =
  let head = parse_term parser in
  let body =
    match (current parser).Syntax.kind with
    | Syntax.Neck ->
        advance parser |> ignore;
        let rec goals acc =
          let goal = parse_term parser in
          match (current parser).Syntax.kind with
          | Syntax.Comma -> advance parser |> ignore; goals (goal :: acc)
          | Syntax.Dot -> List.rev (goal :: acc)
          | _ -> fail (current parser).span "expected `,` or `.` in clause body"
        in
        goals []
    | Syntax.Dot -> []
    | _ -> fail (current parser).span "expected `:-` or `.` after clause head"
  in
  let dot = expect parser Syntax.Dot "`.` after clause" in
  located (Clause { head; body; span = merge_span start dot.span })
    (merge_span start dot.span)

let parse_query parser (opening : Syntax.token) =
  let rec goals acc =
    let goal = parse_term parser in
    match (current parser).Syntax.kind with
    | Syntax.Comma -> advance parser |> ignore; goals (goal :: acc)
    | Syntax.Dot -> List.rev (goal :: acc)
    | _ -> fail (current parser).span "expected `,` or `.` in query"
  in
  let goals = goals [] in
  let dot = expect parser Syntax.Dot "`.` after query" in
  let span = merge_span opening.span dot.span in
  located (Query (goals, span)) span

let parse ?(filename = "<string>") source =
  match Syntax.lex_tokens ~filename source with
  | Error error -> Error error
  | Ok tokens ->
      let parser = { tokens = Array.of_list tokens; index = 0 } in
      let rec statements acc =
        let token = current parser in
        match token.Syntax.kind with
        | Syntax.Eof -> Ok (List.rev acc)
        | Syntax.Neck ->
            advance parser |> ignore;
            statements (parse_directive parser token :: acc)
        | Syntax.Query_mark ->
            advance parser |> ignore;
            statements (parse_query parser token :: acc)
        | _ -> statements (parse_clause parser token.span :: acc)
      in
      (try statements [] with Failure error -> Error error)

let claims_source ~filename ~source =
  match Syntax.lex_tokens ~filename source with
  | Error _ -> false
  | Ok tokens ->
      let rec scan at_statement_start = function
        | [] -> false
        | token :: rest ->
            (match token.Syntax.kind, at_statement_start, rest with
             | Syntax.Dot, _, _ -> scan true rest
             | Syntax.Neck, true,
               name :: opening :: _
               when (match name.Syntax.kind with
                     | Syntax.Ident ("target" | "new_ledger") -> true
                     | _ -> false)
                    && opening.Syntax.kind = Syntax.Left_paren ->
                 true
             | _ -> scan false rest)
      in
      scan true tokens

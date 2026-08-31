open Syntax
open Syntax_ast

let malformed = "ABAS-E2101"

let error_at span code message = Error { code; message; span }

let line_tokens line = Syntax.logical_tokens line

let is_keyword keyword (token : Syntax.token) =
  match token with
  | { kind = Keyword actual; _ } -> actual = keyword
  | _ -> false

let token_is_operator operator (token : Syntax.token) =
  match token.kind with
  | Operator actual -> actual = operator
  | _ -> false

let first_token (tokens : Syntax.token list) =
  match tokens with
  | token :: _ -> Some token
  | [] -> None

let last_token (tokens : Syntax.token list) =
  match List.rev tokens with
  | token :: _ -> Some token
  | [] -> None

let span_of_tokens first last =
  { start = (Syntax.token_span first).start;
    stop = (Syntax.token_span last).stop }

let identifier_of_token (token : Syntax.token) : (identifier, Syntax.error) result =
  match token.kind with
  | Identifier spelling -> Ok ({ spelling; span = token.span } : identifier)
  | _ -> error_at token.span malformed "expected an identifier"

let type_name_of_token (token : Syntax.token) : (type_name, Syntax.error) result =
  match token.kind with
  | Identifier spelling -> Ok ({ spelling; span = token.span } : type_name)
  | _ -> error_at token.span malformed "expected a type name"

let z_of_integer (token : Syntax.token) text =
  try Ok (Z.of_string text) with
  | Z.Overflow ->
      error_at token.span malformed "integer literal is out of range"

let eof_span filename lines =
  match List.rev lines with
  | { physical_spans; _ } :: _ ->
      (match List.rev physical_spans with
       | span :: _ -> span
       | [] ->
           let position = { filename; line = 1; column = 1 } in
           { start = position; stop = position })
  | _ ->
      let position = { filename; line = 1; column = 1 } in
      { start = position; stop = position }

let filename_of_lines lines =
  match lines with
  | { physical_spans = { start = { filename; _ }; _ } :: _; _ } :: _ ->
      filename
  | _ -> ""

let first_token_span_with filename lines tokens =
  match first_token tokens with
  | Some token -> token.span
  | None -> eof_span filename lines

let parse_bound (tokens : Syntax.token list) =
  match tokens with
  | [ ({ kind = Syntax.Integer text; _ } as token) ] ->
      (match z_of_integer token text with
       | Error error -> Error error
       | Ok value -> Ok (value, token.span))
  | [ minus; ({ kind = Syntax.Integer text; _ } as token) ]
    when token_is_operator Syntax.Minus minus ->
      (match z_of_integer token text with
       | Error error -> Error error
       | Ok value ->
           Ok
             (Z.neg value,
              { start = minus.span.start; stop = token.span.stop }))
  | token :: _ ->
      error_at token.span malformed "LIST MAX requires an integer bound"
  | [] ->
      error_at
        { start = { filename = ""; line = 1; column = 1 };
          stop = { filename = ""; line = 1; column = 1 } }
        malformed "LIST MAX requires an integer bound"

let parse_enum_type_declaration tokens =
  match tokens with
  | type_token :: name_token :: as_token :: enum_token :: open_token :: rest
    when is_keyword Syntax.Type type_token
        && is_keyword Syntax.As as_token
        && is_keyword Syntax.Enum enum_token
        && (match open_token.kind with
            | Punctuation LParen -> true
            | _ -> false) ->
      (match List.rev rest with
       | close_token :: reversed_constructors
         when (match close_token.kind with
               | Punctuation RParen -> true
               | _ -> false) ->
           let constructor_tokens = List.rev reversed_constructors in
           let rec constructors reversed = function
             | [ token ] ->
                 (match identifier_of_token token with
                  | Error error -> Error error
                  | Ok constructor ->
                      Ok (List.rev (constructor :: reversed)))
             | token :: comma :: tail
               when (match comma.kind with
                     | Punctuation Comma -> true
                     | _ -> false) ->
                 (match identifier_of_token token with
                  | Error error -> Error error
                  | Ok constructor -> constructors (constructor :: reversed) tail)
             | token :: _ ->
                 error_at token.span malformed
                   "ENUM constructors require comma separators"
             | [] ->
                 error_at close_token.span malformed
                   "ENUM requires at least one constructor"
           in
           (match identifier_of_token name_token,
                  constructors [] constructor_tokens with
            | Error error, _ | _, Error error -> Error error
            | Ok name, Ok constructors ->
                Ok
                  ({ node = Enum (name, constructors);
                     span = span_of_tokens type_token close_token }
                   : type_declaration))
       | token :: _ ->
           error_at token.span malformed "TYPE ENUM requires ')'"
       | [] ->
           error_at type_token.span malformed "TYPE ENUM requires constructors")
  | token :: _ ->
      error_at token.span malformed
        "malformed TYPE ... AS ENUM declaration"
  | [] ->
      error_at
        { start = { filename = ""; line = 1; column = 1 };
          stop = { filename = ""; line = 1; column = 1 } }
        malformed "malformed TYPE ... AS ENUM declaration"

let parse_record_field line : (record_field, Syntax.error) result =
  let tokens = line_tokens line in
  match tokens with
  | name_token :: as_token :: type_token :: []
    when is_keyword Syntax.As as_token ->
      (match identifier_of_token name_token, type_name_of_token type_token with
       | Error error, _ | _, Error error -> Error error
       | Ok name, Ok type_name ->
           Ok
             { name; type_name;
               span = span_of_tokens name_token type_token })
  | token :: _ ->
      error_at token.span malformed "malformed RECORD field declaration"
  | [] ->
      error_at (eof_span "" [ line ]) malformed
        "malformed RECORD field declaration"

let is_end_type tokens =
  match tokens with
  | [ end_token; type_token ] ->
      is_keyword Syntax.End end_token && is_keyword Syntax.Type type_token
  | _ -> false

let parse_record_type_declaration lines index =
  let header = lines.(index) in
  let header_tokens = line_tokens header in
  match header_tokens with
  | type_token :: name_token :: as_token :: record_token :: []
    when is_keyword Syntax.Type type_token
        && is_keyword Syntax.As as_token
        && is_keyword Syntax.Record record_token ->
      (match identifier_of_token name_token with
       | Error error -> Error error
       | Ok name ->
           let rec fields cursor reversed =
             if cursor >= Array.length lines then
               error_at
                 (eof_span (filename_of_lines (Array.to_list lines))
                    (Array.to_list lines))
                 malformed "TYPE RECORD requires END TYPE"
             else
               let tokens = line_tokens lines.(cursor) in
               if is_end_type tokens then
                 if reversed = [] then
                   error_at (first_token_span_with
                               (filename_of_lines (Array.to_list lines))
                               (Array.to_list lines) tokens)
                     malformed "TYPE RECORD requires at least one field"
                 else
                   let end_token =
                     match last_token tokens with
                     | Some token -> token
                     | None -> type_token
                   in
                   Ok
                     ( ({ node = Record (name, List.rev reversed);
                         span = span_of_tokens type_token end_token }
                        : type_declaration),
                       cursor + 1 )
               else
                 (match parse_record_field lines.(cursor) with
                  | Error error -> Error error
                  | Ok field -> fields (cursor + 1) (field :: reversed))
           in
           fields (index + 1) [])
  | token :: _ ->
      error_at token.span malformed
        "malformed TYPE ... AS RECORD declaration"
  | [] ->
      error_at (eof_span (filename_of_lines [ header ]) [ header ]) malformed
        "malformed TYPE ... AS RECORD declaration"

let parse_constr_field tokens : (constr_field, Syntax.error) result =
  match tokens with
  | name_token :: as_token :: type_token :: []
    when is_keyword Syntax.As as_token ->
      (match identifier_of_token name_token, type_name_of_token type_token with
       | Error error, _ | _, Error error -> Error error
       | Ok name, Ok type_name ->
           Ok
             { name; type_name;
               span = span_of_tokens name_token type_token })
  | token :: _ ->
      error_at token.span malformed "malformed CONSTR field declaration"
  | [] ->
      error_at
        { start = { filename = ""; line = 1; column = 1 };
          stop = { filename = ""; line = 1; column = 1 } }
        malformed "malformed CONSTR field declaration"

let parse_constr_type_declaration tokens =
  match tokens with
  | type_token :: name_token :: as_token :: constr_token :: tag_token
    :: open_token :: rest
    when is_keyword Syntax.Type type_token
        && is_keyword Syntax.As as_token
        && is_keyword Syntax.Constr constr_token
        && (match open_token.kind with
            | Punctuation LParen -> true
            | _ -> false) ->
      (match tag_token.kind with
       | Integer text ->
           (match z_of_integer tag_token text with
            | Error error -> Error error
            | Ok tag when Z.sign tag < 0 ->
                error_at tag_token.span malformed
                  "CONSTR tag must be a nonnegative integer"
            | Ok tag ->
                (match List.rev rest with
                 | close_token :: reversed_fields
                   when (match close_token.kind with
                         | Punctuation RParen -> true
                         | _ -> false) ->
                     let rec group_fields acc current
                         (tokens : Syntax.token list) =
                       match tokens with
                       | [] -> (
                           match current with
                           | [] -> List.rev acc
                           | _ -> List.rev (List.rev current :: acc))
                       | field_token :: tail ->
                           (match field_token.kind with
                            | Punctuation Comma ->
                                group_fields (List.rev current :: acc) [] tail
                            | _ -> group_fields acc (field_token :: current) tail)
                     in
                     let rec parse_fields reversed = function
                       | [] -> Ok (List.rev reversed)
                       | field_tokens :: tail ->
                           (match parse_constr_field field_tokens with
                            | Error error -> Error error
                            | Ok field -> parse_fields (field :: reversed) tail)
                     in
                     let field_groups =
                       group_fields [] [] (List.rev reversed_fields)
                     in
                     (match identifier_of_token name_token, parse_fields [] field_groups with
                      | Error error, _ | _, Error error -> Error error
                      | Ok name, Ok constr_fields ->
                          Ok
                            ({ node = Constr (name, tag, constr_fields);
                               span = span_of_tokens type_token close_token }
                             : type_declaration))
                 | token :: _ ->
                     error_at token.span malformed "TYPE CONSTR requires ')'"
                 | [] ->
                     error_at type_token.span malformed "TYPE CONSTR requires ')'"))
       | _ ->
           error_at tag_token.span malformed
             "TYPE CONSTR requires a nonnegative integer tag")
  | token :: _ ->
      error_at token.span malformed
        "malformed TYPE ... AS CONSTR declaration"
  | [] ->
      error_at
        { start = { filename = ""; line = 1; column = 1 };
          stop = { filename = ""; line = 1; column = 1 } }
        malformed "malformed TYPE ... AS CONSTR declaration"

let parse_list_type_declaration tokens =
  match tokens with
  | type_token :: name_token :: as_token :: list_token :: of_token
    :: element_token :: max_token :: bound_tokens
    when is_keyword Syntax.Type type_token
        && is_keyword Syntax.As as_token
        && is_keyword Syntax.List list_token
        && is_keyword Syntax.Of of_token
        && is_keyword Syntax.Max max_token ->
      (match identifier_of_token name_token, type_name_of_token element_token,
             parse_bound bound_tokens with
       | Error error, _, _ | _, Error error, _ | _, _, Error error ->
           Error error
       | Ok name, Ok element, Ok (bound, bound_span) ->
           let last =
             match List.rev bound_tokens with
             | token :: _ -> token
             | [] -> max_token
           in
           Ok
             ({ node = List (name, element, bound, bound_span);
                span = span_of_tokens type_token last }
              : type_declaration))
  | token :: _ ->
      error_at token.span malformed "malformed TYPE ... AS LIST declaration"
  | [] ->
      error_at
        { start = { filename = ""; line = 1; column = 1 };
          stop = { filename = ""; line = 1; column = 1 } }
        malformed "malformed TYPE ... AS LIST declaration"

let parse lines index =
  if index < 0 || index >= Array.length lines then
    error_at (eof_span (filename_of_lines (Array.to_list lines))
                (Array.to_list lines))
      malformed "type declaration index is out of range"
  else
    let tokens = line_tokens lines.(index) in
    match tokens with
    | _ :: _ :: _ when List.exists (is_keyword Syntax.Enum) tokens ->
        parse_enum_type_declaration tokens
        |> Result.map (fun declaration -> declaration, index + 1)
    | _ :: _ :: _ when List.exists (is_keyword Syntax.Record) tokens ->
        parse_record_type_declaration lines index
    | _ :: _ :: _ when List.exists (is_keyword Syntax.Constr) tokens ->
        parse_constr_type_declaration tokens
        |> Result.map (fun declaration -> declaration, index + 1)
    | _ ->
        parse_list_type_declaration tokens
        |> Result.map (fun declaration -> declaration, index + 1)

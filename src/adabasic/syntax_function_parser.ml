open Syntax
open Syntax_ast

type expression_parser =
  fallback:Syntax.span ->
  Syntax.token list ->
  (Syntax_ast.expr, Syntax.error) result

let malformed = "ABAS-E2111"
let invalid_body = "ABAS-E2112"
let missing_return = "ABAS-E2113"
let duplicate_return = "ABAS-E2114"
let missing_end = "ABAS-E2115"

let error_at span code message = Error { code; message; span }

let line_tokens line = Syntax.logical_tokens line

let is_keyword keyword (token : Syntax.token) =
  match token.kind with
  | Keyword actual -> actual = keyword
  | _ -> false

let span_of_tokens (first : Syntax.token) (last : Syntax.token) =
  { start = first.span.start; stop = last.span.stop }

let identifier_of_token (token : Syntax.token) =
  match token.kind with
  | Identifier spelling -> Ok ({ spelling; span = token.span } : identifier)
  | _ -> error_at token.span malformed "FUNCTION parameter requires an identifier"

let type_name_of_token (token : Syntax.token) =
  match token.kind with
  | Identifier spelling -> Ok ({ spelling; span = token.span } : type_name)
  | _ -> error_at token.span malformed "FUNCTION declaration requires a type name"

let eof_span lines =
  match Array.to_list lines |> List.rev with
  | { physical_spans = span :: _; _ } :: _ -> span
  | _ ->
      let position = { filename = ""; line = 1; column = 1 } in
      { start = position; stop = position }

let is_end_function tokens =
  match tokens with
  | [ end_token; function_token ] ->
      is_keyword End end_token && is_keyword Function function_token
  | _ -> false

let parse_parameters tokens =
  let rec loop reversed = function
    | [] -> Ok (List.rev reversed)
    | name_token :: as_token :: type_token :: rest
      when is_keyword As as_token ->
        (match identifier_of_token name_token, type_name_of_token type_token with
         | Error error, _ | _, Error error -> Error error
         | Ok name, Ok type_name ->
             let parameter =
               { name; type_name; span = span_of_tokens name_token type_token }
             in
             (match rest with
              | [] -> Ok (List.rev (parameter :: reversed))
              | comma :: tail ->
                  (match comma.kind with
                   | Punctuation Comma ->
                       (match tail with
                        | [] ->
                            error_at comma.span malformed
                              "trailing comma in FUNCTION parameter list"
                        | _ -> loop (parameter :: reversed) tail)
                   | _ ->
                       error_at comma.span malformed
                         "FUNCTION parameters require comma separators")))
    | token :: _ ->
        error_at token.span malformed
          "malformed FUNCTION parameter list"
  in
  loop [] tokens

let parse_header tokens =
  match tokens with
  | function_token :: name_token :: open_token :: rest
    when is_keyword Function function_token ->
      (match open_token.kind with
       | Punctuation LParen ->
           let rec parameters reversed = function
             | [] ->
                 let span =
                   match List.rev (open_token :: rest) with
                   | token :: _ -> token.span
                   | [] -> open_token.span
                 in
                 error_at span malformed
                   "FUNCTION requires ')' after parameters"
             | (close_token : Syntax.token) :: after_close
               when close_token.kind = Syntax.Punctuation Syntax.RParen ->
                 let parameter_tokens = List.rev reversed in
                 (match parse_parameters parameter_tokens with
                  | Error error -> Error error
                  | Ok parameters ->
                      (match after_close with
                       | as_token :: return_type :: [] when
                           is_keyword As as_token ->
                           (match type_name_of_token return_type with
                            | Error error -> Error error
                            | Ok return_type ->
                                (match identifier_of_token name_token with
                                 | Error error -> Error error
                                 | Ok name ->
                                     Ok
                                       (function_token, name, parameters,
                                        return_type)))
                       | [] ->
                           error_at close_token.span malformed
                             "FUNCTION requires AS and a return type"
                       | as_token :: []
                         when is_keyword As as_token ->
                           error_at as_token.span malformed
                             "FUNCTION requires a return type after AS"
                       | token :: _
                         when is_keyword As token ->
                           error_at token.span malformed
                             "FUNCTION requires exactly one return type"
                       | token :: _ ->
                           error_at token.span malformed
                             "FUNCTION requires AS before the return type"))
             | token :: tail ->
                 parameters (token :: reversed) tail
           in
           parameters [] rest
       | _ ->
           error_at open_token.span malformed
             "FUNCTION requires '(' before parameters")
  | token :: _ ->
      error_at token.span malformed
        "FUNCTION requires a name, parameter list, and return type"
  | [] ->
      error_at
        { start = { filename = ""; line = 1; column = 1 };
          stop = { filename = ""; line = 1; column = 1 } }
        malformed "FUNCTION requires a name, parameter list, and return type"

let parse lines ~index ~parse_expression =
  let header = lines.(index) in
  match parse_header (line_tokens header) with
  | Error error -> Error error
  | Ok (function_token, name, parameters, return_type) ->
      let rec body cursor return_value =
        if cursor >= Array.length lines then
          error_at (eof_span lines) missing_end "FUNCTION requires END FUNCTION"
        else
          let line = lines.(cursor) in
          let tokens = line_tokens line in
          if is_end_function tokens then
            (match return_value with
             | None ->
                 error_at function_token.span missing_return
                   "FUNCTION requires exactly one RETURN expression"
             | Some (return_expression, return_span) ->
                 let end_token =
                   match List.rev tokens with
                   | token :: _ -> token
                   | [] -> function_token
                 in
                 Ok
                   ( { name; parameters; return_type; return_expression;
                       return_span;
                       span = span_of_tokens function_token end_token },
                     cursor + 1 ))
          else
            match tokens with
            | return_token :: expression
              when is_keyword Return return_token ->
                (match return_value with
                 | Some _ ->
                     error_at return_token.span duplicate_return
                       "FUNCTION must contain exactly one RETURN expression"
                 | None ->
                     (match expression with
                      | [] ->
                          error_at return_token.span missing_return
                            "RETURN requires an expression"
                      | _ ->
                          (match
                             parse_expression ~fallback:return_token.span expression
                           with
                           | Error error -> Error error
                           | Ok return_expression ->
                               body (cursor + 1)
                                 (Some
                                    ( return_expression,
                                      { start = return_token.span.start;
                                        stop = return_expression.span.stop })))))
            | token :: _ when is_keyword End token ->
                error_at token.span missing_end "expected END FUNCTION"
            | token :: _
              when is_keyword Validator token || is_keyword Function token ->
                error_at token.span missing_end "expected END FUNCTION"
            | token :: _ ->
                error_at token.span invalid_body
                  "FUNCTION bodies permit only one RETURN expression"
            | [] ->
                error_at function_token.span invalid_body
                  "FUNCTION bodies permit only one RETURN expression"
      in
      body (index + 1) None

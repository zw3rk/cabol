open Syntax
open Syntax_ast

type parse_block =
  Syntax.logical_line array -> int ->
  (Syntax_ast.item list * int, Syntax.error) result

let error_at span code message = Error { code; message; span }

let is_keyword keyword (token : Syntax.token) =
  match token.kind with
  | Keyword actual -> actual = keyword
  | _ -> false

let token_is_operator operator (token : Syntax.token) =
  match token.kind with
  | Operator actual -> actual = operator
  | _ -> false

let first_token tokens =
  match tokens with
  | token :: _ -> Some token
  | [] -> None

let line_tokens line = Syntax.logical_tokens line

let span_of_tokens (first : Syntax.token) (last : Syntax.token) : Syntax.span =
  { start = first.span.start; stop = last.span.stop }

let point_at_stop span = { start = span.stop; stop = span.stop }

let identifier_of_token (token : Syntax.token) : (identifier, error) result =
  match token.kind with
  | Identifier spelling -> Ok ({ spelling; span = token.span } : identifier)
  | Keyword Sum -> Ok ({ spelling = "SUM"; span = token.span } : identifier)
  | _ -> error_at token.span "ABAS-E2101" "expected an identifier"

let block_of_items ~fallback items =
  match items with
  | first :: rest ->
      let last =
        match List.rev rest with
        | last :: _ -> last
        | [] -> first
      in
      let span_of_item = function
        | Declaration declaration -> declaration.span
        | Statement statement -> statement.span
      in
      Ok
        { items;
          span = { start = (span_of_item first).start;
                   stop = (span_of_item last).stop } }
  | [] -> error_at fallback "ABAS-E2101" "expected a non-empty block"

let parse_live_iterable ~for_token rest =
  let missing (token : Syntax.token) code message =
    error_at token.span code message
  in
  let parse_bound (transaction : Syntax.token) (bound : Syntax.token) =
    match bound.kind with
    | Integer spelling ->
        let value = Z.of_string spelling in
        if Z.sign value <= 0 then
          if Z.equal value Z.zero then
            error_at bound.span "ABAS-A4G-BOUND-ZERO"
              "transaction output bound must be greater than zero"
          else
            error_at bound.span "ABAS-A4G-BOUND-NEGATIVE"
              "transaction output bound must be positive"
        else if not (Z.fits_int value) then
          error_at bound.span "ABAS-A4G-BOUND-TOO-LARGE"
            "transaction output bound is outside the supported integer range"
        else
          Ok
            ({ node = Transaction_outputs (Some value, bound.span);
               span = span_of_tokens transaction bound } : expr)
    | _ ->
        error_at bound.span "ABAS-A4G-BOUND-INTEGER"
          "transaction output bound must be an integer"
  in
  match rest with
  | transaction :: after_transaction when is_keyword Transaction transaction ->
      (match after_transaction with
       | [] ->
           missing transaction "ABAS-A4G-MISSING-OUTPUTS"
             "TRANSACTION requires OUTPUTS"
       | outputs :: _ when not (is_keyword Outputs outputs) ->
           missing outputs "ABAS-A4G-MISSING-OUTPUTS" "expected OUTPUTS"
       | outputs :: after_outputs ->
           match after_outputs with
            | [] ->
                (* Ruling 23: a missing UP TO reads the whole list.
                   A token that is not UP stays ABAS-A4G-MISSING-UP. *)
                Ok
                  ({ node = Transaction_outputs (None, outputs.span);
                     span = span_of_tokens transaction outputs } : expr)
            | up :: _ when not (is_keyword Up up) ->
                missing up "ABAS-A4G-MISSING-UP" "expected UP"
            | up :: after_up ->
                match after_up with
                 | [] -> missing up "ABAS-A4G-MISSING-TO" "expected TO"
                 | to_token :: _ when not (is_keyword To to_token) ->
                     missing to_token "ABAS-A4G-MISSING-TO" "expected TO"
                 | to_token :: after_to ->
                     match after_to with
                      | [] ->
                          missing to_token "ABAS-A4G-MISSING-BOUND"
                            "expected an integer bound"
                      | minus :: bound :: _extra
                        when token_is_operator Syntax.Minus minus ->
                          (match bound.kind with
                           | Syntax.Integer _ ->
                               error_at
                                 { start = minus.span.start; stop = bound.span.stop }
                                 "ABAS-A4G-BOUND-NEGATIVE"
                                 "transaction output bound must be positive"
                           | _ ->
                               error_at bound.span "ABAS-A4G-BOUND-INTEGER"
                                 "transaction output bound must be an integer")
                      | bound :: extra ->
                          match parse_bound transaction bound with
                           | Error error -> Error error
                           | Ok _ when extra <> [] ->
                               (match extra with
                                | token :: _ ->
                                    error_at token.span "ABAS-A4G-EXTRA-ITERABLE"
                                      "unexpected token after transaction output bound"
                                | [] ->
                                    error_at bound.span "ABAS-A4G-EXTRA-ITERABLE"
                                      "unexpected token after transaction output bound")
                           | Ok iterable -> Ok iterable)
  | [] ->
      missing for_token "ABAS-A4G-ITERABLE"
        "FOR EACH requires an iterable expression"
  | token :: _ -> error_at token.span "ABAS-E2101" "malformed FOR EACH iterable"

let parse ~lines ~index ~eof ~parse_block =
  let line = lines.(index) in
  let tokens = line_tokens line in
  let close_loop (for_token : Syntax.token) (name : identifier)
      (iterable : expr) =
    let next_code =
      match iterable.node with
      | Transaction_outputs _ -> "ABAS-A4G-NEXT-MISMATCH"
      | _ -> "ABAS-E2101"
    in
    match parse_block lines (index + 1) with
    | Error error -> Error error
    | Ok (items, next_index) ->
        if items = [] then
          error_at for_token.span "ABAS-E2101"
            "FOR EACH requires a non-empty body"
        else if next_index >= Array.length lines then
          error_at eof next_code
            (Printf.sprintf "FOR EACH requires NEXT %s" name.spelling)
        else
          let next_tokens = line_tokens lines.(next_index) in
          let next_error message =
            match first_token next_tokens with
            | Some token -> error_at token.span next_code message
            | None -> error_at eof next_code message
          in
          match next_tokens with
          | [ next_token; next_name ] when is_keyword Next next_token ->
              (match identifier_of_token next_name with
               | Error error -> Error error
               | Ok next_name ->
                   if not
                       (String.equal (String.lowercase_ascii name.spelling)
                          (String.lowercase_ascii next_name.spelling))
                   then
                     error_at next_token.span next_code
                       (Printf.sprintf "NEXT names %S, expected %S"
                          next_name.spelling name.spelling)
                   else
                     (match block_of_items ~fallback:for_token.span items with
                      | Error error -> Error error
                      | Ok body ->
                          Ok
                            ({ leading = []; trailing = None; node = For_each (name, iterable, body);
                               span = { start = for_token.span.start;
                                        stop = next_name.span.stop } },
                             next_index + 1)))
          | next_token :: _ when is_keyword Next next_token ->
              next_error "NEXT requires the matching loop identifier"
          | _ ->
              next_error
                (Printf.sprintf "FOR EACH requires NEXT %s" name.spelling)
  in
  match tokens with
  | for_token :: each_token :: name_token :: after_name
    when is_keyword For for_token && is_keyword Each each_token ->
      (match identifier_of_token name_token with
       | Error error -> Error error
       | Ok name ->
           let split_at_in tokens =
             let rec loop before = function
               | [] -> None
               | token :: rest when is_keyword In token ->
                   Some (List.rev before, token, rest)
               | token :: rest -> loop (token :: before) rest
             in
             loop [] tokens
           in
           (match split_at_in after_name with
            | None ->
                error_at name_token.span "ABAS-E2101"
                  "FOR EACH requires IN and an iterable expression"
            | Some (token :: _, _, _) ->
                error_at token.span "ABAS-E2101"
                  "FOR EACH requires IN immediately after the loop identifier"
            | Some ([], in_token, expression_tokens) ->
                if List.exists
                    (fun token -> is_keyword Transaction token)
                    expression_tokens
                then
                  (match parse_live_iterable ~for_token expression_tokens with
                   | Error error -> Error error
                   | Ok iterable -> close_loop for_token name iterable)
                else
                  (match
                     Syntax_expression_parser.parse_full_expression
                       ~fallback:(point_at_stop in_token.span) expression_tokens
                   with
                   | Error error -> Error error
                   | Ok iterable -> close_loop for_token name iterable)))
  | for_token :: each_token :: []
    when is_keyword For for_token && is_keyword Each each_token ->
      error_at each_token.span "ABAS-E2101"
        "FOR EACH requires a loop identifier"
  | for_token :: rest when is_keyword For for_token ->
      (match rest with
       | token :: _ -> error_at token.span "ABAS-E2101" "FOR requires EACH"
       | [] -> error_at for_token.span "ABAS-E2101" "FOR requires EACH")
  | token :: _ -> error_at token.span "ABAS-E2101" "expected FOR"
  | [] -> error_at eof "ABAS-E2101" "expected FOR"

open Syntax
open Syntax_ast

type error = Syntax.error

let malformed = "ABAS-E2101"

let error_at span code message = Error { code; message; span }

let point_at_stop span = { start = span.stop; stop = span.stop }

let make_expr (node : expr_node) (span : Syntax.span) : expr = { node; span }

let token_is_operator operator (token : Syntax.token) =
  match token.kind with
  | Operator actual -> actual = operator
  | _ -> false

let token_is_in (token : Syntax.token) =
  match token.kind with
  | Keyword In -> true
  | _ -> false

let token_is_not (token : Syntax.token) =
  match token.kind with
  | Keyword Not -> true
  | _ -> false

(* Lane M-A: MOD is a soft keyword. It is the modulo operator only when it
   appears in multiplicative-operator position; anywhere else it stays an
   ordinary identifier, so a program that already names a binding [MOD]
   keeps parsing exactly as before. *)
let token_is_mod (token : Syntax.token) =
  match token.kind with
  | Identifier spelling -> String.equal (String.uppercase_ascii spelling) "MOD"
  | _ -> false

let z_of_integer (token : Syntax.token) text =
  try Ok (Z.of_string text) with
  | Z.Overflow ->
      error_at token.span malformed "integer literal is out of range"

let operator_of_token (token : Syntax.token) =
  match token.kind with
  | Operator Star -> Some Multiply
  | Operator Slash -> Some Divide
  | Operator Plus -> Some Add
  | Operator Minus -> Some Subtract
  | Operator Equal -> Some Equal
  | Operator Not_equal -> Some Not_equal
  | Operator Less -> Some Less
  | Operator Less_equal -> Some Less_equal
  | Operator Greater -> Some Greater
  | Operator Greater_equal -> Some Greater_equal
  | _ -> None

let logical_operator_of_token (token : Syntax.token) =
  match token.kind with
  | Keyword And -> Some And
  | Keyword Or -> Some Or
  | _ -> None

let comparison_operator = function
  | Equal | Not_equal | Less | Less_equal | Greater | Greater_equal -> true
  | Multiply | Divide | Mod | Add | Subtract | And | Or -> false

let rec parse_expression ~fallback (tokens : Syntax.token list) =
  parse_or ~fallback tokens

and parse_or ~fallback tokens =
  let rec loop left rest =
    match rest with
    | token :: tail ->
        (match logical_operator_of_token token with
         | Some Or ->
             (match parse_and ~fallback:(point_at_stop token.span) tail with
              | Error error -> Error error
              | Ok (right, after) ->
                  let expression =
                    make_expr (Binary (Or, left, right))
                      { start = left.span.start; stop = right.span.stop }
                  in
                  loop expression after)
         | _ -> Ok (left, rest))
    | [] -> Ok (left, rest)
  in
  match parse_and ~fallback tokens with
  | Error error -> Error error
  | Ok (left, rest) -> loop left rest

and parse_and ~fallback tokens =
  let rec loop left rest =
    match rest with
    | token :: tail ->
        (match logical_operator_of_token token with
         | Some And ->
             (match parse_membership ~fallback:(point_at_stop token.span) tail with
              | Error error -> Error error
              | Ok (right, after) ->
                  let expression =
                    make_expr (Binary (And, left, right))
                      { start = left.span.start; stop = right.span.stop }
                  in
                  loop expression after)
         | _ -> Ok (left, rest))
    | [] -> Ok (left, rest)
  in
  match parse_membership ~fallback tokens with
  | Error error -> Error error
  | Ok (left, rest) -> loop left rest

and parse_membership ~fallback tokens =
  match parse_comparison ~fallback tokens with
  | Error error -> Error error
  | Ok (left, rest) ->
      (match rest with
       | token :: tail when token_is_in token ->
           (match parse_comparison ~fallback:(point_at_stop token.span) tail with
            | Error error -> Error error
            | Ok (right, after) ->
                (match after with
                 | next :: _ when token_is_in next ->
                     error_at next.span malformed
                       "an expression may contain only one IN membership"
                 | _ ->
                     Ok
                       (make_expr (Membership (left, right))
                          { start = left.span.start; stop = right.span.stop },
                        after)))
       | _ -> Ok (left, rest))

and parse_comparison ~fallback tokens =
  match parse_additive ~fallback tokens with
  | Error error -> Error error
  | Ok (left, rest) ->
      (match rest with
       | token :: tail ->
           (match operator_of_token token with
            | Some operator when comparison_operator operator ->
                (match parse_additive ~fallback:(point_at_stop token.span) tail with
                 | Error error -> Error error
                 | Ok (right, after) ->
                     (match after with
                      | next :: _ when
                          (match operator_of_token next with
                           | Some op -> comparison_operator op
                           | None -> false) ->
                          error_at next.span malformed
                            "an expression may contain only one comparison"
                      | _ ->
                          Ok
                            (make_expr (Binary (operator, left, right))
                               { start = left.span.start; stop = right.span.stop },
                             after)))
            | _ -> Ok (left, rest))
       | [] -> Ok (left, rest))

and parse_additive ~fallback tokens =
  let rec loop left rest =
    match rest with
    | token :: tail ->
        (match operator_of_token token with
         | Some (Add as operator) | Some (Subtract as operator) ->
             (match parse_multiplicative ~fallback:(point_at_stop token.span) tail with
              | Error error -> Error error
              | Ok (right, after) ->
                  let expression =
                    make_expr (Binary (operator, left, right))
                      { start = left.span.start; stop = right.span.stop }
                  in
                  loop expression after)
         | _ -> Ok (left, rest))
    | [] -> Ok (left, rest)
  in
  match parse_multiplicative ~fallback tokens with
  | Error error -> Error error
  | Ok (left, rest) -> loop left rest

and parse_multiplicative ~fallback tokens =
  let rec loop left rest =
    match rest with
    | token :: tail ->
        (match operator_of_token token with
         | Some (Multiply as operator) | Some (Divide as operator) ->
             (match parse_unary ~fallback:(point_at_stop token.span) tail with
              | Error error -> Error error
              | Ok (right, after) ->
                  let expression =
                    make_expr (Binary (operator, left, right))
                      { start = left.span.start; stop = right.span.stop }
                  in
                  loop expression after)
         | _ when token_is_mod token ->
             (match parse_unary ~fallback:(point_at_stop token.span) tail with
              | Error error -> Error error
              | Ok (right, after) ->
                  let expression =
                    make_expr (Binary (Mod, left, right))
                      { start = left.span.start; stop = right.span.stop }
                  in
                  loop expression after)
         | _ -> Ok (left, rest))
    | [] -> Ok (left, rest)
  in
  match parse_unary ~fallback tokens with
  | Error error -> Error error
  | Ok (left, rest) -> loop left rest

and parse_unary ~fallback tokens =
  match tokens with
  | minus :: ({ kind = Integer text; _ } as integer) :: tail
    when token_is_operator Minus minus ->
      (match z_of_integer integer text with
       | Error error -> Error error
       | Ok value ->
           Ok
             (make_expr (Integer (Z.neg value))
                { start = minus.span.start; stop = integer.span.stop },
              tail))
  | token :: tail when token_is_operator Minus token ->
      (match parse_unary ~fallback:(point_at_stop token.span) tail with
       | Error error -> Error error
       | Ok (expression, rest) ->
           Ok
             (make_expr (Unary (Negate, expression))
                { start = token.span.start; stop = expression.span.stop },
              rest))
  | token :: tail when token_is_operator Plus token ->
      (match parse_unary ~fallback:(point_at_stop token.span) tail with
       | Error error -> Error error
       | Ok (expression, rest) ->
           Ok
             (make_expr (Unary (Positive, expression))
                { start = token.span.start; stop = expression.span.stop },
              rest))
  | token :: tail when token_is_not token ->
      (match parse_unary ~fallback:(point_at_stop token.span) tail with
       | Error error -> Error error
       | Ok (expression, rest) ->
           Ok
             (make_expr (Unary (Not, expression))
                { start = token.span.start; stop = expression.span.stop },
              rest))
  | _ -> parse_primary ~fallback tokens

and parse_postfix ~fallback (base : expr) (tokens : Syntax.token list) =
  match tokens with
  | dot :: field_token :: rest
    when (match dot.kind with
          | Punctuation Dot -> true
          | _ -> false) ->
      (match field_token.kind with
       | Identifier spelling ->
           let field : Syntax_ast.identifier =
             { spelling; span = field_token.span }
           in
           parse_postfix ~fallback
             (make_expr (Field_projection (base, field))
                { start = base.span.start; stop = field.span.stop })
             rest
       | _ -> error_at field_token.span malformed "expected an identifier")
  | _ -> Ok (base, tokens)

and parse_call_arguments (open_token : Syntax.token)
    (tokens : Syntax.token list) =
  let rec arguments reversed = function
    | (close : Syntax.token) :: rest when
        (match close.kind with
         | Punctuation RParen -> true
         | _ -> false) ->
        Ok (List.rev reversed, close, rest)
    | remaining ->
        (match parse_expression ~fallback:open_token.span remaining with
         | Error error -> Error error
         | Ok (argument, after) ->
             (match after with
              | (close : Syntax.token) :: rest
                when
                  (match close.kind with
                   | Punctuation RParen -> true
                   | _ -> false) ->
                  Ok (List.rev (argument :: reversed), close, rest)
              | (comma : Syntax.token) :: rest ->
                  (match comma.kind with
                   | Punctuation Comma ->
                       (match rest with
                        | [] ->
                            error_at comma.span malformed
                              "call requires an expression after ','"
                        | next :: _ ->
                            (match next.kind with
                             | Punctuation RParen ->
                                 error_at comma.span malformed
                                   "call requires an expression after ','"
                             | _ -> arguments (argument :: reversed) rest))
                   | _ ->
                       error_at comma.span malformed
                         "call arguments require comma separators")
              | [] ->
                  error_at open_token.span malformed
                    "expected ')' to close call"))
  in
  arguments [] tokens

and parse_primary ~fallback (tokens : Syntax.token list) =
  match tokens with
  | [] -> error_at fallback malformed "expected an expression"
  | token :: rest ->
      let finish base after = parse_postfix ~fallback base after in
      let identifier_primary spelling =
        let identifier : Syntax_ast.identifier = { spelling; span = token.span } in
        match rest with
        | open_token :: after_open ->
            (match open_token.kind with
             | Punctuation LParen ->
                 (match parse_call_arguments open_token after_open with
                  | Error error -> Error error
                  | Ok (arguments, close_token, after) ->
                      finish
                        (make_expr (Call (identifier, arguments))
                           { start = token.span.start; stop = close_token.span.stop })
                        after)
             | _ -> finish (make_expr (Identifier identifier) token.span) rest)
        | [] -> finish (make_expr (Identifier identifier) token.span) rest
      in
      (match token.kind with
       | Integer text ->
           (match z_of_integer token text with
            | Error error -> Error error
            | Ok value -> finish (make_expr (Integer value) token.span) rest)
       | String value -> finish (make_expr (String value) token.span) rest
       | Identifier spelling -> identifier_primary spelling
       | Keyword Sum -> identifier_primary "SUM"
       | Keyword True -> finish (make_expr (Boolean true) token.span) rest
       | Keyword False -> finish (make_expr (Boolean false) token.span) rest
       | Punctuation LParen ->
           (match parse_expression ~fallback:token.span rest with
            | Error error -> Error error
            | Ok (expression, after) ->
                (match after with
                 | close :: tail when
                     (match close.kind with
                      | Punctuation RParen -> true
                      | _ -> false) ->
                     finish
                       (make_expr (Parenthesized expression)
                          { start = token.span.start; stop = close.span.stop })
                       tail
                 | next :: _ ->
                     error_at next.span malformed
                       "expected ')' to close parenthesized expression"
                 | [] ->
                     error_at token.span malformed
                       "expected ')' to close parenthesized expression"))
       | _ -> error_at token.span malformed "expected an expression")

let parse_full_expression ~fallback tokens =
  match parse_expression ~fallback tokens with
  | Error error -> Error error
  | Ok (expression, []) -> Ok expression
  | Ok (_, token :: _) ->
      error_at token.span malformed "unexpected token in expression"

let parse_literal ~fallback (tokens : Syntax.token list) =
  match tokens with
  | [ { kind = Integer text; span } as token ] ->
      (match z_of_integer token text with
       | Error error -> Error error
       | Ok value -> Ok (Integer_literal value, span))
  | [ { kind = String value; span } ] -> Ok (String_literal value, span)
  | [ { kind = Keyword True; span } ] -> Ok (Boolean_literal true, span)
  | [ { kind = Keyword False; span } ] -> Ok (Boolean_literal false, span)
  | [ { kind = Identifier spelling; span } ] ->
      Ok (Enum_constructor_literal { spelling; span }, span)
  | [ minus; ({ kind = Integer text; _ } as integer) ]
    when token_is_operator Minus minus ->
      (match z_of_integer integer text with
       | Error error -> Error error
       | Ok value ->
           Ok
             (Integer_literal (Z.neg value),
              { start = minus.span.start; stop = integer.span.stop }))
  | token :: _ ->
      error_at token.span malformed
        "CASE expects an integer, boolean, or string literal"
  | [] -> error_at fallback malformed "CASE expects a literal"

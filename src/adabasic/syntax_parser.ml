open Syntax
open Syntax_ast

module String_map = Map.Make (String)

type error = Syntax.error

let malformed = "ABAS-E2101"
let duplicate_declaration = "ABAS-E2102"
let undefined_identifier = "ABAS-E2103"
let unreachable_statement = "ABAS-E2104"
let missing_terminal = "ABAS-E2105"

let error_to_string = Syntax.error_to_string

let error_at span code message = Error { code; message; span }

let token_span token = Syntax.token_span token

let span_of_tokens first last =
  { start = (token_span first).start; stop = (token_span last).stop }

let span_of_expr first (expr : expr) =
  { start = (token_span first).start; stop = expr.span.stop }

let point_at_stop span = { start = span.stop; stop = span.stop }

let make_expr (node : expr_node) (span : Syntax.span) : expr = { node; span }

let first_token (tokens : Syntax.token list) =
  match tokens with
  | token :: _ -> Some token
  | [] -> None

(** Last token of a non-empty list, or [None]. Used wherever a block/case
    terminator is expected but the line could in principle be empty, so the
    caller can fall back to a located [malformed] error instead of asserting. *)
let last_token (tokens : Syntax.token list) =
  match List.rev tokens with
  | token :: _ -> Some token
  | [] -> None

let token_is_operator operator (token : Syntax.token) =
  match token.kind with
  | Operator actual -> actual = operator
  | _ -> false

let is_keyword keyword (token : Syntax.token) =
  match token with
  | { kind = Keyword actual; _ } -> actual = keyword
  | _ -> false

let identifier_of_token (token : Syntax.token) : (identifier, error) result =
  match token.kind with
  | Identifier spelling -> Ok ({ spelling; span = token.span } : identifier)
  | _ ->
      error_at token.span malformed
        "expected an identifier"

let type_name_of_token (token : Syntax.token) : (type_name, error) result =
  match token.kind with
  | Identifier spelling -> Ok ({ spelling; span = token.span } : type_name)
  | _ ->
      error_at token.span malformed
        "expected a type name"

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

let first_token_span tokens =
  first_token_span_with (match first_token tokens with
    | Some token -> token.span.start.filename
    | None -> "") [] tokens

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

let comparison_operator = function
  | Equal | Not_equal | Less | Less_equal | Greater | Greater_equal -> true
  | Multiply | Divide | Add | Subtract -> false

let rec parse_expression ~fallback (tokens : Syntax.token list) =
  parse_comparison ~fallback tokens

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
  | _ -> parse_primary ~fallback tokens

and parse_postfix ~fallback (base : expr) (tokens : Syntax.token list) =
  match tokens with
  | dot :: field_token :: rest
    when (match dot.kind with
          | Punctuation Dot -> true
          | _ -> false) ->
      (match identifier_of_token field_token with
       | Error error -> Error error
       | Ok field ->
           parse_postfix ~fallback
             (make_expr (Field_projection (base, field))
                { start = base.span.start; stop = field.span.stop })
             rest)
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
      (match token.kind with
       | Integer text ->
           (match z_of_integer token text with
            | Error error -> Error error
            | Ok value -> finish (make_expr (Integer value) token.span) rest)
       | String value -> finish (make_expr (String value) token.span) rest
       | Identifier spelling ->
           let identifier : Syntax_ast.identifier =
             { spelling; span = token.span }
           in
           (match rest with
            | open_token :: after_open ->
                (match open_token.kind with
                 | Punctuation LParen ->
                     (match
                        parse_call_arguments open_token after_open
                      with
                      | Error error -> Error error
                      | Ok (arguments, close_token, after) ->
                          finish
                            (make_expr (Call (identifier, arguments))
                               { start = token.span.start;
                                 stop = close_token.span.stop })
                            after)
                 | _ ->
                     finish (make_expr (Identifier identifier) token.span) rest)
            | [] -> finish (make_expr (Identifier identifier) token.span) rest)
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
      Ok
        (Enum_constructor_literal { spelling; span }, span)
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

let split_at_keyword keyword (tokens : Syntax.token list) =
  let rec loop before = function
    | [] -> None
    | token :: rest when is_keyword keyword token ->
        Some (List.rev before, token, rest)
    | token :: rest -> loop (token :: before) rest
  in
  loop [] tokens

let parse_declaration (tokens : Syntax.token list) =
  match tokens with
  | dim :: name :: as_token :: type_token :: [] when
      is_keyword Syntax.Dim dim && is_keyword Syntax.As as_token ->
      (match identifier_of_token name, type_name_of_token type_token with
       | Error error, _ | _, Error error -> Error error
       | Ok name, Ok type_name ->
           Ok
             (Declaration
                { node = Dim (name, type_name);
                  span = span_of_tokens dim type_token }))
  | let_token :: name :: equal :: rhs when
      is_keyword Syntax.Let let_token
      && token_is_operator Syntax.Equal equal ->
      (match identifier_of_token name,
             parse_full_expression ~fallback:(point_at_stop equal.span) rhs with
       | Error error, _ | _, Error error -> Error error
       | Ok name, Ok value ->
           Ok
             (Declaration
                { node = Let (name, value);
                  span = span_of_expr let_token value }))
  | const_token :: name :: equal :: rhs when
      is_keyword Syntax.Const const_token
      && token_is_operator Syntax.Equal equal ->
      (match identifier_of_token name,
             parse_full_expression ~fallback:(point_at_stop equal.span) rhs with
       | Error error, _ | _, Error error -> Error error
       | Ok name, Ok value ->
           Ok
             (Declaration
                { node = Const (name, value);
                  span = span_of_expr const_token value }))
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

let parse_assignment (tokens : Syntax.token list) =
  match tokens with
  | name_token :: equal :: rhs when token_is_operator Syntax.Equal equal ->
     (match identifier_of_token name_token,
            parse_full_expression ~fallback:(point_at_stop equal.span) rhs with
      | Error error, _ | _, Error error -> Error error
      | Ok name, Ok value ->
          Ok
            (Statement
               { node = Assign (name, value);
                 span = span_of_expr name_token value }))
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

let parse_require (tokens : Syntax.token list) =
  match tokens with
  | require :: expression when is_keyword Syntax.Require require ->
      (match parse_full_expression ~fallback:(point_at_stop require.span) expression with
       | Error error -> Error error
       | Ok value ->
           Ok
             (Statement
                { node = Require value;
                  span = span_of_expr require value }))
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

let parse_reject (tokens : Syntax.token list) =
  match tokens with
  | reject :: [ { kind = String message; span } ]
    when is_keyword Syntax.Reject reject ->
      Ok
        (Statement
           { node = Reject message;
             span = { start = reject.span.start; stop = span.stop } })
  | reject :: _ when is_keyword Syntax.Reject reject ->
      error_at reject.span malformed "REJECT requires one string message"
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

let parse_accept (tokens : Syntax.token list) =
  match tokens with
  | [ accept ] when is_keyword Syntax.Accept accept ->
      Ok (Statement { node = Accept; span = accept.span })
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

let parse_if_head ~fallback (tokens : Syntax.token list) =
  match tokens with
  | if_token :: rest when is_keyword Syntax.If if_token ->
      (match split_at_keyword Then rest with
       | None -> error_at if_token.span malformed "IF requires THEN"
       | Some (condition_tokens, then_token, []) ->
           (match
              parse_full_expression ~fallback:(point_at_stop then_token.span)
                condition_tokens with
            | Error error -> Error error
            | Ok condition -> Ok (if_token, condition, then_token))
       | Some (_, token, _) ->
           error_at token.span malformed
             "IF THEN must be the final part of the opening line")
  | token :: _ -> error_at token.span malformed "expected IF"
  | [] -> error_at fallback malformed "expected IF"

let is_end_if tokens =
  match tokens with
  | [ end_token; if_token ] ->
      is_keyword Syntax.End end_token && is_keyword Syntax.If if_token
  | _ -> false

let is_end_select tokens =
  match tokens with
  | [ end_token; select_token ] ->
      is_keyword Syntax.End end_token && is_keyword Syntax.Select select_token
  | _ -> false

let is_else tokens =
  match tokens with
  | [ token ] -> is_keyword Syntax.Else token
  | _ -> false

let is_case tokens =
  match tokens with
  | case_token :: _ -> is_keyword Syntax.Case case_token
  | _ -> false

let is_case_else tokens =
  match tokens with
  | [ case_token; else_token ] ->
      is_keyword Syntax.Case case_token && is_keyword Syntax.Else else_token
  | _ -> false

let is_structural tokens =
  is_else tokens || is_end_if tokens || is_end_select tokens || is_case tokens

let line_tokens line = Syntax.logical_tokens line

let span_of_item = function
  | Declaration declaration -> declaration.span
  | Statement statement -> statement.span

(** Build a block from a non-empty item list, spanning the first item's start
    to the last item's stop. *)
let block_of_items ~fallback items =
 match items with
 | first :: rest ->
      let stop =
        match List.rev rest with
        | last :: _ -> (span_of_item last).stop
        | [] -> (span_of_item first).stop
      in
      Ok { items; span = { start = (span_of_item first).start; stop } }
  | [] -> error_at fallback malformed "expected a non-empty block"

let rec statement_terminal = function
  | { node = Accept | Reject _; _ } -> true
  | { node = Assign _; _ } -> false
  | { node = If (_, then_block, else_block); _ } ->
      block_terminal then_block && block_terminal else_block
  | { node = Select (_, cases, default_arm); _ } ->
      List.for_all
        (fun (case_arm : case_arm) -> block_terminal case_arm.body)
        cases
      &&
      (match default_arm with
       | Some arm -> block_terminal arm.body
       | None -> false)
  | { node = Require _; _ } -> false

and block_terminal block =
  match List.rev block.items with
  | Statement statement :: _ -> statement_terminal statement
  | _ -> false

let item_terminal = function
  | Statement statement -> statement_terminal statement
  | Declaration _ -> false

let parse_item ~fallback line : (item, error) result =
  let tokens = line_tokens line in
  match first_token tokens with
  | Some ({ kind = Keyword Syntax.Dim; _ } | { kind = Keyword Syntax.Let; _ }
         | { kind = Keyword Syntax.Const; _ }) ->
      (match parse_declaration tokens with
       | Ok item -> Ok item
       | Error error when error.code <> "" -> Error error
       | Error _ ->
           error_at (first_token_span tokens) malformed
             "malformed declaration")
  | Some { kind = Keyword Syntax.Require; _ } ->
      (match parse_require tokens with
       | Ok item -> Ok item
       | Error error when error.code <> "" -> Error error
       | Error _ ->
           error_at (first_token_span tokens) malformed
             "malformed REQUIRE")
  | Some { kind = Keyword Syntax.Accept; _ } ->
      (match parse_accept tokens with
       | Ok item -> Ok item
       | Error _ ->
           error_at (first_token_span tokens) malformed
             "ACCEPT takes no operands")
  | Some { kind = Keyword Syntax.Reject; _ } -> parse_reject tokens
  | Some { kind = Identifier _; _ } ->
      (match parse_assignment tokens with
       | Ok item -> Ok item
       | Error error when error.code <> "" -> Error error
       | Error _ ->
           error_at (first_token_span tokens) malformed
             "malformed assignment")
  | Some { kind = Keyword Syntax.If; _ } ->
      error_at (first_token_span tokens) malformed
        "IF is parsed with its following block"
  | Some token ->
      error_at token.span malformed "expected a declaration or statement"
  | None -> error_at fallback malformed "expected a declaration or statement"

type stop =
  | Stop_none
  | Stop_else
  | Stop_if_or_else
  | Stop_case_or_select_end

let unexpected_structural (token : Syntax.token) =
  { code = malformed; message = "unexpected block terminator"; span = token.span }

let rec parse_block lines index stop =
  let rec collect acc index =
    if index >= Array.length lines then Ok (List.rev acc, index)
    else
      let line = lines.(index) in
      let tokens = line_tokens line in
      if
        (match stop with
         | Stop_else -> is_else tokens || is_end_if tokens
         | Stop_if_or_else -> is_else tokens || is_end_if tokens
         | Stop_case_or_select_end ->
             is_case tokens || is_end_select tokens
         | Stop_none -> false)
      then Ok (List.rev acc, index)
      else
        match first_token tokens with
        | Some token when is_structural tokens -> Error (unexpected_structural token)
        | _ ->
            (match first_token tokens with
             | Some { kind = Keyword Syntax.If; _ } ->
                 (match parse_if lines index with
                  | Error error -> Error error
                  | Ok (statement, next) ->
                      if List.exists item_terminal acc then
                        error_at statement.span unreachable_statement
                          "unreachable statement after terminal"
                      else collect (Statement statement :: acc) next)
             | Some { kind = Keyword Syntax.Select; _ } ->
                 (match parse_select lines index with
                  | Error error -> Error error
                  | Ok (statement, next) ->
                      if List.exists item_terminal acc then
                        error_at statement.span unreachable_statement
                          "unreachable statement after terminal"
                      else collect (Statement statement :: acc) next)
             | _ ->
                 (match
                    parse_item
                      ~fallback:
                        (eof_span (filename_of_lines (Array.to_list lines))
                           [line])
                      line with
                  | Error error -> Error error
                  | Ok item ->
                      if List.exists item_terminal acc then
                        error_at (span_of_item item) unreachable_statement
                          "unreachable statement after terminal"
                      else collect (item :: acc) (index + 1)))
  in
  collect [] index

and parse_if lines index : (statement * int, error) result =
  let line = lines.(index) in
  match
    parse_if_head
      ~fallback:
        (eof_span (filename_of_lines (Array.to_list lines)) [line])
      (line_tokens line) with
  | Error error -> Error error
  | Ok (if_token, condition, _) ->
      (match parse_block lines (index + 1) Stop_else with
       | Error error -> Error error
       | Ok (then_items, else_index) ->
           if else_index >= Array.length lines then
             error_at (eof_span (filename_of_lines (Array.to_list lines))
                         (Array.to_list lines)) malformed
               "IF requires ELSE and END IF"
           else if not (is_else (line_tokens lines.(else_index))) then
             error_at
               (first_token_span (line_tokens lines.(else_index)))
               malformed "IF requires ELSE"
           else
             (match parse_block lines (else_index + 1) Stop_if_or_else with
              | Error error -> Error error
              | Ok (else_items, end_index) ->
                  if end_index >= Array.length lines then
                    error_at (eof_span (filename_of_lines (Array.to_list lines))
                               (Array.to_list lines)) malformed
                      "IF requires END IF"
                  else if not (is_end_if (line_tokens lines.(end_index))) then
                    error_at
                      (first_token_span (line_tokens lines.(end_index)))
                      malformed "IF requires END IF"
                  else
                    if then_items = [] then
                      error_at if_token.span malformed
                        "IF THEN requires a non-empty block"
                    else if else_items = [] then
                      error_at
                        (first_token_span (line_tokens lines.(else_index)))
                        malformed "IF ELSE requires a non-empty block"
                    else
                      (match
                         block_of_items ~fallback:if_token.span then_items,
                         block_of_items
                           ~fallback:(first_token_span
                                        (line_tokens lines.(else_index)))
                           else_items with
                       | Error error, _ | _, Error error -> Error error
                       | Ok then_block, Ok else_block ->
                           let end_tokens = line_tokens lines.(end_index) in
                           let end_token =
                             match last_token end_tokens with
                             | Some token -> token
                             | None -> if_token
                           in
                           Ok
                             (({ node = If (condition, then_block, else_block);
                                span = span_of_tokens if_token end_token } :
                               statement),
                              end_index + 1))))

and parse_select lines index : (statement * int, error) result =
  let line = lines.(index) in
  let tokens = line_tokens line in
  match tokens with
  | select_token :: case_token :: expression
    when is_keyword Syntax.Select select_token
         && is_keyword Syntax.Case case_token ->
      (match
         parse_full_expression ~fallback:(point_at_stop case_token.span)
           expression with
       | Error error -> Error error
       | Ok scrutinee ->
           parse_case_arms lines (index + 1) select_token scrutinee [])
  | token :: _ -> error_at token.span malformed "SELECT requires CASE expression"
  | [] ->
      error_at
        (eof_span (filename_of_lines [line]) [line])
        malformed "SELECT requires CASE expression"

and parse_case_arms lines index select_token scrutinee reversed_cases :
    (statement * int, error) result =
  if index >= Array.length lines then
    error_at (eof_span (filename_of_lines (Array.to_list lines))
                (Array.to_list lines)) malformed
      "SELECT CASE requires END SELECT"
  else
    let line = lines.(index) in
    let tokens = line_tokens line in
    if is_case_else tokens then
      if reversed_cases = [] then
        error_at (first_token_span tokens) malformed
          "SELECT CASE requires at least one CASE literal arm"
      else
        (match parse_block lines (index + 1) Stop_case_or_select_end with
         | Error error -> Error error
         | Ok (items, end_index) ->
             if items = [] then
               error_at (first_token_span tokens) malformed
                 "CASE ELSE requires a non-empty block"
             else if end_index >= Array.length lines then
               error_at (eof_span (filename_of_lines (Array.to_list lines))
                           (Array.to_list lines)) malformed
                 "SELECT CASE requires END SELECT"
             else if not (is_end_select (line_tokens lines.(end_index))) then
               error_at
                 (first_token_span (line_tokens lines.(end_index)))
                 malformed "SELECT CASE requires END SELECT"
             else
              (match
                 block_of_items ~fallback:(first_token_span tokens) items with
               | Error error -> Error error
               | Ok body ->
                   let end_tokens = line_tokens lines.(end_index) in
                   let end_token =
                     match last_token end_tokens with
                     | Some token -> token
                     | None -> select_token
                   in
                   let else_start =
                     match first_token tokens with
                     | Some token -> token.span.start
                     | None -> select_token.span.start
                   in
                   let else_arm =
                     { body; span = { start = else_start; stop = body.span.stop } }
                   in
                   let cases = List.rev reversed_cases in
                   Ok
                     ({ node = Select (scrutinee, cases, Some else_arm);
                        span = span_of_tokens select_token end_token },
                      end_index + 1)))
    else if is_end_select tokens then
      if reversed_cases = [] then
        error_at (first_token_span tokens) malformed
          "SELECT CASE requires at least one CASE literal arm"
      else
        let end_token =
          match last_token tokens with
          | Some token -> token
          | None -> select_token
        in
        Ok
          ({ node = Select (scrutinee, List.rev reversed_cases, None);
             span = span_of_tokens select_token end_token },
            index + 1)
    else if is_case tokens then
      (match tokens with
       | case_token :: pattern_tokens ->
           (match parse_literal ~fallback:(point_at_stop case_token.span)
                    pattern_tokens with
            | Error error -> Error error
            | Ok (pattern, _) ->
                (match parse_block lines (index + 1) Stop_case_or_select_end with
                 | Error error -> Error error
                 | Ok (items, next_index) ->
                     if items = [] then
                       error_at case_token.span malformed
                         "CASE requires a non-empty block"
                     else
                       (match
                          block_of_items ~fallback:case_token.span items with
                        | Error error -> Error error
                        | Ok body ->
                            let arm =
                              { pattern;
                                body;
                                span =
                                  { start = case_token.span.start;
                                    stop = body.span.stop } }
                            in
                            parse_case_arms lines next_index select_token
                              scrutinee (arm :: reversed_cases))))
       | [] ->
           error_at select_token.span malformed
             "SELECT CASE expects CASE literal, CASE ELSE, or END SELECT")
    else
      (match first_token tokens with
       | Some token ->
           error_at token.span malformed
             "SELECT CASE expects CASE literal, CASE ELSE, or END SELECT"
       | None ->
           error_at select_token.span malformed
             "SELECT CASE expects CASE literal, CASE ELSE, or END SELECT")

let declaration_name = function
  | Dim (name, _) | Let (name, _) | Const (name, _) -> name

let rec collect_items declared = function
  | [] -> Ok declared
  | Declaration declaration :: rest ->
      let name = declaration_name declaration.node in
      let key = String.lowercase_ascii name.spelling in
      if String_map.mem key declared then
        error_at name.span duplicate_declaration
          (Printf.sprintf "duplicate declaration %S" name.spelling)
      else collect_items (String_map.add key () declared) rest
  | Statement statement :: rest ->
      (match collect_statement declared statement.node with
       | Error error -> Error error
       | Ok declared -> collect_items declared rest)

and collect_statement declared = function
  | Require _ | Accept | Reject _ | Assign _ -> Ok declared
  | If (_, then_block, else_block) ->
      (match collect_items declared then_block.items with
       | Error error -> Error error
       | Ok declared -> collect_items declared else_block.items)
  | Select (_, cases, otherwise) ->
      let rec collect_cases declared = function
        | [] ->
           (match otherwise with
            | None -> Ok declared
            | Some arm -> collect_items declared arm.body.items)
        | (arm : case_arm) :: rest ->
           (match collect_items declared arm.body.items with
            | Error error -> Error error
            | Ok declared -> collect_cases declared rest)
      in
      collect_cases declared cases

let rec validate_items declared = function
  | [] -> Ok ()
  | Declaration declaration :: rest ->
      (match declaration.node with
       | Dim _ -> validate_items declared rest
       | Let (_, expression) | Const (_, expression) ->
          (match validate_expr declared expression with
           | Error error -> Error error
           | Ok () -> validate_items declared rest))
  | Statement statement :: rest ->
      (match validate_statement declared statement.node with
       | Error error -> Error error
       | Ok () -> validate_items declared rest)

and validate_statement declared = function
  | Require expression -> validate_expr declared expression
  | Accept | Reject _ -> Ok ()
  | Assign (_, expression) -> validate_expr declared expression
  | If (condition, then_block, else_block) ->
      (match validate_expr declared condition with
       | Error error -> Error error
       | Ok () ->
          (match validate_items declared then_block.items with
           | Error error -> Error error
           | Ok () -> validate_items declared else_block.items))
  | Select (scrutinee, cases, otherwise) ->
      (match validate_expr declared scrutinee with
       | Error error -> Error error
       | Ok () ->
          let rec validate_cases = function
            | [] ->
                (match otherwise with
                 | None -> Ok ()
                 | Some arm -> validate_items declared arm.body.items)
            | (arm : case_arm) :: rest ->
                (match validate_items declared arm.body.items with
                 | Error error -> Error error
                 | Ok () -> validate_cases rest)
          in
          validate_cases cases)

and validate_expr declared expression =
  match expression.node with
  | Integer _ | Boolean _ | String _ -> Ok ()
  | Identifier name ->
      let key = String.lowercase_ascii name.spelling in
      if String_map.mem key declared then Ok ()
      else
        error_at name.span undefined_identifier
          (Printf.sprintf "undefined identifier %S" name.spelling)
  | Field_projection (expression, _) ->
      validate_expr declared expression
  | Call (_, arguments) ->
      let rec validate_arguments = function
        | [] -> Ok ()
        | argument :: rest ->
            (match validate_expr declared argument with
             | Error error -> Error error
             | Ok () -> validate_arguments rest)
      in
      validate_arguments arguments
  | Parenthesized expression | Unary (_, expression) ->
      validate_expr declared expression
  | Binary (_, left, right) ->
      (match validate_expr declared left with
       | Error error -> Error error
       | Ok () -> validate_expr declared right)

let validate program =
  match collect_items String_map.empty program.items with
  | Error error -> Error error
  | Ok declared ->
      (match validate_items declared program.items with
       | Error error -> Error error
       | Ok () -> Ok program)

let is_end_validator tokens =
 match tokens with
 | [ end_token; validator_token ] ->
     is_keyword Syntax.End end_token && is_keyword Syntax.Validator validator_token
 | _ -> false

let is_end_contract tokens =
 match tokens with
 | [ end_token; contract_token ] ->
     is_keyword Syntax.End end_token && is_keyword Syntax.Contract contract_token
 | _ -> false

let parse_target_line (line : Syntax.logical_line) =
 match line_tokens line with
 | target_token :: provider :: dot :: version :: [] ->
     if is_keyword Syntax.Target target_token then
       (match provider.kind, dot.kind, version.kind with
        | Syntax.Identifier provider_name, Syntax.Punctuation Syntax.Dot,
          Syntax.Identifier version_name ->
            Ok
              { Syntax_ast.spelling = provider_name ^ "." ^ version_name;
                span = span_of_tokens target_token version }
        | _ ->
            error_at target_token.span malformed
              "TARGET requires a dotted target name")
     else error_at target_token.span malformed "expected TARGET"
 | token :: _ -> error_at token.span malformed "TARGET requires a dotted target name"
 | [] ->
     error_at (eof_span (filename_of_lines [ line ]) [ line ]) malformed
       "TARGET requires a dotted target name"

let purpose_of_token (token : Syntax.token) : (Syntax_ast.purpose, error) result =
 match token.kind with
 | Syntax.Identifier spelling ->
     let identifier : Syntax_ast.identifier = { spelling; span = token.span } in
     (match String.uppercase_ascii spelling with
      | "SPENDING" -> Ok Syntax_ast.Spending
      | "MINTING" -> Ok Syntax_ast.Minting
      | "CERTIFYING" -> Ok Syntax_ast.Certifying
      | "REWARDING" -> Ok Syntax_ast.Rewarding
      | "VOTING" -> Ok Syntax_ast.Voting
      | "PROPOSING" -> Ok Syntax_ast.Proposing
      | _ -> Ok (Syntax_ast.Unsupported_purpose identifier))
 | _ ->
     error_at token.span malformed
       "expected a validator purpose (SPENDING, MINTING, CERTIFYING, REWARDING, VOTING, or PROPOSING)"

let parse_parameter_line (line : Syntax.logical_line) :
    (Syntax_ast.parameter, error) result =
 match line_tokens line with
 | parameter_token :: name_token :: as_token :: type_token :: []
   when is_keyword Syntax.Parameter parameter_token
        && is_keyword Syntax.As as_token ->
     (match identifier_of_token name_token, type_name_of_token type_token with
      | Error error, _ | _, Error error -> Error error
      | Ok name, Ok type_name ->
          Ok
            { Syntax_ast.name; type_name;
              span = span_of_tokens parameter_token type_token })
 | token :: _ ->
     error_at token.span malformed "malformed PARAMETER declaration"
 | [] ->
     error_at (eof_span (filename_of_lines [ line ]) [ line ]) malformed
       "malformed PARAMETER declaration"

let parse_canonical_validator lines index =
  let filename = filename_of_lines (Array.to_list lines) in
 let header = lines.(index) in
 match line_tokens header with
 | validator_token :: name_token :: purpose_token :: []
   when is_keyword Syntax.Validator validator_token ->
     (match identifier_of_token name_token with
      | Error error -> Error error
      | Ok name ->
          (match purpose_of_token purpose_token with
           | Error error -> Error error
           | Ok purpose ->
             let rec parameters cursor reversed =
               if cursor >= Array.length lines then
                 error_at (eof_span filename (Array.to_list lines)) malformed
                   "VALIDATOR requires END VALIDATOR"
               else
                 let candidate = lines.(cursor) in
                 match line_tokens candidate with
                 | parameter_token :: _ when
                     is_keyword Syntax.Parameter parameter_token ->
                     (match parse_parameter_line candidate with
                      | Error error -> Error error
                      | Ok parameter ->
                          parameters (cursor + 1) (parameter :: reversed))
                 | _ -> Ok (cursor, List.rev reversed)
             in
             (match parameters (index + 1) [] with
           | Error error -> Error error
           | Ok (body_start, parameters) ->
               let rec find_end cursor =
                 if cursor >= Array.length lines then None
                 else if is_end_validator (line_tokens lines.(cursor)) then
                   Some cursor
                 else find_end (cursor + 1)
               in
               (match find_end body_start with
                | None ->
                    error_at
                      (eof_span filename (Array.to_list lines)) malformed
                      "VALIDATOR requires END VALIDATOR"
                | Some end_index ->
                    let body_lines =
                      Array.sub lines body_start (end_index - body_start)
                    in
                    (match parse_block body_lines 0 Stop_none with
                     | Error error -> Error error
                     | Ok (items, body_index) ->
                         if body_index <> Array.length body_lines then
                           error_at
                             (first_token_span
                                (line_tokens body_lines.(body_index)))
                             malformed "unexpected validator body source"
                         else
                           let end_tokens = line_tokens lines.(end_index) in
                           let end_token =
                             match last_token end_tokens with
                             | Some token -> token
                             | None -> validator_token
                           in
                           Ok
                             ( {
                                 Syntax_ast.name;
                                 purpose;
                                 parameters;
                                 items;
                                 span = span_of_tokens validator_token end_token;
                               },
                               end_index + 1 ))))))
 | token :: _ ->
     error_at token.span malformed
       "VALIDATOR requires a name and purpose"
 | [] ->
     error_at (eof_span filename [ header ]) malformed
       "VALIDATOR requires a name and purpose"

let parse_canonical_contract lines header_token name =
  let filename = filename_of_lines (Array.to_list lines) in
 let array = lines in
 let parse_after_target target =
   let rec declarations cursor reversed =
     if cursor >= Array.length array then
       error_at (eof_span filename (Array.to_list array)) malformed
         "CONTRACT requires VALIDATOR and END CONTRACT"
     else
       let current = line_tokens array.(cursor) in
       match first_token current with
       | Some token when is_keyword Syntax.Type token ->
           (match Syntax_type_parser.parse array cursor with
            | Error error -> Error error
            | Ok (declaration, next) ->
                declarations next (declaration :: reversed))
       | _ -> functions cursor [] (List.rev reversed)
   and functions cursor reversed type_declarations =
     if cursor >= Array.length array then
       error_at (eof_span filename (Array.to_list array)) malformed
         "CONTRACT requires VALIDATOR and END CONTRACT"
     else
       let current = line_tokens array.(cursor) in
       match first_token current with
       | Some token when is_keyword Syntax.Function token ->
           (match
              Syntax_function_parser.parse array ~index:cursor
                ~parse_expression:parse_full_expression
            with
            | Error error -> Error error
            | Ok (function_declaration, next) ->
                functions next (function_declaration :: reversed)
                  type_declarations)
       | _ -> validators cursor [] type_declarations (List.rev reversed)
   and validators cursor reversed type_declarations functions =
     if cursor >= Array.length array then
       error_at (eof_span filename (Array.to_list array)) malformed
         "CONTRACT requires END CONTRACT"
     else
       let current = line_tokens array.(cursor) in
       if is_end_contract current then
         if reversed = [] then
           error_at (first_token_span current) malformed
             "CONTRACT requires at least one VALIDATOR"
         else
           let end_token =
             match last_token current with
             | Some token -> token
             | None -> header_token
           in
           Ok (List.rev reversed, type_declarations, functions, cursor, end_token)
       else
         match first_token current with
         | Some token when is_keyword Syntax.Validator token ->
             (match parse_canonical_validator array cursor with
              | Error error -> Error error
              | Ok (validator, next) ->
                  validators next (validator :: reversed) type_declarations
                    functions)
         | Some token ->
             error_at token.span malformed
               "expected VALIDATOR or END CONTRACT"
         | None ->
             error_at (eof_span filename [ array.(cursor) ]) malformed
               "expected VALIDATOR or END CONTRACT"
   in
   match declarations 2 [] with
   | Error error -> Error error
   | Ok (validators, type_declarations, functions, end_index, end_token) ->
       if end_index <> Array.length array - 1 then
         error_at
           (first_token_span_with filename (Array.to_list array)
              (line_tokens array.(end_index + 1)))
           malformed "unexpected trailing source"
       else
         let envelope =
           { kind = Contract; name;
             span = { start = header_token.span.start; stop = name.span.stop } }
         in
         Ok
           { envelope; items = [];
             span = { start = header_token.span.start; stop = end_token.span.stop };
             target = Some target; type_declarations; functions; validators }
 in
 if Array.length array < 2 then
   error_at (eof_span filename (Array.to_list array)) malformed
     "CONTRACT requires TARGET and VALIDATOR"
 else
   match parse_target_line array.(1) with
   | Error error -> Error error
   | Ok target -> parse_after_target target

let line_starts_with_keyword keyword line =
  match line_tokens line with
  | token :: _ -> is_keyword keyword token
  | [] -> false

let parse_lines ~filename lines =
  let lines =
    lines
    |> List.filter (fun line -> Syntax.logical_tokens line <> [])
    |> Array.of_list
  in
  if Array.length lines = 0 then
    error_at (eof_span filename []) malformed "expected PROGRAM or CONTRACT"
  else
    let first = line_tokens lines.(0) in
    match first with
    | envelope_token :: name_token :: [] ->
        let kind =
          match envelope_token.kind with
          | Keyword Syntax.Program -> Some Program
          | Keyword Syntax.Contract -> Some Contract
          | _ -> None
        in
        (match kind, identifier_of_token name_token with
         | None, _ ->
             error_at envelope_token.span malformed
               "expected PROGRAM or CONTRACT envelope"
         | _, Error error -> Error error
         | Some Contract, Ok name when
             Array.length lines > 1
             && line_starts_with_keyword Syntax.Target lines.(1) ->
             parse_canonical_contract lines envelope_token name
         | Some kind, Ok name ->
             (match parse_block lines 1 Stop_none with
              | Error error -> Error error
              | Ok (items, index) ->
                  if index <> Array.length lines then
                    error_at
                      (first_token_span (line_tokens lines.(index)))
                      malformed "unexpected trailing source"
                  else
                    let last =
                      match List.rev items with
                      | item :: _ -> span_of_item item
                      | [] -> name.span
                    in
                    let envelope =
                      { kind;
                        name;
                        span =
                          { start = envelope_token.span.start;
                            stop = name.span.stop } }
                    in
                    let program =
                      { envelope; items;
                        span =
                          { start = envelope_token.span.start; stop = last.stop };
                        target = None; type_declarations = []; functions = [];
                        validators = [] }
                    in
                    (match validate program with
                     | Error error -> Error error
                     | Ok program ->
                         if items = [] then
                           error_at program.span missing_terminal
                             "top-level program must terminate with ACCEPT or REJECT"
                         else
                           (match block_of_items ~fallback:program.span items with
                            | Error error -> Error error
                            | Ok block ->
                                if not (block_terminal block) then
                                  error_at program.span missing_terminal
                                    "top-level program must terminate with ACCEPT or REJECT"
                                else Ok program))))
    | envelope_token :: _ ->
        error_at envelope_token.span malformed
          "expected PROGRAM or CONTRACT envelope"
    | [] ->
        error_at
          { start = { filename; line = 1; column = 1 };
            stop = { filename; line = 1; column = 1 } }
          malformed "expected PROGRAM or CONTRACT envelope"

let parse ~filename source =
  match Syntax.lex ~filename source with
  | Error error -> Error error
  | Ok lines -> parse_lines ~filename lines

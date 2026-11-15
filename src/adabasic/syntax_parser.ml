open Syntax
open Syntax_ast

type error = Syntax.error

let malformed = "ABAS-E2101"
let unreachable_statement = "ABAS-E2104"
let missing_terminal = "ABAS-E2105"

let error_to_string = Syntax.error_to_string

let error_at span code message = Error { code; message; span }

module Expression_parser = Syntax_expression_parser

let token_span token = Syntax.token_span token

let span_of_tokens first last =
  { start = (token_span first).start; stop = (token_span last).stop }

let span_of_expr first (expr : expr) =
  { start = (token_span first).start; stop = expr.span.stop }

let point_at_stop span = { start = span.stop; stop = span.stop }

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
  | Keyword Syntax.Sum -> Ok ({ spelling = "SUM"; span = token.span } : identifier)
  | _ ->
      error_at token.span malformed
        "expected an identifier"

let is_sum_token (token : Syntax.token) =
  match token.kind with
  | Identifier spelling -> String.uppercase_ascii spelling = "SUM"
  | Keyword Syntax.Sum -> true
  | _ -> false

let type_name_of_token (token : Syntax.token) : (type_name, error) result =
  match token.kind with
  | Identifier spelling
    when String.uppercase_ascii spelling = "VARIANT" ->
      Error (Syntax_nongoal.variant_type_error token)
  | Identifier spelling -> Ok ({ spelling; span = token.span } : type_name)
  | _ ->
      error_at token.span malformed
        "expected a type name"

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
                { leading = []; trailing = None; node = Dim (name, type_name);
                  span = span_of_tokens dim type_token }))
  (* Route landing 2026-10-03 lane QR-A: [DIM name AS Type = expr] — the
     locked fixture's typed local with an initializer. The initializer keeps
     the DIM head exactly; a DIM line without `=` keeps the pre-lock
     4-token shape above, and any other trailing junk still falls through to
     the caller's malformed-declaration error. *)
  | dim :: name :: as_token :: type_token :: equal :: rhs when
      is_keyword Syntax.Dim dim && is_keyword Syntax.As as_token
      && token_is_operator Syntax.Equal equal ->
      (match identifier_of_token name, type_name_of_token type_token,
             Expression_parser.parse_full_expression
               ~fallback:(point_at_stop equal.span) rhs with
       | Error error, _, _ | _, Error error, _ | _, _, Error error ->
           Error error
       | Ok name, Ok type_name, Ok value ->
           Ok
             (Declaration
                { leading = []; trailing = None; node = Dim_init (name, type_name, value);
                  span = span_of_expr dim value }))
  | let_token :: name :: equal :: rhs when
      is_keyword Syntax.Let let_token
      && token_is_operator Syntax.Equal equal ->
      (match identifier_of_token name,
             Expression_parser.parse_full_expression
               ~fallback:(point_at_stop equal.span) rhs with
       | Error error, _ | _, Error error -> Error error
       | Ok name, Ok value ->
           Ok
             (Declaration
                { leading = []; trailing = None; node = Let (name, value);
                  span = span_of_expr let_token value }))
  | const_token :: name :: as_token :: type_token :: equal :: rhs when
      is_keyword Syntax.Const const_token
      && is_keyword Syntax.As as_token
      && token_is_operator Syntax.Equal equal ->
      (match identifier_of_token name, type_name_of_token type_token,
             Expression_parser.parse_full_expression
               ~fallback:(point_at_stop equal.span) rhs with
       | Error error, _, _ | _, Error error, _ | _, _, Error error ->
           Error error
       | Ok name, Ok type_name, Ok value ->
           Ok
             (Declaration
                { leading = []; trailing = None; node = Typed_const (name, type_name, value);
                  span = span_of_expr const_token value }))
  | const_token :: name :: equal :: rhs when
      is_keyword Syntax.Const const_token
      && token_is_operator Syntax.Equal equal ->
      (match identifier_of_token name,
             Expression_parser.parse_full_expression
               ~fallback:(point_at_stop equal.span) rhs with
       | Error error, _ | _, Error error -> Error error
       | Ok name, Ok value ->
           Ok
             (Declaration
                { leading = []; trailing = None; node = Const (name, value);
                  span = span_of_expr const_token value }))
  | const_token :: _ when is_keyword Syntax.Const const_token ->
      error_at const_token.span malformed
        "malformed CONST; expected CONST name = literal or CONST name AS Type = literal"
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

let parse_assignment (tokens : Syntax.token list) =
  match tokens with
  | name_token :: equal :: rhs when token_is_operator Syntax.Equal equal ->
     (match identifier_of_token name_token,
            Expression_parser.parse_full_expression
              ~fallback:(point_at_stop equal.span) rhs with
      | Error error, _ | _, Error error -> Error error
      | Ok name, Ok value ->
          Ok
            (Statement
               { leading = []; trailing = None; node = Assign (name, value);
                 span = span_of_expr name_token value }))
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

(* Lane M-A: COMPUTE is a soft keyword. [COMPUTE name AS Type = expr] is the
   typed linear arithmetic statement; any other line whose first word spells
   COMPUTE keeps following the ordinary assignment rules, so a program that
   already names a binding [COMPUTE] (or [compute]) is unaffected. An empty
   [code] signals "not this statement's shape" so the caller can fall
   through. *)
let is_compute_head (token : Syntax.token) =
  match token.kind with
  | Identifier spelling ->
      String.equal (String.uppercase_ascii spelling) "COMPUTE"
  | _ -> false

let parse_compute (tokens : Syntax.token list) =
  match tokens with
  | compute :: name :: as_token :: type_token :: equal :: rhs
    when is_compute_head compute
         && (match as_token.kind with
             | Keyword Syntax.As -> true
             | _ -> false)
         && token_is_operator Syntax.Equal equal ->
      (match identifier_of_token name, type_name_of_token type_token,
             Expression_parser.parse_full_expression
               ~fallback:(point_at_stop equal.span) rhs with
       | Error error, _, _ | _, Error error, _ | _, _, Error error ->
           Error error
       | Ok name, Ok type_name, Ok value ->
           Ok
             (Statement
                { leading = []; trailing = None; node = Compute (name, type_name, value);
                  span = span_of_expr compute value }))
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

let parse_sum (tokens : Syntax.token list) =
  match tokens with
  | sum_token :: rest when is_sum_token sum_token ->
      (match split_at_keyword Syntax.Into rest with
       | None -> error_at sum_token.span "ABAS-A4G-SUM-INTO"
                   "SUM requires INTO and an accumulator"
       | Some ([], into_token, _) ->
           error_at into_token.span "ABAS-A4G-SUM-EXPRESSION"
             "SUM requires a contribution expression"
       | Some (expression_tokens, into_token, accumulator_tokens) ->
           (match accumulator_tokens with
            | [ accumulator_token ] ->
                (match identifier_of_token accumulator_token with
                 | Error error -> Error error
                 | Ok accumulator ->
                     (match
                        Expression_parser.parse_full_expression
                          ~fallback:(point_at_stop sum_token.span)
                          expression_tokens
                      with
                      | Error error -> Error error
                      | Ok expression ->
                          Ok
                            (Statement
                               { leading = []; trailing = None; node = Sum_into (expression, accumulator);
                                 span =
                                   { start = sum_token.span.start;
                                     stop = accumulator_token.span.stop } })))
            | _ ->
                error_at into_token.span "ABAS-A4G-SUM-ACCUMULATOR"
                  "SUM INTO requires exactly one accumulator identifier"))
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

let is_has_signer_token (token : Syntax.token) =
  match token.kind with
  | Identifier spelling ->
      String.equal (String.lowercase_ascii spelling) "has_signer"
  | _ -> false

let parse_require (tokens : Syntax.token list) =
  match tokens with
  | require :: callee :: operand :: []
    when is_keyword Syntax.Require require
         && is_has_signer_token callee
         && (match operand.kind with
             | Punctuation Syntax.LParen -> false
             | _ -> true) ->
      (* REQUIRE HAS_SIGNER name is sugar for REQUIRE HAS_SIGNER(name). *)
      (match identifier_of_token operand with
       | Error error -> Error error
       | Ok name ->
           let argument : Syntax_ast.expr =
             { node = Identifier name; span = name.span }
           in
           let callee_id : Syntax_ast.identifier =
             match callee.kind with
             | Identifier spelling -> { spelling; span = callee.span }
             | _ -> { spelling = "HAS_SIGNER"; span = callee.span }
           in
           let value : Syntax_ast.expr =
             { node = Call (callee_id, [ argument ]);
               span = { start = callee.span.start; stop = name.span.stop } }
           in
           Ok
             (Statement
                { leading = []; trailing = None; node = Require value;
                  span = span_of_expr require value }))
  | require :: expression when is_keyword Syntax.Require require ->
      (match Expression_parser.parse_full_expression
               ~fallback:(point_at_stop require.span) expression with
       | Error error -> Error error
       | Ok value ->
           Ok
             (Statement
                { leading = []; trailing = None; node = Require value;
                  span = span_of_expr require value }))
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

let parse_reject (tokens : Syntax.token list) =
  match tokens with
  | reject :: [ { kind = String message; span } ]
    when is_keyword Syntax.Reject reject ->
      Ok
        (Statement
           { leading = []; trailing = None; node = Reject message;
             span = { start = reject.span.start; stop = span.stop } })
  | [ reject ] when is_keyword Syntax.Reject reject ->
      Ok
        (Statement
           { leading = []; trailing = None; node = Reject "reject";
             span = reject.span })
  | reject :: _ when is_keyword Syntax.Reject reject ->
      error_at reject.span malformed "REJECT requires one string message"
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

let parse_accept (tokens : Syntax.token list) =
  match tokens with
  | [ accept ] when is_keyword Syntax.Accept accept ->
      Ok (Statement { leading = []; trailing = None; node = Accept; span = accept.span })
  | _ -> Error { code = ""; message = ""; span = first_token_span tokens }

let parse_if_then_statement (tokens : Syntax.token list) =
  match parse_accept tokens with
  | Ok (Statement statement) -> Ok statement
  | Ok _ -> error_at (first_token_span tokens) malformed "expected a statement after THEN"
  | Error error when error.code <> "" -> Error error
  | Error _ ->
      (match parse_reject tokens with
       | Ok (Statement statement) -> Ok statement
       | Ok _ ->
           error_at (first_token_span tokens) malformed
             "expected a statement after THEN"
       | Error error when error.code <> "" -> Error error
       | Error _ ->
           (match parse_require tokens with
            | Ok (Statement statement) -> Ok statement
            | Ok _ ->
                error_at (first_token_span tokens) malformed
                  "expected a statement after THEN"
            | Error error when error.code <> "" -> Error error
            | Error _ ->
                error_at (first_token_span tokens) malformed
                  "single-line IF THEN expects ACCEPT, REJECT, or REQUIRE"))

let parse_if_head ~fallback (tokens : Syntax.token list) =
  match tokens with
  | if_token :: rest when is_keyword Syntax.If if_token ->
      (match split_at_keyword Then rest with
       | None -> error_at if_token.span malformed "IF requires THEN"
       | Some (condition_tokens, then_token, trailing) ->
           (match
              Expression_parser.parse_full_expression
                ~fallback:(point_at_stop then_token.span)
                condition_tokens with
            | Error error -> Error error
            | Ok condition -> Ok (if_token, condition, then_token, trailing))
      )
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

let is_next tokens =
  match tokens with
  | token :: _ -> is_keyword Syntax.Next token
  | _ -> false

let is_end_with tokens =
  match tokens with
  | [ end_token; with_token ] ->
      is_keyword Syntax.End end_token && is_keyword Syntax.With with_token
  | _ -> false

let is_end_match tokens =
  match tokens with
  | [ end_token; match_token ] ->
      is_keyword Syntax.End end_token && is_keyword Syntax.Match match_token
  | _ -> false

let is_when tokens =
  match tokens with
  | when_token :: _ -> is_keyword Syntax.When when_token
  | _ -> false

let is_when_other tokens =
  match tokens with
  | when_token :: other_token :: [] when is_keyword Syntax.When when_token -> (
      match other_token.kind with
      | Identifier spelling
        when String.equal (String.uppercase_ascii spelling) "OTHER" ->
          true
      | _ -> false)
  | _ -> false

let is_when_as tokens =
  match tokens with
  | when_token :: as_token :: _ :: []
    when is_keyword Syntax.When when_token && is_keyword Syntax.As as_token ->
      true
  | _ -> false

let is_structural tokens =
  is_else tokens || is_end_if tokens || is_end_select tokens || is_case tokens
  || is_next tokens || is_end_with tokens || is_end_match tokens || is_when tokens

let starts_with_end tokens =
  match tokens with
  | token :: _ -> is_keyword Syntax.End token
  | [] -> false

let is_compact_end_if (tokens : Syntax.token list) =
  match tokens with
  | [ { kind = Syntax.Identifier spelling; _ } ] ->
      String.equal (String.uppercase_ascii spelling) "ENDIF"
  | _ -> false

let is_if_boundary tokens =
  is_structural tokens || starts_with_end tokens || is_compact_end_if tokens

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
  (* Lane M-A: a COMPUTE bind never terminates; control continues past it. *)
  | { node = Compute (_, _, _); _ } -> false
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
  | { node = For_each _; _ } -> false
  | { node = Sum_into _; _ } -> false
  | { node = Require _; _ } -> false
  | { node = With_as (_, _, body); _ } -> block_terminal body
  | { node = Match_as (_, arms, default_arm); _ } ->
      List.for_all (fun (arm : match_arm) -> block_terminal arm.body) arms
      && block_terminal default_arm.body

and block_terminal block =
  match List.rev block.items with
  | Statement statement :: _ -> statement_terminal statement
  | _ -> false

let item_terminal = function
  | Statement statement -> statement_terminal statement
  | Declaration _ -> false

let parse_item ~fallback line : (item, error) result =
  let tokens = line_tokens line in
  match Syntax_nongoal.detect_statement tokens with
  | Some error -> Error error
  | None ->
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
  | Some token when is_sum_token token ->
      (match tokens with
       | _ :: { kind = Operator Equal; _ } :: _ -> parse_assignment tokens
       | _ ->
           (match parse_sum tokens with
            | Ok item -> Ok item
            | Error error when error.code <> "" -> Error error
            | Error _ ->
                error_at (first_token_span tokens) malformed "malformed SUM"))
  | Some { kind = Keyword Syntax.Accept; _ } ->
      (match parse_accept tokens with
       | Ok item -> Ok item
       | Error _ ->
           error_at (first_token_span tokens) malformed
             "ACCEPT takes no operands")
  | Some { kind = Keyword Syntax.Reject; _ } -> parse_reject tokens
  | Some { kind = Identifier _; _ } when
      (match first_token tokens with
       | Some token -> is_compute_head token
       | None -> false) ->
      (match parse_compute tokens with
       | Ok item -> Ok item
       | Error error when error.code <> "" -> Error error
       | Error _ ->
           (* Not COMPUTE's shape: the head word stays an ordinary
              identifier and the line follows the assignment rules. *)
           (match parse_assignment tokens with
            | Ok item -> Ok item
            | Error error when error.code <> "" -> Error error
            | Error _ ->
                error_at (first_token_span tokens) malformed
                  "malformed assignment; COMPUTE expects \
                   COMPUTE name AS Type = expression"))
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
  | Stop_next
  | Stop_end_with
  | Stop_when_or_end_match

let unexpected_structural (token : Syntax.token) =
  { code = malformed; message = "unexpected block terminator"; span = token.span }

(** Lane 50 (A2, W1): an unreachable statement inside an IF arm usually
    means the arm was never closed — the missing END IF reads as dead code
    after the arm's terminal. The generic message names the symptom; in an
    IF arm it must name the likely missing terminator too. All other stops
    keep the generic message. *)
let unreachable_after_terminal stop span =
  match stop with
  | Stop_else ->
      error_at span unreachable_statement
        "unreachable statement after terminal in IF arm; the IF block may be \
         missing END IF before this statement"
  | Stop_if_or_else ->
      error_at span unreachable_statement
        "unreachable statement after terminal in ELSE arm; the block may be \
         missing END IF before this statement"
  | _ -> error_at span unreachable_statement "unreachable statement after terminal"

let rec parse_block lines index stop =
  let rec collect acc index =
    if index >= Array.length lines then Ok (List.rev acc, index)
    else
      let line = lines.(index) in
      let tokens = line_tokens line in
      if
        (match stop with
         | Stop_else | Stop_if_or_else -> is_if_boundary tokens
         | Stop_case_or_select_end ->
             is_case tokens || is_end_select tokens
         | Stop_next -> is_next tokens
         | Stop_end_with -> is_end_with tokens
         | Stop_when_or_end_match -> is_when tokens || is_end_match tokens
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
                        unreachable_after_terminal stop statement.span
                      else collect (Statement statement :: acc) next)
             | Some { kind = Keyword Syntax.Select; _ } ->
                 (match parse_select lines index with
                  | Error error -> Error error
                  | Ok (statement, next) ->
                      if List.exists item_terminal acc then
                        unreachable_after_terminal stop statement.span
                      else collect (Statement statement :: acc) next)
             | Some { kind = Keyword Syntax.For; _ } ->
                 (match parse_for lines index with
                  | Error error -> Error error
                  | Ok (statement, next) ->
                      if List.exists item_terminal acc then
                        unreachable_after_terminal stop statement.span
                      else collect (Statement statement :: acc) next)
             | Some { kind = Keyword Syntax.With; _ } ->
                 (match parse_with lines index with
                  | Error error -> Error error
                  | Ok (statement, next) ->
                      if List.exists item_terminal acc then
                        unreachable_after_terminal stop statement.span
                      else collect (Statement statement :: acc) next)
             | Some { kind = Keyword Syntax.Match; _ } ->
                 (match parse_match lines index with
                  | Error error -> Error error
                  | Ok (statement, next) ->
                      if List.exists item_terminal acc then
                        unreachable_after_terminal stop statement.span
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
                        unreachable_after_terminal stop (span_of_item item)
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
  | Ok (if_token, condition, _, trailing) when trailing <> [] ->
      (match parse_if_then_statement trailing with
       | Error error -> Error error
       | Ok then_statement ->
           let end_index = index + 1 in
           if end_index >= Array.length lines then
             error_at
               (eof_span (filename_of_lines (Array.to_list lines))
                  (Array.to_list lines))
               malformed "IF requires END IF"
           else
             let end_tokens = line_tokens lines.(end_index) in
             if not (is_end_if end_tokens) then
               error_at (first_token_span end_tokens) malformed
                 "IF requires END IF"
             else
               let then_block =
                 { items = [ Statement then_statement ];
                   span = then_statement.span }
               in
               let else_block =
                 { items = []; span = then_statement.span }
               in
               let end_token =
                 match last_token end_tokens with
                 | Some token -> token
                 | None -> if_token
               in
               Ok
                 (({ leading = []; trailing = None; node = If (condition, then_block, else_block);
                     span = span_of_tokens if_token end_token } : statement),
                  end_index + 1))
  | Ok (if_token, condition, _, _) ->
      (match parse_block lines (index + 1) Stop_else with
       | Error error -> Error error
       | Ok (then_items, else_index) ->
           if else_index >= Array.length lines then
             error_at (eof_span (filename_of_lines (Array.to_list lines))
                         (Array.to_list lines)) malformed
               "IF requires END IF"
           else if is_end_if (line_tokens lines.(else_index)) then
             (* LD-A4 (lane 89): ELSE is optional; END IF stays mandatory.
                An omitted ELSE is an empty else arm — execution continues
                after END IF (block_terminal [] is false). *)
             if then_items = [] then
               error_at if_token.span malformed
                 "IF THEN requires a non-empty block"
             else
               (match block_of_items ~fallback:if_token.span then_items with
                | Error error -> Error error
                | Ok then_block ->
                    let end_tokens = line_tokens lines.(else_index) in
                    let end_token =
                      match last_token end_tokens with
                      | Some token -> token
                      | None -> if_token
                    in
                    let else_block =
                      { items = []; span = then_block.span }
                    in
                    Ok
                      (({ leading = []; trailing = None; node = If (condition, then_block, else_block);
                         span = span_of_tokens if_token end_token } : statement),
                       else_index + 1))
           else if not (is_else (line_tokens lines.(else_index))) then
             error_at
               (first_token_span (line_tokens lines.(else_index)))
               malformed "IF requires END IF (ELSE is optional)"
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
                             (({ leading = []; trailing = None; node = If (condition, then_block, else_block);
                                span = span_of_tokens if_token end_token } :
                               statement),
                                end_index + 1))))

and parse_for lines index : (statement * int, error) result =
  Syntax_for_parser.parse ~lines ~index
    ~eof:(eof_span (filename_of_lines (Array.to_list lines))
            (Array.to_list lines))
    ~parse_block:(fun lines index ->
      match parse_block lines index Stop_next with
      | Error error -> Error error
      | Ok (items, next) -> Ok (items, next))

and parse_select lines index : (statement * int, error) result =
  let line = lines.(index) in
  let tokens = line_tokens line in
  match tokens with
  | select_token :: case_token :: expression
    when is_keyword Syntax.Select select_token
         && is_keyword Syntax.Case case_token ->
      (match
         Expression_parser.parse_full_expression
           ~fallback:(point_at_stop case_token.span)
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
                     ({ leading = []; trailing = None; node = Select (scrutinee, cases, Some else_arm);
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
          ({ leading = []; trailing = None; node = Select (scrutinee, List.rev reversed_cases, None);
             span = span_of_tokens select_token end_token },
            index + 1)
    else if is_case tokens then
      (match tokens with
       | case_token :: ({ kind = Identifier _; _ } as label_token) ::
         ({ kind = Punctuation LParen; _ } as open_token) :: bind_tokens ->
           (* R-A redeemer payload binds: [CASE Label (Name AS Type, …)].
              The label becomes the constructor-literal pattern and the
              parenthesized list rides on the arm as payload binds; the arm
              body rules are unchanged. Any other CASE line keeps the exact
              literal-arm grammar below. *)
           (match parse_case_binds open_token bind_tokens with
            | Error error -> Error error
            | Ok binds ->
                (match identifier_of_token label_token with
                 | Error error -> Error error
                 | Ok label ->
                     finish_case_arm lines index select_token scrutinee
                       reversed_cases case_token
                       (Enum_constructor_literal label) binds))
       | case_token :: pattern_tokens ->
           (match Expression_parser.parse_literal
                    ~fallback:(point_at_stop case_token.span)
                    pattern_tokens with
            | Error error -> Error error
            | Ok (pattern, _) ->
                finish_case_arm lines index select_token scrutinee
                  reversed_cases case_token pattern [])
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

(* R-A: shared CASE-arm body assembly for both arm shapes. [binds] is [] for
   the plain literal arm and the parsed [Name AS Type] list for the
   [CASE Label ( … )] redeemer-payload form; block/termination rules are
   identical for both. *)
and finish_case_arm lines index select_token scrutinee reversed_cases
    case_token pattern binds :
    (statement * int, error) result =
  match parse_block lines (index + 1) Stop_case_or_select_end with
  | Error error -> Error error
  | Ok (items, next_index) ->
      if items = [] then
        error_at case_token.span malformed
          "CASE requires a non-empty block"
      else
        (match block_of_items ~fallback:case_token.span items with
         | Error error -> Error error
         | Ok body ->
             let arm =
               { pattern;
                 binds;
                 body;
                 span =
                   { start = case_token.span.start;
                     stop = body.span.stop } }
             in
             parse_case_arms lines next_index select_token
               scrutinee (arm :: reversed_cases))

(* R-A: the parenthesized bind list of [CASE Label (Name AS Type, …)].
   Binds are positional payload reads (zero-based); the list lives on one
   logical line, exactly like CONSTR field declarations. [()] is rejected —
   a label-only arm is spelled without parentheses. *)
and parse_case_binds open_token (bind_tokens : Syntax.token list) :
    (case_bind list, error) result =
  match List.rev bind_tokens with
  | { kind = Punctuation RParen; _ } :: reversed_elements ->
      (* [reversed_elements] is the bind tokens minus the closing ')' in
         reverse order; restore forward order, then group with the same
         prepend-and-reverse idiom as CONSTR field declarations. *)
      let inner = List.rev reversed_elements in
      let rec group acc current (tokens : Syntax.token list) =
        match tokens with
        | { kind = Punctuation Comma; span = comma_span; _ } :: tail ->
            if current = [] then
              error_at comma_span malformed
                "CASE bind list has an empty bind before ','"
            else group (List.rev current :: acc) [] tail
        | token :: tail -> group acc (token :: current) tail
        | [] ->
            (match current with
             | [] ->
                 error_at open_token.span malformed
                   "CASE bind list requires at least one Name AS Type bind"
             | _ -> Ok (List.rev (List.rev current :: acc)))
      in
      let rec parse_groups reversed = function
        | [] -> Ok (List.rev reversed)
        | group :: rest ->
            (match parse_case_bind open_token group with
             | Error error -> Error error
             | Ok bind -> parse_groups (bind :: reversed) rest)
      in
      (match group [] [] inner with
       | Error error -> Error error
       | Ok groups -> parse_groups [] groups)
  | token :: _ ->
      error_at token.span malformed "CASE bind list requires ')'"
  | [] ->
      error_at open_token.span malformed "CASE bind list requires ')'"

and parse_case_bind open_token (group : Syntax.token list) =
  match group with
  | [ name_token; as_token; type_token ]
    when is_keyword Syntax.As as_token ->
      (match identifier_of_token name_token, type_name_of_token type_token with
       | Error error, _ | _, Error error -> Error error
       | Ok name, Ok type_name ->
           Ok
             ({ bind_name = name; bind_type = type_name;
                span = span_of_tokens name_token type_token } : case_bind))
  | token :: _ ->
      error_at token.span malformed
        "CASE binds must be spelled Name AS Type"
  | [] ->
      error_at open_token.span malformed
        "CASE binds must be spelled Name AS Type"

and parse_with lines index : (statement * int, error) result =
  let line = lines.(index) in
  let tokens = line_tokens line in
  match tokens with
  | with_token :: rest when is_keyword Syntax.With with_token -> (
      match split_at_keyword Syntax.As rest with
      | None ->
          error_at with_token.span malformed "WITH requires AS and a type name"
      | Some (path_tokens, as_token, type_tokens) -> (
          match
            Expression_parser.parse_full_expression
              ~fallback:(point_at_stop as_token.span)
              path_tokens
          with
          | Error error -> Error error
          | Ok path -> (
              match type_tokens with
              | [ type_token ] -> (
                  match type_name_of_token type_token with
                  | Error error -> Error error
                  | Ok type_name -> (
                      match parse_block lines (index + 1) Stop_end_with with
                      | Error error -> Error error
                      | Ok (items, end_index) ->
                          if items = [] then
                            error_at with_token.span malformed
                              "WITH requires a non-empty block"
                          else if end_index >= Array.length lines then
                            error_at
                              (eof_span
                                 (filename_of_lines (Array.to_list lines))
                                 (Array.to_list lines))
                              malformed "WITH requires END WITH"
                          else if
                            not (is_end_with (line_tokens lines.(end_index)))
                          then
                            error_at
                              (first_token_span
                                 (line_tokens lines.(end_index)))
                              malformed "WITH requires END WITH"
                          else
                            (match block_of_items ~fallback:with_token.span items with
                             | Error error -> Error error
                             | Ok body ->
                                 let end_tokens = line_tokens lines.(end_index) in
                                 let end_token =
                                   match last_token end_tokens with
                                   | Some token -> token
                                   | None -> with_token
                                 in
                                 Ok
                                   ( ({ leading = []; trailing = None; node = With_as (path, type_name, body);
                                        span =
                                          span_of_tokens with_token end_token }
                                     : statement),
                                     end_index + 1 ))))
              | _ ->
                  error_at as_token.span malformed
                    "WITH requires exactly one type name after AS")))
  | token :: _ -> error_at token.span malformed "expected WITH"
  | [] ->
      error_at (eof_span (filename_of_lines [ line ]) [ line ]) malformed
        "expected WITH"

and parse_match lines index : (statement * int, error) result =
  let line = lines.(index) in
  let tokens = line_tokens line in
  match tokens with
  | match_token :: path_tokens when is_keyword Syntax.Match match_token ->
      (match
         Expression_parser.parse_full_expression
           ~fallback:(point_at_stop match_token.span)
           path_tokens with
       | Error error -> Error error
       | Ok path ->
           parse_match_arms lines (index + 1) match_token path [] None)
  | token :: _ -> error_at token.span malformed "expected MATCH"
  | [] ->
      error_at (eof_span (filename_of_lines [ line ]) [ line ]) malformed
        "expected MATCH"

and parse_match_arms lines index match_token path reversed_arms default_arm :
    (statement * int, error) result =
  if index >= Array.length lines then
    error_at (eof_span (filename_of_lines (Array.to_list lines))
                (Array.to_list lines)) malformed
      "MATCH requires WHEN OTHER and END MATCH"
  else
    let line = lines.(index) in
    let tokens = line_tokens line in
    if is_end_match tokens then
      if reversed_arms = [] then
        error_at (first_token_span tokens) malformed
          "MATCH requires at least one WHEN AS arm"
      else
        (match default_arm with
         | None ->
             error_at (first_token_span tokens) malformed
               "MATCH requires WHEN OTHER"
         | Some default_arm ->
             let end_token =
               match last_token tokens with
               | Some token -> token
               | None -> match_token
             in
             Ok
               (({ leading = []; trailing = None; node = Match_as (path, List.rev reversed_arms, default_arm);
                   span = span_of_tokens match_token end_token }
                 : statement),
                index + 1))
    else if is_when_other tokens then
      if Option.is_some default_arm then
        error_at (first_token_span tokens) malformed
          "MATCH allows only one WHEN OTHER arm"
      else
        (match parse_block lines (index + 1) Stop_when_or_end_match with
         | Error error -> Error error
         | Ok (items, next_index) ->
             if items = [] then
               error_at (first_token_span tokens) malformed
                 "WHEN OTHER requires a non-empty block"
             else
               (match block_of_items ~fallback:(first_token_span tokens) items with
                | Error error -> Error error
                | Ok body ->
                    let when_start =
                      match first_token tokens with
                      | Some token -> token.span.start
                      | None -> match_token.span.start
                    in
                    let default_arm =
                      { body;
                        span = { start = when_start; stop = body.span.stop } }
                    in
                    parse_match_arms lines next_index match_token path
                      reversed_arms (Some default_arm)))
    else if is_when_as tokens then
      if Option.is_some default_arm then
        error_at (first_token_span tokens) malformed
          "WHEN AS is not allowed after WHEN OTHER"
      else
      (match tokens with
       | when_token :: _as_token :: [ type_token ] ->
           (match type_name_of_token type_token with
            | Error error -> Error error
            | Ok type_name ->
                (match parse_block lines (index + 1) Stop_when_or_end_match with
                 | Error error -> Error error
                 | Ok (items, next_index) ->
                     if items = [] then
                       error_at when_token.span malformed
                         "WHEN AS requires a non-empty block"
                     else
                       (match block_of_items ~fallback:when_token.span items with
                        | Error error -> Error error
                        | Ok body ->
                            let arm =
                              { type_name; body;
                                span =
                                  { start = when_token.span.start;
                                    stop = body.span.stop } }
                            in
                            parse_match_arms lines next_index match_token path
                              (arm :: reversed_arms) default_arm)))
       | _ ->
           error_at (first_token_span tokens) malformed
             "WHEN AS requires exactly one type name")
    else
      (match first_token tokens with
       | Some token ->
           error_at token.span malformed
             "MATCH expects WHEN AS, WHEN OTHER, or END MATCH"
       | None ->
           error_at match_token.span malformed
             "MATCH expects WHEN AS, WHEN OTHER, or END MATCH")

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
              "TARGET requires a target name (PlutusV3 or Cardano.PlutusV3)")
     else error_at target_token.span malformed "expected TARGET"
 (* Route landing 2026-10-03 lane QR-A: the locked fixture spells the target
     undotted — `TARGET PlutusV3`. The pre-lock dotted spelling
     (`TARGET Cardano.PlutusV3`) keeps parsing unchanged; both spellings are
     gated to the same PlutusV3 target by the checker. *)
 | target_token :: version :: [] when is_keyword Syntax.Target target_token ->
     (match version.kind with
      | Syntax.Identifier version_name ->
          Ok
            { Syntax_ast.spelling = version_name;
              span = span_of_tokens target_token version }
      | _ ->
          error_at version.span malformed
            "TARGET requires a target name (PlutusV3 or Cardano.PlutusV3)")
 | token :: _ ->
     error_at token.span malformed
       "TARGET requires a target name (PlutusV3 or Cardano.PlutusV3)"
 | [] ->
     error_at (eof_span (filename_of_lines [ line ]) [ line ]) malformed
       "TARGET requires a target name (PlutusV3 or Cardano.PlutusV3)"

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
      (* EP-ADABASIC M1: `VALIDATOR V ANY` is the header spelling of the
         R2 purpose (the purpose line `ANY CONTEXT <name>` is the
         primary form). *)
      | "ANY" -> Ok Syntax_ast.Any
      | _ -> Ok (Syntax_ast.Unsupported_purpose identifier))
 | _ ->
     error_at token.span malformed
       "expected a validator purpose (SPENDING, MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING, or ANY)"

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

let is_scriptcontext_token (token : Syntax.token) =
  match token.kind with
  | Identifier spelling ->
      String.equal (String.uppercase_ascii spelling) "SCRIPTCONTEXT"
  | _ -> false

let parse_context_line (line : Syntax.logical_line) :
    (identifier, error) result =
  match line_tokens line with
  | context_token :: name_token :: as_token :: script_token :: []
    when is_keyword Syntax.Context context_token
         && is_keyword Syntax.As as_token
         && is_scriptcontext_token script_token ->
      (match identifier_of_token name_token with
       | Error error -> Error error
       | Ok name -> Ok name)
  | context_token :: _ when is_keyword Syntax.Context context_token ->
      error_at context_token.span malformed
        "malformed CONTEXT declaration; expected CONTEXT name AS SCRIPTCONTEXT"
  | token :: _ ->
      error_at token.span malformed
        "malformed CONTEXT declaration; expected CONTEXT name AS SCRIPTCONTEXT"
  | [] ->
      error_at (eof_span (filename_of_lines [ line ]) [ line ]) malformed
        "malformed CONTEXT declaration; expected CONTEXT name AS SCRIPTCONTEXT"

let parse_context_prefix (body_lines : Syntax.logical_line array) index :
    (int * identifier option, error) result =
  if index >= Array.length body_lines then Ok (index, None)
  else
    match line_tokens body_lines.(index) with
    | context_token :: _ when is_keyword Syntax.Context context_token ->
        (match parse_context_line body_lines.(index) with
         | Error error -> Error error
         | Ok name -> Ok (index + 1, Some name))
    | _ -> Ok (index, None)

let reject_parameter_with_context _filename body_lines start context =
  if Option.is_none context then Ok ()
  else
    let rec scan index =
      if index >= Array.length body_lines then Ok ()
      else
        match line_tokens body_lines.(index) with
        | parameter_token :: _ when is_keyword Syntax.Parameter parameter_token ->
            error_at parameter_token.span malformed
              "CONTEXT and PARAMETER are mutually exclusive in a validator"
        | _ -> scan (index + 1)
    in
    scan start

(* Route landing 2026-10-03 lane QR-A: the locked fixture puts the validator
   purpose on its own indented line — [SPENDING CONTEXT Ctx]. Only the
   SPENDING purpose line is sanctioned (ABA-20: non-spending purposes are a
   recorded gap and are never accepted by analogy); the line fixes both the
   purpose and the context name. [None] means "not a purpose line" so the
   caller can point at the real problem.

   Gap-closure 2026-10-03 lane X-R: the rewarding purpose joins the line —
   [REWARDING CONTEXT Ctx] (mirroring the SPENDING carrier exactly) fixes the
   purpose to Rewarding and opens the rewarding boundary (WO-XR-adabasic).

   Residual-closure 2026-10-05 stage R3 lane MA: the minting purpose joins
   the line — [MINTING CONTEXT Ctx] (mirroring the same carrier) fixes the
   purpose to Minting and opens the minting boundary (WO-R3-MA; the ABA-20
   "never by analogy" DON'T is superseded by this sanction).
   Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the governance
   purposes join the line — [CERTIFYING CONTEXT Ctx], [VOTING CONTEXT Ctx],
   and [PROPOSING CONTEXT Ctx] (mirroring the same carrier) fix the purpose
   to Certifying / Voting / Proposing and open the governance boundaries
   (WO-R3-XA; a purpose line is never accepted for a word outside the six
   script purposes).
   R3-XA fix round: the ABAS-E2280 branch that used to close this function
   was removed — once all six purpose words mapped in both steps the branch
   was unreachable dead code (no input could reach it), so the two
   word→purpose steps are folded into one and the refusal is gone; the
   purpose-line refusals are the malformed / dangling purpose-line shapes
   (ABAS-E2101 and the malformed-shape messages). *)
let validator_purpose_word (token : Syntax.token) :
    Syntax_ast.purpose option =
  match token.kind with
  | Syntax.Identifier spelling ->
      let upper = String.uppercase_ascii spelling in
      (match upper with
       | "SPENDING" -> Some Syntax_ast.Spending
       | "MINTING" -> Some Syntax_ast.Minting
       | "CERTIFYING" -> Some Syntax_ast.Certifying
       | "REWARDING" -> Some Syntax_ast.Rewarding
       | "VOTING" -> Some Syntax_ast.Voting
       | "PROPOSING" -> Some Syntax_ast.Proposing
       (* EP-ADABASIC M1: the R2 purpose line. *)
       | "ANY" -> Some Syntax_ast.Any
       | _ -> None)
  | _ -> None

let parse_purpose_context_line (line : Syntax.logical_line) :
    (Syntax_ast.purpose * identifier, error) result option =
  match line_tokens line with
  | purpose_token :: context_token :: name_token :: []
    when is_keyword Syntax.Context context_token -> (
    match validator_purpose_word purpose_token with
    | None -> None
    | Some purpose ->
        let context_name =
          match name_token.kind with
          | Syntax.Identifier spelling ->
              Some
                ({ Syntax_ast.spelling = spelling; span = name_token.span }
                 : identifier)
          | _ -> None
        in
        (match context_name with
         | None ->
             Some
               (error_at name_token.span malformed
                  "the validator purpose line requires a context name \
                   (SPENDING CONTEXT <name>, MINTING CONTEXT <name>, \
                   CERTIFYING CONTEXT <name>, REWARDING CONTEXT <name>, \
                   VOTING CONTEXT <name>, PROPOSING CONTEXT <name>, or ANY \
                   CONTEXT <name>)")
         | Some name -> Some (Ok (purpose, name))))
  | purpose_token :: _ when
      (match validator_purpose_word purpose_token with
       | Some _ -> true
       | None -> false) ->
      Some
        (error_at purpose_token.span malformed
           "the validator purpose line requires exactly SPENDING CONTEXT <name>, \
            MINTING CONTEXT <name>, CERTIFYING CONTEXT <name>, REWARDING CONTEXT \
            <name>, VOTING CONTEXT <name>, PROPOSING CONTEXT <name>, or ANY \
            CONTEXT <name>")
  | _ -> None

(** Lane 50 (A2, W3): a purpose-shaped line with an unknown purpose word
    ([SPENDINGG CONTEXT Ctx]) is not a body statement — it must not reach the
    assignment parser ("malformed assignment" named the wrong problem). No
    valid body statement starts with [Identifier] followed by the CONTEXT
    keyword, so this shape unambiguously names the real problem, located at
    the purpose word. Every other line keeps the existing path (a
    purpose-free R1 validator body). *)
let unknown_purpose_word (line : Syntax.logical_line) : error option =
  match line_tokens line with
  | first :: second :: _ when is_keyword Syntax.Context second -> (
      match first.kind with
      | Syntax.Identifier spelling when validator_purpose_word first = None ->
          Some
            { code = malformed;
              message =
                (Printf.sprintf
                   "unknown purpose %S; the validator purpose line requires \
                    exactly SPENDING CONTEXT <name>, MINTING CONTEXT <name>, \
                    CERTIFYING CONTEXT <name>, REWARDING CONTEXT <name>, \
                    VOTING CONTEXT <name>, PROPOSING CONTEXT <name>, or ANY \
                    CONTEXT <name>"
                   spelling);
              span = first.span }
      | _ -> None)
  | _ -> None

(* Shared tail of both validator header forms: find END VALIDATOR, split the
   optional pre-lock CONTEXT prefix from the body, and check the context
   versus parameter laws. [context] is the already-fixed context (the
   SPENDING CONTEXT line) or None for the pre-lock header form. *)
let finish_canonical_validator lines validator_token name purpose context
    parameters body_start locked_header =
  let filename = filename_of_lines (Array.to_list lines) in
  let rec find_end cursor =
    if cursor >= Array.length lines then None
    else if is_end_validator (line_tokens lines.(cursor)) then Some cursor
    else find_end (cursor + 1)
  in
  match find_end body_start with
  | None ->
      error_at (eof_span filename (Array.to_list lines)) malformed
        "VALIDATOR requires END VALIDATOR"
  | Some end_index ->
      let body_lines = Array.sub lines body_start (end_index - body_start) in
      (match parse_context_prefix body_lines 0 with
       | Error error -> Error error
       | Ok (items_start, prefix_context) ->
           (match (prefix_context, context) with
            | Some duplicate, Some _ ->
                error_at duplicate.span malformed
                  "duplicate CONTEXT declaration; the validator already names \
                   its context"
            | _ ->
                let context =
                  match prefix_context with
                  | Some name -> Some name
                  | None -> context
                in
                (* Residual-closure 2026-10-05 stage R4 wave 1 lane A
                   (ABA-35, citing SUB-PARAM-1): a canonical
                   `<PURPOSE> CONTEXT <name>` line may be followed by a
                   LEADING PARAMETER section — the sanctioned script
                   parameter spelling. The binders are declared names in
                   declaration order; values arrive only from the
                   deployment sidecar at compile time, never from source
                   text. The pre-lock `CONTEXT <name> AS SCRIPTCONTEXT`
                   prefix form keeps its mutual exclusion with PARAMETER
                   (one surface per artifact, ABA-19), and PARAMETER lines
                   remain refused once the validator body has started
                   (reject_parameter_with_context below): the section is
                   leading-only. *)
                let parameters_allowed =
                  match (prefix_context, context) with
                  | None, Some _ -> true
                  | _ -> false
                in
                (match context with
                 | Some name when parameters <> [] && not parameters_allowed ->
                     error_at name.span malformed
                       "CONTEXT and PARAMETER are mutually exclusive in a validator"
                 | _ ->
                     (match
                        reject_parameter_with_context filename body_lines
                          items_start context
                      with
                      | Error error -> Error error
                      | Ok () ->
                          let items_lines =
                            Array.sub body_lines items_start
                              (Array.length body_lines - items_start)
                          in
                          (match parse_block items_lines 0 Stop_none with
                           | Error error -> Error error
                           | Ok (items, body_index) ->
                               if body_index <> Array.length items_lines then
                                 error_at
                                   (first_token_span
                                      (line_tokens items_lines.(body_index)))
                                   malformed
                                   "unexpected validator body source"
                               else
                                 let end_tokens =
                                   line_tokens lines.(end_index)
                                 in
                                 let end_token =
                                   match last_token end_tokens with
                                   | Some token -> token
                                   | None -> validator_token
                                 in
                                 Ok
                                   ( { Syntax_ast.name;
                                       purpose;
                                       parameters;
                                       context;
                                       items;
                                       span =
                                         span_of_tokens validator_token end_token;
                                       locked_header;
                                     },
                                     end_index + 1 ))))))

let parse_canonical_validator lines index =
  let filename = filename_of_lines (Array.to_list lines) in
 let header = lines.(index) in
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
 match line_tokens header with
 | validator_token :: name_token :: purpose_token :: []
   when is_keyword Syntax.Validator validator_token ->
     (match identifier_of_token name_token, purpose_of_token purpose_token with
      | Error error, _ | _, Error error -> Error error
      | Ok name, Ok purpose ->
          (match parameters (index + 1) [] with
           | Error error -> Error error
           | Ok (body_start, parameters) ->
               finish_canonical_validator lines validator_token name
                 (Some purpose) None parameters body_start false))
 (* Route landing 2026-10-03 lane QR-A: the locked fixture's two-token header
     — `VALIDATOR Claim` — takes its purpose from the following
     `SPENDING CONTEXT Ctx` line. Parameters may still follow the purpose
     line (they then hit the CONTEXT/PARAMETER mutual-exclusion law in the
     shared tail, exactly like the pre-lock form).
     EP-ADABASIC M1: when the following line is not a purpose line, the
     two-token header is the purpose-free (R1) validator. *)
 | validator_token :: name_token :: []
   when is_keyword Syntax.Validator validator_token -> (
     match identifier_of_token name_token with
     | Error error -> Error error
     | Ok name ->
         if index + 1 >= Array.length lines then
           finish_canonical_validator lines validator_token name None None []
             (index + 1) false
         else
           let purpose_line = lines.(index + 1) in
           (match parse_purpose_context_line purpose_line with
            | None -> (
                match unknown_purpose_word purpose_line with
                | Some error -> Error error
                | None -> (
                    match parameters (index + 1) [] with
                    | Error error -> Error error
                    | Ok (body_start, parameters) ->
                        finish_canonical_validator lines validator_token name
                          None None parameters body_start false))
            | Some (Error error) -> Error error
            | Some (Ok (purpose, context_name)) ->
                (match parameters (index + 2) [] with
                 | Error error -> Error error
                 | Ok (body_start, parameters) ->
                     finish_canonical_validator lines validator_token name
                       (Some purpose) (Some context_name) parameters body_start
                       true)))
 | token :: _ ->
     error_at token.span malformed
       "VALIDATOR requires a name and purpose"
 | [] ->
     error_at (eof_span filename [ header ]) malformed
       "VALIDATOR requires a name and purpose"

(* Route landing 2026-10-03 lane QR-A: `USES <module>` — one module per line
   (ABA-03), collected between TARGET and the validators. USES is a soft
   keyword: any other USES-prefixed line keeps its pre-lock rejection, and a
   line of exactly `USES <identifier>` is the only accepted shape. *)
let is_uses_head (token : Syntax.token) =
  match token.kind with
  | Syntax.Identifier spelling ->
      String.equal (String.uppercase_ascii spelling) "USES"
  | _ -> false

let parse_uses_line (line : Syntax.logical_line) :
    (Syntax_ast.identifier, error) result =
  match line_tokens line with
  | uses_token :: [ module_token ] when is_uses_head uses_token ->
      (match module_token.kind with
       | Syntax.Identifier module_name ->
           Ok
             ({ Syntax_ast.spelling = module_name; span = module_token.span }
              : identifier)
       | _ ->
           error_at module_token.span malformed "USES requires a module name")
  | uses_token :: _ when is_uses_head uses_token ->
      error_at uses_token.span malformed
        "USES takes exactly one module name"
  | token :: _ ->
      error_at token.span malformed "expected USES, TYPE, VALIDATOR, or END CONTRACT"
  | [] ->
      error_at
        (eof_span (filename_of_lines [ line ]) [ line ])
        malformed "expected USES, TYPE, VALIDATOR, or END CONTRACT"

let ident_word (token : Syntax.token) =
  match token.kind with
  | Identifier spelling -> Some (String.uppercase_ascii spelling)
  | _ -> None

let is_word word token =
  match ident_word token with
  | Some spelling -> String.equal spelling word
  | None -> false

let check_class_names =
  "LEDGER_CONTEXT_CHECK, FAULT_GUARD_CHECK, PURPOSE_CHECK"

let klass_of_check_name = function
  | "LEDGER_CONTEXT_CHECK" -> Some Cabol_common.Check_policy.Ledger_context
  | "FAULT_GUARD_CHECK" -> Some Cabol_common.Check_policy.Fault_guards
  | "PURPOSE_CHECK" -> Some Cabol_common.Check_policy.Purpose
  | _ -> None

let is_check_pragma token = is_word "PRAGMA" token

(* A header line after TARGET: exactly [PRAGMA SUPPRESS <class>_CHECK]. *)
let parse_check_pragma (line : Syntax.logical_line) =
  match line_tokens line with
  | pragma :: suppress :: name :: []
    when is_word "PRAGMA" pragma && is_word "SUPPRESS" suppress -> (
      let at = name.span in
      match ident_word name with
      | Some spelling -> (
          match klass_of_check_name spelling with
          | Some klass ->
              (* D4 (lane 36 R3): the pragma span column is 1-based
                 ([make_span] stores [first + 1]); the shared directive
                 stores it 0-based. *)
              Ok
                {
                  Cabol_common.Check_policy.klass;
                  file = pragma.span.start.filename;
                  line = pragma.span.start.line;
                  column = pragma.span.start.column - 1;
                }
          | None ->
              error_at at malformed
                ("unknown check class " ^ spelling ^ "; expected "
               ^ check_class_names))
      | None ->
          error_at at malformed
            ("unknown check class; expected " ^ check_class_names))
  | pragma :: _ when is_word "PRAGMA" pragma ->
      error_at pragma.span malformed
        ("expected PRAGMA SUPPRESS " ^ check_class_names)
  | token :: _ ->
      error_at token.span malformed
        ("expected PRAGMA SUPPRESS " ^ check_class_names)
  | [] ->
      error_at
        (eof_span (filename_of_lines [ line ]) [ line ])
        malformed
        ("expected PRAGMA SUPPRESS " ^ check_class_names)

let parse_canonical_contract lines header_token name =
  let filename = filename_of_lines (Array.to_list lines) in
 let array = lines in
 let parse_after_target target =
   let rec declarations cursor reversed_uses reversed_types checks =
     if cursor >= Array.length array then
       error_at (eof_span filename (Array.to_list array)) malformed
         "CONTRACT requires VALIDATOR and END CONTRACT"
     else
       let current = line_tokens array.(cursor) in
       match first_token current with
       | Some token when is_check_pragma token -> (
           match parse_check_pragma array.(cursor) with
           | Error error -> Error error
           | Ok directive ->
               declarations (cursor + 1) reversed_uses reversed_types
                 (directive :: checks))
       | Some token when is_keyword Syntax.Type token ->
           (match Syntax_type_parser.parse array cursor with
            | Error error -> Error error
            | Ok (declaration, next) ->
                declarations next reversed_uses (declaration :: reversed_types)
                  checks)
       | Some token when is_uses_head token ->
           (match parse_uses_line array.(cursor) with
            | Error error -> Error error
            | Ok module_name ->
                declarations (cursor + 1) (module_name :: reversed_uses)
                  reversed_types checks)
       | _ ->
           functions cursor [] (List.rev reversed_types)
             (List.rev reversed_uses) (List.rev checks)
   and functions cursor reversed type_declarations uses checks =
     if cursor >= Array.length array then
       error_at (eof_span filename (Array.to_list array)) malformed
         "CONTRACT requires VALIDATOR and END CONTRACT"
     else
       let current = line_tokens array.(cursor) in
       match first_token current with
       | Some token when is_keyword Syntax.Function token ->
           (match
              Syntax_function_parser.parse array ~index:cursor
                ~parse_expression:Expression_parser.parse_full_expression
            with
            | Error error -> Error error
            | Ok (function_declaration, next) ->
                functions next (function_declaration :: reversed)
                  type_declarations uses checks)
       | _ ->
           validators cursor [] type_declarations (List.rev reversed) uses
             checks
   and validators cursor reversed type_declarations functions uses checks =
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
           Ok
             ( List.rev reversed, type_declarations, functions, uses, checks,
               cursor, end_token )
       else
         match first_token current with
         | Some token when is_keyword Syntax.Validator token ->
             (match parse_canonical_validator array cursor with
              | Error error -> Error error
              | Ok (validator, next) ->
                  validators next (validator :: reversed) type_declarations
                    functions uses checks)
         | Some token ->
             error_at token.span malformed
               "expected VALIDATOR or END CONTRACT"
         | None ->
             error_at (eof_span filename [ array.(cursor) ]) malformed
               "expected VALIDATOR or END CONTRACT"
   in
   match declarations 2 [] [] [] with
   | Error error -> Error error
   | Ok
       (validators, type_declarations, functions, uses, checks, end_index, end_token)
     ->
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
             target = Some target; uses; type_declarations; functions;
             validators; checks; trivia = Syntax_ast.no_trivia }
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
                        target = None; uses = []; type_declarations = [];
                        functions = []; validators = []; checks = [];
                        trivia = Syntax_ast.no_trivia }
                    in
                    (match Syntax_validation.validate program with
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
  | Ok lines ->
      (* EP-ADABASIC M5: re-attach the comments [parse_lines] drops. *)
      let trivia = Syntax_trivia.lines_of_lexed lines in
      (match parse_lines ~filename lines with
      | Error error -> Error error
      | Ok program -> Ok (Syntax_trivia.attach_program trivia program))

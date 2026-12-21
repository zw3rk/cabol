type span = Pascard_ast.span

type expression =
  | Boolean of bool * span
  | Integer of string * span
  | Reference of string * span
  | Not of expression * span
  | And of expression * expression * span
  | Or of expression * expression * span
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span

type initial_value =
  | Boolean_initializer of bool
  | Integer_initializer of string
  | Other_initializer

type declaration = {
  name : string;
  value_type : string;
  initial_value : initial_value option;
  span : span;
}

type statement =
  | Require of expression * span
  | Write of {
      module_name : string;
      function_name : string;
      target : string;
      value : expression;
      span : span;
    }
  | Return_unit of span

type program = {
  name : string;
  target : string;
  circuit : string;
  ledger : declaration;
  parameters : declaration;
  body : statement list;
  span : span;
}

type diagnostic = { code : string; message : string; span : span }

let pos0 (pos : Pascard_ast.pos) = pos (* columns are stored 0-based since Wave P0 *)
let zero_span (span : Pascard_ast.span) =
  { span with start_p = pos0 span.start_p; end_p = pos0 span.end_p }

let diagnostic code message span = { code; message; span = zero_span span }

exception Parse_failure of diagnostic

let parse ~filename source =
  match Pascard_lex.tokenize ~file:filename source with
  | Error error ->
      Error
        [ diagnostic "PASCARD-MIDNIGHT-LEX" error.message error.at ]
  | Ok tokens ->
      let tokens = Array.of_list tokens in
      let index = ref 0 in
      let current () = tokens.(!index) in
      let take () = let token = current () in incr index; token in
      let fail token message =
        raise
          (Parse_failure
             (diagnostic "PASCARD-MIDNIGHT-SYNTAX" message token.Pascard_lex.span))
      in
      let expect kind =
        let token = take () in
        if token.Pascard_lex.kind <> kind then
          fail token
            (Printf.sprintf "Expected %s, found %s"
               (Pascard_lex.kind_name kind) (Pascard_lex.kind_name token.kind));
        token
      in
      let expect_word word =
        let token = take () in
        match token.Pascard_lex.kind with
        | Pascard_lex.K_ident actual
          when String.equal (String.lowercase_ascii actual)
                 (String.lowercase_ascii word) -> token
        | Pascard_lex.K_params when String.lowercase_ascii word = "params" -> token
        | _ -> fail token ("Expected '" ^ word ^ "'")
      in
      let identifier () =
        let token = take () in
        match token.Pascard_lex.kind with
        | Pascard_lex.K_ident name -> name, token
        | _ -> fail token "Expected an identifier"
      in
      let join first last =
        let first = zero_span first.Pascard_lex.span in
        let last = zero_span last.Pascard_lex.span in
        { first with end_p = last.end_p }
      in
      let join_spans (first : Pascard_ast.span) (last : Pascard_ast.span) =
        { first with end_p = last.end_p }
      in
      let expression_span = function
        | Boolean (_, span) | Integer (_, span) | Reference (_, span)
        | Not (_, span) | And (_, _, span) | Or (_, _, span)
        | Equal (_, _, span) | Not_equal (_, _, span) -> span
      in
      let rec parse_expression () = parse_or ()
      and parse_or () =
        let left = parse_and () in
        let rec loop left =
          match (current ()).Pascard_lex.kind with
          | Pascard_lex.K_or ->
              ignore (take ());
              let right = parse_and () in
              loop (Or (left, right, join_expr left right))
          | _ -> left
        in
        loop left
      and parse_and () =
        let left = parse_comparison () in
        let rec loop left =
          match (current ()).Pascard_lex.kind with
          | Pascard_lex.K_and ->
              ignore (take ());
              let right = parse_comparison () in
              loop (And (left, right, join_expr left right))
          | _ -> left
        in
        loop left
      and parse_comparison () =
        let left = parse_unary () in
        match (current ()).Pascard_lex.kind with
        | (Pascard_lex.K_eq | Pascard_lex.K_ne) as op ->
            ignore (take ());
            let right = parse_unary () in
            let span = join_expr left right in
            if op = Pascard_lex.K_eq then Equal (left, right, span)
            else Not_equal (left, right, span)
        | _ -> left
      and parse_unary () =
        match (current ()).Pascard_lex.kind with
        | Pascard_lex.K_not ->
            let first = take () in
            let operand = parse_unary () in
            Not
              ( operand,
                join_spans (zero_span first.span) (expression_span operand) )
        | _ -> parse_primary ()
      and parse_primary () =
        let token = take () in
        match token.Pascard_lex.kind with
        | Pascard_lex.K_ident name when String.lowercase_ascii name = "true" ->
            Boolean (true, zero_span token.span)
        | Pascard_lex.K_ident name when String.lowercase_ascii name = "false" ->
            Boolean (false, zero_span token.span)
        | Pascard_lex.K_ident name -> Reference (name, zero_span token.span)
        | Pascard_lex.K_int value -> Integer (value, zero_span token.span)
        | Pascard_lex.K_lparen ->
            let expression = parse_expression () in
            let closing = expect Pascard_lex.K_rparen in
            set_expr_span (join token closing) expression
        | _ -> fail token "Expected Boolean expression"
      and join_expr left right =
        let a = expression_span left and b = expression_span right in
        { a with end_p = b.end_p }
      and set_expr_span span = function
        | Boolean (value, _) -> Boolean (value, span)
        | Integer (value, _) -> Integer (value, span)
        | Reference (name, _) -> Reference (name, span)
        | Not (value, _) -> Not (value, span)
        | And (left, right, _) -> And (left, right, span)
        | Or (left, right, _) -> Or (left, right, span)
        | Equal (left, right, _) -> Equal (left, right, span)
        | Not_equal (left, right, _) -> Not_equal (left, right, span)
      in
      let parse_initializer () =
        match (current ()).Pascard_lex.kind with
        | Pascard_lex.K_assign ->
            ignore (take ());
            if (current ()).Pascard_lex.kind = Pascard_lex.K_eof then
              fail (current ()) "Expected a value after :=";
            let token = take () in
            let value = match token.Pascard_lex.kind with
              | Pascard_lex.K_ident name when String.lowercase_ascii name = "true" ->
                  Boolean_initializer true
              | Pascard_lex.K_ident name when String.lowercase_ascii name = "false" ->
                  Boolean_initializer false
              | Pascard_lex.K_int integer -> Integer_initializer integer
              | _ -> Other_initializer
            in
            Some value
        | _ -> None
      in
      let parse_declaration keyword =
        ignore (expect_word keyword);
        let name, first = identifier () in
        ignore (expect Pascard_lex.K_colon);
        let value_type, _ = identifier () in
        let initial_value = parse_initializer () in
        let last = expect Pascard_lex.K_semi in
        { name; value_type; initial_value; span = join first last }
      in
      let parse_statement () =
        match (current ()).Pascard_lex.kind with
        | Pascard_lex.K_require ->
            let first = take () in
            ignore (expect Pascard_lex.K_lparen);
            let condition = parse_expression () in
            ignore (expect Pascard_lex.K_rparen);
            let last = expect Pascard_lex.K_semi in
            Require (condition, join first last)
        | Pascard_lex.K_ident word
          when String.lowercase_ascii word = "midnightv1" ->
            let first = take () in
            ignore (expect Pascard_lex.K_dot);
            let function_name, _ = identifier () in
            ignore (expect Pascard_lex.K_lparen);
            let target, _ = identifier () in
            ignore (expect Pascard_lex.K_comma);
            let value = parse_expression () in
            ignore (expect Pascard_lex.K_rparen);
            let last = expect Pascard_lex.K_semi in
            Write {
              module_name = word; function_name; target; value;
              span = join first last;
            }
        | Pascard_lex.K_ident word when String.lowercase_ascii word = "return" ->
            let first = take () in
            let unit_token = expect Pascard_lex.K_unit in
            let last = match (current ()).Pascard_lex.kind with
              | Pascard_lex.K_semi -> take ()
              | _ -> unit_token
            in
            Return_unit (join first last)
        | _ -> fail (current ()) "Unsupported statement in Midnight circuit"
      in
      try
        let start = expect Pascard_lex.K_program in
        let name, _ = identifier () in
        ignore (expect Pascard_lex.K_semi);
        ignore (expect_word "target");
        let target, _ = identifier () in
        ignore (expect Pascard_lex.K_semi);
        ignore (expect_word "circuit");
        let circuit, _ = identifier () in
        ignore (expect Pascard_lex.K_semi);
        let ledger = parse_declaration "ledger" in
        let parameters = parse_declaration "params" in
        ignore (expect Pascard_lex.K_begin);
        let rec body acc =
          match (current ()).Pascard_lex.kind with
          | Pascard_lex.K_end -> List.rev acc
          | Pascard_lex.K_eof -> fail (current ()) "Expected 'end' before end of input"
          | _ -> body (parse_statement () :: acc)
        in
        let statements = body [] in
        let ending = expect Pascard_lex.K_end in
        let ending = match (current ()).Pascard_lex.kind with
          | Pascard_lex.K_dot -> take ()
          | _ -> ending
        in
        ignore (expect Pascard_lex.K_eof);
        Ok {
          name; target; circuit; ledger; parameters; body = statements;
          span = join start ending;
        }
      with Parse_failure diagnostic -> Error [diagnostic]
let claims_source ~filename ~source =
  match Pascard_lex.tokenize ~file:filename source with
  | Error _ -> false
  | Ok tokens ->
      let rec scan = function
        | { Pascard_lex.kind = Pascard_lex.K_ident word; _ } ::
          { Pascard_lex.kind = Pascard_lex.K_ident target; _ } :: rest
          when String.lowercase_ascii word = "target" ->
            String.lowercase_ascii target = "midnightzkirv1" || scan rest
        | { Pascard_lex.kind = Pascard_lex.K_ident word; _ } :: _
          as tokens when String.lowercase_ascii word = "ledger" ->
            (match tokens with
             | _ :: { Pascard_lex.kind = Pascard_lex.K_ident _; _ } ::
               { Pascard_lex.kind = Pascard_lex.K_colon; _ } :: _ -> true
             | _ :: rest -> scan rest
             | [] -> false)
        | _ :: rest -> scan rest
        | [] -> false
      in scan tokens

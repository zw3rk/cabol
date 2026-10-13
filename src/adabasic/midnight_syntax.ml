open Syntax

type name = { spelling : string; span : Syntax.span }
type type_name = { spelling : string; span : Syntax.span }
type ledger = { name : name; value_type : type_name; initial : Syntax_ast.expr; span : Syntax.span }
type statement = { node : statement_node; span : Syntax.span }
and statement_node =
  | If of Syntax_ast.expr * statement list * statement list
  | Require of Syntax_ast.expr
  | Reject of Syntax_ast.expr
  | Write of name * Syntax_ast.expr
  | Return_unit
type program = {
  contract_name : name; target : name; ledger : ledger; validator_name : name;
  argument_name : name; argument_type : type_name; body : statement list;
  span : Syntax.span;
}
type error = Syntax.error

let malformed = "ABAS-MIDNIGHT-E001"
let error_to_string = Syntax.error_to_string
exception Parse_error of Syntax.error
let join_span a b = { start = a.start; stop = b.stop }
let fallback filename =
  let p = { filename; line = 1; column = 1 } in { start = p; stop = p }
let fail span message = raise (Parse_error { code = malformed; message; span })
let kw k = function { kind = Keyword x; _ } when x = k -> true | _ -> false
let op o = function { kind = Operator x; _ } when x = o -> true | _ -> false
let punct p = function { kind = Punctuation x; _ } when x = p -> true | _ -> false
let line_span fallback (line : Syntax.logical_line) = match line.tokens with
  | first :: rest ->
      let last = List.fold_left (fun _ t -> t) first rest in
      join_span first.span last.span
  | [] -> fallback

let parse_lines ~filename lines =
  try
    let lines = Array.of_list lines in
    let count = Array.length lines in
    let eof = if count = 0 then fallback filename else line_span (fallback filename) lines.(count - 1) in
    let index = ref 0 in
    let peek () = if !index < count then Some lines.(!index) else None in
    let take () = match peek () with
      | Some line -> incr index; line
      | None -> fail eof "unexpected end of input"
    in
    let at line = line_span eof line in
    let expect_identifier what = function
      | { kind = Identifier spelling; span } :: rest -> (({ spelling; span } : name), rest)
      | token :: _ -> fail token.span ("expected " ^ what)
      | [] -> fail eof ("expected " ^ what)
    in
    let expect_line_header keyword label =
      let line = take () in
      match line.tokens with
      | first :: rest when kw keyword first ->
          let name, rest = expect_identifier label rest in
          if rest <> [] then fail (List.hd rest).span ("unexpected token after " ^ label);
          name
      | first :: _ -> fail first.span ("expected " ^ label)
      | [] -> fail (at line) ("expected " ^ label)
    in
    let parse_expression line tokens =
      match Syntax_expression_parser.parse_full_expression ~fallback:(at line) tokens with
      | Ok expr -> expr
      | Error e -> raise (Parse_error e)
    in
    let take_as_type line tokens = match tokens with
      | as_token :: rest when kw As as_token ->
          let name, rest = expect_identifier "type name" rest in
          { spelling = name.spelling; span = name.span }, rest
      | token :: _ -> fail token.span "expected AS"
      | [] -> fail (at line) "expected AS"
    in
    let identifier_word spelling = function
      | {kind=Identifier word; _} -> String.equal (String.uppercase_ascii word) spelling
      | _ -> false
    in
    let rec sequence stop = match peek () with
      | None -> fail eof "unterminated block"
      | Some line when stop line -> []
      | Some _ -> let statement = parse_statement () in statement :: sequence stop
    and parse_statement () =
      let line = take () in
      let span = at line in
      match line.tokens with
      | {kind=Keyword If; span=if_span} :: condition_tokens ->
          let condition_tokens = match List.rev condition_tokens with
            | then_token :: rest when kw Then then_token -> List.rev rest
            | token :: _ -> fail token.span "expected THEN"
            | [] -> fail if_span "expected Boolean condition and THEN"
          in
          let condition = parse_expression line condition_tokens in
          let yes = sequence (fun l -> match l.tokens with
            | {kind=Keyword Else; _} :: _ -> true
            | {kind=Keyword End; _} :: _ -> true
            | _ -> false) in
          let no = match peek () with
            | Some {tokens={kind=Keyword Else; _} :: rest; _} ->
                if rest <> [] then fail (List.hd rest).span "ELSE takes no operands";
                ignore (take ());
                sequence (fun l -> match l.tokens with {kind=Keyword End; _} :: _ -> true | _ -> false)
            | _ -> []
          in
          let ending = take () in
          (match ending.tokens with
           | [{kind=Keyword End; _}; {kind=Keyword If; _}] ->
               {node=If (condition, yes, no); span=join_span if_span (at ending)}
           | token :: _ -> fail token.span "expected END IF"
           | [] -> fail (at ending) "expected END IF")
      | {kind=Keyword Require; span=first} :: expr_tokens ->
          {node=Require (parse_expression line expr_tokens); span=join_span first span}
      | {kind=Keyword Reject; span=first} :: expr_tokens ->
          {node=Reject (parse_expression line expr_tokens); span=join_span first span}
      | write :: rest when identifier_word "WRITE" write ->
          let name, rest = expect_identifier "ledger cell name" rest in
          (match rest with
           | colon :: equal :: expr when punct Colon colon && op Equal equal ->
               {node=Write (name, parse_expression line expr); span}
           | token :: _ -> fail token.span "expected := after WRITE cell"
           | [] -> fail span "expected := after WRITE cell")
      | {kind=Keyword Return; span=first} :: [{kind=Identifier unit; _}]
          when String.equal (String.uppercase_ascii unit) "UNIT" ->
          {node=Return_unit; span=join_span first span}
      | token :: _ -> fail token.span "unsupported Midnight statement"
      | [] -> fail span "empty statement"
    in
    let contract_name = expect_line_header Contract "contract name" in
    let target = expect_line_header Target "target name" in
    let ledger_line = take () in
    let ledger_name, ledger_type, initial =
      match ledger_line.tokens with
      | keyword :: rest when identifier_word "LEDGER" keyword ->
          let cell, rest = expect_identifier "ledger cell name" rest in
          let value_type, rest = take_as_type ledger_line rest in
          (match rest with
           | initial_token :: values when identifier_word "INITIAL" initial_token ->
               cell, value_type, parse_expression ledger_line values
           | token :: _ -> fail token.span "expected INITIAL"
           | [] -> fail (at ledger_line) "expected INITIAL")
      | token :: _ -> fail token.span "expected LEDGER declaration"
      | [] -> fail (at ledger_line) "expected LEDGER declaration"
    in
    let ledger = {name=ledger_name; value_type=ledger_type; initial; span=at ledger_line} in
    let validator_name = expect_line_header Validator "validator name" in
    let argument_line = take () in
    let argument_name, argument_type = match argument_line.tokens with
      | keyword :: rest when identifier_word "ARGUMENT" keyword ->
          let name, rest = expect_identifier "argument name" rest in
          let value_type, rest = take_as_type argument_line rest in
          if rest <> [] then fail (List.hd rest).span "unexpected token after argument type";
          name, value_type
      | token :: _ -> fail token.span "expected ARGUMENT declaration"
      | [] -> fail (at argument_line) "expected ARGUMENT declaration"
    in
    let body = sequence (fun l -> match l.tokens with {kind=Keyword End; _} :: _ -> true | _ -> false) in
    let validator_end = take () in
    (match validator_end.tokens with
     | [{kind=Keyword End; _}; {kind=Keyword Validator; _}] -> ()
     | token :: _ -> fail token.span "expected END VALIDATOR"
     | [] -> fail (at validator_end) "expected END VALIDATOR");
    let contract_end = take () in
    (match contract_end.tokens with
     | [{kind=Keyword End; _}; {kind=Keyword Contract; _}] -> ()
     | token :: _ -> fail token.span "expected END CONTRACT"
     | [] -> fail (at contract_end) "expected END CONTRACT");
    if !index <> count then fail (at lines.(!index)) "trailing input after END CONTRACT";
    Ok {contract_name; target; ledger; validator_name; argument_name; argument_type;
        body; span=join_span contract_name.span (at contract_end)}
  with Parse_error error -> Error error

let parse ~filename source =
  match Syntax.lex ~filename source with
  | Error error -> Error error
  | Ok lines -> parse_lines ~filename lines
let claims_source ~filename ~source =
  match Syntax.lex ~filename source with
  | Error _ -> false
  | Ok lines -> List.exists (fun (line : Syntax.logical_line) ->
      match line.tokens with
      | { kind = Syntax.Keyword Syntax.Target; _ } ::
        { kind = Syntax.Identifier name; _ } :: _ ->
          String.uppercase_ascii name = "MIDNIGHTZKIRV1"
      | { kind = Syntax.Identifier name; _ } ::
        { kind = Syntax.Identifier _; _ } ::
        { kind = Syntax.Keyword Syntax.As; _ } :: _ ->
          String.uppercase_ascii name = "LEDGER"
      | _ -> false) lines

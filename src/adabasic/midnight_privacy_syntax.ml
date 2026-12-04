open Syntax

type name = { spelling : string; span : Syntax.span }
type type_name = { spelling : string; span : Syntax.span }
type ledger_decl = {
  name : name; value_type : type_name; initial : Syntax_ast.expr; span : Syntax.span;
}
type const_decl = {
  name : name; value_type : type_name; initial : Syntax_ast.expr; span : Syntax.span;
}
type argument_decl = { name : name; value_type : type_name; span : Syntax.span }
type dim_decl = {
  name : name; value_type : type_name; initial : Syntax_ast.expr; span : Syntax.span;
}
type statement = { node : statement_node; span : Syntax.span }
and statement_node =
  | If of Syntax_ast.expr * statement list * statement list
  | Require of Syntax_ast.expr
  | Require_else_reject of Syntax_ast.expr * string
  | Reject of string
  | Dim of dim_decl
  | Write of name * Syntax_ast.expr * bool
  | Return_unit
type validator = {
  name : name; argument : argument_decl option; body : statement list; span : Syntax.span;
}
type program = {
  contract_name : name;
  target : name;
  ledgers : ledger_decl list;
  consts : const_decl list;
  validators : validator list;
  span : Syntax.span;
}
type error = Syntax.error

let malformed = "ABAS-PRIVACY-E001"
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

(* The lexer splits hyphenated words ([GET-LOCAL-WITNESS],
   [PERSISTENT-HASH], [ZERO-BYTES64]) into identifier/minus runs. The
   privacy grammar has no subtraction, so identifier runs joined by
   [Minus] fold back into single hyphenated identifiers with the
   covering source span. *)
let fold_hyphenated (tokens : Syntax.token list) : Syntax.token list =
  let rec loop acc = function
    | { kind = Identifier first; span = first_span } ::
      { kind = Operator Minus; _ } ::
      { kind = Identifier second; span = second_span } :: rest ->
        let merged : Syntax.token =
          { kind = Identifier (first ^ "-" ^ second);
            span = { start = first_span.start; stop = second_span.stop } }
        in
        loop acc (merged :: rest)
    | token :: rest -> loop (token :: acc) rest
    | [] -> List.rev acc
  in
  loop [] tokens

let parse_lines ~filename lines =
  try
    let lines = List.map
      (fun (line : Syntax.logical_line) ->
        { line with tokens = fold_hyphenated line.tokens })
      lines in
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
          ({ spelling = name.spelling; span = name.span }, rest)
      | token :: _ -> fail token.span "expected AS"
      | [] -> fail (at line) "expected AS"
    in
    let identifier_word spelling = function
      | {kind=Identifier word; _} -> String.equal (String.uppercase_ascii word) spelling
      | _ -> false
    in
    let is_ledger_line = function
      | {tokens = first :: _; _} -> identifier_word "LEDGER" first
      | _ -> false
    in
    let is_const_line = function
      | {tokens = first :: _; _} -> kw Const first
      | _ -> false
    in
    let is_argument_line = function
      | {tokens = first :: _; _} -> identifier_word "ARGUMENT" first
      | _ -> false
    in
    let parse_ledger_line () =
      let line = take () in
      match line.tokens with
      | keyword :: rest when identifier_word "LEDGER" keyword ->
          let cell, rest = expect_identifier "ledger cell name" rest in
          let value_type, rest = take_as_type line rest in
          (match rest with
           | initial_token :: values when identifier_word "INITIAL" initial_token ->
               (match values with
                | [] -> fail (at line) "expected INITIAL value"
                | _ ->
                    ({ name = cell; value_type; initial = parse_expression line values;
                       span = at line } : ledger_decl))
           | token :: _ -> fail token.span "expected INITIAL"
           | [] -> fail (at line) "expected INITIAL")
      | token :: _ -> fail token.span "expected LEDGER declaration"
      | [] -> fail (at line) "expected LEDGER declaration"
    in
    let parse_const_line () =
      let line = take () in
      match line.tokens with
      | first :: rest when kw Const first ->
          let name, rest = expect_identifier "constant name" rest in
          let value_type, rest = take_as_type line rest in
          (match rest with
           | equal :: values when op Equal equal ->
               (match values with
                | [] -> fail (at line) "expected constant value after ="
                | _ ->
                    ({ name; value_type; initial = parse_expression line values;
                       span = at line } : const_decl))
           | token :: _ -> fail token.span "expected = after constant type"
           | [] -> fail (at line) "expected = after constant type")
      | token :: _ -> fail token.span "expected CONST declaration"
      | [] -> fail (at line) "expected CONST declaration"
    in
    let parse_argument_line () =
      let line = take () in
      match line.tokens with
      | keyword :: rest when identifier_word "ARGUMENT" keyword ->
          let name, rest = expect_identifier "argument name" rest in
          let value_type, rest = take_as_type line rest in
          if rest <> [] then fail (List.hd rest).span "unexpected token after argument type";
          { name; value_type; span = at line }
      | token :: _ -> fail token.span "expected ARGUMENT declaration"
      | [] -> fail (at line) "expected ARGUMENT declaration"
    in
    let parse_dim hidden_line rest span =
      let name, rest = expect_identifier "local name" rest in
      let value_type, rest = take_as_type hidden_line rest in
      (match rest with
       | equal :: values when op Equal equal ->
           (match values with
            | [] -> fail span "expected local initializer after ="
            | _ ->
                { name; value_type; initial = parse_expression hidden_line values;
                  span })
       | token :: _ -> fail token.span "expected = after DIM type"
       | [] -> fail span "expected = after DIM type")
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
      | {kind=Keyword Require; span=first} :: rest ->
          (* ELSE cannot appear inside an expression (it is a keyword the
             expression parser rejects), so the first ELSE splits guard
             from rejection. *)
          let rec split_tokens condition = function
            | [] -> `Bare (List.rev condition)
            | token :: tokens when kw Else token -> `Guarded (List.rev condition, tokens)
            | token :: tokens -> split_tokens (token :: condition) tokens
          in
          (match split_tokens [] rest with
           | `Bare condition_tokens ->
               (match condition_tokens with
                | [] -> fail first "expected REQUIRE condition"
                | _ -> {node=Require (parse_expression line condition_tokens);
                        span=join_span first span})
           | `Guarded (condition_tokens, after) ->
               (match condition_tokens with
                | [] -> fail first "expected REQUIRE condition"
                | _ ->
                    let condition = parse_expression line condition_tokens in
                    (match after with
                     | [{kind=Keyword Reject; _}; {kind=String message; _}] ->
                         {node=Require_else_reject (condition, message);
                          span=join_span first span}
                     | token :: _ -> fail token.span "expected REJECT \"message\" after REQUIRE ... ELSE"
                     | [] -> fail span "expected REJECT \"message\" after REQUIRE ... ELSE")))
      | {kind=Keyword Reject; span=first} :: rest ->
          (match rest with
           | [{kind=String message; _}] ->
               {node=Reject message; span=join_span first span}
           | token :: _ -> fail token.span "REJECT requires a string message"
           | [] -> fail span "REJECT requires a string message")
      | {kind=Keyword Dim; _} :: rest ->
          {node=Dim (parse_dim line rest span); span}
      | write :: rest when identifier_word "WRITE" write ->
          let name, rest = expect_identifier "ledger cell name" rest in
          (match rest with
           | colon :: equal :: value_tokens when punct Colon colon && op Equal equal ->
               let disclosed, value_tokens = match List.rev value_tokens with
                 | ({kind=Identifier disclosure; _} ::
                    ({kind=Keyword With; _} :: middle_rev))
                   when String.equal (String.uppercase_ascii disclosure) "DISCLOSURE" ->
                     (true, List.rev middle_rev)
                 | _ -> (false, value_tokens)
               in
               (match value_tokens with
                | [] -> fail span "expected WRITE value after :="
                | _ ->
                    if List.exists (fun token -> kw With token) value_tokens then
                      fail span "WRITE disclosure must be exactly WITH DISCLOSURE";
                    {node=Write (name, parse_expression line value_tokens, disclosed); span})
           | token :: _ -> fail token.span "expected := after WRITE cell"
           | [] -> fail span "expected := after WRITE cell")
      | {kind=Keyword Return; span=first} :: [{kind=Identifier unit; _}]
          when String.equal (String.uppercase_ascii unit) "UNIT" ->
          {node=Return_unit; span=join_span first span}
      | token :: _ -> fail token.span "unsupported privacy statement"
      | [] -> fail span "empty statement"
    in
    let contract_name = expect_line_header Contract "contract name" in
    let target = expect_line_header Target "target name" in
    let rec take_decls ledgers consts = match peek () with
      | Some line when is_ledger_line line ->
          let ledger = parse_ledger_line () in
          take_decls (ledger :: ledgers) consts
      | Some line when is_const_line line ->
          let const = parse_const_line () in
          take_decls ledgers (const :: consts)
      | _ -> (List.rev ledgers, List.rev consts)
    in
    let ledgers, consts = take_decls [] [] in
    let rec take_validators acc = match peek () with
      | Some {tokens = first :: _; _} when kw Validator first ->
          let header = take () in
          let validator_name = match header.tokens with
            | _ :: rest ->
                let name, rest = expect_identifier "validator name" rest in
                if rest <> [] then fail (List.hd rest).span "unexpected token after validator name";
                name
            | [] -> fail (at header) "expected validator name"
          in
          let header_span = at header in
          let argument = match peek () with
            | Some line when is_argument_line line -> Some (parse_argument_line ())
            | _ -> None
          in
          let body = sequence (fun l -> match l.tokens with
            | {kind=Keyword End; _} :: _ -> true | _ -> false) in
          let validator_end = take () in
          (match validator_end.tokens with
           | [{kind=Keyword End; _}; {kind=Keyword Validator; _}] -> ()
           | token :: _ -> fail token.span "expected END VALIDATOR"
           | [] -> fail (at validator_end) "expected END VALIDATOR");
          let validator = { name = validator_name; argument; body;
            span = join_span header_span (at validator_end) } in
          take_validators (validator :: acc)
      | _ -> List.rev acc
    in
    let validators = take_validators [] in
    let contract_end = take () in
    (match contract_end.tokens with
     | [{kind=Keyword End; _}; {kind=Keyword Contract; _}] -> ()
     | token :: _ -> fail token.span "expected END CONTRACT"
     | [] -> fail (at contract_end) "expected END CONTRACT");
    if !index <> count then fail (at lines.(!index)) "trailing input after END CONTRACT";
    Ok {contract_name; target; ledgers; consts; validators;
        span=join_span contract_name.span (at contract_end)}
  with Parse_error error -> Error error

let parse ~filename source =
  match Syntax.lex ~filename source with
  | Error error -> Error error
  | Ok lines -> parse_lines ~filename lines

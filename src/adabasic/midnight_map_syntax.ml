open Syntax

type name = { spelling : string; span : Syntax.span }
type type_name = { spelling : string; span : Syntax.span }
type ledger_type =
  | Map_type of { key_type : type_name; value_type : type_name; span : Syntax.span }
  | Other_type of type_name
type ledger_decl = {
  name : name; ledger_type : ledger_type; initial : Syntax_ast.expr; span : Syntax.span;
}
type const_decl = { name : name; value_type : type_name; initial : Syntax_ast.expr; span : Syntax.span }
type witness_decl = { name : name; value_type : type_name; span : Syntax.span }
type argument_decl = { name : name; value_type : type_name; span : Syntax.span }
type statement = { node : statement_node; span : Syntax.span }
and statement_node =
  | Dim of { name : name; value_type : type_name; initial : Syntax_ast.expr }
  | Require_else_reject of { condition : Syntax_ast.expr; message : string }
  | Write of { cell : name; key : Syntax_ast.expr; value : Syntax_ast.expr; disclosed : bool }
  | Return_read of { cell : name; key : Syntax_ast.expr; read_span : Syntax.span }
type validator = {
  name : name; arguments : argument_decl list; body : statement list; span : Syntax.span;
}
type program = {
  contract_name : name;
  target : name;
  ledger : ledger_decl;
  additional_ledgers : ledger_decl list;
  consts : const_decl list;
  witnesses : witness_decl list;
  validators : validator list;
  span : Syntax.span;
}
type error = Syntax.error

let malformed = "ABAS-MAP-E001"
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

(* The lexer splits hyphenated words ([EMPTY-MAP]) into identifier/minus
   runs. The map grammar has no subtraction, so identifier runs joined by
   [Minus] fold back into single hyphenated identifiers with the covering
   source span. *)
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
    let identifier_word spelling = function
      | {kind=Identifier word; _} -> String.equal (String.uppercase_ascii word) spelling
      | _ -> false
    in
    let is_ledger_line = function
      | {tokens = first :: _; _} -> identifier_word "LEDGER" first
      | _ -> false
    in
    let is_argument_line = function
      | {tokens = first :: _; _} -> identifier_word "ARGUMENT" first
      | _ -> false
    in
    let as_type_name (name : name) : type_name = { spelling = name.spelling; span = name.span } in
    let parse_ledger_type line tokens =
      match tokens with
      | {kind=Identifier map_word; span=map_span} :: {kind=Operator Less; _} :: rest
        when String.equal (String.uppercase_ascii map_word) "MAP" ->
          let key_name, rest = expect_identifier "map key type" rest in
          (match rest with
           | {kind=Punctuation Comma; _} :: rest ->
               let value_name, rest = expect_identifier "map value type" rest in
               (match rest with
                | {kind=Operator Greater; span=close_span} :: rest ->
                    Map_type {
                      key_type = as_type_name key_name;
                      value_type = as_type_name value_name;
                      span = { start = map_span.start; stop = close_span.stop };
                    }, rest
                | token :: _ -> fail token.span "expected > after MAP key and value types"
                | [] -> fail (at line) "expected > after MAP key and value types")
           | token :: _ -> fail token.span "expected , between MAP key and value types"
           | [] -> fail (at line) "expected , between MAP key and value types")
      | {kind=Identifier _; _} :: _ ->
          let name, rest = expect_identifier "ledger type" tokens in
          Other_type (as_type_name name), rest
      | token :: _ -> fail token.span "expected MAP<BYTES32, UINT64> after AS"
      | [] -> fail (at line) "expected MAP<BYTES32, UINT64> after AS"
    in
    let parse_ledger_line () =
      let line = take () in
      match line.tokens with
      | keyword :: rest when identifier_word "LEDGER" keyword ->
          let cell, rest = expect_identifier "ledger cell name" rest in
          let ledger_type, rest = match rest with
            | as_token :: rest when kw As as_token -> parse_ledger_type line rest
            | token :: _ -> fail token.span "expected AS"
            | [] -> fail (at line) "expected AS"
          in
          (match rest with
           | initial_token :: values when identifier_word "INITIAL" initial_token ->
               (match values with
                | [] -> fail (at line) "expected INITIAL value"
                | _ ->
                    ({ name = cell; ledger_type;
                       initial = parse_expression line values;
                       span = at line } : ledger_decl))
           | token :: _ -> fail token.span "expected INITIAL"
           | [] -> fail (at line) "expected INITIAL")
      | token :: _ -> fail token.span "expected LEDGER declaration"
      | [] -> fail (at line) "expected LEDGER declaration"
    in
    let parse_argument_line () =
      let line = take () in
      match line.tokens with
      | keyword :: rest when identifier_word "ARGUMENT" keyword ->
          let name, rest = expect_identifier "argument name" rest in
          (match rest with
           | as_token :: rest when kw As as_token ->
               let value_type, rest = expect_identifier "argument type" rest in
               if rest <> [] then fail (List.hd rest).span "unexpected token after argument type";
               { name; value_type = as_type_name value_type; span = at line }
           | token :: _ -> fail token.span "expected AS"
           | [] -> fail (at line) "expected AS")
      | token :: _ -> fail token.span "expected ARGUMENT declaration"
      | [] -> fail (at line) "expected ARGUMENT declaration"
    in
    let parse_const_line () : const_decl =
      let line = take () in
      match line.tokens with
      | keyword :: rest when kw Const keyword ->
          let name, rest = expect_identifier "constant name" rest in
          (match rest with
           | as_token :: rest when kw As as_token ->
               let value_type, rest = expect_identifier "constant type" rest in
               (match rest with
                | equal :: values when op Equal equal && values <> [] ->
                    { name; value_type = as_type_name value_type;
                      initial = parse_expression line values; span = at line }
                | token :: _ -> fail token.span "expected constant initializer after ="
                | [] -> fail (at line) "expected constant initializer after =")
           | token :: _ -> fail token.span "expected AS after constant name"
           | [] -> fail (at line) "expected AS after constant name")
      | token :: _ -> fail token.span "expected CONST declaration"
      | [] -> fail (at line) "expected CONST declaration"
    in
    let parse_witness_line () : witness_decl =
      let line = take () in
      match line.tokens with
      | keyword :: rest when identifier_word "WITNESS" keyword ->
          let name, rest = expect_identifier "witness name" rest in
          (match rest with
           | as_token :: rest when kw As as_token ->
               let value_type, rest = expect_identifier "witness type" rest in
               if rest <> [] then fail (List.hd rest).span "unexpected token after witness type";
               { name; value_type = as_type_name value_type; span = at line }
           | token :: _ -> fail token.span "expected AS after witness name"
           | [] -> fail (at line) "expected AS after witness name")
      | token :: _ -> fail token.span "expected WITNESS declaration"
      | [] -> fail (at line) "expected WITNESS declaration"
    in
    (* Split the tokens after an opening paren at the matching close paren.
       The key phrase may itself parenthesize; depth tracking keeps the
       split structural rather than first-close. The closing paren token
       span is returned so cell reads keep the full cell(key) expression
       through the closing paren. *)
    let split_parenthesized span tokens =
      let rec scan depth key_rev = function
        | [] -> fail span "expected ) after map key"
        | ({kind=Punctuation RParen; span=rparen_span} :: tail) when depth = 0 ->
            (List.rev key_rev, tail, rparen_span)
        | (({kind=Punctuation LParen; _} as token) :: tail) ->
            scan (depth + 1) (token :: key_rev) tail
        | (({kind=Punctuation RParen; _} as token) :: tail) ->
            scan (depth - 1) (token :: key_rev) tail
        | token :: tail -> scan depth (token :: key_rev) tail
      in
      (match scan 0 [] tokens with
       | [], _, _ -> fail span "expected map key inside (...)"
       | key_tokens, tail, rparen_span -> key_tokens, tail, rparen_span)
    in
    let strip_disclosure value_tokens =
      match List.rev value_tokens with
      | ({kind=Identifier disclosure; _} ::
         ({kind=Keyword With; _} :: middle_rev))
        when String.equal (String.uppercase_ascii disclosure) "DISCLOSURE" ->
          (true, List.rev middle_rev)
      | _ -> (false, value_tokens)
    in
    let rec sequence stop = match peek () with
      | None -> fail eof "unterminated block"
      | Some line when stop line -> []
      | Some _ -> let statement = parse_statement () in statement :: sequence stop
    and parse_statement () =
      let line = take () in
      let span = at line in
      match line.tokens with
      | keyword :: rest when kw Dim keyword ->
          let name, rest = expect_identifier "local name" rest in
          (match rest with
           | as_token :: rest when kw As as_token ->
               let value_type, rest = expect_identifier "local type" rest in
               (match rest with
                | equal :: values when op Equal equal && values <> [] ->
                    { node = Dim { name; value_type = as_type_name value_type;
                        initial = parse_expression line values }; span }
                | token :: _ -> fail token.span "expected local initializer after ="
                | [] -> fail span "expected local initializer after =")
           | token :: _ -> fail token.span "expected AS after local name"
           | [] -> fail span "expected AS after local name")
      | keyword :: rest when kw Require keyword ->
          let rec split before = function
            | [] -> fail span "REQUIRE needs ELSE REJECT with a message"
            | token :: rest when kw Else token -> List.rev before, rest
            | token :: rest -> split (token :: before) rest
          in
          let condition_tokens, suffix = split [] rest in
          let message = match suffix with
            | reject :: { kind = String message; _ } :: [] when kw Reject reject -> message
            | _ -> fail span "REQUIRE uses ELSE REJECT followed by a quoted message"
          in
          if condition_tokens = [] then fail span "REQUIRE needs a condition";
          { node = Require_else_reject {
              condition = parse_expression line condition_tokens; message }; span }
      | write :: rest when identifier_word "WRITE" write ->
          let cell, rest = expect_identifier "map cell name" rest in
          (match rest with
           | {kind=Punctuation LParen; _} :: after ->
               let key_tokens, after, _ = split_parenthesized span after in
               (match after with
                | colon :: equal :: value_tokens when punct Colon colon && op Equal equal ->
                    let disclosed, value_tokens = strip_disclosure value_tokens in
                    (match value_tokens with
                     | [] -> fail span "expected WRITE value after :="
                     | _ ->
                         if List.exists (fun token -> kw With token) value_tokens then
                           fail span "WRITE disclosure must be exactly WITH DISCLOSURE";
                         {node=Write {
                            cell;
                            key = parse_expression line key_tokens;
                            value = parse_expression line value_tokens;
                            disclosed };
                          span})
                | token :: _ -> fail token.span "expected := after map key"
                | [] -> fail span "expected := after map key")
           | token :: _ -> fail token.span "expected ( after map cell name"
           | [] -> fail span "expected ( after map cell name")
      | {kind=Keyword Return; span=first} :: rest ->
          (match rest with
           | ({kind=Identifier _; _} :: {kind=Punctuation LParen; _} :: _) ->
               let cell, _ = expect_identifier "map cell name" rest in
               let key_tokens, after, rparen_span =
                 split_parenthesized span
                   (match rest with _ :: _ :: tail -> tail | _ -> []) in
               (match after with
                | [] ->
                    {node=Return_read {
                       cell;
                       key = parse_expression line key_tokens;
                       read_span = join_span cell.span rparen_span };
                     span=join_span first span}
                | token :: _ -> fail token.span "unexpected token after map read")
           | token :: _ -> fail token.span "expected map read CELL(KEY)"
           | [] -> fail span "expected map read CELL(KEY)")
      | token :: _ -> fail token.span "unsupported map statement"
      | [] -> fail span "empty statement"
    in
    let contract_name = expect_line_header Contract "contract name" in
    let target = expect_line_header Target "target name" in
    let ledger = parse_ledger_line () in
    let rec take_additional_ledgers acc = match peek () with
      | Some line when is_ledger_line line ->
          take_additional_ledgers (parse_ledger_line () :: acc)
      | _ -> List.rev acc
    in
    let additional_ledgers = take_additional_ledgers [] in
    let rec take_consts acc = match peek () with
      | Some { tokens = first :: _; _ } when kw Const first ->
          take_consts (parse_const_line () :: acc)
      | _ -> List.rev acc
    in
    let consts = take_consts [] in
    let rec take_witnesses acc = match peek () with
      | Some { tokens = first :: _; _ } when identifier_word "WITNESS" first ->
          take_witnesses (parse_witness_line () :: acc)
      | _ -> List.rev acc
    in
    let witnesses = take_witnesses [] in
    let rec take_arguments acc = match peek () with
      | Some line when is_argument_line line ->
          let argument = parse_argument_line () in
          take_arguments (argument :: acc)
      | _ -> List.rev acc
    in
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
          let arguments = take_arguments [] in
          let body = sequence (fun l -> match l.tokens with
            | {kind=Keyword End; _} :: _ -> true | _ -> false) in
          let validator_end = take () in
          (match validator_end.tokens with
           | [{kind=Keyword End; _}; {kind=Keyword Validator; _}] -> ()
           | token :: _ -> fail token.span "expected END VALIDATOR"
           | [] -> fail (at validator_end) "expected END VALIDATOR");
          let validator = { name = validator_name; arguments; body;
            span = join_span header_span (at validator_end) } in
          take_validators (validator :: acc)
      | _ -> List.rev acc
    in
    let validators = take_validators [] in
    (match validators with
     | [] -> fail eof "at least one VALIDATOR is required"
     | _ -> ());
    let contract_end = take () in
    (match contract_end.tokens with
     | [{kind=Keyword End; _}; {kind=Keyword Contract; _}] -> ()
     | token :: _ -> fail token.span "expected END CONTRACT"
     | [] -> fail (at contract_end) "expected END CONTRACT");
    if !index <> count then fail (at lines.(!index)) "trailing input after END CONTRACT";
    Ok {contract_name; target; ledger; additional_ledgers; consts; witnesses; validators;
        span=join_span contract_name.span (at contract_end)}
  with Parse_error error -> Error error

let parse ~filename source =
  match Syntax.lex ~filename source with
  | Error error -> Error error
  | Ok lines -> parse_lines ~filename lines

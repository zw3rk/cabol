type span = Ep_syntax.span

type pascal_type_name = { type_name : string; type_span : span }

type init =
  | Init_bool of bool * span
  | Init_zero_bytes of int * span
  | Init_string of string * span
  | Init_int of string * span

type const_decl = {
  const_name : string;
  const_value : string;
  span : span;
  value_span : span;
}

type ledger_decl = {
  ledger_name : string;
  ledger_type : pascal_type_name;
  ledger_init : init option;
  span : span;
}

type witness_decl = {
  witness_name : string;
  witness_type : pascal_type_name;
  witness_init : init option;
  span : span;
}

type param_decl = {
  param_name : string;
  param_type : pascal_type_name;
  param_init : init option;
  span : span;
}

type var_decl = {
  var_name : string;
  var_type : pascal_type_name;
  var_init : init option;
  span : span;
}

type expression =
  | Bool_lit of bool * span
  | Int_lit of string * span
  | String_lit of string * span
  | Zero_bytes of int * span
  | Ref of string * span
  | Not of expression * span
  | And of expression * expression * span
  | Or of expression * expression * span
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span
  | Hash of { func_span : span; args : expression list; span : span }

type fetch_stmt = {
  fetch_target : string;
  target_span : span;
  func_name : string;
  func_span : span;
  arg_count : int;
  span : span;
}

type write_stmt = {
  func_name : string;
  write_target : string;
  write_value : expression;
  disclosed : bool;
  span : span;
}

type assign_stmt = {
  assign_target : string;
  target_span : span;
  assign_value : expression;
  span : span;
}

type statement =
  | Require of expression * span
  | Assign of assign_stmt
  | Fetch of fetch_stmt
  | Write of write_stmt
  | If of {
      condition : expression;
      then_body : statement list;
      else_body : statement list;
      span : span;
    }
  | Return_unit of span

type circuit = {
  circuit_name : string;
  params : param_decl list;
  vars : var_decl list;
  body : statement list;
  span : span;
}

type program = {
  program_name : string;
  target : string;
  target_span : span;
  consts : const_decl list;
  ledgers : ledger_decl list;
  witnesses : witness_decl list;
  circuits : circuit list;
  span : span;
}

type diagnostic = { code : string; message : string; span : span }

let pos0 (pos : Ep_syntax.pos) = { pos with col = max 0 (pos.col - 1) }
let zero_span (span : Ep_syntax.span) =
  { span with start_p = pos0 span.start_p; end_p = pos0 span.end_p }

let diagnostic code message span = { code; message; span = zero_span span }

exception Parse_failure of diagnostic

let lower word = String.lowercase_ascii word

(* [Bytes<N>] / [ZeroBytes<N>] numeric suffixes, case-insensitive. *)
let suffix_width prefix name =
  let name = lower name and prefix = lower prefix in
  let plen = String.length prefix and nlen = String.length name in
  if nlen > plen && String.sub name 0 plen = prefix then
    int_of_string_opt (String.sub name plen (nlen - plen))
  else None

let parse ~filename source =
  match Ep_lex.tokenize ~file:filename source with
  | Error error ->
      Error [ diagnostic "PASCARD-PRIVACY-LEX" error.message error.at ]
  | Ok tokens ->
      let tokens = Array.of_list tokens in
      let index = ref 0 in
      let current () = tokens.(!index) in
      let peek offset = tokens.(!index + offset) in
      let count () = Array.length tokens - !index in
      let take () = let token = current () in incr index; token in
      let fail token message =
        raise
          (Parse_failure
             (diagnostic "PASCARD-PRIVACY-SYNTAX" message token.Ep_lex.span))
      in
      let is_word token word =
        match token.Ep_lex.kind with
        | Ep_lex.K_ident actual -> String.equal (lower actual) (lower word)
        | _ -> false
      in
      let expect kind =
        let token = take () in
        if token.Ep_lex.kind <> kind then
          fail token
            (Printf.sprintf "Expected %s, found %s"
               (Ep_lex.kind_name kind) (Ep_lex.kind_name token.Ep_lex.kind));
        token
      in
      let expect_word word =
        let token = take () in
        if not (is_word token word) then fail token ("Expected '" ^ word ^ "'");
        token
      in
      let identifier () =
        let token = take () in
        match token.Ep_lex.kind with
        | Ep_lex.K_ident name -> name, token
        | _ -> fail token "Expected an identifier"
      in
      let join first last =
        let first = zero_span first.Ep_lex.span in
        let last = zero_span last.Ep_lex.span in
        { first with end_p = last.end_p }
      in
      let join_spans (first : Ep_syntax.span) (last : Ep_syntax.span) =
        { first with end_p = last.end_p }
      in
      let expression_span = function
        | Bool_lit (_, span) | Int_lit (_, span) | String_lit (_, span)
        | Zero_bytes (_, span) | Ref (_, span) | Not (_, span)
        | And (_, _, span) | Or (_, _, span) | Equal (_, _, span)
        | Not_equal (_, _, span) -> span
        | Hash { span; _ } -> span
      in
      let rec parse_expression () = parse_or ()
      and parse_or () =
        let left = parse_and () in
        let rec loop left =
          match (current ()).Ep_lex.kind with
          | Ep_lex.K_or ->
              ignore (take ());
              let right = parse_and () in
              loop (Or (left, right, join_expr left right))
          | _ -> left
        in
        loop left
      and parse_and () =
        let left = parse_comparison () in
        let rec loop left =
          match (current ()).Ep_lex.kind with
          | Ep_lex.K_and ->
              ignore (take ());
              let right = parse_comparison () in
              loop (And (left, right, join_expr left right))
          | _ -> left
        in
        loop left
      and parse_comparison () =
        let left = parse_unary () in
        match (current ()).Ep_lex.kind with
        | (Ep_lex.K_eq | Ep_lex.K_ne) as op ->
            ignore (take ());
            let right = parse_unary () in
            let span = join_expr left right in
            if op = Ep_lex.K_eq then Equal (left, right, span)
            else Not_equal (left, right, span)
        | _ -> left
      and parse_unary () =
        match (current ()).Ep_lex.kind with
        | Ep_lex.K_not ->
            let first = take () in
            let operand = parse_unary () in
            Not
              ( operand,
                join_spans (zero_span first.Ep_lex.span)
                  (expression_span operand) )
        | _ -> parse_primary ()
      and parse_primary () =
        let token = take () in
        match token.Ep_lex.kind with
        | Ep_lex.K_ident name when lower name = "true" ->
            Bool_lit (true, zero_span token.Ep_lex.span)
        | Ep_lex.K_ident name when lower name = "false" ->
            Bool_lit (false, zero_span token.Ep_lex.span)
        | Ep_lex.K_ident name when lower name = "persistenthash" ->
            let func_span = zero_span token.Ep_lex.span in
            ignore (expect Ep_lex.K_lparen);
            let args = parse_call_args () in
            let closing = expect Ep_lex.K_rparen in
            Hash { func_span; args; span = join token closing }
        | Ep_lex.K_ident name -> (
            match suffix_width "zerobytes" name with
            | Some width ->
                Zero_bytes (width, zero_span token.Ep_lex.span)
            | None ->
                if
                  count () > 0
                  && (peek 0).Ep_lex.kind = Ep_lex.K_dot
                then fail token "Unexpected '.' in expression"
                else Ref (name, zero_span token.Ep_lex.span))
        | Ep_lex.K_int value ->
            Int_lit (value, zero_span token.Ep_lex.span)
        | Ep_lex.K_string value ->
            String_lit (value, zero_span token.Ep_lex.span)
        | Ep_lex.K_lparen ->
            let expression = parse_expression () in
            let closing = expect Ep_lex.K_rparen in
            set_expr_span (join token closing) expression
        | _ -> fail token "Expected an expression"
      and parse_call_args () =
        match (current ()).Ep_lex.kind with
        | Ep_lex.K_rparen -> []
        | _ ->
            let first = parse_expression () in
            let rec loop acc =
              match (current ()).Ep_lex.kind with
              | Ep_lex.K_comma ->
                  ignore (take ());
                  loop (parse_expression () :: acc)
              | _ -> List.rev acc
            in
            loop [ first ]
      and join_expr left right =
        let a = expression_span left and b = expression_span right in
        { a with end_p = b.end_p }
      and set_expr_span span = function
        | Bool_lit (value, _) -> Bool_lit (value, span)
        | Int_lit (value, _) -> Int_lit (value, span)
        | String_lit (value, _) -> String_lit (value, span)
        | Zero_bytes (width, _) -> Zero_bytes (width, span)
        | Ref (name, _) -> Ref (name, span)
        | Not (value, _) -> Not (value, span)
        | And (left, right, _) -> And (left, right, span)
        | Or (left, right, _) -> Or (left, right, span)
        | Equal (left, right, _) -> Equal (left, right, span)
        | Not_equal (left, right, _) -> Not_equal (left, right, span)
        | Hash { func_span; args; _ } -> Hash { func_span; args; span }
      in
      let parse_type_name () =
        let name, token = identifier () in
        { type_name = name; type_span = zero_span token.Ep_lex.span }
      in
      let parse_init () =
        match (current ()).Ep_lex.kind with
        | Ep_lex.K_assign ->
            ignore (take ());
            if (current ()).Ep_lex.kind = Ep_lex.K_eof then
              fail (current ()) "Expected an initializer after :=";
            let token = take () in
            let init =
              match token.Ep_lex.kind with
              | Ep_lex.K_ident name when lower name = "true" ->
                  Init_bool (true, zero_span token.Ep_lex.span)
              | Ep_lex.K_ident name when lower name = "false" ->
                  Init_bool (false, zero_span token.Ep_lex.span)
              | Ep_lex.K_ident name -> (
                  match suffix_width "zerobytes" name with
                  | Some width ->
                      Init_zero_bytes (width, zero_span token.Ep_lex.span)
                  | None ->
                      fail token
                        "Expected True, False, ZeroBytes<N> or a literal initializer")
              | Ep_lex.K_string value ->
                  Init_string (value, zero_span token.Ep_lex.span)
              | Ep_lex.K_int value ->
                  Init_int (value, zero_span token.Ep_lex.span)
              | _ ->
                  fail token
                    "Expected True, False, ZeroBytes<N> or a literal initializer"
            in
            Some init
        | _ -> None
      in
      let parse_const () =
        let first = expect Ep_lex.K_const in
        let name, _ = identifier () in
        ignore (expect Ep_lex.K_eq);
        let value_token = take () in
        let value =
          match value_token.Ep_lex.kind with
          | Ep_lex.K_string text -> text
          | _ -> fail value_token "Constant initializers are string literals"
        in
        let last = expect Ep_lex.K_semi in
        {
          const_name = name;
          const_value = value;
          span = join first last;
          value_span = zero_span value_token.Ep_lex.span;
        }
      in
      let parse_typed_decl keyword =
        let first = expect_word keyword in
        let name, _ = identifier () in
        ignore (expect Ep_lex.K_colon);
        let value_type = parse_type_name () in
        let initial_value = parse_init () in
        let last = expect Ep_lex.K_semi in
        name, value_type, initial_value, join first last
      in
      let rec parse_statement () =
        match (current ()).Ep_lex.kind with
        | Ep_lex.K_require ->
            let first = take () in
            ignore (expect Ep_lex.K_lparen);
            let condition = parse_expression () in
            ignore (expect Ep_lex.K_rparen);
            let last = expect Ep_lex.K_semi in
            Require (condition, join first last)
        | Ep_lex.K_if ->
            let first = take () in
            let condition = parse_expression () in
            ignore (expect Ep_lex.K_then);
            let then_body, then_block, then_last = parse_arm () in
            let else_body, else_block, else_last =
              match (current ()).Ep_lex.kind with
              | Ep_lex.K_else ->
                  ignore (take ());
                  parse_arm ()
              | _ -> [], false, then_last
            in
            let has_else = else_body <> [] || else_block in
            (* A block arm needs an explicit terminator; a
               single-statement arm consumed its own. *)
            let needs_semi, last_token =
              if has_else then (else_block, else_last)
              else (then_block, then_last)
            in
            let last =
              if needs_semi then expect Ep_lex.K_semi else last_token
            in
            If
              {
                condition;
                then_body;
                else_body;
                span = join first last;
              }
        | Ep_lex.K_ident word when lower word = "return" ->
            let first = take () in
            let unit_token = expect Ep_lex.K_unit in
            let last =
              match (current ()).Ep_lex.kind with
              | Ep_lex.K_semi -> take ()
              | _ -> unit_token
            in
            Return_unit (join first last)
        | Ep_lex.K_ident word when lower word = "midnightv1" ->
            let first = take () in
            ignore (expect Ep_lex.K_dot);
            let func_name, _ = identifier () in
            ignore (expect Ep_lex.K_lparen);
            let target, _ = identifier () in
            ignore (expect Ep_lex.K_comma);
            let value = parse_expression () in
            ignore (expect Ep_lex.K_rparen);
            let disclosed =
              match (current ()).Ep_lex.kind with
              | Ep_lex.K_with ->
                  ignore (take ());
                  ignore (expect_word "disclosure");
                  true
              | _ -> false
            in
            let last = expect Ep_lex.K_semi in
            Write
              {
                func_name;
                write_target = target;
                write_value = value;
                disclosed;
                span = join first last;
              }
        | Ep_lex.K_ident _ ->
            let target, first = identifier () in
            let target_span = zero_span first.Ep_lex.span in
            ignore (expect Ep_lex.K_assign);
            if
              count () > 1
              && is_word (current ()) "midnightv1"
              && (peek 1).Ep_lex.kind = Ep_lex.K_dot
            then (
              let _module_token = take () in
              ignore (expect Ep_lex.K_dot);
              let func_name, func_token = identifier () in
              ignore (expect Ep_lex.K_lparen);
              let args = parse_call_args () in
              ignore (expect Ep_lex.K_rparen);
              let last = expect Ep_lex.K_semi in
              Fetch
                {
                  fetch_target = target;
                  target_span;
                  func_name;
                  func_span = zero_span func_token.Ep_lex.span;
                  arg_count = List.length args;
                  span = join first last;
                })
            else (
              let value = parse_expression () in
              let last = expect Ep_lex.K_semi in
              Assign
                {
                  assign_target = target;
                  target_span;
                  assign_value = value;
                  span = join first last;
                })
        | _ -> fail (current ()) "Unsupported statement in privacy circuit"
      and parse_arm () =
        match (current ()).Ep_lex.kind with
        | Ep_lex.K_begin ->
            ignore (take ());
            let rec body acc =
              match (current ()).Ep_lex.kind with
              | Ep_lex.K_end -> List.rev acc
              | Ep_lex.K_eof ->
                  fail (current ()) "Expected 'end' before end of input"
              | _ -> body (parse_statement () :: acc)
            in
            let statements = body [] in
            let ending = expect Ep_lex.K_end in
            statements, true, ending
        | _ ->
            let statement = parse_statement () in
            [ statement ], false, take_last_token ()
      and take_last_token () =
        (* Rewind one token: the span ends at the previously consumed
           token. The token array always holds at least the leading
           [program] token, so [!index - 1] is in bounds whenever a
           statement was parsed. *)
        tokens.(!index - 1)
      in
      let parse_circuit () =
        let first = expect_word "circuit" in
        let name, _ = identifier () in
        ignore (expect Ep_lex.K_semi);
        let params = ref [] and vars = ref [] in
        let rec declarations () =
          match (current ()).Ep_lex.kind with
          | Ep_lex.K_params ->
              let keyword = take () in
              let name, _ = identifier () in
              ignore (expect Ep_lex.K_colon);
              let param_type = parse_type_name () in
              let param_init = parse_init () in
              let last = expect Ep_lex.K_semi in
              params :=
                {
                  param_name = name;
                  param_type;
                  param_init;
                  span = join keyword last;
                }
                :: !params;
              declarations ()
          | Ep_lex.K_var ->
              let keyword = take () in
              let name, _ = identifier () in
              ignore (expect Ep_lex.K_colon);
              let var_type = parse_type_name () in
              let var_init = parse_init () in
              let last = expect Ep_lex.K_semi in
              vars :=
                {
                  var_name = name;
                  var_type;
                  var_init;
                  span = join keyword last;
                }
                :: !vars;
              declarations ()
          | Ep_lex.K_begin -> ()
          | _ -> fail (current ()) "Expected 'params', 'var' or 'begin'"
        in
        declarations ();
        ignore (expect Ep_lex.K_begin);
        let rec body acc =
          match (current ()).Ep_lex.kind with
          | Ep_lex.K_end -> List.rev acc
          | Ep_lex.K_eof ->
              fail (current ()) "Expected 'end' before end of input"
          | _ -> body (parse_statement () :: acc)
        in
        let statements = body [] in
        let ending = expect Ep_lex.K_end in
        {
          circuit_name = name;
          params = List.rev !params;
          vars = List.rev !vars;
          body = statements;
          span = join first ending;
        }
      in
      try
        let start = expect Ep_lex.K_program in
        let name, _ = identifier () in
        ignore (expect Ep_lex.K_semi);
        ignore (expect_word "target");
        let target, target_token = identifier () in
        let target_span = zero_span target_token.Ep_lex.span in
        ignore (expect Ep_lex.K_semi);
        let rec many_const acc =
          match (current ()).Ep_lex.kind with
          | Ep_lex.K_const -> many_const (parse_const () :: acc)
          | _ -> List.rev acc
        in
        let consts = many_const [] in
        let rec many_keyword acc keyword parse =
          if
            match (current ()).Ep_lex.kind with
            | Ep_lex.K_ident word ->
                String.equal (lower word) keyword
            | _ -> false
          then
            let name, value_type, initial_value, span = parse () in
            many_keyword ((name, value_type, initial_value, span) :: acc)
              keyword parse
          else List.rev acc
        in
        let ledgers =
          List.map
            (fun (ledger_name, ledger_type, ledger_init, span) ->
              { ledger_name; ledger_type; ledger_init; span })
            (many_keyword [] "ledger" (fun () -> parse_typed_decl "ledger"))
        in
        let witnesses =
          List.map
            (fun (witness_name, witness_type, witness_init, span) ->
              { witness_name; witness_type; witness_init; span })
            (many_keyword [] "witness" (fun () -> parse_typed_decl "witness"))
        in
        let rec many_circuits acc =
          match (current ()).Ep_lex.kind with
          | Ep_lex.K_ident word when lower word = "circuit" ->
              let circuit = parse_circuit () in
              let separator = take () in
              (match separator.Ep_lex.kind with
              | Ep_lex.K_semi -> many_circuits (circuit :: acc)
              | Ep_lex.K_dot ->
                  ignore (expect Ep_lex.K_eof);
                  List.rev (circuit :: acc)
              | _ ->
                  fail separator "Expected ';' or '.' after circuit end")
          | Ep_lex.K_eof ->
              if acc = [] then fail (current ()) "Expected at least one circuit"
              else fail (current ()) "Expected 'circuit'"
          | _ -> fail (current ()) "Expected 'circuit'"
        in
        let circuits = many_circuits [] in
        let ending = tokens.(Array.length tokens - 1) in
        Ok
          {
            program_name = name;
            target;
            target_span;
            consts;
            ledgers;
            witnesses;
            circuits;
            span = join start ending;
          }
      with Parse_failure diagnostic -> Error [ diagnostic ]

let suffix_width_bytes name = suffix_width "bytes" name

let expression_span = function
  | Bool_lit (_, span) | Int_lit (_, span) | String_lit (_, span)
  | Zero_bytes (_, span) | Ref (_, span) | Not (_, span)
  | And (_, _, span) | Or (_, _, span) | Equal (_, _, span)
  | Not_equal (_, _, span) -> span
  | Hash { span; _ } -> span

let statement_span = function
  | Require (_, span) -> span
  | Assign assign -> assign.span
  | Fetch fetch -> fetch.span
  | Write write -> write.span
  | If { span; _ } -> span
  | Return_unit span -> span

let claims_source ~filename ~source =
  let has_ident word tokens =
    List.exists
      (fun token ->
        match token.Ep_lex.kind with
        | Ep_lex.K_ident actual -> String.equal (lower actual) word
        | _ -> false)
      tokens
  in
  (* Privacy grammar: circuits with witness declarations. Disclosure,
     target and validation markers are never dispatch rules: a
     disclosure-free, wrong-target or otherwise invalid privacy source
     still routes here so this checker reports the failure instead of
     falling back to the Boolean route. *)
  let privacy_grammar tokens =
    has_ident "circuit" tokens && has_ident "witness" tokens
  in
  match Ep_lex.tokenize ~file:filename source with
  | Ok tokens -> privacy_grammar tokens
  | Error _ ->
      (* Lexical dispatch cannot depend on a clean lex either: fall back
         to a case-insensitive source-text scan so lex-broken privacy
         sources still route here. Ordinary sources name neither
         circuit nor witness. *)
      let lowered = String.lowercase_ascii source in
      let contains needle =
        let nlen = String.length needle
        and slen = String.length lowered in
        let rec scan index =
          index + nlen <= slen
          && (String.sub lowered index nlen = needle || scan (index + 1))
        in
        scan 0
      in
      contains "circuit" && contains "witness"

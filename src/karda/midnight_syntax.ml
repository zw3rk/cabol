type span = {
  filename : string;
  line_start : int;
  col_start : int;
  line_end : int;
  col_end : int;
}

type expression =
  | Boolean of bool * span
  | Reference of string * span
  | And of expression * expression * span
  | Or of expression * expression * span
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span

type initial_value = Boolean_initial of bool | Invalid_initial of span

type lambda_statement =
  | Require of { message : string; condition : expression; span : span }
  | Write of {
      module_name : string;
      function_name : string;
      ledger_symbol : string;
      value : expression;
      span : span;
    }

type lambda = {
  name : string;
  parameters : (string * span) list;
  statements : lambda_statement list;
  final : lambda_statement option;
  span : span;
}

type binding = {
  name : string;
  combinator_module : string;
  combinator_name : string;
  ledger_symbol : string;
  initial_value : initial_value;
  lambda_name : string;
  span : span;
}

type exported_entry = {
  export_module : string;
  export_name : string;
  export_symbol : string;
  binding_name : string;
  span : span;
}

type program = {
  filename : string;
  import_symbols : string list;
  lambda : lambda;
  binding : binding;
  export : exported_entry;
  span : span;
}

type diagnostic = { code : string; message : string; span : span }

let span_of_token filename (token : Locked_lex.ltoken) =
  {
    filename;
    line_start = token.line;
    col_start = max 0 (token.col - 1);
    line_end = token.line;
    col_end = max 0 (token.end_col - 1);
  }

let span_of_range (first : span) (last : span) =
  { first with line_end = last.line_end; col_end = last.col_end }

let point filename line column =
  { filename; line_start = line; col_start = max 0 (column - 1);
    line_end = line; col_end = max 0 (column - 1) }

exception Parse_error of diagnostic

let claims_source ~filename:_ ~source =
  let has_import tokens =
    let rec scan = function
      | { Locked_lex.tok = Locked_lex.TIdent "imports"; _ }
        :: { tok = Locked_lex.TColon; _ }
        :: { tok = Locked_lex.TSym "MidnightV1"; _ }
        :: { tok = Locked_lex.TSemi; _ } :: _ -> true
      | _ :: rest -> scan rest
      | [] -> false
    in
    scan tokens
  in
  let has_transition_binding tokens =
    let rec scan = function
      | { Locked_lex.tok = Locked_lex.TIdent "booleanTransition"; _ }
        :: { tok = Locked_lex.TLbrack; _ }
        :: { tok = Locked_lex.TSym _; _ }
        :: _ -> true
      | _ :: rest -> scan rest
      | [] -> false
    in
    scan tokens
  in
  match Locked_lex.lex source with
  | Error _ -> false
  | Ok tokens -> has_import tokens && has_transition_binding tokens

let parse ~filename source =
  let failure span message =
    raise (Parse_error { code = "KARDA-MIDNIGHT-PARSE"; message; span })
  in
  match Locked_lex.lex source with
  | Error ((lex_span : Locked_ast.S.span), message) ->
      let span = {
        filename;
        line_start = lex_span.start_pos.line;
        col_start = max 0 (lex_span.start_pos.column - 1);
        line_end = lex_span.end_pos.line;
        col_end = max 0 (lex_span.end_pos.column - 1);
      } in
      Error [{ code = "KARDA-MIDNIGHT-LEX"; message; span }]
  | Ok tokens ->
      let tokens = Array.of_list tokens in
      let index = ref 0 in
      let current () = if !index < Array.length tokens then Some tokens.(!index) else None in
      let take () = let token = current () in if token <> None then incr index; token in
      let token_span token = span_of_token filename token in
      let current_span () =
        match current () with
        | Some token -> token_span token
        | None -> point filename 1 1
      in
      let peek () = Option.map (fun token -> token.Locked_lex.tok) (current ()) in
      let expect expected description =
        match take () with
        | Some token when token.Locked_lex.tok = expected -> token
        | Some token -> failure (token_span token) ("Expected " ^ description)
        | None -> failure (current_span ()) ("Expected " ^ description)
      in
      let ident () =
        match take () with
        | Some ({ tok = Locked_lex.TIdent name; _ } as token) -> name, token
        | Some token -> failure (token_span token) "Expected a q identifier"
        | None -> failure (current_span ()) "Expected a q identifier"
      in
      let symbol () =
        match take () with
        | Some ({ tok = Locked_lex.TSym name; _ } as token) -> name, token
        | Some token -> failure (token_span token) "Expected a backtick symbol"
        | None -> failure (current_span ()) "Expected a backtick symbol"
      in
      let expression_span = function
        | Boolean (_, span) | Reference (_, span) | And (_, _, span)
        | Or (_, _, span) | Equal (_, _, span) | Not_equal (_, _, span) -> span
      in
      let rec parse_expression () = parse_or ()
      and parse_or () =
        let left = parse_and () in
        let rec loop left =
          match peek () with
          | Some Locked_lex.TBar ->
              let op = Option.get (take ()) in
              let right = parse_and () in
              let span = span_of_range (expression_span left) (expression_span right) in
              ignore op;
              loop (Or (left, right, span))
          | _ -> left
        in
        loop left
      and parse_and () =
        let left = parse_comparison () in
        let rec loop left =
          match peek () with
          | Some Locked_lex.TAmp ->
              ignore (take ());
              let right = parse_comparison () in
              loop (And (left, right,
                span_of_range (expression_span left) (expression_span right)))
          | _ -> left
        in
        loop left
      and parse_comparison () =
        let left = parse_primary () in
        match peek () with
        | Some ((Locked_lex.TEq | Locked_lex.TNe) as op) ->
            ignore (take ());
            let right = parse_primary () in
            let span = span_of_range (expression_span left) (expression_span right) in
            if op = Locked_lex.TEq then Equal (left, right, span)
            else Not_equal (left, right, span)
        | _ -> left
      and parse_primary () =
        match take () with
        | Some ({ tok = Locked_lex.TBool value; _ } as token) ->
            Boolean (value, token_span token)
        | Some ({ tok = Locked_lex.TIdent name; _ } as token) ->
            Reference (name, token_span token)
        | Some ({ tok = Locked_lex.TLParen; _ } as open_token) ->
            let expression = parse_expression () in
            let close_token = expect Locked_lex.TRParen "`)`" in
            let span = span_of_range (token_span open_token) (token_span close_token) in
            with_expr_span expression span
        | Some token -> failure (token_span token) "Expected Boolean q expression"
        | None -> failure (current_span ()) "Expected Boolean q expression"
      and with_expr_span expression span =
        match expression with
        | Boolean (value, _) -> Boolean (value, span)
        | Reference (name, _) -> Reference (name, span)
        | And (left, right, _) -> And (left, right, span)
        | Or (left, right, _) -> Or (left, right, span)
        | Equal (left, right, _) -> Equal (left, right, span)
        | Not_equal (left, right, _) -> Not_equal (left, right, span)
      in
      let parse_write () =
        let module_name, first = ident () in
        ignore (expect Locked_lex.TDot "`.` after module name");
        let function_name, _ = ident () in
        ignore (expect Locked_lex.TLbrack "`[` for write action");
        let ledger_symbol, _ = symbol () in
        ignore (expect Locked_lex.TSemi "`;` after ledger symbol");
        let value = parse_expression () in
        let close = expect Locked_lex.TRbrack "`]` after write action" in
        let span = span_of_range (token_span first) (token_span close) in
        (module_name, function_name, ledger_symbol, value, span)
      in
      let parse_require () =
        let word, first = ident () in
        if word <> "require" then failure (token_span first) "Expected `require`";
        ignore (expect Locked_lex.TLbrack "`[` after require");
        let message = match take () with
          | Some { tok = Locked_lex.TStr message; _ } -> message
          | Some token -> failure (token_span token) "Require needs a string message"
          | None -> failure (current_span ()) "Require needs a string message"
        in
        ignore (expect Locked_lex.TSemi "`;` between require message and condition");
        let condition = parse_expression () in
        let close = expect Locked_lex.TRbrack "`]` after require condition" in
        Require { message; condition;
          span = span_of_range (token_span first) (token_span close) }
      in
      let parse_lambda () =
        let name, first = ident () in
        ignore (expect Locked_lex.TColon "`:` after lambda name");
        ignore (expect Locked_lex.TLbrace "`{` before lambda");
        ignore (expect Locked_lex.TLbrack "`[` before lambda parameters");
        let parameters = ref [] in
        let rec parse_params () =
          let name, token = ident () in
          parameters := (name, token_span token) :: !parameters;
          match peek () with
          | Some Locked_lex.TSemi -> ignore (take ()); parse_params ()
          | Some Locked_lex.TRbrack -> ()
          | _ -> failure (current_span ()) "Expected `;` or `]` after lambda parameter"
        in
        parse_params ();
        ignore (expect Locked_lex.TRbrack "`]` after lambda parameters");
        let statements = ref [] in
        let final = ref None in
        let rec body () =
          match peek () with
          | Some (Locked_lex.TIdent "require") ->
              statements := parse_require () :: !statements;
              ignore (expect Locked_lex.TSemi "`;` after require statement");
              body ()
          | Some (Locked_lex.TIdent "MidnightV1") ->
              let module_name, function_name, ledger_symbol, value, span = parse_write () in
              let write = Write { module_name; function_name; ledger_symbol; value; span } in
              (match peek () with
               | Some Locked_lex.TSemi ->
                   ignore (take ());
                   statements := write :: !statements;
                   body ()
               | Some Locked_lex.TRbrace -> final := Some write
               | _ -> failure (current_span ()) "Expected `;` or `}` after write action");
          | Some Locked_lex.TRbrace -> ()
          | _ -> failure (current_span ()) "Unsupported q-lambda statement"
        in
        body ();
        let close = expect Locked_lex.TRbrace "`}` after lambda body" in
        (match peek () with Some Locked_lex.TSemi -> ignore (take ()) | _ -> ());
        { name; parameters = List.rev !parameters;
          statements = List.rev !statements; final = !final;
          span = span_of_range (token_span first) (token_span close) }
      in
      let parse_imports () =
        let word, first = ident () in
        if word <> "imports" then failure (token_span first) "Expected imports declaration";
        ignore (expect Locked_lex.TColon "`:` after imports");
        let symbol, _ = symbol () in
        let close = expect Locked_lex.TSemi "`;` after imports declaration" in
        ([symbol], span_of_range (token_span first) (token_span close))
      in
      let parse_binding () =
        let name, first = ident () in
        ignore (expect Locked_lex.TColon "`:` after binding name");
        let combinator_module, _ = ident () in
        ignore (expect Locked_lex.TDot "`.` after combinator module");
        let combinator_name, _ = ident () in
        ignore (expect Locked_lex.TLbrack "`[` before booleanTransition arguments");
        let ledger_symbol, _ = symbol () in
        ignore (expect Locked_lex.TSemi "`;` after ledger symbol");
        let initial_value = match take () with
          | Some ({ tok = Locked_lex.TBool value; _ } as token) ->
              Boolean_initial value, token_span token
          | Some token -> Invalid_initial (token_span token), token_span token
          | None -> failure (current_span ()) "Expected Boolean ledger initial value"
        in
        ignore (expect Locked_lex.TSemi "`;` after ledger initial value");
        let lambda_name, _ = ident () in
        let close = expect Locked_lex.TRbrack "`]` after booleanTransition arguments" in
        let ending = match peek () with
          | Some Locked_lex.TSemi -> Option.get (take ())
          | _ -> close
        in
        {
          name; combinator_module; combinator_name; ledger_symbol;
          initial_value = fst initial_value; lambda_name;
          span = span_of_range (token_span first) (token_span ending);
        }
      in
      let parse_export () =
        let module_name, first = ident () in
        ignore (expect Locked_lex.TDot "`.` after export module");
        let export_name, _ = ident () in
        ignore (expect Locked_lex.TLbrack "`[` before export arguments");
        let export_symbol, _ = symbol () in
        ignore (expect Locked_lex.TSemi "`;` between export symbol and binding");
        let binding_name, _ = ident () in
        let close = expect Locked_lex.TRbrack "`]` after export arguments" in
        let ending = match peek () with
          | Some Locked_lex.TSemi -> Option.get (take ())
          | _ -> close
        in
        { export_module = module_name; export_name; export_symbol; binding_name;
          span = span_of_range (token_span first) (token_span ending) }
      in
      try
        let imports, start_span = parse_imports () in
        let lambda = parse_lambda () in
        let binding = parse_binding () in
        let export = parse_export () in
        (match current () with
         | Some token -> failure (token_span token) "Unexpected trailing q tokens"
         | None ->
             let span = span_of_range start_span export.span in
             Ok { filename; import_symbols = imports; lambda; binding; export; span })
      with Parse_error error -> Error [error]

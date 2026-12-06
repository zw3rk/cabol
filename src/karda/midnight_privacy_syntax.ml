type span = {
  filename : string;
  line_start : int;
  col_start : int;
  line_end : int;
  col_end : int;
}

type expression =
  | Bool of bool * span
  | Int of int * span
  | String of string * span
  | Backtick of string * span
  | Name of string * span
  | And of expression * expression * span
  | Or of expression * expression * span
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span
  | Index of expression * expression * span
  | Apply of { module_name : string; combinator : string;
               args : expression list; span : span }

type statement =
  | Require of { code : string; condition : expression; span : span }
  | Bind of { name : string; name_span : span; value : expression; span : span }

type lambda = {
  name : string;
  name_span : span;
  parameters : (string * span) list;
  statements : statement list;
  tail : expression;
  span : span;
}

type top_declaration = {
  name : string;
  name_span : span;
  module_name : string;
  combinator : string;
  args : expression list;
  span : span;
}

type export_decl = {
  symbol : string;
  symbol_span : span;
  entry_name : string;
  entry_span : span;
  span : span;
}

type program = {
  filename : string;
  import_symbol : string;
  import_span : span;
  declarations : top_declaration list;
  lambdas : lambda list;
  exports : export_decl list;
  span : span;
}

type diagnostic = { code : string; message : string; span : span }

let span_of_token filename (token : Midnight_lex.ltoken) =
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

let privacy_combinator name =
  name = "fetchWitness" || name = "persistentHash"
  || name = "disclosedWrite" || name = "ledgerParam"
  || name = "ledgerBoolean" || name = "publicBoolean"
  || (String.length name > 11 && String.sub name 0 11 = "ledgerBytes")
  || (String.length name > 10 && String.sub name 0 10 = "ledgerUint")
  || (String.length name > 9 && String.sub name 0 9 = "zeroBytes")
  || (String.length name > 10 && String.sub name 0 10 = "publicBytes")
  || (String.length name > 10 && String.sub name 0 10 = "publicUint")
  || (String.length name > 5 && String.sub name 0 5 = "bytes")
  || (String.length name > 15 && String.sub name 0 15 = "witnessCallback")

let claims_source ~filename:_ ~source =
  match Midnight_lex.lex source with
  | Error _ -> false
  | Ok tokens ->
      let has_import = List.exists (function
        | { Midnight_lex.tok = Midnight_lex.TIdent "imports"; _ } -> true
        | _ -> false) tokens in
      let saw_midnight = List.exists (function
        | { Midnight_lex.tok = Midnight_lex.TSym "MidnightV1"; _ } -> true
        | _ -> false) tokens in
      let bounded_vector =
        let rec scan = function
          | { Midnight_lex.tok = Midnight_lex.TIdent "MidnightV1"; _ }
            :: { Midnight_lex.tok = Midnight_lex.TDot; _ }
            :: { Midnight_lex.tok = Midnight_lex.TIdent "vectorEntry"; _ }
            :: { Midnight_lex.tok = Midnight_lex.TLbrack; _ } :: _ -> true
          | _ :: rest -> scan rest
          | [] -> false
        in scan tokens
      in
      if not (has_import && saw_midnight) then false
      else if bounded_vector then false
      else
        (* A privacy combinator identifier anywhere in the token stream.
           The Boolean [booleanTransition]/[write] form has none of these,
           so it stays unclaimed. *)
        List.exists (function
          | { Midnight_lex.tok = Midnight_lex.TIdent name; _ } ->
              privacy_combinator name
          | _ -> false) tokens

let parse ~filename source =
  let failure span message =
    raise (Parse_error { code = "KARDA-MIDNIGHT-PRIVACY-PARSE"; message; span })
  in
  match Midnight_lex.lex source with
  | Error ((lex_span : Midnight_lex.S.span), message) ->
      let span = {
        filename;
        line_start = lex_span.start_pos.line;
        col_start = max 0 (lex_span.start_pos.column - 1);
        line_end = lex_span.end_pos.line;
        col_end = max 0 (lex_span.end_pos.column - 1);
      } in
      Error [{ code = "KARDA-MIDNIGHT-PRIVACY-LEX"; message; span }]
  | Ok tokens ->
      let tokens = Array.of_list tokens in
      let index = ref 0 in
      let current () = if !index < Array.length tokens then Some tokens.(!index) else None in
      let take () = let token = current () in if token <> None then incr index; token in
      let token_span token = span_of_token filename token in
      let current_span () =
        match current () with
        | Some token -> token_span token
        | None ->
            if Array.length tokens = 0 then point filename 1 1
            else
              let last = tokens.(Array.length tokens - 1) in
              point filename last.Midnight_lex.line last.Midnight_lex.end_col
      in
      let peek () = Option.map (fun token -> token.Midnight_lex.tok) (current ()) in
      let peek2 () =
        if !index + 1 < Array.length tokens then Some tokens.(!index + 1).Midnight_lex.tok
        else None
      in
      let expect expected description =
        match take () with
        | Some token when token.Midnight_lex.tok = expected -> token
        | Some token -> failure (token_span token) ("Expected " ^ description)
        | None -> failure (current_span ()) ("Expected " ^ description)
      in
      let ident () =
        match take () with
        | Some ({ tok = Midnight_lex.TIdent name; _ } as token) -> name, token
        | Some token -> failure (token_span token) "Expected a q identifier"
        | None -> failure (current_span ()) "Expected a q identifier"
      in
      let expression_span = function
        | Bool (_, span) | Int (_, span) | String (_, span)
        | Backtick (_, span) | Name (_, span) | And (_, _, span)
        | Or (_, _, span) | Equal (_, _, span) | Not_equal (_, _, span)
        | Index (_, _, span)
        | Apply { span; _ } -> span
      in
      let rec parse_expression () = parse_or ()
      and parse_or () =
        let left = parse_and () in
        let rec loop left =
          match peek () with
          | Some Midnight_lex.TBar ->
              ignore (take ());
              let right = parse_and () in
              let span = span_of_range (expression_span left) (expression_span right) in
              loop (Or (left, right, span))
          | _ -> left
        in
        loop left
      and parse_and () =
        let left = parse_comparison () in
        let rec loop left =
          match peek () with
          | Some Midnight_lex.TAmp ->
              ignore (take ());
              let right = parse_comparison () in
              loop (And (left, right,
                span_of_range (expression_span left) (expression_span right)))
          | _ -> left
        in
        loop left
      and parse_comparison () =
        let left = parse_application () in
        match peek () with
        | Some ((Midnight_lex.TEq | Midnight_lex.TNe) as op) ->
            ignore (take ());
            let right = parse_application () in
            let span = span_of_range (expression_span left) (expression_span right) in
            if op = Midnight_lex.TEq then Equal (left, right, span)
            else Not_equal (left, right, span)
        | _ -> left
      and parse_application () =
        let base = match current () with
          | Some ({ tok = Midnight_lex.TIdent module_name; _ } as first)
            when peek2 () = Some Midnight_lex.TDot ->
              ignore (take ());
              ignore (expect Midnight_lex.TDot "`:` after module name");
              let combinator, _ = ident () in
              ignore (expect Midnight_lex.TLbrack "`[` before combinator arguments");
              let args = parse_arg_list () in
              let close = expect Midnight_lex.TRbrack "`]` after combinator arguments" in
              Apply { module_name; combinator; args;
                      span = span_of_range (token_span first) (token_span close) }
          | _ -> parse_primary () in
        match base, current () with
        | Name _, Some { tok = Midnight_lex.TLbrack; _ } ->
            ignore (take ());
            let selected = parse_expression () in
            let close = expect Midnight_lex.TRbrack "`]` after array index" in
            Index (base, selected, span_of_range (expression_span base) (token_span close))
        | _ -> base
      and parse_arg_list () =
        match peek () with
        | Some Midnight_lex.TRbrack -> []
        | _ ->
            let first = parse_expression () in
            let rec loop acc =
              match peek () with
              | Some Midnight_lex.TSemi -> ignore (take ()); loop (parse_expression () :: acc)
              | _ -> List.rev acc
            in
            loop [first]
      and parse_primary () =
        match take () with
        | Some ({ tok = Midnight_lex.TBool value; _ } as token) ->
            Bool (value, token_span token)
        | Some ({ tok = Midnight_lex.TInt raw; _ } as token) ->
            let span = token_span token in
            if Z.fits_int raw then Int (Z.to_int raw, span)
            else failure span "Integer literal is outside the representable range"
        | Some ({ tok = Midnight_lex.TStr text; _ } as token) ->
            String (text, token_span token)
        | Some ({ tok = Midnight_lex.TSym name; _ } as token) ->
            Backtick (name, token_span token)
        | Some ({ tok = Midnight_lex.TIdent name; _ } as token) ->
            Name (name, token_span token)
        | Some ({ tok = Midnight_lex.TLParen; _ } as open_token) ->
            let expression = parse_expression () in
            let close_token = expect Midnight_lex.TRParen "`)` after parenthesized expression" in
            let span = span_of_range (token_span open_token) (token_span close_token) in
            with_expr_span expression span
        | Some token -> failure (token_span token) "Expected a q privacy expression"
        | None -> failure (current_span ()) "Expected a q privacy expression"
      and with_expr_span expression span =
        match expression with
        | Bool (value, _) -> Bool (value, span)
        | Int (value, _) -> Int (value, span)
        | String (text, _) -> String (text, span)
        | Backtick (name, _) -> Backtick (name, span)
        | Name (name, _) -> Name (name, span)
        | And (left, right, _) -> And (left, right, span)
        | Or (left, right, _) -> Or (left, right, span)
        | Equal (left, right, _) -> Equal (left, right, span)
        | Not_equal (left, right, _) -> Not_equal (left, right, span)
        | Index (base, selected, _) -> Index (base, selected, span)
        | Apply record -> Apply { record with span }
      in
      let parse_require () =
        let word, first = ident () in
        if word <> "require" then failure (token_span first) "Expected `require`";
        ignore (expect Midnight_lex.TLbrack "`[` after require");
        let code = match take () with
          | Some { tok = Midnight_lex.TStr code; _ } -> code
          | Some token -> failure (token_span token) "Require needs a string code"
          | None -> failure (current_span ()) "Require needs a string code"
        in
        ignore (expect Midnight_lex.TSemi "`;` between require code and condition");
        let condition = parse_expression () in
        let close = expect Midnight_lex.TRbrack "`]` after require condition" in
        Require { code; condition;
                  span = span_of_range (token_span first) (token_span close) }
      in
      let parse_lambda_statement () =
        match current (), peek2 () with
        | Some { tok = Midnight_lex.TIdent "require"; _ }, _ -> parse_require ()
        | Some ({ tok = Midnight_lex.TIdent name; _ } as name_token), Some Midnight_lex.TColon ->
            ignore (take ());
            ignore (expect Midnight_lex.TColon "`:` after binding name");
            let value = parse_expression () in
            Bind { name; name_span = token_span name_token; value;
                   span = span_of_range (token_span name_token) (expression_span value) }
        | _ -> failure (current_span ())
                 "A lambda body holds require guards, combinator bindings, and one final tail expression"
      in
      let parse_top_declaration () =
        let name, first = ident () in
        ignore (expect Midnight_lex.TColon "`:` after declaration name");
        let module_name, _ = ident () in
        ignore (expect Midnight_lex.TDot "`.` after module name");
        let combinator, _ = ident () in
        ignore (expect Midnight_lex.TLbrack "`[` before combinator arguments");
        let args = parse_arg_list () in
        let close = expect Midnight_lex.TRbrack "`]` after combinator arguments" in
        let ending = match peek () with
          | Some Midnight_lex.TSemi -> Option.get (take ())
          | _ -> close
        in
        { name; name_span = token_span first; module_name; combinator; args;
          span = span_of_range (token_span first) (token_span ending) }
      in
      let parse_export () =
        let module_name, first = ident () in
        if module_name <> "MidnightV1" then
          failure (token_span first) "Exports must use MidnightV1.export";
        ignore (expect Midnight_lex.TDot "`.` after export module");
        let export_name, export_token = ident () in
        if export_name <> "export" then
          failure (token_span export_token) "Exports must use MidnightV1.export";
        ignore (expect Midnight_lex.TLbrack "`[` before export arguments");
        let symbol, symbol_span = match take () with
          | Some ({ tok = Midnight_lex.TSym symbol; _ } as token) -> symbol, token_span token
          | Some token -> failure (token_span token) "Export needs a backtick entry symbol"
          | None -> failure (current_span ()) "Export needs a backtick entry symbol"
        in
        ignore (expect Midnight_lex.TSemi "`;` between export symbol and entry name");
        let entry_name, entry_token = ident () in
        let close = expect Midnight_lex.TRbrack "`]` after export arguments" in
        let ending = match peek () with
          | Some Midnight_lex.TSemi -> Option.get (take ())
          | _ -> close
        in
        { symbol; symbol_span; entry_name; entry_span = token_span entry_token;
          span = span_of_range (token_span first) (token_span ending) }
      in
      let parse_imports () =
        let word, first = ident () in
        if word <> "imports" then failure (token_span first) "Expected imports declaration";
        ignore (expect Midnight_lex.TColon "`:` after imports");
        let symbol, symbol_span = match take () with
          | Some ({ tok = Midnight_lex.TSym symbol; _ } as token) -> symbol, token_span token
          | Some token -> failure (token_span token) "Imports need a backtick module symbol"
          | None -> failure (current_span ()) "Imports need a backtick module symbol"
        in
        let close = expect Midnight_lex.TSemi "`;` after imports declaration" in
        (symbol, span_of_range (token_span first) (token_span close), symbol_span)
      in
      try
        let import_symbol, start_span, _ = parse_imports () in
        let declarations = ref [] in
        let lambdas = ref [] in
        let exports = ref [] in
        let rec top () =
          match current (), peek2 () with
          | None, _ -> ()
          | Some { tok = Midnight_lex.TIdent "MidnightV1"; _ }, Some Midnight_lex.TDot ->
              exports := parse_export () :: !exports;
              top ()
          | Some { tok = Midnight_lex.TIdent _; _ }, Some Midnight_lex.TColon ->
              (* Look ahead: [name:{] is a lambda; [name:Mod.comb[] is a declaration. *)
              let name_token = Option.get (current ()) in
              let saved = !index in
              ignore (take ()); ignore (take ());
              let is_lambda = match peek () with
                | Some Midnight_lex.TLbrace -> true
                | _ -> false
              in
              index := saved;
              if is_lambda then begin
                lambdas := parse_lambda_body () :: !lambdas;
                top ()
              end else begin
                ignore name_token;
                declarations := parse_top_declaration () :: !declarations;
                top ()
              end
          | Some token, _ -> failure (token_span token)
              "Expected a declaration, lambda, or MidnightV1.export"
        (* A lambda's last expression is its tail. The body loop uses this
           balanced-token lookahead to leave that expression for the normal
           parser, including scalar names and fixed vector indexing. *)
        and parse_lambda_body () =
          let name, first = ident () in
          let name_span = token_span first in
          ignore (expect Midnight_lex.TColon "`:` after lambda name");
          ignore (expect Midnight_lex.TLbrace "`{` before lambda");
          ignore (expect Midnight_lex.TLbrack "`[` before lambda parameters");
          let parameters = ref [] in
          let rec parse_params () =
            match peek () with
            | Some Midnight_lex.TRbrack -> ()
            | _ ->
                let name, token = ident () in
                parameters := (name, token_span token) :: !parameters;
                (match peek () with
                 | Some Midnight_lex.TSemi -> ignore (take ()); parse_params ()
                 | Some Midnight_lex.TRbrack -> ()
                 | _ -> failure (current_span ()) "Expected `;` or `]` after lambda parameter")
          in
          parse_params ();
          ignore (expect Midnight_lex.TRbrack "`]` after lambda parameters");
          let statements = ref [] in
          (* True when the remaining tokens up to the matching `}` form
             one tail expression. A name followed by `:` starts a binding,
             and `require` starts a guard statement. *)
          let at_tail_expression () =
            let depth_brack = ref 0 in
            let depth_brace = ref 0 in
            let depth_paren = ref 0 in
            let j = ref !index in
            let result = ref false in
            let stop = ref false in
            (match current (), peek2 () with
             | Some {Midnight_lex.tok=Midnight_lex.TIdent "require";_}, _ -> stop := true
             | Some {Midnight_lex.tok=Midnight_lex.TIdent _;_}, Some Midnight_lex.TColon -> stop := true
             | Some ({Midnight_lex.tok=(Midnight_lex.TIdent _ | Midnight_lex.TSym _ | Midnight_lex.TInt _);_}), _ -> ()
             | _ -> stop := true);
            while not !stop && !j < Array.length tokens do
              (match tokens.(!j).Midnight_lex.tok with
               | Midnight_lex.TLbrack -> incr depth_brack
               | Midnight_lex.TRbrack ->
                   if !depth_brack = 0 then stop := true
                   else decr depth_brack
               | Midnight_lex.TLbrace -> incr depth_brace
               | Midnight_lex.TRbrace ->
                   if !depth_brack = 0 && !depth_brace = 0 then begin
                     result := true; stop := true
                   end else if !depth_brace > 0 then decr depth_brace
                   else stop := true
               | Midnight_lex.TLParen -> incr depth_paren
               | Midnight_lex.TRParen ->
                   if !depth_paren > 0 then decr depth_paren else stop := true
               | Midnight_lex.TSemi ->
                   if !depth_brack = 0 && !depth_brace = 0 && !depth_paren = 0 then stop := true
               | _ -> ());
              if not !stop then incr j
            done;
            !result
          in
          let rec body () =
            if at_tail_expression () then ()
            else
              match peek () with
              | Some Midnight_lex.TRbrace ->
                  failure (current_span ())
                    "The q privacy lambda must end with one tail expression consuming its disclosed writes"
              | None -> failure (current_span ()) "Expected `}` after the lambda tail expression"
              | _ ->
                  let statement = parse_lambda_statement () in
                  (match statement with
                   | Require _ ->
                       ignore (expect Midnight_lex.TSemi "`;` after require guard");
                       statements := statement :: !statements;
                       body ()
                   | Bind _ ->
                       ignore (expect Midnight_lex.TSemi "`;` after lambda binding");
                       statements := statement :: !statements;
                       body ())
          in
          body ();
          let tail = parse_expression () in
          (match tail with
           | Apply _ | Name _ | Index _ -> ()
           | _ -> failure (expression_span tail)
                    "The lambda tail must apply a MidnightV1 sequencing combinator");
          let close = expect Midnight_lex.TRbrace "`}` after lambda body" in
          (match peek () with Some Midnight_lex.TSemi -> ignore (take ()) | _ -> ());
          { name; name_span; parameters = List.rev !parameters;
            statements = List.rev !statements; tail;
            span = span_of_range (token_span first) (token_span close) }
        in
        top ();
        (* Cons-built lists read newest-first, so the head is the last
           source form. *)
        let end_span = match !exports with
          | last :: _ -> last.span
          | [] ->
              (match !lambdas with
               | last :: _ -> last.span
               | [] ->
                   (match !declarations with
                    | last :: _ -> last.span
                    | [] -> start_span))
        in
        Ok { filename; import_symbol; import_span = start_span;
             declarations = List.rev !declarations;
             lambdas = List.rev !lambdas;
             exports = List.rev !exports;
             span = span_of_range start_span end_span }
      with Parse_error error -> Error [error]

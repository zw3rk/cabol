type span = {
  filename : string;
  line_start : int;
  col_start : int;
  line_end : int;
  col_end : int;
}

type expression =
  | Int of string * span
  | Backtick of string * span
  | Name of string * span
  | Apply of { module_name : string; combinator : string;
               args : expression list; span : span }

type binding = {
  name : string;
  name_span : span;
  value : expression;
  span : span;
}

type lambda = {
  name : string;
  name_span : span;
  parameters : (string * span) list;
  statements : binding list;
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

let map_combinator name =
  name = "ledgerMap" || name = "ledgerFieldMap" || name = "emptyMap"
  || name = "disclosedInsert" || name = "disclosedStore"
  || name = "disclosedCredit"
  || name = "disclosedDebit" || name = "insertThenRead"
  || name = "mapRead" || name = "mapEntry"

let claims_source ~filename:_ ~source =
  match Locked_lex.lex source with
  | Error _ -> false
  | Ok tokens ->
      let has_import = List.exists (function
        | { Locked_lex.tok = Locked_lex.TIdent "imports"; _ } -> true
        | _ -> false) tokens in
      let saw_midnight = List.exists (function
        | { Locked_lex.tok = Locked_lex.TSym "MidnightV1"; _ } -> true
        | _ -> false) tokens in
      if not (has_import && saw_midnight) then false
      else
        (* A qualified [MidnightV1.<map-combinator>[] application in the
           token stream. Bare identifiers never select: a Boolean
           contract may name its lambda [mapRead] (names are arbitrary),
           and only a real [MidnightV1.mapRead[] application selects the
           map grammar. The Boolean [booleanTransition]/[write] form and
           the privacy combinator forms have no such qualified
           application, so they stay unclaimed. *)
        let toks = List.map (fun token -> token.Locked_lex.tok) tokens in
        let rec scan = function
          | Locked_lex.TIdent "MidnightV1" :: Locked_lex.TDot
            :: Locked_lex.TIdent name :: Locked_lex.TLbrack :: _
            when map_combinator name -> true
          | _ :: rest -> scan rest
          | [] -> false
        in
        scan toks

let parse ~filename source =
  let failure span message =
    raise (Parse_error { code = "KARDA-MIDNIGHT-MAP-PARSE"; message; span })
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
      Error [{ code = "KARDA-MIDNIGHT-MAP-LEX"; message; span }]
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
              point filename last.Locked_lex.line last.Locked_lex.end_col
      in
      let peek () = Option.map (fun token -> token.Locked_lex.tok) (current ()) in
      let peek2 () =
        if !index + 1 < Array.length tokens then Some tokens.(!index + 1).Locked_lex.tok
        else None
      in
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
      let expression_span = function
        | Int (_, span) | Backtick (_, span) | Name (_, span)
        | Apply { span; _ } -> span
      in
      let rec parse_expression () =
        parse_application ()
      and parse_application () =
        match current () with
        | Some ({ tok = Locked_lex.TIdent module_name; _ } as first)
          when peek2 () = Some Locked_lex.TDot ->
            ignore (take ());
            ignore (expect Locked_lex.TDot "`:` after module name");
            let combinator, _ = ident () in
            ignore (expect Locked_lex.TLbrack "`[` before combinator arguments");
            let args = parse_arg_list () in
            let close = expect Locked_lex.TRbrack "`]` after combinator arguments" in
            Apply { module_name; combinator; args;
                    span = span_of_range (token_span first) (token_span close) }
        | _ -> parse_primary ()
      and parse_arg_list () =
        match peek () with
        | Some Locked_lex.TRbrack -> []
        | _ ->
            let first = parse_expression () in
            let rec loop acc =
              match peek () with
              | Some Locked_lex.TSemi -> ignore (take ()); loop (parse_expression () :: acc)
              | _ -> List.rev acc
            in
            loop [first]
      and parse_primary () =
        match take () with
        | Some ({ tok = Locked_lex.TInt raw; _ } as token) ->
            (* Raw decimal text: the full unsigned64 range survives
               without an OCaml host-integer cast. The checker refuses
               constants in this slice. *)
            Int (Z.to_string raw, token_span token)
        | Some ({ tok = Locked_lex.TSym name; _ } as token) ->
            Backtick (name, token_span token)
        | Some ({ tok = Locked_lex.TIdent name; _ } as token) ->
            Name (name, token_span token)
        | Some ({ tok = Locked_lex.TLParen; _ } as open_token) ->
            let expression = parse_expression () in
            let close_token = expect Locked_lex.TRParen "`)` after parenthesized expression" in
            let span = span_of_range (token_span open_token) (token_span close_token) in
            with_expr_span expression span
        | Some token -> failure (token_span token) "Expected a q map expression"
        | None -> failure (current_span ()) "Expected a q map expression"
      and with_expr_span expression span =
        match expression with
        | Int (text, _) -> Int (text, span)
        | Backtick (name, _) -> Backtick (name, span)
        | Name (name, _) -> Name (name, span)
        | Apply record -> Apply { record with span }
      in
      let parse_lambda_binding () =
        match current (), peek2 () with
        | Some ({ tok = Locked_lex.TIdent name; _ } as name_token), Some Locked_lex.TColon ->
            ignore (take ());
            ignore (expect Locked_lex.TColon "`:` after binding name");
            let value = parse_expression () in
            (match value with
             | Apply _ -> ()
             | _ -> failure (expression_span value)
                        "A lambda binding must apply a MidnightV1 combinator");
            { name; name_span = token_span name_token; value;
              span = span_of_range (token_span name_token) (expression_span value) }
        | _ -> failure (current_span ())
                 "A lambda body holds action bindings and one final tail expression"
      in
      let parse_top_declaration () =
        let name, first = ident () in
        ignore (expect Locked_lex.TColon "`:` after declaration name");
        let module_name, _ = ident () in
        ignore (expect Locked_lex.TDot "`.` after module name");
        let combinator, _ = ident () in
        ignore (expect Locked_lex.TLbrack "`[` before combinator arguments");
        let args = parse_arg_list () in
        let close = expect Locked_lex.TRbrack "`]` after combinator arguments" in
        let ending = match peek () with
          | Some Locked_lex.TSemi -> Option.get (take ())
          | _ -> close
        in
        { name; name_span = token_span first; module_name; combinator; args;
          span = span_of_range (token_span first) (token_span ending) }
      in
      let parse_export () =
        let module_name, first = ident () in
        if module_name <> "MidnightV1" then
          failure (token_span first) "Exports must use MidnightV1.export";
        ignore (expect Locked_lex.TDot "`.` after export module");
        let export_name, export_token = ident () in
        if export_name <> "export" then
          failure (token_span export_token) "Exports must use MidnightV1.export";
        ignore (expect Locked_lex.TLbrack "`[` before export arguments");
        let symbol, symbol_span = match take () with
          | Some ({ tok = Locked_lex.TSym symbol; _ } as token) -> symbol, token_span token
          | Some token -> failure (token_span token) "Export needs a backtick entry symbol"
          | None -> failure (current_span ()) "Export needs a backtick entry symbol"
        in
        ignore (expect Locked_lex.TSemi "`;` between export symbol and entry name");
        let entry_name, entry_token = ident () in
        let close = expect Locked_lex.TRbrack "`]` after export arguments" in
        let ending = match peek () with
          | Some Locked_lex.TSemi -> Option.get (take ())
          | _ -> close
        in
        { symbol; symbol_span; entry_name; entry_span = token_span entry_token;
          span = span_of_range (token_span first) (token_span ending) }
      in
      let parse_imports () =
        let word, first = ident () in
        if word <> "imports" then failure (token_span first) "Expected imports declaration";
        ignore (expect Locked_lex.TColon "`:` after imports");
        let symbol, symbol_span = match take () with
          | Some ({ tok = Locked_lex.TSym symbol; _ } as token) -> symbol, token_span token
          | Some token -> failure (token_span token) "Imports need a backtick module symbol"
          | None -> failure (current_span ()) "Imports need a backtick module symbol"
        in
        let close = expect Locked_lex.TSemi "`;` after imports declaration" in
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
          | Some { tok = Locked_lex.TIdent "MidnightV1"; _ }, Some Locked_lex.TDot ->
              exports := parse_export () :: !exports;
              top ()
          | Some { tok = Locked_lex.TIdent _; _ }, Some Locked_lex.TColon ->
              (* Look ahead: [name:{] is a lambda; [name:Mod.comb[] is a declaration. *)
              let name_token = Option.get (current ()) in
              let saved = !index in
              ignore (take ()); ignore (take ());
              let is_lambda = match peek () with
                | Some Locked_lex.TLbrace -> true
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
        (* A lambda whose trailing application is the tail: the body loop
           must not consume the final application as a binding. The
           [at_tail_application] lookahead stops the body before the last
           application when it runs to the closing brace with no
           statement separator. *)
        and parse_lambda_body () =
          let name, first = ident () in
          let name_span = token_span first in
          ignore (expect Locked_lex.TColon "`:` after lambda name");
          ignore (expect Locked_lex.TLbrace "`{` before lambda");
          ignore (expect Locked_lex.TLbrack "`[` before lambda parameters");
          let parameters = ref [] in
          let rec parse_params () =
            match peek () with
            | Some Locked_lex.TRbrack -> ()
            | _ ->
                let name, token = ident () in
                parameters := (name, token_span token) :: !parameters;
                (match peek () with
                 | Some Locked_lex.TSemi -> ignore (take ()); parse_params ()
                 | Some Locked_lex.TRbrack -> ()
                 | _ -> failure (current_span ()) "Expected `;` or `]` after lambda parameter")
          in
          parse_params ();
          ignore (expect Locked_lex.TRbrack "`]` after lambda parameters");
          let statements = ref [] in
          (* True when the remaining tokens up to the matching `}` form
             exactly one application (the tail). *)
          let at_tail_application () =
            let depth_brack = ref 0 in
            let depth_brace = ref 0 in
            let depth_paren = ref 0 in
            let j = ref !index in
            let result = ref false in
            let stop = ref false in
            (* A tail application starts [Module . name []; scan it. *)
            (match (!index < Array.length tokens
                    && (match tokens.(!index).Locked_lex.tok with
                        | Locked_lex.TIdent _ -> true | _ -> false),
                    !index + 1 < Array.length tokens
                    && tokens.(!index + 1).Locked_lex.tok = Locked_lex.TDot) with
             | true, true -> ()
             | _ -> stop := true);
            while not !stop && !j < Array.length tokens do
              (match tokens.(!j).Locked_lex.tok with
               | Locked_lex.TLbrack -> incr depth_brack
               | Locked_lex.TRbrack ->
                   if !depth_brack = 0 then stop := true
                   else decr depth_brack
               | Locked_lex.TLbrace -> incr depth_brace
               | Locked_lex.TRbrace ->
                   if !depth_brack = 0 && !depth_brace = 0 then begin
                     result := true; stop := true
                   end else if !depth_brace > 0 then decr depth_brace
                   else stop := true
               | Locked_lex.TLParen -> incr depth_paren
               | Locked_lex.TRParen ->
                   if !depth_paren > 0 then decr depth_paren else stop := true
               | Locked_lex.TSemi ->
                   if !depth_brack = 0 && !depth_brace = 0 && !depth_paren = 0 then
                     stop := true
               | _ -> ());
              if not !stop then incr j
            done;
            !result
          in
          let rec body () =
            if at_tail_application () then ()
            else
              match peek () with
              | Some Locked_lex.TRbrace ->
                  failure (current_span ())
                    "The q map lambda must end with one tail expression reading the ledger map"
              | None -> failure (current_span ()) "Expected `}` after the lambda tail expression"
              | _ ->
                  let statement = parse_lambda_binding () in
                  ignore (expect Locked_lex.TSemi "`;` after lambda binding");
                  statements := statement :: !statements;
                  body ()
          in
          body ();
          let tail = parse_expression () in
          (match tail with
           | Apply _ -> ()
           | _ -> failure (expression_span tail)
                    "The lambda tail must apply a MidnightV1 map-read combinator");
          let close = expect Locked_lex.TRbrace "`}` after lambda body" in
          (match peek () with Some Locked_lex.TSemi -> ignore (take ()) | _ -> ());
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

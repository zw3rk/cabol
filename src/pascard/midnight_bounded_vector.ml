(* Narrow PasCard surface for the public fixed-vector boundary. It uses the
   PasCard lexer and the established multi-circuit `program`/`circuit` form,
   but resolves only one scalar Uint64 ledger and exact Vector<Uint64, 2>
   parameters. Source lines are 1-based and columns 0-based, matching
   [Cabol_backend.Diagnostic.loc]. Claimed malformed forms cannot fall
   through to another route. *)
open Cabol_midnight.Bounded_vector_input

let source_span (span : Pascard_ast.span) = {
  filename = span.file;
  line_start = span.start_p.line;
  col_start = span.start_p.col;
  line_end = span.end_p.line;
  col_end = span.end_p.col;
}

let checked_diagnostic code message span : Cabol_midnight.Checked_input.diagnostic = {
  code; message;
  span = { Cabol_midnight.Checked_input.filename = span.filename;
    line_start = span.line_start; col_start = span.col_start;
    line_end = span.line_end; col_end = span.col_end };
}

let claims_source ~filename:_ ~source =
  let rec contains_vector previous = function
    | [] -> false
    | ({ Pascard_lex.kind = Pascard_lex.K_ident name; _ } as token) :: rest
      when String.equal (String.uppercase_ascii name) "VECTOR" ->
        (match previous with Some { Pascard_lex.kind = Pascard_lex.K_colon; _ } -> true
         | _ -> contains_vector (Some token) rest)
    | token :: rest -> contains_vector (Some token) rest in
  match Pascard_lex.tokenize ~file:"<bounded-vector-probe>" source with
  | Ok tokens -> contains_vector None tokens
  | Error _ ->
  let upper = String.uppercase_ascii source in
  let rec contains needle i =
    i + String.length needle <= String.length upper
    && (String.sub upper i (String.length needle) = needle
        || contains needle (i + 1))
  in
  contains ": VECTOR" 0 || contains "VECTOR<" 0

let check_source ~filename ~source =
  let syntax_error span message =
    Error [ checked_diagnostic "PASCARD-VECTOR-SYNTAX" message (source_span span) ]
  in
  match Pascard_lex.tokenize ~file:filename source with
  | Error error -> syntax_error error.at error.message
  | Ok tokens ->
    let tokens = Array.of_list tokens in
    let index = ref 0 in
    let current () = tokens.(!index) in
    let take () = let token = current () in incr index; token in
    let exception Parse_failure of span * string in
    let fail token message = raise (Parse_failure (source_span token.Pascard_lex.span, message)) in
    let expect kind = let token = take () in if token.kind <> kind then fail token
      (Printf.sprintf "Expected %s, found %s" (Pascard_lex.kind_name kind) (Pascard_lex.kind_name token.kind)); token in
    let expect_word word =
      let token = take () in
      let matches = match String.lowercase_ascii word, token.Pascard_lex.kind with
        | "program", Pascard_lex.K_program | "params", Pascard_lex.K_params
        | "begin", Pascard_lex.K_begin | "end", Pascard_lex.K_end
        | "with", Pascard_lex.K_with | "as", Pascard_lex.K_as -> true
        | _, Pascard_lex.K_ident actual ->
            String.equal (String.lowercase_ascii actual) (String.lowercase_ascii word)
        | _ -> false in
      if matches then token else fail token ("Expected '" ^ word ^ "'")
    in
    let expect_ident () = let token = take () in match token.Pascard_lex.kind with
      | Pascard_lex.K_ident name -> name, token
      | _ -> fail token "Expected an identifier"
    in
    let expect_int () = let token = take () in match token.Pascard_lex.kind with
      | Pascard_lex.K_int value -> value, token
      | _ -> fail token "Expected an integer literal"
    in
    let join first last =
      let first = source_span first.Pascard_lex.span and last = source_span last.Pascard_lex.span in
      { first with line_end = last.line_end; col_end = last.col_end }
    in
    let parse_type () =
      let name, first = expect_ident () in
      match (current ()).Pascard_lex.kind with
      | Pascard_lex.K_lt ->
          ignore (take ());
          let element, _ = expect_ident () in
          ignore (expect Pascard_lex.K_comma);
          let length, _length_token = expect_int () in
          let close = expect Pascard_lex.K_gt in
          name, Some element, length, join first close
      | _ -> name, None, "", source_span first.span
    in
    let parse_vector_value vector =
      let name, first = expect_ident () in
      if String.lowercase_ascii name <> String.lowercase_ascii vector then fail first "Expected the declared vector parameter";
      ignore (expect Pascard_lex.K_lbracket);
      let number, _number_token = expect_int () in
      let close = expect Pascard_lex.K_rbracket in
      let position = match number with
        | "1" -> Some First
        | "2" -> Some Second
        | _ -> None
      in
      Option.map (fun position -> position, join first close) position
    in
    let parse_return ledger vector =
      let return_token = expect_word "return" in
      let first_name, first = expect_ident () in
      if String.lowercase_ascii first_name = String.lowercase_ascii ledger then `Ledger, source_span first.span
      else if String.lowercase_ascii first_name = String.lowercase_ascii vector then begin
        index := !index - 1;
        match parse_vector_value vector with
        | Some (position, _span) -> `Element position, source_span return_token.span
        | None -> fail return_token "Only vector indexes 1 and 2 may be returned"
      end else fail first "Return must select the scalar ledger or a static vector element"
    in
    let parse_write ledger vector =
      ignore (expect_word "MidnightV1");
      ignore (expect Pascard_lex.K_dot);
      ignore (expect_word "write");
      ignore (expect Pascard_lex.K_lparen);
      let cell, cell_token = expect_ident () in
      if String.lowercase_ascii cell <> String.lowercase_ascii ledger then fail cell_token "Write target must be the declared scalar ledger";
      ignore (expect Pascard_lex.K_comma);
      let selected = parse_vector_value vector in
      ignore (expect Pascard_lex.K_rparen);
      ignore (expect_word "with");
      ignore (expect_word "disclosure");
      ignore (expect Pascard_lex.K_semi);
      match selected with
      | Some (position, _) -> Some position
      | None -> fail cell_token "Only vector indexes 1 and 2 may be written"
    in
    let parse_contract () =
      ignore (expect_word "program");
      let name, name_token = expect_ident () in
      ignore (expect Pascard_lex.K_semi);
      ignore (expect_word "target");
      let target, _ = expect_ident () in
      ignore (expect Pascard_lex.K_semi);
      ignore (expect_word "ledger");
      let ledger_name, ledger_token = expect_ident () in
      ignore (expect Pascard_lex.K_colon);
      let ledger_type, ledger_type_argument, ledger_type_length, _ledger_type_span = parse_type () in
      ignore (expect Pascard_lex.K_assign);
      let initial_value, initial = expect_int () in
      if initial_value <> "0" then fail initial "The scalar ledger must initialize to zero";
      ignore (expect Pascard_lex.K_semi);
      let ledger_span = source_span ledger_token.span in
      let rec circuits vector vector_span entries =
        match (current ()).Pascard_lex.kind with
        | Pascard_lex.K_eof -> fail (current ()) "Expected a read-only or vector circuit"
        | Pascard_lex.K_ident word when String.lowercase_ascii word = "circuit" ->
            ignore (take ());
            let entry_name, entry_token = expect_ident () in
            ignore (expect Pascard_lex.K_semi);
            ignore (expect_word "params");
            let has_params = (current ()).kind <> Pascard_lex.K_begin && (current ()).kind <> Pascard_lex.K_semi in
            let current_vector, next_vector, next_vector_span = if has_params then begin
              let parameter_name, param_token = expect_ident () in
              ignore (expect Pascard_lex.K_colon);
              let type_name, element, length, typ_span = parse_type () in
              if String.lowercase_ascii type_name <> "vector"
                 || Option.fold ~none:true ~some:(fun element -> String.lowercase_ascii element <> "uint64") element
                 || length <> "2" then fail param_token "Vector parameters must have type Vector<Uint64, 2>";
              (match vector with
               | Some previous when String.lowercase_ascii previous <> String.lowercase_ascii parameter_name ->
                   fail param_token "Vector parameter name must be consistent across circuits"
               | _ -> ());
              ignore (expect Pascard_lex.K_semi);
              let parameter_span = Some (let first = source_span param_token.span in
                { first with line_end = typ_span.line_end; col_end = typ_span.col_end }) in
              Some parameter_name, Some parameter_name, parameter_span
            end else begin
              ignore (expect Pascard_lex.K_semi);
              None, vector, vector_span
            end in
            ignore (expect_word "begin");
            let entry_span = source_span entry_token.span in
            let write = match (current ()).kind with
              | Pascard_lex.K_ident word when String.lowercase_ascii word = "midnightv1" -> parse_write ledger_name (Option.value current_vector ~default:"<missing>")
              | _ -> None
            in
            let returned = parse_return ledger_name (Option.value current_vector ~default:"<missing>") in
            ignore (expect_word "end");
            ignore (expect Pascard_lex.K_semi);
            let operation = match has_params, write, returned with
              | false, None, (`Ledger, _) -> Read_ledger
              | true, Some index, (`Ledger, _) -> Set_from_vector { index; result = Ledger_read }
              | true, Some index, (`Element selected, _) when index = selected ->
                  Set_from_vector { index; result = Selected_element }
              | _ -> fail entry_token "Circuit body must be one disclosed vector write followed by a matching supported return"
            in
            let return_name = match returned with
              | (`Ledger, _) -> ledger_name
              | (`Element _, _) -> Option.value current_vector ~default:"<missing>"
            in
            let write_target, vector_operand, vector_length =
              match operation with
              | Read_ledger -> None, None, None
              | Set_from_vector _ ->
                  (Some ledger_name,
                   Some (Option.value current_vector ~default:"<missing>"),
                   Some 2)
            in
            circuits next_vector next_vector_span
              ({ name = entry_name; operation; write_target; return_name;
                 vector_operand; vector_length; span = entry_span } :: entries)
        | Pascard_lex.K_ident word when String.lowercase_ascii word = "endprogram" ->
            ignore (take ());
            ignore (expect Pascard_lex.K_dot);
            if (current ()).kind <> Pascard_lex.K_eof then
              fail (current ()) "Unexpected source after EndProgram";
            let vector_name, vector_span = match vector, vector_span with
              | Some name, Some span -> name, span
              | _ -> fail name_token "At least one fixed vector parameter is required"
            in
            let target = if String.lowercase_ascii target = "midnightzkirv1" then Midnight_zkir_v1 else Unsupported_target target in
            let input = { frontend = "PasCard"; name; target; ledger_name; ledger_span;
              vector_name; vector_span; entries = List.rev entries; span = source_span name_token.span } in
            (match check input with
             | Ok checked -> Ok checked
             | Error diagnostics -> Error (List.map (fun (d : diagnostic) ->
                 checked_diagnostic d.code d.message d.span) diagnostics))
        | _ -> fail (current ()) "Expected a circuit declaration or EndProgram"
      in
      if String.lowercase_ascii ledger_type <> "uint64"
         || ledger_type_argument <> None || ledger_type_length <> "" then
        fail ledger_token "Ledger must have scalar Uint64 type";
      circuits None None []
    in
    try parse_contract () with Parse_failure (span, message) ->
      Error [ checked_diagnostic "PASCARD-VECTOR-SYNTAX" message span ]

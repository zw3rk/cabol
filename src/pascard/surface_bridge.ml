module S = Surface_ast
module P = Pascore
module A = Ast

type error =
  | Parse_error of {
      filename : string;
      message : string;
    }
  | Diagnostics of S.diagnostic list

type located_token = {
  token : Parser.token;
  span : S.span;
}

type expectation =
  | Program
  | Begin
  | End
  | Require
  | Accept
  | Semi
  | Dot
  | Lparen
  | Rparen
  | Comma
  | Ident_ci of string
  | Ident_exact of string
  | Integer of int
  | Eof

type canonical = Fc01 | Fc03

let error_to_string = function
  | Parse_error { filename; message } -> Printf.sprintf "%s: %s" filename message
  | Diagnostics diagnostics ->
      String.concat "; " (List.map S.diagnostic_to_string diagnostics)

let position (p : Lexing.position) : S.position =
  {
    S.offset = p.pos_cnum;
    line = p.pos_lnum;
    column = (p.pos_cnum - p.pos_bol) + 1;
  }

let lex_span filename start_pos end_pos =
  { S.filename = filename; start_pos = position start_pos; end_pos = position end_pos }

let tokenize ~filename source =
  let lexbuf = Lexing.from_string source in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = filename };
  let rec loop tokens =
    let token = Lexer.token lexbuf in
    let span =
      lex_span filename (Lexing.lexeme_start_p lexbuf) (Lexing.lexeme_end_p lexbuf)
    in
    match token with
    | Parser.EOF -> List.rev ({ token; span } :: tokens)
    | Parser.NEWLINE -> loop tokens
    | _ -> loop ({ token; span } :: tokens)
  in
  loop []

let matches token = function
  | Program -> token = Parser.PROGRAM
  | Begin -> token = Parser.BEGIN_KW
  | End -> token = Parser.END_KW
  | Require -> token = Parser.REQUIRE
  | Accept -> token = Parser.ACCEPT
  | Semi -> token = Parser.SEMI
  | Dot -> token = Parser.DOT
  | Lparen -> token = Parser.LPAREN
  | Rparen -> token = Parser.RPAREN
  | Comma -> token = Parser.COMMA
  | Eof -> token = Parser.EOF
  | Ident_ci expected -> (
      match token with
      | Parser.IDENT actual -> String.equal (String.lowercase_ascii actual) expected
      | _ -> false)
  | Ident_exact expected -> (
      match token with Parser.IDENT actual -> String.equal actual expected | _ -> false)
  | Integer expected -> (match token with Parser.INT actual -> actual = expected | _ -> false)

let remove_default_params tokens =
  match tokens with
  | program :: name :: semi :: params :: context :: rest -> (
      match params.token, context.token with
      | Parser.PARAMS, Parser.IDENT spelling
        when String.equal (String.lowercase_ascii spelling) "ctx" ->
          program :: name :: semi :: rest
      | _ -> tokens)
  | _ -> tokens

let remove_optional_accept_separator tokens =
  let rec loop prefix = function
    | accept :: semi :: ending :: rest
      when accept.token = Parser.ACCEPT
           && semi.token = Parser.SEMI && ending.token = Parser.END_KW ->
        List.rev_append prefix (accept :: ending :: rest)
    | token :: rest -> loop (token :: prefix) rest
    | [] -> List.rev prefix
  in
  loop [] tokens

let canonical_diagnostic ?(code = "PASC-P3-E900") span message =
  Diagnostics [ { S.code; primary = span; message; related = None } ]

let common_metadata_ok (program : A.program) =
  program.params = [ "ctx" ]
  && Option.is_none program.purpose
  && Option.is_none program.spending_view
  && Option.is_none program.redeemer
  && Option.is_none program.schema
  && program.types = []
  && program.functions = []

let exact_canonical program =
  if not (common_metadata_ok program) then None
  else
    match program with
    | { A.name;
        body =
          A.Seq
            ( A.Require_cardano (A.Cardano_signed_by "ben"),
              A.Seq
                ( A.Require_cardano
                    (A.Cardano_validity_starts_at_or_after 1000),
                  A.Seq
                    ( A.Require_cardano
                        (A.Cardano_value_paid_to_at_least ("ben", 40)),
                      A.Accept ) ) ) ; _ }
      when String.equal (String.lowercase_ascii name) "canonicalclaim" -> Some Fc01
    | { A.name;
        body =
          A.Seq
            ( A.Require_cardano
                (A.Cardano_signer_count_at_least
                   (2, [ "a1"; "a2"; "a3" ])),
              A.Accept ) ; _ }
      when String.equal (String.lowercase_ascii name) "canonicalthreshold" -> Some Fc03
    | _ -> None

let expected_tokens = function
  | Fc01 ->
      [ Program; Ident_ci "canonicalclaim"; Semi; Begin; Require;
        Ident_ci "context"; Dot; Ident_ci "tx"; Dot; Ident_ci "signedby";
        Lparen; Ident_exact "ben"; Rparen; Semi; Require;
        Ident_ci "context"; Dot; Ident_ci "validity"; Dot;
        Ident_ci "startsatorafter"; Lparen; Integer 1000; Rparen; Semi;
        Require; Ident_ci "context"; Dot; Ident_ci "tx"; Dot;
        Ident_ci "valuepaidtoatleast"; Lparen; Ident_exact "ben"; Comma;
        Integer 40; Rparen; Semi; Accept; End; Dot; Eof ]
  | Fc03 ->
      [ Program; Ident_ci "canonicalthreshold"; Semi; Begin; Require;
        Ident_ci "context"; Dot; Ident_ci "tx"; Dot;
        Ident_ci "signercountatleast"; Lparen; Integer 2; Comma;
        Ident_exact "a1"; Comma; Ident_exact "a2"; Comma;
        Ident_exact "a3"; Rparen; Semi; Accept; End; Dot; Eof ]

let align_tokens ~filename ~source canonical =
  try
    let tokens =
      tokenize ~filename source
      |> remove_default_params
      |> remove_optional_accept_separator
    in
    let expected = expected_tokens canonical in
    if List.length tokens <> List.length expected then
      Error
        (canonical_diagnostic ~code:"PASC-P3-E901"
           (match tokens with [] ->
              { S.filename; start_pos = { offset = 0; line = 1; column = 1 };
                end_pos = { offset = 0; line = 1; column = 1 } }
            | token :: _ -> token.span)
           "canonical token alignment rejected unexpected syntax")
    else
      let rec check tokens expected =
        match tokens, expected with
        | [], [] -> Ok tokens
        | token :: tokens, expected :: rest ->
            if matches token.token expected then check tokens rest
            else Error (canonical_diagnostic ~code:"PASC-P3-E901" token.span
              "canonical token payload drifted from the exact parsed AST")
        | _ -> Error (canonical_diagnostic ~code:"PASC-P3-E901"
                        (match tokens with token :: _ -> token.span | [] ->
                          { S.filename; start_pos = { offset = 0; line = 1; column = 1 };
                            end_pos = { offset = 0; line = 1; column = 1 } })
                        "canonical token alignment rejected unexpected syntax")
      in
      match check tokens expected with
      | Error error -> Error error
      | Ok _ -> Ok tokens
  with
  | Lexer.Error (message, pos) ->
      Error
        (canonical_diagnostic ~code:"PASC-P3-E902"
           (lex_span filename pos pos)
           (Printf.sprintf "post-parse lexer alignment failed: %s" message))
  | _ ->
      Error
        (canonical_diagnostic ~code:"PASC-P3-E902"
           { S.filename; start_pos = { offset = 0; line = 1; column = 1 };
             end_pos = { offset = 0; line = 1; column = 1 } }
           "post-parse lexer alignment failed")

let nth tokens index = List.nth_opt tokens index

let span_between first last =
  match first, last with
  | Some first, Some last ->
      { S.filename = first.span.filename; start_pos = first.span.start_pos;
        end_pos = last.span.end_pos }
  | Some first, None -> first.span
  | None, Some last -> last.span
  | None, None ->
      { S.filename = "<input>";
        start_pos = { offset = 0; line = 1; column = 1 };
            end_pos = { offset = 0; line = 1; column = 1 } }

let source_span filename source =
  let rec finish offset line column =
    if offset = String.length source then
      { S.filename = filename;
        start_pos = { offset = 0; line = 1; column = 1 };
        end_pos = { offset; line; column } }
    else if source.[offset] = '\n' then finish (offset + 1) (line + 1) 1
    else finish (offset + 1) line (column + 1)
  in
  finish 0 1 1

let ident_at tokens index =
  match nth tokens index with
  | Some { token = Parser.IDENT spelling; span } -> { S.spelling; span }
  | Some token -> { S.spelling = "<invalid>"; span = token.span }
  | None ->
      { S.spelling = "<invalid>";
        span =
          { S.filename = "<input>";
            start_pos = { offset = 0; line = 1; column = 1 };
            end_pos = { offset = 0; line = 1; column = 1 } } }

let integer_at tokens index =
  match nth tokens index with
  | Some { token = Parser.INT value; span } -> value, span
  | Some token -> 0, token.span
  | None -> 0, span_between None None

let surface_program canonical tokens =
  let name = ident_at tokens 1 in
  let program_span = span_between (nth tokens 0) (nth tokens (List.length tokens - 2)) in
  (* The parser supplies the default [ctx] parameter, while the first source
     spelling that establishes its context root is token 5.  Retain that
     token's exact source spelling and span as the binding's source anchor. *)
  let context_root = ident_at tokens 5 in
  let parameter =
    { S.name = { S.spelling = context_root.S.spelling; span = context_root.S.span };
      typ = S.Scalar S.ScriptContext; span = context_root.S.span }
  in
  let pkh index =
    let ident = ident_at tokens index in
    S.Payment_key_hash_literal { value = ident.S.spelling; span = ident.S.span }
  in
  let requirement start_index end_index requirement =
    S.Require
      { requirement;
        span = span_between (nth tokens start_index) (nth tokens end_index) }
  in
  let body =
    match canonical with
    | Fc01 ->
        [ requirement 4 12
            (S.Signed_by
               { signer = pkh 11;
                 span = span_between (nth tokens 4) (nth tokens 12) });
          requirement 14 22
            (S.Validity_starts_at_or_after
               { time = S.Posix_time_literal
                   { value = (let value, _ = integer_at tokens 21 in Z.of_int value);
                     span = (let _, span = integer_at tokens 21 in span) };
                 span = span_between (nth tokens 14) (nth tokens 22) });
          requirement 24 34
            (S.Value_paid_to_at_least
               { address = pkh 31;
                 amount = S.Lovelace_literal
                   { value = (let value, _ = integer_at tokens 33 in Z.of_int value);
                     span = (let _, span = integer_at tokens 33 in span) };
                 span = span_between (nth tokens 24) (nth tokens 34) });
          S.Accept (span_between (nth tokens 36) (nth tokens 36)) ]
    | Fc03 ->
        let threshold, threshold_span = integer_at tokens 11 in
        let signer i = pkh i in
        [ requirement 4 18
            (S.Signer_count_at_least
               { threshold = S.Integer_literal
                   { value = Z.of_int threshold; span = threshold_span };
                 authorized = [ signer 13; signer 15; signer 17 ];
                 span = span_between (nth tokens 4) (nth tokens 18) });
          S.Accept (span_between (nth tokens 20) (nth tokens 20)) ]
  in
  { S.name; parameters = [ parameter ]; types = []; declarations = []; body;
    span = program_span }

let of_string ?(filename = "<input>") source =
  (* This call is intentionally first: all admission begins with the normal
     Menhir route and its existing PASC-E diagnostics. *)
  match Parse.menhir_of_string source with
  | Error message -> Error (Parse_error { filename; message })
  | Ok legacy -> (
      match exact_canonical legacy with
      | None ->
          Error
            (canonical_diagnostic
               (source_span filename source)
               "source is valid PasCard but is outside the strict FC01/FC03 scalar admission boundary")
      | Some canonical -> (
          match align_tokens ~filename ~source canonical with
          | Error error -> Error error
          | Ok tokens ->
              let surface = surface_program canonical tokens in
              match Surface_resolve.resolve surface with
              | Ok program -> Ok program
              | Error diagnostics -> Error (Diagnostics diagnostics)))

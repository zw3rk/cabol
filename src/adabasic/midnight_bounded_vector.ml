(* Narrow AdaBasic surface for the public fixed-vector boundary. The parser
   keeps the language's line-oriented declaration/validator forms and accepts
   only one UINT64 scalar ledger plus exact VECTOR<UINT64, 2> validator
   arguments. Source indexes remain 1-based; the shared lowering maps them to
   the Compact 0-based positions. Claimed malformed forms fail here instead
   of falling through to Boolean or privacy admission. *)
open Cabol_midnight.Bounded_vector_input

let span_of_syntax (span : Syntax.span) = {
  filename = span.start.filename;
  line_start = span.start.line;
  col_start = span.start.column;
  line_end = span.stop.line;
  col_end = span.stop.column;
}

let checked_diagnostic code message span : Cabol_midnight.Checked_input.diagnostic = {
  code; message;
  span = { Cabol_midnight.Checked_input.filename = span.filename;
    line_start = span.line_start; col_start = span.col_start;
    line_end = span.line_end; col_end = span.col_end };
}

let word = function
  | { Syntax.kind = Syntax.Identifier text; _ } -> Some (String.uppercase_ascii text)
  | { Syntax.kind = Syntax.Keyword keyword; _ } ->
      Some (String.uppercase_ascii (Syntax.keyword_name keyword))
  | _ -> None

let is_word expected token = word token = Some (String.uppercase_ascii expected)
let punct expected = function
  | { Syntax.kind = Syntax.Punctuation actual; _ } -> actual = expected
  | _ -> false
let operator expected = function
  | { Syntax.kind = Syntax.Operator actual; _ } -> actual = expected
  | _ -> false
let integer = function
  | { Syntax.kind = Syntax.Integer text; _ } -> Some text
  | _ -> None
let identifier = function
  | { Syntax.kind = Syntax.Identifier text; _ } -> Some text
  | _ -> None

let line_span filename (tokens : Syntax.token list) = match tokens with
  | first :: rest ->
      let last = List.fold_left (fun _ token -> token) first rest in
      span_of_syntax { Syntax.start = first.span.start; stop = last.span.stop }
  | [] -> { filename; line_start = 1; col_start = 1; line_end = 1; col_end = 1 }

let claim_tokens tokens =
  let rec scan previous = function
    | [] -> false
    | ({ Syntax.kind = Syntax.Identifier name; _ } as current) :: rest
      when String.uppercase_ascii name = "VECTOR" ->
        (match previous with Some token when is_word "AS" token -> true | _ -> scan (Some current) rest)
    | token :: rest -> scan (Some token) rest
  in
  scan None tokens

let claims_source ~filename:_ ~source =
  match Syntax.lex ~filename:"<bounded-vector-probe>" source with
  | Ok lines -> List.exists (fun (line : Syntax.logical_line) -> claim_tokens line.tokens) lines
  | Error _ ->
      (* A broken lexical candidate must stay on this fail-closed route. *)
      let text = String.uppercase_ascii source in
      let rec contains needle i =
        i + String.length needle <= String.length text
        && (String.sub text i (String.length needle) = needle || contains needle (i + 1))
      in
      contains "AS VECTOR" 0 || contains "VECTOR<" 0

let parse_index vector tokens = match tokens with
  | name :: open_paren :: value :: close_paren :: []
    when is_word vector name && punct Syntax.LParen open_paren
      && punct Syntax.RParen close_paren ->
        Option.bind (integer value) (function
          | "1" -> Some First
          | "2" -> Some Second
          | _ -> None)
  | _ -> None

let parse_source ~filename source =
  match Syntax.lex ~filename source with
  | Error error -> Error [ checked_diagnostic error.code error.message (span_of_syntax error.span) ]
  | Ok source_lines ->
    let lines = Array.of_list (List.filter (fun (line : Syntax.logical_line) -> line.tokens <> []) source_lines) in
    let fallback = { filename; line_start = 1; col_start = 1; line_end = 1; col_end = 1 } in
    let fail span message = Error [ checked_diagnostic "ABAS-VECTOR-SYNTAX" message span ] in
    let at i = if i < Array.length lines then line_span filename lines.(i).Syntax.tokens else fallback in
    let line i = if i < Array.length lines then lines.(i).Syntax.tokens else [] in
    let expect_header index head = match line index with
      | first :: name :: [] when is_word head first -> Option.map (fun name -> name, line_span filename (line index)) (identifier name)
      | _ -> None
    in
    let parse_decl = function
      | [ a; name; as_; typ; initial; value ]
        when is_word "LEDGER" a && is_word "AS" as_ && is_word "UINT64" typ
          && is_word "INITIAL" initial && integer value = Some "0" -> identifier name
      | _ -> None
    in
    let parse_arg = function
      | [ arg; name; as_; vector; lt; uint; comma; length; gt ]
        when is_word "ARGUMENT" arg && is_word "AS" as_ && is_word "VECTOR" vector
          && operator Syntax.Less lt && is_word "UINT64" uint
          && punct Syntax.Comma comma && integer length = Some "2"
          && operator Syntax.Greater gt -> identifier name
      | _ -> None
    in
    let parse_write ledger vector tokens = match tokens with
      | write :: cell :: colon :: equal :: vector_name :: lp :: idx :: rp :: with_kw :: disclosure :: []
        when is_word "WRITE" write && is_word ledger cell
          && punct Syntax.Colon colon && operator Syntax.Equal equal
          && is_word vector vector_name && punct Syntax.LParen lp && punct Syntax.RParen rp
          && is_word "WITH" with_kw && is_word "DISCLOSURE" disclosure ->
            Option.bind (integer idx) (function
              | "1" -> Some First
              | "2" -> Some Second
              | _ -> None)
      | _ -> None
    in
    match expect_header 0 "CONTRACT", expect_header 1 "TARGET", parse_decl (line 2) with
    | Some (contract_name, contract_span), Some (target, _), Some ledger_name ->
      let ledger_span = at 2 in
      let target = match target with
        | target when String.uppercase_ascii target = "MIDNIGHTZKIRV1" -> Midnight_zkir_v1
        | target -> Unsupported_target target
      in
      let rec validators i vector_name vector_span entries =
        if i >= Array.length lines then fail (at (Array.length lines)) "Expected END CONTRACT"
        else match line i with
        | [ end_; contract ] when is_word "END" end_ && is_word "CONTRACT" contract ->
            if i <> Array.length lines - 1 then
              fail (at (i + 1)) "Unexpected source after END CONTRACT"
            else (match vector_name with
             | None -> fail (at i) "Expected a fixed VECTOR<UINT64, 2> argument"
             | Some vector_name ->
                 let contract = { frontend = "AdaBasic"; name = contract_name;
                   target; ledger_name; ledger_span;
                   vector_name; vector_span = Option.value vector_span ~default:ledger_span;
                   entries = List.rev entries; span = contract_span } in
                 (match check contract with
                  | Ok checked -> Ok checked
                  | Error ds -> Error (List.map (fun (d : diagnostic) ->
                      checked_diagnostic d.code d.message d.span) ds)))
        | [ validator; entry_name ] when is_word "VALIDATOR" validator ->
            let entry_span = at i in
            (match identifier entry_name with
             | None -> fail (at i) "Expected an identifier after VALIDATOR"
             | Some entry_name -> match parse_arg (line (i + 1)) with
             | Some vector_token ->
                 let vector = vector_token in
                 let vector_span = at (i + 1) in
                 if (match vector_name with
                     | Some previous -> String.uppercase_ascii previous <> String.uppercase_ascii vector
                     | None -> false) then
                   fail (at (i + 1)) "Vector argument name must be consistent across validators"
                 else (match parse_write ledger_name vector (line (i + 2)),
                        line (i + 3), line (i + 4) with
                  | Some write_index, return_line, [ end_kw; validator_kw ]
                    when is_word "END" end_kw && is_word "VALIDATOR" validator_kw ->
                      let result = match return_line with
                        | [ ret; value ] when is_word "RETURN" ret && is_word ledger_name value -> Some Ledger_read
                        | ret :: value :: rest when is_word "RETURN" ret ->
                            (match parse_index vector (value :: rest) with
                             | Some returned_index when returned_index = write_index -> Some Selected_element
                             | _ -> None)
                        | _ -> None in
                      (match result with
                       | None -> fail (at (i + 3)) "Expected RETURN of the scalar ledger or a static vector element"
                       | Some result ->
                           let return_name = match result with
                             | Ledger_read -> ledger_name
                             | Selected_element -> vector
                             | Selected_local -> ledger_name in
                           validators (i + 5) (Some vector) (Some vector_span)
                           ({ name = entry_name; operation = Set_from_vector { index = write_index; result };
                              write_target = Some ledger_name; return_name;
                              vector_operand = Some vector; vector_length = Some 2;
                              span = entry_span } :: entries))
                  | _ -> fail entry_span "Expected one disclosed scalar write followed by a supported return")
             | None ->
                 (match line (i + 1), line (i + 2) with
                  | [ ret; value ], [ end_kw; validator_kw ]
                    when is_word "RETURN" ret
                      && is_word ledger_name value
                      && is_word "END" end_kw && is_word "VALIDATOR" validator_kw ->
                      validators (i + 3) vector_name vector_span
                        ({ name = entry_name; operation = Read_ledger;
                           write_target = None; return_name = ledger_name;
                           vector_operand = None; vector_length = None;
                           span = entry_span } :: entries)
                  | _ -> fail entry_span "Expected a fixed vector argument or scalar-ledger return"))
        | _ -> fail (at i) "Expected VALIDATOR or END CONTRACT"
      in
      validators 3 None None []
    | _ -> fail (at 0) "Expected CONTRACT, TARGET and scalar UINT64 LEDGER declarations"

let check_source ~filename ~source = parse_source ~filename source

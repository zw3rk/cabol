(** Test-only PasCard Parse facade — program-only regression entry points.

    Detailed Menhir + type-meta capture lives in private [Parse_checked]. *)

let unwrap_program = function
  | Ok detailed -> Ok (Parse_checked.program_of_detailed detailed)
  | Error error -> Error (Parse_checked.string_of_parse_error error)

let of_string_named ~filename source =
  Legacy_parse_checked.of_string_detailed ~filename source |> unwrap_program

let of_string source = of_string_named ~filename:"<input>" source

let of_file path =
  match
    try Ok (In_channel.with_open_text path In_channel.input_all) with
    | Sys_error message -> Error ("PasCard parse: " ^ message)
  with
  | Error _ as error -> error
  | Ok source -> of_string_named ~filename:path source

let menhir_of_string source =
  Parse_checked.menhir_of_string_detailed ~filename:"<input>" source
  |> unwrap_program

let line_number_from_loc message =
  let length = String.length message in
  let rec find index =
    if index + 5 > length then None
    else if String.sub message index 5 = "line " then
      digits (index + 5) (index + 5)
    else find (index + 1)
  and digits start index =
    if
      index < length && message.[index] >= '0' && message.[index] <= '9'
    then digits start (index + 1)
    else if index = start then None
    else int_of_string_opt (String.sub message start (index - start))
  in
  find 0

let desugar_cardano_bools = Parse_checked.desugar_cardano_bools

(** Private FC05 recovery / Wirth admission. Not installed.

    Host [of_string]/[menhir_of_string] stay above. Legacy PasCore admission
    for the one FC05 recovery vault lives here so Recovery_vault does not
    need a public Surface_bridge parse API. *)

module S = Surface_ast
module P = Pascore
module A = Ast

let ( let* ) = Result.bind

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

type canonical = Fc01 | Fc03 | Fc05

type fc05_ast = {
  name : string;
  context : string;
  action_type : string;
  beneficiary : string;
  custodian : string;
  deadline : int;
  payout : int;
  tags : (string * int) list;
  arms : string list;
}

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
      | Parser.IDENT actual ->
          String.equal (String.lowercase_ascii actual) expected
      | _ -> false)
  | Ident_exact expected -> (
      match token with Parser.IDENT actual -> String.equal actual expected | _ -> false)
  | Integer expected -> (match token with Parser.INT actual -> actual = expected | _ -> false)

let is_default_context_param spelling =
  let n = String.lowercase_ascii spelling in
  String.equal n "ctx" || String.equal n "context"

let remove_default_params tokens =
  match tokens with
  | program :: name :: semi :: params :: context :: rest -> (
      match params.token, context.token with
      | Parser.PARAMS, Parser.IDENT spelling
        when is_default_context_param spelling ->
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
  Surface_bridge.Diagnostics [ { S.code; primary = span; message; related = None } ]

let common_metadata_ok (program : A.program) =
  (match program.params with
  | [ param ] when is_default_context_param param -> true
  | _ -> false)
  && Option.is_none program.purpose
  && Option.is_none program.spending_view
  && Option.is_none program.redeemer
  && Option.is_none program.schema
  && program.types = []
  && program.functions = []

let flagship_program_name_token = function
  | Fc01 -> "canonicalclaim"
  | Fc03 -> "canonicalthreshold"
  | Fc05 -> "canonicalrecoveryvault"

let flagship_program_name_ok canonical spelling =
  let n = String.lowercase_ascii spelling in
  let base = flagship_program_name_token canonical in
  String.equal n base || String.equal n (base ^ "v2")

let exact_legacy program =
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
      when flagship_program_name_ok Fc01 name -> Some Fc01
    | { A.name;
        body =
          A.Seq
            ( A.Require_cardano
                (A.Cardano_signer_count_at_least
                   (2, [ "a1"; "a2"; "a3" ])),
              A.Accept ) ; _ }
      when flagship_program_name_ok Fc03 name -> Some Fc03
    | _ -> None

let exact_fc05 (program : A.program) : fc05_ast option =
  let valid_projection = function
    | A.Context_redeemer { context; projection } ->
        String.equal (String.lowercase_ascii context) "context"
        && String.equal (String.lowercase_ascii projection) "redeemer"
    | _ -> false
  in
  let claim_body = function
    | A.Seq
        ( A.Require_cardano (A.Cardano_signed_by beneficiary),
          A.Seq
            ( A.Require_cardano
                (A.Cardano_validity_starts_at_or_after deadline),
              A.Seq
                ( A.Require_cardano
                    (A.Cardano_value_paid_to_at_least (address, payout)),
                  A.Accept ) ) )
      when String.equal (String.lowercase_ascii beneficiary)
             (String.lowercase_ascii address) -> Some (beneficiary, deadline, payout)
    | _ -> None
  in
  let cancel_body = function
    | A.Seq
        (A.Require_cardano (A.Cardano_signed_by custodian), A.Accept) ->
        Some custodian
    | _ -> None
  in
  let tag_of label tags =
    let rec loop index = function
      | [] -> None
      | current :: _ when String.equal (String.lowercase_ascii current)
          (String.lowercase_ascii label) -> Some index
      | _ :: rest -> loop (index + 1) rest
    in
    loop 0 tags
  in
  let arm_for_tag tag arms =
    List.find_opt
      (fun (arm_tag, _) -> arm_tag = tag)
      arms
  in
  let vault_purpose =
    match program.A.purpose with
    | None | Some Cabol_kernel.Script_context.Spending -> true
    | Some _ -> false
  in
  match program with
  | { A.name; params = [ context ];
      purpose = _; redeemer = None;
      schema = None; types = [ A.Enum { name = action; tags } ]; functions = [];
      body = A.Case { scrut; arms; default = A.Reject "case-no-match" }; _ }
    when flagship_program_name_ok Fc05 name && vault_purpose
         && String.equal (String.lowercase_ascii context) "context"
         && String.equal (String.lowercase_ascii action) "recoveryaction"
         && List.length tags = 2 && List.length arms = 2
         && valid_projection scrut ->
      let tag_values = List.mapi (fun index label -> (label, index)) tags in
      let label_of_tag tag =
        let rec find index = function
          | [] -> None
          | label :: rest ->
              if index = tag then Some label else find (index + 1) rest
        in
        if tag < 0 then None else find 0 tags
      in
      let arm_labels =
        List.filter_map
          (function ((A.Int tag : A.expr), _) -> label_of_tag tag | _ -> None)
          arms
      in
      (match tag_of "Claim" tags, tag_of "Cancel" tags,
             arm_for_tag (Option.value ~default:(-1) (tag_of "Claim" tags))
               (List.filter_map
                  (function
                    | ((A.Int tag : A.expr), body) -> Some (tag, body)
                    | _ -> None)
                  arms),
             arm_for_tag (Option.value ~default:(-1) (tag_of "Cancel" tags))
               (List.filter_map
                  (function
                    | ((A.Int tag : A.expr), body) -> Some (tag, body)
                    | _ -> None)
                  arms) with
       | Some claim_tag, Some cancel_tag, Some (claim_tag', claim_arm),
         Some (cancel_tag', cancel_arm)
         when claim_tag = claim_tag' && cancel_tag = cancel_tag' -> (
           match claim_body claim_arm, cancel_body cancel_arm with
           | Some (beneficiary, deadline, payout), Some custodian ->
               Some
                 { name; context; action_type = action; beneficiary; custodian;
                   deadline; payout; tags = tag_values; arms = arm_labels }
           | _ -> None)
       | _ -> None)
  | _ -> None

let exact_canonical program =
  match exact_fc05 program with
  | Some _ -> Some Fc05
  | None -> exact_legacy program

let expected_tokens ~program_name = function
  | Fc01 ->
      [ Program; Ident_ci (String.lowercase_ascii program_name); Semi; Begin;
        Require; Ident_ci "context"; Dot; Ident_ci "tx"; Dot;
        Ident_ci "signedby"; Lparen; Ident_exact "ben"; Rparen; Semi; Require;
        Ident_ci "context"; Dot; Ident_ci "validity"; Dot;
        Ident_ci "startsatorafter"; Lparen; Integer 1000; Rparen; Semi;
        Require; Ident_ci "context"; Dot; Ident_ci "tx"; Dot;
        Ident_ci "valuepaidtoatleast"; Lparen; Ident_exact "ben"; Comma;
        Integer 40; Rparen; Semi; Accept; End; Dot; Eof ]
  | Fc03 ->
      [ Program; Ident_ci (String.lowercase_ascii program_name); Semi; Begin;
        Require; Ident_ci "context"; Dot; Ident_ci "tx"; Dot;
        Ident_ci "signercountatleast"; Lparen; Integer 2; Comma;
        Ident_exact "a1"; Comma; Ident_exact "a2"; Comma;
        Ident_exact "a3"; Rparen; Semi; Accept; End; Dot; Eof ]
  | Fc05 -> []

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
      { S.spelling = "<invalid>"; span = source_span "<input>" "" }

let integer_at tokens index =
  match nth tokens index with
  | Some { token = Parser.INT value; span } -> value, span
  | Some token -> 0, token.span
  | None -> 0, span_between None None

type fc05_requirement =
  | Fc05_signed of located_token * S.span
  | Fc05_validity of located_token * S.span
  | Fc05_paid of located_token * located_token * S.span

type fc05_branch = {
  label : located_token * string;
  begin_token : located_token;
  requirements : fc05_requirement list;
  accept_token : located_token;
  end_token : located_token;
}

type fc05_tokens = {
  program_token : located_token;
  name_token : located_token * string;
  context_token : located_token * string;
  action_type_token : located_token * string;
  constructors : (located_token * string) list;
  case_context_token : located_token * string;
  projection_token : located_token;
  branches : fc05_branch list;
  case_token : located_token;
  case_end : located_token;
  outer_begin : located_token;
  outer_end : located_token;
}

let token_span_at_end filename =
  { S.filename; start_pos = { offset = 0; line = 1; column = 1 };
    end_pos = { offset = 0; line = 1; column = 1 } }

let take_token ~filename ~what predicate = function
  | token :: rest when predicate token.token -> Ok (token, rest)
  | token :: _ ->
      Error
        (canonical_diagnostic ~code:"PASC-P4-E901" token.span
           (Printf.sprintf "FC05 expected %s" what))
  | [] ->
      Error
        (canonical_diagnostic ~code:"PASC-P4-E901"
           (token_span_at_end filename)
           (Printf.sprintf "FC05 expected %s before end of input" what))

let take_ident ~filename ~what cursor =
  let* token, rest =
    take_token ~filename ~what
      (function Parser.IDENT _ -> true | _ -> false) cursor
  in
  match token.token with
  | Parser.IDENT spelling -> Ok ((token, spelling), rest)
  | _ -> Error (canonical_diagnostic token.span "FC05 identifier token mismatch")

let take_ident_ci ~filename ~what expected cursor =
  let* (token, spelling), rest = take_ident ~filename ~what cursor in
  if String.equal (String.lowercase_ascii spelling) expected then
    Ok ((token, spelling), rest)
  else
    Error
      (canonical_diagnostic ~code:"PASC-P4-E901" token.span
         (Printf.sprintf "FC05 expected identifier %S" expected))

let take_int ~filename ~what cursor =
  let* token, rest =
    take_token ~filename ~what
      (function Parser.INT _ -> true | _ -> false) cursor
  in
  match token.token with
  | Parser.INT value -> Ok ((token, value), rest)
  | _ -> Error (canonical_diagnostic token.span "FC05 integer token mismatch")

let take_simple ~filename ~what token cursor =
  take_token ~filename ~what (fun actual -> actual = token) cursor

let span_of_tokens first last =
  { S.filename = first.span.filename; start_pos = first.span.start_pos;
    end_pos = last.span.end_pos }

let parse_fc05_requirement ~filename cursor =
  let* first, cursor = take_simple ~filename ~what:"require" Parser.REQUIRE cursor in
  let* (_, _), cursor = take_ident_ci ~filename ~what:"context" "context" cursor in
  let* _, cursor = take_simple ~filename ~what:"dot" Parser.DOT cursor in
  let* (_, entry), cursor = take_ident ~filename ~what:"context entry" cursor in
  let* _, cursor = take_simple ~filename ~what:"dot" Parser.DOT cursor in
  let* (_, operation), cursor = take_ident ~filename ~what:"context operation" cursor in
  let* _, cursor = take_simple ~filename ~what:"left parenthesis" Parser.LPAREN cursor in
  let result =
    match String.lowercase_ascii entry, String.lowercase_ascii operation with
    | "tx", "signedby" ->
        let* (signer, _), cursor = take_ident ~filename ~what:"signer" cursor in
        let* last, cursor = take_simple ~filename ~what:"right parenthesis" Parser.RPAREN cursor in
        let* _, cursor = take_simple ~filename ~what:"semicolon" Parser.SEMI cursor in
        Ok (Fc05_signed (signer, span_of_tokens first last), last, cursor)
    | "validity", "startsatorafter" ->
        let* (deadline_token, _), cursor = take_int ~filename ~what:"deadline" cursor in
        let* last, cursor = take_simple ~filename ~what:"right parenthesis" Parser.RPAREN cursor in
        let* _, cursor = take_simple ~filename ~what:"semicolon" Parser.SEMI cursor in
        Ok (Fc05_validity (deadline_token, span_of_tokens first last), last, cursor)
    | "tx", "valuepaidtoatleast" ->
        let* (address, _), cursor = take_ident ~filename ~what:"paid address" cursor in
        let* _, cursor = take_simple ~filename ~what:"comma" Parser.COMMA cursor in
        let* (payout_token, _), cursor = take_int ~filename ~what:"minimum payout" cursor in
        let* last, cursor = take_simple ~filename ~what:"right parenthesis" Parser.RPAREN cursor in
        let* _, cursor = take_simple ~filename ~what:"semicolon" Parser.SEMI cursor in
        Ok (Fc05_paid (address, payout_token, span_of_tokens first last), last, cursor)
    | _ ->
        Error
          (canonical_diagnostic ~code:"PASC-P4-E901" first.span
             "FC05 contains an unknown ScriptContext requirement")
  in
  let* requirement, last, cursor = result in
  Ok (requirement, span_of_tokens first last, cursor)

let parse_fc05_branch ~filename cursor =
  let* label, cursor = take_ident ~filename ~what:"constructor label" cursor in
  let* _, cursor = take_simple ~filename ~what:"colon" Parser.COLON cursor in
  let* begin_token, cursor = take_simple ~filename ~what:"branch begin" Parser.BEGIN_KW cursor in
  let* first, _, cursor = parse_fc05_requirement ~filename cursor in
  let rec more acc cursor =
    match cursor with
    | { token = Parser.REQUIRE; _ } :: _ ->
        let* requirement, _, cursor = parse_fc05_requirement ~filename cursor in
        more (requirement :: acc) cursor
    | _ -> Ok (List.rev acc, cursor)
  in
  let* rest, cursor = more [] cursor in
  let* accept_token, cursor = take_simple ~filename ~what:"accept" Parser.ACCEPT cursor in
  let* end_token, cursor = take_simple ~filename ~what:"branch end" Parser.END_KW cursor in
  Ok
    ({ label; begin_token; requirements = first :: rest;
       accept_token; end_token }, cursor)

let align_fc05_tokens ~filename ~ast source =
  let* tokens =
    try Ok (tokenize ~filename source) with
    | Lexer.Error (message, pos) ->
        Error
          (canonical_diagnostic ~code:"PASC-P4-E902" (lex_span filename pos pos)
             (Printf.sprintf "FC05 lexer alignment failed: %s" message))
  in
  let* program_token, cursor = take_simple ~filename ~what:"program" Parser.PROGRAM tokens in
  let* name_token, cursor = take_ident ~filename ~what:"program name" cursor in
  let* _, cursor = take_simple ~filename ~what:"semicolon" Parser.SEMI cursor in
  let* _, cursor = take_simple ~filename ~what:"params" Parser.PARAMS cursor in
  let* context_token, cursor = take_ident ~filename ~what:"context parameter" cursor in
  let* _, cursor = take_simple ~filename ~what:"purpose" Parser.PURPOSE cursor in
  let* _, cursor = take_simple ~filename ~what:"spending purpose" Parser.SPENDING cursor in
  let* _, cursor = take_simple ~filename ~what:"type" Parser.TYPE cursor in
  let* action_type_token, cursor = take_ident ~filename ~what:"action type" cursor in
  let* _, cursor = take_simple ~filename ~what:"equals" Parser.EQ cursor in
  let* _, cursor = take_simple ~filename ~what:"left parenthesis" Parser.LPAREN cursor in
  let* constructor_one, cursor = take_ident ~filename ~what:"first constructor" cursor in
  let* _, cursor = take_simple ~filename ~what:"comma" Parser.COMMA cursor in
  let* constructor_two, cursor = take_ident ~filename ~what:"second constructor" cursor in
  let* _, cursor = take_simple ~filename ~what:"right parenthesis" Parser.RPAREN cursor in
  let* _, cursor = take_simple ~filename ~what:"semicolon" Parser.SEMI cursor in
  let* outer_begin, cursor = take_simple ~filename ~what:"program begin" Parser.BEGIN_KW cursor in
  let* case_token, cursor = take_simple ~filename ~what:"case" Parser.CASE cursor in
  let* case_context_token, cursor = take_ident ~filename ~what:"case context" cursor in
  let* _, cursor = take_simple ~filename ~what:"dot" Parser.DOT cursor in
  let* projection_token, cursor = take_simple ~filename ~what:"Redeemer" Parser.REDEEMER cursor in
  let* _, cursor = take_simple ~filename ~what:"of" Parser.OF cursor in
  let* first_branch, cursor = parse_fc05_branch ~filename cursor in
  let* _, cursor = take_simple ~filename ~what:"branch separator" Parser.SEMI cursor in
  let* second_branch, cursor = parse_fc05_branch ~filename cursor in
  let* case_end, cursor = take_simple ~filename ~what:"case end" Parser.END_KW cursor in
  let* outer_end, cursor = take_simple ~filename ~what:"program end" Parser.END_KW cursor in
  let* _, cursor = take_simple ~filename ~what:"program terminator" Parser.DOT cursor in
  let* _, _ = take_simple ~filename ~what:"end of input" Parser.EOF cursor in
  let ident_spelling token =
    match token.token with Parser.IDENT spelling -> Some spelling | _ -> None
  in
  let integer_value token =
    match token.token with Parser.INT value -> Some value | _ -> None
  in
  let same_strings left right =
    List.length left = List.length right
    && List.for_all2 String.equal left right
  in
  let branch_labels = List.map (fun branch -> snd branch.label) [ first_branch; second_branch ] in
  let constructor_labels = List.map snd [ constructor_one; constructor_two ] in
  let tag_labels = List.map fst ast.tags in
  let branch_named label =
    List.find_opt
      (fun branch ->
        String.equal (String.lowercase_ascii (snd branch.label))
          (String.lowercase_ascii label))
      [ first_branch; second_branch ]
  in
  let same_identifier left right =
    String.equal (String.lowercase_ascii left) (String.lowercase_ascii right)
  in
  let requirements_match branch expected =
    match branch with
    | None -> false
    | Some branch -> (
        match expected, branch.requirements with
        | `Claim,
          [ Fc05_signed (signer, _); Fc05_validity (deadline, _);
            Fc05_paid (address, payout, _) ] ->
            Option.map (fun value -> same_identifier value ast.beneficiary)
              (ident_spelling signer) = Some true
            && integer_value deadline = Some ast.deadline
            && Option.map (fun value -> same_identifier value ast.beneficiary)
                 (ident_spelling address) = Some true
            && integer_value payout = Some ast.payout
        | `Cancel, [ Fc05_signed (signer, _) ] ->
            Option.map (fun value -> same_identifier value ast.custodian)
              (ident_spelling signer) = Some true
        | _ -> false)
  in
  let _, name_spelling = name_token in
  let _, context_spelling = context_token in
  let _, action_type_spelling = action_type_token in
  let _, case_context_spelling = case_context_token in
  if not (String.equal ast.name name_spelling)
     || not (same_strings tag_labels constructor_labels)
     || not (String.equal ast.context context_spelling)
     || not (String.equal ast.context case_context_spelling)
     || not (String.equal ast.action_type action_type_spelling)
     || not (same_strings branch_labels ast.arms)
     || not (requirements_match (branch_named "Claim") `Claim)
     || not (requirements_match (branch_named "Cancel") `Cancel)
  then
    Error
      (canonical_diagnostic ~code:"PASC-P4-E903" (fst name_token).span
         "FC05 token payloads do not match the complete Menhir AST")
  else
    Ok
      { program_token; name_token; context_token; action_type_token;
        constructors = [ constructor_one; constructor_two ]; case_context_token;
        projection_token; branches = [ first_branch; second_branch ]; case_token;
        case_end;
        outer_begin; outer_end }

let fc05_surface_program (tokens : fc05_tokens) : S.program =
  let located_ident (token, spelling) = { S.spelling; span = token.span } in
  let pkh token =
    let value =
      match token.token with Parser.IDENT value -> value | _ -> ""
    in
    S.Payment_key_hash_literal { value; span = token.span }
  in
  let integer token kind =
    let value =
      match token.token with
      | Parser.INT value -> Z.of_int value
      | _ -> Z.zero
    in
    match kind with
    | `Posix -> S.Posix_time_literal { value; span = token.span }
    | `Lovelace -> S.Lovelace_literal { value; span = token.span }
  in
  let requirement = function
    | Fc05_signed (signer, span) ->
        S.Require
          { requirement = S.Signed_by { signer = pkh signer; span };
            span }
    | Fc05_validity (deadline, span) ->
        S.Require
          { requirement = S.Validity_starts_at_or_after
              { time = integer deadline `Posix; span };
            span }
    | Fc05_paid (address, payout, span) ->
        S.Require
          { requirement = S.Value_paid_to_at_least
              { address = pkh address; amount = integer payout `Lovelace; span };
            span }
  in
  let branch_body branch =
    let body = List.map requirement branch.requirements in
    let terminal = S.Accept branch.accept_token.span in
    let block =
      S.Block
          { declarations = []; body = body @ [ terminal ];
          span = span_of_tokens branch.begin_token branch.end_token }
    in
    { S.label = located_ident branch.label; bindings = []; body = [ block ];
      span = span_of_tokens (fst branch.label) branch.end_token }
  in
  let type_name = located_ident tokens.action_type_token in
  let constructors =
    List.map
      (fun token ->
        let label = located_ident token in
        { S.label; fields = []; span = label.span })
      tokens.constructors
  in
  let type_decl =
    { S.name = type_name;
      kind = S.Enum constructors;
      span = span_of_tokens
        (fst tokens.action_type_token)
        (List.fold_left
           (fun last token -> if (fst token).span.end_pos.offset > last.span.end_pos.offset then fst token else last)
           (fst tokens.action_type_token) tokens.constructors) }
  in
  let context = located_ident tokens.context_token in
  let scrutinee =
    S.Context_redeemer
      { context = located_ident tokens.case_context_token;
        projection = { S.spelling = "Redeemer"; span = tokens.projection_token.span };
        action_type = type_name;
        span = span_of_tokens (fst tokens.case_context_token) tokens.projection_token }
  in
  let case =
    S.Case
      { scrutinee;
        arms = List.map branch_body tokens.branches;
        default = [];
        span = span_of_tokens tokens.case_token tokens.case_end }
  in
  { S.name = located_ident tokens.name_token;
    parameters = [ { S.name = context; typ = S.Scalar S.ScriptContext; span = context.span } ];
    types = [ type_decl ]; declarations = []; body = [ case ];
    purpose = Some Cabol_kernel.Script_context.Spending;
    span = span_of_tokens tokens.program_token tokens.outer_end }

let align_tokens ~filename ~source ~program_name canonical =
  try
    let tokens =
      tokenize ~filename source
      |> remove_default_params
      |> remove_optional_accept_separator
    in
    let expected = expected_tokens ~program_name canonical in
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
    | Fc05 -> []
  in
  { S.name; parameters = [ parameter ]; types = []; declarations = []; body;
    purpose = None;
    span = program_span }

let legacy_pascore_of_string ?(filename = "<input>") source =
  (* This call is intentionally first: all admission begins with the normal
     Menhir route and its existing PASC-E diagnostics. *)
  match menhir_of_string source with
  | Error message -> Error (Surface_bridge.Parse_error { filename; message })
  | Ok legacy -> (
      match exact_canonical legacy with
      | None ->
          Error
            (canonical_diagnostic
               (source_span filename source)
               "source is valid PasCard but is outside the strict FC01/FC03/FC05 scalar admission boundary")
      | Some Fc05 -> (
          match exact_fc05 legacy with
          | None ->
              Error
                (canonical_diagnostic (source_span filename source)
                   "FC05 AST admission was lost before token alignment")
          | Some ast -> (
              match align_fc05_tokens ~filename ~ast source with
              | Error error -> Error error
              | Ok tokens ->
                  let surface = fc05_surface_program tokens in
                  (match Surface_resolve.resolve surface with
                   | Ok program -> Ok program
                   | Error diagnostics -> Error (Surface_bridge.Diagnostics diagnostics))))
      | Some canonical -> (
          match
            align_tokens ~filename ~source ~program_name:legacy.A.name canonical
          with
          | Error error -> Error error
          | Ok tokens ->
              let surface = surface_program canonical tokens in
              match Surface_resolve.resolve surface with
              | Ok program -> Ok program
              | Error diagnostics -> Error (Surface_bridge.Diagnostics diagnostics)))

let parse_fc05_recovery ?(filename = "<input>") source =
  match legacy_pascore_of_string ~filename source with
  | Error _ as error -> error
  | Ok program ->
      if
        String.equal
          (String.lowercase_ascii program.P.name)
          "canonicalrecoveryvault"
        || String.equal
             (String.lowercase_ascii program.P.name)
             "canonicalrecoveryvaultv2"
      then Ok program
      else
        Error
          (Surface_bridge.Parse_error
             {
               filename;
               message =
                 "legacy Surface_bridge.of_string is retired; only the FC05 \
                  recovery vault remains";
             })

module S = Surface_ast
module P = Pascore
module A = Ast

let ( let* ) = Result.bind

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

let error_to_string = function
  | Parse_error { filename; message } -> Printf.sprintf "%s: %s" filename message
  | Diagnostics diagnostics ->
      String.concat "; " (List.map S.diagnostic_to_string diagnostics)

let v2_error ?(code = "PASC-P5-E010") span message =
  Diagnostics [ { S.code; primary = span; message; related = None } ]

(* M28: stable code for escaping internal faults (Failure /
   Invalid_argument) caught by the v2 bridge. Distinct from every
   [PASC-P5-E0xx] parse code so an internal fault can never be mistaken
   for — or reported as — a syntax error in the user's program. *)
let internal_error_code = "PASC-INTERNAL-E900"

let v2_position (p : Lexing.position) : S.position =
  { S.offset = p.pos_cnum; line = p.pos_lnum;
    column = (p.pos_cnum - p.pos_bol) + 1 }

let v2_tokenize ~filename source =
  let lexbuf = Lexing.from_string source in
  lexbuf.lex_curr_p <- { lexbuf.lex_curr_p with pos_fname = filename };
  let rec loop tokens =
    let token = Lexer.v2_token lexbuf in
    let span =
      { S.filename = filename;
        start_pos = v2_position (Lexing.lexeme_start_p lexbuf);
        end_pos = v2_position (Lexing.lexeme_end_p lexbuf) }
    in
    match token with
    | Parser.EOF -> List.rev ({ token; span } :: tokens)
    | Parser.NEWLINE -> loop tokens
    | _ -> loop ({ token; span } :: tokens)
  in
  loop []

let v2_ident token =
  match token.token with
  | Parser.IDENT spelling -> Ok { S.spelling; span = token.span }
  | _ -> Error (v2_error ~code:"PASC-P5-E010" token.span "expected an identifier")

let v2_take ~filename ~what predicate cursor =
  match cursor with
  | token :: rest when predicate token -> Ok (token, rest)
  | token :: _ ->
      Error
        (v2_error token.span
           (Printf.sprintf "expected %s" what))
  | [] ->
      Error
        (v2_error
           { S.filename = filename;
             start_pos = { offset = 0; line = 1; column = 1 };
             end_pos = { offset = 0; line = 1; column = 1 } }
           (Printf.sprintf "expected %s before end of input" what))

let v2_ident_from_token token =
  match token.token with
  | Parser.IDENT spelling -> Ok { S.spelling; span = token.span }
  | Parser.REDEEMER -> Ok { S.spelling = "Redeemer"; span = token.span }
  | _ -> Error (v2_error ~code:"PASC-P5-E010" token.span "expected an identifier")

let v2_take_ident ~filename ~what cursor =
  let* token, rest =
    v2_take ~filename ~what
      (fun t ->
        match t.token with
        | Parser.IDENT _ | Parser.REDEEMER -> true
        | _ -> false)
      cursor
  in
  let* ident = v2_ident_from_token token in
  Ok (ident, rest)

let v2_span (first : located_token) (last : located_token) =
  { S.filename = first.span.filename;
    start_pos = first.span.start_pos; end_pos = last.span.end_pos }

let v2_eof_span ~filename =
  { S.filename = filename;
    start_pos = { offset = 0; line = 1; column = 1 };
    end_pos = { offset = 0; line = 1; column = 1 } }

let v2_scalar_type name =
  match String.lowercase_ascii name with
  | "integer" -> Some S.Integer
  | "boolean" -> Some S.Boolean
  | "paymentkeyhash" -> Some S.PaymentKeyHash
  | "lovelace" -> Some S.Lovelace
  | "posixtime" -> Some S.PosixTime
  | "scriptcontext" -> Some S.ScriptContext
  | _ -> None

let v2_type_ref ~filename cursor =
  match cursor with
  | { token = Parser.INTEGER_KW; _ } :: rest -> Ok (S.Scalar S.Integer, rest)
  | { token = Parser.BOOLEAN_KW; _ } :: rest -> Ok (S.Scalar S.Boolean, rest)
  | _ ->
      let* ident, rest = v2_take_ident ~filename ~what:"a type name" cursor in
      Ok
        ( (match v2_scalar_type ident.S.spelling with
           | Some scalar -> S.Scalar scalar
           | None -> S.Named ident),
          rest )

let v2_signed_integer ~filename cursor =
  match cursor with
  | { token = Parser.MINUS; span = first } ::
    ({ token = Parser.INT value; span = last } :: rest) ->
      let first_token : located_token = { token = Parser.MINUS; span = first } in
      let last_token : located_token = { token = Parser.INT value; span = last } in
      Ok (Z.neg (Z.of_int value), v2_span first_token last_token, rest)
  | { token = Parser.MINUS; span = first } ::
    ({ token = Parser.V2_INT lexeme; span = last } :: rest) ->
      let first_token : located_token = { token = Parser.MINUS; span = first } in
      let last_token : located_token = { token = Parser.V2_INT lexeme; span = last } in
      (try Ok (Z.neg (Z.of_string lexeme), v2_span first_token last_token, rest)
       with Failure _ | Invalid_argument _ ->
         Error (v2_error ~code:"PASC-P5-E010" last "invalid integer literal"))
  | { token = Parser.INT value; span } :: rest -> Ok (Z.of_int value, span, rest)
  | { token = Parser.V2_INT lexeme; span } :: rest ->
      (try Ok (Z.of_string lexeme, span, rest)
       with Failure _ | Invalid_argument _ ->
         Error (v2_error ~code:"PASC-P5-E010" span "invalid integer literal"))
  | token :: _ -> Error (v2_error ~code:"PASC-P5-E010" token.span "expected an integer literal")
  | [] -> Error (v2_error ~code:"PASC-P5-E010" (v2_eof_span ~filename) "expected an integer literal")

let v2_atom ~filename cursor =
  match cursor with
  | ({ token = Parser.MINUS; _ } :: _)
  | ({ token = Parser.INT _; _ } :: _)
  | ({ token = Parser.V2_INT _; _ } :: _) ->
      let* value, span, rest = v2_signed_integer ~filename cursor in
      Ok (S.Integer_literal { value; span }, rest)
  | { token = Parser.STRING value; span } :: rest ->
      Ok (S.String_literal { value; span }, rest)
  | token :: rest -> (
      let* ident = v2_ident token in
      match rest with
      | { token = Parser.DOT; _ } :: field_token :: rest2 ->
          (* "Redeemer" is a keyword, so the middle component arrives as
             the REDEEMER token; [v2_ident] refuses it and the accessor
             branch below recovers on the raw token. *)
          let field_is_redeemer =
            match field_token.token with
            | Parser.REDEEMER -> true
            | Parser.IDENT spelling ->
                String.equal (String.lowercase_ascii spelling) "redeemer"
            | _ -> false
          in
          (* D-P (2026-10-03): [Ctx.Tx.OutputDatum…] shape probe — the
             middle component spells "tx" and an OutputDatum accessor
             follows. *)
          let field_is_tx_output_datum rest2 =
            let field_is_tx =
              match field_token.token with
              | Parser.IDENT spelling ->
                  String.equal (String.lowercase_ascii spelling) "tx"
              | _ -> false
            in
            match rest2 with
            | { token = Parser.DOT; _ }
              :: { token = Parser.IDENT spelling; _ } :: _
              when field_is_tx
                   && String.equal
                        (String.lowercase_ascii spelling)
                        "outputdatum" ->
                true
            | _ -> false
          in
          let datum_ref () =
            let* field = v2_ident field_token in
            Ok
              ( S.Datum_field_ref
                  { record = ident;
                    field;
                    span =
                      { S.filename = ident.S.span.filename;
                        start_pos = ident.S.span.start_pos;
                        end_pos = field.S.span.end_pos } },
                rest2 )
          in
          let field_is_own_hash =
            match field_token.token with
            | Parser.IDENT spelling ->
                String.equal (String.lowercase_ascii spelling) "ownhash"
            | _ -> false
          in
          let field_is_reward_cred =
            match field_token.token with
            | Parser.IDENT spelling ->
                String.equal (String.lowercase_ascii spelling) "rewardcred"
            | _ -> false
          in
          if String.equal (String.lowercase_ascii ident.S.spelling) "datum" then
            datum_ref ()
          else if field_is_own_hash then
            (* I-P lane (gap-closure 2026-10-03): [Ctx.OwnHash] — the
               running script's own credential payload as a bytes operand.
               The context binding itself is validated at resolve time
               ([expect_context]); the derivation walks the transaction
               context, never a literal or label hash. *)
            Ok
              ( S.Own_hash_ref
                  { context = ident;
                    span =
                      { S.filename = ident.S.span.filename;
                        start_pos = ident.S.span.start_pos;
                        end_pos = field_token.span.S.end_pos } },
                rest2 )
          else if field_is_reward_cred then
            (* XR lane (gap-closure 2026-10-03): [Ctx.RewardCred] — the
               rewarding ScriptInfo's stake credential payload (the
               withdrawals view's reward recipient) as a bytes operand. The
               context binding is validated at resolve time
               ([expect_context]); the derivation reads the context, never
               a literal. *)
            Ok
              ( S.Reward_cred_ref
                  { context = ident;
                    span =
                      { S.filename = ident.S.span.filename;
                        start_pos = ident.S.span.start_pos;
                        end_pos = field_token.span.S.end_pos } },
                rest2 )
          else if field_is_tx_output_datum rest2 then
            (* D-P (2026-10-03): typed output-datum reads usable as
               predicate operands — [Ctx.Tx.OutputDatum(out).Tag],
               [Ctx.Tx.OutputDatum(out).IntField(n)],
               [Ctx.Tx.OutputDatum(out).BytesField(n)]. [out] selects the
               zero-based TxInfo.outputs element directly (no search: the
               FindOutput-style partial lookups stay closed). Any other
               [Tx.…] shape keeps a located error naming the accessor
               grammar. *)
            let accessor_error span message =
              Error (v2_error ~code:"PASC-P5-E010" span message)
            in
            let output_index od_span rest =
              match rest with
              | { token = Parser.LPAREN; _ } :: rest1 -> (
                  match rest1 with
                  | { token = Parser.INT value; span = index_span } :: rest'
                    ->
                      Ok (Z.of_int value, index_span, rest')
                  | { token = Parser.V2_INT lexeme; span = index_span } ::
                    rest' -> (
                      match
                        (try Some (Z.of_string lexeme)
                         with Failure _ | Invalid_argument _ -> None)
                      with
                      | Some index -> Ok (index, index_span, rest')
                      | None ->
                          accessor_error index_span
                            "invalid integer literal in output-datum index")
                  | _ ->
                      accessor_error od_span
                        (Printf.sprintf
                           "%s.Tx.OutputDatum expects a non-negative \
                            zero-based output index: \
                            %s.Tx.OutputDatum(<output>)"
                           ident.S.spelling ident.S.spelling))
              | _ ->
                  accessor_error od_span
                    (Printf.sprintf
                       "expected '(' after %s.Tx.OutputDatum"
                       ident.S.spelling)
            in
            (* [rest3] is what followed the OutputDatum's closing paren. *)
            let read_tail output output_span rest3 =
              match rest3 with
              | { token = Parser.DOT; _ } :: method_token :: rest4 -> (
                  let* method_name = v2_ident method_token in
                  let full (end_span : S.span) =
                    { S.filename = ident.S.span.filename;
                      start_pos = ident.S.span.start_pos;
                      end_pos = end_span.S.end_pos }
                  in
                  let field_expr index index_span close_span =
                    let accessor = String.lowercase_ascii
                        method_name.S.spelling in
                    if String.equal accessor "intfield" then
                      S.Output_datum_int_field
                        { context = ident; output; output_span;
                          field = index; field_span = index_span;
                          span = full close_span }
                    else
                      S.Output_datum_bytes_field
                        { context = ident; output; output_span;
                          field = index; field_span = index_span;
                          span = full close_span }
                  in
                  match
                    String.lowercase_ascii method_name.S.spelling, rest4
                  with
                  | ("intfield" | "bytesfield"),
                    { token = Parser.LPAREN; _ } :: rest5 -> (
                      match rest5 with
                      | { token = Parser.INT value; span = index_span } ::
                        { token = Parser.RPAREN; span = close_span } ::
                        rest6 ->
                          Ok (field_expr (Z.of_int value) index_span close_span,
                              rest6)
                      | { token = Parser.V2_INT lexeme; span = index_span } ::
                        { token = Parser.RPAREN; span = close_span } ::
                        rest6 -> (
                          match
                            (try Some (Z.of_string lexeme)
                             with Failure _ | Invalid_argument _ -> None)
                          with
                          | Some field ->
                              Ok (field_expr field index_span close_span, rest6)
                          | None ->
                              accessor_error index_span
                                "invalid integer literal in output-datum \
                                 field index")
                      | _ ->
                          accessor_error method_name.S.span
                            (Printf.sprintf
                               "%s expects a non-negative integer field \
                                index: \
                                %s.Tx.OutputDatum(<output>).%s(<field>)"
                               method_name.S.spelling ident.S.spelling
                               method_name.S.spelling))
                  | "tag", _ ->
                      Ok
                        ( S.Output_datum_tag
                            { context = ident; output; output_span;
                              span = full method_name.S.span },
                          rest4 )
                  | _ ->
                      accessor_error method_name.S.span
                        (Printf.sprintf
                           "unknown output-datum accessor %s.Tx.OutputDatum(\
                            <output>).%s (forms: …OutputDatum(<output>).Tag | \
                            …OutputDatum(<output>).IntField(<field>) | \
                            …OutputDatum(<output>).BytesField(<field>))"
                           ident.S.spelling method_name.S.spelling))
              | _ ->
                  accessor_error field_token.span
                    (Printf.sprintf
                       "%s.Tx.OutputDatum(<output>) needs an accessor: Tag, \
                        IntField(<field>), or BytesField(<field>)"
                       ident.S.spelling)
            in
            (match rest2 with
             | { token = Parser.DOT; _ } :: { token = Parser.IDENT spelling;
                                             span = od_span } :: rest3
               when String.equal
                      (String.lowercase_ascii spelling)
                      "outputdatum" -> (
                 let* output, output_span, rest4 = output_index od_span rest3 in
                 match rest4 with
                 | { token = Parser.RPAREN; _ } :: rest5 ->
                     read_tail output output_span rest5
                 | _ ->
                     accessor_error od_span
                       (Printf.sprintf
                          "expected ')' after the %s.Tx.OutputDatum output \
                           index"
                          ident.S.spelling))
             | _ ->
                 accessor_error field_token.span
                   (Printf.sprintf
                      "%s.Tx needs an OutputDatum read: \
                       %s.Tx.OutputDatum(<output>).Tag | \
                       .IntField(<field>) | .BytesField(<field>)"
                      ident.S.spelling ident.S.spelling))
          else if field_is_redeemer then
            (* R-P (2026-10-03): typed Constr redeemer reads usable as
               predicate operands — [Ctx.Redeemer.IntField(n)],
               [Ctx.Redeemer.BytesField(n)], [Ctx.Redeemer.Tag]. Any other
               [Redeemer.…] shape keeps a located error; the message names
               the accessor grammar rather than the Datum-only one. *)
            let span_to (end_ident : S.ident) =
              { S.filename = ident.S.span.filename;
                start_pos = ident.S.span.start_pos;
                end_pos = end_ident.S.span.end_pos }
            in
            let accessor_error span message =
              Error (v2_error ~code:"PASC-P5-E010" span message)
            in
            match rest2 with
            | { token = Parser.DOT; _ } :: method_token :: rest3 -> (
                let* method_name = v2_ident method_token in
                let field_expr index index_span close_span =
                  let full =
                    { S.filename = ident.S.span.filename;
                      start_pos = ident.S.span.start_pos;
                      end_pos = close_span.S.end_pos }
                  in
                  if String.equal
                       (String.lowercase_ascii method_name.S.spelling)
                       "intfield" then
                    S.Redeemer_int_field
                      { context = ident; index; index_span; span = full }
                  else
                    S.Redeemer_bytes_field
                      { context = ident; index; index_span; span = full }
                in
                match
                  String.lowercase_ascii method_name.S.spelling,
                  rest3
                with
                | ("intfield" | "bytesfield"),
                  { token = Parser.LPAREN; _ } :: rest4 -> (
                    match rest4 with
                    | { token = Parser.INT value; span = index_span } ::
                      { token = Parser.RPAREN; span = close_span } :: rest5 ->
                        Ok
                          (field_expr (Z.of_int value) index_span close_span,
                           rest5)
                    | { token = Parser.V2_INT lexeme; span = index_span } ::
                      { token = Parser.RPAREN; span = close_span } :: rest5 -> (
                        match
                          (try Some (Z.of_string lexeme)
                           with Failure _ | Invalid_argument _ -> None)
                        with
                        | Some index ->
                            Ok (field_expr index index_span close_span, rest5)
                        | None ->
                            accessor_error index_span
                              "invalid integer literal in redeemer field \
                               index")
                    | _ ->
                        accessor_error method_name.S.span
                          (Printf.sprintf
                             "%s expects a non-negative integer field index: \
                              %s.Redeemer.%s(<index>)"
                             method_name.S.spelling ident.S.spelling
                             method_name.S.spelling))
                | "tag", _ ->
                    Ok
                      ( S.Redeemer_tag
                          { context = ident; span = span_to method_name },
                        rest3 )
                | _ ->
                    accessor_error method_name.S.span
                      (Printf.sprintf
                         "unknown redeemer accessor %s.Redeemer.%s (forms: \
                          %s.Redeemer.Tag | %s.Redeemer.IntField(<index>) | \
                          %s.Redeemer.BytesField(<index>))"
                         ident.S.spelling method_name.S.spelling
                         ident.S.spelling ident.S.spelling ident.S.spelling))
            | _ ->
                accessor_error field_token.span
                  (Printf.sprintf
                     "%s.Redeemer needs an accessor: Tag, IntField(<index>), \
                      or BytesField(<index>)"
                     ident.S.spelling)
          else
            (match v2_ident field_token with
             | Ok _ ->
                 Error
                   (v2_error ~code:"PASC-P5-E010" field_token.span
                      "only Datum.<field> references are supported here")
             | Error err -> Error err)
      | _ ->
          Ok
            ( S.Payment_key_hash_literal
                { value = ident.S.spelling; span = ident.S.span },
              rest ))
  | [] -> Error (v2_error ~code:"PASC-P5-E010" (v2_eof_span ~filename) "expected an expression")

(* M-P (gap-closure 2026-10-03): the multiplicative expression level —
   infix [*/div/mod], one precedence level, left-associative, recognized
   only at the Integer operand slots of the >=-comparison family (the
   AtLeast bounds, the validity deadlines). [div]/[mod] are recognized in
   operator position only and stay ordinary identifiers elsewhere, so no
   existing spelling changes and no new reserved words enter the lexer.
   Bytes slots (signers, parties, symbols, tokens, digests, tx ids) and
   the literal-only slots (CountUnique threshold, AuthoritySpent index)
   keep parsing a single atom — additive-only. *)
let v2_arith_op_of (token : located_token) : S.arith_op option =
  match token.token with
  | Parser.STAR -> Some S.Mul
  | Parser.IDENT spelling -> (
      match String.lowercase_ascii spelling with
      | "div" -> Some S.Div
      | "mod" -> Some S.Mod
      | _ -> None)
  | _ -> None

let rec v2_int_expr ~filename cursor =
  let* first, cursor = v2_atom ~filename cursor in
  v2_int_expr_more ~filename first cursor

and v2_int_expr_more ~filename lhs cursor =
  match cursor with
  | op_token :: rest when Option.is_some (v2_arith_op_of op_token) -> (
      let op = Option.get (v2_arith_op_of op_token) in
      let* rhs, cursor = v2_atom ~filename rest in
      let lhs_span = S.span_of_expr lhs in
      let span =
        { S.filename = lhs_span.S.filename;
          start_pos = lhs_span.S.start_pos;
          end_pos = (S.span_of_expr rhs).S.end_pos }
      in
      v2_int_expr_more ~filename (S.Arith { op; lhs; rhs; span }) cursor)
  | _ -> Ok (lhs, cursor)

let deadline_requirement context validity start_token close cursor deadline =
  match deadline with
  | S.Datum_field_ref { field; _ }
    when String.equal (String.lowercase_ascii field.S.spelling) "deadline" ->
      Ok
        ( S.V2_validity_datum_deadline
            { context; validity; span = v2_span start_token close },
          cursor )
  | _ ->
      Ok
        ( S.V2_validity_starts_at_or_after
            { context; validity; deadline; span = v2_span start_token close },
          cursor )

let v2_context_requirement ~filename context cursor start_token =
  let* _, cursor = v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor in
  let* second, cursor = v2_take_ident ~filename ~what:"a context path component" cursor in
  let* _, cursor = v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor in
  let* third, cursor = v2_take_ident ~filename ~what:"a context operation" cursor in
  let* () =
    if
      String.equal (String.lowercase_ascii second.S.spelling) "redeemer"
      && List.mem
           (String.lowercase_ascii third.S.spelling)
           [ "tag"; "intfield"; "bytesfield" ]
    then
      Error
        (v2_error ~code:"PASC-P5-E010" third.S.span
           (Printf.sprintf
              "%s.%s.%s is a typed read, not a policy by itself — use it as \
               a predicate operand (SignedBy, Validity bounds, \
               ValuePaidToAtLeast); no Boolean-typed redeemer read exists, \
               so a require needs a predicate form around it"
              context.S.spelling second.S.spelling third.S.spelling))
    else if
      String.equal (String.lowercase_ascii second.S.spelling) "tx"
      && String.equal (String.lowercase_ascii third.S.spelling) "outputdatum"
    then
      (* D-P (2026-10-03): a bare output-datum read is not a policy either
         — the same no-Boolean-read law as the redeemer reads. *)
      Error
        (v2_error ~code:"PASC-P5-E010" third.S.span
           (Printf.sprintf
              "%s.%s.%s is a typed read, not a policy by itself — use it as \
               a predicate operand (SignedBy, Validity bounds); no \
               Boolean-typed output-datum read exists, so a require needs a \
               predicate form around it"
              context.S.spelling second.S.spelling third.S.spelling))
    else Ok ()
  in
  let* _, cursor = v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor in
  match String.lowercase_ascii second.S.spelling, String.lowercase_ascii third.S.spelling with
  | "tx", "signedby" ->
      let* signer, cursor = v2_atom ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok (S.V2_signed_by { context; tx = second; signer;
                           span = v2_span start_token close }, cursor)
  | "validity", "startsatorafter" ->
      (* M-P: the deadline is an Integer slot — the multiplicative level
         parses here. *)
      let* deadline, cursor = v2_int_expr ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      deadline_requirement context second start_token close cursor deadline
  | "validity", "startsafter" ->
      let* deadline, cursor = v2_int_expr ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        ( S.V2_validity_starts_after
            { context; validity = second; deadline;
              span = v2_span start_token close },
          cursor )
  (* T-P lane (gap-closure 2026-10-03): validity UPPER-bound fences — the
     mirror spellings of the Starts* family. Operand shapes are checked at
     resolve time (integer literal/const, Datum.<field>); a malformed use
     falls through to the expected-<token> diagnostics naming the exact
     position. NOTE: unlike StartsAtOrAfter there is no Datum.deadline
     special case — an upper fence on Datum.deadline is a genuine upper
     fence on that field, not a legacy lower-bound alias. *)
  | "validity", "endsbefore" ->
      let* bound, cursor = v2_atom ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        ( S.V2_validity_ends_before
            { context; validity = second; bound;
              span = v2_span start_token close },
          cursor )
  | "validity", "endsatorbefore" ->
      let* bound, cursor = v2_atom ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        ( S.V2_validity_ends_at_or_before
            { context; validity = second; bound;
              span = v2_span start_token close },
          cursor )
  | "tx", "valuepaidtoatleast" ->
      let* beneficiary, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      (* M-P: the amount is an Integer slot — the multiplicative level
         parses here (the beneficiary stays a bytes atom). *)
      let* amount, cursor = v2_int_expr ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok (S.V2_value_paid_to_at_least
            { context; tx = second; beneficiary; amount;
              span = v2_span start_token close }, cursor)
  | "redeemer", "message" ->
      let* message, cursor = v2_atom ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok (S.V2_redeemer_message
            { context; redeemer = second; message;
              span = v2_span start_token close }, cursor)
  | "redeemer", "sha256" ->
      let* digest, cursor = v2_atom ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok (S.V2_redeemer_sha256
            { context; redeemer = second; digest;
              span = v2_span start_token close }, cursor)
  | "tx", "authorityspent" ->
      let* tx_id, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      let* index, index_span, cursor = v2_signed_integer ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok (S.V2_authority_spent
            { context; tx = second; tx_id; index; index_span;
              span = v2_span start_token close }, cursor)
  | "tx", "mintsexactlyone" ->
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok (S.V2_mints_exactly_one { context; tx = second; span = v2_span start_token close }, cursor)
  (* VP lane (gap-closure 2026-10-03): value/token predicate family.
     Operand order is fixed: OutputPaysAssetAtLeast(party, symbol, token,
     quantity); AssetPaidToAtLeast(party, symbol, token, bound);
     OutputPaysLovelaceAtLeast(party, lovelace); MintsAssetAtLeast(symbol,
     token, bound); SpendsAssetAtLeast(symbol, token, bound);
     MintsAssetExactly(symbol, token, quantity) (R4MV). Wrong arity
     falls through to the expected-<token> diagnostics below, which name
     the exact position. *)
  | "tx", "outputpaysassetatleast" ->
      let* party, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      let* symbol, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      let* token, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      (* M-P: the quantity is an Integer slot — the multiplicative level
         parses here. *)
      let* quantity, cursor = v2_int_expr ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        (S.V2_output_pays_asset_at_least
           { context; tx = second; party; symbol; token; quantity;
             span = v2_span start_token close },
         cursor)
  | "tx", "assetpaidtoatleast" ->
      let* party, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      let* symbol, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      let* token, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      (* M-P: the bound is an Integer slot — the multiplicative level
         parses here. *)
      let* bound, cursor = v2_int_expr ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        (S.V2_asset_paid_to_at_least
           { context; tx = second; party; symbol; token; bound;
             span = v2_span start_token close },
         cursor)
  | "tx", "outputpayslovelaceatleast" ->
      let* party, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      (* M-P: the lovelace bound is an Integer slot — the multiplicative
         level parses here. *)
      let* lovelace, cursor = v2_int_expr ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        (S.V2_output_pays_lovelace_at_least
           { context; tx = second; party; lovelace;
             span = v2_span start_token close },
         cursor)
  | "tx", "mintsassetatleast" ->
      let* symbol, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      let* token, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      (* M-P: the bound is an Integer slot — the multiplicative level
         parses here. *)
      let* bound, cursor = v2_int_expr ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        (S.V2_mints_asset_at_least
           { context; tx = second; symbol; token; bound;
             span = v2_span start_token close },
         cursor)
  (* R4MV: the exact-quantity mint read — the equality twin of
     MintsAssetAtLeast; the quantity is an Integer slot (any sign: a
     negative quantity is a burn). *)
  | "tx", "mintsassetexactly" ->
      let* symbol, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      let* token, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      let* quantity, cursor = v2_int_expr ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        (S.V2_mints_asset_exactly
           { context; tx = second; symbol; token; quantity;
             span = v2_span start_token close },
         cursor)
  | "tx", "spendsassetatleast" ->
      let* symbol, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      let* token, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      (* M-P: the bound is an Integer slot — the multiplicative level
         parses here. *)
      let* bound, cursor = v2_int_expr ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        (S.V2_spends_asset_at_least
           { context; tx = second; symbol; token; bound;
             span = v2_span start_token close },
         cursor)
  (* XR lane (gap-closure 2026-10-03): the withdrawals view — presence and
     lovelace-quantity probes over TxInfo's withdrawals map, keyed by the
     stake-credential bytes operand (a declared credential, a quoted hex
     literal, or the context-derived [Ctx.RewardCred] read). *)
  | "tx", "withdrawsfrom" ->
      let* cred, cursor = v2_atom ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        (S.V2_withdraws_from
           { context; tx = second; cred; span = v2_span start_token close },
         cursor)
  | "tx", "withdrawsatleast" ->
      let* cred, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      let* minimum, cursor = v2_int_expr ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        (S.V2_withdraws_at_least
           { context; tx = second; cred; minimum;
             span = v2_span start_token close },
         cursor)
  | _, _ ->
      Error (v2_error ~code:"PASC-P5-E010" third.S.span
               "unknown canonical Context requirement")

let v2_path3 ~filename cursor ~a ~b ~c =
  let* first, cursor = v2_take_ident ~filename ~what:a cursor in
  let* _, cursor = v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor in
  let* second, cursor = v2_take_ident ~filename ~what:b cursor in
  let* _, cursor = v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor in
  let* third, cursor = v2_take_ident ~filename ~what:c cursor in
  let check expected ident =
    if String.equal (String.lowercase_ascii ident.S.spelling) expected then Ok ()
    else Error (v2_error ~code:"PASC-P5-E010" ident.S.span
                  (Printf.sprintf "expected %s in canonical path" expected))
  in
  let* () = check b second in
  let* () = check c third in
  Ok ((first, second, third), cursor)

let v2_requirement ~filename cursor start_token =
  let* first, cursor = v2_take_ident ~filename ~what:"a requirement name" cursor in
  (* I-P lane (gap-closure 2026-10-03): [Ctx.OwnHashIs(expected)] —
     own-credential equality, parsed as a two-component dotted form so any
     context binding spelling works (the context binding itself is
     validated at resolve time). Checked before the three-component
     context-path dispatch, which [Context.OwnHashIs] would otherwise
     enter and mis-parse. *)
  (* XR lane (gap-closure 2026-10-03): the same two-component family gains
     [Ctx.RewardCredIs(expected)] and the no-operand
     [Ctx.RewardCredIsPubKey()] — the rewarding boundary. *)
  let dotted_head = function
    | { token = Parser.DOT; _ } ::
      { token = Parser.IDENT spelling; _ } :: _ ->
        String.lowercase_ascii spelling
    | _ -> ""
  in
  let two_component_member = dotted_head cursor in
  if String.equal two_component_member "ownhashis" then
    let* _, cursor =
      v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor
    in
    let* _member, cursor =
      v2_take_ident ~filename ~what:"OwnHashIs" cursor
    in
    let* _, cursor =
      v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor
    in
    let* expected, cursor = v2_atom ~filename cursor in
    let* close, cursor =
      v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor
    in
    Ok
      ( S.V2_own_hash_is
          { context = first; expected; span = v2_span start_token close },
        cursor )
  else if String.equal two_component_member "rewardcredis" then
    let* _, cursor =
      v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor
    in
    let* _member, cursor =
      v2_take_ident ~filename ~what:"RewardCredIs" cursor
    in
    let* _, cursor =
      v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor
    in
    let* expected, cursor = v2_atom ~filename cursor in
    let* close, cursor =
      v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor
    in
    Ok
      ( S.V2_reward_cred_is
          { context = first; expected; span = v2_span start_token close },
        cursor )
  else if String.equal two_component_member "rewardcredispubkey" then
    let* _, cursor =
      v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor
    in
    let* _member, cursor =
      v2_take_ident ~filename ~what:"RewardCredIsPubKey" cursor
    in
    (* The evidenced no-operand method spelling ([MintsExactlyOne()]):
       empty parens are part of the form. *)
    let* _, cursor =
      v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor
    in
    let* close, cursor =
      v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor
    in
    Ok
      ( S.V2_reward_cred_is_pub_key
          { context = first; span = v2_span start_token close },
        cursor )
  (* XP lane (residual-closure R3 wave 2, 2026-10-08): the governance
     boundaries — CERTIFYING / VOTING / PROPOSING policy legs, parsed as
     two-component dotted forms so any context binding spelling works
     (the context binding itself is validated at resolve time). Kind legs
     take one identifier naming the ledger constructor (membership is
     checked at resolve time against the fixed ledger spelling tables, so
     an unknown name is a located refusal, not a silent parse); the key
     legs take an ordinary bytes atom; the deposit bound is an Integer
     slot (the multiplicative level parses here). *)
  else if String.equal two_component_member "certkindis" then
    let* _, cursor =
      v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor
    in
    let* _member, cursor =
      v2_take_ident ~filename ~what:"CertKindIs" cursor
    in
    let* _, cursor =
      v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor
    in
    let* kind, cursor =
      v2_take_ident ~filename
        ~what:
          "a certificate kind (the sanctioned spellings are RegStaking, \
           UnRegStaking, DelegStaking, RegDeleg, RegDRep, UpdateDRep, \
           UnRegDRep, PoolRegister, PoolRetire, AuthHotCommittee, \
           ResignCommittee)"
        cursor
    in
    let* close, cursor =
      v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor
    in
    Ok
      ( S.V2_cert_kind_is
          { context = first; kind; span = v2_span start_token close },
        cursor )
  else if String.equal two_component_member "certcredis" then
    let* _, cursor =
      v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor
    in
    let* _member, cursor =
      v2_take_ident ~filename ~what:"CertCredIs" cursor
    in
    let* _, cursor =
      v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor
    in
    let* expected, cursor = v2_atom ~filename cursor in
    let* close, cursor =
      v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor
    in
    Ok
      ( S.V2_cert_cred_is
          { context = first; expected; span = v2_span start_token close },
        cursor )
  else if String.equal two_component_member "voterkindis" then
    let* _, cursor =
      v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor
    in
    let* _member, cursor =
      v2_take_ident ~filename ~what:"VoterKindIs" cursor
    in
    let* _, cursor =
      v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor
    in
    let* kind, cursor =
      v2_take_ident ~filename
        ~what:
          "a voter kind (the sanctioned spellings are Committee, DRep, \
           StakePool)"
        cursor
    in
    let* close, cursor =
      v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor
    in
    Ok
      ( S.V2_voter_kind_is
          { context = first; kind; span = v2_span start_token close },
        cursor )
  else if String.equal two_component_member "votercredis" then
    let* _, cursor =
      v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor
    in
    let* _member, cursor =
      v2_take_ident ~filename ~what:"VoterCredIs" cursor
    in
    let* _, cursor =
      v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor
    in
    let* expected, cursor = v2_atom ~filename cursor in
    let* close, cursor =
      v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor
    in
    Ok
      ( S.V2_voter_cred_is
          { context = first; expected; span = v2_span start_token close },
        cursor )
  else if String.equal two_component_member "proposalactionis" then
    let* _, cursor =
      v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor
    in
    let* _member, cursor =
      v2_take_ident ~filename ~what:"ProposalActionIs" cursor
    in
    let* _, cursor =
      v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor
    in
    let* kind, cursor =
      v2_take_ident ~filename
        ~what:
          "a governance action kind (the sanctioned spellings are \
           ParameterChange, HardForkInitiation, TreasuryWithdrawals, \
           NoConfidence, UpdateCommittee, NewConstitution, InfoAction)"
        cursor
    in
    let* close, cursor =
      v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor
    in
    Ok
      ( S.V2_proposal_action_is
          { context = first; kind; span = v2_span start_token close },
        cursor )
  else if String.equal two_component_member "proposaldepositatleast" then
    let* _, cursor =
      v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor
    in
    let* _member, cursor =
      v2_take_ident ~filename ~what:"ProposalDepositAtLeast" cursor
    in
    let* _, cursor =
      v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor
    in
    let* minimum, cursor = v2_int_expr ~filename cursor in
    let* close, cursor =
      v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor
    in
    Ok
      ( S.V2_proposal_deposit_at_least
          { context = first; minimum; span = v2_span start_token close },
        cursor )
  else
  let lower = String.lowercase_ascii first.S.spelling in
  match lower with
  | "countunique" ->
      let* _, cursor = v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor in
      let* (context, tx, signatories), cursor = v2_path3 ~filename cursor ~a:"context" ~b:"tx" ~c:"signatories" in
      (* `bounded N` is an author cap. Omitting it reads the whole list. *)
      let* marker, cursor = v2_take_ident ~filename ~what:"bounded or in" cursor in
      let marker_spelling = String.lowercase_ascii marker.S.spelling in
      let* runtime_bound, runtime_bound_span, cursor =
        if String.equal marker_spelling "bounded" then
          let* n, n_span, cursor = v2_signed_integer ~filename cursor in
          let* in_name, cursor = v2_take_ident ~filename ~what:"in" cursor in
          if not (String.equal (String.lowercase_ascii in_name.S.spelling) "in") then
            Error (v2_error ~code:"PASC-P5-E010" in_name.S.span "expected 'in' before the configured set")
          else Ok (Some n, Some n_span, cursor)
        else if String.equal marker_spelling "in" then Ok (None, None, cursor)
        else
          Error
            (v2_error ~code:"PASC-P5-E010" marker.S.span
               "expected bounded or in before the configured set")
      in
      let* set_name, cursor = v2_take_ident ~filename ~what:"a configured set name" cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      let* _, cursor = v2_take ~filename ~what:"'>='" (fun t -> t.token = Parser.GE_OP) cursor in
      let* threshold, threshold_span, cursor = v2_signed_integer ~filename cursor in
      Ok (S.V2_unique_count_at_least
            { context; tx; signatories; runtime_bound; runtime_bound_span;
              set_name; threshold; threshold_span;
              span = v2_span start_token close }, cursor)
  | "context" -> v2_context_requirement ~filename first cursor start_token
  | _ -> Error (v2_error ~code:"PASC-P5-E010" first.S.span (Printf.sprintf "unknown v2 requirement %S" first.S.spelling))

let v2_parse_set ~filename cursor type_token =
  let* name, cursor = v2_take_ident ~filename ~what:"a set type name" cursor in
  let* _, cursor = v2_take ~filename ~what:"'='" (fun t -> t.token = Parser.EQ) cursor in
  let* set_word, cursor = v2_take_ident ~filename ~what:"set" cursor in
  if not (String.equal (String.lowercase_ascii set_word.S.spelling) "set") then
    Error (v2_error ~code:"PASC-P5-E010" set_word.S.span "expected set type")
  else
    let* _, cursor = v2_take ~filename ~what:"'of'" (fun t -> t.token = Parser.OF) cursor in
    let* element, cursor = v2_type_ref ~filename cursor in
    let* max_word, cursor = v2_take_ident ~filename ~what:"max" cursor in
    if not (String.equal (String.lowercase_ascii max_word.S.spelling) "max") then
      Error (v2_error ~code:"PASC-P5-E010" max_word.S.span "expected set capacity")
    else
      let* capacity, capacity_span, cursor = v2_signed_integer ~filename cursor in
      let* semi, cursor = v2_take ~filename ~what:"';'" (fun t -> t.token = Parser.SEMI) cursor in
      Ok ({ S.name; element; capacity; capacity_span;
            span = v2_span type_token semi }, cursor)

let v2_parse_action ~filename cursor type_token =
  let* name, cursor = v2_take_ident ~filename ~what:"an action type name" cursor in
  let* _, cursor = v2_take ~filename ~what:"'='" (fun t -> t.token = Parser.EQ) cursor in
  let* _, cursor = v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor in
  let rec constructors acc cursor =
    let* constructor, cursor = v2_take_ident ~filename ~what:"an action constructor" cursor in
    match cursor with
    | { token = Parser.COMMA; _ } :: rest -> constructors (constructor :: acc) rest
    | _ -> Ok (List.rev (constructor :: acc), cursor)
  in
  let* constructors, cursor = constructors [] cursor in
  let* _, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
  let* semi, cursor = v2_take ~filename ~what:"';'" (fun t -> t.token = Parser.SEMI) cursor in
  Ok ({ S.name; constructors; span = v2_span type_token semi }, cursor)

let v2_parse_record ~filename cursor type_token =
  let* name, cursor = v2_take_ident ~filename ~what:"a record type name" cursor in
  let* _, cursor =
    v2_take ~filename ~what:"record" (fun t -> t.token = Parser.RECORD) cursor
  in
  let rec fields acc cursor =
    match cursor with
    | { token = Parser.END_KW; _ } :: rest -> Ok (List.rev acc, rest)
    | [] ->
        Error
          (v2_error ~code:"PASC-P5-E010" name.S.span
             "expected record fields or 'end' before end of input")
    | _ ->
        let* field_name, cursor =
          v2_take_ident ~filename ~what:"a record field name" cursor
        in
        let* _, cursor =
          v2_take ~filename ~what:"':'" (fun t -> t.token = Parser.COLON) cursor
        in
        let* typ, cursor = v2_type_ref ~filename cursor in
        let* semi, cursor =
          v2_take ~filename ~what:"';'" (fun t -> t.token = Parser.SEMI) cursor
        in
        let field =
          { S.field_name;
            typ;
            span =
              { S.filename = field_name.S.span.filename;
                start_pos = field_name.S.span.start_pos;
                end_pos = semi.span.end_pos } }
        in
        fields (field :: acc) cursor
  in
  let* fields, cursor = fields [] cursor in
  let* semi, cursor =
    v2_take ~filename ~what:"';'" (fun t -> t.token = Parser.SEMI) cursor
  in
  if fields = [] then
    Error
      (v2_error ~code:"PASC-P5-E010" name.S.span
         "record type requires at least one field")
  else Ok ({ S.name; fields; span = v2_span type_token semi }, cursor)

let v2_type_decl ~filename cursor type_token =
  match cursor with
  | { token = Parser.IDENT _; _ } ::
    { token = Parser.EQ; _ } ::
    { token = Parser.LPAREN; _ } :: _ ->
      let* action, cursor = v2_parse_action ~filename cursor type_token in
      Ok (`Action action, cursor)
  | { token = Parser.IDENT _; _ } ::
    { token = Parser.RECORD; _ } :: _ ->
      let* record, cursor = v2_parse_record ~filename cursor type_token in
      Ok (`Record record, cursor)
  | _ ->
      let* set, cursor = v2_parse_set ~filename cursor type_token in
      Ok (`Set set, cursor)

let type_ref_display = function
  | S.Scalar s -> (
      match s with
      | S.Integer -> "Integer"
      | S.Boolean -> "Boolean"
      | S.PaymentKeyHash -> "PaymentKeyHash"
      | S.Lovelace -> "Lovelace"
      | S.PosixTime -> "PosixTime"
      | S.ScriptContext -> "ScriptContext")
  | S.Named n -> n.S.spelling

let is_declared_set_type ~(declared_sets : S.v2_set_decl list) = function
  | S.Named name ->
      let key = String.lowercase_ascii name.S.spelling in
      List.exists
        (fun (decl : S.v2_set_decl) ->
          String.equal (String.lowercase_ascii decl.S.name.S.spelling) key)
        declared_sets
  | _ -> false

(** After all headers are collected, Named set constants must name a member of
    the complete [program.sets] table (forward declarations allowed). Action /
    unknown Named types refuse here so [of_v2_string] never returns Ok. *)
let validate_named_consts_against_final_sets ~sets
    (constants : S.v2_const_decl list) =
  let rec loop = function
    | [] -> Ok ()
    | (constant : S.v2_const_decl) :: rest -> (
        match constant.S.typ with
        | S.Named name when not (is_declared_set_type ~declared_sets:sets constant.S.typ)
          ->
            Error
              (v2_error ~code:"PASC-P5-E004" name.S.span
                 (Printf.sprintf
                    "constant type %s is not PaymentKeyHash or a declared \
                     bounded set"
                    name.S.spelling))
        | S.Named _
        | S.Scalar S.PaymentKeyHash
        | S.Scalar S.Integer
        | S.Scalar S.PosixTime
        | S.Scalar S.Lovelace ->
            loop rest
        | S.Scalar _ ->
            Error
              (v2_error ~code:"PASC-P5-E004" constant.S.span
                 (Printf.sprintf
                    "constant type %s is not PaymentKeyHash or a declared \
                     bounded set"
                    (type_ref_display constant.S.typ))))
  in
  loop constants

let v2_parse_const ~filename cursor const_token =
  let* name, cursor = v2_take_ident ~filename ~what:"a constant name" cursor in
  let* _, cursor = v2_take ~filename ~what:"':'" (fun t -> t.token = Parser.COLON) cursor in
  let* typ, cursor = v2_type_ref ~filename cursor in
  let* _, cursor = v2_take ~filename ~what:"'='" (fun t -> t.token = Parser.EQ) cursor in
  match typ with
  | S.Scalar S.PaymentKeyHash -> (
      let* value, cursor = v2_atom ~filename cursor in
      match value with
      | S.String_literal _ ->
          let* semi, cursor =
            v2_take ~filename ~what:"';'" (fun t -> t.token = Parser.SEMI)
              cursor
          in
          Ok
            ( { S.name; typ; elements = [ value ];
                span = v2_span const_token semi },
              None,
              cursor )
      | _ ->
          Error
            (v2_error ~code:"PASC-P5-E005" (S.span_of_expr value)
               "PaymentKeyHash constant requires a quoted 56-hex literal"))
  | S.Scalar (S.Integer | S.PosixTime | S.Lovelace) -> (
      let* value, cursor = v2_atom ~filename cursor in
      match value with
      | S.Integer_literal _ ->
          let* semi, cursor =
            v2_take ~filename ~what:"';'" (fun t -> t.token = Parser.SEMI)
              cursor
          in
          Ok
            ( { S.name; typ; elements = [ value ];
                span = v2_span const_token semi },
              None,
              cursor )
      | _ ->
          Error
            (v2_error ~code:"PASC-P5-E005" (S.span_of_expr value)
               "Integer, PosixTime, or Lovelace constant requires an integer \
                literal"))
  | S.Named _ ->
        (* Provisional set(...) parse; membership is checked against the
           complete final [program.sets] after headers finish. *)
        let* set_token, cursor =
          v2_take ~filename ~what:"set"
            (fun t ->
              match t.token with
              | Parser.IDENT _ -> true
              | _ -> false)
            cursor
        in
        let* set_word = v2_ident_from_token set_token in
      if not (String.equal (String.lowercase_ascii set_word.S.spelling) "set")
      then
        Error (v2_error ~code:"PASC-P5-E010" set_word.S.span "expected set initializer")
      else
        let* _, cursor =
          v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor
        in
        let rec elements acc cursor =
          match cursor with
          | { token = Parser.RPAREN; _ } :: _ -> Ok (List.rev acc, cursor)
          | _ ->
              let* element, cursor = v2_atom ~filename cursor in
              match cursor with
              | { token = Parser.COMMA; _ } :: rest ->
                  elements (element :: acc) rest
              | _ -> Ok (List.rev (element :: acc), cursor)
        in
        let* elements, cursor = elements [] cursor in
        let* rparen, cursor =
          v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor
        in
        let* semi, cursor =
          v2_take ~filename ~what:"';'" (fun t -> t.token = Parser.SEMI) cursor
        in
        let set_expr_span = v2_span set_token rparen in
        Ok
          ( { S.name; typ; elements;
              span = v2_span const_token semi },
            Some set_expr_span,
            cursor )
  | S.Scalar _ -> (
      match cursor with
      | token :: _ ->
          Error
            (v2_error ~code:"PASC-P5-E004" token.span
               (Printf.sprintf
                  "constant type %s is not PaymentKeyHash or a declared bounded set"
                  (type_ref_display typ)))
      | [] ->
          Error
            (v2_error ~code:"PASC-P5-E004" (v2_eof_span ~filename)
               "constant type is not PaymentKeyHash or a declared bounded set"))

let v2_case_projection ~filename cursor =
  match cursor with
  | { token = Parser.REDEEMER; span } :: rest ->
      Ok ({ S.spelling = "Redeemer"; span }, rest)
  | token :: _ ->
      let* projection = v2_ident token in
      Ok (projection, List.tl cursor)
  | [] -> Error (v2_error ~code:"PASC-P5-E010" (v2_eof_span ~filename) "expected a case projection")

let rec v2_statement ~filename ~action_type cursor =
  match cursor with
  | { token = Parser.ACCEPT; span } :: rest ->
      let rest = match rest with { token = Parser.SEMI; _ } :: tail -> tail | _ -> rest in
      Ok (S.V2_accept span, rest)
  | ({ token = Parser.REQUIRE; _ } as start) :: rest ->
      let* requirement, rest = v2_requirement ~filename rest start in
      let* semi, rest = v2_take ~filename ~what:"';'" (fun t -> t.token = Parser.SEMI) rest in
      Ok (S.V2_require { requirement; span = v2_span start semi }, rest)
  | ({ token = Parser.CASE; span = case_start } as case_token) :: rest ->
      let* context, rest = v2_take_ident ~filename ~what:"a case context" rest in
      let* _, rest = v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) rest in
      let* projection, rest = v2_case_projection ~filename rest in
      let* _, rest = v2_take ~filename ~what:"of" (fun t -> t.token = Parser.OF) rest in
      let scrutinee =
        S.Context_redeemer
          { context; projection; action_type;
            span = { S.filename = case_start.filename;
                     start_pos = case_start.start_pos;
                     end_pos = projection.span.end_pos } }
      in
      let rec arms acc cursor =
        match cursor with
        | { token = Parser.END_KW; span = case_end } :: rest ->
            Ok (List.rev acc, case_end, rest)
        | { token = Parser.ELSE; span } :: _
        | { token = Parser.OTHERWISE; span } :: _ ->
            Error
              (v2_error ~code:"PASC-P5-E020" span
                 "extra default case arm is not permitted")
        | _ ->
            let* label, cursor = v2_take_ident ~filename ~what:"a case constructor" cursor in
            let* _, cursor = v2_take ~filename ~what:"':'" (fun t -> t.token = Parser.COLON) cursor in
            let* _, cursor = v2_take ~filename ~what:"branch begin" (fun t -> t.token = Parser.BEGIN_KW) cursor in
            let rec branch_body body cursor =
              match cursor with
              | { token = Parser.END_KW; span = end_span } :: rest ->
                  Ok (List.rev body, end_span, rest)
              | _ ->
                  let* statement, cursor = v2_statement ~filename ~action_type cursor in
                  branch_body (statement :: body) cursor
            in
            let* body, end_span, cursor = branch_body [] cursor in
            let arm =
              { S.label; body;
                span = { S.filename = label.span.filename;
                         start_pos = label.span.start_pos;
                         end_pos = end_span.end_pos } }
            in
            (match cursor with
             | ({ token = Parser.SEMI; span } :: rest) ->
                 (match rest with
                  | { token = Parser.END_KW; _ } :: _ ->
                      Error
                        (v2_error ~code:"PASC-P5-E010" span
                           "trailing case-arm separator is not permitted")
                  | _ -> arms (arm :: acc) rest)
             | ({ token = Parser.END_KW; _ } :: _) -> arms (arm :: acc) cursor
             | token :: _ ->
                 Error
                   (v2_error ~code:"PASC-P5-E010" token.span
                      "expected ';' between adjacent case arms")
             | [] ->
                 Error
                   (v2_error ~code:"PASC-P5-E010" (v2_eof_span ~filename)
                      "expected ';' or case end before end of input"))
      in
      let* arms, case_end, cursor = arms [] rest in
      Ok (S.V2_case { scrutinee; arms; default = [];
                      span = v2_span case_token { token = Parser.END_KW; span = case_end } }, cursor)
  | ({ token = Parser.CALL; _ } as start) :: rest ->
      let* name, rest = v2_take_ident ~filename ~what:"a function name" rest in
      (match rest with
       | { token = Parser.LPAREN; span } :: _ ->
           Error
             (v2_error ~code:"PASC-P5-E010" span
                "call does not take arguments")
       | _ ->
           let rest =
             match rest with
             | { token = Parser.SEMI; _ } :: tail -> tail
             | _ -> rest
           in
           Ok
             ( S.V2_call
                 { name;
                   span =
                     { S.filename = start.span.filename;
                       start_pos = start.span.start_pos;
                       end_pos = name.S.span.end_pos } },
               rest ))
  | token :: _ -> Error (v2_error ~code:"PASC-P5-E012" token.span "wrong canonical v2 statement shape")
  | [] -> Error (v2_error ~code:"PASC-P5-E012" (v2_eof_span ~filename) "expected a statement before end of input")

let v2_parse_function ~filename ~action_type cursor fun_token =
  let* name, cursor = v2_take_ident ~filename ~what:"a function name" cursor in
  let* () =
    match cursor with
    | { token = Parser.LPAREN; span } :: _ ->
        Error
          (v2_error ~code:"PASC-P5-E010" span
             "non-recursive require-block helpers do not take parameters")
    | _ -> Ok ()
  in
  let cursor =
    match cursor with
    | { token = Parser.SEMI; _ } :: rest -> rest
    | _ -> cursor
  in
  let* _, cursor =
    v2_take ~filename ~what:"function begin" (fun t -> t.token = Parser.BEGIN_KW)
      cursor
  in
  let rec function_body acc cursor =
    match cursor with
    | { token = Parser.END_FUNCTION; span } :: rest ->
        Ok (List.rev acc, span, rest)
    | _ ->
        let* statement, cursor = v2_statement ~filename ~action_type cursor in
        function_body (statement :: acc) cursor
  in
  let* body, end_span, cursor = function_body [] cursor in
  let cursor =
    match cursor with
    | { token = Parser.SEMI; _ } :: rest -> rest
    | _ -> cursor
  in
  Ok
    ( { S.name; body;
        span = v2_span fun_token { token = Parser.END_FUNCTION; span = end_span } },
      cursor )

type v2_bridged = {
  program : S.v2_program;
  (** Exact [set(...)] expression spans keyed by constant declaration name. *)
  set_expr_spans : (string * S.span) list;
}

let of_v2_bridged ?(filename = "<input>") source =
  match Nongoal.detect ~filename source with
  | Some hit ->
      Error
        (Diagnostics
           [
             {
               S.code = hit.code;
               primary = hit.span;
               message = hit.message;
               related = None;
             };
           ])
  | None ->
  try
    let tokens = v2_tokenize ~filename source in
    let* program_token, cursor = v2_take ~filename ~what:"program" (fun t -> t.token = Parser.PROGRAM) tokens in
    let* name, cursor = v2_take_ident ~filename ~what:"a program name" cursor in
    let* _, cursor = v2_take ~filename ~what:"';'" (fun t -> t.token = Parser.SEMI) cursor in
    let* _, cursor = v2_take ~filename ~what:"params" (fun t -> t.token = Parser.PARAMS) cursor in
    let* context, cursor = v2_take_ident ~filename ~what:"a context parameter" cursor in
    let parameter = { S.name = context; typ = S.Scalar S.ScriptContext; span = context.span } in
    let purpose_of_token = function
      | Parser.SPENDING -> Some Cabol_kernel.Script_context.Spending
      | Parser.MINTING -> Some Cabol_kernel.Script_context.Minting
      | Parser.REWARDING -> Some Cabol_kernel.Script_context.Rewarding
      | Parser.CERTIFYING -> Some Cabol_kernel.Script_context.Certifying
      | Parser.VOTING -> Some Cabol_kernel.Script_context.Voting
      | Parser.PROPOSING -> Some Cabol_kernel.Script_context.Proposing
      | Parser.IDENT id -> Cabol_kernel.Script_context.purpose_of_string id
      | _ -> None
    in
    let purpose_expected =
      "purpose must be spending, minting, rewarding, certifying, voting, or proposing"
    in
    let parse_purpose cursor =
      match cursor with
      | { token = Parser.SEMI; _ } :: rest -> Ok (None, rest)
      | { token = Parser.PURPOSE; span } :: rest -> (
          match rest with
          | token :: after_purpose -> (
              match purpose_of_token token.token with
              | Some purpose -> Ok (Some purpose, after_purpose)
              | None -> Error (v2_error ~code:"PASC-P5-E010" token.span purpose_expected))
          | [] -> Error (v2_error ~code:"PASC-P5-E010" span purpose_expected))
      | _ -> Ok (None, cursor)
    in
    let* purpose, cursor = parse_purpose cursor in
    let cursor =
      match cursor with
      | { token = Parser.SEMI; _ } :: rest -> rest
      | _ -> cursor
    in
    let rec headers sets constants set_expr_spans actions records functions cursor =
      match cursor with
      | { token = Parser.TYPE; span } :: rest ->
          let* declaration, cursor = v2_type_decl ~filename rest { token = Parser.TYPE; span } in
          (match declaration with
           | `Set set ->
               headers (set :: sets) constants set_expr_spans actions records functions cursor
           | `Action action ->
               headers sets constants set_expr_spans (action :: actions) records functions cursor
           | `Record record ->
               headers sets constants set_expr_spans actions (record :: records) functions cursor)
      | { token = Parser.CONST; span } :: rest ->
          let* constant, set_expr_span, cursor =
            v2_parse_const ~filename rest { token = Parser.CONST; span }
          in
          let set_expr_spans =
            match set_expr_span with
            | Some span -> (constant.S.name.S.spelling, span) :: set_expr_spans
            | None -> set_expr_spans
          in
          headers sets (constant :: constants) set_expr_spans actions records functions cursor
      | { token = Parser.FUNCTION; span } :: rest ->
          let action_type =
            match List.rev actions with
            | [ action ] -> action.S.name
            | [] -> { S.spelling = "<unknown-action>"; span = name.span }
            | _ -> { S.spelling = "<ambiguous-action>"; span = name.span }
          in
          let* fn, cursor =
            v2_parse_function ~filename ~action_type rest
              { token = Parser.FUNCTION; span }
          in
          headers sets constants set_expr_spans actions records (fn :: functions)
            cursor
      | { token = Parser.BEGIN_KW; _ } :: rest ->
          Ok
            ( List.rev sets,
              List.rev constants,
              List.rev set_expr_spans,
              List.rev actions,
              List.rev records,
              List.rev functions,
              rest )
      | token :: _ -> Error (v2_error ~code:"PASC-P5-E010" token.span "expected type/const/function declarations or begin")
      | [] -> Error (v2_error ~code:"PASC-P5-E010" name.span "expected begin before end of input")
    in
    let* sets, constants, set_expr_spans, actions, records, functions, cursor =
      headers [] [] [] [] [] [] cursor
    in
    let* () = validate_named_consts_against_final_sets ~sets constants in
    let action_type =
      match actions with
      | [ action ] -> action.S.name
      | [] -> { S.spelling = "<unknown-action>"; span = name.span }
      | _ -> { S.spelling = "<ambiguous-action>"; span = name.span }
    in
    let rec body acc cursor =
      match cursor with
      | { token = Parser.END_KW; span } :: rest -> Ok (List.rev acc, span, rest)
      | _ ->
          let* statement, rest = v2_statement ~filename ~action_type cursor in
          body (statement :: acc) rest
    in
    let* body, _end_span, cursor = body [] cursor in
    let* dot, cursor = v2_take ~filename ~what:"'.'" (fun t -> t.token = Parser.DOT) cursor in
    let* _, cursor = v2_take ~filename ~what:"end of input" (fun t -> t.token = Parser.EOF) cursor in
    match cursor with
    | [] ->
        Ok
          {
            program =
              {
                S.name;
                parameters = [ parameter ];
                purpose;
                sets;
                constants;
                actions;
                records;
                functions;
                body;
                span = v2_span program_token dot;
              };
            set_expr_spans;
          }
    | token :: _ -> Error (v2_error ~code:"PASC-P5-E010" token.span "trailing or unreachable syntax")
  with
  | Lexer.Error (message, lex_position) ->
      let pos = v2_position lex_position in
      Error (v2_error ~code:"PASC-P5-E010"
               { S.filename = filename; start_pos = pos; end_pos = pos } message)
  | Failure message | Invalid_argument message ->
      (* M28: an escaping internal fault is a compiler bug, not a parse
         error. It keeps its exception message under a distinct internal
         code instead of being laundered into [PASC-P5-E010] pinned at
         EOF, which misreported the fault as a syntax error at the end
         of the user's program. The span stays the end-of-input marker
         because the exception carries no location — the distinct code,
         not a fabricated span, is what keeps the diagnostic honest. *)
      Error
        (v2_error ~code:internal_error_code
           (v2_eof_span ~filename)
           message)

let of_v2_string ?(filename = "<input>") source =
  match of_v2_bridged ~filename source with
  | Ok { program; _ } -> Ok program
  | Error error -> Error error

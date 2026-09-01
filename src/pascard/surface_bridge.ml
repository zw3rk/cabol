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

let error_to_string = function
  | Parse_error { filename; message } -> Printf.sprintf "%s: %s" filename message
  | Diagnostics diagnostics ->
      String.concat "; " (List.map S.diagnostic_to_string diagnostics)

let v2_error ?(code = "PASC-P5-E010") span message =
  Diagnostics [ { S.code; primary = span; message; related = None } ]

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
          let* field = v2_ident field_token in
          if String.equal (String.lowercase_ascii ident.S.spelling) "datum" then
            Ok
              ( S.Datum_field_ref
                  { record = ident; field;
                    span =
                      { S.filename = ident.S.span.filename;
                        start_pos = ident.S.span.start_pos;
                        end_pos = field.S.span.end_pos } },
                rest2 )
          else
            Error
              (v2_error ~code:"PASC-P5-E010" field.S.span
                 "only Datum.<field> references are supported here")
      | _ ->
          Ok
            ( S.Payment_key_hash_literal
                { value = ident.S.spelling; span = ident.S.span },
              rest ))
  | [] -> Error (v2_error ~code:"PASC-P5-E010" (v2_eof_span ~filename) "expected an expression")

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
  let* _, cursor = v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor in
  match String.lowercase_ascii second.S.spelling, String.lowercase_ascii third.S.spelling with
  | "tx", "signedby" ->
      let* signer, cursor = v2_atom ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok (S.V2_signed_by { context; tx = second; signer;
                           span = v2_span start_token close }, cursor)
  | "validity", "startsatorafter" ->
      let* deadline, cursor = v2_atom ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      deadline_requirement context second start_token close cursor deadline
  | "validity", "startsafter" ->
      let* deadline, cursor = v2_atom ~filename cursor in
      let* close, cursor = v2_take ~filename ~what:"')'" (fun t -> t.token = Parser.RPAREN) cursor in
      Ok
        ( S.V2_validity_starts_after
            { context; validity = second; deadline;
              span = v2_span start_token close },
          cursor )
  | "tx", "valuepaidtoatleast" ->
      let* beneficiary, cursor = v2_atom ~filename cursor in
      let* _, cursor = v2_take ~filename ~what:"','" (fun t -> t.token = Parser.COMMA) cursor in
      let* amount, cursor = v2_atom ~filename cursor in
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
  let lower = String.lowercase_ascii first.S.spelling in
  match lower with
  | "countunique" ->
      let* _, cursor = v2_take ~filename ~what:"'('" (fun t -> t.token = Parser.LPAREN) cursor in
      let* (context, tx, signatories), cursor = v2_path3 ~filename cursor ~a:"context" ~b:"tx" ~c:"signatories" in
      let* bounded, cursor = v2_take_ident ~filename ~what:"bounded" cursor in
      if not (String.equal (String.lowercase_ascii bounded.S.spelling) "bounded") then
        Error (v2_error ~code:"PASC-P5-E010" bounded.S.span "expected bounded runtime signatory clause")
      else
        let* runtime_bound, runtime_bound_span, cursor = v2_signed_integer ~filename cursor in
        let* in_name, cursor = v2_take_ident ~filename ~what:"in" cursor in
        if not (String.equal (String.lowercase_ascii in_name.S.spelling) "in") then
          Error (v2_error ~code:"PASC-P5-E010" in_name.S.span "expected 'in' before the configured set")
        else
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

let v2_type_decl ~filename cursor type_token =
  match cursor with
  | { token = Parser.IDENT _; _ } ::
    { token = Parser.EQ; _ } ::
    { token = Parser.LPAREN; _ } :: _ ->
      let* action, cursor = v2_parse_action ~filename cursor type_token in
      Ok (`Action action, cursor)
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
        | S.Named _ | S.Scalar S.PaymentKeyHash -> loop rest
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
  | token :: _ -> Error (v2_error ~code:"PASC-P5-E012" token.span "wrong canonical v2 statement shape")
  | [] -> Error (v2_error ~code:"PASC-P5-E012" (v2_eof_span ~filename) "expected a statement before end of input")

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
    let parse_purpose cursor =
      match cursor with
      | { token = Parser.SEMI; _ } :: rest -> Ok (None, rest)
      | { token = Parser.PURPOSE; span } :: rest -> (
          match rest with
          | { token = Parser.MINTING; _ } :: after_purpose ->
              Ok (Some Cabol_kernel.Script_context.Minting, after_purpose)
          | { token = Parser.SPENDING; _ } :: after_purpose ->
              Ok (Some Cabol_kernel.Script_context.Spending, after_purpose)
          | token :: _ ->
              Error
                (v2_error ~code:"PASC-P5-E010" token.span
                   "purpose must be spending or minting")
          | [] ->
              Error
                (v2_error ~code:"PASC-P5-E010" span
                   "purpose must be spending or minting"))
      | _ -> Ok (None, cursor)
    in
    let* purpose, cursor = parse_purpose cursor in
    let cursor =
      match cursor with
      | { token = Parser.SEMI; _ } :: rest -> rest
      | _ -> cursor
    in
    let rec headers sets constants set_expr_spans actions cursor =
      match cursor with
      | { token = Parser.TYPE; span } :: rest ->
          let* declaration, cursor = v2_type_decl ~filename rest { token = Parser.TYPE; span } in
          (match declaration with
           | `Set set -> headers (set :: sets) constants set_expr_spans actions cursor
           | `Action action -> headers sets constants set_expr_spans (action :: actions) cursor)
      | { token = Parser.CONST; span } :: rest ->
          let* constant, set_expr_span, cursor =
            v2_parse_const ~filename rest { token = Parser.CONST; span }
          in
          let set_expr_spans =
            match set_expr_span with
            | Some span -> (constant.S.name.S.spelling, span) :: set_expr_spans
            | None -> set_expr_spans
          in
          headers sets (constant :: constants) set_expr_spans actions cursor
      | { token = Parser.BEGIN_KW; _ } :: rest ->
          Ok
            ( List.rev sets,
              List.rev constants,
              List.rev set_expr_spans,
              List.rev actions,
              rest )
      | token :: _ -> Error (v2_error ~code:"PASC-P5-E010" token.span "expected type/const declarations or begin")
      | [] -> Error (v2_error ~code:"PASC-P5-E010" name.span "expected begin before end of input")
    in
    let* sets, constants, set_expr_spans, actions, cursor =
      headers [] [] [] [] cursor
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
      Error (v2_error ~code:"PASC-P5-E010" (v2_eof_span ~filename) message)

let of_v2_string ?(filename = "<input>") source =
  match of_v2_bridged ~filename source with
  | Ok { program; _ } -> Ok program
  | Error error -> Error error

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
  Diagnostics [ { S.code; primary = span; message; related = None } ]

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
                   | Error diagnostics -> Error (Diagnostics diagnostics))))
      | Some canonical -> (
          match
            align_tokens ~filename ~source ~program_name:legacy.A.name canonical
          with
          | Error error -> Error error
          | Ok tokens ->
              let surface = surface_program canonical tokens in
              match Surface_resolve.resolve surface with
              | Ok program -> Ok program
              | Error diagnostics -> Error (Diagnostics diagnostics)))

let parse_fc05_recovery ?(filename = "<input>") source =
  match of_string ~filename source with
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
          (Parse_error
             {
               filename;
               message =
                 "legacy Surface_bridge.of_string is retired; only the FC05 \
                  recovery vault remains";
             })

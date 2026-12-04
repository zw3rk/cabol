module PS = Midnight_privacy_syntax
module A = Syntax_ast
module P = Cabol_midnight.Privacy_input
module CI = Cabol_midnight.Checked_input

(* The agreed common diagnostic: every frontend and shared-boundary
   error is carried as Checked_input.diagnostic, converted
   field-for-field with codes and spans preserved exactly. *)
type diagnostic = CI.diagnostic
exception Invalid of diagnostic

(* Source spans for the typed IR are Privacy_input.span values: P.span
   and Checked_input.span are distinct nominal types, so the IR builder
   keeps its own converter and spans are converted to the common
   diagnostic span only at the over-boundary diagnostic edge
   ([fail], the parse-error path, and [common_span] below). *)
let privacy_span filename (span : Syntax.span) : P.span = {
  P.filename = filename;
  line_start = span.start.line;
  col_start = max 0 (span.start.column - 1);
  line_end = span.stop.line;
  col_end = max 0 (span.stop.column - 1);
}

let checked_span filename (span : Syntax.span) : CI.span = {
  CI.filename = filename;
  line_start = span.start.line;
  col_start = max 0 (span.start.column - 1);
  line_end = span.stop.line;
  col_end = max 0 (span.stop.column - 1);
}

let fail filename (span : Syntax.span) code message =
  raise (Invalid { CI.code = code; CI.message = message;
                   CI.span = checked_span filename span })

let common_span (span : P.span) : CI.span = {
  CI.filename = span.P.filename;
  line_start = span.P.line_start;
  col_start = span.P.col_start;
  line_end = span.P.line_end;
  col_end = span.P.col_end;
}

let common_diagnostic (diagnostic : P.diagnostic) : CI.diagnostic = {
  CI.code = diagnostic.P.code;
  CI.message = diagnostic.P.message;
  CI.span = common_span diagnostic.P.span;
}

let normalized s = String.uppercase_ascii s

(* Frontend-resolved types. BYTES64 and MESSAGE64 carry the padded
   message shape (PIC X(64): shorter values zero-right-pad at
   lowering); every other BYTES<n> is exact-width octets. *)
type resolved_type = TBoolean | TBytes of { width : int; padded : bool }

let resolve_type filename (typ : PS.type_name) : resolved_type =
  let spelling = normalized typ.spelling in
  if spelling = "BOOLEAN" then TBoolean
  else if spelling = "MESSAGE64" || spelling = "BYTES64" then
    TBytes { width = 64; padded = true }
  else if String.length spelling > 5
       && String.sub spelling 0 5 = "BYTES" then
    let digits = String.sub spelling 5 (String.length spelling - 5) in
    if digits <> "" && String.length digits <= 9
       && String.for_all (fun ch -> ch >= '0' && ch <= '9') digits then
      let width = int_of_string digits in
      if width >= 1 then TBytes { width; padded = false }
      else fail filename typ.span "ABAS-PRIVACY-TYPE"
        ("Fixed-bytes privacy type needs a positive width: " ^ typ.spelling)
    else fail filename typ.span "ABAS-PRIVACY-TYPE"
      ("Unsupported AdaBasic privacy type " ^ typ.spelling)
  else fail filename typ.span "ABAS-PRIVACY-TYPE"
    ("Unsupported AdaBasic privacy type " ^ typ.spelling
     ^ ". The privacy subset admits BOOLEAN, MESSAGE64 and BYTES<n>; no numeric widening")

let value_type_of = function
  | TBoolean -> P.Boolean
  | TBytes { width; padded } ->
      P.Bytes { width; policy = (if padded then P.Padded else P.Exact) }

(* Frontend-side initializer representation. The boundary initializer
   constructors ([Bool]/[Bytes_lit]) share names with expression
   constructors, so the boundary values are built only inside
   [declare], where the [P.declaration] record pins the expected type. *)
type source_init = Init_bool of bool | Init_bytes of string | Init_absent

(* ZERO-BYTES<n>: exactly n zero bytes. Parsed from the folded
   hyphenated identifier spelling; the width match against the
   declared type is enforced by the caller. *)
let zero_bytes_width spelling =
  let upper = normalized spelling in
  let prefix = "ZERO-BYTES" in
  if String.length upper > String.length prefix
     && String.sub upper 0 (String.length prefix) = prefix then
    let digits = String.sub upper (String.length prefix)
      (String.length upper - String.length prefix) in
    if digits <> "" && String.length digits <= 9
       && String.for_all (fun ch -> ch >= '0' && ch <= '9') digits then
      Some (int_of_string digits)
    else None
  else None

(* Callback enrollment compares resolved IDs: case and
   hyphen/underscore spelling are resolved, so circuits cannot smuggle
   a new ID past the enrolled set with an alternate spelling. The set
   itself comes from the shared boundary, never from source text. *)
let resolve_callback callback =
  String.map (function '_' -> '-' | ch -> Char.uppercase_ascii ch) callback

let callback_enrolled callback =
  List.exists
    (fun enrolled -> resolve_callback enrolled = resolve_callback callback)
    P.enrolled_callbacks

let is_hash_call spelling =
  String.equal (normalized spelling) "PERSISTENT-HASH"

type expr_kind = KBool | KBytes of int | KHash

type scope_entry = {
  id : P.declaration_id;
  resolved : resolved_type;
  storage : P.storage;
  span : Syntax.span;
}

let check_source ~filename ~source =
  match PS.parse ~filename source with
  | Error error ->
      Error [{ CI.code = error.code; CI.message = error.message;
               CI.span = checked_span filename error.span }]
  | Ok program ->
    try
      if normalized program.target.spelling <> "MIDNIGHTZKIRV1" then
        fail filename program.target.span "ABAS-PRIVACY-TARGET"
          ("Unsupported Midnight target " ^ program.target.spelling);
      let next_ordinal = ref 0 in
      let fresh_id () =
        let ordinal = !next_ordinal in
        incr next_ordinal;
        ({ P.frontend = "adabasic"; ordinal } : P.declaration_id)
      in
      let declarations : P.declaration list ref = ref [] in
      (* NB: the boundary initializer type is never named here:
         [P.initializer] does not parse ([initializer] is reserved), so
         [declare] takes the frontend [source_init] and builds the
         boundary value where the [P.declaration] record pins the
         expected type (the shared [Bytes_lit] name would otherwise
         resolve to the expression constructor). *)
      let declare ~storage ~resolved ~initial_value name_span name =
        let id = fresh_id () in
        let span = privacy_span filename name_span in
        let boundary_init = match initial_value with
          | Init_bool value -> P.Bool value
          | Init_bytes text -> P.Bytes_lit text
          | Init_absent -> P.Absent
        in
        let declaration : P.declaration =
          { id; name; value_type = value_type_of resolved; storage;
            initial_value = boundary_init; span }
        in
        declarations := declaration :: !declarations;
        id
      in
      let scope : scope_entry list ref = ref [] in
      let raw_witness : P.declaration_id list ref = ref [] in
      let entry_names : string list ref = ref [] in
      (* Lexical freshness: a name must be distinct within its own
         source scope. LEDGER/CONST cells share contract scope with
         validator names; each entry's ARGUMENT and DIMs share that
         entry's scope over the globals. Repeated entry-local names
         across entries are valid (distinct IDs keep the original
         spelling for the shared native-name rule); same-scope
         collisions are duplicates. *)
      let scope_names scope =
        List.map (fun (entry : scope_entry) ->
          let declaration = List.find (fun (d : P.declaration) -> d.id = entry.id)
            !declarations in
          normalized declaration.name) scope
      in
      let check_fresh_in scope extra filename span name =
        let upper = normalized name in
        if List.mem upper (scope_names scope @ extra) then
          fail filename span "ABAS-PRIVACY-DUPLICATE-NAME"
            ("Duplicate privacy declaration " ^ name
             ^ ": names must be distinct within their scope")
      in
      (* Lexical lookup in the explicitly passed scope: entry DIMs and
         the entry argument resolve only through the threaded scope,
         never through the globals ref, so sibling and cross-entry
         references are unresolved. *)
      let lookup scope name =
        let upper = normalized name in
        List.find_opt (fun (entry : scope_entry) ->
          let declaration = List.find (fun (d : P.declaration) -> d.id = entry.id)
            !declarations in
          normalized declaration.name = upper) scope
      in
      (* Classify a ledger/CONST initializer into a boundary initializer.
         Only Boolean literals, byte strings and width-exact
         ZERO-BYTES<n> are admitted; widths must match the declared
         type here so a mistyped reset is a located frontend error. *)
      let rec classify_initial resolved (expr : A.expr) : source_init =
        match expr.node with
        | A.Boolean value ->
            (match resolved with
             | TBoolean -> Init_bool value
             | TBytes _ -> fail filename expr.span "ABAS-PRIVACY-INITIALIZER"
                 "Boolean initializer for a fixed-bytes declaration")
        | A.String text ->
            (match resolved with
             | TBoolean -> fail filename expr.span "ABAS-PRIVACY-INITIALIZER"
                 "String initializer for a Boolean declaration"
             | TBytes _ -> Init_bytes text)
        | A.Identifier { spelling; _ } ->
            (match zero_bytes_width spelling with
             | Some width ->
                 (match resolved with
                  | TBoolean -> fail filename expr.span "ABAS-PRIVACY-INITIALIZER"
                      "Zero-bytes initializer for a Boolean declaration"
                  | TBytes { width = declared; _ } when declared = width ->
                      Init_bytes (String.make width '\000')
                  | TBytes { width = declared; _ } ->
                      fail filename expr.span "ABAS-PRIVACY-INITIALIZER"
                        (Printf.sprintf
                           "ZERO-BYTES%d initializer for a %d-byte declaration"
                           width declared))
             | None -> fail filename expr.span "ABAS-PRIVACY-INITIALIZER"
                 ("Privacy initializers are TRUE/FALSE, string bytes or \
                   width-exact ZERO-BYTES<n>: " ^ spelling))
        | A.Parenthesized inner -> classify_initial resolved inner
        | _ -> fail filename expr.span "ABAS-PRIVACY-INITIALIZER"
            "Privacy initializers are TRUE/FALSE, string bytes or width-exact ZERO-BYTES<n>"
      in
      (* Elaborate an expression in scope. The enrolled witness fetch never
         appears here: DIM elaboration intercepts it, so a fetch in any
         other position is a placement error. *)
      let rec elaborate scope (expr : A.expr) : P.expression * expr_kind =
        let span = privacy_span filename expr.span in
        match expr.node with
        | A.Boolean value -> ((P.Bool_lit (value, span) : P.expression), KBool)
        | A.String text -> ((P.Bytes_lit (text, span) : P.expression), KBytes (String.length text))
        | A.Identifier { spelling; span = name_span } ->
            (match zero_bytes_width spelling with
             | Some width ->
                 ((P.Bytes_lit (String.make width '\000', span) : P.expression),
                  KBytes width)
             | None ->
                 (match lookup scope spelling with
                  | Some entry ->
                      let kind = match entry.resolved with
                        | TBoolean -> KBool
                        | TBytes { width; _ } -> KBytes width
                      in
                      ((P.Reference (entry.id, span) : P.expression), kind)
                  | None -> fail filename name_span "ABAS-PRIVACY-UNRESOLVED"
                      ("Unresolved privacy name " ^ spelling
                       ^ ": DIM bindings are entry-local and must precede their use")))
        | A.Parenthesized inner -> elaborate scope inner
        | A.Unary (A.Not, inner) ->
            let value, kind = elaborate scope inner in
            (match kind with
             | KBool -> ((P.Not (value, span) : P.expression), KBool)
             | _ -> fail filename inner.span "ABAS-PRIVACY-TYPE"
                 "Logical negation needs a Boolean operand")
        | A.Binary (A.And, left, right) | A.Binary (A.Or, left, right) ->
            let left_value, left_kind = elaborate scope left in
            let right_value, right_kind = elaborate scope right in
            let is_and = match expr.node with A.Binary (A.And, _, _) -> true | _ -> false in
            (match left_kind, right_kind with
             | KBool, KBool ->
                 if is_and then ((P.And (left_value, right_value, span) : P.expression), KBool)
                 else ((P.Or (left_value, right_value, span) : P.expression), KBool)
             | _ -> fail filename expr.span "ABAS-PRIVACY-TYPE"
                 "Logical combination needs Boolean operands")
        | A.Binary (A.Equal, left, right) | A.Binary (A.Not_equal, left, right) ->
            let left_value, left_kind = elaborate scope left in
            let right_value, right_kind = elaborate scope right in
            let widths_match = match left_kind, right_kind with
              | KBool, KBool -> true
              | KBytes a, KBytes b -> a = b
              | KHash, KHash -> true
              | KHash, KBytes w | KBytes w, KHash -> w = 32
              | _ -> false
            in
            if not widths_match then
              fail filename expr.span "ABAS-PRIVACY-TYPE"
                "Equality needs two Boolean or two same-width fixed-bytes operands";
            let equal = (P.Equal (left_value, right_value, span) : P.expression) in
            let is_equal = match expr.node with
              | A.Binary (A.Equal, _, _) -> true | _ -> false
            in
            if is_equal then (equal, KBool)
            else ((P.Not (equal, span) : P.expression), KBool)
        | A.Call ({ spelling; span = callee_span }, arguments) ->
            if callback_enrolled spelling then begin
              if arguments <> [] then
                fail filename callee_span "ABAS-PRIVACY-CALLBACK"
                  ("Witness callback " ^ spelling
                   ^ " takes zero arguments and returns exactly BYTES32");
              fail filename callee_span "ABAS-PRIVACY-WITNESS-PLACE"
                ("Witness callback " ^ spelling
                 ^ " only initializes a DIM binding, never a general value")
            end else if is_hash_call spelling then begin
              if arguments = [] then
                fail filename callee_span "ABAS-PRIVACY-HASH-TYPE"
                  "PERSISTENT-HASH requires at least one fixed-bytes argument";
              let values = List.map (fun argument ->
                let value, kind = elaborate scope argument in
                (match kind with
                 | KBytes _ | KHash -> value
                 | KBool -> fail filename argument.span "ABAS-PRIVACY-HASH-TYPE"
                     "PERSISTENT-HASH takes fixed-bytes arguments")) arguments in
              ((P.Hash { args = values; span } : P.expression), KHash)
            end else begin
              let witness_hint =
                let upper = normalized spelling in
                let contains_word word =
                  let word_length = String.length word
                  and upper_length = String.length upper in
                  let rec scan i =
                    if i + word_length > upper_length then false
                    else if String.sub upper i word_length = word then true
                    else scan (i + 1)
                  in
                  scan 0
                in
                contains_word "WITNESS"
              in
              if witness_hint then
                fail filename callee_span "ABAS-PRIVACY-CALL"
                  ("Unsupported witness callback " ^ spelling
                   ^ ": circuits cannot enroll new callback IDs")
              else
                fail filename callee_span "ABAS-PRIVACY-CALL"
                  ("Unsupported privacy call " ^ spelling
                   ^ ": maps, arithmetic, loops and host calls stay on the existing route")
            end
        | A.Integer _ | A.Transaction_outputs _
        | A.Field_projection _ | A.Unary (A.Negate, _) | A.Unary (A.Positive, _)
        | A.Binary _ | A.Membership _ ->
            fail filename expr.span "ABAS-PRIVACY-EXPRESSION"
              "Privacy expressions support Boolean literals, declared names, \
               NOT/AND/OR, Boolean or same-width bytes equality, byte strings, \
               width-exact ZERO-BYTES<n> and PERSISTENT-HASH over fixed bytes"
      in
      let require_boolean what (expr : A.expr) (value, kind) =
        match kind with
        | KBool -> value
        | _ -> fail filename expr.span "ABAS-PRIVACY-TYPE"
            (what ^ " condition must be Boolean")
      in
      (* Value flow into a declared type. Literals may be shorter than a
         padded message cell (zero-right-padded at lowering); references
         and hashes need exact widths, matching the shared boundary. *)
      let check_flow target_span resolved (value : P.expression) kind =
        match resolved, kind, value with
        | TBoolean, KBool, _ -> ()
        | TBytes { width; padded }, KBytes actual, P.Bytes_lit _ ->
            if actual = width || (padded && actual < width) then ()
            else fail filename target_span "ABAS-PRIVACY-TYPE"
              (Printf.sprintf
                 "Fixed-bytes value of %d bytes cannot flow into a %d-byte cell"
                 actual width)
        | TBytes { width; _ }, KBytes actual, _ ->
            if actual = width then ()
            else fail filename target_span "ABAS-PRIVACY-TYPE"
              (Printf.sprintf
                 "Fixed-bytes value of width %d cannot flow into a %d-byte cell"
                 actual width)
        | TBytes { width = 32; _ }, KHash, _ -> ()
        | TBytes _, KHash, _ ->
            fail filename target_span "ABAS-PRIVACY-TYPE"
              "PERSISTENT-HASH produces exactly BYTES32"
        | _ -> fail filename target_span "ABAS-PRIVACY-TYPE"
            "Value does not match the declared privacy type"
      in
      (* Elaborate one validator body. DIM bindings extend the scope for
         later statements in the same statement list only: arm-local
         bindings never leak to sibling arms or past the join, and each
         entry starts from globals plus its own argument. *)
      let rec elaborate_statements scope statements =
        List.fold_left (fun (effects, scope) (stmt : PS.statement) ->
          let span = privacy_span filename stmt.span in
          match stmt.node with
          | PS.If (condition, yes, no) ->
              let boolean = require_boolean "Branch" condition
                (elaborate scope condition) in
              let yes_effects, _ =
                elaborate_statements scope yes in
              let no_effects, _ =
                elaborate_statements scope no in
              (effects @ [ (P.If { condition = boolean; then_body = yes_effects;
                                   else_body = no_effects; span } : P.statement) ],
               scope)
          | PS.Require condition ->
              let boolean = require_boolean "Guard" condition
                (elaborate scope condition) in
              (effects @ [ (P.Require { condition = boolean;
                                        code = "ABAS-PRIVACY-REQUIRE";
                                        message = "AdaBasic REQUIRE condition failed";
                                        span } : P.statement) ],
               scope)
          | PS.Require_else_reject (condition, message) ->
              let boolean = require_boolean "Guard" condition
                (elaborate scope condition) in
              let guarded = (P.Not (boolean, privacy_span filename condition.span)
                : P.expression) in
              (effects @ [ (P.Reject_if { condition = guarded;
                                          code = "ABAS-PRIVACY-REQUIRE";
                                          message; span } : P.statement) ],
               scope)
          | PS.Reject message ->
              (effects @ [ (P.Reject { code = "ABAS-PRIVACY-REJECT";
                                       message; span } : P.statement) ],
               scope)
          | PS.Dim dim ->
              elaborate_dim effects scope dim
          | PS.Write (target, value_expr, disclosed) ->
              if not disclosed then
                fail filename stmt.span "ABAS-PRIVACY-DISCLOSURE"
                  ("WRITE " ^ target.spelling
                   ^ " requires WITH DISCLOSURE: publication is always explicit");
              let entry = match lookup scope target.spelling with
                | Some entry -> entry
                | None -> fail filename target.span "ABAS-PRIVACY-UNRESOLVED"
                    ("Unresolved write target " ^ target.spelling)
              in
              (match entry.storage with
               | P.Public_ledger -> ()
               | _ -> fail filename target.span "ABAS-PRIVACY-WRITE-TARGET"
                   "WRITE must target a declared public ledger cell");
              let value, kind = elaborate scope value_expr in
              check_flow stmt.span entry.resolved value kind;
              (match value with
               | P.Reference (id, _) when List.mem id !raw_witness ->
                   fail filename value_expr.span "ABAS-PRIVACY-WITNESS-PUBLISH"
                     "Publishing raw witness bytes is refused: publish a \
                      PERSISTENT-HASH-derived value instead"
               | _ -> ());
              (effects @ [ (P.Write_public { target = entry.id; value; span }
                : P.statement) ],
               scope)
          | PS.Return_unit ->
              (effects @ [ (P.Return_unit span : P.statement) ], scope))
          ([], scope) statements
      and elaborate_dim effects scope (dim : PS.dim_decl) =
        let span = privacy_span filename dim.span in
        let resolved = resolve_type filename dim.value_type in
        check_fresh_in scope !entry_names filename dim.name.span dim.name.spelling;
        match dim.initial.node with
        | A.Call ({ spelling; span = callee_span }, arguments)
          when callback_enrolled spelling ->
            if arguments <> [] then
              fail filename callee_span "ABAS-PRIVACY-CALLBACK"
                ("Witness callback " ^ spelling
                 ^ " takes zero arguments and returns exactly BYTES32");
            (match resolved with
             | TBytes { width = 32; padded = false } -> ()
             | _ -> fail filename dim.value_type.span "ABAS-PRIVACY-TYPE"
                 "Witness callback declarations hold exactly BYTES32");
            let id = declare ~storage:P.Witness ~resolved
              ~initial_value:Init_absent
              dim.name.span dim.name.spelling in
            raw_witness := id :: !raw_witness;
            let entry = { id; resolved; storage = P.Witness; span = dim.name.span } in
            (effects @ [ (P.Fetch_witness { callback = spelling; target = id; span }
              : P.statement) ],
             scope @ [entry])
        | A.Call ({ spelling; _ }, arguments) when is_hash_call spelling ->
            if arguments = [] then
              fail filename dim.initial.span "ABAS-PRIVACY-HASH-TYPE"
                "PERSISTENT-HASH requires at least one fixed-bytes argument";
            (match resolved with
             | TBytes { width = 32; padded = false } -> ()
             | _ -> fail filename dim.value_type.span "ABAS-PRIVACY-TYPE"
                 "PERSISTENT-HASH produces exactly BYTES32");
            let values = List.map (fun argument ->
              let value, kind = elaborate scope argument in
              (match kind with
               | KBytes _ | KHash -> value
               | KBool -> fail filename argument.span "ABAS-PRIVACY-HASH-TYPE"
                   "PERSISTENT-HASH takes fixed-bytes arguments")) arguments in
            let id = declare ~storage:P.Witness ~resolved
              ~initial_value:Init_absent
              dim.name.span dim.name.spelling in
            let value = (P.Hash { args = values;
              span = privacy_span filename dim.initial.span } : P.expression) in
            let entry = { id; resolved; storage = P.Witness; span = dim.name.span } in
            (effects @ [ (P.Assign_local { target = id; value; span } : P.statement) ],
             scope @ [entry])
        | _ ->
            let value, kind = elaborate scope dim.initial in
            check_flow dim.span resolved value kind;
            let id = declare ~storage:P.Local ~resolved
              ~initial_value:Init_absent
              dim.name.span dim.name.spelling in
            let is_raw = match value with
              | P.Reference (target, _) when List.mem target !raw_witness -> true
              | _ -> false
            in
            if is_raw then raw_witness := id :: !raw_witness;
            let entry = { id; resolved; storage = P.Local; span = dim.name.span } in
            (effects @ [ (P.Assign_local { target = id; value; span } : P.statement) ],
             scope @ [entry])
      in
      List.iter (fun (ledger : PS.ledger_decl) ->
        check_fresh_in !scope [] filename ledger.name.span ledger.name.spelling;
        let resolved = resolve_type filename ledger.value_type in
        let initial_value = classify_initial resolved ledger.initial in
        let id = declare ~storage:P.Public_ledger ~resolved ~initial_value
          ledger.name.span ledger.name.spelling in
        scope := !scope @ [{ id; resolved; storage = P.Public_ledger;
                             span = ledger.name.span }]) program.ledgers;
      List.iter (fun (const : PS.const_decl) ->
        check_fresh_in !scope [] filename const.name.span const.name.spelling;
        let resolved = resolve_type filename const.value_type in
        let initial_value = classify_initial resolved const.initial in
        let id = declare ~storage:P.Local ~resolved ~initial_value
          const.name.span const.name.spelling in
        scope := !scope @ [{ id; resolved; storage = P.Local;
                             span = const.name.span }]) program.consts;
      let globals = !scope in
      let entries = List.map (fun (validator : PS.validator) ->
        check_fresh_in globals !entry_names filename validator.name.span
          validator.name.spelling;
        entry_names := normalized validator.name.spelling :: !entry_names;
        let entry_id = fresh_id () in
        let arguments, entry_scope = match validator.argument with
          | None -> ([], globals)
          | Some argument ->
              check_fresh_in globals !entry_names filename argument.name.span
                argument.name.spelling;
              let resolved = resolve_type filename argument.value_type in
              let id = declare ~storage:P.Public_argument ~resolved
                ~initial_value:Init_absent
                argument.name.span argument.name.spelling in
              ([id], globals @ [{ id; resolved; storage = P.Public_argument;
                                  span = argument.name.span }])
        in
        let effects, _ = elaborate_statements entry_scope validator.body in
        let entry_span = privacy_span filename validator.span in
        ({ P.id = entry_id; name = validator.name.spelling; arguments; effects;
           result_type = P.Unit; span = entry_span } : P.entry)) program.validators
      in
      let contract_span = privacy_span filename program.span in
      let contract : P.contract =
        { frontend = "adabasic"; name = program.contract_name.spelling;
          target = P.Midnight_zkir_v1;
          declarations = List.rev !declarations; entries; span = contract_span }
      in
      (match P.check contract with
       | Ok checked -> Ok checked
       | Error diagnostics -> Error (List.map common_diagnostic diagnostics))
    with Invalid diagnostic -> Error [diagnostic]

(* Lexical privacy-grammar detection over comment/string-stripped code
   words, independent of lex success and of the declared target: a wrong
   target or a lexer failure must still route to check_source so the
   failure surfaces as a located ABAS-PRIVACY-*/ABAS-E-* privacy error,
   never as a Boolean fallback. Markers count only in grammar positions
   in live code: [WITH DISCLOSURE] as adjacent words (the disclosure
   phrase), [PERSISTENT-HASH]/[GET-LOCAL-WITNESS] as code words (the
   enrolled/hash call names), and [MESSAGE64] only directly after [AS]
   (the padded message type position). A marker inside a comment
   (apostrophe-to-EOL or leading REM word, per the language lexer) or
   inside a string literal — including a REJECT message — is not code
   and never claims; ordinary Cardano sources and the Boolean
   single-ledger grammar carry no code markers, so they stay unclaimed.
   Never lexes or parses. *)
let strip_code_words source =
  let is_space = function ' ' | '\t' | '\r' -> true | _ -> false in
  let lines = String.split_on_char '\n' source in
  let strip_line line =
    let length = String.length line in
    let rec leading i =
      if i < length && is_space line.[i] then leading (i + 1) else i
    in
    let start = leading 0 in
    if start + 3 <= length
       && String.uppercase_ascii (String.sub line start 3) = "REM"
       && (start + 3 = length || is_space line.[start + 3]) then
      ""
    else
      let buffer = Buffer.create length in
      let rec scan i in_string =
        if i >= length then ()
        else if line.[i] = '"' then
          if in_string && i + 1 < length && line.[i + 1] = '"' then
            scan (i + 2) true
          else scan (i + 1) (not in_string)
        else if line.[i] = '\'' && not in_string then ()
        else begin
          (if not in_string then Buffer.add_char buffer line.[i]);
          scan (i + 1) in_string
        end
      in
      scan 0 false;
      Buffer.contents buffer
  in
  let words = ref [] in
  let buffer = ref (Buffer.create 16) in
  let flush_word () =
    let word = Buffer.contents !buffer in
    buffer := Buffer.create 16;
    if word <> "" && word <> "_" then words := word :: !words
  in
  List.iter (fun line ->
    let code = strip_line line in
    String.iter (fun ch ->
      let upper = Char.uppercase_ascii ch in
      let dash = if upper = '_' then '-' else upper in
      if (dash >= 'A' && dash <= 'Z') || (dash >= '0' && dash <= '9')
         || dash = '-' then
        Buffer.add_char !buffer dash
      else flush_word ()) code;
    flush_word ()) lines;
  List.rev !words

let claims_source ~filename:_ ~source =
  let words = strip_code_words source in
  let rec scan previous = function
    | [] -> false
    | word :: rest ->
        let hit =
          (word = "DISCLOSURE" && previous = Some "WITH")
          || word = "PERSISTENT-HASH"
          || word = "GET-LOCAL-WITNESS"
          || (word = "MESSAGE64" && previous = Some "AS")
        in
        hit || scan (Some word) rest
  in
  scan None words

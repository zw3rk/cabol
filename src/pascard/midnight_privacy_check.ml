type diagnostic = Cabol_midnight.Checked_input.diagnostic

module P = Cabol_midnight.Privacy_input
module C = Cabol_midnight.Checked_input
module S = Midnight_privacy_syntax

let frontend = "pascard"
let upper = String.uppercase_ascii
let lower = String.lowercase_ascii
let zeros width = String.make width '\000'

(* Spans arrive zero-based from the syntax layer; copy them faithfully. *)
let to_privacy_span (span : S.span) : P.span =
  {
    P.filename = span.Ep_syntax.file;
    line_start = span.Ep_syntax.start_p.line;
    col_start = span.Ep_syntax.start_p.col;
    line_end = span.Ep_syntax.end_p.line;
    col_end = span.Ep_syntax.end_p.col;
  }

let to_checked_span (span : P.span) : C.span =
  {
    C.filename = span.P.filename;
    line_start = span.P.line_start;
    col_start = span.P.col_start;
    line_end = span.P.line_end;
    col_end = span.P.col_end;
  }

let convert_syntax (d : S.diagnostic) : diagnostic =
  {
    C.code = d.S.code;
    message = d.S.message;
    span = to_checked_span (to_privacy_span d.S.span);
  }

let convert_privacy (d : P.diagnostic) : diagnostic =
  { C.code = d.P.code; message = d.P.message; span = to_checked_span d.P.span }

let resolve_callback callback =
  String.map (function '_' -> '-' | ch -> Char.uppercase_ascii ch) callback

let enrolled_callback name =
  resolve_callback name = "GET-LOCAL-WITNESS"

(* [Bytes64] is the zero-right-padded message type; every other width is
   exact (keys, hashes, domains). *)
let bytes_policy width = if width = 64 then P.Padded else P.Exact

type resolved_type = RBool | RBytes of int

let resolve_type_name fail (t : S.pascal_type_name) =
  let span = to_privacy_span t.S.type_span in
  let name = lower t.S.type_name in
  if name = "boolean" then Some RBool
  else
    match S.suffix_width_bytes name with
    | Some width when width > 0 -> Some (RBytes width)
    | _ ->
        fail span "PASCARD-PRIVACY-TYPE"
          "Privacy declarations are Boolean or Bytes<N>; wider forms keep \
           their existing routes";
        None

type decl_info = {
  id : P.declaration_id;
  storage : P.storage;
  vtype : P.value_type;
}

type kind =
  | KBool
  | KBytes of { width : int; policy : P.bytes_policy }
  | KBytes_lit of int
  | KHash
  | KUnknown
(** KInt never appears: integer literals are refused at conversion, so
    no numeric value can widen into the typed family. *)

let check_source ~filename ~source =
  match S.parse ~filename source with
  | Error diagnostics -> Error (List.map convert_syntax diagnostics)
  | Ok program -> (
      let errors = ref [] in
      let fail span code message =
        errors := { P.code = code; message; span } :: !errors
      in
      let target =
        if lower program.S.target = "midnightzkirv1" then P.Midnight_zkir_v1
        else (
          fail
            (to_privacy_span program.S.target_span)
            "PASCARD-PRIVACY-TARGET"
            "PasCard privacy source requires target MidnightZkirV1";
          P.Unsupported_target program.S.target)
      in
      let ordinal = ref 0 in
      let fresh_id () =
        let id = { P.frontend; ordinal = !ordinal } in
        incr ordinal;
        id
      in
      let value_type_of = function
        | RBool -> P.Boolean
        | RBytes width -> P.Bytes { width; policy = bytes_policy width }
      in
      (* Global scope: consts, ledgers, witnesses. *)
      let globals = ref [] in
      let declarations = ref [] in
      let global_names = ref [] in
      let note_name seen span name =
        if List.exists (fun n -> upper n = upper name) !seen then
          fail span "PASCARD-PRIVACY-NAME-COLLISION"
            ("Duplicate declaration " ^ name)
        else seen := name :: !seen
      in
      let note_global span name = note_name global_names span name in
      let add_decl (d : P.declaration) = declarations := d :: !declarations in
      List.iter
        (fun (c : S.const_decl) ->
          let span = to_privacy_span c.S.span in
          note_global span c.S.const_name;
          let id = fresh_id () in
          let width = String.length c.S.const_value in
          let declaration =
            {
              P.id;
              name = c.S.const_name;
              value_type = P.Bytes { width; policy = P.Exact };
              storage = P.Local;
              initial_value = P.Bytes_lit c.S.const_value;
              span;
            }
          in
          add_decl declaration;
          globals :=
            (c.S.const_name, { id; storage = P.Local; vtype = declaration.P.value_type })
            :: !globals)
        program.S.consts;
      let convert_init decl_span resolved = function
        | None ->
            fail decl_span "PASCARD-PRIVACY-INITIALIZER"
              "Ledger cells need an explicit initializer";
            None
        | Some (S.Init_bool (value, _)) -> (
            match resolved with
            | Some RBool -> Some (P.Bool value)
            | _ ->
                fail decl_span "PASCARD-PRIVACY-TYPE"
                  "Boolean initializers need Boolean declarations";
                None)
        | Some (S.Init_zero_bytes (width, _)) -> (
            match resolved with
            | Some (RBytes _) -> Some (P.Bytes_lit (zeros width))
            | _ ->
                fail decl_span "PASCARD-PRIVACY-TYPE"
                  "Zero-bytes initializers need fixed-bytes declarations";
                None)
        | Some (S.Init_string (text, _)) -> (
            match resolved with
            | Some (RBytes _) -> Some (P.Bytes_lit text)
            | _ ->
                fail decl_span "PASCARD-PRIVACY-TYPE"
                  "String initializers need fixed-bytes declarations";
                None)
        | Some (S.Init_int _) ->
            fail decl_span "PASCARD-PRIVACY-TYPE"
              "Integer literals are outside the typed privacy subset; \
               existing scalar forms keep their own routes";
            None
      in
      List.iter
        (fun (l : S.ledger_decl) ->
          let span = to_privacy_span l.S.span in
          note_global span l.S.ledger_name;
          let resolved = resolve_type_name fail l.S.ledger_type in
          let vtype =
            match resolved with
            | Some r -> value_type_of r
            | None -> P.Boolean
          in
          let initial_value =
            match convert_init span resolved l.S.ledger_init with
            | Some init -> init
            | None -> (
                match vtype with
                | P.Boolean -> P.Bool false
                | P.Bytes { width; _ } -> P.Bytes_lit (zeros width)
                | _ -> P.Absent)
          in
          let id = fresh_id () in
          let declaration =
            { P.id; name = l.S.ledger_name; value_type = vtype;
              storage = P.Public_ledger; initial_value; span }
          in
          add_decl declaration;
          globals := (l.S.ledger_name, { id; storage = P.Public_ledger; vtype }) :: !globals)
        program.S.ledgers;
      List.iter
        (fun (w : S.witness_decl) ->
          let span = to_privacy_span w.S.span in
          note_global span w.S.witness_name;
          let resolved = resolve_type_name fail w.S.witness_type in
          let vtype =
            match resolved with
            | Some (RBytes width) ->
                P.Bytes { width; policy = bytes_policy width }
            | _ ->
                (match resolved with
                | Some RBool ->
                    fail span "PASCARD-PRIVACY-WITNESS-TYPE"
                      "Witness declarations hold fixed bytes from callbacks \
                       or hashes";
                | _ -> ());
                P.Bytes { width = 32; policy = P.Exact }
          in
          (match w.S.witness_init with
          | None -> ()
          | Some _ ->
              fail span "PASCARD-PRIVACY-WITNESS-INITIALIZER"
                "Witness declarations cannot carry an initializer");
          let id = fresh_id () in
          add_decl
            { P.id; name = w.S.witness_name; value_type = vtype;
              storage = P.Witness; initial_value = P.Absent; span };
          globals := (w.S.witness_name, { id; storage = P.Witness; vtype }) :: !globals)
        program.S.witnesses;
      let kind_of_vtype = function
        | P.Boolean -> KBool
        | P.Bytes { width; policy } -> KBytes { width; policy }
        | P.Uint _ | P.Unit -> KUnknown
      in
      let rec convert_expr scope (expr : S.expression) =
        let pspan = to_privacy_span (S.expression_span expr) in
        match expr with
        | S.Bool_lit (value, _) -> P.Bool_lit (value, pspan), KBool
        | S.Int_lit _ ->
            fail pspan "PASCARD-PRIVACY-TYPE"
              "Integer literals are outside the typed privacy subset; \
               existing scalar forms keep their own routes";
            P.Bool_lit (false, pspan), KUnknown
        | S.String_lit (text, _) ->
            P.Bytes_lit (text, pspan), KBytes_lit (String.length text)
        | S.Zero_bytes (width, _) ->
            P.Bytes_lit (zeros width, pspan), KBytes_lit width
        | S.Ref (name, _) -> (
            match List.find_opt (fun (n, _) -> upper n = upper name) scope with
            | None ->
                fail pspan "PASCARD-PRIVACY-UNKNOWN-REFERENCE"
                  ("Unknown declaration " ^ name);
                P.Bool_lit (false, pspan), KUnknown
            | Some (_, info) ->
                P.Reference (info.id, pspan), kind_of_vtype info.vtype)
        | S.Not (operand, _) ->
            let converted, kind = convert_expr scope operand in
            (match kind with
            | KBool | KUnknown -> ()
            | _ ->
                fail pspan "PASCARD-PRIVACY-TYPE"
                  "Logical negation needs a Boolean operand");
            P.Not (converted, pspan), KBool
        | S.And (left, right, _) | S.Or (left, right, _) as node ->
            let converted_left, left_kind = convert_expr scope left in
            let converted_right, right_kind =
              convert_expr scope right
            in
            let require_bool kind =
              match kind with
              | KBool | KUnknown -> ()
              | _ ->
                  fail pspan "PASCARD-PRIVACY-TYPE"
                    "Logical combination needs Boolean operands"
            in
            require_bool left_kind;
            require_bool right_kind;
            (match node with
            | S.And _ -> P.And (converted_left, converted_right, pspan), KBool
            | _ -> P.Or (converted_left, converted_right, pspan), KBool)
        | S.Equal (left, right, _) | S.Not_equal (left, right, _) as node ->
            let converted_left, left_kind = convert_expr scope left in
            let converted_right, right_kind =
              convert_expr scope right
            in
            check_equal_operands pspan fail left_kind right_kind;
            let equal = P.Equal (converted_left, converted_right, pspan) in
            (match node with
            | S.Equal _ -> equal, KBool
            | _ -> P.Not (equal, pspan), KBool)
        | S.Hash { args; _ } ->
            if args = [] then
              fail pspan "PASCARD-PRIVACY-HASH-TYPE"
                "Persistent hashing requires at least one bytes argument";
            let converted =
              List.map
                (fun arg ->
                  let converted, kind = convert_expr scope arg in
                  (match kind with
                  | KBytes _ | KBytes_lit _ | KHash | KUnknown -> ()
                  | _ ->
                      fail pspan "PASCARD-PRIVACY-HASH-TYPE"
                        "Persistent hashing takes fixed-bytes arguments");
                  converted)
                args
            in
            P.Hash { args = converted; span = pspan }, KHash
      and check_equal_operands pspan fail left_kind right_kind =
        let ok =
          match left_kind, right_kind with
          | KBool, KBool -> true
          | KBytes a, KBytes b -> a.width = b.width
          | KBytes bytes, KBytes_lit len | KBytes_lit len, KBytes bytes ->
              len = bytes.width
          | KBytes_lit a, KBytes_lit b -> a = b
          | KBytes bytes, KHash | KHash, KBytes bytes -> bytes.width = 32
          | KHash, KBytes_lit len | KBytes_lit len, KHash -> len = 32
          | KUnknown, _ | _, KUnknown -> true
          | _ -> false
        in
        if not ok then
          fail pspan "PASCARD-PRIVACY-TYPE"
            "Equality needs two Boolean or two same-width fixed-bytes \
             operands"
      in
      let check_value_assign pspan fail (info : decl_info) kind =
        match info.vtype, kind with
        | P.Boolean, KBool | _, KUnknown -> ()
        | P.Bytes { width; policy }, KBytes_lit len -> (
            match policy with
            | P.Exact when len <> width ->
                fail pspan "PASCARD-PRIVACY-BYTES-BOUNDARY"
                  (Printf.sprintf
                     "Exact-width value has %d bytes but the declaration \
                      requires exactly %d" len width)
            | P.Padded when len > width ->
                fail pspan "PASCARD-PRIVACY-BYTES-BOUNDARY"
                  (Printf.sprintf
                     "Message value has %d bytes but the declaration holds \
                      at most %d" len width)
            | _ -> ())
        | P.Bytes { width; _ }, KBytes bytes when bytes.width = width -> ()
        | P.Bytes { width; _ }, KBytes bytes ->
            fail pspan "PASCARD-PRIVACY-TYPE"
              (Printf.sprintf
                 "Fixed-bytes value of width %d cannot flow into Bytes<%d>"
                 bytes.width width)
        | P.Bytes { width = 32; _ }, KHash -> ()
        | P.Bytes _, KHash ->
            fail pspan "PASCARD-PRIVACY-HASH-TYPE"
              "Persistent hashing produces exactly Bytes<32>"
        | _ ->
            fail pspan "PASCARD-PRIVACY-TYPE"
              "Value does not match the declared value type"
      in
      let rec convert_statement scope (statement : S.statement) =
        match statement with
        | S.Require (condition, _) ->
            let converted, kind = convert_expr scope condition in
            (match kind with
            | KBool | KUnknown -> ()
            | _ ->
                fail
                  (to_privacy_span (S.expression_span condition))
                  "PASCARD-PRIVACY-TYPE" "Guard conditions must be Boolean");
            Some
              (P.Require
                 {
                   condition = converted;
                   code = "PASCARD-PRIVACY-REQUIRE";
                   message = "PasCard privacy requirement failed";
                   span = to_privacy_span (S.statement_span statement);
                 })
        | S.Assign assign ->
            let pspan = to_privacy_span assign.S.span in
            (match
               List.find_opt
                 (fun (n, _) -> upper n = upper assign.S.assign_target)
                 scope
             with
            | None ->
                fail pspan "PASCARD-PRIVACY-UNKNOWN-REFERENCE"
                  ("Unknown declaration " ^ assign.S.assign_target);
                None
            | Some (_, info) -> (
                (match info.storage with
                | P.Local | P.Witness -> ()
                | P.Public_ledger ->
                    fail pspan "PASCARD-PRIVACY-ASSIGN-TARGET"
                      "Ledger cells are written with MidnightV1.write ... \
                       with disclosure, never assigned directly"
                | P.Public_argument ->
                    fail pspan "PASCARD-PRIVACY-ASSIGN-TARGET"
                      "Public arguments cannot be assigned");
                let converted, kind = convert_expr scope assign.S.assign_value in
                check_value_assign pspan fail info kind;
                Some
                  (P.Assign_local
                     { target = info.id; value = converted; span = pspan })))
        | S.Fetch fetch ->
            let pspan = to_privacy_span fetch.S.span in
            if not (enrolled_callback fetch.S.func_name) then (
              fail
                (to_privacy_span fetch.S.func_span)
                "PASCARD-PRIVACY-WITNESS-CALLBACK"
                ("Witness callback " ^ fetch.S.func_name ^ " is not enrolled");
              None)
            else if fetch.S.arg_count <> 0 then (
              fail pspan "PASCARD-PRIVACY-WITNESS-ARITY"
                "Witness callbacks take zero arguments";
              None)
            else
              (match
                 List.find_opt
                   (fun (n, _) -> upper n = upper fetch.S.fetch_target)
                   scope
               with
              | None ->
                  fail pspan "PASCARD-PRIVACY-UNKNOWN-REFERENCE"
                    ("Unknown declaration " ^ fetch.S.fetch_target);
                  None
              | Some (_, info) -> (
                  match info.storage, info.vtype with
                  | P.Witness, P.Bytes { width = 32; policy = P.Exact } ->
                      Some
                        (P.Fetch_witness
                           {
                             callback = "GET-LOCAL-WITNESS";
                             target = info.id;
                             span = pspan;
                           })
                  | P.Witness, _ ->
                      fail pspan "PASCARD-PRIVACY-WITNESS-SIGNATURE"
                        "Witness callbacks return exactly Bytes<32>";
                      None
                  | _ ->
                      fail pspan "PASCARD-PRIVACY-WITNESS-TARGET"
                        "Witness callbacks return into a witness declaration";
                      None))
        | S.Write write ->
            let pspan = to_privacy_span write.S.span in
            if lower write.S.func_name <> "write" then (
              fail pspan "PASCARD-PRIVACY-WRITE"
                "Only MidnightV1.write is supported by this target";
              None)
            else if not write.S.disclosed then (
              fail pspan "PASCARD-PRIVACY-DISCLOSURE"
                "Public writes need an explicit with disclosure";
              None)
            else
              (match
                 List.find_opt
                   (fun (n, _) -> upper n = upper write.S.write_target)
                   scope
               with
              | None ->
                  fail pspan "PASCARD-PRIVACY-UNKNOWN-REFERENCE"
                    ("Unknown declaration " ^ write.S.write_target);
                  None
              | Some (_, info) -> (
                  match info.storage with
                  | P.Public_ledger ->
                      let converted, kind = convert_expr scope write.S.write_value in
                      check_value_assign pspan fail info kind;
                      (* Frontend restriction: raw witness bytes are never
                         published. Hashed or copied working values stay
                         admissible; the shared taint laws are unchanged. *)
                      (match write.S.write_value with
                      | S.Ref (name, _) -> (
                          match
                            List.find_opt
                              (fun (n, _) -> upper n = upper name)
                              scope
                          with
                          | Some (_, target) when target.storage = P.Witness ->
                              fail pspan
                                "PASCARD-PRIVACY-WITNESS-DISCLOSURE"
                                "Publishing raw witness bytes is refused; \
                                 derive with PersistentHash first"
                          | _ -> ())
                      | _ -> ());
                      Some
                        (P.Write_public
                           { target = info.id; value = converted; span = pspan })
                  | _ ->
                      fail pspan "PASCARD-PRIVACY-WRITE-TARGET"
                        "Public writes must target a declared ledger cell";
                      None))
        | S.If { condition; then_body; else_body; _ } ->
            let converted, kind = convert_expr scope condition in
            (match kind with
            | KBool | KUnknown -> ()
            | _ ->
                fail
                  (to_privacy_span (S.expression_span condition))
                  "PASCARD-PRIVACY-TYPE" "Branch conditions must be Boolean");
            let convert_branch statements =
              List.filter_map (convert_statement scope) statements
            in
            Some
              (P.If
                 {
                   condition = converted;
                   then_body = convert_branch then_body;
                   else_body = convert_branch else_body;
                   span = to_privacy_span (S.statement_span statement);
                 })
        | S.Return_unit _ ->
            Some
              (P.Return_unit
                 (to_privacy_span (S.statement_span statement)))
      in
      let entries =
        List.map
          (fun (circuit : S.circuit) ->
            let span = to_privacy_span circuit.S.span in
            (* Entry-local names collide only within their own circuit
               plus globals; sibling entries may reuse working names. *)
            let circuit_names = ref !global_names in
            let note_circuit pspan name =
              note_name circuit_names pspan name
            in
            let scope = ref !globals in
            let extend name info =
              if
                List.exists
                  (fun (n, _) -> upper n = upper name)
                  !scope
              then
                fail span "PASCARD-PRIVACY-NAME-COLLISION"
                  ("Duplicate declaration " ^ name)
              else scope := (name, info) :: !scope
            in
            let arguments =
              List.filter_map
                (fun (param : S.param_decl) ->
                  let pspan = to_privacy_span param.S.span in
                  note_circuit pspan param.S.param_name;
                  let resolved =
                    resolve_type_name fail param.S.param_type
                  in
                  let vtype =
                    match resolved with
                    | Some r -> value_type_of r
                    | None -> P.Boolean
                  in
                  (match param.S.param_init with
                  | None -> ()
                  | Some _ ->
                      fail pspan "PASCARD-PRIVACY-ARGUMENT-INITIALIZER"
                        "Public arguments cannot carry an initializer");
                  let id = fresh_id () in
                  add_decl
                    {
                      P.id;
                      name = param.S.param_name;
                      value_type = vtype;
                      storage = P.Public_argument;
                      initial_value = P.Absent;
                      span = pspan;
                    };
                  extend param.S.param_name
                    { id; storage = P.Public_argument; vtype };
                  Some id)
                circuit.S.params
            in
            List.iter
              (fun (var : S.var_decl) ->
                let pspan = to_privacy_span var.S.span in
                note_circuit pspan var.S.var_name;
                let resolved = resolve_type_name fail var.S.var_type in
                let vtype =
                  match resolved with
                  | Some r -> value_type_of r
                  | None -> P.Boolean
                in
                (match var.S.var_init with
                | None -> ()
                | Some _ ->
                    fail pspan "PASCARD-PRIVACY-LOCAL-INITIALIZER"
                      "Working storage is assigned in the body, never \
                       initialized at declaration");
                let id = fresh_id () in
                add_decl
                  {
                    P.id;
                    name = var.S.var_name;
                    value_type = vtype;
                    storage = P.Local;
                    initial_value = P.Absent;
                    span = pspan;
                  };
                extend var.S.var_name { id; storage = P.Local; vtype })
              circuit.S.vars;
            let effects =
              List.filter_map (convert_statement !scope) circuit.S.body
            in
            let id = fresh_id () in
            {
              P.id;
              name = circuit.S.circuit_name;
              arguments;
              effects;
              result_type = P.Unit;
              span;
            })
          program.S.circuits
      in
      if !errors <> [] then Error (List.map convert_privacy (List.rev !errors))
      else
        let contract =
          {
            P.frontend;
            name = program.S.program_name;
            target;
            declarations = List.rev !declarations;
            entries;
            span = to_privacy_span program.S.span;
          }
        in
        (match P.check contract with
        | Ok checked -> Ok checked
        | Error diagnostics ->
            Error (List.map convert_privacy diagnostics)))

let claims_source = S.claims_source

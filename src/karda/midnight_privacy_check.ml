module P = Cabol_midnight.Privacy_input
module S = Midnight_privacy_syntax
module C = Cabol_midnight.Checked_input

type result =
  | Outside_subset
  | Invalid of P.diagnostic list
  | Checked of P.checked

let claims_source ~filename ~source =
  S.claims_source ~filename ~source
  && not (Midnight_vector_syntax.claims_source ~filename ~source)

let convert_span (span : S.span) : P.span =
  { filename = span.filename; line_start = span.line_start;
    col_start = span.col_start; line_end = span.line_end;
    col_end = span.col_end }

let convert_diagnostic (diagnostic : S.diagnostic) : P.diagnostic =
  { code = diagnostic.code; message = diagnostic.message;
    span = convert_span diagnostic.span }

(* The common frontend diagnostic: the shared boundary and this frontend
   keep distinct diagnostic types over identical shapes, so the source
   API converts spans and fields faithfully instead of aliasing. *)
let to_common_diagnostic (diagnostic : P.diagnostic) : C.diagnostic =
  let span = diagnostic.P.span in
  { C.code = diagnostic.P.code; message = diagnostic.P.message;
    span =
      { C.filename = span.P.filename; line_start = span.P.line_start;
        col_start = span.P.col_start; line_end = span.P.line_end;
        col_end = span.P.col_end } }

(* Width suffix: ["ledgerBytes64"] -> [Some (`Width 64)]; ["bytes"] ->
   [None]. Widths are parsed and bounded BEFORE any allocation: digit runs
   longer than four characters, or values above [max_width], yield
   [Some `Oversized] so every call site refuses with a located diagnostic
   instead of raising in [int_of_string] or allocating an unbounded
   [String.make] buffer. *)
let max_width = 1024

let width_suffix prefix name =
  let plen = String.length prefix in
  let nlen = String.length name in
  if nlen > plen && String.sub name 0 plen = prefix then
    let digits = String.sub name plen (nlen - plen) in
    if digits <> "" && String.for_all (fun ch -> ch >= '0' && ch <= '9') digits
    then
      if String.length digits > 4 then Some `Oversized
      else
        let width = int_of_string digits in
        if width > max_width then Some `Oversized else Some (`Width width)
    else None
  else None

(* The Karda privacy width law: the 64-wide cell is the zero-padded
   message cell; every other width is exact (keys, hashes, domains). *)
let policy_of_width width : P.bytes_policy =
  if width = 64 then P.Padded else P.Exact

let zero_text width =
  if width = 64 then "" else String.make width '\000'

type shape =
  | ShBoolean
  | ShBytes of { width : int; policy : P.bytes_policy }
  | ShUint of { max : int }

let shape_key storage shape =
  let storage_key = match storage with
    | P.Public_ledger -> "ledger" | P.Public_argument -> "arg"
    | P.Local -> "local" | P.Witness -> "witness" in
  let shape_text = match shape with
    | ShBoolean -> "bool"
    | ShBytes { width; policy } ->
        Printf.sprintf "bytes%d:%s" width
          (match policy with P.Exact -> "exact" | P.Padded -> "padded")
    | ShUint { max } -> Printf.sprintf "uint64:%d" max in
  storage_key ^ ":" ^ shape_text

let check (program : S.program) =
  if program.S.import_symbol <> "MidnightV1" then Outside_subset
  else
    let errors = ref [] in
    let fail span code message =
      errors := { P.code; message; span = convert_span span } :: !errors
    in
    let counter = ref 0 in
    let fresh_id () =
      let ordinal = !counter in
      incr counter;
      { P.frontend = "karda"; ordinal }
    in
    (* Top-level binding names (every [name:...]) must be unique; ledger
       symbols (the backtick cell each write targets) must be unique. *)
    let seen_names = Hashtbl.create 32 in
    let claim_name name span =
      if Hashtbl.mem seen_names name then
        fail span "KARDA-MIDNIGHT-DUPLICATE"
          ("Duplicate top-level declaration " ^ name)
      else Hashtbl.add seen_names name span
    in
    let ledger_symbols = Hashtbl.create 8 in
    (* A ledger symbol shares the backtick reference namespace with
       top-level binding names; a symbol colliding with an unrelated
       binding would resolve ambiguously. *)
    let check_symbol_free decl_name symbol symbol_span =
      if symbol <> decl_name && Hashtbl.mem seen_names symbol then
        fail symbol_span "KARDA-MIDNIGHT-DUPLICATE"
          ("Ledger symbol " ^ symbol ^ " collides with another declaration");
      if Hashtbl.mem ledger_symbols symbol then
        fail symbol_span "KARDA-MIDNIGHT-DUPLICATE"
          ("Duplicate ledger symbol " ^ symbol)
    in
    let claim_binding_as_symbol decl =
      if Hashtbl.mem ledger_symbols decl.S.name then
        fail decl.S.name_span "KARDA-MIDNIGHT-DUPLICATE"
          ("Declaration " ^ decl.S.name ^ " collides with a ledger symbol")
    in
    (* Resolved top-level declarations, in source order. *)
    let declarations = ref [] in
    let add_declaration (declaration : P.declaration) =
      declarations := declaration :: !declarations;
      declaration.P.id
    in
    (* Binding name -> declaration (constants, descriptors, ledgers by
       symbol handled separately below). *)
    let by_name = Hashtbl.create 32 in
    (* Enrolled witness-callback descriptors, tracked separately from
       ordinary byte/zero constants: fetchWitness requires a proper
       descriptor here, never any by-name Bytes/zero constant. *)
    let callbacks = Hashtbl.create 8 in
    (* Ledger symbol -> declaration id. *)
    let ledgers = Hashtbl.create 8 in
    (* Declaration ids introduced by fetchWitness: publishing one raw is
       refused at this frontend. *)
    let raw_witness = Hashtbl.create 8 in
    (* Entry binder name -> binder record. *)
    let entries = Hashtbl.create 8 in
    let entry_order = ref [] in
    let lambdas = Hashtbl.create 8 in
    List.iter (fun (lambda : S.lambda) ->
      if Hashtbl.mem lambdas lambda.S.name then
        fail lambda.S.name_span "KARDA-MIDNIGHT-DUPLICATE"
          ("Duplicate lambda " ^ lambda.S.name)
      else Hashtbl.add lambdas lambda.S.name lambda)
      program.S.lambdas;
    let symbol_of_ref = function
      | S.Backtick (name, _) | S.Name (name, _) -> Some name
      | _ -> None
    in
    let expr_span = function
      | S.Bool (_, span) | S.Int (_, span) | S.String (_, span)
      | S.Backtick (_, span) | S.Name (_, span) | S.And (_, _, span)
      | S.Or (_, _, span) | S.Equal (_, _, span) | S.Not_equal (_, _, span)
      | S.Index (_, _, span)
      | S.Apply { span; _ } -> span
    in
    let check_module module_name span =
      if module_name <> "MidnightV1" then
        fail span "KARDA-MIDNIGHT-MODULE"
          ("Privacy combinators must use MidnightV1, not " ^ module_name)
    in
    (* --- Top-level declarations (entry binders deferred). --- *)
    List.iter (fun (decl : S.top_declaration) ->
      claim_name decl.S.name decl.S.name_span;
      check_module decl.S.module_name decl.S.span;
      if decl.S.combinator = "entry" then ()
      else if decl.S.combinator = "ledgerBoolean" then
        (match decl.S.args with
         | [symbol_expr; S.Bool (initial, _)] ->
             (match symbol_of_ref symbol_expr with
              | None ->
                  fail (expr_span symbol_expr) "KARDA-MIDNIGHT-LEDGER"
                    "The ledger cell needs a backtick symbol"
              | Some symbol ->
                  check_symbol_free decl.S.name symbol (expr_span symbol_expr);
                  if Hashtbl.mem ledger_symbols symbol then ()
                  else begin
                    Hashtbl.add ledger_symbols symbol ();
                    let id = fresh_id () in
                    let declaration = { P.id; name = symbol;
                      value_type = P.Boolean; storage = P.Public_ledger;
                      initial_value = P.Bool initial;
                      span = convert_span decl.S.span } in
                    ignore (add_declaration declaration);
                    Hashtbl.add ledgers symbol id
                  end)
         | _ ->
             fail decl.S.span "KARDA-MIDNIGHT-LEDGER"
               "ledgerBoolean needs a symbol and a 0b/1b initial value")
      else if decl.S.combinator = "ledgerUint64" then
        (match decl.S.args with
         | [symbol_expr; S.Int (initial, _); S.Int (max, _)] ->
             (match symbol_of_ref symbol_expr with
              | None ->
                  fail (expr_span symbol_expr) "KARDA-MIDNIGHT-LEDGER"
                    "The ledger cell needs a backtick symbol"
              | Some symbol ->
                  check_symbol_free decl.S.name symbol (expr_span symbol_expr);
                  if Hashtbl.mem ledger_symbols symbol then ()
                  else begin
                    Hashtbl.add ledger_symbols symbol ();
                    (* Bounded Uint shape: bits are pinned to 64 on this
                       slice; max is the picture-bound from source. ShUint
                       carries that shape into the declaration so the
                       constructor documents real Uint use. *)
                    let uint_shape = ShUint { max } in
                    let bound =
                      match uint_shape with
                      | ShUint { max = m } -> m
                      | ShBoolean | ShBytes _ -> max
                    in
                    let id = fresh_id () in
                    let declaration = { P.id; name = symbol;
                      value_type = P.Uint { bits = 64; max = bound };
                      storage = P.Public_ledger;
                      initial_value = P.Uint_lit initial;
                      span = convert_span decl.S.span } in
                    ignore (add_declaration declaration);
                    Hashtbl.add ledgers symbol id
                  end)
         | _ ->
             fail decl.S.span "KARDA-MIDNIGHT-LEDGER"
               "ledgerUint64 needs a symbol, an integer initial value, and an integer bound")
      else (match width_suffix "ledgerBytes" decl.S.combinator with
       | Some `Oversized ->
           fail decl.S.span "KARDA-MIDNIGHT-WIDTH"
             ("Byte width in " ^ decl.S.combinator
              ^ " is outside the supported range 1..1024")
       | Some (`Width width) ->
           (match decl.S.args with
            | [symbol_expr; init] ->
                (match symbol_of_ref symbol_expr with
                 | None ->
                     fail (expr_span symbol_expr) "KARDA-MIDNIGHT-LEDGER"
                       "The ledger cell needs a backtick symbol"
                 | Some symbol ->
                     check_symbol_free decl.S.name symbol (expr_span symbol_expr);
                     if Hashtbl.mem ledger_symbols symbol then ()
                     else begin
                       Hashtbl.add ledger_symbols symbol ();
                       let policy = policy_of_width width in
                       (* The literal text is resolved first; the Bytes_lit
                          initializer is built in record-field position so
                          the shared boundary's expression/initializer
                          constructor overloading resolves to the
                          initializer without naming its type. *)
                       let init_text = match init with
                         | S.Apply { module_name; combinator; args = []; _ }
                           when module_name = "MidnightV1" ->
                             (match width_suffix "zeroBytes" combinator with
                              | Some (`Width w) when w = width ->
                                  Some (zero_text width)
                              | Some (`Width _) | Some `Oversized | None ->
                                  fail (expr_span init) "KARDA-MIDNIGHT-INITIALIZER"
                                    ("A Bytes ledger needs its zero combinator or a literal, not "
                                     ^ combinator);
                                  None)
                         | S.String (text, _) -> Some text
                         | _ ->
                             fail (expr_span init) "KARDA-MIDNIGHT-INITIALIZER"
                               "A Bytes ledger needs its zero combinator or a string literal";
                             None
                       in
                       (match init_text with
                        | None -> ()
                        | Some text ->
                            let id = fresh_id () in
                            let declaration = { P.id; name = symbol;
                              value_type = P.Bytes { width; policy };
                              storage = P.Public_ledger;
                              initial_value = P.Bytes_lit text;
                              span = convert_span decl.S.span } in
                            ignore (add_declaration declaration);
                            Hashtbl.add ledgers symbol id)
                     end)
            | _ ->
                fail decl.S.span "KARDA-MIDNIGHT-LEDGER"
                  "A Bytes ledger needs a symbol and an initializer")
       | None -> (match width_suffix "bytes" decl.S.combinator with
        | Some `Oversized ->
            fail decl.S.span "KARDA-MIDNIGHT-WIDTH"
              ("Byte width in " ^ decl.S.combinator
               ^ " is outside the supported range 1..1024")
        | Some (`Width width) ->
            (match decl.S.args with
             | [S.String (text, _)] ->
                 claim_binding_as_symbol decl;
                 let id = fresh_id () in
                 let declaration = { P.id; name = decl.S.name;
                   value_type = P.Bytes { width; policy = P.Exact };
                   storage = P.Local; initial_value = P.Bytes_lit text;
                   span = convert_span decl.S.span } in
                 ignore (add_declaration declaration);
                 Hashtbl.add by_name decl.S.name id
             | _ ->
                 fail decl.S.span "KARDA-MIDNIGHT-CONSTANT"
                   "A bytes constant needs exactly one string literal")
        | None -> (match width_suffix "zeroBytes" decl.S.combinator with
         | Some `Oversized ->
             fail decl.S.span "KARDA-MIDNIGHT-WIDTH"
               ("Byte width in " ^ decl.S.combinator
                ^ " is outside the supported range 1..1024")
         | Some (`Width width) ->
             (match decl.S.args with
              | [] ->
                  claim_binding_as_symbol decl;
                  let id = fresh_id () in
                  let declaration = { P.id; name = decl.S.name;
                    value_type = P.Bytes { width; policy = policy_of_width width };
                    storage = P.Local;
                    initial_value = P.Bytes_lit (zero_text width);
                    span = convert_span decl.S.span } in
                  ignore (add_declaration declaration);
                  Hashtbl.add by_name decl.S.name id
              | _ ->
                  fail decl.S.span "KARDA-MIDNIGHT-CONSTANT"
                    "A zero-bytes constant takes no arguments")
         | None ->
             if decl.S.combinator = "witnessCallback32" then
               (match decl.S.args with
                | [] ->
                    claim_binding_as_symbol decl;
                    let id = fresh_id () in
                    let declaration = { P.id; name = decl.S.name;
                      value_type = P.Bytes { width = 32; policy = P.Exact };
                      storage = P.Witness; initial_value = P.Absent;
                      span = convert_span decl.S.span } in
                    ignore (add_declaration declaration);
                    Hashtbl.add by_name decl.S.name id;
                    Hashtbl.add callbacks decl.S.name id
                | _ ->
                    fail decl.S.span "KARDA-MIDNIGHT-CALLBACK"
                      "A witness callback descriptor takes no arguments")
             else if width_suffix "witnessCallback" decl.S.combinator <> None then
               fail decl.S.span "KARDA-MIDNIGHT-WITNESS-SIGNATURE"
                 ("Witness callback " ^ decl.S.combinator
                  ^ " is not enrolled: GET-LOCAL-WITNESS returns exactly Bytes32")
             else
               fail decl.S.span "KARDA-MIDNIGHT-COMBINATOR"
                 ("Unknown MidnightV1 declaration combinator " ^ decl.S.combinator)))))
      program.S.declarations;
    (* --- Entry binders. --- *)
    List.iter (fun (decl : S.top_declaration) ->
      if decl.S.combinator <> "entry" then ()
      else begin
        if Hashtbl.mem entries decl.S.name then
          fail decl.S.name_span "KARDA-MIDNIGHT-DUPLICATE"
            ("Duplicate entry binder " ^ decl.S.name)
        else begin
          entry_order := decl.S.name :: !entry_order;
          Hashtbl.add entries decl.S.name decl
        end
      end)
      program.S.declarations;
    (* --- Per-entry resolution. --- *)
    let emit_entries = ref [] in
    let used_lambdas = Hashtbl.create 8 in
    let resolve_top name =
      match Hashtbl.find_opt by_name name with
      | Some id -> Some id
      | None -> Hashtbl.find_opt ledgers name
    in
    (* Per-entry introductions are documented here; the tables live
       inside each entry below so IDs stay lexically scoped. See
       [intro_merged] in the per-entry resolution: fresh IDs per entry,
       original name and declaration span preserved, top-level
       constants/callbacks shared, same spelling with different types
       allowed across entries. *)
    (* Export symbol agreement: each export names one entry binder, and
       its symbol must agree with the binder's export symbol. The entry
       keeps the agreed symbol as its name; disagreement is a precise
       reject, not a silent rename and not new syntax. *)
    let export_of_binder = Hashtbl.create 8 in
    List.iter (fun (export : S.export_decl) ->
      if Hashtbl.mem entries export.S.entry_name
         && not (Hashtbl.mem export_of_binder export.S.entry_name)
      then Hashtbl.add export_of_binder export.S.entry_name export)
      program.S.exports;
    List.iter (fun binder_name ->
      match Hashtbl.find_opt entries binder_name with
      | None -> ()
      | Some (binder : S.top_declaration) ->
          let fail_here = ref false in
          let fail_entry span code message =
            fail_here := true;
            fail span code message
          in
          (match binder.S.args with
           | [symbol_expr; S.Name (lambda_name, _); params_expr] ->
               let export_symbol = match symbol_of_ref symbol_expr with
                 | None ->
                     fail_entry (expr_span symbol_expr) "KARDA-MIDNIGHT-ENTRY"
                       "The entry binder needs a backtick export symbol";
                     binder.S.name
                 | Some symbol -> symbol
               in
               (match Hashtbl.find_opt export_of_binder binder.S.name with
                | None -> ()
                | Some export when export.S.symbol <> export_symbol ->
                    fail_entry export.S.symbol_span "KARDA-MIDNIGHT-EXPORT"
                      ("Export symbol " ^ export.S.symbol
                       ^ " disagrees with entry binder " ^ binder.S.name
                       ^ " exporting " ^ export_symbol)
                | Some _ -> ());
               let lambda = Hashtbl.find_opt lambdas lambda_name in
               (match lambda with
                | None ->
                    fail_entry binder.S.span "KARDA-MIDNIGHT-ENTRY"
                      ("Entry binder " ^ binder.S.name ^ " names no lambda " ^ lambda_name)
                | Some _ when Hashtbl.mem used_lambdas lambda_name ->
                    fail_entry binder.S.span "KARDA-MIDNIGHT-ENTRY"
                      ("Lambda " ^ lambda_name ^ " is already used: locals never cross entries")
                | Some (lambda : S.lambda) ->
                    Hashtbl.add used_lambdas lambda_name ();
                    let scope = Hashtbl.create 16 in
                    let add_scope name id = Hashtbl.replace scope name id in
                    (* Lexically scoped introductions: fresh IDs per entry
                       (original name and declaration span preserved).
                       Within one entry, duplicates are refused by
                       scope/bound_params before reaching here, so each
                       introduction is fresh; across entries the same
                       spelling (even with a different type) gets its own
                       IDs. Top-level constants/callbacks stay shared via
                       by_name/callbacks/ledgers. Returns the id and
                       whether this entry may emit its effect (always
                       true; failures are recorded via fail_entry and the
                       program is rejected at the end). *)
                    let entry_merged = Hashtbl.create 16 in
                    let intro_merged name storage shape _error_span _fail_local make =
                      let key = name ^ "\x00" ^ shape_key storage shape in
                      match Hashtbl.find_opt entry_merged key with
                      | Some id -> id, true
                      | None ->
                          let id = fresh_id () in
                          Hashtbl.add entry_merged key id;
                          make id;
                          id, true
                    in
                    (* Param binders: every lambda parameter bound exactly once by name. *)
                    let bound_params = Hashtbl.create 8 in
                    let public_args = ref [] in
                    let binders = match params_expr with
                      | S.Apply { module_name; combinator; args; span } ->
                          if module_name <> "MidnightV1" || combinator <> "params" then begin
                            fail_entry span "KARDA-MIDNIGHT-ENTRY"
                              "The entry binder needs MidnightV1.params[...]";
                            []
                          end else args
                      | _ ->
                          fail_entry (expr_span params_expr) "KARDA-MIDNIGHT-ENTRY"
                            "The entry binder needs MidnightV1.params[...]";
                          []
                    in
                    List.iter (fun binder_expr ->
                      match binder_expr with
                      | S.Apply { module_name; combinator; args; span } ->
                          check_module module_name span;
                          if combinator = "ledgerParam" then
                            (match args with
                             | [param_expr; ledger_expr] ->
                                 (match symbol_of_ref param_expr, symbol_of_ref ledger_expr with
                                  | Some param, Some ledger ->
                                      if Hashtbl.mem bound_params param then
                                        fail_entry (expr_span param_expr) "KARDA-MIDNIGHT-ARGUMENT"
                                          ("Parameter " ^ param ^ " is bound twice")
                                      else begin
                                        Hashtbl.add bound_params param ();
                                        match Hashtbl.find_opt ledgers ledger with
                                        | None ->
                                            fail_entry (expr_span ledger_expr)
                                              "KARDA-MIDNIGHT-REFERENCE"
                                              ("Unknown ledger symbol " ^ ledger)
                                        | Some id -> add_scope param id
                                      end
                                  | _ ->
                                      fail_entry span "KARDA-MIDNIGHT-ARGUMENT"
                                        "ledgerParam needs two symbols")
                             | _ ->
                                 fail_entry span "KARDA-MIDNIGHT-ARGUMENT"
                                   "ledgerParam needs a parameter and a ledger symbol")
                          else if combinator = "publicBoolean" then
                            (match args with
                             | [param_expr] ->
                                 (match symbol_of_ref param_expr with
                                  | None ->
                                      fail_entry (expr_span param_expr)
                                        "KARDA-MIDNIGHT-ARGUMENT"
                                        "A public argument binder needs a symbol"
                                  | Some param ->
                                      if Hashtbl.mem bound_params param then
                                        fail_entry (expr_span param_expr)
                                          "KARDA-MIDNIGHT-ARGUMENT"
                                          ("Parameter " ^ param ^ " is bound twice")
                                      else begin
                                        Hashtbl.add bound_params param ();
                                        let shape = ShBoolean in
                                        let id, _ = intro_merged param P.Public_argument shape
                                          (expr_span param_expr) fail_entry
                                          (fun id ->
                                            let declaration = { P.id; name = param;
                                              value_type = P.Boolean;
                                              storage = P.Public_argument;
                                              initial_value = P.Absent;
                                              span = convert_span (expr_span param_expr) } in
                                            ignore (add_declaration declaration)) in
                                        add_scope param id;
                                        public_args := (param, id) :: !public_args
                                      end)
                             | _ ->
                                 fail_entry span "KARDA-MIDNIGHT-ARGUMENT"
                                   "publicBoolean needs one symbol")
                          else (match width_suffix "publicBytes" combinator with
                           | Some `Oversized ->
                               fail_entry span "KARDA-MIDNIGHT-WIDTH"
                                 ("Byte width in " ^ combinator
                                  ^ " is outside the supported range 1..1024")
                           | Some (`Width width) ->
                               (match args with
                                | [param_expr] ->
                                    (match symbol_of_ref param_expr with
                                     | None ->
                                         fail_entry (expr_span param_expr)
                                           "KARDA-MIDNIGHT-ARGUMENT"
                                           "A public argument binder needs a symbol"
                                     | Some param ->
                                         if Hashtbl.mem bound_params param then
                                           fail_entry (expr_span param_expr)
                                             "KARDA-MIDNIGHT-ARGUMENT"
                                             ("Parameter " ^ param ^ " is bound twice")
                                         else begin
                                           Hashtbl.add bound_params param ();
                                           let policy = policy_of_width width in
                                           let shape = ShBytes { width; policy } in
                                           let id, _ = intro_merged param P.Public_argument shape
                                             (expr_span param_expr) fail_entry
                                             (fun id ->
                                               let declaration = { P.id; name = param;
                                                 value_type = P.Bytes { width; policy };
                                                 storage = P.Public_argument;
                                                 initial_value = P.Absent;
                                                 span = convert_span (expr_span param_expr) } in
                                               ignore (add_declaration declaration)) in
                                           add_scope param id;
                                           public_args := (param, id) :: !public_args
                                         end)
                                | _ ->
                                    fail_entry span "KARDA-MIDNIGHT-ARGUMENT"
                                      "A public bytes binder needs one symbol")
                           | None ->
                               (match width_suffix "publicUint" combinator with
                                | Some _ ->
                                    fail_entry span "KARDA-MIDNIGHT-ARGUMENT"
                                      ("Unsigned public arguments stay refused in "
                                       ^ combinator
                                       ^ ": the native descriptor keeps the full Uint<64> range \
                                          with no runtime narrower-bound check")
                                | None ->
                                    fail_entry span "KARDA-MIDNIGHT-ARGUMENT"
                                      ("Unknown entry parameter combinator " ^ combinator)))
                      | _ ->
                          fail_entry (expr_span binder_expr) "KARDA-MIDNIGHT-ARGUMENT"
                            "Entry parameters must apply a MidnightV1 binder combinator")
                      binders;
                    (* Every lambda parameter is bound; no binder is stray. *)
                    List.iter (fun (param, param_span) ->
                      if not (Hashtbl.mem bound_params param) then
                        fail_entry param_span "KARDA-MIDNIGHT-ARGUMENT"
                          ("Lambda parameter " ^ param ^ " has no entry binder"))
                      lambda.S.parameters;
                    Hashtbl.iter (fun param () ->
                      if not (List.exists (fun (p, _) -> p = param) lambda.S.parameters) then
                        fail_entry binder.S.span "KARDA-MIDNIGHT-ARGUMENT"
                          ("Entry binder names no lambda parameter " ^ param))
                      bound_params;
                    (* Statements in source order. *)
                    let effects = ref [] in
                    let emit statement = effects := statement :: !effects in
                    let writes = Hashtbl.create 8 in
                    let write_order = ref [] in
                    let rec to_expression expr : P.expression =
                      match expr with
                      | S.Bool (value, span) -> P.Bool_lit (value, convert_span span)
                      | S.Int (value, span) -> P.Uint_lit (value, convert_span span)
                      | S.String (text, span) -> P.Bytes_lit (text, convert_span span)
                      | S.Backtick (name, span) | S.Name (name, span) ->
                          (match Hashtbl.find_opt scope name with
                           | Some id -> P.Reference (id, convert_span span)
                           | None ->
                               (match resolve_top name with
                                | Some id ->
                                    P.Reference (id, convert_span span)
                                | None ->
                                    fail_entry span "KARDA-MIDNIGHT-REFERENCE"
                                      ("Unknown reference " ^ name
                                       ^ ": locals are entry-scoped and must be bound before use");
                                    P.Bool_lit (false, convert_span span)))
                      | S.And (left, right, span) ->
                          P.And (to_expression left, to_expression right, convert_span span)
                      | S.Or (left, right, span) ->
                          P.Or (to_expression left, to_expression right, convert_span span)
                      | S.Equal (left, right, span) ->
                          P.Equal (to_expression left, to_expression right, convert_span span)
                      | S.Not_equal (left, right, span) ->
                          let span = convert_span span in
                          P.Not (P.Equal (to_expression left, to_expression right, span), span)
                      | S.Index (_, _, span) ->
                          fail_entry span "KARDA-MIDNIGHT-PRIVACY-VECTOR"
                            "Array indexing is supported only by the bounded-vector frontend";
                          P.Bool_lit (false, convert_span span)
                      | S.Apply { span; combinator; _ } ->
                          fail_entry span "KARDA-MIDNIGHT-NESTED"
                            ("Combinator " ^ combinator
                             ^ " needs its own binding: expressions hold literals, references, and Boolean structure only");
                          P.Bool_lit (false, convert_span span)
                    in
                    let ref_target_id expr =
                      match expr with
                      | S.Backtick (name, span) | S.Name (name, span) ->
                          (match Hashtbl.find_opt scope name with
                           | Some id -> Some (id, span)
                           | None ->
                               (match resolve_top name with
                                | Some id -> Some (id, span)
                                | None ->
                                    fail_entry span "KARDA-MIDNIGHT-REFERENCE"
                                      ("Unknown reference " ^ name);
                                    None))
                      | _ ->
                          fail_entry (expr_span expr) "KARDA-MIDNIGHT-REFERENCE"
                            "This position needs a plain name reference";
                          None
                    in
                    (* The single checked-write constructor for every action
                       form (bound disclosedWrite, seq3-consumed writes, and
                       the bare disclosedWrite tail, in either reference
                       spelling): resolves the ledger target, lowers the
                       value, and refuses raw witness publication at this
                       frontend even though disclosure is the boundary's
                       explicit declassifier. *)
                    let checked_write action_name target_expr value_expr =
                      match ref_target_id target_expr with
                      | None -> None
                      | Some (target, _) ->
                          let value = to_expression value_expr in
                          let raw = match value with
                            | P.Reference (id, _) -> Hashtbl.mem raw_witness id
                            | _ -> false in
                          if raw then begin
                            fail_entry (expr_span value_expr)
                              "KARDA-MIDNIGHT-WITNESS-PUBLISH"
                              ("Disclosed write " ^ action_name
                               ^ " publishes raw witness bytes: derive through persistentHash first");
                            None
                          end else Some (target, value)
                    in
                    List.iter (fun (statement : S.statement) ->
                      match statement with
                      | S.Require { code; condition; span } ->
                          emit (P.Require { condition = to_expression condition;
                            code; message = code; span = convert_span span })
                      | S.Bind { name; name_span; value = S.Apply { module_name; combinator; args; span };
                                 span = bind_span } ->
                          check_module module_name span;
                          if Hashtbl.mem scope name || Hashtbl.mem by_name name
                             || Hashtbl.mem ledgers name then
                            fail_entry name_span "KARDA-MIDNIGHT-DUPLICATE"
                              ("Duplicate local " ^ name)
                          else if combinator = "fetchWitness" then
                            (match args with
                             | [callback_expr] ->
                                 (match symbol_of_ref callback_expr with
                                  | None ->
                                      fail_entry (expr_span callback_expr)
                                        "KARDA-MIDNIGHT-CALLBACK"
                                        "fetchWitness needs a callback descriptor symbol"
                                  | Some descriptor ->
                                      (match Hashtbl.find_opt callbacks descriptor with
                                       | None when Hashtbl.mem by_name descriptor ->
                                           fail_entry (expr_span callback_expr)
                                             "KARDA-MIDNIGHT-CALLBACK"
                                             ("fetchWitness needs a witness callback descriptor, not "
                                              ^ descriptor)
                                       | None ->
                                           fail_entry (expr_span callback_expr)
                                             "KARDA-MIDNIGHT-REFERENCE"
                                             ("Unknown callback descriptor " ^ descriptor)
                                       | Some _ ->
                                           let shape = ShBytes { width = 32; policy = P.Exact } in
                                           let id, emit_fetch = intro_merged name P.Witness shape
                                             name_span fail_entry
                                             (fun id ->
                                               let declaration = { P.id; name;
                                                 value_type = P.Bytes { width = 32; policy = P.Exact };
                                                 storage = P.Witness;
                                                 initial_value = P.Absent;
                                                 span = convert_span name_span } in
                                               ignore (add_declaration declaration)) in
                                           add_scope name id;
                                           if emit_fetch then begin
                                             Hashtbl.add raw_witness id ();
                                             emit (P.Fetch_witness { callback = "GET-LOCAL-WITNESS";
                                               target = id; span = convert_span span })
                                           end))
                             | _ ->
                                 fail_entry span "KARDA-MIDNIGHT-CALLBACK"
                                   "fetchWitness takes exactly one callback descriptor")
                          else if combinator = "persistentHash" then
                            if args = [] then
                              fail_entry span "KARDA-MIDNIGHT-HASH"
                                "persistentHash needs at least one bytes argument"
                            else begin
                              let hash_args = List.map to_expression args in
                              let shape = ShBytes { width = 32; policy = P.Exact } in
                              let id, emit_assign = intro_merged name P.Local shape
                                name_span fail_entry
                                (fun id ->
                                  let declaration = { P.id; name;
                                    value_type = P.Bytes { width = 32; policy = P.Exact };
                                    storage = P.Local; initial_value = P.Absent;
                                    span = convert_span name_span } in
                                  ignore (add_declaration declaration)) in
                              add_scope name id;
                              if emit_assign then
                                emit (P.Assign_local { target = id;
                                  value = P.Hash { args = hash_args; span = convert_span span };
                                  span = convert_span bind_span })
                            end
                          else if combinator = "disclosedWrite" then
                            (match args with
                             | [target_expr; value_expr] ->
                                 (match checked_write name target_expr value_expr with
                                  | None -> ()
                                  | Some (target, value) ->
                                      if Hashtbl.mem writes name then
                                        fail_entry name_span "KARDA-MIDNIGHT-DUPLICATE"
                                          ("Duplicate write action " ^ name)
                                      else begin
                                        Hashtbl.add writes name
                                          (target, value, bind_span);
                                        write_order := name :: !write_order
                                      end)
                             | _ ->
                                 fail_entry span "KARDA-MIDNIGHT-WRITE"
                                   "disclosedWrite needs a ledger symbol and a value")
                          else if combinator = "write" then
                            fail_entry span "KARDA-MIDNIGHT-DISCLOSURE"
                              "Public writes need disclosedWrite WITH DISCLOSURE"
                          else
                            fail_entry span "KARDA-MIDNIGHT-COMBINATOR"
                              ("Unknown lambda combinator " ^ combinator)
                      | S.Bind { name_span; value; _ } ->
                          fail_entry name_span "KARDA-MIDNIGHT-COMBINATOR"
                            ("Binding needs a MidnightV1 combinator, not "
                             ^ (match value with
                                | S.Apply { combinator; _ } -> combinator
                                | _ -> "a plain expression")))
                      lambda.S.statements;
                    (* Tail: seq3 consumes the ordered writes; a bare
                       disclosedWrite admits the single-write circuit. *)
                    let emit_write name =
                      match Hashtbl.find_opt writes name with
                      | None -> ()
                      | Some (target, value, span) ->
                          emit (P.Write_public { target; value;
                            span = convert_span span })
                    in
                    (match lambda.S.tail with
                     | S.Apply { module_name; combinator = "seq3"; args; span } ->
                         check_module module_name span;
                         let names = List.map (fun arg ->
                           match arg with
                           | S.Name (name, _) | S.Backtick (name, _) -> Some name
                           | _ ->
                               fail_entry (expr_span arg) "KARDA-MIDNIGHT-WRITE"
                                 "seq3 consumes disclosed-write actions by name";
                               None) args in
                         let names = List.filter_map Fun.id names in
                         if List.length names <> 3 then
                           fail_entry span "KARDA-MIDNIGHT-WRITE"
                             "seq3 consumes exactly three ordered disclosed writes"
                         else begin
                           List.iter (fun name ->
                             if not (Hashtbl.mem writes name) then
                               fail_entry span "KARDA-MIDNIGHT-WRITE"
                                 ("seq3 names no write action " ^ name
                                  ^ " of this entry")) names;
                           let duplicates =
                             List.length (List.sort_uniq String.compare names)
                             <> List.length names in
                           if duplicates then
                             fail_entry span "KARDA-MIDNIGHT-WRITE"
                               "seq3 consumes each disclosed write exactly once";
                           if names <> List.rev !write_order then
                             fail_entry span "KARDA-MIDNIGHT-WRITE-ORDER"
                               "seq3 must consume the disclosed writes in source order";
                           List.iter emit_write names
                         end
                     | S.Apply { module_name; combinator = "disclosedWrite";
                                 args = [target_expr; value_expr]; span } ->
                         check_module module_name span;
                         if !write_order <> [] then
                           fail_entry span "KARDA-MIDNIGHT-WRITE"
                             "A disclosedWrite tail admits no sibling write bindings"
                         else
                           (match checked_write lambda.S.name target_expr value_expr with
                            | None -> ()
                            | Some (target, value) ->
                                emit (P.Write_public { target; value;
                                  span = convert_span span }))
                     | S.Apply { span; combinator; _ } ->
                         fail_entry span "KARDA-MIDNIGHT-WRITE"
                           ("The lambda tail must be seq3 or disclosedWrite, not "
                            ^ combinator)
                     | tail ->
                         fail_entry (expr_span tail) "KARDA-MIDNIGHT-WRITE"
                           "The lambda tail must apply a sequencing combinator");
                    (* Every bound write is consumed by the tail. *)
                    List.iter (fun name ->
                      match lambda.S.tail with
                      | S.Apply { combinator = "seq3"; args; _ } ->
                          let consumed = List.exists (function
                            | S.Name (n, _) | S.Backtick (n, _) -> n = name
                            | _ -> false) args in
                          if not consumed then
                            fail_entry binder.S.span "KARDA-MIDNIGHT-WRITE"
                              ("Write action " ^ name ^ " is never consumed by seq3")
                      | _ -> ())
                      (List.rev !write_order);
                    if not !fail_here then begin
                      emit (P.Return_unit (convert_span (expr_span lambda.S.tail)));
                      let entry_id = fresh_id () in
                      let ordered_args = List.filter_map (fun (param, _) ->
                        List.assoc_opt param !public_args)
                        (List.map (fun (p, _) -> p, ()) lambda.S.parameters) in
                      let entry = { P.id = entry_id; name = export_symbol;
                        arguments = ordered_args;
                        effects = List.rev !effects;
                        result_type = P.Unit;
                        span = convert_span binder.S.span } in
                      emit_entries := (binder.S.name, entry) :: !emit_entries
                    end)
           | _ ->
               fail_entry binder.S.span "KARDA-MIDNIGHT-ENTRY"
                 "The entry binder needs an export symbol, a lambda, and params"))
      (List.rev !entry_order);
    (* Every lambda is used exactly once; every entry exported exactly once. *)
    Hashtbl.iter (fun name (lambda : S.lambda) ->
      if not (Hashtbl.mem used_lambdas name) then
        fail lambda.S.name_span "KARDA-MIDNIGHT-ENTRY"
          ("Lambda " ^ name ^ " is never used by an entry"))
      lambdas;
    let exported = Hashtbl.create 8 in
    List.iter (fun (export : S.export_decl) ->
      if not (Hashtbl.mem entries export.S.entry_name) then
        fail export.S.entry_span "KARDA-MIDNIGHT-EXPORT"
          ("Export names no entry binder " ^ export.S.entry_name)
      else if Hashtbl.mem exported export.S.entry_name then
        fail export.S.span "KARDA-MIDNIGHT-EXPORT"
          ("Entry binder " ^ export.S.entry_name ^ " is exported twice")
      else Hashtbl.add exported export.S.entry_name export.S.symbol)
      program.S.exports;
    Hashtbl.iter (fun name (binder : S.top_declaration) ->
      if not (Hashtbl.mem exported name) then
        fail binder.S.name_span "KARDA-MIDNIGHT-EXPORT"
          ("Entry binder " ^ name ^ " is never exported"))
      entries;
    let export_symbols = Hashtbl.create 8 in
    Hashtbl.iter (fun _ symbol ->
      if Hashtbl.mem export_symbols symbol then
        fail program.S.span "KARDA-MIDNIGHT-EXPORT"
          ("Export symbol " ^ symbol ^ " is exported twice")
      else Hashtbl.add export_symbols symbol ())
      exported;
    match List.rev !errors with
    | _ :: _ as diagnostics -> Invalid diagnostics
    | [] ->
        let ordered_entries = List.filter_map (fun (export : S.export_decl) ->
          List.assoc_opt export.S.entry_name !emit_entries)
          program.S.exports in
        let stem =
          let base = Filename.basename program.S.filename in
          try Filename.chop_extension base with Invalid_argument _ -> base
        in
        let contract = { P.frontend = "karda"; name = stem;
          target = P.Midnight_zkir_v1;
          declarations = List.rev !declarations;
          entries = ordered_entries;
          span = convert_span program.S.span } in
        (match P.check contract with
         | Ok checked -> Checked checked
         | Error diagnostics -> Invalid diagnostics)

let check_source ~filename ~source =
  match S.parse ~filename source with
  | Error diagnostics ->
      Error (List.map (fun diagnostic ->
        to_common_diagnostic (convert_diagnostic diagnostic)) diagnostics)
  | Ok program ->
      (match check program with
       | Checked checked -> Ok checked
       | Invalid diagnostics -> Error (List.map to_common_diagnostic diagnostics)
       | Outside_subset ->
           let span = convert_span program.S.span in
           Error [ to_common_diagnostic
                     { P.code = "KARDA-MIDNIGHT-OUTSIDE-SUBSET";
                       message = "Karda source is outside the supported Midnight privacy subset";
                       span } ])

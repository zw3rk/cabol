module MS = Midnight_map_syntax
module A = Syntax_ast
module M = Cabol_midnight.Map_input
module Privacy_input = Cabol_midnight.Privacy_input
module Map_privacy_input = Cabol_midnight.Map_privacy_input
module CI = Cabol_midnight.Checked_input

(* The agreed common diagnostic: every frontend and shared-boundary
   error is carried as Checked_input.diagnostic, converted
   field-for-field with codes and spans preserved exactly. *)
type diagnostic = CI.diagnostic
exception Invalid of diagnostic

let map_span filename (span : Syntax.span) : M.span = {
  M.filename = filename;
  line_start = span.start.line;
  col_start = max 0 (span.start.column - 1);
  line_end = span.stop.line;
  col_end = max 0 (span.stop.column - 1);
}

let checked_span_of_map (span : M.span) : CI.span = {
  CI.filename = span.M.filename;
  line_start = span.M.line_start;
  col_start = span.M.col_start;
  line_end = span.M.line_end;
  col_end = span.M.col_end;
}

let checked_span filename (span : Syntax.span) : CI.span =
  checked_span_of_map (map_span filename span)

let fail filename (span : Syntax.span) code message =
  raise (Invalid { CI.code = code; CI.message = message;
                   CI.span = checked_span filename span })

let common_diagnostic (diagnostic : M.diagnostic) : CI.diagnostic = {
  CI.code = diagnostic.M.code;
  CI.message = diagnostic.M.message;
  CI.span = checked_span_of_map diagnostic.M.span;
}

let normalized s = String.uppercase_ascii s
let compact s = Cabol_midnight.Midnight_ir.compact_name_of_identifier s

(* Frontend-resolved map types. Only the exact C1/C2 pair is admitted;
   widths and other shapes refuse at argument and ledger positions. *)
type resolved_type = TBytes32 | TUint64

let resolve_type filename (typ : MS.type_name) : resolved_type =
  match normalized typ.MS.spelling with
  | "BYTES32" -> TBytes32
  | "UINT64" -> TUint64
  | _ -> fail filename typ.MS.span "ABAS-MAP-TYPE"
      ("Unsupported AdaBasic map type " ^ typ.MS.spelling
       ^ ": map arguments are BYTES32 or UINT64")

type scope_entry = {
  id : M.declaration_id;
  resolved : resolved_type;
  span : Syntax.span;
}

type elaborated =
  | E_insert of {
      key : M.declaration_id;
      value : M.declaration_id;
      statement : M.statement;
      stmt_span : Syntax.span;
    }
  | E_read of {
      key : M.declaration_id;
      statement : M.statement;
      stmt_span : Syntax.span;
    }
  | E_adjust of {
      key : M.declaration_id;
      amount : M.declaration_id;
      operation : M.adjustment;
      statement : M.statement;
      stmt_span : Syntax.span;
    }

let check_source_internal ~allow_composition_prelude ~filename ~source =
  match MS.parse ~filename source with
  | Error error ->
      Error [{ CI.code = error.code; message = error.message;
               CI.span = checked_span filename error.span }]
  | Ok program ->
    try
      if normalized program.MS.target.MS.spelling <> "MIDNIGHTZKIRV1" then
        fail filename program.MS.target.MS.span "ABAS-MAP-TARGET"
          ("Unsupported Midnight target " ^ program.MS.target.MS.spelling);
      (match program.MS.ledger.MS.ledger_type with
       | MS.Map_type { key_type; value_type; _ } ->
           if normalized key_type.MS.spelling <> "BYTES32" then
             fail filename key_type.MS.span "ABAS-MAP-TYPE"
               ("Map keys are BYTES32: " ^ key_type.MS.spelling);
           if normalized value_type.MS.spelling <> "UINT64" then
             fail filename value_type.MS.span "ABAS-MAP-TYPE"
               ("Map values are UINT64: " ^ value_type.MS.spelling)
       | MS.Other_type typ ->
           fail filename typ.MS.span "ABAS-MAP-TYPE"
             ("Map ledger cells are MAP<BYTES32, UINT64>: " ^ typ.MS.spelling));
      let rec check_initial (expr : A.expr) =
        match expr.node with
        | A.Identifier { spelling; _ } when normalized spelling = "EMPTY-MAP" -> ()
        | A.Parenthesized inner -> check_initial inner
        | _ -> fail filename expr.span "ABAS-MAP-INITIALIZER"
            "Map INITIAL must be EMPTY-MAP: the C1 cell starts empty"
      in
      check_initial program.MS.ledger.MS.initial;
      let next_ordinal = ref 0 in
      let fresh_id () =
        let ordinal = !next_ordinal in
        incr next_ordinal;
        ({ M.frontend = "adabasic"; ordinal } : M.declaration_id)
      in
      (* Generic frontend metadata: no CABOL picture/usage synthesis.
         The full native Uint64 range survives because lowering keeps
         [None] metadata rather than narrowing to a host picture. *)
      let map_id = fresh_id () in
      let ledger_name = program.MS.ledger.MS.name.MS.spelling in
      let map_decl : M.declaration = {
        id = map_id; name = ledger_name; value_type = M.Map_bytes32_uint64;
        storage = M.Public_ledger; initial_value = M.Empty_map;
        source_metadata = None;
        span = map_span filename program.MS.ledger.MS.span;
      } in
      let declarations : M.declaration list ref = ref [map_decl] in
      let declare_argument (argument : MS.argument_decl) : M.declaration =
        let resolved = resolve_type filename argument.MS.value_type in
        let id = fresh_id () in
        let value_type = match resolved with
          | TBytes32 -> M.Bytes32
          | TUint64 -> M.Uint64
        in
        let declaration : M.declaration = {
          id; name = argument.MS.name.MS.spelling; value_type;
          storage = M.Public_argument; initial_value = M.No_initial_value;
          source_metadata = None;
          span = map_span filename argument.MS.span;
        } in
        declarations := declaration :: !declarations;
        declaration
      in
      (* Contract scope: the ledger cell and validator names share one
         namespace (mirroring the privacy lane). Entry arguments are
         scoped per entry: the same spellings recur across entries with
         distinct IDs, while same-entry repeats refuse. *)
      let contract_names : string list ref = ref [compact ledger_name] in
      let check_contract_fresh name_span name what =
        if List.mem (compact name) !contract_names then
          fail filename name_span "ABAS-MAP-DUPLICATE-NAME"
            ("Duplicate map " ^ what ^ " " ^ name
             ^ ": ledger and validator names must be distinct");
        contract_names := compact name :: !contract_names
      in
      let lookup_argument (scope : scope_entry list) name =
        let upper = normalized name in
        List.find_opt (fun (entry : scope_entry) ->
          let declaration = List.find (fun (d : M.declaration) -> d.M.id = entry.id)
            !declarations in
          normalized declaration.M.name = upper) scope
      in
      let rec strip (expr : A.expr) : A.expr =
        match expr.node with
        | A.Parenthesized inner -> strip inner
        | _ -> expr
      in
      (* Key positions admit only the entry's BYTES32 argument. Literals,
         calls and computed phrases refuse here: Uint64 values are never
         parsed through an OCaml host integer, and witness/private calls
         cannot enter through a key. *)
      let elaborate_key scope (expr : A.expr) : M.expression * M.declaration_id =
        let stripped = strip expr in
        match stripped.node with
        | A.Identifier { spelling; span = name_span } ->
            (match lookup_argument scope spelling with
             | None -> fail filename name_span "ABAS-MAP-UNRESOLVED"
                 ("Unresolved map key " ^ spelling
                  ^ ": keys name the entry's BYTES32 argument")
             | Some entry ->
                 (match entry.resolved with
                  | TBytes32 ->
                      (M.Reference (entry.id, map_span filename expr.span), entry.id)
                  | TUint64 -> fail filename name_span "ABAS-MAP-KEY"
                      ("Map keys name the entry's BYTES32 argument: "
                       ^ spelling ^ " is its UINT64 value")))
        | _ -> fail filename expr.span "ABAS-MAP-KEY"
            "Map keys are public BYTES32 arguments, never constants or computed values"
      in
      let elaborate_value scope (expr : A.expr) : M.expression * M.declaration_id =
        let stripped = strip expr in
        match stripped.node with
        | A.Identifier { spelling; span = name_span } ->
            (match lookup_argument scope spelling with
             | None -> fail filename name_span "ABAS-MAP-UNRESOLVED"
                 ("Unresolved map value " ^ spelling
                  ^ ": values name the entry's UINT64 argument")
             | Some entry ->
                 (match entry.resolved with
                  | TUint64 ->
                      (M.Reference (entry.id, map_span filename expr.span), entry.id)
                  | TBytes32 -> fail filename name_span "ABAS-MAP-VALUE"
                      ("Inserted values name the entry's UINT64 argument: "
                       ^ spelling ^ " is its BYTES32 key")))
        | _ -> fail filename expr.span "ABAS-MAP-VALUE"
            "Inserted values are public UINT64 arguments, never constants, calls or computed values"
      in
      let elaborate_statement scope (stmt : MS.statement) : elaborated =
        let span = map_span filename stmt.MS.span in
        match stmt.MS.node with
        | MS.Dim _ | MS.Require_else_reject _ ->
            fail filename stmt.MS.span "ABAS-MAP-PRIVACY"
              "Privacy prelude statements are admitted only by the composed map/privacy checker"
        | MS.Write { cell; key; value; disclosed } ->
            if not disclosed then
              fail filename stmt.MS.span "ABAS-MAP-DISCLOSURE"
                ("WRITE " ^ cell.MS.spelling
                 ^ " requires WITH DISCLOSURE: publication is always explicit");
            if normalized cell.MS.spelling <> normalized ledger_name then
              fail filename cell.MS.span "ABAS-MAP-WRITE-TARGET"
                ("WRITE must target the declared map cell " ^ ledger_name
                 ^ ": " ^ cell.MS.spelling);
            let key_expr, key_id = elaborate_key scope key in
            (match (strip value).A.node with
             | A.Identifier _ ->
                 let value_expr, value_id = elaborate_value scope value in
                 E_insert {
                   key = key_id; value = value_id;
                   statement = (M.Insert_disclosed {
                     map = map_id; key = key_expr; value = value_expr; span } : M.statement);
                   stmt_span = stmt.MS.span;
                 }
             | A.Binary ((A.Add | A.Subtract as operator), old_value, amount) ->
                 let operation = match operator with
                   | A.Add -> M.Credit
                   | A.Subtract -> M.Debit
                   | _ -> assert false in
                 let old_value = strip old_value in
                 (match old_value.A.node with
                  | A.Call (old_cell, [old_key]) ->
                      if normalized old_cell.A.spelling <> normalized ledger_name then
                        fail filename old_cell.A.span "ABAS-MAP-ADJUST-TARGET"
                          ("Adjustment must read the declared map cell " ^ ledger_name);
                      let _, old_key_id = elaborate_key scope old_key in
                      if old_key_id <> key_id then
                        fail filename old_key.A.span "ABAS-MAP-ADJUST-KEY"
                          "Adjustment must use the same public key for its old-value read and write";
                      let amount_expr, amount_id = elaborate_value scope amount in
                      E_adjust {
                        key = key_id; amount = amount_id; operation;
                        statement = (M.Adjust_disclosed {
                          map = map_id; key = key_expr; amount = amount_expr;
                          operation; span } : M.statement);
                        stmt_span = stmt.MS.span;
                      }
                  | _ -> fail filename old_value.A.span "ABAS-MAP-ADJUST-READ"
                      "Credit/debit must use the declared map cell's same-key value before arithmetic")
             | _ -> fail filename value.A.span "ABAS-MAP-VALUE"
                 "Map writes use a public Uint64 argument or same-key map-value plus/minus amount")
        | MS.Return_read { cell; key; read_span } ->
            if normalized cell.MS.spelling <> normalized ledger_name then
              fail filename cell.MS.span "ABAS-MAP-READ-TARGET"
                ("RETURN must read the declared map cell " ^ ledger_name
                 ^ ": " ^ cell.MS.spelling);
            let key_expr, key_id = elaborate_key scope key in
            E_read {
              key = key_id;
              statement = (M.Return_uint64 {
                value = (M.Map_read {
                  map = map_id; key = key_expr;
                  span = map_span filename read_span } : M.expression);
                span } : M.statement);
              stmt_span = stmt.MS.span;
            }
      in
      let entries = List.map (fun (validator : MS.validator) ->
        check_contract_fresh validator.MS.name.MS.span
          validator.MS.name.MS.spelling "validator";
        let entry_id = fresh_id () in
        let scope : scope_entry list ref = ref [] in
        let arg_decls = List.map (fun (argument : MS.argument_decl) ->
          let upper = compact argument.MS.name.MS.spelling in
          if List.exists (fun (entry : scope_entry) ->
              let declaration = List.find (fun (d : M.declaration) -> d.M.id = entry.id)
                !declarations in
              compact declaration.M.name = upper) !scope
             || compact ledger_name = upper then
            fail filename argument.MS.name.MS.span "ABAS-MAP-DUPLICATE-NAME"
              ("Duplicate map argument " ^ argument.MS.name.MS.spelling
               ^ ": names are entry-scoped and must neither repeat nor shadow the map cell");
          let declaration = declare_argument argument in
          let resolved = match declaration.M.value_type with
            | M.Bytes32 -> TBytes32
            | M.Uint64 -> TUint64
            | _ -> fail filename argument.MS.span "ABAS-MAP-TYPE"
                "Map arguments are BYTES32 or UINT64"
          in
          scope := !scope @ [{
            id = declaration.M.id; resolved;
            span = argument.MS.name.MS.span }];
          (declaration, resolved, argument.MS.span)) validator.MS.arguments in
        let map_body = List.filter (fun (statement : MS.statement) ->
          match statement.MS.node with
          | MS.Dim _ | MS.Require_else_reject _ -> false
          | MS.Write _ | MS.Return_read _ -> true) validator.MS.body in
        if not allow_composition_prelude && List.length map_body <> List.length validator.MS.body then
          fail filename validator.MS.span "ABAS-MAP-PRIVACY"
            "Privacy prelude statements are admitted only by the composed map/privacy checker";
        let elaborated = List.map
          (elaborate_statement !scope) map_body in
        (* Admitted shapes mirror the shared boundary exactly: one key
           argument with a single same-key read, or a key/value pair with
           a disclosed insert or adjustment followed by the same-key read.
           Effect and read keys compare by resolved ID, never by spelling. *)
        let arguments = List.map (fun ((d : M.declaration), _, _) -> d.M.id) arg_decls in
        let effects = List.map (function
          | E_insert { statement; _ } -> statement
          | E_adjust { statement; _ } -> statement
          | E_read { statement; _ } -> statement) elaborated in
        let entry_span = map_span filename validator.MS.span in
        let entry_arguments span =
          match arg_decls with
          | [(key_decl, TBytes32, _)] ->
              (match elaborated with
               | [E_read { key; _ }] when key = key_decl.M.id -> ()
               | [E_read _] -> fail filename span "ABAS-MAP-KEY"
                   "Read entry reads its own BYTES32 key argument"
               | [] -> fail filename span "ABAS-MAP-OPERATIONS"
                   "Read entry holds a single map read returning Uint64"
               | _ -> fail filename span "ABAS-MAP-OPERATIONS"
                   "Read entry holds a single map read returning Uint64")
          | [(key_decl, TBytes32, _); (value_decl, TUint64, _)] ->
              (match elaborated with
               | [E_insert { key; value; _ }; E_read { key = read_key; stmt_span; _ }] ->
                   if key <> key_decl.M.id || read_key <> key_decl.M.id then
                     fail filename stmt_span "ABAS-MAP-KEY"
                       "Insert and read use the entry's BYTES32 key argument";
                   if value <> value_decl.M.id then
                     fail filename stmt_span "ABAS-MAP-VALUE"
                       "Insert stores the entry's UINT64 value argument"
               | [E_adjust { key; amount; _ }; E_read { key = read_key; stmt_span; _ }] ->
                   if key <> key_decl.M.id || read_key <> key_decl.M.id then
                     fail filename stmt_span "ABAS-MAP-ADJUST-KEY"
                       "Adjustment and read use the entry's BYTES32 key argument";
                   if amount <> value_decl.M.id then
                     fail filename stmt_span "ABAS-MAP-ADJUST-AMOUNT"
                       "Adjustment amount must be the entry's UINT64 argument"
               | [E_read _] -> fail filename span "ABAS-MAP-OPERATIONS"
                   "Insert entry needs WRITE cell(key) := value WITH DISCLOSURE before the same-key read"
               | [] -> fail filename span "ABAS-MAP-OPERATIONS"
                   "Insert entry needs WRITE cell(key) := value WITH DISCLOSURE before the same-key read"
               | other ->
                   let at = match other with
                     | _ :: second :: _ ->
                         (match second with
                          | E_insert { stmt_span; _ } | E_adjust { stmt_span; _ } | E_read { stmt_span; _ } ->
                              stmt_span)
                     | [only] ->
                         (match only with
                          | E_insert { stmt_span; _ } | E_adjust { stmt_span; _ } | E_read { stmt_span; _ } ->
                              stmt_span)
                     | [] -> span in
                   fail filename at "ABAS-MAP-OPERATIONS"
                     "Only a disclosed insert or adjustment followed by the same-key read is admitted")
          | ((decl, _, at) :: _) ->
              fail filename at "ABAS-MAP-ARGUMENT"
                ("Map entries take one BYTES32 key argument or a BYTES32 key "
                 ^ "and UINT64 value pair: " ^ decl.M.name)
          | [] ->
              fail filename validator.MS.name.MS.span "ABAS-MAP-ARGUMENT"
                "Map entries take one BYTES32 key argument or a BYTES32 key and UINT64 value pair"
        in
        entry_arguments validator.MS.span;
        ({ M.id = entry_id; name = validator.MS.name.MS.spelling;
           arguments; effects; result_type = M.Uint64;
           span = entry_span } : M.entry)) program.MS.validators
      in
      let contract_span = map_span filename program.MS.span in
      let contract : M.contract =
        { frontend = "adabasic"; name = program.MS.contract_name.MS.spelling;
          target = M.Midnight_zkir_v1;
          map = map_id; additional_maps = [];
          declarations = List.rev !declarations; entries; span = contract_span }
      in
      (match M.check contract with
       | Ok checked -> Ok checked
       | Error diagnostics -> Error (List.map common_diagnostic diagnostics))
    with Invalid diagnostic -> Error [diagnostic]

let check_source ~filename ~source =
  check_source_internal ~allow_composition_prelude:false ~filename ~source

let check_composition_source ~filename ~source =
  let failure span code message =
    Error [{ CI.code; message; span = checked_span filename span }]
  in
  match MS.parse ~filename source with
  | Error error ->
      Error [{ CI.code = error.code; message = error.message;
        span = checked_span filename error.span }]
  | Ok program ->
      (match check_source_internal ~allow_composition_prelude:true ~filename ~source with
       | Error diagnostics -> Error diagnostics
       | Ok checked_map ->
         let map_contract = M.contract checked_map in
         let is_rmw_entry (entry : M.entry) =
           match entry.M.effects with
           | [M.Adjust_disclosed _; M.Return_uint64 { value = M.Map_read _; _ }] -> true
           | _ -> false
         in
         let rmw_entries = List.filter is_rmw_entry map_contract.M.entries in
         let privacy_statements (validator : MS.validator) =
           List.filter (fun (statement : MS.statement) ->
             match statement.MS.node with
             | MS.Dim _ | MS.Require_else_reject _ -> true
             | _ -> false) validator.MS.body
         in
         let guarded_validators = List.filter (fun validator ->
           privacy_statements validator <> []) program.MS.validators in
         (match rmw_entries, guarded_validators with
          | [map_rmw], [validator]
            when normalized validator.MS.name.MS.spelling = normalized map_rmw.M.name ->
              let protected_prefix = match validator.MS.body with
                | { MS.node = MS.Dim _; _ } :: { MS.node = MS.Dim _; _ } ::
                  { MS.node = MS.Require_else_reject _; _ } :: rest ->
                    not (List.exists (fun (statement : MS.statement) ->
                      match statement.MS.node with
                      | MS.Dim _ | MS.Require_else_reject _ -> true
                      | _ -> false) rest)
                | _ -> false
              in
              if not protected_prefix then
                failure validator.MS.span "ABAS-C3-PRELUDE-ORDER"
                  "The witness, hash and rejecting key guard must appear once, in order, before map effects"
              else
              let const = match program.MS.consts with
                | [declaration] -> Some declaration
                | _ -> None in
              let dimensions = List.filter_map (fun (statement : MS.statement) ->
                match statement.MS.node with
                | MS.Dim { name; value_type; initial } ->
                    Some (name, value_type, initial, statement.MS.span)
                | _ -> None)
                validator.MS.body in
              let guard = List.find_opt (fun (statement : MS.statement) ->
                match statement.MS.node with MS.Require_else_reject _ -> true | _ -> false)
                validator.MS.body in
              (match const, dimensions, guard, map_rmw.M.arguments with
               | Some domain, [(secret_name, secret_type, secret_initial, secret_span);
                               (derived_name, derived_type, derived_initial, derived_span)], Some guard_stmt,
                 key_id :: _ ->
                 let map_key = List.find_opt (fun (declaration : M.declaration) ->
                   declaration.M.id = key_id) map_contract.M.declarations in
                 (match map_key, secret_initial.A.node, derived_initial.A.node,
                        guard_stmt.MS.node with
                  | Some key_decl, A.Call (witness_call, []),
                    A.Call (hash_call, [domain_arg; secret_arg]),
                    MS.Require_else_reject { condition = { A.node = A.Binary (A.Equal, derived_ref, key_ref); _ }; message } ->
                    let is_name name expected = normalized name = normalized expected in
                    let rec ref_name (expression : A.expr) = match expression with
                      | { A.node = A.Identifier identifier; _ } -> Some identifier.A.spelling
                      | { A.node = A.Parenthesized inner; _ } -> ref_name inner
                      | _ -> None in
                    let by_name expected expression = Option.fold ~none:false
                      ~some:(fun name -> is_name name expected) (ref_name expression) in
                    if normalized program.MS.target.MS.spelling <> "MIDNIGHTZKIRV1"
                       || not (is_name witness_call.A.spelling "GET-LOCAL-WITNESS")
                       || not (is_name hash_call.A.spelling "PERSISTENT-HASH")
                       || not (is_name domain.MS.value_type.MS.spelling "BYTES10")
                       || not (is_name secret_type.MS.spelling "BYTES32")
                       || not (is_name derived_type.MS.spelling "BYTES32")
                       || not (by_name domain.MS.name.MS.spelling domain_arg)
                       || not (by_name secret_name.MS.spelling secret_arg)
                       || not (by_name derived_name.MS.spelling derived_ref)
                       || not (by_name key_decl.M.name key_ref)
                       || not (List.exists (fun (argument : M.declaration_id) -> argument = key_id)
                             map_rmw.M.arguments)
                       || (match domain.MS.initial.A.node with A.String "bboard:pk:" -> false | _ -> true)
                    then failure validator.MS.span "ABAS-C3-GUARD"
                      "C3 requires the enrolled witness, fixed domain hash, and key equality guard before map access"
                    else
                      let max_ordinal = map_contract.M.declarations
                        |> List.fold_left (fun current (declaration : M.declaration) ->
                          max current declaration.M.id.M.ordinal) 0 in
                      let id offset : Privacy_input.declaration_id =
                        { frontend = "adabasic"; ordinal = max_ordinal + offset } in
                      let domain_id = id 1 and secret_id = id 2 and derived_id = id 3
                      and entry_id = id 4 in
                      let pspan (span : Syntax.span) : Privacy_input.span =
                        let span = checked_span filename span in
                        { Privacy_input.filename = span.CI.filename;
                          line_start = span.CI.line_start; col_start = span.CI.col_start;
                          line_end = span.CI.line_end; col_end = span.CI.col_end } in
                      let ptype width = Privacy_input.Bytes { width; policy = Privacy_input.Exact } in
                      let privacy_key : Privacy_input.declaration = {
                        id = { Privacy_input.frontend = key_decl.M.id.M.frontend;
                               ordinal = key_decl.M.id.M.ordinal };
                        name = key_decl.M.name; value_type = ptype 32;
                        storage = Privacy_input.Public_argument; initial_value = Privacy_input.Absent;
                        span = { Privacy_input.filename = key_decl.M.span.M.filename;
                          line_start = key_decl.M.span.M.line_start; col_start = key_decl.M.span.M.col_start;
                          line_end = key_decl.M.span.M.line_end; col_end = key_decl.M.span.M.col_end } } in
                      let declarations : Privacy_input.declaration list = [
                        { id = domain_id; name = domain.MS.name.MS.spelling; value_type = ptype 10;
                          storage = Privacy_input.Local; initial_value = Privacy_input.Bytes_lit "bboard:pk:";
                          span = pspan domain.MS.span };
                        { id = secret_id; name = secret_name.MS.spelling; value_type = ptype 32;
                          storage = Privacy_input.Witness; initial_value = Privacy_input.Absent;
                          span = pspan secret_span };
                        { id = derived_id; name = derived_name.MS.spelling; value_type = ptype 32;
                          storage = Privacy_input.Local; initial_value = Privacy_input.Absent;
                          span = pspan derived_span };
                        privacy_key ] in
                      let at = pspan guard_stmt.MS.span in
                      let ref_expr id span : Privacy_input.expression =
                        Privacy_input.Reference (id, pspan span) in
                      let condition : Privacy_input.expression =
                        Privacy_input.Not (Privacy_input.Equal
                          (ref_expr derived_id derived_ref.A.span,
                           ref_expr privacy_key.Privacy_input.id key_ref.A.span,
                           pspan guard_stmt.MS.span), pspan guard_stmt.MS.span) in
                      let privacy : Privacy_input.contract = {
                        frontend = "adabasic"; name = program.MS.contract_name.MS.spelling;
                        target = Privacy_input.Midnight_zkir_v1; declarations;
                        entries = [{ id = entry_id; name = validator.MS.name.MS.spelling;
                          arguments = [privacy_key.Privacy_input.id];
                          effects = [
                            Privacy_input.Fetch_witness { callback = "GET-LOCAL-WITNESS";
                              target = secret_id; span = pspan secret_span };
                            Privacy_input.Assign_local { target = derived_id;
                              value = Privacy_input.Hash { args = [
                                ref_expr domain_id domain_arg.A.span;
                                ref_expr secret_id secret_arg.A.span ]; span = pspan derived_initial.A.span };
                              span = pspan derived_span };
                            Privacy_input.If { condition; then_body = [Privacy_input.Reject {
                              code = "ABAS-PRIVACY-REJECT"; message;
                              span = pspan guard_stmt.MS.span }]; else_body = []; span = at };
                          ]; result_type = Privacy_input.Unit; span = pspan validator.MS.span }];
                        span = pspan program.MS.span } in
                      (match Map_privacy_input.check { privacy;
                             map = M.contract checked_map } with
                           | Error diagnostics ->
                               Error (List.map (fun (diagnostic : Map_privacy_input.diagnostic) ->
                                 { CI.code = diagnostic.Map_privacy_input.code;
                                   message = diagnostic.Map_privacy_input.message;
                                   span = { CI.filename = diagnostic.Map_privacy_input.span.Privacy_input.filename;
                                     line_start = diagnostic.Map_privacy_input.span.Privacy_input.line_start;
                                     col_start = diagnostic.Map_privacy_input.span.Privacy_input.col_start;
                                     line_end = diagnostic.Map_privacy_input.span.Privacy_input.line_end;
                                     col_end = diagnostic.Map_privacy_input.span.Privacy_input.col_end } }) diagnostics)
                  | Ok checked -> Ok checked)
                  | _ -> failure validator.MS.span "ABAS-C3-GUARD"
                      "C3 guard must fetch the enrolled witness, hash its fixed domain, and compare with the entry key")
               | _ -> failure validator.MS.span "ABAS-C3-GUARD"
                      "C3 requires one fixed domain, witness/hash locals, key equality guard, and map-key argument")
          | _ -> failure program.MS.span "ABAS-C3-ENTRY"
              "C3 requires exactly one guarded same-key map adjustment entry"))

(* Lexical map-grammar detection over comment/string-stripped code tokens,
   independent of lex success and of the declared target: a wrong target
   or a lexer failure must still route to check_source so the failure
   surfaces as a located ABAS-MAP-*/ABAS-E-* map error, never as a Boolean
   or privacy fallback. Markers are the [LEDGER name AS MAP<] type phrase
   and [INITIAL EMPTY-MAP], matched at token boundaries so Cardano phrases
   such as [PARAMETER RoadMap AS Integer] with [REQUIRE RoadMap < 3]
   (whose squashed text contains [MAP<] inside [ROADMAP<]) never claim;
   [WITH DISCLOSURE] alone stays privacy/Boolean territory. A marker inside
   a comment (apostrophe-to-EOL or leading REM word, per the language lexer)
   or inside a string literal is not code and never claims. Never lexes or
   parses. *)
let code_text source =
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
            (Buffer.add_string buffer "  "; scan (i + 2) true)
          else scan (i + 1) (not in_string)
        else if line.[i] = '\'' && not in_string then ()
        else begin
          Buffer.add_char buffer (if in_string then ' ' else line.[i]);
          scan (i + 1) in_string
        end
      in
      scan 0 false;
      Buffer.contents buffer
  in
  String.concat "\n" (List.map strip_line lines)

type code_token = Word of string | Less

(* Word/punctuation scan over the stripped code: words keep letters,
   digits and hyphens (underscores fold to hyphens, matching the lexer
   fold of [EMPTY-MAP]); every other character is a boundary, with [<]
   kept as its own token for the [MAP<] type phrase. *)
let tokenize_code code =
  let length = String.length code in
  let tokens = ref [] in
  let buffer = Buffer.create 16 in
  let flush () =
    let word = Buffer.contents buffer in
    Buffer.clear buffer;
    if word <> "" && word <> "_" then tokens := Word word :: !tokens
  in
  let index = ref 0 in
  while !index < length do
    let ch = code.[!index] in
    let dash = if ch = '_' then '-' else Char.uppercase_ascii ch in
    if (dash >= 'A' && dash <= 'Z') || (dash >= '0' && dash <= '9')
       || dash = '-' then
      Buffer.add_char buffer dash
    else begin
      flush ();
      if ch = '<' then tokens := Less :: !tokens
    end;
    incr index
  done;
  flush ();
  List.rev !tokens

let claims_source ~filename:_ ~source =
  let tokens = tokenize_code (code_text source) in
  let rec scan = function
    | Word "LEDGER" :: Word _ :: Word "AS" :: Word "MAP" :: Less :: _ -> true
    | Word "LEDGER" :: Word "AS" :: Word "MAP" :: Less :: _ -> true
    | Word "INITIAL" :: Word "EMPTY-MAP" :: _ -> true
    | _ :: rest -> scan rest
    | [] -> false
  in
  scan tokens

let claims_composition_source ~filename ~source =
  claims_source ~filename ~source
  && Midnight_privacy_check.claims_source ~filename ~source

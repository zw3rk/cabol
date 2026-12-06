module M = Cabol_midnight.Map_input
module C = Cabol_midnight.Checked_input
module S = Midnight_map_syntax

(* Native-name normalization shared with the typed boundaries, so
   shadow/collision checks agree with Map_input.check. *)
let compact_name = Cabol_midnight.Checked_input.compact_name

type result =
  | Outside_subset
  | Invalid of M.diagnostic list
  | Checked of M.checked

let claims_source = S.claims_source

let convert_span (span : S.span) : M.span =
  { filename = span.filename; line_start = span.line_start;
    col_start = span.col_start; line_end = span.line_end;
    col_end = span.col_end }

let to_common_diagnostic (diagnostic : M.diagnostic) : C.diagnostic =
  let span = diagnostic.M.span in
  { C.code = diagnostic.M.code; message = diagnostic.M.message;
    span =
      { C.filename = span.M.filename; line_start = span.M.line_start;
        col_start = span.M.col_start; line_end = span.M.line_end;
        col_end = span.M.col_end } }

let expr_span = function
  | S.Int (_, span) | S.Backtick (_, span) | S.Name (_, span)
  | S.Apply { span; _ } -> span

type lambda_kind = Store | StoreUnit | Adjust of M.adjustment | Read

(* The real action/key/value spans: the parser retains each expression
   span, so provenance points at the used cell and key, not the whole
   lambda. Store-only fields live in the write action; the tail map-read key
   and tail spans are shared by both kinds. *)
type action_spans = {
  action_span : S.span;
  key_span : S.span;
  value_span : S.span;
}

(* Structurally resolved lambda: parameter names, the disclosed map-write
   action (store only), the key/value parameter names, and the real
   effect spans above. IDs are assigned per entry later, so a lambda
   may serve repeated entries. *)
type resolved_lambda = {
  lambda : S.lambda;
  kind : lambda_kind;
  key_param : string;
  value_param : string option;
  action : string option;
  action_spans : action_spans option;
  tail_read_key_span : S.span;
  tail_span : S.span;
}

let check (program : S.program) =
  if program.S.import_symbol <> "MidnightV1" then Outside_subset
  else
    let errors = ref [] in
    let fail span code message =
      errors := { M.code; message; span = convert_span span } :: !errors
    in
    let counter = ref 0 in
    let fresh_id () =
      let ordinal = !counter in
      incr counter;
      { M.frontend = "karda"; ordinal }
    in
    (* One source namespace for top-level declarations and lambdas:
       a mapEntry names its lambda, so collisions would resolve
       ambiguously. *)
    let seen_names = Hashtbl.create 32 in
    let claim_name name span what =
      if Hashtbl.mem seen_names name then
        fail span "KARDA-MIDNIGHT-MAP-DUPLICATE"
          ("Duplicate " ^ what ^ " " ^ name)
      else Hashtbl.add seen_names name ()
    in
    List.iter (fun (decl : S.top_declaration) ->
      claim_name decl.S.name decl.S.name_span "declaration") program.S.declarations;
    List.iter (fun (lambda : S.lambda) ->
      claim_name lambda.S.name lambda.S.name_span "lambda") program.S.lambdas;
    let find_lambda name =
      List.find_opt (fun (lambda : S.lambda) -> lambda.S.name = name) program.S.lambdas
    in
    (* Exactly one initially empty public ledger map. *)
    let ledger_decls = List.filter (fun (decl : S.top_declaration) ->
      decl.S.combinator = "ledgerMap" || decl.S.combinator = "ledgerFieldMap") program.S.declarations in
    let ledger_symbol = ref None in
    let ledger_span = ref program.S.span in
    let is_field_ledger = ref false in
    (match ledger_decls with
     | [decl] ->
         ledger_span := decl.S.span;
         if decl.S.module_name <> "MidnightV1" then
           fail decl.S.span "KARDA-MIDNIGHT-MAP-LEDGER"
             "The ledger map must use MidnightV1.ledgerMap";
         if decl.S.combinator = "ledgerFieldMap" then is_field_ledger := true;
         (match decl.S.args with
          | [S.Backtick (cell, _); S.Apply { module_name; combinator; args; span = _ }]
            when module_name = "MidnightV1" && combinator = "emptyMap" && args = [] ->
              if decl.S.name <> cell then
                fail decl.S.span "KARDA-MIDNIGHT-MAP-CELL"
                  "The ledgerMap binding name must match its ledger cell symbol";
              ledger_symbol := Some cell
          | [S.Backtick _; _] ->
              fail decl.S.span "KARDA-MIDNIGHT-MAP-LEDGER"
                "The ledger map must start from MidnightV1.emptyMap[]"
          | _ ->
              fail decl.S.span "KARDA-MIDNIGHT-MAP-LEDGER"
                "The ledger map needs exactly a cell symbol and an emptyMap initializer")
     | [] ->
         fail program.S.span "KARDA-MIDNIGHT-MAP-LEDGER"
           "Exactly one MidnightV1.ledgerMap cell is required"
     | _ :: _ ->
         fail program.S.span "KARDA-MIDNIGHT-MAP-LEDGER"
           "Only one public ledger map cell is admitted");
    let cell = match !ledger_symbol with Some cell -> cell | None -> "" in
    (* Every other top-level combinator is classified here; only
       mapEntry survives to entry resolution. *)
    List.iter (fun (decl : S.top_declaration) ->
      if decl.S.combinator <> "ledgerMap" && decl.S.combinator <> "ledgerFieldMap"
         && decl.S.combinator <> "mapEntry" then begin
        if decl.S.module_name <> "MidnightV1" then
          fail decl.S.span "KARDA-MIDNIGHT-MAP-COMBINATOR"
            ("Declaration " ^ decl.S.name ^ " must use a MidnightV1 combinator")
        else
          fail decl.S.span "KARDA-MIDNIGHT-MAP-COMBINATOR"
            ("Combinator " ^ decl.S.combinator ^ " is outside the admitted map subset")
      end) program.S.declarations;
    let entry_decls = List.filter (fun (decl : S.top_declaration) ->
      decl.S.combinator = "mapEntry") program.S.declarations in
    (* Resolve one lambda structurally: effect ordering, aliasing,
       disclosure, and same-cell/same-key shape. IDs come later. *)
    let resolve_lambda (lambda : S.lambda) : resolved_lambda option =
      let params = lambda.S.parameters in
      let param_names = List.map fst params in
      let distinct = List.sort_uniq String.compare param_names in
      if List.length distinct <> List.length param_names then begin
        fail lambda.S.span "KARDA-MIDNIGHT-MAP-DUPLICATE"
          ("Lambda " ^ lambda.S.name ^ " repeats a parameter alias");
        None
      end else begin
        let check_cell symbol span =
          if symbol <> cell then
            fail span "KARDA-MIDNIGHT-MAP-CELL"
              "Map effects must target the declared ledger cell"
        in
        let reject_non_reference what = function
          | S.Name _ -> false
          | S.Int (_, span) ->
              fail span "KARDA-MIDNIGHT-MAP-CONSTANT"
                (what ^ " must be a public input reference, not a constant");
              true
          | S.Backtick (_, span) | S.Apply { span; _ } ->
              fail span "KARDA-MIDNIGHT-MAP-COMPUTED"
                (what ^ " must be a plain public input reference");
              true
        in
        match lambda.S.tail with
        | S.Apply { module_name; combinator; args; span = tail_span }
          when module_name = "MidnightV1" && combinator = "insertThenRead" ->
            if List.length params <> 2 then begin
              fail lambda.S.span "KARDA-MIDNIGHT-MAP-ARITY"
                ("Lambda " ^ lambda.S.name ^ " must take exactly a key and a value parameter");
              None
            end else begin
              let key_name = fst (List.nth params 0) in
              let value_name = fst (List.nth params 1) in
              match lambda.S.statements with
              | [{ name = action; value = S.Apply insert; span = bind_span; _ }] ->
                  if List.mem action param_names then
                    fail bind_span "KARDA-MIDNIGHT-MAP-DUPLICATE"
                      ("Action " ^ action ^ " shadows a lambda parameter");
                  if insert.module_name <> "MidnightV1" then begin
                    fail bind_span "KARDA-MIDNIGHT-MAP-COMBINATOR"
                      "The map action must use a MidnightV1 combinator";
                    None
                  end else if not (List.mem insert.combinator
                    ["disclosedInsert"; "disclosedCredit"; "disclosedDebit"]) then begin
                    fail bind_span "KARDA-MIDNIGHT-MAP-DISCLOSURE"
                      "The action must be disclosedInsert, disclosedCredit, or disclosedDebit";
                    None
                  end else if !is_field_ledger && insert.combinator <> "disclosedInsert" then begin
                    fail bind_span "KARDA-MIDNIGHT-MAP-DISCLOSURE"
                      "Field maps admit only disclosedInsert before insertThenRead";
                    None
                  end else begin
                    let action_kind = match insert.combinator with
                      | "disclosedInsert" -> Store
                      | "disclosedCredit" -> Adjust M.Credit
                      | _ -> Adjust M.Debit in
                    (match insert.args with
                     | [S.Backtick (target, target_span); key; value] ->
                         check_cell target target_span;
                         let bad = ref false in
                         if reject_non_reference "The action key" key then bad := true;
                         if reject_non_reference "The action value/amount" value then bad := true;
                         let key_ok = match key with
                           | S.Name (name, span) ->
                               if name <> key_name then begin
                                 fail span "KARDA-MIDNIGHT-MAP-KEY"
                                   "The action key must be the lambda key parameter";
                                 false
                               end else true
                           | _ -> false in
                         let value_ok = match value with
                           | S.Name (name, span) ->
                               if name <> value_name then begin
                                 fail span "KARDA-MIDNIGHT-MAP-VALUE"
                                   "The action value/amount must be the lambda value parameter";
                                 false
                               end else true
                           | _ -> false in
                         if !bad || not key_ok || not value_ok then None
                         else begin
                           match args with
                           | [S.Name (used, used_span); S.Backtick (read_cell, read_span); read_key] ->
                               check_cell read_cell read_span;
                               if used <> action then begin
                                 fail used_span "KARDA-MIDNIGHT-MAP-ACTION"
                                   "insertThenRead must consume its disclosed map write action";
                                 None
                               end else if reject_non_reference "The read key" read_key then None
                               else begin
                                 match read_key with
                                 | S.Name (name, span) ->
                                     if name <> key_name then begin
                                       fail span "KARDA-MIDNIGHT-MAP-KEY"
                                         "insertThenRead must read back the inserted key";
                                       None
                                     end else
                                       Some { lambda; kind = action_kind; key_param = key_name;
                                              value_param = Some value_name; action = Some action;
                                              action_spans = Some { action_span = insert.span;
                                                key_span = expr_span key;
                                                value_span = expr_span value };
                                              tail_read_key_span = expr_span read_key;
                                              tail_span }
                                 | _ -> None
                               end
                           | _ ->
                               fail tail_span "KARDA-MIDNIGHT-MAP-ARITY"
                                 "insertThenRead needs exactly the write action, the cell, and the key";
                               None
                         end
                     | _ ->
                         fail bind_span "KARDA-MIDNIGHT-MAP-ARITY"
                           "disclosed map write needs exactly the cell, the key, and the value/amount";
                         None)
                  end
              | _ ->
                  fail lambda.S.span "KARDA-MIDNIGHT-MAP-EXTRA"
                    ("Lambda " ^ lambda.S.name ^
                     " must hold exactly one disclosed map write action before its tail read");
                  None
            end
        | S.Apply { module_name; combinator; args; span = tail_span }
          when module_name = "MidnightV1" && combinator = "mapRead" ->
            if List.length params <> 1 then begin
              fail lambda.S.span "KARDA-MIDNIGHT-MAP-ARITY"
                ("Lambda " ^ lambda.S.name ^ " must take exactly a key parameter");
              None
            end else if lambda.S.statements <> [] then begin
              fail lambda.S.span "KARDA-MIDNIGHT-MAP-EXTRA"
                ("Lambda " ^ lambda.S.name ^ " is a readonly read and takes no actions");
              None
            end else begin
              let key_name = fst (List.hd params) in
              match args with
              | [S.Backtick (target, target_span); key] ->
                  check_cell target target_span;
                  if reject_non_reference "The read key" key then None
                  else begin
                    match key with
                    | S.Name (name, span) ->
                        if name <> key_name then begin
                          fail span "KARDA-MIDNIGHT-MAP-KEY"
                            "The map read must use the lambda key parameter";
                          None
                        end else
                          Some { lambda; kind = Read; key_param = key_name;
                                 value_param = None; action = None; action_spans = None;
                                 tail_read_key_span = expr_span key;
                                 tail_span }
                    | _ -> None
                  end
              | _ ->
                  fail tail_span "KARDA-MIDNIGHT-MAP-ARITY"
                    "mapRead needs exactly the cell and the key";
                  None
            end
        | S.Apply { module_name; combinator; args; span = tail_span }
          when module_name = "MidnightV1" && combinator = "disclosedInsert" && !is_field_ledger ->
            if List.length params <> 2 then begin
              fail lambda.S.span "KARDA-MIDNIGHT-MAP-ARITY"
                ("Lambda " ^ lambda.S.name ^ " must take exactly a key and a value parameter");
              None
            end else if lambda.S.statements <> [] then begin
              fail lambda.S.span "KARDA-MIDNIGHT-MAP-EXTRA"
                ("Lambda " ^ lambda.S.name ^
                 " is a standalone Field insert with no action bindings");
              None
            end else begin
              let key_name = fst (List.nth params 0) in
              let value_name = fst (List.nth params 1) in
              match args with
              | [S.Backtick (target, target_span); key; value] ->
                  check_cell target target_span;
                  let bad = ref false in
                  if reject_non_reference "The action key" key then bad := true;
                  if reject_non_reference "The action value" value then bad := true;
                  let key_ok = match key with
                    | S.Name (name, span) ->
                        if name <> key_name then begin
                          fail span "KARDA-MIDNIGHT-MAP-KEY"
                            "The action key must be the lambda key parameter";
                          false
                        end else true
                    | _ -> false in
                  let value_ok = match value with
                    | S.Name (name, span) ->
                        if name <> value_name then begin
                          fail span "KARDA-MIDNIGHT-MAP-VALUE"
                            "The action value must be the lambda value parameter";
                          false
                        end else true
                    | _ -> false in
                  if !bad || not key_ok || not value_ok then None
                  else
                    Some { lambda; kind = StoreUnit; key_param = key_name;
                           value_param = Some value_name; action = None;
                           action_spans = Some { action_span = tail_span;
                             key_span = expr_span key;
                             value_span = expr_span value };
                           tail_read_key_span = expr_span key;
                           tail_span }
              | _ ->
                  fail tail_span "KARDA-MIDNIGHT-MAP-ARITY"
                    "disclosedInsert needs exactly the cell, the key, and the value";
                  None
            end
        | S.Apply { module_name; combinator; args; span = tail_span }
          when module_name = "MidnightV1" && combinator = "disclosedStore" && not !is_field_ledger ->
            if List.length params <> 2 then begin
              fail lambda.S.span "KARDA-MIDNIGHT-MAP-ARITY"
                ("Lambda " ^ lambda.S.name ^ " must take exactly a key and a value parameter");
              None
            end else if lambda.S.statements <> [] then begin
              fail lambda.S.span "KARDA-MIDNIGHT-MAP-EXTRA"
                ("Lambda " ^ lambda.S.name ^
                 " is a standalone Uint64 store with no action bindings");
              None
            end else begin
              let key_name = fst (List.nth params 0) in
              let value_name = fst (List.nth params 1) in
              match args with
              | [S.Backtick (target, target_span); key; value] ->
                  check_cell target target_span;
                  let bad = ref false in
                  if reject_non_reference "The action key" key then bad := true;
                  if reject_non_reference "The action value" value then bad := true;
                  let key_ok = match key with
                    | S.Name (name, span) ->
                        if name <> key_name then begin
                          fail span "KARDA-MIDNIGHT-MAP-KEY"
                            "The action key must be the lambda key parameter";
                          false
                        end else true
                    | _ -> false in
                  let value_ok = match value with
                    | S.Name (name, span) ->
                        if name <> value_name then begin
                          fail span "KARDA-MIDNIGHT-MAP-VALUE"
                            "The action value must be the lambda value parameter";
                          false
                        end else true
                    | _ -> false in
                  if !bad || not key_ok || not value_ok then None
                  else
                    Some { lambda; kind = StoreUnit; key_param = key_name;
                           value_param = Some value_name; action = None;
                           action_spans = Some { action_span = tail_span;
                             key_span = expr_span key;
                             value_span = expr_span value };
                           tail_read_key_span = expr_span key;
                           tail_span }
              | _ ->
                  fail tail_span "KARDA-MIDNIGHT-MAP-ARITY"
                    "disclosedStore needs exactly the cell, the key, and the value";
                  None
            end
        | S.Apply { module_name; combinator; span = tail_span; _ }
          when module_name = "MidnightV1" && combinator = "insert" && !is_field_ledger ->
            fail tail_span "KARDA-MIDNIGHT-MAP-DISCLOSURE"
              "Standalone Field inserts use disclosedInsert";
            None
        | S.Apply { module_name; combinator; span = tail_span; _ }
          when module_name = "MidnightV1" && combinator = "store" && not !is_field_ledger ->
            fail tail_span "KARDA-MIDNIGHT-MAP-DISCLOSURE"
              "Standalone map stores use disclosedStore";
            None
        | S.Apply { module_name; combinator; span = tail_span; _ } ->
            if module_name <> "MidnightV1" then
              fail tail_span "KARDA-MIDNIGHT-MAP-COMBINATOR"
                ("Lambda " ^ lambda.S.name ^ " must end in a MidnightV1 map combinator")
            else if combinator = "fetchWitness" || combinator = "persistentHash"
                    || combinator = "disclosedWrite" || combinator = "seq3" then
              fail tail_span "KARDA-MIDNIGHT-MAP-PRIVATE"
                ("Combinator " ^ combinator ^ " belongs to another frontend slice")
            else
              fail tail_span "KARDA-MIDNIGHT-MAP-READ"
                ("Lambda " ^ lambda.S.name ^
                 " must end in MidnightV1.insertThenRead or MidnightV1.mapRead");
            None
        | other ->
            fail (expr_span other) "KARDA-MIDNIGHT-MAP-READ"
              ("Lambda " ^ lambda.S.name ^ " must end in a map read");
            None
      end
    in
    (* Lambdas referenced by entries resolve structurally here; a
       lambda no entry uses is dead source. *)
    let resolved = Hashtbl.create 8 in
    List.iter (fun (lambda : S.lambda) ->
      match resolve_lambda lambda with
      | Some entry -> Hashtbl.add resolved lambda.S.name entry
      | None -> ()) program.S.lambdas;
    (* Entry binders: typed public inputs scoped to one entry. *)
    let resolve_binders entry_span (params_expr : S.expression) =
      match params_expr with
      | S.Apply { module_name; combinator; args; span } ->
          if module_name <> "MidnightV1" || combinator <> "params" then begin
            fail span "KARDA-MIDNIGHT-MAP-PARAMS"
              "The entry must list its inputs in MidnightV1.params";
            None
          end else begin
            let binders = ref [] in
            let ok = ref true in
            List.iter (function
              | S.Apply { module_name; combinator; args = [S.Backtick (name, name_span)]; span = binder_span } ->
                  if module_name <> "MidnightV1" then begin
                    fail binder_span "KARDA-MIDNIGHT-MAP-COMBINATOR"
                      "Entry inputs must use MidnightV1 input binders";
                    ok := false
                  end else if combinator = "publicBytes32" then
                    binders := (name, M.Bytes32, name_span) :: !binders
                  else if combinator = "publicUint64" then
                    binders := (name, M.Uint64, name_span) :: !binders
                  else if combinator = "publicField" then
                    binders := (name, M.Field, name_span) :: !binders
                  else if (String.length combinator > 11
                           && String.sub combinator 0 11 = "publicBytes")
                          || (String.length combinator > 10
                              && String.sub combinator 0 10 = "publicUint") then begin
                    fail binder_span "KARDA-MIDNIGHT-MAP-WIDTH"
                      ("Only publicBytes32 keys and publicUint64 values are admitted, got "
                       ^ combinator);
                    ok := false
                  end else if combinator = "ledgerParam" || combinator = "publicBoolean" then begin
                    fail binder_span "KARDA-MIDNIGHT-MAP-TYPE"
                      ("Combinator " ^ combinator ^ " belongs to another frontend slice");
                    ok := false
                  end else begin
                    fail binder_span "KARDA-MIDNIGHT-MAP-TYPE"
                      ("Unknown entry input binder " ^ combinator);
                    ok := false
                  end
              | S.Apply { span = binder_span; _ } ->
                  fail binder_span "KARDA-MIDNIGHT-MAP-PARAMS"
                    "Each entry input names exactly one backtick parameter";
                  ok := false
              | other ->
                  fail (expr_span other) "KARDA-MIDNIGHT-MAP-PARAMS"
                    "Each entry input must apply a MidnightV1 input binder";
                  ok := false) args;
            if not !ok then None
            else begin
              let binders = List.rev !binders in
              let names = List.map (fun (name, _, _) -> name) binders in
              if List.length (List.sort_uniq String.compare names) <> List.length names then begin
                fail entry_span "KARDA-MIDNIGHT-MAP-DUPLICATE"
                  "Entry inputs must have distinct aliases";
                None
              end else if List.exists (fun name ->
                  compact_name name = compact_name cell) names then begin
                fail entry_span "KARDA-MIDNIGHT-MAP-DUPLICATE"
                  "Entry inputs cannot shadow the ledger map";
                None
              end else Some binders
            end
          end
      | other ->
          fail (expr_span other) "KARDA-MIDNIGHT-MAP-PARAMS"
            "The entry must list its inputs in MidnightV1.params";
          None
    in
    let map_id = fresh_id () in
    let declarations = ref [] in
    let exported = Hashtbl.create 8 in
    let export_symbols = Hashtbl.create 8 in
    List.iter (fun (decl : S.top_declaration) ->
      if decl.S.module_name <> "MidnightV1" then
        fail decl.S.span "KARDA-MIDNIGHT-MAP-COMBINATOR"
          ("Entry binder " ^ decl.S.name ^ " must use MidnightV1.mapEntry")
      else begin
        match decl.S.args with
        | [S.Backtick (symbol, symbol_span); S.Name (lambda_name, lambda_span); params_expr] ->
            if compact_name symbol = compact_name cell && cell <> "" then
              fail symbol_span "KARDA-MIDNIGHT-MAP-DUPLICATE"
                "The entry symbol cannot shadow the ledger map";
            (match find_lambda lambda_name with
             | None ->
                 fail lambda_span "KARDA-MIDNIGHT-MAP-REFERENCE"
                   ("Entry binder " ^ decl.S.name ^ " names an unknown lambda " ^ lambda_name)
             | Some _ -> ());
            (match Hashtbl.find_opt resolved lambda_name with
             | None -> ()
             | Some resolved_lambda ->
                 (match resolve_binders decl.S.span params_expr with
                  | None -> ()
                  | Some binders ->
                      let got = List.map (fun (_, typ, _) -> typ) binders in
                      let arity_ok = match resolved_lambda.kind with
                        | Store when !is_field_ledger -> got = [M.Bytes32; M.Field]
                        | Store | Adjust _ -> got = [M.Bytes32; M.Uint64]
                        | StoreUnit ->
                            if !is_field_ledger then
                              got = [M.Bytes32; M.Field] || got = [M.Field; M.Bytes32]
                            else
                              got = [M.Bytes32; M.Uint64]
                        | Read -> got = [M.Bytes32] in
                      if not arity_ok then
                        fail decl.S.span "KARDA-MIDNIGHT-MAP-ARITY"
                          (match resolved_lambda.kind with
                           | Store when !is_field_ledger ->
                               "A Field store entry takes exactly a Bytes32 key and a Field value in key, value order"
                           | Store -> "A store entry takes exactly a Bytes32 key and a Uint64 value"
                           | StoreUnit ->
                               if !is_field_ledger then
                                 "A Field store entry takes exactly a Bytes32 key and a Field value"
                               else
                                 "A standalone store entry takes exactly a Bytes32 key and a Uint64 value"
                           | Adjust _ -> "An adjustment entry takes exactly a Bytes32 key and a Uint64 amount"
                           | Read -> "A read entry takes exactly a Bytes32 key")
                      else begin
                        let binder_ids = List.map (fun (name, typ, name_span) ->
                          let id = fresh_id () in
                          let declaration = { M.id; name; value_type = typ;
                            storage = M.Public_argument; initial_value = M.No_initial_value;
                            source_metadata = None; span = convert_span name_span } in
                          declarations := declaration :: !declarations;
                          (name, id)) binders in
                        let lookup name =
                          match List.assoc_opt name binder_ids with
                          | Some id -> Some id
                          | None ->
                              fail decl.S.span "KARDA-MIDNIGHT-MAP-REFERENCE"
                                ("Lambda parameter " ^ name ^ " has no matching entry input");
                              None in
                        (match lookup resolved_lambda.key_param,
                               (match resolved_lambda.value_param with
                                | None -> Some None
                                | Some value_name ->
                                    (match lookup value_name with
                                     | Some id -> Some (Some id)
                                     | None -> None)) with
                         | Some key_id, Some value_id ->
                             let entry_arguments = match value_id with
                               | None -> [key_id] | Some id -> [key_id; id] in
                             let entry_id = fresh_id () in
                             (* Keys and values resolve by declaration ID,
                                never by spelling; every span below is the
                                real source span the parser retained. A Field
                                ledger returns Field reads; Uint64 ledgers
                                keep their Uint64 reads. *)
                             let return_read () =
                               let tail_span = convert_span resolved_lambda.tail_span in
                               let read = M.Map_read { map = map_id;
                                 key = M.Reference
                                   (key_id, convert_span resolved_lambda.tail_read_key_span);
                                 span = tail_span } in
                               if !is_field_ledger then
                                 M.Return_field { value = read; span = tail_span }
                               else
                                 M.Return_uint64 { value = read; span = tail_span } in
                             let effects = match resolved_lambda.kind, value_id with
                               | StoreUnit, Some value_arg ->
                                   (match resolved_lambda.action_spans with
                                    | None ->
                                        fail decl.S.span "KARDA-MIDNIGHT-MAP-ARITY"
                                          "Entry inputs do not match the lambda shape";
                                        []
                                    | Some spans ->
                                        let action_span = convert_span spans.action_span in
                                        let key = M.Reference (key_id, convert_span spans.key_span) in
                                        let value = M.Reference (value_arg, convert_span spans.value_span) in
                                        [M.Insert_disclosed { map = map_id; key; value;
                                          span = action_span }])
                               | Store, Some value_arg ->
                                   (match resolved_lambda.action_spans with
                                    | None ->
                                        fail decl.S.span "KARDA-MIDNIGHT-MAP-ARITY"
                                          "Entry inputs do not match the lambda shape";
                                        []
                                    | Some spans ->
                                        let action_span = convert_span spans.action_span in
                                        let key = M.Reference (key_id, convert_span spans.key_span) in
                                        let value = M.Reference (value_arg, convert_span spans.value_span) in
                                        [M.Insert_disclosed { map = map_id; key; value;
                                          span = action_span };
                                         return_read ()])
                               | Adjust operation, Some value_arg ->
                                   (match resolved_lambda.action_spans with
                                    | None ->
                                        fail decl.S.span "KARDA-MIDNIGHT-MAP-ARITY"
                                          "Entry inputs do not match the lambda shape";
                                        []
                                    | Some spans ->
                                        let action_span = convert_span spans.action_span in
                                        let tail_span = convert_span resolved_lambda.tail_span in
                                        let key = M.Reference (key_id, convert_span spans.key_span) in
                                        let value = M.Reference (value_arg, convert_span spans.value_span) in
                                        [M.Adjust_disclosed { map = map_id; key;
                                          amount = value; operation; span = action_span };
                                         M.Return_uint64 { value = M.Map_read { map = map_id;
                                            key = M.Reference
                                              (key_id, convert_span resolved_lambda.tail_read_key_span);
                                            span = tail_span };
                                            span = tail_span }])
                               | Read, None -> [return_read ()]
                               | _ ->
                                   fail decl.S.span "KARDA-MIDNIGHT-MAP-ARITY"
                                     "Entry inputs do not match the lambda shape";
                                   [] in
                             (match effects with
                              | [] -> ()
                              | _ ->
                                  let entry = { M.id = entry_id; name = symbol;
                                    arguments = entry_arguments; effects;
                                    result_type = (match resolved_lambda.kind with
                                      | StoreUnit -> M.Unit
                                      | Store | Read ->
                                          if !is_field_ledger then M.Field else M.Uint64
                                      | Adjust _ -> M.Uint64);
                                    span = convert_span decl.S.span } in
                                  Hashtbl.add exported decl.S.name
                                    (decl, symbol, entry))
                         | _ -> ())
                      end))
        | _ ->
            fail decl.S.span "KARDA-MIDNIGHT-MAP-ENTRY"
              "mapEntry needs exactly an entry symbol, a lambda, and MidnightV1.params"
      end) entry_decls;
    (* Exports order entries; every binder exports exactly once. *)
    let ordered_entries = ref [] in
    List.iter (fun (export : S.export_decl) ->
      if Hashtbl.mem export_symbols export.S.symbol then
        fail export.S.span "KARDA-MIDNIGHT-MAP-EXPORT"
          ("Export symbol " ^ export.S.symbol ^ " is exported twice")
      else Hashtbl.add export_symbols export.S.symbol ();
      match Hashtbl.find_opt exported export.S.entry_name with
      | None ->
          fail export.S.entry_span "KARDA-MIDNIGHT-MAP-EXPORT"
            ("Export names an unknown map entry " ^ export.S.entry_name)
      | Some (_, symbol, entry) ->
          if export.S.symbol <> symbol then
            fail export.S.symbol_span "KARDA-MIDNIGHT-MAP-EXPORT"
              "The export symbol must match the entry binder symbol";
          if List.exists (fun (entry_name, _) -> entry_name = export.S.entry_name)
              !ordered_entries then
            fail export.S.span "KARDA-MIDNIGHT-MAP-EXPORT"
              ("Map entry " ^ export.S.entry_name ^ " is exported twice")
          else ordered_entries := (export.S.entry_name, entry) :: !ordered_entries)
      program.S.exports;
    List.iter (fun (decl : S.top_declaration) ->
      if not (List.exists (fun (entry_name, _) -> entry_name = decl.S.name)
          !ordered_entries) then
        fail decl.S.span "KARDA-MIDNIGHT-MAP-EXPORT"
          ("Entry binder " ^ decl.S.name ^ " is never exported"))
      entry_decls;
    List.iter (fun (lambda : S.lambda) ->
      let used = List.exists (fun (decl : S.top_declaration) ->
        match decl.S.args with
        | [_; S.Name (name, _); _] -> name = lambda.S.name
        | _ -> false) entry_decls in
      if not used then
        fail lambda.S.span "KARDA-MIDNIGHT-MAP-EXPORT"
          ("Lambda " ^ lambda.S.name ^ " is never used by a map entry"))
      program.S.lambdas;
    (match List.rev !errors with
     | _ :: _ as diagnostics -> Invalid diagnostics
     | [] ->
         if cell = "" then
           Invalid [{ M.code = "KARDA-MIDNIGHT-MAP-LEDGER";
                      message = "Exactly one MidnightV1.ledgerMap cell is required";
                      span = convert_span program.S.span }]
         else begin
           let map_declaration = { M.id = map_id; name = cell;
             value_type = (if !is_field_ledger then M.Map_bytes32_field else M.Map_bytes32_uint64);
             storage = M.Public_ledger;
             initial_value = M.Empty_map; source_metadata = None;
             span = convert_span !ledger_span } in
           let stem =
             let base = Filename.basename program.S.filename in
             try Filename.chop_extension base with Invalid_argument _ -> base
           in
           let contract = { M.frontend = "karda"; name = stem;
             target = M.Midnight_zkir_v1; map = map_id;
             additional_maps = [];
             declarations = map_declaration :: List.rev !declarations;
             entries = List.map snd (List.rev !ordered_entries);
             span = convert_span program.S.span } in
           (match M.check contract with
            | Ok checked -> Checked checked
            | Error diagnostics -> Invalid diagnostics)
         end)

let check_source_base ~filename ~source =
  match S.parse ~filename source with
  | Error diagnostics ->
      Error (List.map (fun (diagnostic : S.diagnostic) ->
        to_common_diagnostic
          { M.code = diagnostic.code; message = diagnostic.message;
            span = convert_span diagnostic.span }) diagnostics)
  | Ok program ->
      (match check program with
       | Checked checked -> Ok checked
       | Invalid diagnostics -> Error (List.map to_common_diagnostic diagnostics)
       | Outside_subset ->
           let span = convert_span program.S.span in
           Error [ to_common_diagnostic
                     { M.code = "KARDA-MIDNIGHT-MAP-OUTSIDE-SUBSET";
                       message = "Karda source is outside the supported Midnight map subset";
                       span } ])

(* The transfer slice has entry-scoped guards and two ordered action
   bindings, so it is resolved from the located privacy grammar directly.
   Every accepted source node contributes to the typed Map_input contract. *)
let check_transfer_source ~filename ~source =
  let module P = Midnight_privacy_syntax in
  let module M = Cabol_midnight.Map_input in
  let module C = Cabol_midnight.Checked_input in
  let to_m (s : P.span) : M.span = { filename=s.filename; line_start=s.line_start;
    col_start=s.col_start; line_end=s.line_end; col_end=s.col_end } in
  let to_c (s : P.span) : C.span = { filename=s.filename; line_start=s.line_start;
    col_start=s.col_start; line_end=s.line_end; col_end=s.col_end } in
  let exception Refuse of P.span * string * string in
  let fail s code message = raise (Refuse (s,code,message)) in
  let refname s = function P.Name(n,_) -> n | _ -> fail s "KARDA-MIDNIGHT-TRANSFER-REFERENCE" "Expected a declared public argument name" in
  let cellname s = function P.Backtick(n,_) -> n | _ -> fail s "KARDA-MIDNIGHT-TRANSFER-CELL" "Expected a quoted map cell name" in
  let cell s expected = function
    | P.Backtick (name,_) when name=expected -> ()
    | _ -> fail s "KARDA-MIDNIGHT-TRANSFER-CELL" ("Expected map cell "^expected) in
  let common_errors ds = List.map (fun (d : M.diagnostic) -> { C.code=d.code; message=d.message;
    span={C.filename=d.span.filename;line_start=d.span.line_start;col_start=d.span.col_start;
          line_end=d.span.line_end;col_end=d.span.col_end} }) ds in
  match P.parse ~filename source with
  | Error _ -> None
  | Ok program ->
    let maps = List.filter (fun (d : P.top_declaration) -> d.combinator="ledgerMap") program.declarations in
    let c4 = List.length maps=1 in
    let c5 = List.length maps=2 in
    let transfer_shape (l : P.lambda) =
      List.exists (function P.Require {condition=P.Not_equal _;_}->true|_->false) l.statements
      || (c5 && List.length l.statements=2) in
    if not (c4 || c5) || not (List.exists transfer_shape program.lambdas) then None
    else
    try
      if List.length program.declarations <> List.length maps + List.length (List.filter (fun (d : P.top_declaration)->d.combinator="mapEntry") program.declarations) then
        fail program.span "KARDA-MIDNIGHT-TRANSFER-DECLARATION" "Only ledgerMap and mapEntry declarations are admitted";
      let map_ids = List.mapi (fun i (d : P.top_declaration) ->
        (match d.args with [P.Backtick (n,_); P.Apply a] when d.module_name="MidnightV1" && a.module_name="MidnightV1" && a.combinator="emptyMap" && a.args=[] && n=d.name -> ()
         | _ -> fail d.span "KARDA-MIDNIGHT-TRANSFER-MAP" "Map cells must bind their symbol to an initially empty map");
        ({M.frontend="karda";ordinal=i}:M.declaration_id),d.name,d) maps in
      let source_map,source_cell,_ = List.hd map_ids in
      let target_map,target_cell,_ = match map_ids with [one]->one|[_;two]->two|_->assert false in
      let map_decls = List.map (fun ((id,name,d) : M.declaration_id * string * P.top_declaration) -> {M.id;name;value_type=M.Map_bytes32_uint64;storage=M.Public_ledger;
        initial_value=M.Empty_map;source_metadata=None;span=to_m d.span}) map_ids in
      let map_entries = List.filter (fun (d : P.top_declaration)->d.combinator="mapEntry") program.declarations in
      let lambdas = program.lambdas in
      let names = List.map (fun (d : P.top_declaration) -> d.name) program.declarations
        @ List.map (fun (l : P.lambda) -> l.name) lambdas in
      let has_duplicates values =
        let rec loop seen = function [] -> false | value::rest -> List.mem value seen || loop (value::seen) rest in
        loop [] values in
      if has_duplicates names then
        fail program.span "KARDA-MIDNIGHT-TRANSFER-DUPLICATE-NAME"
          "Top-level declarations and lambda names must be unique";
      List.iter (fun (d : P.top_declaration) ->
        if d.module_name <> "MidnightV1" then
          fail d.span "KARDA-MIDNIGHT-TRANSFER-ENTRY-MODULE" "mapEntry must use MidnightV1.mapEntry";
        match d.args with
        | [P.Backtick _; P.Name _; P.Apply p]
          when p.module_name = "MidnightV1" && p.combinator = "params" -> ()
        | _ -> fail d.span "KARDA-MIDNIGHT-TRANSFER-ENTRY" "mapEntry has symbol, lambda, and typed params") map_entries;
      let referenced_lambdas = List.filter_map (fun (d : P.top_declaration) ->
        match d.args with [_; P.Name (name,_); _] -> Some name | _ -> None) map_entries in
      if has_duplicates referenced_lambdas
         || List.sort String.compare referenced_lambdas <> List.sort String.compare (List.map (fun (l : P.lambda)->l.name) lambdas) then
        fail program.span "KARDA-MIDNIGHT-TRANSFER-LAMBDA-COVERAGE"
          "Every lambda must resolve from exactly one mapEntry";
      if has_duplicates (List.map (fun (e : P.export_decl) -> e.entry_name) program.exports)
         || has_duplicates (List.map (fun (e : P.export_decl) -> e.symbol) program.exports)
         || List.sort String.compare (List.map (fun (e : P.export_decl) -> e.entry_name) program.exports)
              <> List.sort String.compare (List.map (fun (d : P.top_declaration) -> d.name) map_entries) then
        fail program.span "KARDA-MIDNIGHT-TRANSFER-EXPORT-COVERAGE"
          "Every mapEntry and export symbol must resolve exactly once";
      let transfers = List.filter (fun (l : P.lambda)->transfer_shape l) lambdas in
      let transfer = match transfers with [l]->l|_->fail program.span "KARDA-MIDNIGHT-TRANSFER-ENTRY" "Exactly one transfer entry is admitted" in
      let exports = program.exports in
      if List.length exports<>List.length map_entries || List.length lambdas<>List.length map_entries then
        fail program.span "KARDA-MIDNIGHT-TRANSFER-EXPORT" "Every entry is exported once and has one body";
      let next = ref (List.length map_ids) in
      let fresh () = let id={M.frontend="karda";ordinal= !next} in incr next; id in
      let declarations=ref map_decls and entries=ref [] in
      let map_for name at = match List.find_opt (fun (_,cell,_) -> cell=name) map_ids with Some(id,_,_)->id|None->fail at "KARDA-MIDNIGHT-TRANSFER-CELL" ("Unknown map cell "^name) in
      let params s = function
        | P.Apply a when a.module_name="MidnightV1" && a.combinator="params" -> List.map (function
            | P.Apply b when b.module_name="MidnightV1" && List.length b.args=1 -> (match b.combinator,List.hd b.args with
                | "publicBytes32",P.Backtick(n,at)->n,M.Bytes32,at
                | "publicUint64",P.Backtick(n,at)->n,M.Uint64,at
                | _->fail b.span "KARDA-MIDNIGHT-TRANSFER-PARAM" "Entry inputs are Bytes32 keys and Uint64 amounts")
            | _->fail s "KARDA-MIDNIGHT-TRANSFER-PARAM" "Entry inputs use publicBytes32/publicUint64") a.args
        | _->fail s "KARDA-MIDNIGHT-TRANSFER-PARAM" "Entry parameters use MidnightV1.params" in
      let bind_args binder_list lambda =
        if List.map (fun(n,_,_)->n) binder_list <> List.map fst lambda.P.parameters then
          fail lambda.span "KARDA-MIDNIGHT-TRANSFER-BINDING" "mapEntry parameter names and lambda bindings must match in order";
        List.map (fun(name,typ,at)->let id=fresh() in declarations:= !declarations @ [{M.id;name;value_type=typ;storage=M.Public_argument;
          initial_value=M.No_initial_value;source_metadata=None;span=to_m at}];id) binder_list in
      let args_ref args pos at = try M.Reference(List.nth args pos,to_m at) with _->fail at "KARDA-MIDNIGHT-TRANSFER-ARITY" "Entry is missing an argument" in
      let add_export (ex : P.export_decl) =
        let decl=match List.find_opt(fun(d:P.top_declaration)->d.name=ex.entry_name) map_entries with Some d->d|None->fail ex.span "KARDA-MIDNIGHT-TRANSFER-EXPORT" "Export names an unknown mapEntry" in
        let sym,lname,binders=match decl.args with [P.Backtick(sym,_);P.Name(lname,_);p]->sym,lname,params decl.span p|_->fail decl.span "KARDA-MIDNIGHT-TRANSFER-ENTRY" "mapEntry has symbol, lambda, params" in
        if sym<>ex.symbol then fail ex.span "KARDA-MIDNIGHT-TRANSFER-EXPORT" "Export symbol differs from mapEntry symbol";
        let lambda=match List.find_opt(fun(l:P.lambda)->l.name=lname) lambdas with Some l->l|None->fail decl.span "KARDA-MIDNIGHT-TRANSFER-LAMBDA" "Entry names an unknown lambda" in
        let parameter_names = List.map fst lambda.parameters in
        let local_names = List.filter_map (function P.Bind b -> Some b.name | P.Require _ -> None) lambda.statements in
        let duplicate_names names =
          let rec loop seen = function [] -> false | n::rest -> List.mem n seen || loop (n::seen) rest in
          loop [] names in
        if duplicate_names local_names || List.exists (fun n -> List.mem n parameter_names) local_names then
          fail lambda.span "KARDA-MIDNIGHT-TRANSFER-BINDING-COLLISION"
            "Action bindings must be unique and must not shadow public entry arguments";
        let ids=bind_args binders lambda in
        let emit effects arguments = entries:= !entries @ [{M.id=fresh();name=sym;arguments;effects;result_type=M.Uint64;span=to_m decl.span}] in
        if lambda.name=transfer.name then begin
          if c4 then begin
            if List.map(fun(_,t,_)->t) binders<>[M.Bytes32;M.Bytes32;M.Uint64] then fail decl.span "KARDA-MIDNIGHT-TRANSFER-ARITY" "C4 inputs are source Bytes32, target Bytes32, amount Uint64";
            match lambda.statements with
            | [P.Require {code;condition=P.Not_equal(P.Name(src,src_at),P.Name(dst,dst_at),_);span=guard_at};P.Bind debit;P.Bind credit] ->
              let sc,sk,sa,sw=match debit.value with P.Apply a when a.module_name="MidnightV1"&&a.combinator="disclosedDebit"->(match a.args with [c;k;v]->c,k,v,a.span|_->fail a.span "KARDA-MIDNIGHT-TRANSFER-ACTION" "Debit takes cell,key,amount")|_->fail debit.span "KARDA-MIDNIGHT-TRANSFER-ACTION" "Transfer starts with disclosedDebit" in
              let tc,tk,ta,tw=match credit.value with P.Apply a when a.module_name="MidnightV1"&&a.combinator="disclosedCredit"->(match a.args with [c;k;v]->c,k,v,a.span|_->fail a.span "KARDA-MIDNIGHT-TRANSFER-ACTION" "Credit takes cell,key,amount")|_->fail credit.span "KARDA-MIDNIGHT-TRANSFER-ACTION" "Transfer ends with disclosedCredit" in
              cell sw source_cell sc; cell tw source_cell tc;
              let parameter_names = List.map fst lambda.parameters in
              if List.length parameter_names <> 3 || src <> List.nth parameter_names 0 || dst <> List.nth parameter_names 1
                 || refname sw sk<>src || refname tw tk<>dst
                 || refname sw sa<>List.nth parameter_names 2 || refname tw ta<>List.nth parameter_names 2 then
                fail guard_at "KARDA-MIDNIGHT-TRANSFER-BINDING" "Guard, debit, credit, and amount must use their declared public arguments in capability order";
              let rspan=match lambda.tail with P.Apply a when a.module_name="MidnightV1"&&a.combinator="mapRead"->(match a.args with [c;k]->cell a.span source_cell c;if refname a.span k<>dst then fail a.span "KARDA-MIDNIGHT-TRANSFER-RETURN" "Transfer returns the target key";a.span|_->fail a.span "KARDA-MIDNIGHT-TRANSFER-RETURN" "mapRead takes cell,key")|_->fail lambda.span "KARDA-MIDNIGHT-TRANSFER-RETURN" "Transfer returns the target map value" in
              let rejection : M.rejection={code;message="Source and target keys must differ";span=to_m guard_at} in
              let src_ref=args_ref ids 0 src_at and dst_ref=args_ref ids 1 dst_at and amount=args_ref ids 2 (let _,_,s=List.nth binders 2 in s) in
              emit [M.Transfer_disclosed{map=source_map;source_key=src_ref;target_key=dst_ref;amount;same_key_rejection=rejection;span=to_m sw};
                M.Return_uint64{value=M.Map_read{map=source_map;key=dst_ref;span=to_m rspan};span=to_m rspan}] ids
            | _->fail lambda.span "KARDA-MIDNIGHT-TRANSFER-SHAPE" "C4 sequence is rejecting inequality, source debit, target credit, target read"
          end else begin
            if List.map(fun(_,t,_)->t) binders<>[M.Bytes32;M.Uint64] then fail decl.span "KARDA-MIDNIGHT-CROSS-CELL-ARITY" "C5 inputs are one Bytes32 key and one Uint64 amount";
            match lambda.statements with
            | [P.Bind {value=dv;span=ds;_};P.Bind {value=cv;span=cs;_}] ->
              let action expected value span=match value with P.Apply a when a.module_name="MidnightV1"&&a.combinator=expected->(match a.args with [c;k;v]->c,k,v,a.span|_->fail a.span "KARDA-MIDNIGHT-CROSS-CELL-ACTION" "Action takes cell,key,amount")|_->fail span "KARDA-MIDNIGHT-CROSS-CELL-ACTION" ("Expected "^expected) in
              let sc,sk,sa,sw=action "disclosedDebit" dv ds and tc,tk,ta,tw=action "disclosedCredit" cv cs in
              cell sw source_cell sc;cell tw target_cell tc;
              let key_name=fst(List.hd lambda.parameters) and amount_name=fst(List.nth lambda.parameters 1) in
              if refname sw sk<>key_name||refname tw tk<>key_name||refname sw sa<>amount_name||refname tw ta<>amount_name then fail lambda.span "KARDA-MIDNIGHT-CROSS-CELL-BINDING" "Both ordered writes use the same public key and amount";
              let rspan=match lambda.tail with P.Apply a when a.module_name="MidnightV1"&&a.combinator="mapRead"->(match a.args with [c;k]->cell a.span target_cell c;if refname a.span k<>key_name then fail a.span "KARDA-MIDNIGHT-CROSS-CELL-RETURN" "Return uses the target map and shared key";a.span|_->fail a.span "KARDA-MIDNIGHT-CROSS-CELL-RETURN" "mapRead takes cell,key")|_->fail lambda.span "KARDA-MIDNIGHT-CROSS-CELL-RETURN" "Cross-cell transfer returns the target map value" in
              let key=args_ref ids 0 (let _,_,s=List.hd binders in s) and amount=args_ref ids 1 (let _,_,s=List.nth binders 1 in s) in
              emit [M.Cross_cell_transfer_disclosed{source_map;target_map;key;amount;span=to_m sw};M.Return_uint64{value=M.Map_read{map=target_map;key;span=to_m rspan};span=to_m rspan}] ids
            | _->fail lambda.span "KARDA-MIDNIGHT-CROSS-CELL-SHAPE" "C5 sequence is source debit, target credit, target read"
          end
        end else begin
          match lambda.statements,lambda.tail,binders with
          | [P.Bind b],P.Apply tail,[_;_] when tail.module_name="MidnightV1"&&tail.combinator="insertThenRead" ->
            let c,k,v,where=match b.value with P.Apply a when a.module_name="MidnightV1"&&a.combinator="disclosedInsert"->(match a.args with [c;k;v]->c,k,v,a.span|_->fail a.span "KARDA-MIDNIGHT-MAP-SEED" "Seed takes cell,key,value")|_->fail b.span "KARDA-MIDNIGHT-MAP-SEED" "Seed uses disclosedInsert" in
            let cname=cellname where c in let mid=map_for cname where in
            if refname where k<>fst(List.hd lambda.parameters)||refname where v<>fst(List.nth lambda.parameters 1) then fail where "KARDA-MIDNIGHT-MAP-SEED" "Seed binds key and value arguments";
            (match tail.args with [P.Name(n,_);cell_arg;key_arg] when n=b.name->cell tail.span cname cell_arg;if refname tail.span key_arg<>fst(List.hd lambda.parameters) then fail tail.span "KARDA-MIDNIGHT-MAP-SEED" "Seed returns its key"|_->fail tail.span "KARDA-MIDNIGHT-MAP-SEED" "insertThenRead consumes the seed action and key");
            let key=args_ref ids 0 (let _,_,s=List.hd binders in s) and value=args_ref ids 1 (let _,_,s=List.nth binders 1 in s) in
            emit [M.Insert_disclosed{map=mid;key;value;span=to_m where};M.Return_uint64{value=M.Map_read{map=mid;key;span=to_m tail.span};span=to_m tail.span}] ids
          | [],P.Apply tail,[_] when tail.module_name="MidnightV1"&&tail.combinator="mapRead" ->
            (match tail.args with [c;k]->let cname=cellname tail.span c in let mid=map_for cname tail.span in if refname tail.span k<>fst(List.hd lambda.parameters) then fail tail.span "KARDA-MIDNIGHT-MAP-READ" "Read uses its key argument";let key=args_ref ids 0 (let _,_,s=List.hd binders in s) in emit [M.Return_uint64{value=M.Map_read{map=mid;key;span=to_m tail.span};span=to_m tail.span}] ids|_->fail tail.span "KARDA-MIDNIGHT-MAP-READ" "mapRead takes cell,key")
          | _->fail lambda.span "KARDA-MIDNIGHT-TRANSFER-ENTRY" "Other entries are one insert/read or one map read"
        end
      in
      List.iter add_export exports;
      let contract : M.contract={frontend="karda";name=(try Filename.chop_extension(Filename.basename filename) with _->Filename.basename filename);
        target=M.Midnight_zkir_v1;map=source_map;additional_maps=(if c5 then [target_map] else []);
        declarations= !declarations;entries= !entries;span=to_m program.span} in
      Some (match M.check contract with Ok checked->Ok checked|Error ds->Error(common_errors ds))
    with Refuse (s,code,message)->Some(Error[{C.code;message;span=to_c s}])

let check_source ~filename ~source =
  match check_transfer_source ~filename ~source with
  | Some checked -> checked
  | None -> check_source_base ~filename ~source

(* C3 parses the full source with the richer located privacy grammar, then
   admits only the one privacy prelude attached to a map debit.  The map
   projection below is constructed only after validating every statement;
   no source effect is discarded to make an otherwise invalid entry pass. *)
let claims_composition_source ~filename ~source =
  (* C3 composition is selected by its declared witness callback. Generic
     map disclosure and require guards remain in the map frontend. *)
  let has_callback = match Midnight_lex.lex source with
    | Error _ -> false
    | Ok tokens -> List.exists (function
        | { Midnight_lex.tok = Midnight_lex.TIdent "witnessCallback32"; _ } -> true
        | _ -> false) tokens in
  has_callback
  && Midnight_map_syntax.claims_source ~filename ~source

let check_c3_composition_source ~filename ~source =
  let module P = Midnight_privacy_syntax in
  let module PI = Cabol_midnight.Privacy_input in
  let module MPI = Cabol_midnight.Map_privacy_input in
  let module MI = Cabol_midnight.Map_input in
  let module CI = Cabol_midnight.Checked_input in
  let checked_span (s : P.span) : CI.span = {
    CI.filename = s.filename; line_start = s.line_start; col_start = s.col_start;
    line_end = s.line_end; col_end = s.col_end } in
  let pspan (s : P.span) : PI.span = {
    PI.filename = s.filename; line_start = s.line_start; col_start = s.col_start;
    line_end = s.line_end; col_end = s.col_end } in
  let sspan (s : P.span) : S.span = {
    S.filename = s.filename; line_start = s.line_start; col_start = s.col_start;
    line_end = s.line_end; col_end = s.col_end } in
  let diagnostic span code message =
    Error [{ CI.code; message; span = checked_span span }]
  in
  let exception Refusal of P.span * string * string in
  match P.parse ~filename source with
  | Error (d :: _) -> Error [{ CI.code = d.code; message = d.message; span = checked_span d.span }]
  | Error [] -> Error []
  | Ok program ->
    let rec map_expr = function
      | P.Int (n, s) -> S.Int (string_of_int n, sspan s)
      | P.Backtick (n, s) -> S.Backtick (n, sspan s)
      | P.Name (n, s) -> S.Name (n, sspan s)
      | P.Apply a -> S.Apply { module_name = a.module_name; combinator = a.combinator;
                               args = List.map map_expr a.args; span = sspan a.span }
      | P.Bool (_, s) | P.String (_, s) | P.And (_, _, s) | P.Or (_, _, s)
      | P.Equal (_, _, s) | P.Not_equal (_, _, s) | P.Index (_, _, s) ->
          raise (Refusal (s, "KARDA-C3-MAP-EXPRESSION", "Unsupported expression in a map declaration or operation"))
    in
    let map_declarations = List.filter_map (fun (d : P.top_declaration) ->
      if List.mem d.combinator ["ledgerMap"; "ledgerFieldMap"; "mapEntry"] then
            Some ({ S.name = d.name; name_span = sspan d.name_span; module_name = d.module_name;
                    combinator = d.combinator; args = List.map map_expr d.args; span = sspan d.span } : S.top_declaration)
      else None) program.declarations in
    let map_lambdas = List.map (fun (l : P.lambda) ->
      let statements = List.filter_map (function
        | P.Bind b ->
            (match b.value with
             | P.Apply { combinator = ("disclosedInsert" | "disclosedCredit" | "disclosedDebit"); _ } ->
                 Some ({ S.name = b.name; name_span = sspan b.name_span; value = map_expr b.value;
                         span = sspan b.span } : S.binding)
             | _ -> None)
        | P.Require _ -> None) l.statements in
      ({ S.name = l.name; name_span = sspan l.name_span;
         parameters = List.map (fun (n, at) -> n, sspan at) l.parameters;
         statements; tail = map_expr l.tail; span = sspan l.span } : S.lambda)) program.lambdas in
    let map_program : S.program = {
      filename = program.filename; import_symbol = program.import_symbol;
      import_span = sspan program.import_span; declarations = map_declarations;
      lambdas = map_lambdas;
      exports = List.map (fun (e : P.export_decl) ->
        ({ S.symbol = e.symbol; symbol_span = sspan e.symbol_span; entry_name = e.entry_name;
           entry_span = sspan e.entry_span; span = sspan e.span } : S.export_decl)) program.exports;
      span = sspan program.span } in
    (try
      match check map_program with
      | Invalid ds -> Error (List.map to_common_diagnostic ds)
      | Outside_subset -> diagnostic program.span "KARDA-C3-MAP" "Source is outside the Karda map composition subset"
      | Checked map_checked ->
        let map_contract = MI.contract map_checked in
        let primary_decl = List.find (fun (d : MI.declaration) -> d.MI.id = map_contract.MI.map)
          map_contract.MI.declarations in
        let is_field_map = primary_decl.MI.value_type = MI.Map_bytes32_field
          && map_contract.MI.additional_maps = [] in
        let private_top = List.filter (fun (d : P.top_declaration) ->
          d.combinator = "bytes10" || d.combinator = "witnessCallback32") program.declarations in
        let private_lambdas = List.filter (fun (l : P.lambda) ->
          List.exists (function P.Require _ -> true | P.Bind b ->
            (match b.value with P.Apply { combinator = "fetchWitness" | "persistentHash"; _ } -> true | _ -> false)
          ) l.statements) program.lambdas in
        let fail_at span code msg = raise (Refusal (span, code, msg)) in
        (* Existing C3 admits exactly one guarded RMW. *)
        let rmw = List.filter (fun (e : MI.entry) -> match e.MI.effects with
          | [MI.Adjust_disclosed { operation = MI.Debit; _ }; MI.Return_uint64 _] -> true
          | _ -> false) map_contract.entries in
        let unprotected_ok (l : P.lambda) =
          List.for_all (function
            | P.Require _ -> false
            | P.Bind b ->
                (match b.value with
                 | P.Apply { module_name = "MidnightV1";
                             combinator = ("disclosedInsert" | "disclosedCredit" | "disclosedDebit"); _ } -> true
                 | _ -> false)) l.statements in
        if is_field_map then begin
          (* Witness-guarded Map<Bytes32, Field>: exactly one guarded
             insert-unit, present-read, or insert-present-read entry plus
             unguarded Field helpers. The map projection above already
             checked every entry; the guard prelude below binds the same
             public Bytes32 key. *)
          if List.length program.declarations <> List.length map_declarations + 2
             || List.length private_top <> 2 || List.length private_lambdas <> 1 then
            fail_at program.span "KARDA-C3-SHAPE" "Composition requires one domain, one witness callback, and one guarded Field entry";
          let guarded = List.hd private_lambdas in
          if not (List.for_all (fun (l : P.lambda) -> l.name = guarded.name || unprotected_ok l) program.lambdas) then
            fail_at program.span "KARDA-C3-EXTRA-PRELUDE" "Privacy statements are allowed only in the protected Field entry";
          let field_entry_decls = List.filter (fun (d : P.top_declaration) -> d.combinator = "mapEntry") program.declarations in
          let _map_entry_name, entry_symbol = match List.filter_map (fun (d : P.top_declaration) ->
            match d.args with
            | [P.Backtick (symbol, _); P.Name (lname, _); _] when lname = guarded.name -> Some (d.name, symbol)
            | _ -> None) field_entry_decls with
            | [resolved] -> resolved
            | _ -> fail_at guarded.span "KARDA-C3-MAP-ENTRY" "Guarded lambda must resolve from one mapEntry declaration" in
          let map_entry = match List.find_opt (fun (e : MI.entry) -> e.MI.name = entry_symbol) map_contract.MI.entries with
            | Some entry -> entry
            | None -> fail_at guarded.span "KARDA-C3-MAP-ENTRY" "Guarded Field entry needs its exported map entry" in
          let field_shape = match map_entry.MI.effects with
            | [MI.Insert_disclosed _] -> `Insert_unit
            | [MI.Return_field { value = MI.Map_read _; _ }] -> `Present_read
            | [MI.Insert_disclosed _; MI.Return_field { value = MI.Map_read _; _ }] -> `Insert_present_read
            | _ -> fail_at guarded.span "KARDA-C3-MAP-EFFECT" "Guarded Field entry must insert and/or read the Field map" in
          let check_apply span value expected arity = match value with
            | P.Apply { module_name = "MidnightV1"; combinator; args; _ }
              when combinator = expected && List.length args = arity -> args
            | _ -> fail_at span "KARDA-C3-PRELUDE" ("Expected " ^ expected) in
          let fetch_name, fetch_value, fetch_span,
              hash_name, hash_value, hash_span,
              req_code, req_condition, req_span,
              action_opt = match field_shape, guarded.statements with
            | `Insert_present_read,
              [P.Bind { name = fn; value = fv; span = fs; _ };
               P.Bind { name = hn; value = hv; span = hs; _ };
               P.Require { condition = rc; code = rco; span = rs; _ };
               P.Bind { name = an; value = av; span = als; _ }] ->
                (fn, fv, fs, hn, hv, hs, rco, rc, rs, Some (an, av, als))
            | (`Insert_unit | `Present_read),
              [P.Bind { name = fn; value = fv; span = fs; _ };
               P.Bind { name = hn; value = hv; span = hs; _ };
               P.Require { condition = rc; code = rco; span = rs; _ }] ->
                (fn, fv, fs, hn, hv, hs, rco, rc, rs, None)
            | _ -> fail_at guarded.span "KARDA-C3-PRELUDE-ORDER" "Guarded Field entry needs witness fetch, persistent hash, key guard, and its map effect in that order" in
          let fetch_args = check_apply fetch_span fetch_value "fetchWitness" 1 in
          let hash_args = check_apply hash_span hash_value "persistentHash" 2 in
          let callback = match fetch_args with [P.Backtick (n, _)] -> n | _ -> fail_at fetch_span "KARDA-C3-CALLBACK" "fetchWitness must use the declared callback" in
          let domain, secret = match hash_args with [P.Backtick (d, _); P.Name (s, _)] -> d, s | _ -> fail_at hash_span "KARDA-C3-HASH" "Hash must use the domain and fetched witness" in
          let derived = hash_name and secret_decl = fetch_name in
          let entry_public_names = List.map fst guarded.parameters in
          List.iter (fun local_name ->
            if List.mem local_name entry_public_names then
              fail_at fetch_span "KARDA-C3-BINDING-COLLISION"
                ("Privacy local " ^ local_name ^ " conflicts with a public entry argument"))
            [secret_decl; derived];
          if secret <> secret_decl then
            fail_at hash_span "KARDA-C3-HASH" "The hash must consume the fetched witness local";
          let key_name, value_name = match field_shape, guarded.parameters with
            | `Present_read, [(k, _)] -> (k, None)
            | (`Insert_unit | `Insert_present_read), [(k, _); (v, _)] -> (k, Some v)
            | _ -> fail_at guarded.span "KARDA-C3-ARITY" "Guarded Field entry takes a key and an optional Field value" in
          (match field_shape, action_opt, guarded.tail with
           | `Insert_present_read, Some (action_name, action_value, action_span),
             P.Apply { module_name; combinator; args; _ }
             when module_name = "MidnightV1" && combinator = "insertThenRead" ->
               (match action_value with
                | P.Apply a when a.module_name = "MidnightV1" && a.combinator = "disclosedInsert" ->
                    (match a.args with
                     | [_; P.Name (k, _); P.Name (v, _)] ->
                         if k <> key_name then
                           fail_at action_span "KARDA-C3-ACTION" "Guarded Field insert must use the public key argument";
                         (match value_name with
                          | Some vn when v = vn -> ()
                          | _ -> fail_at action_span "KARDA-C3-ACTION" "Guarded Field insert value must be the second public entry argument");
                         if List.mem action_name entry_public_names || List.mem action_name [secret_decl; derived] then
                           fail_at action_span "KARDA-C3-BINDING-COLLISION" "Guarded Field action must not shadow a public argument or privacy local";
                         (match args with
                          | [P.Name (an, _); _; P.Name (tk, _)] when an = action_name && tk = key_name -> ()
                          | _ -> fail_at guarded.span "KARDA-C3-ACTION" "Guarded Field insert must read back the inserted key")
                     | _ -> fail_at action_span "KARDA-C3-ACTION" "Guarded Field insert needs the cell, the key, and the value")
                | _ -> fail_at action_span "KARDA-C3-ACTION" "Guarded Field entry must insert with disclosedInsert")
           | `Insert_unit, None,
             P.Apply { module_name; combinator; args; _ }
             when module_name = "MidnightV1" && combinator = "disclosedInsert" ->
               (match args with
                | [_; P.Name (k, _); P.Name (v, _)] ->
                    if k <> key_name then
                      fail_at guarded.span "KARDA-C3-ACTION" "Guarded Field insert must use the public key argument";
                    (match value_name with
                     | Some vn when v = vn -> ()
                     | _ -> fail_at guarded.span "KARDA-C3-ACTION" "Guarded Field insert value must be the second public entry argument")
                | _ -> fail_at guarded.span "KARDA-C3-ACTION" "Guarded Field insert needs the cell, the key, and the value")
           | `Present_read, None,
             P.Apply { module_name; combinator; args; _ }
             when module_name = "MidnightV1" && combinator = "mapRead" ->
               (match args with
                | [_; P.Name (k, _)] when k = key_name -> ()
                | _ -> fail_at guarded.span "KARDA-C3-ACTION" "Guarded Field read must use the public key argument")
           | _ -> fail_at guarded.span "KARDA-C3-ACTION" "Guarded Field tail must match its checked map effect");
          let key_span = match req_condition with
           | P.Equal (P.Name (d, _), P.Name (k, at), _) when d = derived ->
               if k <> key_name then fail_at req_span "KARDA-C3-GUARD" "Guard must compare the derived key with the public map key";
               at
           | _ -> fail_at req_span "KARDA-C3-GUARD" "Guard must require derived key equality with the public map key" in
          let domain_decl = match private_top with
            | [d; _] when d.combinator = "bytes10" -> d
            | [_; d] when d.combinator = "bytes10" -> d
            | _ -> fail_at program.span "KARDA-C3-DOMAIN" "One fixed bytes10 domain is required" in
          let callback_decl = List.find (fun (d : P.top_declaration) -> d.combinator = "witnessCallback32") private_top in
          let domain_value = match domain_decl.module_name, domain_decl.args with
            | "MidnightV1", [P.String ("bboard:pk:", _)] -> ()
            | _ -> fail_at domain_decl.span "KARDA-C3-DOMAIN" "Domain must be MidnightV1.bytes10[\"bboard:pk:\"]" in
          ignore domain_value;
          if callback_decl.module_name <> "MidnightV1" || callback_decl.args <> []
             || callback <> callback_decl.name || domain <> domain_decl.name then
            fail_at guarded.span "KARDA-C3-PRELUDE" "Witness/hash bindings must use the declared callback and domain";
          let map_key = match map_entry.MI.arguments with id :: _ ->
            List.find (fun (d : MI.declaration) -> d.MI.id = id) map_contract.MI.declarations
            | [] -> fail_at guarded.span "KARDA-C3-KEY" "Guarded Field entry needs a public key" in
          if map_key.MI.value_type <> MI.Bytes32 then
            fail_at guarded.span "KARDA-C3-KEY" "Guarded Field entry key must be Bytes32";
          let ptype width = PI.Bytes { width; policy = PI.Exact } in
          let max_ord =
            let decl_ordinals = List.map (fun (d : MI.declaration) -> d.MI.id.MI.ordinal) map_contract.MI.declarations in
            let entry_ordinals = List.map (fun (e : MI.entry) -> e.MI.id.MI.ordinal) map_contract.MI.entries in
            List.fold_left max (-1) (decl_ordinals @ entry_ordinals) in
          let id n : PI.declaration_id = { frontend = "karda"; ordinal = max_ord + n } in
          let domain_id = id 1 and secret_id = id 2 and derived_id = id 3 and entry_id = id 4 in
          let key_id : PI.declaration_id = { frontend = map_key.MI.id.MI.frontend; ordinal = map_key.MI.id.MI.ordinal } in
          let key_decl : PI.declaration = { id = key_id; name = map_key.MI.name; value_type = ptype 32;
            storage = PI.Public_argument; initial_value = PI.Absent; span = { PI.filename = map_key.MI.span.MI.filename;
              line_start = map_key.MI.span.MI.line_start; col_start = map_key.MI.span.MI.col_start;
              line_end = map_key.MI.span.MI.line_end; col_end = map_key.MI.span.MI.col_end } } in
          let decls : PI.declaration list = [
            { id = domain_id; name = domain_decl.name; value_type = ptype 10; storage = PI.Local;
              initial_value = PI.Bytes_lit "bboard:pk:"; span = pspan domain_decl.span };
            { id = secret_id; name = secret_decl; value_type = ptype 32; storage = PI.Witness;
              initial_value = PI.Absent; span = pspan fetch_span };
            { id = derived_id; name = derived; value_type = ptype 32; storage = PI.Local;
              initial_value = PI.Absent; span = pspan hash_span }; key_decl ] in
          let reference id span = PI.Reference (id, pspan span) in
          let contract_name =
            let base = Filename.basename filename in
            try Filename.chop_extension base with Invalid_argument _ -> base in
          let privacy : PI.contract = { frontend = "karda"; name = contract_name;
            target = PI.Midnight_zkir_v1; declarations = decls;
            entries = [{ id = entry_id; name = map_entry.MI.name; arguments = [key_id]; result_type = PI.Unit;
              span = pspan guarded.span; effects = [
                PI.Fetch_witness { callback = "GET-LOCAL-WITNESS"; target = secret_id; span = pspan fetch_span };
                PI.Assign_local { target = derived_id; value = PI.Hash { args = [reference domain_id domain_decl.span; reference secret_id fetch_span]; span = pspan hash_span }; span = pspan hash_span };
                PI.If { condition = PI.Not (PI.Equal (reference derived_id req_span, reference key_id key_span, pspan req_span), pspan req_span);
                  then_body = [PI.Reject { code = req_code; message = "Map key does not match the private account"; span = pspan req_span }]; else_body = []; span = pspan req_span }
              ] }]; span = pspan program.span } in
          (match MPI.check { privacy; map = map_contract } with
           | Ok checked -> Ok checked
           | Error ds -> Error (List.map (fun (d : MPI.diagnostic) ->
               { CI.code = d.code; message = d.message; span = { CI.filename = d.span.PI.filename;
                 line_start = d.span.PI.line_start; col_start = d.span.PI.col_start;
                 line_end = d.span.PI.line_end; col_end = d.span.PI.col_end } }) ds))
        end else begin
        if List.length program.declarations <> List.length map_declarations + 2
           || List.length private_top <> 2 || List.length private_lambdas <> 1 || List.length rmw <> 1 then
          fail_at program.span "KARDA-C3-SHAPE" "Composition requires one domain, one witness callback, and one guarded debit entry";
        let guarded = List.hd private_lambdas in
        if not (List.for_all (fun (l : P.lambda) -> l.name = guarded.name || unprotected_ok l) program.lambdas) then
          fail_at program.span "KARDA-C3-EXTRA-PRELUDE" "Privacy statements are allowed only in the protected debit entry";
        let map_entry = List.hd rmw in
        if map_entry.MI.name <> guarded.name then
          fail_at guarded.span "KARDA-C3-ENTRY" "The witness guard and map debit must use the same entry name";
        (match guarded.statements with
         | [P.Bind fetch; P.Bind hash; P.Require req; P.Bind action] ->
           let action_name = match action.value with
             | P.Apply { module_name = "MidnightV1"; combinator = "disclosedDebit"; args = [_; P.Name (k, _); P.Name (amount, _)]; _ } -> k, amount
             | _ -> fail_at action.span "KARDA-C3-ACTION" "Protected entry must end its prelude with one disclosedDebit action" in
           let check_apply span value expected arity = match value with
             | P.Apply { module_name = "MidnightV1"; combinator; args; _ }
               when combinator = expected && List.length args = arity -> args
             | _ -> fail_at span "KARDA-C3-PRELUDE" ("Expected " ^ expected) in
           let fetch_args = check_apply fetch.span fetch.value "fetchWitness" 1 in
           let hash_args = check_apply hash.span hash.value "persistentHash" 2 in
           let callback = match fetch_args with [P.Backtick (n, _)] -> n | _ -> fail_at fetch.span "KARDA-C3-CALLBACK" "fetchWitness must use the declared callback" in
           let domain, secret = match hash_args with [P.Backtick (d, _); P.Name (s, _)] -> d, s | _ -> fail_at hash.span "KARDA-C3-HASH" "Hash must use the domain and fetched witness" in
           let derived = hash.name and secret_decl = fetch.name in
           let entry_public_names = List.map fst guarded.parameters in
           List.iter (fun local_name ->
             if List.mem local_name entry_public_names then
               fail_at fetch.span "KARDA-C3-BINDING-COLLISION"
                 ("Privacy local " ^ local_name ^ " conflicts with a public entry argument"))
             [secret_decl; derived];
           if secret <> secret_decl then
             fail_at hash.span "KARDA-C3-HASH" "The hash must consume the fetched witness local";
           let key_span = match req.condition with
            | P.Equal (P.Name (d, _), P.Name (k, at), _) when d = derived ->
                let map_key_name, _ = action_name in
                if k <> map_key_name then fail_at req.span "KARDA-C3-GUARD" "Guard must compare the derived key with the map key argument";
                at
            | _ -> fail_at req.span "KARDA-C3-GUARD" "Guard must require derived key equality with the public map key" in
           if snd action_name <> (match List.nth guarded.parameters 1 with n, _ -> n) then
             fail_at action.span "KARDA-C3-ACTION" "Debit amount must be the second public entry argument";
           let domain_decl = match private_top with
             | [d; _] when d.combinator = "bytes10" -> d
             | [_; d] when d.combinator = "bytes10" -> d
             | _ -> fail_at program.span "KARDA-C3-DOMAIN" "One fixed bytes10 domain is required" in
           let callback_decl = List.find (fun (d : P.top_declaration) -> d.combinator = "witnessCallback32") private_top in
           let domain_value = match domain_decl.module_name, domain_decl.args with
             | "MidnightV1", [P.String ("bboard:pk:", _)] -> ()
             | _ -> fail_at domain_decl.span "KARDA-C3-DOMAIN" "Domain must be MidnightV1.bytes10[\"bboard:pk:\"]" in
           ignore domain_value;
           if callback_decl.module_name <> "MidnightV1" || callback_decl.args <> []
              || callback <> callback_decl.name || domain <> domain_decl.name then
             fail_at guarded.span "KARDA-C3-PRELUDE" "Witness/hash bindings must use the declared callback and domain";
           let map_key = match map_entry.MI.arguments with id :: _ ->
             List.find (fun (d : MI.declaration) -> d.MI.id = id) map_contract.declarations
             | [] -> fail_at guarded.span "KARDA-C3-KEY" "Map debit needs a public key" in
           let ptype width = PI.Bytes { width; policy = PI.Exact } in
           let max_ord =
             let decl_ordinals = List.map (fun (d : MI.declaration) -> d.MI.id.MI.ordinal) map_contract.declarations in
             let entry_ordinals = List.map (fun (e : MI.entry) -> e.MI.id.MI.ordinal) map_contract.entries in
             List.fold_left max (-1) (decl_ordinals @ entry_ordinals) in
           let id n : PI.declaration_id = { frontend = "karda"; ordinal = max_ord + n } in
           let domain_id = id 1 and secret_id = id 2 and derived_id = id 3 and entry_id = id 4 in
           let key_id : PI.declaration_id = { frontend = map_key.MI.id.MI.frontend; ordinal = map_key.MI.id.MI.ordinal } in
           let key_decl : PI.declaration = { id = key_id; name = map_key.MI.name; value_type = ptype 32;
             storage = PI.Public_argument; initial_value = PI.Absent; span = { PI.filename = map_key.MI.span.MI.filename;
               line_start = map_key.MI.span.MI.line_start; col_start = map_key.MI.span.MI.col_start;
               line_end = map_key.MI.span.MI.line_end; col_end = map_key.MI.span.MI.col_end } } in
           let decls : PI.declaration list = [
             { id = domain_id; name = domain_decl.name; value_type = ptype 10; storage = PI.Local;
               initial_value = PI.Bytes_lit "bboard:pk:"; span = pspan domain_decl.span };
             { id = secret_id; name = secret_decl; value_type = ptype 32; storage = PI.Witness;
               initial_value = PI.Absent; span = pspan fetch.span };
             { id = derived_id; name = derived; value_type = ptype 32; storage = PI.Local;
               initial_value = PI.Absent; span = pspan hash.span }; key_decl ] in
           let reference id span = PI.Reference (id, pspan span) in
           let contract_name =
             let base = Filename.basename filename in
             try Filename.chop_extension base with Invalid_argument _ -> base in
           let privacy : PI.contract = { frontend = "karda"; name = contract_name;
             target = PI.Midnight_zkir_v1; declarations = decls;
             entries = [{ id = entry_id; name = guarded.name; arguments = [key_id]; result_type = PI.Unit;
               span = pspan guarded.span; effects = [
                 PI.Fetch_witness { callback = "GET-LOCAL-WITNESS"; target = secret_id; span = pspan fetch.span };
                 PI.Assign_local { target = derived_id; value = PI.Hash { args = [reference domain_id domain_decl.span; reference secret_id fetch.span]; span = pspan hash.span }; span = pspan hash.span };
                 PI.If { condition = PI.Not (PI.Equal (reference derived_id req.span, reference key_id key_span, pspan req.span), pspan req.span);
                   then_body = [PI.Reject { code = req.code; message = "Map key does not match the private account"; span = pspan req.span }]; else_body = []; span = pspan req.span }
               ] }]; span = pspan program.span } in
           (match MPI.check { privacy; map = map_contract } with
            | Ok checked -> Ok checked
            | Error ds -> Error (List.map (fun (d : MPI.diagnostic) ->
                { CI.code = d.code; message = d.message; span = { CI.filename = d.span.PI.filename;
                  line_start = d.span.PI.line_start; col_start = d.span.PI.col_start;
                  line_end = d.span.PI.line_end; col_end = d.span.PI.col_end } }) ds))
         | _ -> fail_at guarded.span "KARDA-C3-PRELUDE-ORDER" "Require exactly witness fetch, persistent hash, key guard, and one map debit action in that order")
        end
    with
    | Refusal (span, code, message) -> diagnostic span code message
    | Failure message -> diagnostic program.span "KARDA-C3-SHAPE" message)

(* C7 keeps the existing C4 map transfer grammar and adds one located,
   entry-scoped ownership prelude. Strip only those parsed privacy nodes for
   the map checker, preserving all source offsets and the public same-key
   rejection guard. *)
let check_guarded_transfer_source ~filename ~source =
  let module P = Midnight_privacy_syntax in
  let module PI = Cabol_midnight.Privacy_input in
  let module MPI = Cabol_midnight.Map_privacy_input in
  let module MI = Cabol_midnight.Map_input in
  let module CI = Cabol_midnight.Checked_input in
  let cspan (s : P.span) : CI.span = {
    CI.filename=s.filename; line_start=s.line_start; col_start=s.col_start;
    line_end=s.line_end; col_end=s.col_end } in
  let pspan (s : P.span) : PI.span = {
    PI.filename=s.filename; line_start=s.line_start; col_start=s.col_start;
    line_end=s.line_end; col_end=s.col_end } in
  let error span code message = Error [{ CI.code; message; span=cspan span }] in
  let exception Refusal of P.span * string * string in
  let fail span code message = raise (Refusal (span,code,message)) in
  let module_name span = function
    | P.Apply {module_name="MidnightV1";combinator;args;_} -> combinator,args
    | _ -> fail span "KARDA-C7-EXPRESSION" "Expected a MidnightV1 privacy combinator" in
  let masked_source program =
    let private_declarations = List.filter (fun (d : P.top_declaration) ->
      List.mem d.combinator ["bytes10"; "witnessCallback32"]) program.P.declarations in
    let protected = List.filter (fun (l : P.lambda) ->
      List.exists (function P.Bind b ->
        (match b.value with P.Apply {combinator=("fetchWitness"|"persistentHash");_}->true|_->false)
        | P.Require {condition=P.Equal _;_}->true | _->false) l.statements) program.P.lambdas in
    let privacy_statements = List.concat_map (fun (l : P.lambda) ->
      List.filter_map (function
        | P.Bind b when (match b.value with P.Apply {combinator=("fetchWitness"|"persistentHash");_}->true|_->false) -> Some b.span
        | P.Require {condition=P.Equal _;span;_} -> Some span
        | _ -> None) l.statements) protected in
    let spans = List.map (fun (d : P.top_declaration) -> d.span) private_declarations
      @ privacy_statements in
    let offset line column =
      let at = ref 0 and current_line = ref 1 in
      while !current_line < line && !at < String.length source do
        if source.[!at] = '\n' then incr current_line;
        incr at
      done;
      min (String.length source) (!at + max 0 column)
    in
    let bytes = Bytes.of_string source in
    List.iter (fun (span : P.span) ->
      let first = offset span.line_start span.col_start
      and last = offset span.line_end span.col_end in
      let last = if last < String.length source && source.[last]=';' then last+1 else last in
      for i = first to min (Bytes.length bytes) last - 1 do
        if Bytes.get bytes i <> '\n' then Bytes.set bytes i ' '
      done) spans;
    Bytes.to_string bytes
  in
  match P.parse ~filename source with
  | Error (d :: _) -> error d.span d.code d.message
  | Error [] -> Error []
  | Ok program ->
    try
      let domains = List.filter (fun (d : P.top_declaration) -> d.combinator="bytes10") program.declarations in
      let callbacks = List.filter (fun (d : P.top_declaration) -> d.combinator="witnessCallback32") program.declarations in
      let private_lambdas = List.filter (fun (l : P.lambda) ->
        List.exists (function P.Bind b ->
          (match b.value with P.Apply {combinator=("fetchWitness"|"persistentHash");_}->true|_->false)
          | _ -> false) l.statements) program.lambdas in
      let domain = match domains with [d] -> d | d::_ -> fail d.span "KARDA-C7-DOMAIN" "Exactly one fixed domain is admitted" | [] -> fail program.span "KARDA-C7-DOMAIN" "Missing fixed domain" in
      let callback = match callbacks with [d] -> d | d::_ -> fail d.span "KARDA-C7-CALLBACK" "Exactly one witness callback is admitted" | [] -> fail program.span "KARDA-C7-CALLBACK" "Missing witness callback" in
      let guarded = match private_lambdas with [l] -> l | l::_ -> fail l.span "KARDA-C7-ENTRY" "Exactly one guarded transfer entry is admitted" | [] -> fail program.span "KARDA-C7-ENTRY" "Missing guarded transfer entry" in
      if List.length program.declarations <> 2 + List.length (List.filter (fun (d : P.top_declaration) -> List.mem d.combinator ["ledgerMap";"mapEntry"]) program.declarations) then
        fail program.span "KARDA-C7-DECLARATION" "Only two privacy declarations, map cells and map entries are admitted";
      (match domain.module_name, domain.args with
       | "MidnightV1", [P.String ("bboard:pk:", _)] -> ()
       | _ -> fail domain.span "KARDA-C7-DOMAIN" "Domain is MidnightV1.bytes10[\"bboard:pk:\"]");
      if callback.module_name <> "MidnightV1" || callback.args <> [] then
        fail callback.span "KARDA-C7-CALLBACK" "Callback is MidnightV1.witnessCallback32[]";
      let fetch, hash, owner_guard, same_key, debit, credit = match guarded.statements with
        | [P.Bind {name=fn;value=fv;span=fs;_}; P.Bind {name=hn;value=hv;span=hs;_};
           P.Require {condition=oc;code=ocd;span=os;_}; P.Require {condition=sc;span=ss;_};
           P.Bind {name=dn;value=dv;span=ds;_}; P.Bind {name=cn;value=cv;span=cs;_}] ->
            (fn,(),fv,fs),(hn,(),hv,hs),(oc,ocd,os),Some (sc,ss),(dn,dv,ds),(cn,cv,cs)
        | [P.Bind {name=fn;value=fv;span=fs;_}; P.Bind {name=hn;value=hv;span=hs;_};
           P.Require {condition=oc;code=ocd;span=os;_}; P.Bind {name=dn;value=dv;span=ds;_}; P.Bind {name=cn;value=cv;span=cs;_}] ->
            (fn,(),fv,fs),(hn,(),hv,hs),(oc,ocd,os),None,(dn,dv,ds),(cn,cv,cs)
        | _ -> fail guarded.span "KARDA-C7-SHAPE" "Transfer order is witness, hash, owner guard, ordered debit and credit, target read" in
      let fetch_name,_,fetch_value,fetch_span = fetch in
      let hash_name,_,hash_value,hash_span = hash in
      let fetch_combinator,fetch_args = module_name fetch_span fetch_value in
      let hash_combinator,hash_args = module_name hash_span hash_value in
      (match fetch_combinator, fetch_args with
       | "fetchWitness", [P.Backtick (name, _)] when name=callback.name -> ()
       | _ -> fail fetch_span "KARDA-C7-WITNESS" "Witness fetch must use the declared callback");
      (match hash_combinator, hash_args with
       | "persistentHash", [P.Backtick (name, _); P.Name (secret, _)]
         when name=domain.name && secret=fetch_name -> ()
       | _ -> fail hash_span "KARDA-C7-HASH" "Hash must use the fixed domain and fetched witness");
      let source_name, target_name, amount_name = match guarded.parameters, same_key with
        | [(s,_);(t,_);(a,_)], Some _ -> s,Some t,a
        | [(s,_);(a,_)], None -> s,None,a
        | _ -> fail guarded.span "KARDA-C7-ARITY" "Transfer takes either source, target and amount or shared key and amount" in
      let owner_condition,owner_code,owner_span=owner_guard in
      (match owner_condition with
       | P.Equal (P.Name (derived,_),P.Name (source,_),_) when derived=hash_name && source=source_name -> ()
       | _ -> fail owner_span "KARDA-C7-OWNER-GUARD" "Owner guard compares the derived key with the source key");
      (match same_key,target_name with
       | Some (same_condition,same_span),Some target -> (match same_condition with
         | P.Not_equal (P.Name (source,_),P.Name (actual,_),_) when source=source_name && actual=target -> ()
         | _ -> fail same_span "KARDA-C7-KEY-GUARD" "Transfer rejects equal source and target keys")
       | None,None -> ()
       | _ -> fail guarded.span "KARDA-C7-KEY-GUARD" "Distinct-key guard is required only for same-cell transfer");
      let check_action (_name,value,span) expected key = match value with
        | P.Apply a when a.module_name="MidnightV1" && a.combinator=expected ->
            (match a.args with
             | [P.Backtick _; P.Name (actual_key,_); P.Name (amount,_)]
               when actual_key=key && amount=amount_name -> ()
             | _ -> fail span "KARDA-C7-ACTION" "Both transfer actions use their public keys and shared amount")
        | _ -> fail span "KARDA-C7-ACTION" ("Expected "^expected) in
      check_action debit "disclosedDebit" source_name;
      check_action credit "disclosedCredit" (Option.value target_name ~default:source_name);
      let masked = masked_source program in
      let map_checked = match check_source ~filename ~source:masked with
        | Ok checked -> checked
        | Error (d::_) -> fail program.span d.CI.code d.CI.message
        | Error [] -> fail program.span "KARDA-C7-MAP" "Masked map source was refused" in
      let map = MI.contract map_checked in
      let map_entry_decls = List.filter (fun (d : P.top_declaration) -> d.combinator="mapEntry") program.declarations in
      let map_entry_name,entry_symbol = match List.filter_map (fun (d : P.top_declaration) ->
        match d.args with
        | [P.Backtick (symbol,_); P.Name (lambda,_); _] when lambda=guarded.name -> Some (d.name,symbol)
        | _ -> None) map_entry_decls with
        | [resolved] -> resolved
        | _::_ -> fail guarded.span "KARDA-C7-MAP-ENTRY" "Guarded lambda must resolve from one mapEntry declaration"
        | [] -> fail guarded.span "KARDA-C7-MAP-ENTRY" "Guarded lambda has no mapEntry declaration" in
      let export_count = List.length (List.filter (fun (e : P.export_decl) -> e.entry_name=map_entry_name && e.symbol=entry_symbol) program.exports) in
      if export_count<>1 then fail guarded.span "KARDA-C7-MAP-ENTRY" "Guarded mapEntry symbol must have one matching export";
      let entry = match List.find_opt (fun (e : MI.entry) -> e.MI.name=entry_symbol) map.entries with
        | Some e -> e | None -> fail guarded.span "KARDA-C7-MAP-ENTRY" "Guarded transfer needs its exported map entry" in
      (match entry.effects with
       | [MI.Transfer_disclosed _; MI.Return_uint64 _]
       | [MI.Cross_cell_transfer_disclosed _; MI.Return_uint64 _] -> ()
       | _ -> fail guarded.span "KARDA-C7-MAP-EFFECT" "Guarded source must lower to one atomic transfer and target read");
      if List.exists (fun (l : P.lambda) -> l.name<>guarded.name && List.exists (function P.Require _ -> true | P.Bind b ->
        (match b.value with P.Apply {combinator=("fetchWitness"|"persistentHash");_}->true|_->false)) l.statements) program.lambdas then
        fail program.span "KARDA-C7-EXTRA-PRIVACY" "Privacy operations belong only to the transfer entry";
      let key_map_id = match entry.arguments with id::_ -> id | [] -> fail guarded.span "KARDA-C7-KEY" "Transfer source key is missing" in
      let key_map = match List.find_opt (fun (d : MI.declaration) -> d.MI.id=key_map_id) map.declarations with
        | Some d -> d | None -> fail guarded.span "KARDA-C7-KEY" "Transfer source key declaration is missing" in
      let max_ordinal = List.fold_left (fun n (d : MI.declaration) -> max n d.MI.id.MI.ordinal) (-1) map.declarations in
      let max_ordinal = List.fold_left (fun n (e : MI.entry) -> max n e.MI.id.MI.ordinal) max_ordinal map.entries in
      let id n : PI.declaration_id = {frontend="karda";ordinal=max_ordinal+n} in
      let domain_id=id 1 and witness_id=id 2 and derived_id=id 3 and guard_id=id 4 in
      let bytes width = PI.Bytes {width;policy=PI.Exact} in
      let key_span = {PI.filename=key_map.MI.span.filename;line_start=key_map.MI.span.line_start;
        col_start=key_map.MI.span.col_start;line_end=key_map.MI.span.line_end;col_end=key_map.MI.span.col_end} in
      let key_decl : PI.declaration = {id={frontend=key_map.id.frontend;ordinal=key_map.id.ordinal};name=key_map.name;
        value_type=bytes 32;storage=PI.Public_argument;initial_value=PI.Absent;span=key_span} in
      let declarations : PI.declaration list = [
        {id=domain_id;name=domain.name;value_type=bytes 10;storage=PI.Local;initial_value=PI.Bytes_lit "bboard:pk:";span=pspan domain.span};
        {id=witness_id;name=fetch_name;value_type=bytes 32;storage=PI.Witness;initial_value=PI.Absent;span=pspan fetch_span};
        {id=derived_id;name=hash_name;value_type=bytes 32;storage=PI.Local;initial_value=PI.Absent;span=pspan hash_span};
        key_decl] in
      let reference id span = PI.Reference(id,pspan span) in
      let contract_name = try Filename.chop_extension(Filename.basename filename) with _ -> Filename.basename filename in
      let privacy : PI.contract = {frontend="karda";name=contract_name;target=PI.Midnight_zkir_v1;declarations;
        entries=[{id=guard_id;name=entry.name;arguments=[{frontend=key_map.id.frontend;ordinal=key_map.id.ordinal}];result_type=PI.Unit;span=pspan guarded.span;effects=[
          PI.Fetch_witness {callback="GET-LOCAL-WITNESS";target=witness_id;span=pspan fetch_span};
          PI.Assign_local {target=derived_id;value=PI.Hash {args=[reference domain_id domain.span;reference witness_id fetch_span];span=pspan hash_span};span=pspan hash_span};
          PI.If {condition=PI.Not(PI.Equal(reference derived_id owner_span,reference {frontend=key_map.id.frontend;ordinal=key_map.id.ordinal} owner_span,pspan owner_span),pspan owner_span);
            then_body=[PI.Reject{code=owner_code;message="Map key does not match the private account";span=pspan owner_span}];else_body=[];span=pspan owner_span}
        ]}];span=pspan program.span} in
      (match MPI.check {privacy;map} with
       | Ok checked -> Ok checked
       | Error ds -> Error(List.map(fun(d:MPI.diagnostic)->{CI.code=d.code;message=d.message;span={CI.filename=d.span.PI.filename;line_start=d.span.PI.line_start;col_start=d.span.PI.col_start;line_end=d.span.PI.line_end;col_end=d.span.PI.col_end}})ds))
    with Refusal (span,code,message) -> error span code message

let check_composition_source ~filename ~source =
  let guarded_transfer = match Midnight_privacy_syntax.parse ~filename source with
    | Ok program -> List.exists (fun (l : Midnight_privacy_syntax.lambda) ->
        let has_witness = List.exists (function Midnight_privacy_syntax.Bind b ->
          (match b.value with Midnight_privacy_syntax.Apply {combinator="fetchWitness";_}->true|_->false)
          | _ -> false) l.statements in
        let has_transfer = List.exists (function Midnight_privacy_syntax.Bind b ->
          (match b.value with Midnight_privacy_syntax.Apply {combinator="disclosedCredit";_}->true|_->false)
          | _ -> false) l.statements in
        has_witness && has_transfer) program.lambdas
    | Error _ -> false in
  if guarded_transfer then check_guarded_transfer_source ~filename ~source
  else check_c3_composition_source ~filename ~source

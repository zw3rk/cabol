type diagnostic = Cabol_midnight.Checked_input.diagnostic

module M = Cabol_midnight.Map_input
module P = Cabol_midnight.Privacy_input
module MP = Cabol_midnight.Map_privacy_input
module C = Cabol_midnight.Checked_input
module S = Midnight_map_syntax

let frontend = "pascard"
let upper = String.uppercase_ascii
let lower = String.lowercase_ascii

(* Spans arrive zero-based from the syntax layer; copy them faithfully. *)
let to_map_span (span : S.span) : M.span =
  {
    M.filename = span.Pascard_ast.file;
    line_start = span.Pascard_ast.start_p.line;
    col_start = span.Pascard_ast.start_p.col;
    line_end = span.Pascard_ast.end_p.line;
    col_end = span.Pascard_ast.end_p.col;
  }

let to_checked_span (span : M.span) : C.span =
  {
    C.filename = span.M.filename;
    line_start = span.M.line_start;
    col_start = span.M.col_start;
    line_end = span.M.line_end;
    col_end = span.M.col_end;
  }

let convert_syntax (d : S.diagnostic) : diagnostic =
  {
    C.code = d.S.code;
    message = d.S.message;
    span = to_checked_span (to_map_span d.S.span);
  }

let convert_map (d : M.diagnostic) : diagnostic =
  { C.code = d.M.code; message = d.M.message; span = to_checked_span d.M.span }

let compact = Cabol_midnight.Midnight_ir.compact_name_of_identifier

(* Full unsigned64 range carried as canonical decimal text: no OCaml
   host integer cast anywhere on this path. *)
let uint64_max = "18446744073709551615"

let is_canonical_uint64 text =
  let len = String.length text in
  len > 0
  && (len = 1 || text.[0] <> '0')
  && String.for_all (fun ch -> ch >= '0' && ch <= '9') text
  && (len < 20 || (len = 20 && String.compare text uint64_max <= 0))

type resolved_type = RBytes32 | RUint64 | RField

let resolve_type_name fail (t : S.pascal_type) =
  match t with
  | S.Named (name, span) when lower name = "bytes32" ->
      Some (RBytes32, to_map_span span)
  | S.Named (name, span) when lower name = "uint64" ->
      Some (RUint64, to_map_span span)
  | S.Named (name, span) when lower name = "field" ->
      Some (RField, to_map_span span)
  | S.Named (name, span) ->
      fail (to_map_span span) "PASCARD-MAP-TYPE"
        ("Map parameters are Bytes32 or Uint64; " ^ name
       ^ " keeps its existing route");
      None
  | S.Applied (name, _, span) ->
      fail (to_map_span span) "PASCARD-MAP-TYPE"
        ("Map parameters are Bytes32 or Uint64; nested " ^ name
       ^ " keeps its existing route");
      None

let check_source_internal ~allow_composition_prelude ~filename ~source =
  match S.parse ~filename source with
  | Error diagnostics -> Error (List.map convert_syntax diagnostics)
  | Ok parsed_program ->
      let program =
        if not allow_composition_prelude then parsed_program
        else { parsed_program with S.circuits = List.map (fun (circuit : S.circuit) ->
          { circuit with S.body = List.filter (function
            | S.Assign _ | S.Require (S.Equal _, _) -> false
            | S.Require _ | S.Call _ | S.Return _ -> true) circuit.S.body }) parsed_program.S.circuits }
      in
      let errors = ref [] in
      let fail span code message =
        errors := { M.code = code; message; span } :: !errors
      in
      if not allow_composition_prelude then (
        List.iter (fun (constant : S.const_decl) ->
          fail (to_map_span constant.S.span) "PASCARD-MAP-CONSTANT"
            "Constants are admitted only by the composed map/privacy checker") program.S.consts;
        List.iter (fun (witness : S.witness_decl) ->
          fail (to_map_span witness.S.span) "PASCARD-MAP-WITNESS"
            "Witness declarations are admitted only by the composed map/privacy checker") program.S.witnesses;
        List.iter (fun (circuit : S.circuit) ->
          List.iter (fun (local : S.local_decl) ->
            fail (to_map_span local.S.span) "PASCARD-MAP-LOCAL"
              "Local declarations are admitted only by the composed map/privacy checker") circuit.S.locals)
          program.S.circuits);
      let target =
        if lower program.S.target = "midnightzkirv1" then M.Midnight_zkir_v1
        else (
          fail
            (to_map_span program.S.target_span)
            "PASCARD-MAP-TARGET"
            "PasCard map source requires target MidnightZkirV1";
          M.Unsupported_target program.S.target)
      in
      (* Public map cells are declared in source order; C5 transfers retain
         cell 0 as the primary map and cell 1 as the sole additional map. *)
      let ledgers = program.S.ledger :: program.S.additional_ledgers in
      let primary_is_field = match program.S.ledger.S.ledger_type with
        | S.Applied (name, [ S.Named (key, _); S.Named (value, _) ], _)
          when lower name = "map" && lower key = "bytes32" && lower value = "field" -> true
        | _ -> false in
      List.iter (fun (ledger : S.ledger_decl) ->
        (match ledger.S.ledger_type with
         | S.Applied (name, [ S.Named (key, _); S.Named (value, _) ], _)
           when lower name = "map" && lower key = "bytes32" && (lower value = "uint64" || lower value = "field") -> ()
         | S.Applied (name, _, span) -> fail (to_map_span span) "PASCARD-MAP-TYPE"
             ("The public map cell is Map<Bytes32, Uint64>; " ^ name ^ " keeps its existing route")
         | S.Named (name, span) -> fail (to_map_span span) "PASCARD-MAP-TYPE"
             ("The public map cell is Map<Bytes32, Uint64>; " ^ name ^ " keeps its existing route"));
        match ledger.S.ledger_init with
        | None -> ()
        | Some (S.Init (_, span)) -> fail (to_map_span span) "PASCARD-MAP-INITIALIZER"
            "The public map cell is initially empty; initializers are not admitted") ledgers;
      let ordinal = ref 0 in
      let fresh_id () =
        let id = { M.frontend; ordinal = !ordinal } in
        incr ordinal;
        id
      in
      let map_rows = List.map (fun (ledger : S.ledger_decl) ->
        let id = fresh_id () in
        let value_type = match ledger.S.ledger_type with
          | S.Applied (name, [ S.Named (key, _); S.Named (value, _) ], _)
            when lower name = "map" && lower key = "bytes32" && lower value = "field" ->
              M.Map_bytes32_field
          | _ -> M.Map_bytes32_uint64 in
        let declaration : M.declaration = { M.id = id; name = ledger.S.ledger_name;
          value_type; storage = M.Public_ledger;
          initial_value = M.Empty_map; source_metadata = None;
          span = to_map_span ledger.S.span } in
        ledger, id, declaration) ledgers in
      let map_id = match map_rows with (_, id, _) :: _ -> id | [] -> assert false in
      let map_ids = List.map (fun (_, id, _) -> id) map_rows in
      let map_id_of_name name = map_rows |> List.find_opt (fun ((ledger : S.ledger_decl), _, _) ->
        String.equal (compact ledger.S.ledger_name) (compact name))
        |> Option.map (fun (_, id, _) -> id) in
      let map_id_of_expr = function S.Ref (name, _) -> map_id_of_name name | _ -> None in
      let map_declarations = List.map (fun (_, _, declaration) -> declaration) map_rows in
      let declarations = ref [] in
      let note_declaration decl = declarations := decl :: !declarations in
      (* Entry-scoped resolution: parameter names live only inside
         their own entry. Independently scoped repetitions across
         entries keep distinct declaration IDs; the shared boundary
         assigns collision-free native names. *)
      let check_entry (circuit : S.circuit) =
        let entry_span = to_map_span circuit.S.span in
        let entry_id = fresh_id () in
        let scope = ref [] in
        (* Source declaration order: entry arguments preserve the order
           params are declared in, never effect-use order, so the shared
           boundary refuses unsupported shapes. *)
        let param_order = ref [] in
        let resolve_param p =
          match resolve_type_name fail p.S.param_type with
          | None -> ()
          | Some (resolved, _) -> (
              (if not primary_is_field && resolved = RField then
                fail (to_map_span p.S.span) "PASCARD-MAP-TYPE"
                  ("Map parameters are Bytes32 or Uint64; Field keeps its existing route"));
              (if primary_is_field && resolved = RUint64 then
                fail (to_map_span p.S.span) "PASCARD-MAP-TYPE"
                  ("Map parameters are Bytes32 or Field; Uint64 keeps its existing route"));
              match p.S.param_init with
              | Some (S.Init (_, span)) ->
                  fail (to_map_span span) "PASCARD-MAP-ARGUMENT-INITIALIZER"
                    ("Public map parameter " ^ p.S.param_name
                   ^ " cannot have an initializer")
              | None ->
                  let id = fresh_id () in
                  let value_type =
                    match resolved with
                    | RBytes32 -> M.Bytes32
                    | RUint64 -> M.Uint64
                    | RField -> M.Field
                  in
                  if
                    List.exists
                      (fun (peer : S.param_decl) ->
                        peer != p
                        && String.equal (compact peer.S.param_name)
                             (compact p.S.param_name))
                      circuit.S.params
                  then
                    fail (to_map_span p.S.span) "PASCARD-MAP-ARGUMENT-NAME"
                      ("Duplicate map parameter " ^ p.S.param_name
                     ^ " in entry " ^ circuit.S.circuit_name);
                  if Option.is_some (map_id_of_name p.S.param_name)
                  then
                    fail (to_map_span p.S.span) "PASCARD-MAP-NAME-COLLISION"
                      ("Map parameter " ^ p.S.param_name
                     ^ " cannot shadow the ledger map");
                  scope := (upper p.S.param_name, (id, value_type)) :: !scope;
                  param_order := id :: !param_order;
                  note_declaration
                    {
                      M.id;
                      name = p.S.param_name;
                      value_type;
                      storage = M.Public_argument;
                      initial_value = M.No_initial_value;
                      source_metadata = None;
                      span = to_map_span p.S.span;
                    })
        in
        List.iter resolve_param circuit.S.params;
        let lookup name span =
          match List.assoc_opt (upper name) !scope with
          | Some found -> Some found
          | None ->
              if lower name = "true" || lower name = "false" then
                fail span "PASCARD-MAP-TYPE"
                  "Boolean literals are outside the public map slice"
              else
                fail span "PASCARD-MAP-UNKNOWN-REFERENCE"
                  ("Unknown map reference " ^ name
                 ^ " in entry " ^ circuit.S.circuit_name);
              None
        in
        (* Keys and values are public parameter references resolved to
           declaration IDs. Integer literals refuse: out-of-range text
           reports width, well-formed text reports the constant refusal.
           Nothing here casts through an OCaml host integer. *)
        let resolve_key (expr : S.expression) =
          match expr with
          | S.Ref (name, span) -> (
              let span = to_map_span span in
              match lookup name span with
              | Some (id, M.Bytes32) -> Some (M.Reference (id, span))
              | Some _ ->
                  fail span "PASCARD-MAP-TYPE"
                    "Map keys are Bytes32 public parameters";
                  None
              | None -> None)
          | S.Int_lit (digits, span) ->
              let span = to_map_span span in
              if is_canonical_uint64 digits then
                fail span "PASCARD-MAP-KEY"
                  "Map keys are Bytes32 public parameters, not literals"
              else
                fail span "PASCARD-MAP-WIDTH"
                  ("Map key literal is outside the full unsigned64 range 0.."
                 ^ uint64_max);
              None
          | S.Call { span; _ } ->
              fail (to_map_span span) "PASCARD-MAP-KEY"
                "Map keys are Bytes32 public parameters, not computed values";
              None
          | S.Equal (_, _, span) | S.Not_equal (_, _, span) ->
              fail (to_map_span span) "PASCARD-MAP-KEY"
                "Map keys are Bytes32 public parameters, not comparisons";
              None
        in
        let resolve_value (expr : S.expression) =
          match expr with
          | S.Ref (name, span) -> (
              let span = to_map_span span in
              if primary_is_field then
                (match lookup name span with
                | Some (id, M.Field) -> Some (M.Reference (id, span))
                | Some _ ->
                    fail span "PASCARD-MAP-TYPE"
                      "Map values are Field public parameters";
                    None
                | None -> None)
              else
                (match lookup name span with
                | Some (id, M.Uint64) -> Some (M.Reference (id, span))
                | Some _ ->
                    fail span "PASCARD-MAP-TYPE"
                      "Map values are Uint64 public parameters";
                    None
                | None -> None))
          | S.Int_lit (digits, span) ->
              let span = to_map_span span in
              if primary_is_field then (
                fail span "PASCARD-MAP-VALUE"
                  "Inserted values are Field public parameters, not literals";
                None)
              else if is_canonical_uint64 digits then (
                fail span "PASCARD-MAP-VALUE"
                  "Inserted values are Uint64 public parameters, not literals";
                None)
              else (
                fail span "PASCARD-MAP-WIDTH"
                  ("Map value literal is outside the full unsigned64 range 0.."
                 ^ uint64_max);
                None)
          | S.Call { span; _ } ->
              fail (to_map_span span) "PASCARD-MAP-VALUE"
                (if primary_is_field then
                   "Inserted values are Field public parameters, not computed values"
                 else
                   "Inserted values are Uint64 public parameters, not computed values");
              None
          | S.Equal (_, _, span) | S.Not_equal (_, _, span) ->
              fail (to_map_span span) "PASCARD-MAP-VALUE"
                (if primary_is_field then
                   "Inserted values are Field public parameters, not comparisons"
                 else
                   "Inserted values are Uint64 public parameters, not comparisons");
              None
        in
        let resolve_map_ref (expr : S.expression) =
          match expr with
          | S.Ref (name, span) ->
              let span = to_map_span span in
              if Option.is_some (map_id_of_name name) then Some span
              else (
                fail span "PASCARD-MAP-UNKNOWN-REFERENCE"
                  ("Unknown ledger map " ^ name
                 ^ " in entry " ^ circuit.S.circuit_name);
                None)
          | S.Int_lit (_, span) | S.Call { span; _ } ->
              fail (to_map_span span) "PASCARD-MAP-TARGET"
                "Map operations target the declared public ledger map";
              None
          | S.Equal (_, _, span) | S.Not_equal (_, _, span) ->
              fail (to_map_span span) "PASCARD-MAP-TARGET"
                "Map operations target the declared public ledger map";
              None
        in
        let key_id_of = function
          | Some (M.Reference (id, _)) -> Some id
          | _ -> None
        in
        let check_read_call (call : S.expression) =
          match call with
          | S.Call { module_name; func_name; args = [ map; key ]; span }
            when lower module_name = "midnightv1" && lower func_name = "read"
            ->
              let call_span = to_map_span span in
              (match resolve_map_ref map, resolve_key key with
              | Some _, Some key_expr ->
                  Some (map_id_of_expr map, key_expr, key_id_of (Some key_expr), call_span)
              | _ -> None)
          | S.Call { module_name; func_name; span; _ }
            when lower module_name = "midnightv1"
                 && (lower func_name = "read" || lower func_name = "insert") ->
              fail (to_map_span span) "PASCARD-MAP-RETURN"
                "Map entries return exactly MidnightV1.read of the ledger map";
              None
          | S.Call { span; _ } ->
              fail (to_map_span span) "PASCARD-MAP-CALL"
                "Only MidnightV1.insert, credit, debit, and read are supported by this target";
              None
          | S.Ref (_, span) | S.Int_lit (_, span) ->
              fail (to_map_span span) "PASCARD-MAP-RETURN"
                "Map entries return exactly MidnightV1.read of the ledger map";
              None
          | S.Equal (_, _, span) | S.Not_equal (_, _, span) ->
              fail (to_map_span span) "PASCARD-MAP-RETURN"
                "Map entries return exactly MidnightV1.read of the ledger map";
              None
        in
        let check_insert_stmt (stmt : S.call_stmt) =
          let span = to_map_span stmt.S.span in
          if
            not
              (lower stmt.S.module_name = "midnightv1"
              && lower stmt.S.func_name = "insert")
          then (
            fail span "PASCARD-MAP-CALL"
              "Only MidnightV1.insert, credit, debit, and read are supported by this target";
            None)
          else if not stmt.S.disclosed then (
            fail span "PASCARD-MAP-DISCLOSURE"
              "Map inserts require an explicit disclosure";
            None)
          else
            match stmt.S.args with
            | [ map; key; value ] -> (
                match
                  (resolve_map_ref map, resolve_key key, resolve_value value)
                with
                | Some _, Some key_expr, Some value_expr -> (
                    match key_id_of (Some key_expr), value_expr with
                    | Some key_id, M.Reference (value_id, _) ->
                        Some (map_id_of_expr map, key_id, value_id, key_expr, value_expr, span)
                    | _ -> None)
                | _ -> None)
            | _ ->
                fail span "PASCARD-MAP-CALL"
                  "MidnightV1.insert takes the ledger map, a key and a value";
                None
        in
        let check_adjust_stmt (stmt : S.call_stmt) =
          let span = to_map_span stmt.S.span in
          let operation = match lower stmt.S.func_name with
            | "credit" -> Some M.Credit
            | "debit" -> Some M.Debit
            | _ -> None in
          match operation with
          | None ->
              fail span "PASCARD-MAP-CALL"
                "Expected MidnightV1.credit or MidnightV1.debit";
              None
          | Some _ when lower stmt.S.module_name <> "midnightv1" ->
              fail span "PASCARD-MAP-CALL"
                "Map adjustments use MidnightV1.credit or MidnightV1.debit";
              None
          | Some _ when not stmt.S.disclosed ->
              fail span "PASCARD-MAP-DISCLOSURE"
                "Map adjustments require an explicit disclosure";
              None
          | Some operation ->
              (match stmt.S.args with
               | [map; key; amount] ->
                   (match resolve_map_ref map, resolve_key key, resolve_value amount with
                    | Some _, Some key_expr, Some amount_expr ->
                        (match key_expr, amount_expr with
                         | M.Reference (key_id, _), M.Reference (amount_id, _) ->
                             Some (map_id_of_expr map, key_id, amount_id, key_expr, amount_expr, operation, span)
                         | _ -> None)
                    | _ -> None)
               | _ ->
                   fail span "PASCARD-MAP-CALL"
                     "MidnightV1.credit/debit take the ledger map, a key and an amount";
                   None)
        in
        let entry_effects =
          if primary_is_field then
            (match circuit.S.body with
            | [ S.Call insert ] when lower insert.S.func_name = "insert" -> (
                match check_insert_stmt insert with
                | Some (Some insert_map, _insert_key, _value_id, key_expr, value_expr, insert_span) ->
                    if insert_map <> map_id then (
                      fail insert_span "PASCARD-MAP-TARGET"
                        ("Insert entry " ^ circuit.S.circuit_name ^ " must target the declared map cell");
                      None)
                    else if List.length circuit.S.params <> 2 then (
                      fail insert_span "PASCARD-MAP-ARGUMENT"
                        ("Insert entry " ^ circuit.S.circuit_name
                         ^ " accepts exactly its public key and Field value arguments");
                      None)
                    else (
                      let arg_types = List.map (fun (_, (id, vt)) ->
                        let _ = id in vt) !scope in
                      let has_bytes = List.mem M.Bytes32 arg_types
                      and has_field = List.mem M.Field arg_types in
                      if not (has_bytes && has_field) then (
                        fail insert_span "PASCARD-MAP-ARGUMENT"
                          ("Insert entry " ^ circuit.S.circuit_name
                           ^ " accepts exactly its public key and Field value arguments");
                        None)
                      else
                        Some (List.rev !param_order,
                          [M.Insert_disclosed { map = insert_map; key = key_expr;
                            value = value_expr; span = insert_span }]))
                | _ -> None)
            | [ S.Call insert; S.Return (S.Ref (unit_name, unit_span), _) ]
              when lower unit_name = "unit" && lower insert.S.func_name = "insert" ->
                (match check_insert_stmt insert with
                | Some (Some insert_map, _, _, key_expr, value_expr, insert_span) ->
                    if insert_map <> map_id then (
                      fail insert_span "PASCARD-MAP-TARGET"
                        ("Insert entry " ^ circuit.S.circuit_name ^ " must target the declared map cell");
                      None)
                    else if List.length circuit.S.params <> 2 then (
                      fail (to_map_span unit_span) "PASCARD-MAP-ARGUMENT"
                        ("Insert entry " ^ circuit.S.circuit_name
                         ^ " accepts exactly its public key and Field value arguments");
                      None)
                    else
                      Some (List.rev !param_order,
                        [M.Insert_disclosed { map = insert_map; key = key_expr;
                          value = value_expr; span = insert_span }])
                | _ -> None)
            | [ S.Return (value, span) ] -> (
                let return_span = to_map_span span in
                match check_read_call value with
                | Some (Some read_map, key_expr, Some key_id, read_span) ->
                    if read_map <> map_id then (
                      fail return_span "PASCARD-MAP-TARGET"
                        ("Read-only entry " ^ circuit.S.circuit_name
                         ^ " must target the declared map cell");
                      None)
                    else if List.length circuit.S.params <> 1 then (
                      fail return_span "PASCARD-MAP-ARGUMENT"
                        ("Read-only entry " ^ circuit.S.circuit_name
                         ^ " accepts exactly its public key argument");
                      None)
                    else
                      Some
                        ( [ key_id ],
                          [
                            M.Return_field
                              {
                                value =
                                  M.Map_read
                                    {
                                      map = read_map;
                                      key = key_expr;
                                      span = read_span;
                                    };
                                span = return_span;
                              };
                          ] )
                | _ -> None)
            | [ S.Call insert; S.Return (value, span) ] -> (
                let return_span = to_map_span span in
                if lower insert.S.func_name = "insert" then
                match check_insert_stmt insert, check_read_call value with
                | ( Some (Some insert_map, insert_key, value_id, key_expr, value_expr, insert_span),
                    Some (Some read_map, read_key_expr, Some read_key, read_span) ) ->
                    if insert_map <> read_map || insert_key <> read_key then (
                      fail insert_span "PASCARD-MAP-KEY"
                        ("Insert and read in entry " ^ circuit.S.circuit_name
                       ^ " must use the same public key argument");
                      None)
                    else if insert_map <> map_id then (
                      fail insert_span "PASCARD-MAP-TARGET"
                        ("Insert and read entry " ^ circuit.S.circuit_name
                         ^ " must target the declared map cell");
                      None)
                    else if List.length circuit.S.params <> 2 then (
                      fail return_span "PASCARD-MAP-ARGUMENT"
                        ("Insert and read entry " ^ circuit.S.circuit_name
                       ^ " accepts exactly its public key and Field value arguments");
                      None)
                    else if List.rev !param_order <> [insert_key; value_id] then (
                      fail return_span "PASCARD-MAP-ARGUMENT"
                        ("Insert and read entry " ^ circuit.S.circuit_name
                       ^ " takes its public key first and Field value second");
                      None)
                    else
                      Some
                        ( List.rev !param_order,
                          [
                            M.Insert_disclosed
                              {
                                map = insert_map;
                                key = key_expr;
                                value = value_expr;
                                span = insert_span;
                              };
                            M.Return_field
                              {
                                value =
                                  M.Map_read
                                    {
                                      map = read_map;
                                      key = read_key_expr;
                                      span = read_span;
                                    };
                                span = return_span;
                              };
                          ] )
                | _ -> None
                else (
                  ignore (check_adjust_stmt insert);
                  fail entry_span "PASCARD-MAP-OPERATIONS"
                    "Credit and debit adjustments are rejected on Map<Bytes32, Field>";
                  None))
            | [ S.Call stmt ] when lower stmt.S.func_name = "read" ->
                fail (to_map_span stmt.S.span) "PASCARD-MAP-OPERATIONS"
                  "Map reads must be returned by their entry";
                None
            | [ S.Call stmt ]
              when lower stmt.S.func_name = "credit" || lower stmt.S.func_name = "debit" ->
                ignore (check_adjust_stmt stmt);
                fail entry_span "PASCARD-MAP-OPERATIONS"
                  "Credit and debit adjustments are rejected on Map<Bytes32, Field>";
                None
            | [ S.Call stmt ] ->
                ignore (check_insert_stmt stmt);
                None
            | [ S.Assign assign ] ->
                fail (to_map_span assign.S.span) "PASCARD-MAP-STATEMENT"
                  "Map entries admit only insert and return-read statements";
                None
            | [ S.Require (_, span) ] ->
                fail (to_map_span span) "PASCARD-MAP-PRIVACY"
                  "Privacy guards are admitted only by the composed map/privacy checker";
                None
            | _ ->
                fail entry_span "PASCARD-MAP-OPERATIONS"
                  "Only a Field map read, disclosed insert/read, or standalone disclosed insert is admitted on Map<Bytes32, Field>";
                None)
          else
          match circuit.S.body with
          | [ S.Call insert ]
            when not allow_composition_prelude && lower insert.S.func_name = "insert" -> (
              match check_insert_stmt insert with
              | Some (Some insert_map, _insert_key, _value_id, key_expr, value_expr, insert_span) ->
                  if insert_map <> map_id then (
                    fail insert_span "PASCARD-MAP-TARGET"
                      ("Insert entry " ^ circuit.S.circuit_name ^ " must target the declared map cell");
                    None)
                  else if List.length circuit.S.params <> 2 then (
                    fail insert_span "PASCARD-MAP-ARGUMENT"
                      ("Insert entry " ^ circuit.S.circuit_name
                     ^ " accepts exactly its public key and Uint64 value arguments");
                    None)
                  else
                    (* Arguments preserve source declaration order so the
                       shared boundary refuses unsupported shapes. *)
                    Some (List.rev !param_order,
                      [M.Insert_disclosed { map = insert_map; key = key_expr;
                        value = value_expr; span = insert_span }])
              | _ -> None)
          | [ S.Call insert; S.Return (S.Ref (unit_name, unit_span), _) ]
            when not allow_composition_prelude && lower unit_name = "unit"
                 && lower insert.S.func_name = "insert" -> (
              match check_insert_stmt insert with
              | Some (Some insert_map, _, _, key_expr, value_expr, insert_span) ->
                  if insert_map <> map_id then (
                    fail insert_span "PASCARD-MAP-TARGET"
                      ("Insert entry " ^ circuit.S.circuit_name ^ " must target the declared map cell");
                    None)
                  else if List.length circuit.S.params <> 2 then (
                    fail (to_map_span unit_span) "PASCARD-MAP-ARGUMENT"
                      ("Insert entry " ^ circuit.S.circuit_name
                     ^ " accepts exactly its public key and Uint64 value arguments");
                    None)
                  else
                    Some (List.rev !param_order,
                      [M.Insert_disclosed { map = insert_map; key = key_expr;
                        value = value_expr; span = insert_span }])
              | _ -> None)
          | [ S.Return (value, span) ] -> (
              let return_span = to_map_span span in
              match check_read_call value with
              | Some (Some read_map, key_expr, Some key_id, read_span) ->
                  if List.length circuit.S.params <> 1 then (
                    fail return_span "PASCARD-MAP-ARGUMENT"
                      ("Read-only entry " ^ circuit.S.circuit_name
                     ^ " accepts exactly its public key argument");
                    None)
                  else
                    Some
                      ( [ key_id ],
                        [
                          M.Return_uint64
                            {
                              value =
                                M.Map_read
                                  {
                                    map = read_map;
                                    key = key_expr;
                                    span = read_span;
                                  };
                              span = return_span;
                            };
                        ] )
              | _ -> None)
          | [ S.Require (S.Not_equal (left, right, guard_expr_span), guard_span);
              S.Call debit; S.Call credit; S.Return (value, span) ] ->
              let return_span = to_map_span span in
              (match check_adjust_stmt debit, check_adjust_stmt credit, check_read_call value with
               | Some (Some debit_map, debit_key, debit_amount, debit_key_expr, debit_amount_expr,
                       M.Debit, debit_span),
                 Some (Some credit_map, credit_key, credit_amount, credit_key_expr, _credit_amount_expr,
                       M.Credit, _credit_span),
                 Some (Some read_map, read_key_expr, Some read_key, read_span) ->
                   let guard_ids = match left, right with
                     | S.Ref (left_name, _), S.Ref (right_name, _) ->
                         Option.bind (List.assoc_opt (upper left_name) !scope) (fun (left_id, _) ->
                           Option.map (fun (right_id, _) -> left_id, right_id)
                             (List.assoc_opt (upper right_name) !scope))
                     | _ -> None in
                   if List.rev !param_order <> [debit_key; credit_key; debit_amount]
                      || debit_map <> credit_map || read_map <> credit_map
                      || debit_amount <> credit_amount
                      || guard_ids <> Some (debit_key, credit_key) || debit_key = credit_key
                      || read_key <> credit_key then (
                     fail (to_map_span guard_expr_span) "PASCARD-MAP-TRANSFER-SHAPE"
                       "Transfer requires distinct guarded source/target keys, debit then credit of one amount, and target read";
                     None)
                   else Some (List.rev !param_order,
                     [M.Transfer_disclosed { map = debit_map; source_key = debit_key_expr;
                       target_key = credit_key_expr; amount = debit_amount_expr;
                       same_key_rejection = { M.code = "PASCARD-TRANSFER-SAME-KEY";
                         message = "source and target keys must differ"; span = to_map_span guard_span };
                       span = debit_span };
                      M.Return_uint64 { value = M.Map_read { map = read_map;
                        key = read_key_expr; span = read_span }; span = return_span }])
               | _ -> fail entry_span "PASCARD-MAP-TRANSFER-SHAPE"
                   "Transfer requires one leading unequal-keys guard, debit, credit and target read"; None)
          | [ S.Call debit; S.Call credit; S.Return (value, span) ] when List.length map_ids = 2 ->
              let return_span = to_map_span span in
              (match check_adjust_stmt debit, check_adjust_stmt credit, check_read_call value with
               | Some (Some source_map, source_key, source_amount, source_key_expr, source_amount_expr,
                       M.Debit, _),
                 Some (Some target_map, target_key, target_amount, _, _, M.Credit, _),
                 Some (Some read_map, read_key_expr, Some read_key, read_span) ->
                   let expected_target = List.nth map_ids 1 in
                   if source_map <> map_id || target_map <> expected_target || read_map <> expected_target
                      || source_key <> target_key || source_key <> read_key
                      || source_amount <> target_amount || List.rev !param_order <> [source_key; source_amount] then (
                     fail return_span "PASCARD-MAP-CROSS-CELL-SHAPE"
                       "Cross-cell transfer must debit cell 0 and credit cell 1 with one key and amount, then return cell 1";
                     None)
                   else Some (List.rev !param_order,
                     [M.Cross_cell_transfer_disclosed { source_map; target_map;
                       key = source_key_expr; amount = source_amount_expr; span = to_map_span program.S.span };
                      M.Return_uint64 { value = M.Map_read { map = expected_target;
                        key = read_key_expr; span = read_span }; span = return_span }])
               | _ -> fail entry_span "PASCARD-MAP-CROSS-CELL-SHAPE"
                   "Cross-cell transfer requires ordered source debit, receiver credit and receiver read"; None)
          | [ S.Call insert; S.Return (value, span) ] -> (
              let return_span = to_map_span span in
              if lower insert.S.func_name = "insert" then
              match check_insert_stmt insert, check_read_call value with
              | ( Some (Some insert_map, insert_key, _value_id, key_expr, value_expr, insert_span),
                  Some (Some read_map, read_key_expr, Some read_key, read_span) ) ->
                  if insert_map <> read_map || insert_key <> read_key then (
                    fail insert_span "PASCARD-MAP-KEY"
                      ("Insert and read in entry " ^ circuit.S.circuit_name
                     ^ " must use the same public key argument");
                    None)
                  else if List.length circuit.S.params <> 2 then (
                    fail return_span "PASCARD-MAP-ARGUMENT"
                      ("Insert entry " ^ circuit.S.circuit_name
                     ^ " accepts exactly its public key and Uint64 value arguments");
                    None)
                  else
                    (* Arguments preserve source declaration order so the
                       shared boundary refuses unsupported shapes; the
                       returned read keeps its own occurrence span while
                       same-key linkage is by declaration ID. *)
                    Some
                      ( List.rev !param_order,
                        [
                          M.Insert_disclosed
                            {
                              map = insert_map;
                              key = key_expr;
                              value = value_expr;
                              span = insert_span;
                            };
                          M.Return_uint64
                            {
                              value =
                                M.Map_read
                                  {
                                    map = read_map;
                                    key = read_key_expr;
                                    span = read_span;
                                  };
                              span = return_span;
                            };
                        ] )
              | _ -> None
              else
                match check_adjust_stmt insert, check_read_call value with
                | (Some (Some adjust_map, adjust_key, amount_id, key_expr, amount_expr, operation, adjust_span),
                   Some (Some read_map, read_key_expr, Some read_key, read_span)) ->
                    if adjust_map <> read_map || adjust_key <> read_key then (
                      fail adjust_span "PASCARD-MAP-KEY"
                        "Adjustment and result read must use the same public key";
                      None)
                    else if List.rev !param_order <> [adjust_key; amount_id] then (
                      fail return_span "PASCARD-MAP-ARGUMENT"
                        "Adjustment entry accepts exactly its public key and Uint64 amount parameters";
                      None)
                    else
                      Some (List.rev !param_order,
                        [M.Adjust_disclosed { map = adjust_map; key = key_expr;
                           amount = amount_expr; operation; span = adjust_span };
                         M.Return_uint64 { value = M.Map_read { map = read_map;
                           key = read_key_expr; span = read_span }; span = return_span }])
                | _ -> None)
          | [ S.Call stmt ] when lower stmt.S.func_name = "read" ->
              fail (to_map_span stmt.S.span) "PASCARD-MAP-OPERATIONS"
                "Map reads must be returned by their entry";
              None
          | [ S.Call stmt ] -> (
              let name = lower stmt.S.func_name in
              if name = "insert" then (
                match check_insert_stmt stmt with
                | Some _ ->
                    fail entry_span "PASCARD-MAP-OPERATIONS"
                      "A disclosed insert or adjustment must be followed by a same-key read in the same entry";
                    None
                | None -> None)
              else if name = "credit" || name = "debit" then (
                ignore (check_adjust_stmt stmt);
                fail entry_span "PASCARD-MAP-OPERATIONS"
                  "A disclosed insert or adjustment must be followed by a same-key read in the same entry";
                None)
              else None)
          | [ S.Assign assign ] ->
              fail (to_map_span assign.S.span) "PASCARD-MAP-STATEMENT"
                "Map entries admit only insert/adjust and return-read statements";
              None
          | [ S.Require (_, span) ] ->
              fail (to_map_span span) "PASCARD-MAP-PRIVACY"
                "Privacy guards are admitted only by the composed map/privacy checker";
              None
          | _ ->
              fail entry_span "PASCARD-MAP-OPERATIONS"
                "Only a map read or disclosed insert/adjust followed by same-key read is admitted";
              None
        in
        (* The shared boundary rechecks IDs, types and shapes; entries
           below carry declaration IDs so same-key linkage is by
           identity, never by spelling. *)
        match entry_effects with
        | None -> None
        | Some (arguments, effects) ->
            Some
              {
                M.id = entry_id;
                name = circuit.S.circuit_name;
                arguments;
                effects;
                result_type = (let is_unit_insert = match effects with
                  | [M.Insert_disclosed _] -> true
                  | _ -> false in
                  if primary_is_field then
                    (match effects with
                     | [M.Insert_disclosed _] -> M.Unit
                     | _ -> M.Field)
                  else if is_unit_insert then M.Unit else M.Uint64);
                span = entry_span;
              }
      in
      let entries = List.filter_map check_entry program.S.circuits in
      if !errors <> [] then Error (List.map convert_map (List.rev !errors))
      else
        let contract =
          {
            M.frontend;
            name = program.S.program_name;
            target;
            map = map_id;
            additional_maps = (match map_ids with _ :: rest -> rest | [] -> []);
            declarations = map_declarations @ List.rev !declarations;
            entries;
            span = to_map_span program.S.span;
          }
        in
        (match M.check contract with
        | Ok checked -> Ok checked
        | Error diagnostics -> Error (List.map convert_map diagnostics))

let check_source ~filename ~source =
  check_source_internal ~allow_composition_prelude:false ~filename ~source

let claims_source = S.claims_source

let claims_composition_source ~filename ~source =
  claims_source ~filename ~source
  && Midnight_privacy_check.claims_source ~filename ~source

let check_composition_source ~filename ~source =
  let failure span code message =
    Error [{ C.code; message; span = to_checked_span (to_map_span span) }]
  in
  match S.parse ~filename source with
  | Error diagnostics -> Error (List.map convert_syntax diagnostics)
  | Ok program ->
      let has_privacy_prelude (circuit : S.circuit) =
        List.exists (function S.Assign _ | S.Require _ -> true | _ -> false) circuit.S.body
      in
      let collision = match List.filter has_privacy_prelude program.S.circuits with
        | [circuit] ->
            let declarations =
              List.map (fun (p : S.param_decl) -> p.S.param_name, p.S.span) circuit.S.params
              @ List.map (fun (local : S.local_decl) -> local.S.local_name, local.S.span) circuit.S.locals
              @ List.map (fun (decl : S.const_decl) -> decl.S.const_name, decl.S.span) program.S.consts
              @ List.map (fun (decl : S.witness_decl) -> decl.S.witness_name, decl.S.span) program.S.witnesses
              @ List.map (fun (decl : S.ledger_decl) -> decl.S.ledger_name, decl.S.span)
                  (program.S.ledger :: program.S.additional_ledgers) in
            let rec duplicate seen = function
              | [] -> None
              | (name, span) :: rest ->
                  let key = lower name in
                  if List.mem key seen then Some (name, span)
                  else duplicate (key :: seen) rest in
            duplicate [] declarations
        | _ -> None in
      (match collision with
       | Some (name, span) -> failure span "PASCARD-C3-DECLARATION-COLLISION"
           ("C3 privacy and map declarations cannot share the identifier " ^ name)
       | None ->
      let has_privacy_prelude (circuit : S.circuit) =
        List.exists (function S.Assign _ | S.Require _ -> true | _ -> false) circuit.S.body
      in
      let guarded = List.filter has_privacy_prelude program.S.circuits in
      let is_guarded_entry (entry : M.entry) = match entry.M.effects with
        | [M.Adjust_disclosed _; M.Return_uint64 { value = M.Map_read _; _ }] -> true
        | [M.Transfer_disclosed _; M.Return_uint64 { value = M.Map_read _; _ }] -> true
        | [M.Cross_cell_transfer_disclosed _; M.Return_uint64 { value = M.Map_read _; _ }] -> true
        | _ -> false
      in
      let span_of_expr = function
        | S.Ref (_, span) | S.Int_lit (_, span) -> span
        | S.Call { span; _ } | S.Equal (_, _, span) | S.Not_equal (_, _, span) -> span
      in
      let type_is_bytes32 = function
        | S.Named (name, _) -> lower name = "bytes32"
        | S.Applied _ -> false
      in
      let is_ref expected = function
        | S.Ref (name, _) -> lower name = lower expected
        | _ -> false
      in
      match check_source_internal ~allow_composition_prelude:true ~filename ~source with
      | Error diagnostics -> Error diagnostics
      | Ok checked_map ->
          let map_contract = M.contract checked_map in
          let primary_is_field =
            map_contract.M.additional_maps = []
            && (match List.find_opt (fun (decl : M.declaration) -> decl.M.id = map_contract.M.map)
                    map_contract.M.declarations with
                | Some decl -> decl.M.value_type = M.Map_bytes32_field
                | None -> false)
          in
          if primary_is_field then
            (* Witness-guarded Map<Bytes32, Field>: exactly one guarded circuit
               (unguarded helpers share Insert_disclosed/Return_field effects,
               so the entry is located by circuit name, never by effect
               constructor), with one of the three Field effect shapes and the
               guarded Bytes32 key as its first argument. Not_equal transfer
               guards and double-call transfer shapes stay rejected here. *)
            (match guarded with
             | [circuit] ->
                 (match List.find_opt (fun (entry : M.entry) ->
                     lower entry.M.name = lower circuit.S.circuit_name)
                     map_contract.M.entries with
                  | None ->
                      failure program.S.span "PASCARD-C3-ENTRY"
                        "Guarded composition requires exactly one protected map entry with its typed result read"
                  | Some map_entry ->
                      let field_guarded = match map_entry.M.effects with
                        | [M.Insert_disclosed _] -> true
                        | [M.Return_field { value = M.Map_read _; _ }] -> true
                        | [M.Insert_disclosed _;
                           M.Return_field { value = M.Map_read _; _ }] -> true
                        | _ -> false in
                      if not field_guarded then
                        failure program.S.span "PASCARD-C3-ENTRY"
                          "Guarded composition requires exactly one protected map entry with its typed result read"
                      else
                        let source_shape = match circuit.S.body with
                          | [S.Assign fetch; S.Assign hash;
                             S.Require (S.Equal (derived_ref, key_ref, _), guard_span);
                             S.Call _] ->
                              Some (fetch, hash, derived_ref, key_ref, guard_span)
                          | [S.Assign fetch; S.Assign hash;
                             S.Require (S.Equal (derived_ref, key_ref, _), guard_span);
                             S.Call _; S.Return _] ->
                              Some (fetch, hash, derived_ref, key_ref, guard_span)
                          | [S.Assign fetch; S.Assign hash;
                             S.Require (S.Equal (derived_ref, key_ref, _), guard_span);
                             S.Return _] ->
                              Some (fetch, hash, derived_ref, key_ref, guard_span)
                          | _ -> None
                        in
                        let other_preludes = List.exists (fun (other : S.circuit) ->
                          other.S.circuit_name <> circuit.S.circuit_name
                          && (has_privacy_prelude other || other.S.locals <> [])) program.S.circuits in
                        (match source_shape, program.S.consts, program.S.witnesses,
                               circuit.S.locals, map_entry.M.arguments with
                         | Some (fetch, hash, derived_ref, key_ref, guard_span),
                           [domain], [witness], [derived], key_id :: _ when not other_preludes ->
                             let map_key = List.find_opt (fun (decl : M.declaration) -> decl.M.id = key_id)
                               map_contract.M.declarations in
                             (match map_key with
                              | Some key_decl when key_decl.M.value_type <> M.Bytes32 ->
                                  failure guard_span "PASCARD-C3-KEY"
                                    "Guard key must be the checked map entry's Bytes32 argument"
                              | _ ->
                              let local_id ordinal : P.declaration_id = { frontend; ordinal } in
                              let max_ordinal = List.fold_left (fun n (decl : M.declaration) ->
                                max n decl.M.id.M.ordinal) 0 map_contract.M.declarations in
                              let domain_id = local_id (max_ordinal + 1)
                              and witness_id = local_id (max_ordinal + 2)
                              and derived_id = local_id (max_ordinal + 3)
                              and privacy_entry_id = local_id (max_ordinal + 4) in
                              let pspan span =
                                let span = to_checked_span (to_map_span span) in
                                { P.filename = span.C.filename; line_start = span.C.line_start;
                                  col_start = span.C.col_start; line_end = span.C.line_end;
                                  col_end = span.C.col_end }
                              in
                              let pmap_span (span : M.span) : P.span =
                                { P.filename = span.M.filename; line_start = span.M.line_start;
                                  col_start = span.M.col_start; line_end = span.M.line_end;
                                  col_end = span.M.col_end }
                              in
                              let bytes width = P.Bytes { width; policy = P.Exact } in
                              let name_of_ref = function S.Ref (name, _) -> Some name | _ -> None in
                              let fetch_ok =
                                lower fetch.S.assign_target = lower witness.S.witness_name
                                && (match fetch.S.assign_value with
                                    | S.Call { module_name; func_name; args = []; _ } ->
                                        lower module_name = "midnightv1" && lower func_name = "getlocalwitness"
                                    | _ -> false)
                              in
                              let hash_ok = lower hash.S.assign_target = lower derived.S.local_name
                                && (match hash.S.assign_value with
                                    | S.Call { module_name = ""; func_name; args = [domain_ref; witness_ref]; _ } ->
                                        lower func_name = "persistenthash"
                                        && is_ref domain.S.const_name domain_ref
                                        && is_ref witness.S.witness_name witness_ref
                                    | _ -> false)
                              in
                              let guard_ok = match name_of_ref derived_ref, map_key with
                                | Some derived_name, Some key_decl ->
                                    lower derived_name = lower derived.S.local_name
                                    && is_ref key_decl.M.name key_ref
                                | _ -> false
                              in
                              let domain_ok = domain.S.const_value = "bboard:pk:"
                              and widths_ok = type_is_bytes32 witness.S.witness_type
                                && type_is_bytes32 derived.S.local_type in
                              if not (fetch_ok && hash_ok && guard_ok && domain_ok && widths_ok) then
                                failure guard_span "PASCARD-C3-GUARD"
                                  "C3 requires the enrolled local witness, fixed-domain hash and same-key rejecting guard"
                              else
                                (match map_key with
                                 | None -> failure guard_span "PASCARD-C3-KEY"
                                     "Guard key must be the checked map entry's Bytes32 argument"
                                 | Some key_decl ->
                                     let key_id = { P.frontend = key_decl.M.id.M.frontend;
                                       ordinal = key_decl.M.id.M.ordinal } in
                                     let privacy : P.contract = {
                                       frontend; name = program.S.program_name;
                                       target = P.Midnight_zkir_v1;
                                       declarations = [
                                         { id = domain_id; name = domain.S.const_name;
                                           value_type = bytes 10; storage = P.Local;
                                           initial_value = P.Bytes_lit domain.S.const_value;
                                           span = pspan domain.S.span };
                                         { id = witness_id; name = witness.S.witness_name;
                                           value_type = bytes 32; storage = P.Witness;
                                           initial_value = P.Absent; span = pspan witness.S.span };
                                         { id = derived_id; name = derived.S.local_name;
                                           value_type = bytes 32; storage = P.Local;
                                           initial_value = P.Absent; span = pspan derived.S.span };
                                         { id = key_id; name = key_decl.M.name; value_type = bytes 32;
                                           storage = P.Public_argument; initial_value = P.Absent;
                                           span = pmap_span key_decl.M.span }
                                       ];
                                       entries = [{ id = privacy_entry_id; name = circuit.S.circuit_name;
                                         arguments = [key_id]; result_type = P.Unit;
                                         effects = [
                                           P.Fetch_witness { callback = "GET-LOCAL-WITNESS";
                                             target = witness_id; span = pspan fetch.S.span };
                                           P.Assign_local { target = derived_id;
                                             value = P.Hash { args = [P.Reference (domain_id, pspan domain.S.span);
                                               P.Reference (witness_id, pspan fetch.S.span)]; span = pspan hash.S.span };
                                             span = pspan hash.S.span };
                                           P.If { condition = P.Not (P.Equal (
                                             P.Reference (derived_id, pspan (span_of_expr derived_ref)),
                                             P.Reference (key_id, pspan (span_of_expr key_ref)),
                                             pspan guard_span), pspan guard_span);
                                             then_body = [P.Reject { code = "PASCARD-C3-AUTH";
                                               message = "Map key is not controlled by the witness";
                                               span = pspan guard_span }];
                                             else_body = []; span = pspan guard_span } ];
                                         span = pspan circuit.S.span }];
                                       span = pspan program.S.span }
                                     in
                                     match MP.check { privacy; map = map_contract } with
                                     | Ok checked -> Ok checked
                                     | Error diagnostics -> Error (List.map (fun (d : MP.diagnostic) ->
                                         { C.code = d.MP.code; message = d.MP.message;
                                           span = { C.filename = d.MP.span.P.filename;
                                             line_start = d.MP.span.P.line_start; col_start = d.MP.span.P.col_start;
                                             line_end = d.MP.span.P.line_end; col_end = d.MP.span.P.col_end } }) diagnostics)))
                         | _ -> failure circuit.S.span "PASCARD-C3-SHAPE"
                             "C3 requires one ordered witness/hash/guard prelude on its same-key Field map entry"))
             | _ -> failure program.S.span "PASCARD-C3-ENTRY"
                 "Guarded composition requires exactly one protected map entry with its typed result read")
          else
            let guarded_entries = List.filter is_guarded_entry map_contract.M.entries in
            (match guarded_entries, guarded with
             | [map_entry], [circuit]
               when lower map_entry.M.name = lower circuit.S.circuit_name ->
               let source_shape = match circuit.S.body with
                 | [S.Assign fetch; S.Assign hash; S.Require (S.Equal (derived_ref, key_ref, _), guard_span);
                    S.Call _; S.Return _] -> Some (fetch, hash, derived_ref, key_ref, guard_span)
                 | [S.Assign fetch; S.Assign hash; S.Require (S.Equal (derived_ref, key_ref, _), guard_span);
                    S.Require (S.Not_equal _, _); S.Call _; S.Call _; S.Return _] ->
                     Some (fetch, hash, derived_ref, key_ref, guard_span)
                 | [S.Assign fetch; S.Assign hash; S.Require (S.Equal (derived_ref, key_ref, _), guard_span);
                    S.Call _; S.Call _; S.Return _] ->
                     Some (fetch, hash, derived_ref, key_ref, guard_span)
                 | _ -> None
               in
               let other_preludes = List.exists (fun (other : S.circuit) ->
                 other.S.circuit_name <> circuit.S.circuit_name
                 && (has_privacy_prelude other || other.S.locals <> [])) program.S.circuits in
               (match source_shape, program.S.consts, program.S.witnesses,
                      circuit.S.locals, map_entry.M.arguments with
                | Some (fetch, hash, derived_ref, key_ref, guard_span),
                  [domain], [witness], [derived], key_id :: _ when not other_preludes ->
                    let map_key = List.find_opt (fun (decl : M.declaration) -> decl.M.id = key_id)
                      map_contract.M.declarations in
                    let local_id ordinal : P.declaration_id = { frontend; ordinal } in
                    let max_ordinal = List.fold_left (fun n (decl : M.declaration) ->
                      max n decl.M.id.M.ordinal) 0 map_contract.M.declarations in
                    let domain_id = local_id (max_ordinal + 1)
                    and witness_id = local_id (max_ordinal + 2)
                    and derived_id = local_id (max_ordinal + 3)
                    and privacy_entry_id = local_id (max_ordinal + 4) in
                    let pspan span =
                      let span = to_checked_span (to_map_span span) in
                      { P.filename = span.C.filename; line_start = span.C.line_start;
                        col_start = span.C.col_start; line_end = span.C.line_end;
                        col_end = span.C.col_end }
                    in
                    let pmap_span (span : M.span) : P.span =
                      { P.filename = span.M.filename; line_start = span.M.line_start;
                        col_start = span.M.col_start; line_end = span.M.line_end;
                        col_end = span.M.col_end }
                    in
                    let bytes width = P.Bytes { width; policy = P.Exact } in
                    let name_of_ref = function S.Ref (name, _) -> Some name | _ -> None in
                    let fetch_ok =
                      lower fetch.S.assign_target = lower witness.S.witness_name
                      && (match fetch.S.assign_value with
                          | S.Call { module_name; func_name; args = []; _ } ->
                              lower module_name = "midnightv1" && lower func_name = "getlocalwitness"
                          | _ -> false)
                    in
                    let hash_ok = lower hash.S.assign_target = lower derived.S.local_name
                      && (match hash.S.assign_value with
                          | S.Call { module_name = ""; func_name; args = [domain_ref; witness_ref]; _ } ->
                              lower func_name = "persistenthash"
                              && is_ref domain.S.const_name domain_ref
                              && is_ref witness.S.witness_name witness_ref
                          | _ -> false)
                    in
                    let guard_ok = match name_of_ref derived_ref, map_key with
                      | Some derived_name, Some key_decl ->
                          lower derived_name = lower derived.S.local_name
                          && is_ref key_decl.M.name key_ref
                      | _ -> false
                    in
                    let domain_ok = domain.S.const_value = "bboard:pk:"
                    and widths_ok = type_is_bytes32 witness.S.witness_type
                      && type_is_bytes32 derived.S.local_type in
                    if not (fetch_ok && hash_ok && guard_ok && domain_ok && widths_ok) then
                      failure guard_span "PASCARD-C3-GUARD"
                        "C3 requires the enrolled local witness, fixed-domain hash and same-key rejecting guard"
                    else
                      (match map_key with
                       | None -> failure guard_span "PASCARD-C3-KEY"
                           "Guard key must be the checked map entry's Bytes32 argument"
                       | Some key_decl ->
                           let key_id = { P.frontend = key_decl.M.id.M.frontend;
                             ordinal = key_decl.M.id.M.ordinal } in
                           let privacy : P.contract = {
                             frontend; name = program.S.program_name;
                             target = P.Midnight_zkir_v1;
                             declarations = [
                               { id = domain_id; name = domain.S.const_name;
                                 value_type = bytes 10; storage = P.Local;
                                 initial_value = P.Bytes_lit domain.S.const_value;
                                 span = pspan domain.S.span };
                               { id = witness_id; name = witness.S.witness_name;
                                 value_type = bytes 32; storage = P.Witness;
                                 initial_value = P.Absent; span = pspan witness.S.span };
                               { id = derived_id; name = derived.S.local_name;
                                 value_type = bytes 32; storage = P.Local;
                                 initial_value = P.Absent; span = pspan derived.S.span };
                               { id = key_id; name = key_decl.M.name; value_type = bytes 32;
                                 storage = P.Public_argument; initial_value = P.Absent;
                                 span = pmap_span key_decl.M.span }
                             ];
                             entries = [{ id = privacy_entry_id; name = circuit.S.circuit_name;
                               arguments = [key_id]; result_type = P.Unit;
                               effects = [
                                 P.Fetch_witness { callback = "GET-LOCAL-WITNESS";
                                   target = witness_id; span = pspan fetch.S.span };
                                 P.Assign_local { target = derived_id;
                                   value = P.Hash { args = [P.Reference (domain_id, pspan domain.S.span);
                                     P.Reference (witness_id, pspan fetch.S.span)]; span = pspan hash.S.span };
                                   span = pspan hash.S.span };
                                 P.If { condition = P.Not (P.Equal (
                                   P.Reference (derived_id, pspan (span_of_expr derived_ref)),
                                   P.Reference (key_id, pspan (span_of_expr key_ref)),
                                   pspan guard_span), pspan guard_span);
                                   then_body = [P.Reject { code = "PASCARD-C3-AUTH";
                                     message = "Map key is not controlled by the witness";
                                     span = pspan guard_span }];
                                   else_body = []; span = pspan guard_span } ];
                               span = pspan circuit.S.span }];
                             span = pspan program.S.span }
                           in
                           match MP.check { privacy; map = map_contract } with
                           | Ok checked -> Ok checked
                           | Error diagnostics -> Error (List.map (fun (d : MP.diagnostic) ->
                               { C.code = d.MP.code; message = d.MP.message;
                                 span = { C.filename = d.MP.span.P.filename;
                                   line_start = d.MP.span.P.line_start; col_start = d.MP.span.P.col_start;
                                   line_end = d.MP.span.P.line_end; col_end = d.MP.span.P.col_end } }) diagnostics))
                | _ -> failure circuit.S.span "PASCARD-C3-SHAPE"
                    "C3 requires one ordered witness/hash/guard prelude on its same-key map adjustment entry")
           | _ -> failure program.S.span "PASCARD-C3-ENTRY"
               "Guarded composition requires exactly one protected map entry with its typed result read"))

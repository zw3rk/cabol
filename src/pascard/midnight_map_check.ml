type diagnostic = Cabol_midnight.Checked_input.diagnostic

module M = Cabol_midnight.Map_input
module C = Cabol_midnight.Checked_input
module S = Midnight_map_syntax

let frontend = "pascard"
let upper = String.uppercase_ascii
let lower = String.lowercase_ascii

(* Spans arrive zero-based from the syntax layer; copy them faithfully. *)
let to_map_span (span : S.span) : M.span =
  {
    M.filename = span.Ep_syntax.file;
    line_start = span.Ep_syntax.start_p.line;
    col_start = span.Ep_syntax.start_p.col;
    line_end = span.Ep_syntax.end_p.line;
    col_end = span.Ep_syntax.end_p.col;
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

type resolved_type = RBytes32 | RUint64

let resolve_type_name fail (t : S.pascal_type) =
  match t with
  | S.Named (name, span) when lower name = "bytes32" ->
      Some (RBytes32, to_map_span span)
  | S.Named (name, span) when lower name = "uint64" ->
      Some (RUint64, to_map_span span)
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

let check_source ~filename ~source =
  match S.parse ~filename source with
  | Error diagnostics -> Error (List.map convert_syntax diagnostics)
  | Ok program ->
      let errors = ref [] in
      let fail span code message =
        errors := { M.code = code; message; span } :: !errors
      in
      let target =
        if lower program.S.target = "midnightzkirv1" then M.Midnight_zkir_v1
        else (
          fail
            (to_map_span program.S.target_span)
            "PASCARD-MAP-TARGET"
            "PasCard map source requires target MidnightZkirV1";
          M.Unsupported_target program.S.target)
      in
      (* The one public map cell: [Map<Bytes32, Uint64>] with an absent
         initializer, which is the empty map by declaration contract. *)
      let ledger_span = to_map_span program.S.ledger.S.span in
      (match program.S.ledger.S.ledger_type with
      | S.Applied (name, [ S.Named (key, _); S.Named (value, _) ], _)
        when lower name = "map" && lower key = "bytes32"
             && lower value = "uint64" ->
          ()
      | S.Applied (name, _, span) ->
          fail (to_map_span span) "PASCARD-MAP-TYPE"
            ("The public map cell is Map<Bytes32, Uint64>; " ^ name
           ^ " keeps its existing route")
      | S.Named (name, span) ->
          fail (to_map_span span) "PASCARD-MAP-TYPE"
            ("The public map cell is Map<Bytes32, Uint64>; " ^ name
           ^ " keeps its existing route"));
      (match program.S.ledger.S.ledger_init with
      | None -> ()
      | Some (S.Init (_, span)) ->
          fail (to_map_span span) "PASCARD-MAP-INITIALIZER"
            "The public map cell is initially empty; initializers are not admitted");
      let ordinal = ref 0 in
      let fresh_id () =
        let id = { M.frontend; ordinal = !ordinal } in
        incr ordinal;
        id
      in
      let map_id = fresh_id () in
      let ledger_name = program.S.ledger.S.ledger_name in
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
                  if String.equal (compact p.S.param_name) (compact ledger_name)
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
        in
        let resolve_value (expr : S.expression) =
          match expr with
          | S.Ref (name, span) -> (
              let span = to_map_span span in
              match lookup name span with
              | Some (id, M.Uint64) -> Some (M.Reference (id, span))
              | Some _ ->
                  fail span "PASCARD-MAP-TYPE"
                    "Map values are Uint64 public parameters";
                  None
              | None -> None)
          | S.Int_lit (digits, span) ->
              let span = to_map_span span in
              if is_canonical_uint64 digits then
                fail span "PASCARD-MAP-VALUE"
                  "Inserted values are Uint64 public parameters, not literals"
              else
                fail span "PASCARD-MAP-WIDTH"
                  ("Map value literal is outside the full unsigned64 range 0.."
                 ^ uint64_max);
              None
          | S.Call { span; _ } ->
              fail (to_map_span span) "PASCARD-MAP-VALUE"
                "Inserted values are Uint64 public parameters, not computed values";
              None
        in
        let resolve_map_ref (expr : S.expression) =
          match expr with
          | S.Ref (name, span) ->
              let span = to_map_span span in
              if String.equal (compact name) (compact ledger_name) then Some span
              else (
                fail span "PASCARD-MAP-UNKNOWN-REFERENCE"
                  ("Unknown ledger map " ^ name
                 ^ " in entry " ^ circuit.S.circuit_name);
                None)
          | S.Int_lit (_, span) | S.Call { span; _ } ->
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
                  Some (key_expr, key_id_of (Some key_expr), call_span)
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
                        Some (key_id, value_id, key_expr, value_expr, span)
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
                             Some (key_id, amount_id, key_expr, amount_expr, operation, span)
                         | _ -> None)
                    | _ -> None)
               | _ ->
                   fail span "PASCARD-MAP-CALL"
                     "MidnightV1.credit/debit take the ledger map, a key and an amount";
                   None)
        in
        let entry_effects =
          match circuit.S.body with
          | [ S.Return (value, span) ] -> (
              let return_span = to_map_span span in
              match check_read_call value with
              | Some (key_expr, Some key_id, read_span) ->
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
                                    map = map_id;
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
              | ( Some (insert_key, _value_id, key_expr, value_expr, insert_span),
                  Some (read_key_expr, Some read_key, read_span) ) ->
                  if insert_key <> read_key then (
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
                              map = map_id;
                              key = key_expr;
                              value = value_expr;
                              span = insert_span;
                            };
                          M.Return_uint64
                            {
                              value =
                                M.Map_read
                                  {
                                    map = map_id;
                                    key = read_key_expr;
                                    span = read_span;
                                  };
                              span = return_span;
                            };
                        ] )
              | _ -> None
              else
                match check_adjust_stmt insert, check_read_call value with
                | (Some (adjust_key, amount_id, key_expr, amount_expr, operation, adjust_span),
                   Some (read_key_expr, Some read_key, read_span)) ->
                    if adjust_key <> read_key then (
                      fail adjust_span "PASCARD-MAP-KEY"
                        "Adjustment and result read must use the same public key";
                      None)
                    else if List.rev !param_order <> [adjust_key; amount_id] then (
                      fail return_span "PASCARD-MAP-ARGUMENT"
                        "Adjustment entry accepts exactly its public key and Uint64 amount parameters";
                      None)
                    else
                      Some (List.rev !param_order,
                        [M.Adjust_disclosed { map = map_id; key = key_expr;
                           amount = amount_expr; operation; span = adjust_span };
                         M.Return_uint64 { value = M.Map_read { map = map_id;
                           key = read_key_expr; span = read_span }; span = return_span }])
                | _ -> None)
          | [ S.Call stmt ] when lower stmt.S.func_name = "read" ->
              fail (to_map_span stmt.S.span) "PASCARD-MAP-OPERATIONS"
                "Map reads must be returned by their entry";
              None
          | [ S.Call stmt ] -> (
              match check_insert_stmt stmt with
              | Some _ ->
                  fail entry_span "PASCARD-MAP-OPERATIONS"
                    "A disclosed insert or adjustment must be followed by a same-key read in the same entry";
                  None
              | None -> None)
          | [ S.Assign assign ] ->
              fail (to_map_span assign.S.span) "PASCARD-MAP-STATEMENT"
                "Map entries admit only insert/adjust and return-read statements";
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
                result_type = M.Uint64;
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
            additional_maps = [];
            declarations =
              {
                M.id = map_id;
                name = ledger_name;
                value_type = M.Map_bytes32_uint64;
                storage = M.Public_ledger;
                initial_value = M.Empty_map;
                source_metadata = None;
                span = ledger_span;
              }
              :: List.rev !declarations;
            entries;
            span = to_map_span program.S.span;
          }
        in
        (match M.check contract with
        | Ok checked -> Ok checked
        | Error diagnostics -> Error (List.map convert_map diagnostics))

let claims_source = S.claims_source

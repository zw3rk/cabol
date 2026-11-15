open Map_input
module M = Midnight_ir

type result = Outside_subset | Invalid of diagnostic list | Checked of checked

let frontend = "cabol"
let span (loc : Cabol_common.Ast.loc) = {
  filename = loc.filename; line_start = loc.line_start; col_start = loc.col_start;
  line_end = loc.line_end; col_end = loc.col_end;
}
let id ordinal : declaration_id = { frontend; ordinal }
let by_compact (decls : M.declaration list) compact =
  List.find_opt (fun (d : M.declaration) -> d.compact_name = compact) decls

let type_of_decl (d : M.declaration) =
  match d.map_of, d.value_type.compact_type, d.value_type.usage with
  | Some { key_type = Cabol_common.Ast.MapBytestring; value_type = Cabol_common.Ast.MapInteger }, _, _ ->
      Some Map_bytes32_uint64
  | Some { key_type = Cabol_common.Ast.MapBytestring; value_type = Cabol_common.Ast.MapData }, _, _ ->
      Some Map_bytes32_field
  | None, "Bytes<32>", Some Cabol_common.Ast.OctetVector -> Some Bytes32
  | None, "Uint<64>", None -> Some Uint64
  | None, "Field", Some Cabol_common.Ast.Data -> Some Field
  | _ -> None

let ir_errors (ir : M.t) =
  List.filter_map (fun (d : M.diagnostic) ->
    if d.severity = M.Error then
      Some { code = d.code; message = d.message; span = span d.loc }
    else None) ir.diagnostics

let of_two_maps ~target (ir : M.t) (source_map : M.declaration) (target_map : M.declaration) =
  let outside () = Outside_subset in
  let map_shape (d : M.declaration) =
    d.value_type.compact_type = "Map<Bytes<32>, Uint<64>>"
    && d.value = None && d.occurs = None && d.group_path = []
  in
  if not (map_shape source_map && map_shape target_map) then outside ()
  else
    let indexed = List.mapi (fun i (d : M.declaration) -> i, d) ir.declarations in
    let id_for (d : M.declaration) =
      let equal (candidate : M.declaration) =
        candidate.compact_name = d.compact_name && candidate.source_name = d.source_name
        && candidate.storage = d.storage && candidate.value_type = d.value_type
        && candidate.map_of = d.map_of && candidate.value = d.value
        && candidate.occurs = d.occurs && candidate.group_path = d.group_path
        && candidate.loc = d.loc in
      match List.find_opt (fun (_, candidate) -> equal candidate) indexed with
      | Some (ordinal, _) -> id ordinal
      | None -> raise Not_found
    in
    let source_id = id_for source_map and target_id = id_for target_map in
    let declarations = List.map (fun (d : M.declaration) ->
      let storage, initial_value, value_type = match type_of_decl d, d.storage, d.map_of with
        | Some Map_bytes32_uint64, M.Ledger, Some _ -> Public_ledger, Empty_map, Map_bytes32_uint64
        | Some ((Bytes32 | Uint64) as typ), M.Linkage, None -> Public_argument, No_initial_value, typ
        | _ -> raise Not_found in
      { id = id_for d; name = d.source_name; value_type; storage; initial_value;
        source_metadata = Some { group_path = d.group_path; picture = d.value_type.picture;
          usage = (match d.value_type.usage with
            | Some Cabol_common.Ast.OctetVector -> Some "OCTET-VECTOR"
            | None -> None | _ -> raise Not_found) };
        span = span d.loc }) ir.declarations in
    let find_decl name = List.find_opt (fun (d : M.declaration) -> d.compact_name = name) ir.declarations in
    let public_reference where raw expected =
      match find_decl (String.trim raw) with
      | Some d when d.map_of = None && d.storage = M.Linkage
                    && type_of_decl d = Some expected -> Reference (id_for d, span where)
      | _ -> raise Not_found
    in
    let map_read where (map_name : string) (expression : M.expression) =
      let raw = String.trim expression.compact in
      let prefixes = [map_name ^ ".lookup("; map_name ^ "("] in
      let rec parse = function
        | [] -> raise Not_found
        | prefix :: rest ->
            let plen = String.length prefix and len = String.length raw in
            if len > plen && String.starts_with ~prefix raw && raw.[len - 1] = ')' then
              let key = String.sub raw plen (len - plen - 1) |> String.trim in
              let key = public_reference where key Bytes32 in
              Map_read { map = (if map_name = source_map.compact_name then source_id else target_id);
                key; span = span where }
            else parse rest
      in parse prefixes
    in
    let key_of where (expression : M.expression) =
      public_reference where expression.compact Bytes32
    in
    let delta_of where map_name operation key (value : M.expression) =
      let operator = match operation with M.Map_add -> "+" | M.Map_subtract -> "-" | _ -> raise Not_found in
      let prefix = "(" ^ map_name ^ ".lookup(" ^ String.trim key.Midnight_ir.compact ^ ") " ^ operator ^ " " in
      let raw = String.trim value.compact in
      if not (String.starts_with ~prefix raw) || raw.[String.length raw - 1] <> ')' then raise Not_found;
      let amount = String.sub raw (String.length prefix) (String.length raw - String.length prefix - 1) |> String.trim in
      public_reference where amount Uint64
    in
    let entries = List.mapi (fun index (c : M.circuit) ->
      if c.return_type <> "Uint<64>" then raise Not_found;
      let arguments = List.map id_for c.public_args in
      let effects = match c.body with
        | [ M.MapInsert { map_name = source_name; key = source_key; value = source_value;
              operation = M.Map_subtract; disclosure = true; loc = source_loc };
            M.MapInsert { map_name = target_name; key = target_key; value = target_value;
              operation = M.Map_add; disclosure = true; loc = target_loc };
            M.Return { value = result; value_type = "Uint<64>"; loc = return_loc } ]
          when source_name = source_map.compact_name && target_name = target_map.compact_name ->
            let key = key_of source_loc source_key in
            let target_key_expr = target_key in
            let target_key = key_of target_loc target_key_expr in
            let amount = delta_of source_loc source_name M.Map_subtract source_key source_value in
            let target_amount = delta_of target_loc target_name M.Map_add target_key_expr target_value in
            let returned = map_read return_loc target_name result in
            (match key, target_key, amount, target_amount, returned with
            | Reference (key_id, _), Reference (target_key_id, _),
              Reference (amount_id, _), Reference (target_amount_id, _),
              Map_read { map = result_map; key = Reference (result_key, _); _ }
              when key_id = target_key_id && amount_id = target_amount_id
                   && arguments = [key_id; amount_id] && result_map = target_id
                   && result_key = key_id ->
                [Cross_cell_transfer_disclosed { source_map = source_id; target_map = target_id;
                  key; amount; span = span source_loc };
                 Return_uint64 { value = returned; span = span return_loc }]
            | _ -> raise Not_found)
        | [ M.MapInsert { map_name; key; value; operation = M.Map_insert;
              disclosure = true; loc = insert_loc };
            M.Return { value = result; value_type = "Uint<64>"; loc = return_loc } ]
          when map_name = source_map.compact_name || map_name = target_map.compact_name ->
            let map_id = if map_name = source_map.compact_name then source_id else target_id in
            let key = key_of insert_loc key in
            let value = public_reference insert_loc value.compact Uint64 in
            let returned = map_read return_loc map_name result in
            (match key, value, returned with
            | Reference (key_id, _), Reference (value_id, _),
              Map_read { map = result_map; key = Reference (result_key, _); _ }
              when result_map = map_id && result_key = key_id && arguments = [key_id; value_id] ->
                [Insert_disclosed { map = map_id; key; value; span = span insert_loc };
                 Return_uint64 { value = returned; span = span return_loc }]
            | _ -> raise Not_found)
        | [ M.Return { value; value_type = "Uint<64>"; loc = return_loc } ]
          when arguments <> [] ->
            let map_name = match value.compact with
              | text when String.starts_with ~prefix:(source_map.compact_name ^ ".lookup(") text -> source_map.compact_name
              | text when String.starts_with ~prefix:(target_map.compact_name ^ ".lookup(") text -> target_map.compact_name
              | _ -> raise Not_found in
            let value = map_read return_loc map_name value in
            (match value with Map_read { key = Reference (key_id, _); _ } when arguments = [key_id] ->
              [Return_uint64 { value; span = span return_loc }]
            | _ -> raise Not_found)
        | _ -> raise Not_found in
      { id = id (List.length declarations + index); name = c.source_name; arguments;
        effects; result_type = Uint64; span = span c.loc }) ir.circuits in
    let contract = { frontend; name = ir.contract_name; target; map = source_id;
      additional_maps = [target_id]; declarations; entries; span = span (List.hd ir.circuits).loc } in
    match check contract with Ok checked -> Checked checked | Error diagnostics -> Invalid diagnostics

let of_field_map ~target (ir : M.t) (map : M.declaration) =
  let outside () = Outside_subset in
  if map.value_type.compact_type <> "Map<Bytes<32>, Field>"
     || map.value <> None || map.occurs <> None || map.group_path <> [] then outside ()
  else
  let map_id =
    let rec find i = function
      | [] -> None
      | (d : M.declaration) :: rest -> if d.compact_name = map.compact_name then Some (id i) else find (i + 1) rest
    in find 0 ir.declarations
  in
  (match map_id with None -> outside () | Some map_id ->
    let indexed_decls = List.mapi (fun i (d : M.declaration) -> i, d) ir.declarations in
    let id_for (d : M.declaration) =
      let same_declaration (candidate : M.declaration) =
        candidate.compact_name = d.compact_name
        && candidate.source_name = d.source_name
        && candidate.storage = d.storage
        && candidate.value_type = d.value_type
        && candidate.map_of = d.map_of
        && candidate.value = d.value
        && candidate.occurs = d.occurs
        && candidate.group_path = d.group_path
        && candidate.loc = d.loc
      in
      match List.find_opt (fun (_, candidate) -> same_declaration candidate) indexed_decls with
      | Some (ordinal, _) -> id ordinal
      | None -> raise Not_found
    in
    let decls = List.map (fun (d : M.declaration) ->
      match type_of_decl d, d.storage, d.map_of, d.value, d.occurs, d.group_path with
      | Some Map_bytes32_field, M.Ledger, Some _, None, None, []
        when d.value_type.picture = None && d.value_type.usage = None ->
          { id = id_for d; name = d.source_name; value_type = Map_bytes32_field;
            storage = Public_ledger; initial_value = Empty_map;
            source_metadata = Some { group_path = d.group_path; picture = d.value_type.picture; usage = None };
            span = span d.loc }
      | Some Bytes32, M.Linkage, None, None, None, [] ->
          { id = id_for d; name = d.source_name; value_type = Bytes32;
            storage = Public_argument; initial_value = No_initial_value;
            source_metadata = Some { group_path = d.group_path; picture = d.value_type.picture;
              usage = (match d.value_type.usage with Some Cabol_common.Ast.OctetVector -> Some "OCTET-VECTOR" | None -> None | _ -> raise Not_found) };
            span = span d.loc }
      | Some Field, M.Linkage, None, None, None, [] ->
          { id = id_for d; name = d.source_name; value_type = Field;
            storage = Public_argument; initial_value = No_initial_value;
            source_metadata = Some { group_path = d.group_path; picture = d.value_type.picture;
              usage = (match d.value_type.usage with Some Cabol_common.Ast.Data -> Some "DATA" | None -> None | _ -> raise Not_found) };
            span = span d.loc }
      | _ -> raise Not_found) ir.declarations in
    let find_decl_by_id wanted =
      List.find_opt (fun (d : declaration) -> d.id = wanted) decls in
    let public_reference where raw expected =
      match by_compact ir.declarations (String.trim raw) with
      | Some d when d.map_of = None && d.storage = M.Linkage
                && type_of_decl d = Some expected -> Reference (id_for d, span where)
      | _ -> raise Not_found
    in
    let parse_map_read where (expression : M.expression) =
      (* Midnight_ir lowers CABOL `MAP(KEY)` to `map.lookup(key)` in
         M.Return.value, whereas Map_input_lower renders `map(key)`;
         recognize both exact forms and require a Bytes32 linkage key. *)
      let raw = String.trim expression.compact in
      let prefixes = [map.compact_name ^ "("; map.compact_name ^ ".lookup("] in
      let rec parse = function
        | [] -> raise Not_found
        | prefix :: rest ->
          let plen = String.length prefix and len = String.length raw in
          if len > plen && String.sub raw 0 plen = prefix && raw.[len - 1] = ')' then
            let key_name = String.trim (String.sub raw plen (len - plen - 1)) in
            (match by_compact ir.declarations key_name with
            | Some key when key.map_of = None && key.storage = M.Linkage
                            && type_of_decl key = Some Bytes32 ->
                Map_read {
                  map = map_id; key = Reference (id_for key, span where); span = span where }
            | _ -> raise Not_found)
          else parse rest
      in parse prefixes
    in
    let entries = List.mapi (fun index (c : M.circuit) ->
      let arguments = List.map id_for c.public_args in
      let arg_type aid =
        match find_decl_by_id aid with Some d -> d.value_type | None -> raise Not_found in
      if c.return_type = "[]" then begin
        if List.length arguments <> 2 then raise Not_found;
        let arg_types = List.map arg_type arguments in
        let has_bytes = List.mem Bytes32 arg_types and has_field = List.mem Field arg_types in
        if not (has_bytes && has_field) then raise Not_found;
        let insert, exit_opt = match c.body with
          | [M.MapInsert _ as insert] -> (insert, None)
          | [M.MapInsert _ as insert; M.ExitCircuit exit_loc] -> (insert, Some exit_loc)
          | _ -> raise Not_found in
        let effects = match insert with
          | M.MapInsert { map_name; key; value; operation = M.Map_insert; disclosure = true; loc } ->
              if map_name <> map.compact_name then raise Not_found;
              let key_raw = String.trim key.compact and value_raw = String.trim value.compact in
              let key_decl = match by_compact ir.declarations key_raw with
                | Some d when d.map_of = None && d.storage = M.Linkage -> d | _ -> raise Not_found in
              let value_decl = match by_compact ir.declarations value_raw with
                | Some d when d.map_of = None && d.storage = M.Linkage -> d | _ -> raise Not_found in
              let key_id = id_for key_decl and value_id = id_for value_decl in
              (match find_decl_by_id key_id, find_decl_by_id value_id with
              | Some kd, Some vd when kd.value_type = Bytes32 && vd.value_type = Field -> ()
              | _ -> raise Not_found);
              let sorted_args = List.sort compare arguments
              and sorted_expected = List.sort compare [key_id; value_id] in
              if sorted_args <> sorted_expected then raise Not_found;
              let insert_effect = Insert_disclosed { map = map_id;
                key = Reference (key_id, span loc); value = Reference (value_id, span loc);
                span = span loc } in
              (match exit_opt with
              | None -> [insert_effect]
              | Some exit_loc -> [insert_effect; Exit_circuit { span = span exit_loc }])
          | _ -> raise Not_found in
        { id = id (List.length decls + index); name = c.source_name; arguments;
          effects; result_type = Unit; span = span c.loc }
      end else if c.return_type = "Field" then begin
        let effects = match c.body with
          | [M.MapInsert { map_name; key; value; operation = M.Map_insert;
              disclosure = true; loc = insert_loc };
             M.Return { value = result; value_type = "Field"; loc = return_loc }]
            when map_name = map.compact_name ->
              let key = public_reference insert_loc key.compact Bytes32 in
              let value = public_reference insert_loc value.compact Field in
              let returned = parse_map_read return_loc result in
              (match key, value, returned with
              | Reference (key_id, _), Reference (value_id, _),
                Map_read { map = result_map; key = Reference (result_key, _); _ }
                when result_map = map_id && result_key = key_id && arguments = [key_id; value_id] ->
                  [Insert_disclosed { map = map_id; key; value; span = span insert_loc };
                   Return_field { value = returned; span = span return_loc }]
              | _ -> raise Not_found)
          | [M.Return { value; value_type = "Field"; loc = return_loc }] ->
              let value = parse_map_read return_loc value in
              (match value with Map_read { key = Reference (key_id, _); _ } when arguments = [key_id] ->
                [Return_field { value; span = span return_loc }]
              | _ -> raise Not_found)
          | _ -> raise Not_found in
        { id = id (List.length decls + index); name = c.source_name; arguments;
          effects; result_type = Field; span = span c.loc }
      end else raise Not_found) ir.circuits in
    let contract = { frontend; name = ir.contract_name; target; map = map_id; additional_maps = [];
      declarations = decls; entries; span = span (List.hd ir.circuits).loc } in
    (match check contract with Ok checked -> Checked checked | Error diagnostics -> Invalid diagnostics))

let of_ir ~target (ir : M.t) =
  try
  let errors = ir_errors ir in
  if errors <> [] then Invalid errors else
  let outside () = Outside_subset in
  if target <> Midnight_zkir_v1 || ir.synthetic_values <> [] || ir.circuits = [] then outside () else
  let maps = List.filter (fun (d : M.declaration) -> d.storage = M.Ledger && d.map_of <> None) ir.declarations in
  match maps with
  | [source_map; target_map] -> of_two_maps ~target ir source_map target_map
  | [map] when map.value_type.compact_type = "Map<Bytes<32>, Field>" ->
      of_field_map ~target ir map
  | [map] ->
    if map.value_type.compact_type <> "Map<Bytes<32>, Uint<64>>"
       || map.value <> None || map.occurs <> None || map.group_path <> [] then outside ()
    else
    let map_id =
      let rec find i = function
        | [] -> None
        | (d : M.declaration) :: rest -> if d.compact_name = map.compact_name then Some (id i) else find (i + 1) rest
      in find 0 ir.declarations
    in
    (match map_id with None -> outside () | Some map_id ->
      let indexed_decls = List.mapi (fun i (d : M.declaration) -> i, d) ir.declarations in
      let id_for (d : M.declaration) =
        let same_declaration (candidate : M.declaration) =
          candidate.compact_name = d.compact_name
          && candidate.source_name = d.source_name
          && candidate.storage = d.storage
          && candidate.value_type = d.value_type
          && candidate.map_of = d.map_of
          && candidate.value = d.value
          && candidate.occurs = d.occurs
          && candidate.group_path = d.group_path
          && candidate.loc = d.loc
        in
        match List.find_opt (fun (_, candidate) -> same_declaration candidate) indexed_decls with
        | Some (ordinal, _) -> id ordinal
        | None -> raise Not_found
      in
      let decls = List.map (fun (d : M.declaration) ->
        match type_of_decl d, d.storage, d.map_of, d.value, d.occurs, d.group_path with
        | Some Map_bytes32_uint64, M.Ledger, Some _, None, None, []
          when d.value_type.picture = None && d.value_type.usage = None ->
            { id = id_for d; name = d.source_name; value_type = Map_bytes32_uint64;
              storage = Public_ledger; initial_value = Empty_map;
              source_metadata = Some { group_path = d.group_path; picture = d.value_type.picture; usage = None };
              span = span d.loc }
        | Some ((Bytes32 | Uint64) as typ), M.Linkage, None, None, None, [] ->
            { id = id_for d; name = d.source_name; value_type = typ;
              storage = Public_argument; initial_value = No_initial_value;
              source_metadata = Some { group_path = d.group_path; picture = d.value_type.picture;
                usage = (match d.value_type.usage with Some Cabol_common.Ast.OctetVector -> Some "OCTET-VECTOR" | None -> None | _ -> raise Not_found) };
              span = span d.loc }
        | _ -> raise Not_found) ir.declarations in
      let parse_map_read (where : Cabol_common.Ast.loc) (expression : M.expression) =
        let raw = String.trim expression.compact in
        let prefixes = [map.compact_name ^ "("; map.compact_name ^ ".lookup("] in
        let rec parse = function
          | [] -> raise Not_found
          | prefix :: rest ->
            let plen = String.length prefix and len = String.length raw in
            if len > plen && String.sub raw 0 plen = prefix && raw.[len - 1] = ')' then
              let key_name = String.trim (String.sub raw plen (len - plen - 1)) in
              (match by_compact ir.declarations key_name with
              | Some key when key.map_of = None -> Map_read {
                  map = map_id; key = Reference (id_for key, span where); span = span where }
              | _ -> raise Not_found)
            else parse rest
        in parse prefixes
      in
      let expression (where : Cabol_common.Ast.loc) (e : M.expression) =
        let raw = String.trim e.compact in
        match by_compact ir.declarations raw with
        | Some d when d.map_of = None -> Reference (id_for d, span where)
        | _ when raw <> "" && String.for_all (fun ch -> ch >= '0' && ch <= '9') raw ->
            Uint64_literal (raw, span where)
        | _ -> parse_map_read where e
      in
      let adjustment_amount (where : Cabol_common.Ast.loc) map_name
          (key : M.expression) operation (value : M.expression) =
        (* The source IR already renders the effective inserted value. Recover
           only the exact old-left, same-map/key shape emitted by its ADD and
           SUBTRACT lowering; the checked input stores the original amount. *)
        let operator = match operation with M.Map_add -> "+" | _ -> "-" in
        let prefix = "(" ^ map_name ^ ".lookup(" ^ String.trim key.compact ^ ") " ^ operator ^ " " in
        let raw = String.trim value.compact in
        let prefix_len = String.length prefix in
        if String.length raw <= prefix_len || not (String.starts_with ~prefix raw)
           || raw.[String.length raw - 1] <> ')' then raise Not_found;
        let amount = String.trim (String.sub raw prefix_len (String.length raw - prefix_len - 1)) in
        match expression where (M.expression amount amount) with
        | (Reference _ | Uint64_literal _) as amount -> amount
        | Map_read _ -> raise Not_found
      in
      let same_amount left right = match left, right with
        | Reference (a, _), Reference (b, _) -> a = b
        | Uint64_literal (a, _), Uint64_literal (b, _) -> a = b
        | _ -> false
      in
      let parse_equal_keys (where : Cabol_common.Ast.loc) (condition : M.expression) =
        match Direct_zkir_plan.parse_top_level_binary condition.compact with
        | Some (left, "==", right) ->
            let normalize text = Direct_zkir_plan.strip_balanced_outer_parens (String.trim text) in
            let left = normalize left and right = normalize right in
            let source_key = expression where (M.expression left left) in
            let target_key = expression where (M.expression right right) in
            (match source_key, target_key with
            | Reference _, Reference _ -> source_key, target_key
            | _ -> raise Not_found)
        | _ -> raise Not_found
      in
      let transfer_effects (circuit : M.circuit) arguments =
        match circuit.body with
        | [ M.If { condition; then_body = [M.Reject rejection]; else_body = []; loc = guard_loc };
            M.MapInsert { map_name = source_map; key = source_key; value = source_value;
              operation = M.Map_subtract; disclosure = true; loc = source_loc };
            M.MapInsert { map_name = target_map; key = target_key; value = target_value;
              operation = M.Map_add; disclosure = true; loc = target_loc };
            M.Return { value; value_type = "Uint<64>"; loc = return_loc } ]
          when source_map = map.compact_name && target_map = map.compact_name ->
            let source_key_t, target_key_t = parse_equal_keys guard_loc condition in
            let source_id = match source_key_t with Reference (id, _) -> id | _ -> assert false in
            let target_id = match target_key_t with Reference (id, _) -> id | _ -> assert false in
            let source_write_key = expression source_loc source_key in
            let target_write_key = expression target_loc target_key in
            let same_reference left right = match left, right with
              | Reference (left_id, _), Reference (right_id, _) -> left_id = right_id
              | _ -> false in
            if not (same_reference source_write_key source_key_t
                    && same_reference target_write_key target_key_t) then raise Not_found;
            let amount = adjustment_amount source_loc source_map source_key M.Map_subtract source_value in
            let target_amount = adjustment_amount target_loc target_map target_key M.Map_add target_value in
            if not (same_amount amount target_amount) then raise Not_found;
            let expected_arguments = match amount with
              | Reference (amount_id, _) -> [source_id; target_id; amount_id]
              | Uint64_literal _ -> [source_id; target_id]
              | Map_read _ -> raise Not_found in
            if arguments <> expected_arguments then raise Not_found;
            let returned = parse_map_read return_loc value in
            (match returned with
            | Map_read { key = Reference (returned_id, _); _ } when returned_id = target_id ->
                let reason = match rejection.reason with Some reason when reason <> "" -> reason | _ -> raise Not_found in
                [ Transfer_disclosed { map = map_id; source_key = source_key_t;
                    target_key = target_key_t; amount;
                    same_key_rejection = { code = rejection.code; message = reason;
                      span = span guard_loc };
                    span = span source_loc };
                  Return_uint64 { value = returned; span = span return_loc } ]
            | _ -> raise Not_found)
        | _ -> raise Not_found
      in
        let entries = List.mapi (fun index (c : M.circuit) ->
          if c.return_type = "[]" then begin
            let arguments = List.map id_for c.public_args in
            if List.length arguments <> 2 then raise Not_found;
            let find_decl aid =
              match List.find_opt (fun (d : declaration) -> d.id = aid) decls with
              | Some d -> d | None -> raise Not_found in
            let arg_types = List.map (fun aid -> (find_decl aid).value_type) arguments in
            if not (List.mem Bytes32 arg_types && List.mem Uint64 arg_types) then raise Not_found;
            let insert, exit_opt = match c.body with
              | [M.MapInsert _ as insert] -> (insert, None)
              | [M.MapInsert _ as insert; M.ExitCircuit exit_loc] -> (insert, Some exit_loc)
              | _ -> raise Not_found in
            let effects = match insert with
              | M.MapInsert { map_name; key; value; operation = M.Map_insert; disclosure = true; loc }
                when map_name = map.compact_name ->
                  let key_expr = expression loc key and value_expr = expression loc value in
                  (match key_expr, value_expr with
                  | Reference (key_id, _), Reference (value_id, _)
                    when key_id <> value_id ->
                      (match (find_decl key_id).value_type, (find_decl value_id).value_type with
                      | Bytes32, Uint64 -> ()
                      | _ -> raise Not_found);
                      let sorted_args = List.sort compare arguments
                      and sorted_expected = List.sort compare [key_id; value_id] in
                      if sorted_args <> sorted_expected then raise Not_found;
                      let insert_effect = Insert_disclosed { map = map_id;
                        key = key_expr; value = value_expr; span = span loc } in
                      (match exit_opt with
                      | None -> [insert_effect]
                      | Some exit_loc -> [insert_effect; Exit_circuit { span = span exit_loc }])
                  | _ -> raise Not_found)
              | _ -> raise Not_found in
            { id = id (List.length decls + index); name = c.source_name; arguments;
              effects; result_type = Unit; span = span c.loc }
          end else if c.return_type = "Uint<64>" then begin
            let arguments = List.map id_for c.public_args in
            let effects = match c.body with
            | M.If { then_body = [M.Reject _]; _ } :: _ -> transfer_effects c arguments
            | _ -> List.map (function
              | M.MapInsert { map_name; key; value; operation = M.Map_insert; disclosure = true; loc }
                when map_name = map.compact_name ->
                  Insert_disclosed { map = map_id; key = expression loc key;
                    value = expression loc value; span = span loc }
              | M.MapInsert { map_name; key; value;
                  operation = ((M.Map_add | M.Map_subtract) as operation);
                  disclosure = true; loc }
                when map_name = map.compact_name ->
                  Adjust_disclosed { map = map_id; key = expression loc key;
                    amount = adjustment_amount loc map_name key operation value;
                    operation = (match operation with M.Map_add -> Credit | _ -> Debit);
                    span = span loc }
              | M.Return { value; value_type = "Uint<64>"; loc } ->
                  Return_uint64 { value = parse_map_read loc value; span = span loc }
              | _ -> raise Not_found) c.body in
            { id = id (List.length decls + index); name = c.source_name; arguments;
              effects; result_type = Uint64; span = span c.loc }
          end else raise Not_found) ir.circuits in
        let contract = { frontend; name = ir.contract_name; target; map = map_id; additional_maps = [];
          declarations = decls; entries; span = span (List.hd ir.circuits).loc } in
        (match check contract with Ok checked -> Checked checked | Error diagnostics -> Invalid diagnostics))
  | _ -> outside ()
  with Not_found -> Outside_subset

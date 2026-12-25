open Map_input
module M = Midnight_ir

let compact_name = M.compact_name_of_identifier
let loc (s : span) : Cabol_common.Ast.loc = {
  filename = s.filename; line_start = s.line_start; line_end = s.line_end;
  col_start = s.col_start; col_end = s.col_end;
}

let lower ?(extra_used_names = []) checked =
  let c = contract checked in
  let decl (id : declaration_id) = List.find (fun (d : declaration) -> d.id = id) c.declarations in
  let native_name id =
    let d = decl id in
    if d.storage = Public_argument then Map_input.native_name checked id else compact_name d.name
  in
  let native_type = function
    | Bytes32 -> { M.picture = Some "X(32)"; usage = Some Cabol_common.Ast.OctetVector; compact_type = "Bytes<32>" }
    | Uint64 -> { M.picture = None; usage = None; compact_type = "Uint<64>" }
    | Field -> { M.picture = None; usage = Some Cabol_common.Ast.Data; compact_type = "Field" }
    | Map_bytes32_uint64 -> { M.picture = None; usage = None; compact_type = "Map<Bytes<32>, Uint<64>>" }
    | Map_bytes32_field -> { M.picture = None; usage = None; compact_type = "Map<Bytes<32>, Field>" }
    | Unit -> { M.picture = None; usage = None; compact_type = "[]" }
  in
  let mdecl (d : declaration) = {
    M.source_name = d.name;
    compact_name = native_name d.id;
    group_path = (match d.source_metadata with None -> [] | Some metadata -> metadata.group_path);
    storage = (match d.storage with Public_ledger -> M.Ledger | Public_argument -> M.Linkage);
    value_type = (match d.source_metadata with
      | None -> native_type d.value_type
      | Some metadata -> { (native_type d.value_type) with
          M.picture = metadata.picture;
          usage = (match metadata.usage with
            | Some "OCTET-VECTOR" -> Some Cabol_common.Ast.OctetVector
            | Some "DATA" -> Some Cabol_common.Ast.Data
            | _ -> None) });
    map_of = (if d.storage = Public_ledger then
      match d.value_type with
      | Map_bytes32_field ->
          Some { Cabol_common.Ast.key_type = MapBytestring; value_type = MapData }
      | _ ->
          Some { Cabol_common.Ast.key_type = MapBytestring; value_type = MapInteger } else None);
    occurs = None;
    value = None;
    loc = loc d.span;
  } in
  let rec render = function
    | Reference (id, _) ->
        let d = decl id in
        M.expression d.name (native_name id)
    | Uint64_literal (n, _) -> M.expression n n
    | Map_read { map; key; _ } ->
        let d = decl map and key = render key in
        M.expression (String.lowercase_ascii d.name ^ "(" ^ key.source ^ ")")
          (compact_name d.name ^ ".lookup(" ^ key.compact ^ ")")
  in
  let generated = ref [] in
  (* Seed with every externally-owned name the composed IR will carry
     (privacy-side declarations merged in by Map_privacy_input_lower) so
     generated __c4_/__c5_ locals can never collide with them: fresh_local
     suffixes past any seeded name instead of shadowing it. *)
  let used_names = ref (extra_used_names @ List.map (fun (d : declaration) -> compact_name d.name) c.declarations) in
  let fresh_local prefix entry field span =
    let base = prefix ^ compact_name entry ^ "_" ^ field in
    let rec choose suffix =
      let candidate = base ^ (if suffix = 0 then "" else "_" ^ string_of_int suffix) in
      if List.mem candidate !used_names then choose (suffix + 1) else candidate in
    let name = choose 0 in
    used_names := name :: !used_names;
    generated := !generated @ [{ M.source_name = String.uppercase_ascii name;
      compact_name = name; group_path = []; storage = M.Working;
      value_type = { M.picture = None; usage = None; compact_type = "Uint<64>" };
      map_of = None; occurs = None; value = None; loc = loc span }];
    M.expression name name
  in
  let assign target source span =
    M.Assign { target; source; disclosure = false; loc = loc span }
  in
  let circuits = List.map (fun (entry : entry) ->
    let is_unit_entry = entry.result_type = Unit in
    let body = List.concat_map (function
      | Insert_disclosed { map; key; value; span } ->
          [M.MapInsert { map_name = native_name map; key = render key; value = render value;
            operation = M.Map_insert; disclosure = true; loc = loc span }]
      | Adjust_disclosed { map; key; amount; operation; span } ->
          let key = render key and amount = render amount in
          let map_name = native_name map in
          let operator = match operation with Credit -> "+" | Debit -> "-" in
          (* Execution-IR mapWrite metadata describes the source operation;
             the inserted wire must already contain the new value. Expand
             exactly once here so execution and native constraints share the
             same old-value read and checked arithmetic expression. *)
          let value = M.expression
            ("(" ^ map_name ^ "(" ^ key.source ^ ") " ^ operator ^ " " ^ amount.source ^ ")")
            ("(" ^ map_name ^ ".lookup(" ^ key.compact ^ ") " ^ operator ^ " " ^ amount.compact ^ ")") in
          [M.MapInsert { map_name; key; value;
            operation = (match operation with Credit -> M.Map_add | Debit -> M.Map_subtract);
            disclosure = true; loc = loc span }]
      | Transfer_disclosed { map; source_key; target_key; amount;
          same_key_rejection; span } ->
          let map_decl = decl map in
          let map_name = native_name map in
          let source_key = render source_key and target_key = render target_key in
          let amount = render amount in
          let source_old = fresh_local "__c4_" entry.name "source_old" span in
          let target_old = fresh_local "__c4_" entry.name "target_old" span in
          let source_new = fresh_local "__c4_" entry.name "source_new" span in
          let target_new = fresh_local "__c4_" entry.name "target_new" span in
          let key_equal = M.expression
            ("(" ^ source_key.source ^ " = " ^ target_key.source ^ ")")
            ("(" ^ source_key.compact ^ " == " ^ target_key.compact ^ ")") in
          let map_read (key : M.expression) = M.expression
            (String.lowercase_ascii map_decl.name ^ "(" ^ key.source ^ ")")
            (compact_name map_decl.name ^ ".lookup(" ^ key.compact ^ ")") in
          let source_read = map_read source_key and target_read = map_read target_key in
          let source_result = M.expression
            ("(" ^ source_old.source ^ " - " ^ amount.source ^ ")")
            ("(" ^ source_old.compact ^ " - " ^ amount.compact ^ ")") in
          let target_result = M.expression
            ("(" ^ target_old.source ^ " + " ^ amount.source ^ ")")
            ("(" ^ target_old.compact ^ " + " ^ amount.compact ^ ")") in
          [ M.If { condition = key_equal;
              then_body = [M.Reject { code = same_key_rejection.code;
                reason = Some same_key_rejection.message; loc = loc same_key_rejection.span }];
              else_body = []; loc = loc same_key_rejection.span };
            assign source_old source_read span;
            assign target_old target_read span;
            assign source_new source_result span;
            assign target_new target_result span;
            M.MapInsert { map_name; key = source_key; value = source_new;
              operation = M.Map_subtract; disclosure = true; loc = loc span };
            M.MapInsert { map_name; key = target_key; value = target_new;
              operation = M.Map_add; disclosure = true; loc = loc span } ]
      | Cross_cell_transfer_disclosed { source_map; target_map; key; amount; span } ->
          let source_map_decl = decl source_map and target_map_decl = decl target_map in
          let source_map_name = compact_name source_map_decl.name
          and target_map_name = compact_name target_map_decl.name in
          let key = render key and amount = render amount in
          let source_old = fresh_local "__c5_" entry.name "source_old" span in
          let target_old = fresh_local "__c5_" entry.name "target_old" span in
          let source_new = fresh_local "__c5_" entry.name "source_new" span in
          let target_new = fresh_local "__c5_" entry.name "target_new" span in
          let map_read (map_decl : declaration) map_name =
            M.expression
              (String.lowercase_ascii map_decl.name ^ "(" ^ key.source ^ ")")
              (map_name ^ ".lookup(" ^ key.compact ^ ")") in
          let source_old_read = map_read source_map_decl source_map_name
          and target_old_read = map_read target_map_decl target_map_name in
          let source_result = M.expression
            ("(" ^ source_old.source ^ " - " ^ amount.source ^ ")")
            ("(" ^ source_old.compact ^ " - " ^ amount.compact ^ ")") in
          let target_result = M.expression
            ("(" ^ target_old.source ^ " + " ^ amount.source ^ ")")
            ("(" ^ target_old.compact ^ " + " ^ amount.compact ^ ")") in
          [ assign source_old source_old_read span;
            assign target_old target_old_read span;
            assign source_new source_result span;
            assign target_new target_result span;
            M.MapInsert { map_name = source_map_name; key; value = source_new;
              operation = M.Map_subtract; disclosure = true; loc = loc span };
            M.MapInsert { map_name = target_map_name; key; value = target_new;
              operation = M.Map_add; disclosure = true; loc = loc span } ]
      | Return_uint64 { value; span } ->
          [M.Return { value = render value; value_type = "Uint<64>"; loc = loc span }]
      | Return_field { value; span } ->
          [M.Return { value = render value; value_type = "Field"; loc = loc span }]
      | Exit_circuit { span } ->
          [M.ExitCircuit (loc span)]) entry.effects in
    let ends_with_exit = match List.rev entry.effects with
      | Exit_circuit _ :: _ -> true
      | _ -> false in
    let body =
      if is_unit_entry && not ends_with_exit then body @ [M.ExitCircuit (loc entry.span)]
      else body in
    { M.source_name = entry.name; compact_name = compact_name entry.name;
      public_args = List.map (fun id -> mdecl (decl id)) entry.arguments;
      return_type = (match entry.result_type with Unit -> "[]" | Field -> "Field" | _ -> "Uint<64>"); body; loc = loc entry.span }) c.entries in
  { M.contract_name = c.name; compact_name = compact_name c.name;
    declarations = List.map mdecl c.declarations @ !generated; synthetic_values = []; conditions = [];
    circuits; diagnostics = [] }

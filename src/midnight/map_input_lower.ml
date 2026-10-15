open Map_input
module M = Midnight_ir

let compact_name = M.compact_name_of_identifier
let loc (s : span) : Cabol_common.Ast.loc = {
  filename = s.filename; line_start = s.line_start; line_end = s.line_end;
  col_start = s.col_start; col_end = s.col_end;
}

let lower checked =
  let c = contract checked in
  let decl (id : declaration_id) = List.find (fun (d : declaration) -> d.id = id) c.declarations in
  let native_name id =
    let d = decl id in
    if d.storage = Public_argument then Map_input.native_name checked id else compact_name d.name
  in
  let native_type = function
    | Bytes32 -> { M.picture = Some "X(32)"; usage = Some Cabol_common.Ast.OctetVector; compact_type = "Bytes<32>" }
    | Uint64 -> { M.picture = None; usage = None; compact_type = "Uint<64>" }
    | Map_bytes32_uint64 -> { M.picture = None; usage = None; compact_type = "Map<Bytes<32>, Uint<64>>" }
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
          usage = (match metadata.usage with Some "OCTET-VECTOR" -> Some Cabol_common.Ast.OctetVector | _ -> None) });
    map_of = (if d.storage = Public_ledger then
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
  let circuits = List.map (fun (entry : entry) ->
    let body = List.map (function
      | Insert_disclosed { map; key; value; span } ->
          M.MapInsert { map_name = native_name map; key = render key; value = render value;
            operation = M.Map_insert; disclosure = true; loc = loc span }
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
          M.MapInsert { map_name; key; value;
            operation = (match operation with Credit -> M.Map_add | Debit -> M.Map_subtract);
            disclosure = true; loc = loc span }
      | Return_uint64 { value; span } ->
          M.Return { value = render value; value_type = "Uint<64>"; loc = loc span }) entry.effects in
    { M.source_name = entry.name; compact_name = compact_name entry.name;
      public_args = List.map (fun id -> mdecl (decl id)) entry.arguments;
      return_type = "Uint<64>"; body; loc = loc entry.span }) c.entries in
  { M.contract_name = c.name; compact_name = compact_name c.name;
    declarations = List.map mdecl c.declarations; synthetic_values = []; conditions = [];
    circuits; diagnostics = [] }

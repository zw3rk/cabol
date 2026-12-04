open Bounded_vector_input
module M = Midnight_ir
module A = Cabol_common.Ast

let loc (s : span) : A.loc = {
  filename = s.filename;
  line_start = s.line_start;
  line_end = s.line_end;
  col_start = s.col_start;
  col_end = s.col_end;
}

let lower checked =
  let source = contract checked in
  let ledger_compact = M.compact_name_of_identifier source.ledger_name in
  let vector_compact = M.compact_name_of_identifier source.vector_name in
  let ledger_type = { M.picture = None; usage = None; compact_type = "Uint<64>" }
  and vector_type = { M.picture = None; usage = None; compact_type = "Vector<Uint<64>>" } in
  let ledger_decl = {
    M.source_name = source.ledger_name;
    compact_name = ledger_compact;
    group_path = [];
    storage = M.Ledger;
    value_type = ledger_type;
    map_of = None;
    occurs = None;
    value = Some (A.OpInteger 0);
    loc = loc source.ledger_span;
  } in
  let vector_decl = {
    M.source_name = source.vector_name;
    compact_name = vector_compact;
    group_path = [];
    storage = M.Linkage;
    value_type = vector_type;
    map_of = None;
    occurs = Some (2, None);
    value = None;
    loc = loc source.vector_span;
  } in
  let vector_value index =
    let source_index = index_number index in
    let compact_index = source_index - 1 in
    M.expression
      (Printf.sprintf "%s(%d)" source.vector_name source_index)
      (Printf.sprintf "%s[%d]" vector_compact compact_index)
  in
  let ledger_value () = M.expression source.ledger_name ledger_compact in
  let used_names = Hashtbl.create (List.length source.entries + 2) in
  List.iter (fun name -> Hashtbl.replace used_names
    (String.lowercase_ascii (M.compact_name_of_identifier name)) ())
    (source.ledger_name :: source.vector_name :: List.map (fun (e : entry) -> e.name) source.entries);
  let local_names = Hashtbl.create 8 in
  let local_name (entry : entry) =
    match Hashtbl.find_opt local_names entry.name with
    | Some name -> name
    | None ->
        let base = M.compact_name_of_identifier
          ("__bounded_vector_" ^ entry.name ^ "_selected") in
        let rec choose suffix =
          let candidate = base ^ (if suffix = 0 then "" else "_" ^ string_of_int suffix) in
          if Hashtbl.mem used_names candidate then choose (suffix + 1) else candidate
        in
        let name = choose 0 in
        Hashtbl.replace used_names name ();
        Hashtbl.replace local_names entry.name name;
        name
  in
  let local_decl (entry : entry) = {
    M.source_name = String.uppercase_ascii (local_name entry);
    compact_name = local_name entry;
    group_path = [];
    storage = M.Working;
    value_type = ledger_type;
    map_of = None;
    occurs = None;
    value = None;
    loc = loc entry.span;
  } in
  let assign target source span =
    M.Assign { target; source; disclosure = false; loc = loc span }
  in
  let return value span =
    M.Return { value; value_type = "Uint<64>"; loc = loc span }
  in
  let entry_ir (entry : entry) =
    let body, public_args =
      match entry.operation with
      | Read_ledger -> [ return (ledger_value ()) entry.span ], []
      | Set_from_vector { index; result = Selected_local } ->
          let selected = M.expression (local_name entry) (local_name entry) in
          [ assign selected (vector_value index) entry.span;
            M.Assign { target = ledger_value (); source = selected;
              disclosure = true; loc = loc entry.span };
            return selected entry.span ], [ vector_decl ]
      | Set_from_vector { index; result = Ledger_read } ->
          [ M.Assign { target = ledger_value (); source = vector_value index;
              disclosure = true; loc = loc entry.span };
            return (ledger_value ()) entry.span ], [ vector_decl ]
      | Set_from_vector { index; result = Selected_element } ->
          [ M.Assign { target = ledger_value (); source = vector_value index;
              disclosure = true; loc = loc entry.span };
            return (vector_value index) entry.span ], [ vector_decl ]
    in
    ( { M.source_name = entry.name;
        compact_name = M.compact_name_of_identifier entry.name;
        public_args;
        return_type = "Uint<64>";
        body;
        loc = loc entry.span },
      match entry.operation with
      | Set_from_vector { result = Selected_local; _ } -> [ local_decl entry ]
      | Read_ledger | Set_from_vector _ -> [] )
  in
  let circuits, locals = List.split (List.map entry_ir source.entries) in
  { M.contract_name = source.name;
    compact_name = M.compact_name_of_identifier source.name;
    declarations = ledger_decl :: vector_decl :: List.concat locals;
    synthetic_values = [];
    conditions = [];
    circuits;
    diagnostics = [] }

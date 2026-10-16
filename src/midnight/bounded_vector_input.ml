type span = {
  filename : string;
  line_start : int;
  col_start : int;
  line_end : int;
  col_end : int;
}

type target = Midnight_zkir_v1 | Unsupported_target of string
type index = First | Second
type set_result = Selected_local | Ledger_read | Selected_element
type operation = Read_ledger | Set_from_vector of { index : index; result : set_result }
type entry = { name : string; operation : operation; span : span }
type contract = {
  frontend : string;
  name : string;
  target : target;
  ledger_name : string;
  ledger_span : span;
  vector_name : string;
  vector_span : span;
  entries : entry list;
  span : span;
}
type diagnostic = { code : string; message : string; span : span }
type checked = { source : contract }

let contract checked = checked.source
let index_number = function First -> 1 | Second -> 2

let provenance checked =
  let c = checked.source in
  let span s = `Assoc [
    "filename", `String s.filename;
    "lineStart", `Int s.line_start;
    "colStart", `Int s.col_start;
    "lineEnd", `Int s.line_end;
    "colEnd", `Int s.col_end;
  ] in
  `Assoc [
    "format", `String "cabol-midnight-bounded-vector-provenance";
    "version", `Int 1;
    "frontend", `String c.frontend;
    "contract", `String c.name;
    "sourceSpan", span c.span;
    "declarations", `List [
      `Assoc ["name", `String c.ledger_name; "storage", `String "ledger";
        "compactType", `String "Uint<64>"; "sourceSpan", span c.ledger_span];
      `Assoc ["name", `String c.vector_name; "storage", `String "linkage";
        "compactType", `String "Vector<Uint<64>>"; "occursCount", `Int 2;
        "sourceSpan", span c.vector_span];
    ];
    "entries", `List (List.map (fun (entry : entry) ->
      let operation, selected_position = match entry.operation with
        | Read_ledger -> "read-ledger", None
        | Set_from_vector { index; result = Selected_local } ->
            "set-return-local", Some (index_number index - 1)
        | Set_from_vector { index; result = Ledger_read } ->
            "set-return-ledger-read", Some (index_number index - 1)
        | Set_from_vector { index; result = Selected_element } ->
            "set-return-element", Some (index_number index - 1) in
      `Assoc [
        "name", `String entry.name;
        "operation", `String operation;
        "selectedVectorPosition", (match selected_position with
          | None -> `Null | Some position -> `Int position);
        "sourceSpan", span entry.span;
      ]) c.entries);
  ]

let check source =
  let errors = ref [] in
  let add span code message = errors := { code; message; span } :: !errors in
  let rendered_name name =
    String.lowercase_ascii (Midnight_ir.compact_name_of_identifier name)
  in
  if source.target <> Midnight_zkir_v1 then
    add source.span "MIDNIGHT-VECTOR-TARGET"
      (match source.target with
       | Midnight_zkir_v1 -> ""
       | Unsupported_target name -> "Unsupported Midnight target: " ^ name);
  if String.trim source.frontend = "" then
    add source.span "MIDNIGHT-VECTOR-FRONTEND" "Frontend identity is required";
  if String.trim source.name = "" then
    add source.span "MIDNIGHT-VECTOR-CONTRACT" "Contract name is required";
  if String.trim source.ledger_name = "" then
    add source.ledger_span "MIDNIGHT-VECTOR-DECLARATION" "Ledger name is required";
  if String.trim source.vector_name = "" then
    add source.vector_span "MIDNIGHT-VECTOR-DECLARATION" "Vector name is required";
  if rendered_name source.ledger_name = rendered_name source.vector_name then
    add source.vector_span "MIDNIGHT-VECTOR-DUPLICATE-NAME"
      "Ledger and vector declarations must have distinct rendered names";
  if source.entries = [] then
    add source.span "MIDNIGHT-VECTOR-ENTRY" "At least one entry is required";
  let seen = Hashtbl.create (List.length source.entries + 2) in
  Hashtbl.replace seen (rendered_name source.ledger_name) "ledger";
  let vector_key = rendered_name source.vector_name in
  if Hashtbl.mem seen vector_key then () else Hashtbl.add seen vector_key "vector";
  List.iter (fun (entry : entry) ->
    let key = rendered_name entry.name in
    if String.trim entry.name = "" then add entry.span "MIDNIGHT-VECTOR-ENTRY" "Entry name is required"
    else if Hashtbl.mem seen key then
      add entry.span "MIDNIGHT-VECTOR-DUPLICATE-NAME"
        ("Entry or declaration name is already used: " ^ entry.name)
    else Hashtbl.add seen key "entry") source.entries;
  match List.rev !errors with
  | [] -> Ok { source }
  | errors -> Error errors

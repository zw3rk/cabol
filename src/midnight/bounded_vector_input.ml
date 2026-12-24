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
type entry = {
  name : string;
  operation : operation;
  write_target : string option;
  return_name : string;
  vector_operand : string option;
  vector_length : int option;
  span : span;
}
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
        "writeTarget", (match entry.write_target with None -> `Null | Some target -> `String target);
        "returnName", `String entry.return_name;
        "vectorOperand", (match entry.vector_operand with None -> `Null | Some operand -> `String operand);
        "vectorLength", (match entry.vector_length with None -> `Null | Some length -> `Int length);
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
    else Hashtbl.add seen key "entry";
    (* Referenced-name validation at the shared seam: the write target,
       return name, vector operand and per-entry vector length carried
       by the frontend must resolve to the declared ledger/vector.
       A frontend that discards any of these names cannot pass. *)
    let same_rendered a b = rendered_name a = rendered_name b in
    let check_write_target () =
      match entry.write_target with
      | Some target when same_rendered target source.ledger_name -> ()
      | Some target ->
          add entry.span "MIDNIGHT-VECTOR-WRITE-TARGET"
            (Printf.sprintf "Write target '%s' is not the declared ledger '%s'"
               target source.ledger_name)
      | None ->
          add entry.span "MIDNIGHT-VECTOR-WRITE-TARGET"
            "Vector entry must name the declared ledger as its write target"
    in
    let check_no_write () =
      (match entry.write_target with
       | None -> ()
       | Some target ->
           add entry.span "MIDNIGHT-VECTOR-WRITE-TARGET"
             (Printf.sprintf "Read-only entry must not write to '%s'" target));
      (match entry.vector_operand with
       | None -> ()
       | Some operand ->
           add entry.span "MIDNIGHT-VECTOR-OPERAND"
             (Printf.sprintf "Read-only entry must not index vector '%s'" operand));
      (match entry.vector_length with
       | None -> ()
       | Some length ->
           add entry.span "MIDNIGHT-VECTOR-LENGTH"
             (Printf.sprintf "Read-only entry must not declare a vector parameter of length %d" length))
    in
    let check_vector_operand () =
      match entry.vector_operand with
      | Some operand when same_rendered operand source.vector_name -> ()
      | Some operand ->
          add entry.span "MIDNIGHT-VECTOR-OPERAND"
            (Printf.sprintf "Vector operand '%s' is not the declared vector parameter '%s'"
               operand source.vector_name)
      | None ->
          add entry.span "MIDNIGHT-VECTOR-OPERAND"
            "Vector entry must name the declared vector parameter as its operand"
    in
    let check_vector_length () =
      match entry.vector_length with
      | Some 2 -> ()
      | Some length ->
          add entry.span "MIDNIGHT-VECTOR-LENGTH"
            (Printf.sprintf "Vector parameter length %d does not match the fixed length 2" length)
      | None ->
          add entry.span "MIDNIGHT-VECTOR-LENGTH"
            "Vector entry must declare the fixed vector length 2"
    in
    let check_return expected =
      if same_rendered entry.return_name expected then ()
      else if String.trim entry.return_name = "" then
        add entry.span "MIDNIGHT-VECTOR-RETURN" "Return name is required"
      else
        add entry.span "MIDNIGHT-VECTOR-RETURN"
          (Printf.sprintf "Return name '%s' is not the declared name '%s'"
             entry.return_name expected)
    in
    (match entry.operation with
     | Read_ledger ->
         check_no_write ();
         check_return source.ledger_name
     | Set_from_vector { result = Ledger_read; _ } ->
         check_write_target (); check_vector_operand (); check_vector_length ();
         check_return source.ledger_name
     | Set_from_vector { result = Selected_element; _ } ->
         check_write_target (); check_vector_operand (); check_vector_length ();
         check_return source.vector_name
     | Set_from_vector { result = Selected_local; _ } ->
         check_write_target (); check_vector_operand (); check_vector_length ();
         (* A selected-local return names a frontend-local binder (or,
            in syntaxes without a binder, the ledger just written); it
            must be present and must not name the vector as a whole. *)
         if String.trim entry.return_name = "" then
           add entry.span "MIDNIGHT-VECTOR-RETURN" "Return name is required"
         else if same_rendered entry.return_name source.vector_name then
           add entry.span "MIDNIGHT-VECTOR-RETURN"
             (Printf.sprintf "Return name '%s' names the whole vector parameter, not the selected element"
                entry.return_name))) source.entries;
  match List.rev !errors with
  | [] -> Ok { source }
  | errors -> Error errors

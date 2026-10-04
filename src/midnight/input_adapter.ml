open Cabol_common.Ast

type boundary_value =
  | Bytes of string
  | Integer of int
  | Bool of bool
  | Field of string
  | MapEntries of (boundary_value * boundary_value) list
  | Vector of boundary_value list
  | Unit

type failure_phase = Input_adapter | Proof_setup

type phased_diagnostic = {
  phase : failure_phase;
  diagnostic : Midnight_ir.diagnostic;
}

let string_of_failure_phase = function
  | Input_adapter -> "input-adapter"
  | Proof_setup -> "proof-setup"

let phased_diagnostic_to_yojson { phase; diagnostic } =
  `Assoc
    [
      ("phase", `String (string_of_failure_phase phase));
      ("diagnostic", Midnight_ir.diagnostic_to_yojson diagnostic);
    ]

let with_phase phase diagnostics =
  List.map (fun diagnostic -> { phase; diagnostic }) diagnostics

let diagnostics_of_phased diagnostics =
  List.map (fun { diagnostic; _ } -> diagnostic) diagnostics

let normalized_name name =
  String.uppercase_ascii name
  |> String.map (function '-' -> '_' | ch -> ch)

let diagnostic loc code message =
  Midnight_ir.diagnostic Midnight_ir.Error loc code message

let bytes_width compact_type =
  if
    String.length compact_type >= 8
    && String.sub compact_type 0 6 = "Bytes<"
    && compact_type.[String.length compact_type - 1] = '>'
  then
    try
      Some
        (String.sub compact_type 6 (String.length compact_type - 7)
        |> int_of_string)
    with _ -> None
  else None

let vector_element_type compact_type =
  let prefix = "Vector<" in
  let prefix_len = String.length prefix in
  if
    String.length compact_type > prefix_len
    && String.sub compact_type 0 prefix_len = prefix
    && compact_type.[String.length compact_type - 1] = '>'
  then
    Some
      (String.sub compact_type prefix_len
         (String.length compact_type - prefix_len - 1)
      |> String.trim)
  else None

type compact_kind =
  | KindBytes of int
  | KindVector of string
  | KindUint
  | KindBool
  | KindField
  | KindUnknown

let compact_kind compact_type =
  match bytes_width compact_type with
  | Some width -> KindBytes width
  | None ->
      (match vector_element_type compact_type with
      | Some element_type -> KindVector element_type
      | None ->
          if
            String.length compact_type >= 5
            && String.sub compact_type 0 5 = "Uint<"
          then KindUint
          else if String.equal compact_type "Boolean" then KindBool
          else if String.equal compact_type "Field" then KindField
          else KindUnknown)

let value_kind = function
  | Bytes _ -> "bytes"
  | Integer _ -> "integer"
  | Bool _ -> "boolean"
  | Field _ -> "field"
  | MapEntries _ -> "map"
  | Vector _ -> "vector"
  | Unit -> "unit"

let type_error loc name expected actual =
  diagnostic loc "MIDNIGHT-INPUT-002"
    (Printf.sprintf
       "Local Midnight input %s expects %s, but the supplied value is %s."
       name expected (value_kind actual))

let size_error loc name width actual exact =
  let shape =
    if exact then Printf.sprintf "requires exactly %d bytes" width
    else Printf.sprintf "is fixed at %d bytes" width
  in
  diagnostic loc "MIDNIGHT-SIZE-001"
    (Printf.sprintf
       "%s %s, but the supplied local input has %d bytes. MIDNIGHT-ZKIR-V1 does not silently truncate or pad fixed-width values before proof construction."
       name shape actual)

let range_error ?(redact_actual = false) loc name expected actual =
  let actual_detail =
    if redact_actual then "the supplied private value is outside that range"
    else Printf.sprintf "the supplied value %s is outside that range" actual
  in
  diagnostic loc "MIDNIGHT-INPUT-003"
    (Printf.sprintf "Local Midnight input %s expects %s, but %s." name
       expected actual_detail)

let vector_count_error loc name expected actual =
  diagnostic loc "MIDNIGHT-INPUT-003"
    (Printf.sprintf
       "Local Midnight input %s expects exactly %d vector elements from OCCURS, but the supplied value has %d."
       name expected actual)

let duplicate_map_key_error loc name first_index duplicate_index =
  diagnostic loc "MIDNIGHT-INPUT-004"
    (Printf.sprintf
       "Local Midnight map %s contains duplicate key entries at positions %d and %d. Boundary map keys must be unique before proof construction."
       name first_index duplicate_index)

let validate_bytes_value loc name usage width actual =
  let exact = usage = Some OctetVector in
  if actual > width || (exact && actual <> width) then
    [ size_error loc name width actual exact ]
  else []

let compact_type_of_map_type = function
  | MapBytestring -> "Bytes<32>"
  | MapInteger -> "Uint<64>"
  | MapData -> "Field"

let usage_of_map_type = function
  | MapBytestring -> Some OctetVector
  | MapInteger -> None
  | MapData -> Some Data

let boundary_key_fingerprint = function
  | Bytes bytes -> Some ("bytes:" ^ bytes)
  | Integer n -> Some ("integer:" ^ string_of_int n)
  | Bool b -> Some ("boolean:" ^ string_of_bool b)
  | Field field -> Some ("field:" ^ field)
  | Unit -> Some "unit"
  | MapEntries _ | Vector _ -> None

let rec validate_compact_value ?(redact_actual = false) loc name usage
    compact_type value =
  match (compact_kind compact_type, value) with
  | KindBytes width, Bytes bytes ->
      validate_bytes_value loc name usage width (String.length bytes)
  | KindBytes _, _ -> [ type_error loc name "bytes" value ]
  | KindVector element_type, Vector values ->
      values
      |> List.mapi (fun index element ->
             validate_compact_value ~redact_actual loc
               (Printf.sprintf "%s element %d" name (index + 1))
               usage element_type element)
      |> List.concat
  | KindVector _, _ -> [ type_error loc name "vector" value ]
  | KindUint, Integer n ->
      if n < 0 then
        [ range_error ~redact_actual loc name compact_type (string_of_int n) ]
      else []
  | KindUint, _ -> [ type_error loc name "integer" value ]
  | KindBool, Bool _ -> []
  | KindBool, _ -> [ type_error loc name "boolean" value ]
  | KindField, Field field ->
      if usage = Some Data && String.trim field <> "" then []
      else if Field_policy.decimal_string_in_scalar_field_range field then []
      else if String.trim field = "" then
        [ range_error ~redact_actual loc name "Field" "<empty>" ]
      else
        [ range_error ~redact_actual loc name
            ("Field decimal 0.." ^ Field_policy.maximum_value)
            field ]
  | KindField, _ -> [ type_error loc name "field" value ]
  | KindUnknown, Unit -> [ type_error loc name compact_type value ]
  | KindUnknown, _ -> []

let duplicate_map_key_errors loc name entries =
  let seen = Hashtbl.create 16 in
  entries
  |> List.mapi (fun index (key, _value) ->
         match boundary_key_fingerprint key with
         | None -> []
         | Some fingerprint -> (
             let position = index + 1 in
             match Hashtbl.find_opt seen fingerprint with
             | Some first_position ->
                 [ duplicate_map_key_error loc name first_position position ]
             | None ->
                 Hashtbl.add seen fingerprint position;
                 []))
  |> List.concat

let validate_map_entries ?(redact_actual = false) loc name map_decl entries =
  duplicate_map_key_errors loc name entries
  @ (entries
  |> List.mapi (fun index (key, value) ->
         let key_name = Printf.sprintf "%s key %d" name (index + 1) in
         let value_name = Printf.sprintf "%s value %d" name (index + 1) in
         validate_compact_value ~redact_actual loc key_name
           (usage_of_map_type map_decl.key_type)
           (compact_type_of_map_type map_decl.key_type)
           key
         @ validate_compact_value ~redact_actual loc value_name
             (usage_of_map_type map_decl.value_type)
             (compact_type_of_map_type map_decl.value_type)
             value)
  |> List.concat)

let validate_decl_value ?(redact_actual = false)
    (decl : Midnight_ir.declaration) value =
  match (decl.map_of, value) with
  | Some map_decl, MapEntries entries ->
      validate_map_entries ~redact_actual decl.loc decl.source_name map_decl
        entries
  | Some _, _ -> [ type_error decl.loc decl.source_name "map" value ]
  | None, MapEntries _ ->
      [ type_error decl.loc decl.source_name decl.value_type.compact_type value ]
  | None, Vector values ->
      let length_diags =
        match decl.occurs with
        | Some (expected, _) when List.length values <> expected ->
            [ vector_count_error decl.loc decl.source_name expected
                (List.length values) ]
        | _ -> []
      in
      length_diags
      @ validate_compact_value ~redact_actual decl.loc decl.source_name
          decl.value_type.usage decl.value_type.compact_type value
  | None, _ ->
      validate_compact_value ~redact_actual decl.loc decl.source_name
        decl.value_type.usage decl.value_type.compact_type value

let name_matches supplied source compact =
  let supplied = normalized_name supplied in
  String.equal supplied (normalized_name source)
  || String.equal supplied (normalized_name compact)

let source_name_counts declarations =
  let counts = Hashtbl.create 16 in
  declarations
  |> List.iter (fun (decl : Midnight_ir.declaration) ->
         let key = normalized_name decl.source_name in
         let count = Option.value (Hashtbl.find_opt counts key) ~default:0 in
         Hashtbl.replace counts key (count + 1));
  counts

let source_alias_allowed source_counts (decl : Midnight_ir.declaration) =
  let source = normalized_name decl.source_name in
  let compact = normalized_name decl.compact_name in
  String.equal source compact
  || (decl.group_path = []
     && Option.value (Hashtbl.find_opt source_counts source) ~default:0 <= 1)

let supplied_name_matches_decl source_counts supplied
    (decl : Midnight_ir.declaration) =
  let supplied = normalized_name supplied in
  String.equal supplied (normalized_name decl.compact_name)
  || (source_alias_allowed source_counts decl
     && String.equal supplied (normalized_name decl.source_name))

let supplied_lookup_with_counts source_counts supplied
    (decl : Midnight_ir.declaration) =
  supplied
  |> List.find_opt (fun (name, _value) ->
         supplied_name_matches_decl source_counts name decl)

let find_entry (ir : Midnight_ir.t) name =
  match List.filter (fun (circuit : Midnight_ir.circuit) ->
      name_matches name circuit.source_name circuit.compact_name) ir.circuits with
  | [ circuit ] -> Some circuit
  | _ -> None

let supplied_lookup supplied (decl : Midnight_ir.declaration) =
  supplied
  |> List.find_opt (fun (name, _value) ->
         name_matches name decl.Midnight_ir.source_name decl.compact_name)

let missing_entry_error entry_name =
  diagnostic dummy_loc "MIDNIGHT-INPUT-001"
    (Printf.sprintf "Entry-point %s was not found in the Midnight ABI." entry_name)

let missing_argument_error (entry : Midnight_ir.circuit)
    (decl : Midnight_ir.declaration) =
  diagnostic decl.loc "MIDNIGHT-INPUT-001"
    (Printf.sprintf
       "Entry-point %s input %s was not supplied to the local Midnight input adapter."
       entry.source_name decl.source_name)

let unexpected_argument_error (entry : Midnight_ir.circuit) name =
  diagnostic entry.loc "MIDNIGHT-INPUT-001"
    (Printf.sprintf
       "Local Midnight input %s does not match any public argument of entry-point %s."
       name entry.source_name)

let missing_ledger_state_error (decl : Midnight_ir.declaration) =
  diagnostic decl.loc "MIDNIGHT-INPUT-001"
    (Printf.sprintf
       "Ledger state %s was not supplied to the local Midnight input adapter."
       decl.source_name)

let unexpected_ledger_state_error ir name =
  diagnostic dummy_loc "MIDNIGHT-INPUT-001"
    (Printf.sprintf
       "Local Midnight ledger state %s does not match any LEDGER-STORAGE item of contract %s."
       name ir.Midnight_ir.contract_name)

let duplicate_argument_error (entry : Midnight_ir.circuit)
    (decl : Midnight_ir.declaration) names =
  diagnostic decl.loc "MIDNIGHT-INPUT-004"
    (Printf.sprintf
       "Entry-point %s input %s was supplied more than once to the local Midnight input adapter (%s). Boundary inputs must be unique before proof construction."
       entry.source_name decl.source_name (String.concat ", " names))

let duplicate_ledger_state_error (decl : Midnight_ir.declaration) names =
  diagnostic decl.loc "MIDNIGHT-INPUT-004"
    (Printf.sprintf
       "Ledger state %s was supplied more than once to the local Midnight input adapter (%s). Boundary inputs must be unique before proof construction."
       decl.source_name (String.concat ", " names))

let duplicate_supplied_for_decl supplied (decl : Midnight_ir.declaration) =
  supplied
  |> List.filter_map (fun (name, _value) ->
         if name_matches name decl.source_name decl.compact_name then Some name
         else None)
  |> function
  | _ :: _ :: _ as names -> Some names
  | _ -> None

let duplicate_supplied_for_decl_with_counts source_counts supplied
    (decl : Midnight_ir.declaration) =
  supplied
  |> List.filter_map (fun (name, _value) ->
         if supplied_name_matches_decl source_counts name decl then Some name
         else None)
  |> function
  | _ :: _ :: _ as names -> Some names
  | _ -> None

let assoc name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let assoc_string name json =
  match assoc name json with Some (`String value) -> Some value | _ -> None

let assoc_int name json =
  match assoc name json with Some (`Int value) -> Some value | _ -> None

let assoc_bool name json =
  match assoc name json with Some (`Bool value) -> Some value | _ -> None

let assoc_list name json =
  match assoc name json with Some (`List values) -> values | _ -> []

let assoc_string_list name json =
  match assoc name json with
  | Some (`List values) ->
      values |> List.filter_map (function `String value -> Some value | _ -> None)
  | _ -> []

let adapter_contract_json json =
  match assoc "inputAdapterContract" json with
  | Some contract -> contract
  | None -> json

let usage_of_abi_string = function
  | Some "OCTET-VECTOR" -> Some OctetVector
  | Some "ZK-FIELD-ELEMENT" | Some "COMPUTATIONAL-X" -> Some ComputationalX
  | Some "DATA" -> Some Data
  | _ -> None

(* DEF-E-11: producers emit "byteLengthPolicy" on declaration boundary rows
   and "returnByteLengthPolicy" on witness-return rows; the old unprefixed
   "ByteLengthPolicy" / "returnusage" spellings matched nothing, so raw-data
   witness returns lost their Data usage and were falsely rejected. *)
let usage_of_abi_row ?(prefix = "") row =
  let policy_name =
    if String.equal prefix "" then "byteLengthPolicy"
    else prefix ^ "ByteLengthPolicy"
  in
  let usage_name =
    if String.equal prefix "" then "usage" else prefix ^ "Usage"
  in
  match assoc_string policy_name row with
  | Some "exact" -> Some OctetVector
  | Some _ -> None
  | None -> usage_of_abi_string (assoc_string usage_name row)

let map_type_of_abi_string = function
  | "BYTESTRING" -> Some MapBytestring
  | "INTEGER" -> Some MapInteger
  | "DATA" -> Some MapData
  | _ -> None

let map_decl_of_abi_row row =
  match assoc "mapOf" row with
  | Some (`Assoc _ as map_of) -> (
      let key_type =
        match assoc_string "key_type" map_of with
        | None -> None
        | Some value -> map_type_of_abi_string value
      in
      let value_type =
        match assoc_string "value_type" map_of with
        | None -> None
        | Some value -> map_type_of_abi_string value
      in
      match (key_type, value_type) with
      | Some key_type, Some value_type -> Some { key_type; value_type }
      | _ -> None)
  | _ -> None

let boundary_decl_of_abi_row row =
  let source_name =
    assoc_string "sourceName" row
    |> Option.value
         ~default:(Option.value (assoc_string "compactName" row) ~default:"")
  in
  let compact_name =
    Option.value (assoc_string "compactName" row) ~default:source_name
  in
  let compact_type =
    Option.value (assoc_string "compactType" row) ~default:"unknown"
  in
  {
    Midnight_ir.source_name;
    compact_name;
    group_path = assoc_string_list "groupPath" row;
    storage = Working;
    value_type =
      {
        picture = assoc_string "picture" row;
        usage = usage_of_abi_row row;
        compact_type;
      };
    map_of = map_decl_of_abi_row row;
    occurs =
      (match assoc_int "occursCount" row with
      | None -> None
      | Some count -> Some (count, None));
    value = None;
    loc = dummy_loc;
  }

let boundary_decl_of_witness_return_row row =
  let source_name =
    assoc_string "callbackSourceName" row
    |> Option.value
         ~default:
           (Option.value (assoc_string "callbackCompactName" row) ~default:"")
  in
  let compact_name =
    Option.value (assoc_string "callbackCompactName" row) ~default:source_name
  in
  let compact_type = Option.value (assoc_string "returnType" row) ~default:"[]" in
  {
    Midnight_ir.source_name;
    compact_name;
    group_path = [];
    storage = Witness;
    value_type =
      {
        picture = None;
        usage = usage_of_abi_row ~prefix:"return" row;
        compact_type;
      };
    map_of = map_decl_of_abi_row row;
    occurs = None;
    value = None;
    loc = dummy_loc;
  }

let abi_missing_boundary_error role entry_name (decl : Midnight_ir.declaration) =
  diagnostic decl.loc "MIDNIGHT-INPUT-001"
    (Printf.sprintf
       "Entry-point %s %s %s was not supplied to the local Midnight input adapter."
       entry_name role decl.source_name)

let abi_unexpected_boundary_error role entry_name name =
  diagnostic dummy_loc "MIDNIGHT-INPUT-001"
    (Printf.sprintf
       "Local Midnight %s %s does not match any %s of entry-point %s."
       role name role entry_name)

let abi_duplicate_boundary_error role entry_name (decl : Midnight_ir.declaration)
    names =
  diagnostic decl.loc "MIDNIGHT-INPUT-004"
    (Printf.sprintf
       "Entry-point %s %s %s was supplied more than once to the local Midnight input adapter (%s). Boundary inputs must be unique before proof construction."
       entry_name role decl.source_name (String.concat ", " names))

let validate_abi_boundary_rows_with_phase ~phase ~role ~entry_name rows supplied
    =
  let expected =
    rows
    |> List.filter (fun row -> Option.value (assoc_bool "required" row) ~default:true)
    |> List.map boundary_decl_of_abi_row
  in
  let source_counts = source_name_counts expected in
  let missing_or_invalid =
    expected
    |> List.concat_map (fun (decl : Midnight_ir.declaration) ->
           match supplied_lookup_with_counts source_counts supplied decl with
           | None -> [ abi_missing_boundary_error role entry_name decl ]
           | Some (_name, value) -> validate_decl_value decl value)
  in
  let duplicates =
    expected
    |> List.filter_map (fun decl ->
           duplicate_supplied_for_decl_with_counts source_counts supplied decl
           |> Option.map (abi_duplicate_boundary_error role entry_name decl))
  in
  let unexpected =
    supplied
    |> List.filter_map (fun (name, _value) ->
           let matches_expected =
             List.exists
               (fun (decl : Midnight_ir.declaration) ->
                 supplied_name_matches_decl source_counts name decl)
               expected
           in
           if matches_expected then None
           else Some (abi_unexpected_boundary_error role entry_name name))
  in
  with_phase phase (missing_or_invalid @ duplicates @ unexpected)

let adapter_circuit_matches_name entry_name row =
  let source = Option.value (assoc_string "sourceName" row) ~default:"" in
  let compact = Option.value (assoc_string "compactName" row) ~default:source in
  not (String.equal source "" && String.equal compact "")
  && name_matches entry_name source compact

let find_adapter_circuit_row abi_json ~entry_name =
  let contract = adapter_contract_json abi_json in
  let rows = assoc_list "circuits" contract in
  (* Adapter rows carry only compactName. Resolve a source alias through the
     declaration ABI rather than applying another identifier sanitizer. *)
  let declarations =
    match assoc "declarationAbi" abi_json with
    | Some declarations -> assoc_list "entries" declarations
    | None -> []
  in
  let aliases = List.filter (adapter_circuit_matches_name entry_name) declarations in
  let candidates =
    match aliases with
    | [ declaration ] ->
        (match assoc_string "compactName" declaration with
        | Some compact -> List.filter (fun row ->
            assoc_string "compactName" row = Some compact) rows
        | None -> [])
    | [] -> List.filter (adapter_circuit_matches_name entry_name) rows
    | _ -> []
  in
  match candidates with [ row ] -> Some row | _ -> None

let find_adapter_circuit abi_json entry_name =
  find_adapter_circuit_row abi_json ~entry_name

let adapter_boundary_rows abi_json ~entry_name ~section =
  match find_adapter_circuit_row abi_json ~entry_name with
  | None -> []
  | Some circuit -> assoc_list section circuit

let validate_entry_arguments_from_abi_with_phase abi_json ~entry_name supplied =
  match find_adapter_circuit abi_json entry_name with
  | None -> with_phase Input_adapter [ missing_entry_error entry_name ]
  | Some circuit ->
      validate_abi_boundary_rows_with_phase ~phase:Input_adapter
        ~role:"entry argument" ~entry_name
        (assoc_list "entryArguments" circuit)
        supplied

let validate_entry_arguments_from_abi abi_json ~entry_name supplied =
  validate_entry_arguments_from_abi_with_phase abi_json ~entry_name supplied
  |> diagnostics_of_phased

let validate_ledger_snapshots_from_abi_with_phase abi_json ~entry_name supplied =
  match find_adapter_circuit abi_json entry_name with
  | None -> with_phase Input_adapter [ missing_entry_error entry_name ]
  | Some circuit ->
      validate_abi_boundary_rows_with_phase ~phase:Input_adapter
        ~role:"ledger snapshot" ~entry_name
        (assoc_list "ledgerSnapshots" circuit)
        supplied

let validate_ledger_snapshots_from_abi abi_json ~entry_name supplied =
  validate_ledger_snapshots_from_abi_with_phase abi_json ~entry_name supplied
  |> diagnostics_of_phased

let unique_strings values =
  let seen = Hashtbl.create 16 in
  values
  |> List.filter (fun value ->
         if Hashtbl.mem seen value then false
         else (
           Hashtbl.add seen value ();
           true))

let ledger_declarations ir =
  ir.Midnight_ir.declarations
  |> List.filter (fun (decl : Midnight_ir.declaration) ->
         decl.storage = Midnight_ir.Ledger)

let ledger_names ir =
  let names = Hashtbl.create 16 in
  ledger_declarations ir
  |> List.iter (fun (decl : Midnight_ir.declaration) ->
         Hashtbl.replace names decl.compact_name ());
  names

let ledger_declaration_by_compact ir compact =
  ledger_declarations ir
  |> List.find_opt (fun (decl : Midnight_ir.declaration) ->
         String.equal decl.compact_name compact)

let ledger_references_in_expression ledger_names expr =
  Compact_gen.identifiers_in_compact expr.Midnight_ir.compact
  |> List.filter (fun name -> Hashtbl.mem ledger_names name)
  |> unique_strings

let rec ledger_reads_of_statement ledger_names = function
  | Midnight_ir.Assign { source; _ } ->
      ledger_references_in_expression ledger_names source
  | Midnight_ir.MapInsert { key; value; _ } ->
      ledger_references_in_expression ledger_names key
      @ ledger_references_in_expression ledger_names value
      |> unique_strings
  | Midnight_ir.If { condition; then_body; else_body; _ } ->
      (ledger_references_in_expression ledger_names condition
      @ (then_body |> List.concat_map (ledger_reads_of_statement ledger_names))
      @ (else_body |> List.concat_map (ledger_reads_of_statement ledger_names)))
      |> unique_strings
  | Midnight_ir.HostCall { args; _ } ->
      args
      |> List.concat_map (ledger_references_in_expression ledger_names)
      |> unique_strings
  | Midnight_ir.Display { message; _ } | Midnight_ir.Return { value = message; _ } ->
      ledger_references_in_expression ledger_names message
  | Midnight_ir.Reject _ | Midnight_ir.ExitCircuit _ -> []

let ledger_snapshot_declarations_for_entry ir (entry : Midnight_ir.circuit) =
  let ledger_names = ledger_names ir in
  entry.body
  |> List.concat_map (ledger_reads_of_statement ledger_names)
  |> unique_strings
  |> List.filter_map (ledger_declaration_by_compact ir)

let validate_entry_arguments_with_phase ir ~entry_name supplied =
  match find_entry ir entry_name with
  | None -> with_phase Input_adapter [ missing_entry_error entry_name ]
  | Some entry ->
      let expected : Midnight_ir.declaration list = entry.public_args in
      let source_counts = source_name_counts expected in
      let missing_or_invalid =
        expected
        |> List.concat_map (fun (decl : Midnight_ir.declaration) ->
               match supplied_lookup_with_counts source_counts supplied decl with
               | None -> [ missing_argument_error entry decl ]
               | Some (_name, value) -> validate_decl_value decl value)
      in
      let duplicates =
        expected
        |> List.filter_map (fun decl ->
               duplicate_supplied_for_decl_with_counts source_counts supplied decl
               |> Option.map (duplicate_argument_error entry decl))
      in
      let unexpected =
        supplied
        |> List.filter_map (fun (name, _value) ->
               if
                 List.exists
	               (fun (decl : Midnight_ir.declaration) ->
	                 supplied_name_matches_decl source_counts name decl)
	               expected
           then None
           else Some (unexpected_argument_error entry name))
      in
      with_phase Input_adapter (missing_or_invalid @ duplicates @ unexpected)

let validate_entry_arguments ir ~entry_name supplied =
  validate_entry_arguments_with_phase ir ~entry_name supplied
  |> diagnostics_of_phased

let validate_ledger_declarations_with_phase ~unexpected_error expected supplied =
  let source_counts = source_name_counts expected in
  let missing_or_invalid =
    expected
    |> List.concat_map (fun (decl : Midnight_ir.declaration) ->
           match supplied_lookup_with_counts source_counts supplied decl with
           | None -> [ missing_ledger_state_error decl ]
           | Some (_name, value) -> validate_decl_value decl value)
  in
  let duplicates =
    expected
    |> List.filter_map (fun decl ->
           duplicate_supplied_for_decl_with_counts source_counts supplied decl
           |> Option.map (fun names -> duplicate_ledger_state_error decl names))
  in
  let unexpected =
    supplied
    |> List.filter_map (fun (name, _value) ->
           let matches_expected =
             List.exists
               (fun (decl : Midnight_ir.declaration) ->
                 supplied_name_matches_decl source_counts name decl)
               expected
           in
           if matches_expected then None
           else Some (unexpected_error name))
  in
  with_phase Input_adapter (missing_or_invalid @ duplicates @ unexpected)

let validate_ledger_state_with_phase ir supplied =
  validate_ledger_declarations_with_phase
    ~unexpected_error:(unexpected_ledger_state_error ir)
    (ledger_declarations ir) supplied

let validate_ledger_state ir supplied =
  validate_ledger_state_with_phase ir supplied |> diagnostics_of_phased

let unexpected_ledger_snapshot_error (entry : Midnight_ir.circuit) name =
  diagnostic entry.loc "MIDNIGHT-INPUT-001"
    (Printf.sprintf
       "Local Midnight ledger snapshot %s does not match any ledger read of entry-point %s."
       name entry.source_name)

let validate_ledger_snapshots_with_phase ir ~entry_name supplied =
  match find_entry ir entry_name with
  | None -> with_phase Input_adapter [ missing_entry_error entry_name ]
  | Some entry ->
      validate_ledger_declarations_with_phase
        ~unexpected_error:(unexpected_ledger_snapshot_error entry)
        (ledger_snapshot_declarations_for_entry ir entry)
        supplied

let validate_ledger_snapshots ir ~entry_name supplied =
  validate_ledger_snapshots_with_phase ir ~entry_name supplied
  |> diagnostics_of_phased

let find_decl_by_compact declarations compact =
  declarations
  |> List.find_opt (fun (decl : Midnight_ir.declaration) ->
         String.equal decl.compact_name compact)

let expression_type declarations expr =
  match find_decl_by_compact declarations expr.Midnight_ir.compact with
  | Some decl -> decl.value_type.compact_type
  | None -> (
      match expr.compact with
      | "true" | "false" -> "Boolean"
      | compact when String.length compact > 0 && compact.[0] = '"' -> "Bytes<32>"
      | compact -> (
          match int_of_string_opt compact with
          | Some _ -> "Uint<64>"
          | None -> "Field"))

let rec host_calls_of_statement = function
  | Midnight_ir.HostCall { target; compact_target; returning; loc; _ } ->
      [ (target, compact_target, returning, loc) ]
  | Midnight_ir.If { then_body; else_body; _ } ->
      List.concat_map host_calls_of_statement then_body
      @ List.concat_map host_calls_of_statement else_body
  | Midnight_ir.Assign _ | Midnight_ir.MapInsert _ | Midnight_ir.Reject _
  | Midnight_ir.Display _ | Midnight_ir.Return _ | Midnight_ir.ExitCircuit _ ->
      []

let find_witness_call (ir : Midnight_ir.t) callback_name =
  ir.circuits
  |> List.concat_map (fun (circuit : Midnight_ir.circuit) ->
         List.concat_map host_calls_of_statement circuit.body)
  |> List.find_opt (fun (target, compact_target, _returning, _loc) ->
         name_matches callback_name target compact_target)

let missing_witness_error callback_name =
  diagnostic dummy_loc "MIDNIGHT-WITNESS-003"
    (Printf.sprintf
       "Witness callback %s was not found in the Midnight ABI." callback_name)

let witness_return_boundary_row abi_json ~callback_name =
  let contract = adapter_contract_json abi_json in
  assoc_list "circuits" contract
  |> List.concat_map (assoc_list "witnessReturns")
  |> List.find_opt (fun row ->
         let source =
           Option.value (assoc_string "callbackSourceName" row) ~default:""
         in
         let compact =
           Option.value (assoc_string "callbackCompactName" row) ~default:source
         in
         name_matches callback_name source compact)

let find_witness_return_abi_row abi_json callback_name =
  witness_return_boundary_row abi_json ~callback_name

let witness_return_required row =
  let return_type = Option.value (assoc_string "returnType" row) ~default:"[]" in
  Option.value (assoc_bool "required" row)
    ~default:(not (String.equal return_type "[]"))

let validate_witness_return_from_abi_with_phase abi_json ~callback_name value =
  match find_witness_return_abi_row abi_json callback_name with
  | None -> with_phase Proof_setup [ missing_witness_error callback_name ]
  | Some row ->
      if not (witness_return_required row) then
        match value with
        | Unit -> []
        | _ ->
            with_phase Proof_setup
              [
                diagnostic dummy_loc "MIDNIGHT-WITNESS-003"
                  (Printf.sprintf
                     "Witness callback %s returns unit, but a %s value was supplied."
                     callback_name (value_kind value));
              ]
      else
        let decl = boundary_decl_of_witness_return_row row in
        validate_decl_value ~redact_actual:true decl value |> with_phase Proof_setup

let validate_witness_return_from_abi abi_json ~callback_name value =
  validate_witness_return_from_abi_with_phase abi_json ~callback_name value
  |> diagnostics_of_phased

let validate_return_expression ?(redact_actual = false) ir name expr value =
  match find_decl_by_compact ir.Midnight_ir.declarations expr.Midnight_ir.compact with
  | Some decl -> validate_decl_value ~redact_actual decl value
  | None ->
      validate_compact_value ~redact_actual dummy_loc name None
        (expression_type ir.declarations expr)
        value

let validate_witness_return_with_phase ir ~callback_name value =
  match find_witness_call ir callback_name with
  | None -> with_phase Proof_setup [ missing_witness_error callback_name ]
  | Some (_target, _compact_target, None, loc) -> (
      match value with
      | Unit -> []
      | _ ->
          with_phase Proof_setup
            [
            diagnostic loc "MIDNIGHT-WITNESS-003"
              (Printf.sprintf
                 "Witness callback %s returns unit, but a %s value was supplied."
                 callback_name (value_kind value));
            ])
  | Some (target, _compact_target, Some returning, _loc) ->
      validate_return_expression ~redact_actual:true ir target returning value
      |> with_phase Proof_setup

let validate_witness_return ir ~callback_name value =
  validate_witness_return_with_phase ir ~callback_name value
  |> diagnostics_of_phased

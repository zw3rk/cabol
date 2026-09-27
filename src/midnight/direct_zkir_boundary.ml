open Midnight_ir

let string_list_json values =
  `List (List.map (fun value -> `String value) values)

let assoc name = function
  | `Assoc fields -> List.assoc_opt name fields
  | _ -> None

let assoc_string name json =
  match assoc name json with Some (`String value) -> Some value | _ -> None

let assoc_list name json =
  match assoc name json with Some (`List values) -> values | _ -> []

let assoc_int_opt name json =
  match assoc name json with Some (`Int value) -> Some value | _ -> None

let field_or_null name row =
  Option.value (assoc name row) ~default:`Null

let unique_strings values =
  let seen = Hashtbl.create 16 in
  values
  |> List.filter (fun value ->
         if Hashtbl.mem seen value then false
         else (
           Hashtbl.add seen value ();
           true))

let compact_type_starts_with compact_type prefix =
  let prefix_len = String.length prefix in
  String.length compact_type >= prefix_len
  && String.sub compact_type 0 prefix_len = prefix

let bytes_length_of_compact_type compact_type =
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

let exact_byte_length_json compact_type =
  match bytes_length_of_compact_type compact_type with
  | None -> `Null
  | Some n -> `Int n

let boundary_kind compact_type =
  if compact_type_starts_with compact_type "Bytes<" then "bytes"
  else if compact_type_starts_with compact_type "Uint<" then "uint"
  else if String.equal compact_type "Boolean" then "boolean"
  else if String.equal compact_type "Field" then "field"
  else if compact_type_starts_with compact_type "Map<" then "map"
  else if Option.is_some (vector_element_type compact_type) then "vector"
  else if String.equal compact_type "[]" then "unit"
  else "unknown"

let byte_length_policy_json usage compact_type =
  match bytes_length_of_compact_type compact_type with
  | None -> `Null
  | Some _ ->
      `String
        (match usage with
        | Some Cabol_common.Ast.OctetVector -> "exact"
        | _ -> "max")

let minimum_integer_json compact_type =
  if compact_type_starts_with compact_type "Uint<" then `Int 0 else `Null

let field_payload_required_json compact_type =
  `Bool (String.equal compact_type "Field")

let boundary_fields ?usage compact_type =
  let vector_element_type = vector_element_type compact_type in
  [
    ("boundaryKind", `String (boundary_kind compact_type));
    ("byteLengthPolicy", byte_length_policy_json usage compact_type);
    ("minimumInteger", minimum_integer_json compact_type);
    ("fieldPayloadRequired", field_payload_required_json compact_type);
    ( "vectorElementType",
      match vector_element_type with
      | None -> `Null
      | Some element_type -> `String element_type );
    ( "vectorElementKind",
      match vector_element_type with
      | None -> `Null
      | Some element_type -> `String (boundary_kind element_type) );
  ]
  @ Field_policy.boundary_metadata_fields ?usage compact_type

let usage_of_map_type = function
  | Cabol_common.Ast.MapBytestring -> Some Cabol_common.Ast.OctetVector
  | Cabol_common.Ast.MapInteger -> None
  | Cabol_common.Ast.MapData -> Some Cabol_common.Ast.Data

let map_component_boundary_json map_type =
  let compact_type = compact_type_of_map_type map_type in
  `Assoc
    ([
       ("mapType", `String (map_type_to_string map_type));
       ("compactType", `String compact_type);
       ("exactByteLength", exact_byte_length_json compact_type);
     ]
    @ boundary_fields ?usage:(usage_of_map_type map_type) compact_type)

let map_expression_component_boundary_json map_type expr =
  match map_component_boundary_json map_type with
  | `Assoc fields ->
      `Assoc
        ([
           ("source", `String expr.source);
           ("compact", `String expr.compact);
         ]
        @ fields)
  | boundary -> boundary

let map_boundary_json (map_decl : Cabol_common.Ast.map_decl) =
  `Assoc
    [
      ("key", map_component_boundary_json map_decl.key_type);
      ("value", map_component_boundary_json map_decl.value_type);
    ]

let declaration_boundary_json ?role (decl : declaration) =
  let role_field =
    match role with None -> [] | Some role -> [ ("role", `String role) ]
  in
  `Assoc
    (role_field
    @ [
        ("sourceName", `String decl.source_name);
        ("compactName", `String decl.compact_name);
        ("storage", `String (storage_to_string decl.storage));
        ("groupPath", string_list_json decl.group_path);
        ("compactType", `String decl.value_type.compact_type);
        ( "occursCount",
          match decl.occurs with
          | None -> `Null
          | Some (count, _) -> `Int count );
        ( "picture",
          match decl.value_type.picture with
          | None -> `Null
          | Some picture -> `String picture );
        ( "usage",
          match decl.value_type.usage with
          | None -> `Null
          | Some usage -> `String (Cabol_common.Ast.string_of_usage usage) );
        ("exactByteLength", exact_byte_length_json decl.value_type.compact_type);
      ]
    @ boundary_fields ?usage:decl.value_type.usage decl.value_type.compact_type
    @ [
        ( "mapOf",
          match decl.map_of with
          | None -> `Null
          | Some map_decl -> map_decl_to_yojson map_decl );
        ( "mapBoundary",
          match decl.map_of with
          | None -> `Null
          | Some map_decl -> map_boundary_json map_decl );
      ])

let find_decl_by_compact ir name =
  List.find_opt
    (fun (decl : declaration) -> String.equal decl.compact_name name)
    ir.declarations

let names_for_storage storage ir =
  let names = Hashtbl.create 16 in
  ir.declarations
  |> List.iter (fun (decl : declaration) ->
         if decl.storage = storage then Hashtbl.replace names decl.compact_name ());
  names

let declarations_for_storage storage ir =
  ir.declarations
  |> List.filter (fun (decl : declaration) -> decl.storage = storage)

let expression_type ir expr =
  match find_decl_by_compact ir expr.compact with
  | Some decl -> decl.value_type.compact_type
  | None -> (
      match expr.compact with
      | "true" | "false" -> "Boolean"
      | compact when compact_type_starts_with compact "persistentHash<" ->
          "Bytes<32>"
      | compact when String.length compact > 0 && compact.[0] = '"' ->
          "Bytes<32>"
      | compact -> (
          match int_of_string_opt compact with
          | Some _ -> "Uint<64>"
          | None -> "Field"))

let expression_usage ir expr =
  match find_decl_by_compact ir expr.compact with
  | None -> None
  | Some decl -> decl.value_type.usage

let expression_boundary_json ?compact_type ir expr =
  let compact_type =
    match compact_type with Some typ -> typ | None -> expression_type ir expr
  in
  `Assoc
    ([
       ("source", `String expr.source);
       ("compact", `String expr.compact);
       ("compactType", `String compact_type);
       ("exactByteLength", exact_byte_length_json compact_type);
     ]
    @ boundary_fields ?usage:(expression_usage ir expr) compact_type)

let expression_references_names names expr =
  Compact_gen.identifiers_in_compact expr.compact
  |> List.filter (fun name -> Hashtbl.mem names name)
  |> unique_strings

(* DEF-E-25: witness-storage reads are intentionally direct-eligible.
   Witness values are circuit-local — reading one crosses no boundary (cf.
   host_call_return_reasons, where a witness reference is the eligible
   outcome). The former stub kept an unused witness_names parameter that
   implied an unimplemented check; the parameter is gone and the intent is
   documented instead. *)
let expr_read_reasons _expr = []

let host_call_return_reasons ledger_names witness_names = function
  | None -> [ "witness-callback" ]
  | Some returning ->
      let ledger_refs = expression_references_names ledger_names returning in
      let witness_refs = expression_references_names witness_names returning in
      if ledger_refs <> [] then [ "ledger-state" ]
      else if witness_refs <> [] then []
      else [ "witness-callback" ]

(* DEF-E-25: as with reads, writing a witness-storage target crosses no
   boundary — only ledger targets and disclosure matter here — so the
   unused witness_names parameter is dropped. *)
let assignment_target_reasons ledger_names ~disclosure target =
  let ledger_refs = expression_references_names ledger_names target in
  if ledger_refs = [] then
    if disclosure then [ "disclosure-boundary" ] else []
  else if disclosure then []
  else [ "ledger-state" ]

let map_insert_target_reasons ledger_names ~disclosure map_name =
  if Hashtbl.mem ledger_names map_name then
    if disclosure then [] else [ "ledger-state" ]
  else if disclosure then [ "disclosure-boundary" ]
  else []

let rec direct_ineligibility_reasons ledger_names witness_names = function
  | Assign { target; source; disclosure; _ } ->
      assignment_target_reasons ledger_names ~disclosure target
      @ expr_read_reasons source
  | MapInsert { map_name; key; value; disclosure; _ } ->
      map_insert_target_reasons ledger_names ~disclosure map_name
      @ expr_read_reasons key
      @ expr_read_reasons value
  | If { condition; then_body; else_body; _ } ->
      expr_read_reasons condition
      @ (then_body
        |> List.concat_map
             (direct_ineligibility_reasons ledger_names witness_names))
      @ (else_body
        |> List.concat_map
             (direct_ineligibility_reasons ledger_names witness_names))
  | HostCall { args; returning; _ } ->
      (args |> List.concat_map expr_read_reasons)
      @ host_call_return_reasons ledger_names witness_names returning
  | Display { message; _ } -> expr_read_reasons message
  | Return { value; _ } -> expr_read_reasons value
  | Reject _ -> []
  | ExitCircuit _ -> []

let circuit_ineligibility_reasons ledger_names witness_names circuit =
  circuit.body
  |> List.concat_map (direct_ineligibility_reasons ledger_names witness_names)
  |> unique_strings

let ledger_references ledger_names expr =
  expression_references_names ledger_names expr

let ledger_write_for_expr ledger_names expr =
  if Hashtbl.mem ledger_names expr.compact then [ expr.compact ] else []

type boundary_acc = {
  ledger_reads : string list;
  ledger_writes : string list;
  ledger_write_events : Yojson.Safe.t list;
  map_lookup_evidence : Yojson.Safe.t list;
  witness_callbacks : Yojson.Safe.t list;
  disclosure_moves : Yojson.Safe.t list;
  rejection_points : Yojson.Safe.t list;
  display_diagnostics : Yojson.Safe.t list;
}

type ledger_write_path_step = {
  branch_kind : string;
  branch_arm : string;
  branch_arm_ordinal : int;
  branch_arm_statement_count : int;
  branch_condition : expression;
  branch_loc : Cabol_common.Ast.loc;
}

let empty_acc =
  {
    ledger_reads = [];
    ledger_writes = [];
    ledger_write_events = [];
    map_lookup_evidence = [];
    witness_callbacks = [];
    disclosure_moves = [];
    rejection_points = [];
    display_diagnostics = [];
  }

let merge_acc left right =
  {
    ledger_reads = unique_strings (left.ledger_reads @ right.ledger_reads);
    ledger_writes = unique_strings (left.ledger_writes @ right.ledger_writes);
    ledger_write_events = left.ledger_write_events @ right.ledger_write_events;
    map_lookup_evidence =
      left.map_lookup_evidence @ right.map_lookup_evidence;
    witness_callbacks = left.witness_callbacks @ right.witness_callbacks;
    disclosure_moves = left.disclosure_moves @ right.disclosure_moves;
    rejection_points = left.rejection_points @ right.rejection_points;
    display_diagnostics = left.display_diagnostics @ right.display_diagnostics;
  }

let map_lookup_evidence_json ir map_name key_compact loc =
  match find_decl_by_compact ir map_name with
  | Some { map_of = Some map_decl; _ } ->
      let key_type = compact_type_of_map_type map_decl.key_type in
      let value_type = compact_type_of_map_type map_decl.value_type in
      let key_expr = expression key_compact key_compact in
      let snapshot_commitment =
        `Assoc
          [
            ("inputKind", `String "map-snapshot-commitment");
            ("source", `String "replay-adapter-map-snapshot-commitment");
            ("bindingKind", `String "map-lookup-snapshot-commitment-proof-input");
            ("compactType", `String "Bytes<32>");
            ("fieldByteWidths", `List [ `Int 1; `Int 31 ]);
            ( "digestAlgorithm",
              `String "sha256-adapter-map-snapshot-commitment-v1" );
            ("visibility", `String "public-proof-input");
            ("payloadRedacted", `Bool true);
          ]
      in
      let selected_entry_commitment =
        `Assoc
          [
            ("inputKind", `String "map-selected-entry-commitment");
            ("source", `String "selected-key-value-proof-inputs");
            ("bindingKind", `String "map-lookup-selected-entry-commitment-proof-input");
            ("compactType", `String "Bytes<32>");
            ("fieldByteWidths", `List [ `Int 1; `Int 31 ]);
            ( "digestAlgorithm",
              `String "persistent-hash-selected-key-value-v1" );
            ("visibility", `String "public-proof-input");
            ("payloadRedacted", `Bool true);
          ]
      in
      let membership_proof =
        `Assoc
          [
            ("inputKind", `String "map-membership-proof");
            ("source", `String "official-zkir-map-membership-proof");
            ("bindingKind", `String "map-lookup-membership-proof");
            ( "rootBindingKind",
              `String "map-lookup-snapshot-commitment-proof-input" );
            ( "selectedEntryBindingKind",
              `String "map-lookup-selected-entry-commitment-proof-input" );
            ("visibility", `String "proof-witness");
            ("payloadRedacted", `Bool true);
            ( "materializationStatus",
              `String
                "adapter-derived-membership-proof-witness-awaiting-replay" );
          ]
      in
      let selected_value_membership_binding =
        `Assoc
          [
            ("inputKind", `String "map-selected-value-membership-binding");
            ( "source",
              `String
                "selected-value-entry-and-membership-proof-inputs" );
            ("bindingKind", `String "map-lookup-selected-value-membership-binding");
            ( "selectedValueBindingKind",
              `String "map-lookup-selected-value-proof-input" );
            ( "selectedEntryBindingKind",
              `String "map-lookup-selected-entry-commitment-proof-input" );
            ("membershipProofBindingKind", `String "map-lookup-membership-proof");
            ("compactType", `String "Bytes<32>");
            ("fieldByteWidths", `List [ `Int 1; `Int 31 ]);
            ("visibility", `String "proof-witness");
            ("payloadRedacted", `Bool true);
            ( "materializationStatus",
              `String
                "adapter-derived-selected-value-membership-binding-witness-awaiting-replay" );
            ( "status",
              `String
                "blocked-map-membership-proof-not-lowered" );
            ( "failureCode",
              `String
                "official-irsource-map-lookup-selected-value-membership-binding-constraints-not-lowered"
            );
          ]
      in
      Some
        (`Assoc
          [
            ("inputKind", `String "map-lookup-evidence");
            ("evidenceKind", `String "ledger-map-lookup");
            ("failurePhase", `String "input-adapter");
            ("required", `Bool true);
            ("mapName", `String map_name);
            ("ledgerSnapshotCompactName", `String map_name);
            ("mapBoundary", map_boundary_json map_decl);
            ("keyType", `String key_type);
            ("valueType", `String value_type);
            ( "selectedKey",
              expression_boundary_json ~compact_type:key_type ir key_expr );
            ("selectedValueBoundary", map_component_boundary_json map_decl.value_type);
            ("selectedValueVisibility", `String "public-proof-input");
            ("mapSnapshotCommitment", snapshot_commitment);
            ("selectedEntryCommitment", selected_entry_commitment);
            ("membershipProof", membership_proof);
            ( "selectedValueMembershipBinding",
              selected_value_membership_binding );
            ("mapPayloadVisibility", `String "redacted-replay-payload");
            ( "requiredEvidence",
              string_list_json
                [
                  "selected-key-binding";
                  "selected-value-binding";
                  "map-root-or-snapshot-commitment";
                  "membership-evidence";
                  "non-membership-policy";
                  "duplicate-key-rejection";
                  "value-domain-check";
                ] );
            ( "currentReplayValidation",
              `String
                "map-shape-domain-duplicate-key-selected-entry-and-value-domain"
            );
            ( "promotionStatus",
              `String "blocked-map-lookup-evidence-not-lowered" );
            ("location", loc_to_yojson loc);
          ])
  | _ -> None

let map_lookup_evidence_of_expr ir ledger_names loc expr =
  match Direct_zkir_plan.parse_map_lookup expr.compact with
  | Some (map_name, key_compact) when Hashtbl.mem ledger_names map_name ->
      map_lookup_evidence_json ir map_name key_compact loc
      |> Option.to_list
  | _ -> []

let acc_of_expr ir ledger_names loc expr =
  {
    empty_acc with
    ledger_reads = ledger_references ledger_names expr;
    map_lookup_evidence = map_lookup_evidence_of_expr ir ledger_names loc expr;
  }

let host_call_json ir target compact_target args arg_types returning loc =
  let arguments =
    let rec loop acc args arg_types =
      match (args, arg_types) with
      | [], [] -> List.rev acc
      | arg :: rest_args, typ :: rest_types ->
          loop
            (expression_boundary_json ~compact_type:typ ir arg :: acc)
            rest_args rest_types
      | arg :: rest_args, [] ->
          loop (expression_boundary_json ir arg :: acc) rest_args []
      | [], _ :: rest_types -> loop acc [] rest_types
    in
    loop [] args arg_types
  in
  let return_type =
    match returning with Some expr -> expression_type ir expr | None -> "[]"
  in
  `Assoc
    ([
       ("sourceName", `String target);
       ("compactName", `String compact_target);
       ("arguments", `List arguments);
       ("returnType", `String return_type);
       ("returnExactByteLength", exact_byte_length_json return_type);
     ]
     @ (boundary_fields
         ?usage:(Option.bind returning (expression_usage ir))
         return_type
      |> List.map (fun (name, value) ->
             ("return" ^ String.capitalize_ascii name, value)))
    @ [
        (* DEF-E-11: witness-return rows must carry the return usage so the
           input adapter can keep raw-data (USAGE DATA) Field returns. *)
        ( "returnUsage",
          match Option.bind returning (expression_usage ir) with
          | None -> `Null
          | Some usage -> `String (Cabol_common.Ast.string_of_usage usage) );
        ( "returning",
          match returning with
          | None -> `Null
          | Some expr -> expression_boundary_json ~compact_type:return_type ir expr
        );
        ("location", loc_to_yojson loc);
      ])

let assign_disclosure_json ir target source loc =
  `Assoc
    [
      ("kind", `String "assignment");
      ("target", expression_boundary_json ir target);
      ("source", expression_boundary_json ir source);
      ("location", loc_to_yojson loc);
    ]

let map_write_operation_boundary_fields operation =
  [
    ( "mapWriteOperation",
      `String (map_write_operation_to_string operation) );
    ( "mapWriteSourceOperation",
      `String (map_write_source_operation_to_string operation) );
    ( "mapWriteSemantics",
      `String (map_write_operation_semantics operation) );
    ( "mapReadModifyWrite",
      `Bool (map_write_operation_is_read_modify operation) );
  ]
  @ optional_string_field "mapReadModifyOperator"
      (map_write_operation_operator operation)

let map_read_modify_required_evidence =
  [
    "mapLookupEvidence";
    "map-lookup-selected-value-proof-input";
    "map-lookup-membership-proof";
    "map-lookup-selected-value-membership-binding";
  ]

let map_output_semantics_promoted_status = "promoted-map-output-insert-v1"

let map_output_semantics_blocked_status =
  "blocked-map-output-semantics-not-lowered"

let map_output_semantics_status operation =
  if map_write_operation_is_read_modify operation then
    map_output_semantics_blocked_status
  else map_output_semantics_promoted_status

let map_read_modify_lookup_evidence_status =
  "blocked-map-read-modify-evidence-bound-awaiting-official-semantics"

let map_read_modify_old_value_status =
  "blocked-map-read-modify-old-value-bound-to-selected-value-proof-input"

let map_read_modify_evidence_binding_fields ?map_name ?key ir operation =
  if map_write_operation_is_read_modify operation then
    [
      ( "mapReadModifyEvidenceStatus",
        `String map_read_modify_lookup_evidence_status );
      ( "mapReadModifyOldValueStatus",
        `String map_read_modify_old_value_status );
      ( "mapReadModifyRequiredEvidence",
        string_list_json map_read_modify_required_evidence );
      ( "mapReadModifyEvidenceBindingVersion",
        `String "map-read-modify-lookup-evidence-binding-v1" );
      ( "mapReadModifyLookupEvidenceStatus",
        `String "synthesized-from-read-modify-map-write-v1" );
      ("mapReadModifyLookupEvidenceKind", `String "ledger-map-lookup");
      ( "mapReadModifyLookupEvidenceMapName",
        match map_name with None -> `Null | Some map_name -> `String map_name );
      ( "mapReadModifyLookupEvidenceSelectedKey",
        match key with
        | None -> `Null
        | Some key -> expression_boundary_json ir key );
      ( "mapReadModifyOldValueBindingKind",
        `String "map-lookup-selected-value-proof-input" );
      ( "mapReadModifyOldValueSource",
        `String "mapLookupEvidence.selectedValue" );
      ( "mapReadModifyMembershipProofBindingKind",
        `String "map-lookup-membership-proof" );
      ( "mapReadModifySelectedValueMembershipBindingKind",
        `String "map-lookup-selected-value-membership-binding" );
      ("mapReadModifyPromotionBlocker", `String map_output_semantics_blocked_status);
      ( "mapReadModifyIrSourceBlocker",
        `String "official-irsource-map-insert-read-modify-semantics-not-lowered"
      );
    ]
  else
    [
      ("mapReadModifyEvidenceStatus", `String "not-required");
      ("mapReadModifyOldValueStatus", `String "not-required");
      ("mapReadModifyRequiredEvidence", `List []);
      ("mapReadModifyEvidenceBindingVersion", `Null);
      ("mapReadModifyLookupEvidenceStatus", `String "not-required");
      ("mapReadModifyLookupEvidenceKind", `Null);
      ("mapReadModifyLookupEvidenceMapName", `Null);
      ("mapReadModifyLookupEvidenceSelectedKey", `Null);
      ("mapReadModifyOldValueBindingKind", `Null);
      ("mapReadModifyOldValueSource", `Null);
      ("mapReadModifyMembershipProofBindingKind", `Null);
      ("mapReadModifySelectedValueMembershipBindingKind", `Null);
    ]

let map_disclosure_json ir map_name key value operation loc =
  `Assoc
    ([
      ("kind", `String "map-insert");
      ("mapName", `String map_name);
      ("key", expression_boundary_json ir key);
      ("value", expression_boundary_json ir value);
      ("location", loc_to_yojson loc);
    ]
    @ map_write_operation_boundary_fields operation
    @ map_read_modify_evidence_binding_fields ~map_name ~key ir operation)

let ledger_write_path_step_id step =
  Printf.sprintf "%s:%d:%d:%s" step.branch_kind step.branch_loc.line_start
    step.branch_loc.col_start step.branch_arm

let ledger_write_path_step_json ir depth step =
  `Assoc
    [
      ("pathKind", `String "conditional-branch");
      ("branchKind", `String step.branch_kind);
      ("branchArm", `String step.branch_arm);
      ("branchArmOrdinal", `Int step.branch_arm_ordinal);
      ("branchArmStatementCount", `Int step.branch_arm_statement_count);
      ("pathDepth", `Int depth);
      ("pathStepId", `String (ledger_write_path_step_id step));
      ( "condition",
        expression_boundary_json ir step.branch_condition );
      ("location", loc_to_yojson step.branch_loc);
    ]

let ledger_write_path_policy = "block-path-sensitive-ledger-writes-v1"

let ledger_write_path_boundary_phase = "direct-boundary"

let ledger_write_path_status =
  "blocked-branch-path-runtime-semantics-not-lowered"

let ledger_write_path_selected_status =
  "selected-branch-ledger-write-path"

let ledger_write_path_ambiguous_status =
  "ambiguous-ledger-write-path"

let ledger_write_path_unsupported_status =
  "unsupported-ledger-write-path"

let ledger_write_path_ambiguous_code =
  "MIDNIGHT-DIRECT-AMBIGUOUS-LEDGER-WRITE-PATH"

let ledger_write_path_unsupported_code =
  "MIDNIGHT-DIRECT-UNSUPPORTED-LEDGER-WRITE-PATH"

let ledger_write_path_selected_boundary_status =
  "path-sensitive-ledger-writes-selected"

let ledger_write_path_ambiguous_boundary_status =
  "path-sensitive-ledger-writes-blocked-ambiguous"

let ledger_write_path_unsupported_boundary_status =
  "path-sensitive-ledger-writes-blocked-unsupported"

let ledger_write_path_mixed_boundary_status =
  "path-sensitive-ledger-writes-blocked-unsupported-and-ambiguous"

let ledger_write_path_ready_status = "no-path-sensitive-ledger-writes"

let ledger_write_path_fields ir path =
  match path with
  | [] -> []
  | _ ->
      let ordered_path = List.rev path in
      [
        ("pathSensitiveWrite", `Bool true);
        ( "ledgerWritePathPolicy",
          `String ledger_write_path_policy );
        ( "ledgerWritePathPolicyPhase",
          `String ledger_write_path_boundary_phase );
        ( "ledgerWritePathStatus",
          `String ledger_write_path_status );
        ("ledgerWritePathDepth", `Int (List.length ordered_path));
        ( "ledgerWritePath",
          `List
            (ordered_path
            |> List.mapi (fun index step ->
                   ledger_write_path_step_json ir (index + 1) step)) );
      ]

let declaration_boundary_or_name_json ir role name =
  match find_decl_by_compact ir name with
  | Some decl -> declaration_boundary_json ~role decl
  | None -> `Assoc [ ("role", `String role); ("compactName", `String name) ]

let ledger_write_event_name event =
  match assoc_string "compactName" event with
  | Some name -> name
  | None -> (
      match assoc_string "mapName" event with
      | Some name -> name
      | None -> "unknown")

let ledger_write_event_id ordinal event =
  Printf.sprintf "ledger-write-event:%s:%d" (ledger_write_event_name event)
    ordinal

let ledger_write_event_with_ordinal index event =
  let ordinal = index + 1 in
  let event_id = ledger_write_event_id ordinal event in
  match event with
  | `Assoc fields ->
      `Assoc
        (("writeOrdinal", `Int ordinal)
        :: ("writeEventId", `String event_id)
        :: fields)
  | event ->
      `Assoc
        [
          ("writeOrdinal", `Int ordinal);
          ("writeEventId", `String event_id);
          ("event", event);
        ]

let ledger_write_event_path_sensitive event =
  match assoc "pathSensitiveWrite" event with
  | Some (`Bool true) -> true
  | Some (`Bool false) | None | Some _ -> false

let path_sensitive_ledger_write_events events =
  List.filter ledger_write_event_path_sensitive events

let ledger_write_event_disclosed row =
  match assoc "disclosure" row with Some (`Bool true) -> true | _ -> false

let ledger_write_event_native_scalar_field_boundary boundary =
  match
    ( assoc_string "compactType" boundary,
      assoc_string "fieldPayloadKind" boundary,
      assoc_string "fieldRangePolicy" boundary )
  with
  | Some "Field", Some payload_kind, Some range_policy ->
      String.equal payload_kind Field_policy.scalar_payload_kind
      && String.equal range_policy Field_policy.range_policy
  | _ -> false

let ledger_write_event_selectable_branch_boundary row =
  match assoc "boundary" row with
  | Some (`Assoc _ as boundary) -> (
      match assoc_string "boundaryKind" boundary with
      | Some ("uint" | "boolean" | "bytes") -> true
      | Some "field" -> ledger_write_event_native_scalar_field_boundary boundary
      | _ -> false)
  | _ -> false

let ledger_write_path_step row =
  match assoc_list "ledgerWritePath" row with [ step ] -> Some step | _ -> None

let ledger_write_path_step_string field step = assoc_string field step

let ledger_write_path_step_int field step = assoc_int_opt field step

let ledger_write_path_step_location_key step =
  match assoc "location" step with
  | Some (`Assoc _ as loc) -> (
      match
        ( assoc_int_opt "line_start" loc,
          assoc_int_opt "col_start" loc,
          assoc_int_opt "line_end" loc,
          assoc_int_opt "col_end" loc )
      with
      | Some line_start, Some col_start, Some line_end, Some col_end ->
          Some
            (Printf.sprintf "%d:%d:%d:%d" line_start col_start line_end col_end)
      | _ -> None)
  | _ -> None

let ledger_write_path_step_condition_key step =
  match assoc "condition" step with
  | Some condition -> assoc_string "compact" condition
  | None -> None

let ledger_write_path_step_branch_key step =
  match
    ( ledger_write_path_step_string "branchKind" step,
      ledger_write_path_step_location_key step,
      ledger_write_path_step_condition_key step )
  with
  | Some branch_kind, Some loc_key, Some condition_key ->
      Some (branch_kind ^ ":" ^ loc_key ^ ":" ^ condition_key)
  | _ -> None

type branch_ledger_write_event = {
  branch_ledger_write_event_id : string option;
  branch_ledger_write_target : string;
  branch_ledger_write_key : string;
  branch_ledger_write_arm : string;
  branch_ledger_write_arm_ordinal : int;
  branch_ledger_write_arm_statement_count : int;
}

let branch_ledger_write_event_of_row row =
  if
    ledger_write_event_disclosed row
    && ledger_write_event_selectable_branch_boundary row
  then
    match ledger_write_path_step row with
    | Some step -> (
        match
          ( ledger_write_path_step_string "branchKind" step,
            ledger_write_path_step_branch_key step,
            ledger_write_path_step_string "branchArm" step,
            ledger_write_path_step_int "branchArmOrdinal" step,
            ledger_write_path_step_int "branchArmStatementCount" step )
        with
        | ( Some "if",
            Some branch_key,
            Some arm,
            Some arm_ordinal,
            Some statement_count ) ->
            Some
              {
                branch_ledger_write_event_id =
                  assoc_string "writeEventId" row;
                branch_ledger_write_target = ledger_write_event_name row;
                branch_ledger_write_key = branch_key;
                branch_ledger_write_arm = arm;
                branch_ledger_write_arm_ordinal = arm_ordinal;
                branch_ledger_write_arm_statement_count = statement_count;
              }
        | _ -> None)
    | None -> None
  else None

let branch_ledger_write_event_groups rows =
  let groups = Hashtbl.create 16 in
  rows
  |> List.iter (fun row ->
         match branch_ledger_write_event_of_row row with
         | None -> ()
         | Some event ->
             let current =
               Option.value
                 (Hashtbl.find_opt groups event.branch_ledger_write_key)
                 ~default:[]
             in
             Hashtbl.replace groups event.branch_ledger_write_key
               (event :: current));
  Hashtbl.fold
    (fun branch_key rows acc -> (branch_key, List.rev rows) :: acc)
    groups []

let string_list_has_duplicates values =
  let sorted = List.sort String.compare values in
  let rec loop = function
    | first :: second :: _ when String.equal first second -> true
    | _ :: rest -> loop rest
    | [] -> false
  in
  loop sorted

let branch_arm_target_set events =
  events
  |> List.map (fun event -> event.branch_ledger_write_target)
  |> List.sort String.compare

let branch_arm_is_exhaustive_write_set events =
  match events with
  | [] -> false
  | _ :: _ ->
      let event_count = List.length events in
      List.for_all
        (fun event ->
          event.branch_ledger_write_arm_statement_count = event_count)
        events
      && not (string_list_has_duplicates (branch_arm_target_set events))

let selected_branch_ledger_write_targets_for_group events =
  let then_events =
    events
    |> List.filter (fun event ->
           String.equal event.branch_ledger_write_arm "then"
           && event.branch_ledger_write_arm_ordinal = 1)
  in
  let else_events =
    events
    |> List.filter (fun event ->
           String.equal event.branch_ledger_write_arm "else"
           && event.branch_ledger_write_arm_ordinal = 2)
  in
  let all_arm_event_count = List.length then_events + List.length else_events in
  let then_targets = branch_arm_target_set then_events in
  let else_targets = branch_arm_target_set else_events in
  if
    List.length events = all_arm_event_count
    && branch_arm_is_exhaustive_write_set then_events
    && branch_arm_is_exhaustive_write_set else_events
    && then_targets = else_targets
  then then_targets
  else []

let selected_branch_ledger_write_events_for_group events =
  match selected_branch_ledger_write_targets_for_group events with
  | [] -> []
  | _ :: _ -> events

let branch_ledger_write_event_identity event =
  match event.branch_ledger_write_event_id with
  | Some event_id -> "write-event-id:" ^ event_id
  | None ->
      String.concat ":"
        [
          "branch-write";
          event.branch_ledger_write_key;
          event.branch_ledger_write_arm;
          string_of_int event.branch_ledger_write_arm_ordinal;
          event.branch_ledger_write_target;
        ]

let selected_branch_ledger_write_event_identities rows =
  rows
  |> path_sensitive_ledger_write_events
  |> branch_ledger_write_event_groups
  |> List.concat_map (fun (_, events) ->
         selected_branch_ledger_write_events_for_group events)
  |> List.map branch_ledger_write_event_identity
  |> List.sort_uniq String.compare

let ledger_write_row_selected_branch_event selected_identities row =
  match branch_ledger_write_event_of_row row with
  | None -> false
  | Some event ->
      List.exists
        (String.equal (branch_ledger_write_event_identity event))
        selected_identities

let ledger_write_path_diagnostic_fields selected_identities row =
  if not (ledger_write_event_path_sensitive row) then []
  else
    let classification, status, code =
      if ledger_write_row_selected_branch_event selected_identities row then
        ( "selected",
          ledger_write_path_selected_status,
          None )
      else
        match branch_ledger_write_event_of_row row with
        | Some _ ->
            ( "ambiguous",
              ledger_write_path_ambiguous_status,
              Some ledger_write_path_ambiguous_code )
        | None ->
            ( "unsupported",
              ledger_write_path_unsupported_status,
              Some ledger_write_path_unsupported_code )
    in
    [
      ("ledgerWritePathClassification", `String classification);
      ("ledgerWritePathDiagnosticStatus", `String status);
      ( "ledgerWritePathDiagnosticPhase",
        match code with
        | Some _ -> `String ledger_write_path_boundary_phase
        | None -> `Null );
      ( "ledgerWritePathDiagnosticCode",
        match code with Some code -> `String code | None -> `Null );
      ( "ledgerWritePathDiagnosticCodes",
        string_list_json (Option.to_list code) );
    ]

let annotate_ledger_write_event selected_identities = function
  | `Assoc fields as row ->
      `Assoc (fields @ ledger_write_path_diagnostic_fields selected_identities row)
  | row -> row

let ledger_write_events_with_ordinals events =
  let events_with_ordinals = List.mapi ledger_write_event_with_ordinal events in
  let selected_identities =
    selected_branch_ledger_write_event_identities events_with_ordinals
  in
  List.map (annotate_ledger_write_event selected_identities) events_with_ordinals

let ledger_write_path_event_status status events =
  events
  |> List.filter (fun event ->
         match assoc_string "ledgerWritePathDiagnosticStatus" event with
         | Some actual -> String.equal actual status
         | None -> false)

let string_list_field name row =
  assoc_list name row
  |> List.filter_map (function `String value -> Some value | _ -> None)

let unique_sorted_event_targets events =
  events
  |> List.map ledger_write_event_name
  |> unique_strings
  |> List.sort String.compare

let ledger_write_path_diagnostic_codes events =
  events
  |> List.concat_map (string_list_field "ledgerWritePathDiagnosticCodes")
  |> unique_strings
  |> List.sort String.compare

let ledger_write_path_summary_fields ledger_write_events =
  let path_sensitive_events =
    path_sensitive_ledger_write_events ledger_write_events
  in
  let selected_events =
    ledger_write_path_event_status ledger_write_path_selected_status
      path_sensitive_events
  in
  let ambiguous_events =
    ledger_write_path_event_status ledger_write_path_ambiguous_status
      path_sensitive_events
  in
  let unsupported_events =
    ledger_write_path_event_status ledger_write_path_unsupported_status
      path_sensitive_events
  in
  let path_sensitive_event_count = List.length path_sensitive_events in
  let has_path_sensitive_events = path_sensitive_event_count > 0 in
  let has_ambiguous_events = ambiguous_events <> [] in
  let has_unsupported_events = unsupported_events <> [] in
  let path_sensitive_targets =
    unique_sorted_event_targets path_sensitive_events
  in
  let selected_targets = unique_sorted_event_targets selected_events in
  let ambiguous_targets = unique_sorted_event_targets ambiguous_events in
  let unsupported_targets = unique_sorted_event_targets unsupported_events in
  let boundary_status =
    if not has_path_sensitive_events then ledger_write_path_ready_status
    else if has_ambiguous_events && has_unsupported_events then
      ledger_write_path_mixed_boundary_status
    else if has_ambiguous_events then ledger_write_path_ambiguous_boundary_status
    else if has_unsupported_events then
      ledger_write_path_unsupported_boundary_status
    else ledger_write_path_selected_boundary_status
  in
  [
    ("ledgerWritePathPolicy", `String ledger_write_path_policy);
    ("ledgerWritePathPolicyPhase", `String ledger_write_path_boundary_phase);
    ("ledgerWritePathBoundaryStatus", `String boundary_status);
    ( "ledgerWritePathDiagnosticCodes",
      string_list_json
        (ledger_write_path_diagnostic_codes path_sensitive_events) );
    ( "pathSensitiveLedgerWriteEventCount",
      `Int path_sensitive_event_count );
    ( "pathSensitiveLedgerWriteEventTargets",
      string_list_json path_sensitive_targets );
    ( "pathSensitiveLedgerWriteEventTargetCount",
      `Int (List.length path_sensitive_targets) );
    ( "selectedBranchLedgerWriteEventCount",
      `Int (List.length selected_events) );
    ( "selectedBranchLedgerWriteTargets",
      string_list_json selected_targets );
    ( "selectedBranchLedgerWriteTargetCount",
      `Int (List.length selected_targets) );
    ( "ambiguousLedgerWritePathEventCount",
      `Int (List.length ambiguous_events) );
    ( "ambiguousLedgerWritePathTargets",
      string_list_json ambiguous_targets );
    ( "ambiguousLedgerWritePathTargetCount",
      `Int (List.length ambiguous_targets) );
    ( "unsupportedLedgerWritePathEventCount",
      `Int (List.length unsupported_events) );
    ( "unsupportedLedgerWritePathTargets",
      string_list_json unsupported_targets );
    ( "unsupportedLedgerWritePathTargetCount",
      `Int (List.length unsupported_targets) );
  ]

let map_ledger_write_events events =
  events
  |> List.filter (fun event ->
         match assoc_string "writeKind" event with
         | Some "map-insert" -> true
         | _ -> false)

let assignment_ledger_write_event_json ir path target source disclosure loc =
  `Assoc
    ([
       ("writeKind", `String "assignment");
       ("outputKind", `String "ledger-write");
       ("disclosure", `Bool disclosure);
       ("compactName", `String target.compact);
       ("target", expression_boundary_json ir target);
       ("source", expression_boundary_json ir source);
       ( "boundary",
         declaration_boundary_or_name_json ir "ledger-write" target.compact );
       ("location", loc_to_yojson loc);
     ]
    @ ledger_write_path_fields ir path)

let map_ledger_write_event_json ir path map_name key value operation loc =
  let boundary = declaration_boundary_or_name_json ir "ledger-write" map_name in
  let semantics_status = map_output_semantics_status operation in
  let key_boundary, value_boundary =
    match find_decl_by_compact ir map_name with
    | Some { map_of = Some map_decl; _ } ->
        ( map_expression_component_boundary_json map_decl.key_type key,
          map_expression_component_boundary_json map_decl.value_type value )
    | Some _ | None -> (expression_boundary_json ir key, expression_boundary_json ir value)
  in
  `Assoc
    ([
      ("writeKind", `String "map-insert");
      ("outputKind", `String "ledger-write");
      ("proofOutputKind", `String "map-ledger-write");
      ("proofOutputSection", `String "ledgerWriteEvents");
      ("requiresStructuredProofOutput", `Bool true);
      ("compactName", `String map_name);
      ("promotionStatus", `String semantics_status);
      ("mapOutputSemanticsStatus", `String semantics_status);
      ("mapName", `String map_name);
      ("key", key_boundary);
      ("value", value_boundary);
      ("boundary", boundary);
      ( "mapWrite",
        `Assoc
          (map_write_operation_json_fields operation
          @ map_read_modify_evidence_binding_fields ~map_name ~key ir
              operation
          @ [
            ("mapName", `String map_name);
            ("keyBoundaryField", `String "key");
            ("valueBoundaryField", `String "value");
            ("ledgerBoundaryField", `String "boundary");
            ("mapBoundary", field_or_null "mapBoundary" boundary);
            ("payloadRedacted", `Bool true);
            ("semanticsStatus", `String semantics_status);
          ]) );
      ("location", loc_to_yojson loc);
    ]
    @ map_write_operation_boundary_fields operation
    @ map_read_modify_evidence_binding_fields ~map_name ~key ir operation
    @ ledger_write_path_fields ir path)

let rejection_json code reason loc =
  `Assoc
    [
      ("code", `String code);
      ("reason", match reason with None -> `Null | Some text -> `String text);
      ("location", loc_to_yojson loc);
    ]

let display_json ir message loc =
  `Assoc
    [
      ("message", expression_boundary_json ir message);
      ("location", loc_to_yojson loc);
    ]

let branch_path_statement_count statements =
  statements
  |> List.fold_left
       (fun count -> function Display _ -> count | _ -> count + 1)
       0

let rec boundary_of_statement ?(path = []) ir ledger_names = function
  | Assign { target; source; disclosure; loc } ->
      let ledger_writes = ledger_write_for_expr ledger_names target in
      let ledger_write_events =
        if ledger_writes = [] then []
        else
          [
            assignment_ledger_write_event_json ir path target source disclosure
              loc;
          ]
      in
      merge_acc
        { empty_acc with ledger_writes; ledger_write_events }
        (acc_of_expr ir ledger_names loc source)
      |> fun acc ->
      if disclosure then
        {
          acc with
          disclosure_moves =
            acc.disclosure_moves @ [ assign_disclosure_json ir target source loc ];
        }
      else acc
  | MapInsert { map_name; key; value; operation; disclosure; loc } ->
      let writes = if Hashtbl.mem ledger_names map_name then [ map_name ] else [] in
      let ledger_write_events =
        if writes = [] then []
        else
          [ map_ledger_write_event_json ir path map_name key value operation loc ]
      in
      let read_modify_lookup_evidence =
        if
          map_write_operation_is_read_modify operation
          && Hashtbl.mem ledger_names map_name
        then map_lookup_evidence_json ir map_name key.compact loc |> Option.to_list
        else []
      in
      let acc =
        [ acc_of_expr ir ledger_names loc key; acc_of_expr ir ledger_names loc value ]
        |> List.fold_left merge_acc
             {
               empty_acc with
               ledger_writes = writes;
               ledger_write_events;
               map_lookup_evidence = read_modify_lookup_evidence;
             }
      in
      if disclosure then
        {
          acc with
          disclosure_moves =
            acc.disclosure_moves
            @ [ map_disclosure_json ir map_name key value operation loc ];
        }
      else acc
  | If { condition; then_body; else_body; loc } ->
      let then_statement_count = branch_path_statement_count then_body in
      let else_statement_count = branch_path_statement_count else_body in
      let branch arm ordinal statement_count =
        {
          branch_kind = "if";
          branch_arm = arm;
          branch_arm_ordinal = ordinal;
          branch_arm_statement_count = statement_count;
          branch_condition = condition;
          branch_loc = loc;
        }
      in
      List.concat
        [
          [ acc_of_expr ir ledger_names loc condition ];
          List.map
            (boundary_of_statement
               ~path:(branch "then" 1 then_statement_count :: path)
               ir ledger_names)
            then_body;
          List.map
            (boundary_of_statement
               ~path:(branch "else" 2 else_statement_count :: path)
               ir ledger_names)
            else_body;
        ]
      |> List.fold_left merge_acc empty_acc
  | HostCall { target; compact_target; args; arg_types; returning; loc } ->
      let arg_accs = List.map (acc_of_expr ir ledger_names loc) args in
      let return_writes =
        match returning with
        | None -> []
        | Some expr -> ledger_write_for_expr ledger_names expr
      in
      arg_accs
      |> List.fold_left merge_acc
           {
             empty_acc with
             ledger_writes = return_writes;
             witness_callbacks =
               [ host_call_json ir target compact_target args arg_types returning loc ];
           }
  | Display { message; loc } ->
      let acc = acc_of_expr ir ledger_names loc message in
      { acc with display_diagnostics = [ display_json ir message loc ] }
  | Return { value; loc; _ } -> acc_of_expr ir ledger_names loc value
  | Reject { code; reason; loc } ->
      { empty_acc with rejection_points = [ rejection_json code reason loc ] }
  | ExitCircuit _ -> empty_acc

let boundary_of_circuit ir ledger_names circuit =
  circuit.body
  |> List.map (boundary_of_statement ir ledger_names)
  |> List.fold_left merge_acc empty_acc

let unique_json_by_string field rows =
  let seen = Hashtbl.create 16 in
  rows
  |> List.filter (function
       | `Assoc fields -> (
           match List.assoc_opt field fields with
           | Some (`String value) ->
               if Hashtbl.mem seen value then false
               else (
                 Hashtbl.add seen value ();
                 true)
           | _ -> true)
       | _ -> true)

let declaration_for_name_json = declaration_boundary_or_name_json

let return_values_of_circuit circuit =
  let rec values_of_statement = function
    | Return { value; _ } -> [ value ]
    | If { then_body; else_body; _ } ->
        List.concat_map values_of_statement then_body
        @ List.concat_map values_of_statement else_body
    | Assign _ | MapInsert _ | Reject _ | HostCall _ | Display _
    | ExitCircuit _ ->
        []
  in
  List.concat_map values_of_statement circuit.body

let consistent_static_return_occurs_count ir circuit =
  if Option.is_none (vector_element_type circuit.return_type) then None
  else
    let count_for_expr expr =
      match find_decl_by_compact ir expr.compact with
      | Some { occurs = Some (count, _); _ } when count > 0 -> Some count
      | _ -> None
    in
    match return_values_of_circuit circuit with
    | [] -> None
    | first :: rest -> (
        match count_for_expr first with
        | None -> None
        | Some count ->
            if List.for_all (fun expr -> count_for_expr expr = Some count) rest
            then Some count
            else None)

let proof_return_boundary_json ?occurs_count compact_type =
  `Assoc
    ([ ("compactType", `String compact_type);
       ("exactByteLength", exact_byte_length_json compact_type) ]
    @ (match occurs_count with
      | None -> []
      | Some count -> [ ("occursCount", `Int count) ])
    @ boundary_fields compact_type)

let optional_boundary_fields names row =
  names
  |> List.filter_map (fun name ->
         match field_or_null name row with
         | `Null -> None
         | value -> Some (name, value))

let local_proof_boundary_name_fields row =
  let field_metadata =
    optional_boundary_fields
      [
        "fieldPayloadKind";
        "fieldPayloadShape";
        "fieldRangePolicy";
        "fieldMinimumInteger";
        "fieldMaximumInteger";
        "fieldModulus";
      ]
      row
  in
  [
    ("sourceName", field_or_null "sourceName" row);
    ("compactName", field_or_null "compactName" row);
    ("storage", field_or_null "storage" row);
    ("groupPath", field_or_null "groupPath" row);
    ("compactType", field_or_null "compactType" row);
    ("occursCount", field_or_null "occursCount" row);
    ("picture", field_or_null "picture" row);
    ("usage", field_or_null "usage" row);
    ("exactByteLength", field_or_null "exactByteLength" row);
    ("boundaryKind", field_or_null "boundaryKind" row);
    ("byteLengthPolicy", field_or_null "byteLengthPolicy" row);
    ("minimumInteger", field_or_null "minimumInteger" row);
    ("fieldPayloadRequired", field_or_null "fieldPayloadRequired" row);
    ("vectorElementType", field_or_null "vectorElementType" row);
    ("vectorElementKind", field_or_null "vectorElementKind" row);
    ("mapOf", field_or_null "mapOf" row);
    ("mapBoundary", field_or_null "mapBoundary" row);
  ]
  @ field_metadata

let local_proof_input_row ~input_kind ~failure_phase row =
  `Assoc
    ([
       ("inputKind", `String input_kind);
       ("failurePhase", `String failure_phase);
       ("required", `Bool true);
     ]
    @ local_proof_boundary_name_fields row
    @ [ ("boundary", row) ])

let local_proof_witness_return_row row =
  let return_type =
    Option.value (assoc_string "returnType" row) ~default:"[]"
  in
  let return_field_metadata =
    optional_boundary_fields
      [
        "returnFieldPayloadKind";
        "returnFieldPayloadShape";
        "returnFieldRangePolicy";
        "returnFieldMinimumInteger";
        "returnFieldMaximumInteger";
        "returnFieldModulus";
      ]
      row
  in
  `Assoc
    ([
      ("inputKind", `String "witness-return");
      ("failurePhase", `String "proof-setup");
      ("required", `Bool (not (String.equal return_type "[]")));
      ("callbackSourceName", field_or_null "sourceName" row);
      ("callbackCompactName", field_or_null "compactName" row);
      ("returnType", `String return_type);
      ("returnExactByteLength", field_or_null "returnExactByteLength" row);
      ("returnBoundaryKind", field_or_null "returnBoundaryKind" row);
      ("returnByteLengthPolicy", field_or_null "returnByteLengthPolicy" row);
      ("returnMinimumInteger", field_or_null "returnMinimumInteger" row);
      ("returnFieldPayloadRequired", field_or_null "returnFieldPayloadRequired" row);
      ("returnVectorElementType", field_or_null "returnVectorElementType" row);
      ("returnVectorElementKind", field_or_null "returnVectorElementKind" row);
      ("returning", field_or_null "returning" row);
      ("boundary", row);
    ]
    @ return_field_metadata)

let local_proof_output_row ~output_kind row =
  `Assoc
    ([
       ("outputKind", `String output_kind);
       ("producedBy", `String "proof-circuit");
     ]
    @ local_proof_boundary_name_fields row
    @ [ ("boundary", row) ])

let local_proof_return_output_json return_type return_boundary =
  `Assoc
    [
      ("outputKind", `String "return-value");
      ("producedBy", `String "proof-circuit");
      ("present", `Bool (not (String.equal return_type "[]")));
      ("returnType", `String return_type);
      ("returnExactByteLength", exact_byte_length_json return_type);
      ("boundary", return_boundary);
    ]

let local_proof_inputs_json ?(map_lookup_evidence = []) public_arg_boundaries
    ledger_read_boundaries witness_callback_boundaries =
  let map_lookup_fields =
    if map_lookup_evidence = [] then []
    else [ ("mapLookupEvidence", `List map_lookup_evidence) ]
  in
  `Assoc
    ([
       ("version", `Int 1);
       ( "entryArguments",
         `List
           (List.map
              (local_proof_input_row ~input_kind:"entry-argument"
                 ~failure_phase:"input-adapter")
              public_arg_boundaries) );
       ( "ledgerSnapshots",
         `List
           (List.map
              (local_proof_input_row ~input_kind:"ledger-snapshot"
                 ~failure_phase:"input-adapter")
              ledger_read_boundaries) );
     ]
    @ map_lookup_fields
    @ [
        ( "witnessReturns",
          `List
            (List.map local_proof_witness_return_row witness_callback_boundaries)
        );
      ])

let local_proof_outputs_json ?(ledger_write_events = []) return_type
    return_boundary ledger_write_boundaries =
  let map_ledger_writes = map_ledger_write_events ledger_write_events in
  let map_fields =
    if map_ledger_writes = [] then []
    else
      [
        ("mapLedgerWrites", `List map_ledger_writes);
        ("mapLedgerWriteOutputCount", `Int (List.length map_ledger_writes));
      ]
  in
  `Assoc
    ([
       ("version", `Int 1);
       ( "ledgerWrites",
         `List
           (List.map
              (local_proof_output_row ~output_kind:"ledger-write")
              ledger_write_boundaries) );
       ("ledgerWriteEvents", `List ledger_write_events);
     ]
    @ map_fields
    @ [
        ("returnValue", local_proof_return_output_json return_type return_boundary);
      ])

let proof_surface ~proof_required ~witness_callbacks =
  if proof_required then "provable-zkir"
  else if witness_callbacks <> [] then "impure-witness-runtime"
  else "pure-runtime"

let proof_artifact_policy = function
  | "provable-zkir" -> "prover-verifier-required"
  | "impure-witness-runtime" -> "runtime-only-witness-impure"
  | _ -> "runtime-only-pure"

let circuit_boundary_json ir ledger_names witness_names circuit =
  let boundary = boundary_of_circuit ir ledger_names circuit in
  let direct_reasons =
    circuit_ineligibility_reasons ledger_names witness_names circuit
  in
  let proof_required =
    boundary.ledger_reads <> [] || boundary.ledger_writes <> []
  in
  let public_arg_boundaries =
    List.map
      (declaration_boundary_json ~role:"public-argument")
      circuit.public_args
  in
  let ledger_read_boundaries =
    List.map
      (declaration_for_name_json ir "ledger-read")
      boundary.ledger_reads
  in
  let ledger_write_boundaries =
    List.map
      (declaration_for_name_json ir "ledger-write")
      boundary.ledger_writes
  in
  let ledger_write_events =
    ledger_write_events_with_ordinals boundary.ledger_write_events
  in
  let witness_callback_boundaries =
    unique_json_by_string "compactName" boundary.witness_callbacks
  in
  let proof_surface =
    proof_surface ~proof_required ~witness_callbacks:witness_callback_boundaries
  in
  let return_boundary =
    proof_return_boundary_json
      ?occurs_count:(consistent_static_return_occurs_count ir circuit)
      circuit.return_type
  in
  let map_lookup_fields =
    if boundary.map_lookup_evidence = [] then []
    else [ ("mapLookupEvidence", `List boundary.map_lookup_evidence) ]
  in
  `Assoc
    ([
       ("sourceName", `String circuit.source_name);
       ("compactName", `String circuit.compact_name);
       ("returnType", `String circuit.return_type);
       ("returnExactByteLength", exact_byte_length_json circuit.return_type);
       ("proofRequired", `Bool proof_required);
       ("proofSurface", `String proof_surface);
       ("proofArtifactPolicy", `String (proof_artifact_policy proof_surface));
       ("directEligibleForRawTextCandidate", `Bool (direct_reasons = []));
       ("directIneligibilityReasons", string_list_json direct_reasons);
       ("publicInputs", `List public_arg_boundaries);
       ("ledgerReads", string_list_json boundary.ledger_reads);
       ("ledgerReadBoundaries", `List ledger_read_boundaries);
     ]
    @ map_lookup_fields
    @ [
        ("ledgerWrites", string_list_json boundary.ledger_writes);
        ("ledgerWriteBoundaries", `List ledger_write_boundaries);
      ]
    @ ledger_write_path_summary_fields ledger_write_events
    @ [
        ("ledgerWriteEvents", `List ledger_write_events);
        ("witnessCallbacks", `List witness_callback_boundaries);
        ("disclosureMoves", `List boundary.disclosure_moves);
        ("rejectionPoints", `List boundary.rejection_points);
        ("displayDiagnostics", `List boundary.display_diagnostics);
        ("returnBoundary", return_boundary);
        ( "localProofInputs",
          local_proof_inputs_json
            ~map_lookup_evidence:boundary.map_lookup_evidence
            public_arg_boundaries ledger_read_boundaries
            witness_callback_boundaries );
        ( "localProofOutputs",
          local_proof_outputs_json ~ledger_write_events circuit.return_type
            return_boundary
            ledger_write_boundaries );
        ("location", loc_to_yojson circuit.loc);
      ])

let circuit_compact_name = function
  | `Assoc fields -> (
      match List.assoc_opt "compactName" fields with
      | Some (`String name) -> Some name
      | _ -> None)
  | _ -> None

let circuit_bool name = function
  | `Assoc fields -> (
      match List.assoc_opt name fields with
      | Some (`Bool value) -> value
      | _ -> false)
  | _ -> false

let status_of rows =
  if rows = [] then "no-circuits"
  else if List.for_all (circuit_bool "directEligibleForRawTextCandidate") rows
  then "direct-boundary-ready"
  else "proof-boundary-ready"

let names_with_bool field rows =
  rows
  |> List.filter (circuit_bool field)
  |> List.filter_map circuit_compact_name

let to_yojson ?(source_plan = "contract.direct-zkir-plan.json") ir =
  let ledger_names = names_for_storage Ledger ir in
  let witness_names = names_for_storage Witness ir in
  let circuit_rows =
    List.map (circuit_boundary_json ir ledger_names witness_names) ir.circuits
  in
  `Assoc
    [
      ("format", `String "cabol-direct-zkir-boundary");
      ("version", `Int 1);
      ("target", `String "MIDNIGHT-ZKIR-V1");
      ("status", `String (status_of circuit_rows));
      ("artifactKind", `String "cabol-direct-zkir-proof-boundary");
      ("officialZkir", `Bool false);
      ("rawZkirEmitted", `Bool false);
      ("directEmitterAvailable", `Bool false);
      ("sourcePlan", `String source_plan);
      ("contract", `String ir.contract_name);
      ( "ledgerState",
        `List
          (List.map
             (declaration_boundary_json ~role:"ledger-state")
             (declarations_for_storage Ledger ir)) );
      ( "witnessStorage",
        `List
          (List.map
             (declaration_boundary_json ~role:"witness-storage")
             (declarations_for_storage Witness ir)) );
      ("proofCircuits", string_list_json (names_with_bool "proofRequired" circuit_rows));
      ( "directEligibleCircuits",
        string_list_json
          (names_with_bool "directEligibleForRawTextCandidate" circuit_rows) );
      ("circuits", `List circuit_rows);
      ( "message",
        `String
          "CABOL proof-boundary metadata for a future direct ZKIR emitter. This is not official Midnight ZKIR and does not emit raw ZKIR." );
    ]

let render ?source_plan ir =
  to_yojson ?source_plan ir |> Midnight_ir.pp_json

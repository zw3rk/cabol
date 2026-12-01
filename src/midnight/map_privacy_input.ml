type contract = {
  privacy : Privacy_input.contract;
  map : Map_input.contract;
}

type diagnostic = {
  code : string;
  message : string;
  span : Privacy_input.span;
}

type checked = Checked of {
  source : contract;
  checked_map : Map_input.checked;
  protected_entries : string list;
}

let contract (Checked value) = value.source
let protected_map_entry_names (Checked value) = value.protected_entries
let checked_map (Checked value) = value.checked_map

let same_span (a : Map_input.span) (b : Privacy_input.span) =
  a.filename = b.filename && a.line_start = b.line_start
  && a.col_start = b.col_start && a.line_end = b.line_end
  && a.col_end = b.col_end

let same_id (a : Map_input.declaration_id) (b : Map_input.declaration_id) =
  a.frontend = b.frontend && a.ordinal = b.ordinal

let check contract =
  let privacy = contract.privacy and map = contract.map in
  let errors = ref [] in
  let fail span code message = errors := { code; message; span } :: !errors in
  let fail_map (d : Map_input.diagnostic) =
    fail
      ({ Privacy_input.filename = d.span.filename;
         line_start = d.span.line_start; col_start = d.span.col_start;
         line_end = d.span.line_end; col_end = d.span.col_end } : Privacy_input.span)
      d.code d.message
  in
  let map_checked =
    match Map_input.check map with
    | Ok checked -> Some checked
    | Error diagnostics ->
        List.iter fail_map diagnostics;
        None
  in
  if privacy.target <> Privacy_input.Midnight_zkir_v1 then
    fail privacy.span "MIDNIGHT-TARGET" "Map privacy composition requires MIDNIGHT-ZKIR-V1";
  if privacy.frontend <> map.frontend || privacy.name <> map.name then
    fail privacy.span "MIDNIGHT-COMPOSITION-CONTRACT"
      "Privacy and map inputs must come from the same frontend contract";
  if privacy.entries = [] then
    fail privacy.span "MIDNIGHT-COMPOSITION-ENTRY" "At least one guarded map entry is required";

  let find_privacy id =
    List.find_opt (fun (d : Privacy_input.declaration) -> d.id = id) privacy.declarations
  in
  let find_map id =
    List.find_opt (fun (d : Map_input.declaration) -> d.id = id) map.declarations
  in
  let unique_names declarations =
    let names = List.map (fun (d : Privacy_input.declaration) ->
      Privacy_input.compact_name d.name) declarations in
    List.length names = List.length (List.sort_uniq String.compare names)
  in
  if List.exists (fun (d : Privacy_input.declaration) ->
       d.storage = Privacy_input.Public_ledger) privacy.declarations then
    fail privacy.span "MIDNIGHT-COMPOSITION-LEDGER"
      "The private prelude must not declare or write a scalar ledger cell";
  if not (unique_names privacy.declarations) then
    fail privacy.span "MIDNIGHT-COMPOSITION-NAME"
      "Privacy declarations must have distinct native names";

  let domain_decls = List.filter (fun (d : Privacy_input.declaration) ->
    match d.value_type, d.storage, d.initial_value with
    | Privacy_input.Bytes { width = 10; policy = Privacy_input.Exact },
      Privacy_input.Local, Privacy_input.Bytes_lit "bboard:pk:" -> true
    | _ -> false) privacy.declarations in
  if List.length domain_decls <> 1 then
    fail privacy.span "MIDNIGHT-COMPOSITION-DOMAIN"
      "The guard requires the fixed Bytes<10> domain separator bboard:pk:";
  let private_bytes_decls = List.filter (fun (d : Privacy_input.declaration) ->
    d.value_type = Privacy_input.Bytes { width = 32; policy = Privacy_input.Exact }
    && (d.storage = Privacy_input.Witness && d.initial_value = Privacy_input.Absent
        || d.storage = Privacy_input.Local && d.initial_value = Privacy_input.Absent))
      privacy.declarations in
  if List.length private_bytes_decls <> 2 then
    fail privacy.span "MIDNIGHT-COMPOSITION-HASH"
      "The guard requires one private Bytes<32> witness and one derived-hash local";
  let key_decls = List.filter (fun (d : Privacy_input.declaration) ->
    d.storage = Privacy_input.Public_argument
    && d.value_type = Privacy_input.Bytes { width = 32; policy = Privacy_input.Exact }
    && d.initial_value = Privacy_input.Absent) privacy.declarations in
  if List.length key_decls <> 1 then
    fail privacy.span "MIDNIGHT-COMPOSITION-KEY"
      "The guard requires one public Bytes<32> key argument";
  let allowed_ids =
    List.map (fun (d : Privacy_input.declaration) -> d.id)
      (domain_decls @ private_bytes_decls @ key_decls)
  in
  if List.length allowed_ids <> List.length privacy.declarations then
    fail privacy.span "MIDNIGHT-COMPOSITION-DECLARATION"
      "The private map prelude admits only its key, fixed domain, witness and derived hash";

  let is_field_ledger =
    map.additional_maps = []
    && (match List.find_opt (fun (d : Map_input.declaration) -> d.id = map.map)
          map.declarations with
        | Some d -> d.value_type = Map_input.Map_bytes32_field
        | None -> false)
  in
  let protected = ref [] in
  List.iter (fun (entry : Privacy_input.entry) ->
    let entry_span = entry.span in
    let has_reject = function
      | [ Privacy_input.Reject _ ] -> true
      | _ -> false
    in
    match (entry.arguments, domain_decls, private_bytes_decls,
           entry.effects) with
    | [ key_id ], [ domain ], [ _; _ ],
      [ Privacy_input.Fetch_witness fetch;
        Privacy_input.Assign_local assign;
        Privacy_input.If guard ] ->
        let good_key = match find_privacy key_id with
          | Some key -> key.storage = Privacy_input.Public_argument
              && key.value_type = Privacy_input.Bytes { width = 32; policy = Privacy_input.Exact }
          | None -> false in
        let witness = find_privacy fetch.target in
        let derived = find_privacy assign.target in
        if not good_key || entry.result_type <> Privacy_input.Unit then
          fail entry_span "MIDNIGHT-COMPOSITION-ENTRY"
            "Guard entry must take one public Bytes<32> key and return unit before composition";
        if not (Privacy_input.enrolled_callbacks
              |> List.exists (fun id -> String.uppercase_ascii id = String.uppercase_ascii fetch.callback))
           || (match witness with
               | Some d -> d.storage <> Privacy_input.Witness
                   || d.value_type <> Privacy_input.Bytes { width = 32; policy = Privacy_input.Exact }
                   || d.initial_value <> Privacy_input.Absent
               | None -> true) then
          fail fetch.span "MIDNIGHT-COMPOSITION-CALLBACK"
            "Guard must fetch the enrolled zero-argument GET-LOCAL-WITNESS into its private witness";
        let valid_hash = (match derived with
          | Some d -> d.id <> fetch.target
              && (d.storage = Privacy_input.Local || d.storage = Privacy_input.Witness)
              && d.value_type = Privacy_input.Bytes { width = 32; policy = Privacy_input.Exact }
          | None -> false) && match assign.value with
          | Privacy_input.Hash { args = [ Privacy_input.Reference (domain_id, _);
                                         Privacy_input.Reference (witness_id, _) ]; _ } ->
              domain_id = domain.id && witness_id = fetch.target
          | _ -> false in
        if not valid_hash then
          fail assign.span "MIDNIGHT-COMPOSITION-HASH"
            "Derived key must be persistent_hash(fixed domain, fetched witness)";
        let derived_id = assign.target in
        let valid_guard = match guard.condition, has_reject guard.then_body with
          | Privacy_input.Not (Privacy_input.Equal
                (Privacy_input.Reference (guard_derived_id, _),
                 Privacy_input.Reference (key_ref, _), _), _), true ->
              guard_derived_id = derived_id && key_ref = key_id && guard.else_body = []
          | _ -> false in
        if not valid_guard then
          fail guard.span "MIDNIGHT-COMPOSITION-GUARD"
            "The derived key must be compared with the public key before map access, rejecting only on mismatch";
        (match map_checked with
        | None -> ()
        | Some _ ->
            match List.find_opt (fun (e : Map_input.entry) ->
              Midnight_ir.compact_name_of_identifier e.name
              = Privacy_input.compact_name entry.name) map.entries with
            | None -> fail entry_span "MIDNIGHT-COMPOSITION-MAP-ENTRY"
                "Every privacy guard must pair with a same-named checked map entry"
            | Some map_entry ->
                let check_key_binding map_key_id map_key_ref return_key_ref message =
                  match find_map map_key_id, find_privacy key_id with
                  | Some map_key, Some privacy_key ->
                      if map_key.value_type <> Map_input.Bytes32
                         || map_key.name <> privacy_key.name
                         || not (same_span map_key.span privacy_key.span)
                         || not (same_id map_key_id map_key_ref)
                         || not (same_id map_key_id return_key_ref)
                      then fail entry_span "MIDNIGHT-COMPOSITION-KEY-BINDING" message
                  | _ -> fail entry_span "MIDNIGHT-COMPOSITION-KEY-BINDING"
                      "Guard key must resolve to the map entry public key"
                in
                let map_return_key = function
                  | Map_input.Return_uint64 { value = Map_input.Map_read {
                      key = Map_input.Reference (return_key, _); _ }; _ } -> Some return_key
                  | _ -> None
                in
                let map_return_field_key = function
                  | Map_input.Return_field { value = Map_input.Map_read {
                      key = Map_input.Reference (return_key, _); _ }; _ } -> Some return_key
                  | _ -> None
                in
                let check_privacy_key_identity map_key_id =
                  match find_map map_key_id, find_privacy key_id with
                  | Some map_key, Some privacy_key ->
                      if map_key.value_type <> Map_input.Bytes32
                         || map_key.name <> privacy_key.name
                         || not (same_span map_key.span privacy_key.span) then
                        fail entry_span "MIDNIGHT-COMPOSITION-KEY-BINDING"
                          "Hash guard and transfer must share the same source key declaration"
                  | _ -> fail entry_span "MIDNIGHT-COMPOSITION-KEY-BINDING"
                      "Guard key must resolve to the transfer public key"
                in
                (match map_entry.arguments, map_entry.effects with
                | [ map_key_id; _ ],
                  [ Map_input.Insert_disclosed { key = Map_input.Reference (ins_key, _); _ } ]
                    when is_field_ledger ->
                    check_privacy_key_identity map_key_id;
                    if not (same_id map_key_id ins_key) then
                      fail entry_span "MIDNIGHT-COMPOSITION-KEY-BINDING"
                        "Hash guard and map insert must share the same source key declaration"
                | [ map_key_id; _ ],
                  [ Map_input.Insert_disclosed { key = Map_input.Reference (ins_key, _); _ };
                    Map_input.Exit_circuit _ ] when is_field_ledger ->
                    check_privacy_key_identity map_key_id;
                    if not (same_id map_key_id ins_key) then
                      fail entry_span "MIDNIGHT-COMPOSITION-KEY-BINDING"
                        "Hash guard and map insert must share the same source key declaration"
                | [ map_key_id; _ ],
                  [ Map_input.Insert_disclosed { key = Map_input.Reference (ins_key, _); _ };
                    returned ] when is_field_ledger ->
                    (match map_return_field_key returned with
                    | Some return_key -> check_key_binding map_key_id ins_key return_key
                        "Hash guard, map insert and result read must share the same source key declaration"
                    | None -> fail entry_span "MIDNIGHT-COMPOSITION-MAP-ENTRY"
                        "A guarded insert must return a same-key map read")
                | [ map_key_id ],
                  [ Map_input.Return_field { value = Map_input.Map_read {
                      key = Map_input.Reference (ret_key, _); _ }; _ } ] when is_field_ledger ->
                    check_privacy_key_identity map_key_id;
                    if not (same_id map_key_id ret_key) then
                      fail entry_span "MIDNIGHT-COMPOSITION-KEY-BINDING"
                        "Hash guard and map read must share the same source key declaration"
                | map_key_id :: _,
                  [ Map_input.Adjust_disclosed { key = Map_input.Reference (adjust_key, _); _ };
                    returned ] ->
                    (match map_return_key returned with
                    | Some return_key -> check_key_binding map_key_id adjust_key return_key
                        "Hash guard, map adjustment and result read must share the same source key declaration"
                    | None -> fail entry_span "MIDNIGHT-COMPOSITION-MAP-ENTRY"
                        "A guarded adjustment must return a same-key map read")
                | source_key_id :: _,
                  [ Map_input.Transfer_disclosed {
                      source_key = Map_input.Reference (source_key, _);
                      target_key = Map_input.Reference (target_key, _); _ };
                    returned ] ->
                    (match map_return_key returned with
                    | Some return_key ->
                        check_privacy_key_identity source_key_id;
                        if not (same_id source_key_id source_key)
                           || not (same_id target_key return_key) then
                          fail entry_span "MIDNIGHT-COMPOSITION-KEY-BINDING"
                            "Hash guard must bind the source key and preserve the checked target result"
                    | None -> fail entry_span "MIDNIGHT-COMPOSITION-MAP-ENTRY"
                        "A guarded transfer must return its checked target map read")
                | map_key_id :: _,
                  [ Map_input.Cross_cell_transfer_disclosed { key = Map_input.Reference (transfer_key, _); _ };
                    returned ] ->
                    (match map_return_key returned with
                    | Some return_key ->
                        check_privacy_key_identity map_key_id;
                        if not (same_id map_key_id transfer_key)
                           || not (same_id map_key_id return_key) then
                          fail entry_span "MIDNIGHT-COMPOSITION-KEY-BINDING"
                            "Hash guard must bind the shared key and preserve the checked target-cell result"
                    | None -> fail entry_span "MIDNIGHT-COMPOSITION-MAP-ENTRY"
                        "A guarded cross-cell transfer must return its checked target-cell read")
                | _ -> fail entry_span "MIDNIGHT-COMPOSITION-MAP-ENTRY"
                    "A guarded entry must pair with one checked map adjustment or atomic transfer and its typed result read");
                protected := Midnight_ir.compact_name_of_identifier map_entry.name :: !protected)
    | _ ->
        fail entry_span "MIDNIGHT-COMPOSITION-PRELUDE"
          "Guarded map entry must be witness fetch, fixed-domain hash, then reject-on-key-mismatch"
  ) privacy.entries;
  (match map_checked with
  | Some _ -> ()
  | None -> ());
  match List.rev !errors, map_checked with
  | [], Some checked_map ->
      Ok (Checked { source = contract; checked_map;
                    protected_entries = List.rev !protected })
  | diagnostics, _ -> Error diagnostics

let provenance (Checked value) =
  let privacy = value.source.privacy in
  let span (s : Privacy_input.span) =
    `Assoc [ "file", `String s.filename; "lineStart", `Int s.line_start;
             "columnStart", `Int s.col_start; "lineEnd", `Int s.line_end;
             "columnEnd", `Int s.col_end ] in
  let id (i : Privacy_input.declaration_id) =
    `Assoc [ "frontend", `String i.frontend; "ordinal", `Int i.ordinal ] in
  `Assoc [
    "format", `String "cabol-midnight-map-privacy-input-v1";
    "privacyFrontend", `String privacy.frontend;
    "contract", `String privacy.name;
    "protectedMapEntries", `List (List.map (fun name -> `String name) value.protected_entries);
    "privacyDeclarations", `List (List.map (fun (d : Privacy_input.declaration) ->
      `Assoc [ "id", id d.id; "name", `String d.name; "span", span d.span ]) privacy.declarations);
    "privacyEntries", `List (List.map (fun (e : Privacy_input.entry) ->
      `Assoc [ "id", id e.id; "name", `String e.name; "span", span e.span;
               "arguments", `List (List.map id e.arguments) ]) privacy.entries);
    "map", Map_input.provenance value.checked_map;
  ]

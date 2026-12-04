type declaration_id = { frontend : string; ordinal : int }
type span = { filename : string; line_start : int; col_start : int; line_end : int; col_end : int }
type value_type =
  | Bytes32
  | Uint64
  | Field
  | Map_bytes32_uint64
  | Map_bytes32_field
  | Unit
type target = Midnight_zkir_v1 | Unsupported_target of string
type storage = Public_ledger | Public_argument
type initial_value = Empty_map | No_initial_value
type source_metadata = { group_path : string list; picture : string option; usage : string option }
type declaration = { id : declaration_id; name : string; value_type : value_type; storage : storage; initial_value : initial_value; source_metadata : source_metadata option; span : span }
type expression = Reference of declaration_id * span | Uint64_literal of string * span | Map_read of { map : declaration_id; key : expression; span : span }
type adjustment = Credit | Debit
type rejection = { code : string; message : string; span : span }
type statement =
  | Insert_disclosed of { map : declaration_id; key : expression; value : expression; span : span }
  | Adjust_disclosed of { map : declaration_id; key : expression; amount : expression; operation : adjustment; span : span }
  | Transfer_disclosed of { map : declaration_id; source_key : expression; target_key : expression; amount : expression; same_key_rejection : rejection; span : span }
  | Cross_cell_transfer_disclosed of { source_map : declaration_id; target_map : declaration_id; key : expression; amount : expression; span : span }
  | Return_uint64 of { value : expression; span : span }
  | Return_field of { value : expression; span : span }
  | Exit_circuit of { span : span }
type entry = { id : declaration_id; name : string; arguments : declaration_id list; effects : statement list; result_type : value_type; span : span }
type contract = { frontend : string; name : string; target : target; map : declaration_id; additional_maps : declaration_id list; declarations : declaration list; entries : entry list; span : span }
type diagnostic = { code : string; message : string; span : span }
type checked = Checked of contract

let map_type_format_id = "cabol-midnight-map-input-v1"
let contract (Checked c) = c
let compact_name = Midnight_ir.compact_name_of_identifier

let check c =
  let errors = ref [] in
  let fail span code message = errors := { code; message; span } :: !errors in
  let valid_span s =
    s.filename <> "" && s.line_start >= 1 && s.line_end >= s.line_start
    && s.col_start >= 0 && s.col_end >= 0
    && (s.line_start < s.line_end || s.col_start <= s.col_end)
  in
  let check_span s =
    if not (valid_span s) then
      fail s "MIDNIGHT-SPAN" "Source span must identify an original file and ordered line/column range"
  in
  let check_id s (i : declaration_id) =
    check_span s;
    if i.frontend <> c.frontend || i.ordinal < 0 then
      fail s "MIDNIGHT-DECLARATION-ID" "Declaration ID must belong to this frontend and have a non-negative ordinal"
  in
  let check_name s n =
    check_span s;
    let first = function 'A'..'Z' | 'a'..'z' | '_' -> true | _ -> false in
    let rest = function 'A'..'Z' | 'a'..'z' | '0'..'9' | '_' | '-' -> true | _ -> false in
    if n = "" || not (first n.[0] && String.for_all rest n) then
      fail s "MIDNIGHT-NAME" "Names must use letters, digits, underscore or hyphen and start with a letter or underscore"
  in
  check_span c.span;
  if c.frontend = "" then fail c.span "MIDNIGHT-FRONTEND" "Frontend identity is required";
  check_name c.span c.name;
  (match c.target with Midnight_zkir_v1 -> () | Unsupported_target _ ->
    fail c.span "MIDNIGHT-TARGET" "This boundary requires MIDNIGHT-ZKIR-V1");
  let ids =
    List.map (fun (d : declaration) -> check_id d.span d.id; check_name d.span d.name; d.id) c.declarations
    @ List.map (fun (e : entry) -> check_id e.span e.id; check_name e.span e.name; e.id) c.entries
  in
  if List.length (List.sort_uniq compare ids) <> List.length ids then
    fail c.span "MIDNIGHT-DECLARATION-ID" "Declaration and entry IDs must be unique";
  let map_ids = c.map :: c.additional_maps in
  let ledger_decls = List.filter (fun (d : declaration) -> d.storage = Public_ledger) c.declarations in
  let primary_type =
    match List.find_opt (fun (d : declaration) -> d.id = c.map) c.declarations with
    | Some d -> Some d.value_type
    | None -> None
  in
  let is_field_ledger = primary_type = Some Map_bytes32_field in
  if is_field_ledger then begin
    if c.additional_maps <> [] then
      fail c.span "MAP-INPUT-LEDGER-COUNT" "A Map<Bytes<32>, Field> contract admits exactly one ledger cell and no additional maps"
    else begin
      match ledger_decls with
      | [d] when map_ids = [d.id] && d.value_type = Map_bytes32_field && d.initial_value = Empty_map -> ()
      | _ -> fail c.span "MAP-INPUT-LEDGER-TYPE" "The ledger cell is Map<Bytes<32>, Field> starting from the empty map"
    end
  end else begin
    match ledger_decls with
    | [d] when map_ids = [d.id] && d.value_type = Map_bytes32_uint64 && d.initial_value = Empty_map -> ()
    | [first; second] when map_ids = [first.id; second.id]
        && List.for_all (fun (d : declaration) -> d.value_type = Map_bytes32_uint64 && d.initial_value = Empty_map) [first; second] -> ()
    | _ -> fail c.span "MIDNIGHT-MAP" "One map cell is required, or exactly two ordered empty public Map<Bytes<32>, Uint<64>> cells for cross-cell transfer"
  end;
  let source_metadata_valid value_type = function
    | None -> true
    | Some metadata ->
      metadata.group_path = [] &&
      (match value_type, metadata.picture, metadata.usage with
      | Map_bytes32_uint64, None, None -> true
      | Map_bytes32_field, None, None -> true
      | Bytes32, Some "X(32)", Some "OCTET-VECTOR" -> true
      | Uint64, Some picture, None ->
          String.length picture > 0 && String.length picture <= 20
          && String.for_all (fun ch -> ch = '9') picture
      | Field, None, Some "DATA" -> true
      | _ -> false)
  in
  List.iter (fun (d : declaration) ->
    check_span d.span;
    if is_field_ledger then
      (match d.storage, d.initial_value, List.mem d.id map_ids, d.value_type with
      | Public_ledger, Empty_map, true, Map_bytes32_field
        when source_metadata_valid d.value_type d.source_metadata -> ()
      | Public_argument, No_initial_value, false, Bytes32
        when source_metadata_valid d.value_type d.source_metadata -> ()
      | Public_argument, No_initial_value, false, Field
        when source_metadata_valid d.value_type d.source_metadata -> ()
      | _ -> fail d.span "MIDNIGHT-DECLARATION" "Only the empty public Map<Bytes<32>, Field> and Bytes<32>/Field public arguments with compatible source metadata are admitted")
    else
      (match d.storage, d.initial_value, List.mem d.id map_ids, d.value_type with
      | Public_ledger, Empty_map, true, Map_bytes32_uint64
        when source_metadata_valid d.value_type d.source_metadata -> ()
      | Public_argument, No_initial_value, false, Bytes32
        when source_metadata_valid d.value_type d.source_metadata -> ()
      | Public_argument, No_initial_value, false, Uint64
        when source_metadata_valid d.value_type d.source_metadata -> ()
      | _ -> fail d.span "MIDNIGHT-DECLARATION" "Only the empty public map and Bytes<32>/Uint<64> public arguments with compatible source metadata are admitted")) c.declarations;
  (* Public arguments are entry scoped. Reusing a source spelling in a second
     entry is safe because lowering gives each declaration an ID-based name. *)
  let declaration_names = List.filter_map (fun (d : declaration) ->
    if d.storage = Public_ledger then Some (compact_name d.name) else None) c.declarations in
  if List.length (List.sort_uniq String.compare declaration_names) <> List.length declaration_names then
    fail c.span "MIDNIGHT-NAME-COLLISION" "Public ledger names must be unique";
  if List.exists (fun (d : declaration) -> d.storage = Public_argument
      && List.mem (compact_name d.name) declaration_names) c.declarations then
    fail c.span "MIDNIGHT-NAME-COLLISION" "Public argument names cannot shadow the ledger map";
  let entry_names = List.map (fun (e : entry) -> compact_name e.name) c.entries in
  if List.length (List.sort_uniq String.compare entry_names) <> List.length entry_names then
    fail c.span "MIDNIGHT-ENTRY-NAME" "Entry native names must be unique";
  if List.length (List.sort_uniq String.compare (List.map (fun (e : entry) -> String.uppercase_ascii e.name) c.entries)) <> List.length c.entries then
    fail c.span "MIDNIGHT-ENTRY-NAME" "Entry names must be unique without regard to case";
  let find i = List.find_opt (fun (d : declaration) -> d.id = i) c.declarations in
  let public_args = List.filter (fun (d : declaration) -> d.storage = Public_argument) c.declarations in
  let used_args = List.concat_map (fun (e : entry) -> e.arguments) c.entries in
  if List.exists (fun (d : declaration) -> not (List.mem d.id used_args)) public_args then
    fail c.span "MIDNIGHT-ARGUMENT" "Every public input must belong to an admitted map entry";
  let rec check_expr expected = function
    | Reference (i, s) ->
        check_id s i;
        (match find i with
        | Some d when d.storage = Public_argument && d.value_type = expected -> ()
        | _ -> fail s "MIDNIGHT-REFERENCE" "Reference must name a public argument with the required type")
    | Uint64_literal (n, s) ->
        check_span s;
        let len = String.length n in
        let canonical = len > 0 && (len = 1 || n.[0] <> '0')
          && String.for_all (fun ch -> ch >= '0' && ch <= '9') n
          && (len < 20 || (len = 20 && String.compare n "18446744073709551615" <= 0)) in
        if expected <> Uint64 || not canonical then
          fail s "MIDNIGHT-UINT64" "Expected a canonical unsigned Uint<64> decimal literal"
    | Map_read { map; key; span = s } ->
        check_span s;
        check_id s map;
        if not (List.mem map map_ids) then fail s "MIDNIGHT-MAP-READ" "Read must use a declared map cell";
        check_expr Bytes32 key;
        if is_field_ledger then (
          match find map with
          | Some d when d.value_type = Map_bytes32_field && expected = Field -> ()
          | _ -> fail s "MIDNIGHT-TYPE" "Map reads return the ledger value type")
        else if expected <> Uint64 then fail s "MIDNIGHT-TYPE" "Map reads return Uint<64>"
  in
  let key_ref = function Reference (i, _) -> Some i | _ -> None in
  let rec argument_names_unique = function
    | [] -> true
    | id :: rest ->
        (match find id with
         | None -> argument_names_unique rest
         | Some declaration ->
             let name = compact_name declaration.name in
             not (List.exists (fun other ->
               match find other with
               | Some other_decl -> compact_name other_decl.name = name
               | None -> false) rest)
             && argument_names_unique rest)
  in
  if c.entries = [] then fail c.span "MIDNIGHT-ENTRY" "At least one map entry is required";
  if is_field_ledger then
    List.iter (fun (e : entry) ->
      check_span e.span;
      List.iter (fun i -> check_id e.span i;
        match find i with Some d when d.storage = Public_argument -> ()
        | _ -> fail e.span "MIDNIGHT-ARGUMENT" "Entry arguments must be public inputs") e.arguments;
      if not (argument_names_unique e.arguments) then
        fail e.span "MIDNIGHT-ARGUMENT-NAME" "Entry arguments must have distinct normalized source names";
      if e.result_type = Unit then begin
        let check_field_insert map key value insert_span =
          check_span insert_span;
          check_id insert_span map;
          if map <> c.map then
            fail insert_span "MAP-INPUT-LEDGER-TYPE" "Standalone disclosed insert must target the declared Map<Bytes<32>, Field> cell";
          check_expr Bytes32 key;
          check_expr Field value;
          (match key_ref key, key_ref value with
          | Some key_id, Some value_id when key_id <> value_id ->
              (match find key_id, find value_id with
              | Some kd, Some vd when kd.value_type = Bytes32 && vd.value_type = Field -> ()
              | _ -> fail insert_span "MIDNIGHT-REFERENCE" "Insert key must be Bytes<32> and value must be Field");
              let sorted_args = List.sort compare e.arguments in
              let sorted_expected = List.sort compare [key_id; value_id] in
              if sorted_args <> sorted_expected || List.length e.arguments <> 2 then
                fail insert_span "MIDNIGHT-ARGUMENT" "Field insert entry takes exactly its Bytes<32> key and Field value in either order"
          | _ -> fail insert_span "MIDNIGHT-ARGUMENT" "Field insert entry takes exactly its Bytes<32> key and Field value in either order")
        in
        match e.effects with
        | [Insert_disclosed { map; key; value; span = insert_span }] ->
            check_field_insert map key value insert_span
        | [Insert_disclosed { map; key; value; span = insert_span };
           Exit_circuit { span = exit_span }] ->
            check_span exit_span;
            check_field_insert map key value insert_span
        | _ -> fail e.span "MIDNIGHT-OPERATIONS" "Only a standalone disclosed Field insert is admitted on Map<Bytes<32>, Field>"
      end else if e.result_type = Field then begin
        match e.effects with
        | [Return_field { value = Map_read { map; key; span = read_span }; span = return_span }] ->
          check_span return_span;
          check_span read_span;
          if map <> c.map then
            fail return_span "MAP-INPUT-LEDGER-TYPE" "Field read must target the declared Map<Bytes<32>, Field> cell";
          check_expr Field (Map_read { map; key; span = read_span });
          (match key_ref key with Some k when e.arguments = [k] -> ()
          | _ -> fail return_span "MIDNIGHT-ARGUMENT" "Field read entry accepts exactly its public key argument")
        | [Insert_disclosed { map; key; value; span = insert_span };
           Return_field { value = Map_read { map = read_map; key = read_key; span = read_span }; span = return_span }] ->
          check_span insert_span;
          check_span read_span;
          check_span return_span;
          check_id insert_span map;
          check_id insert_span read_map;
          if map <> c.map || read_map <> c.map then
            fail insert_span "MAP-INPUT-LEDGER-TYPE" "Field insert and read must target the declared Map<Bytes<32>, Field> cell";
          check_expr Bytes32 key;
          check_expr Field value;
          (match key_ref key, key_ref read_key, key_ref value with
          | Some inserted_key, Some returned_key, Some value_id
            when inserted_key = returned_key && e.arguments = [inserted_key; value_id] ->
              (match find value_id with Some d when d.value_type = Field -> ()
              | _ -> fail insert_span "MIDNIGHT-MAP-VALUE" "Inserted Field value must be a public Field argument")
          | _ -> fail insert_span "MIDNIGHT-MAP-KEY" "Field insert and read entry arguments must be its public key and Field value");
          check_expr Bytes32 read_key
        | _ -> fail e.span "MIDNIGHT-OPERATIONS" "Only a Field map read, disclosed insert/read, or standalone disclosed insert is admitted on Map<Bytes<32>, Field>"
      end else fail e.span "MIDNIGHT-RESULT" "Map<Bytes<32>, Field> entries return Unit or Field") c.entries
  else
  List.iter (fun (e : entry) ->
    check_span e.span;
    List.iter (fun i -> check_id e.span i;
      match find i with Some d when d.storage = Public_argument -> ()
      | _ -> fail e.span "MIDNIGHT-ARGUMENT" "Entry arguments must be public inputs") e.arguments;
    if not (argument_names_unique e.arguments) then
      fail e.span "MIDNIGHT-ARGUMENT-NAME" "Entry arguments must have distinct normalized source names";
    if e.result_type = Unit then begin
      if List.length map_ids <> 1 then
        fail e.span "MIDNIGHT-RESULT" "Map entries return Uint<64>";
      let check_standalone_insert map key value insert_span =
        check_span insert_span;
        check_id insert_span map;
        if map <> c.map then
          fail insert_span "MAP-INPUT-LEDGER-TYPE" "Standalone disclosed insert must target the declared Map<Bytes<32>, Uint<64>> cell";
        check_expr Bytes32 key;
        check_expr Uint64 value;
        (match key_ref key, key_ref value with
        | Some key_id, Some value_id when key_id <> value_id ->
            (match find key_id, find value_id with
            | Some kd, Some vd when kd.value_type = Bytes32 && vd.value_type = Uint64 -> ()
            | _ -> fail insert_span "MIDNIGHT-REFERENCE" "Insert key must be Bytes<32> and value must be Uint<64>");
            let sorted_args = List.sort compare e.arguments in
            let sorted_expected = List.sort compare [key_id; value_id] in
            if sorted_args <> sorted_expected || List.length e.arguments <> 2 then
              fail insert_span "MIDNIGHT-ARGUMENT" "Standalone insert entry takes exactly its Bytes<32> key and Uint<64> value in either order"
        | _ -> fail insert_span "MIDNIGHT-ARGUMENT" "Standalone insert entry takes exactly its Bytes<32> key and Uint<64> value in either order")
      in
      match e.effects with
      | [Insert_disclosed { map; key; value; span = insert_span }] ->
          check_standalone_insert map key value insert_span
      | [Insert_disclosed { map; key; value; span = insert_span };
         Exit_circuit { span = exit_span }] ->
          check_span exit_span;
          check_standalone_insert map key value insert_span
      | _ -> fail e.span "MIDNIGHT-OPERATIONS" "Only a standalone disclosed insert is admitted on Map<Bytes<32>, Uint<64>>"
    end else begin
      if e.result_type <> Uint64 then fail e.span "MIDNIGHT-RESULT" "Map entries return Uint<64>";
      match e.effects with
      | [Return_uint64 { value = Map_read { map; key; span = read_span }; span = return_span }] ->
        check_span return_span;
        check_span read_span;
        if not (List.mem map map_ids) then fail return_span "MIDNIGHT-MAP-READ" "Read must use a declared map cell";
        check_expr Uint64 (Map_read { map; key; span = read_span });
        (match key_ref key with Some k when e.arguments = [k] -> ()
        | _ -> fail return_span "MIDNIGHT-ARGUMENT" "Read entry accepts exactly its public key argument")
    | [Insert_disclosed { map; key; value; span = insert_span };
       Return_uint64 { value = Map_read { map = read_map; key = read_key; span = read_span }; span = return_span }] ->
        check_span insert_span;
        check_span read_span;
        check_span return_span;
        check_id insert_span map;
        check_id insert_span read_map;
        if not (List.mem map map_ids && List.mem read_map map_ids) then
          fail insert_span "MIDNIGHT-MAP-WRITE" "Insert and read must target declared map cells";
        check_expr Bytes32 key;
        check_expr Uint64 value;
        (match key_ref key, key_ref read_key, key_ref value with
        | Some inserted_key, Some returned_key, Some value_id
          when inserted_key = returned_key && e.arguments = [inserted_key; value_id] ->
            (match find value_id with Some d when d.value_type = Uint64 -> ()
            | _ -> fail insert_span "MIDNIGHT-MAP-VALUE" "Inserted value must be a public Uint<64> argument")
        | _ -> fail insert_span "MIDNIGHT-MAP-KEY" "Insert and read entry arguments must be its public key and Uint<64> value");
        check_expr Bytes32 read_key
    | [Adjust_disclosed { map; key; amount; operation = _; span = adjust_span };
       Return_uint64 { value = Map_read { map = read_map; key = read_key; span = read_span }; span = return_span }] ->
        check_span adjust_span;
        check_span read_span;
        check_span return_span;
        check_id adjust_span map;
        check_id read_span read_map;
        if map <> c.map || read_map <> c.map then
          fail adjust_span "MIDNIGHT-MAP-WRITE" "Adjustment and result read must target the declared map";
        check_expr Bytes32 key;
        check_expr Bytes32 read_key;
        check_expr Uint64 amount;
        let amount_args = match amount with
          | Reference (amount_id, _) -> Some [amount_id]
          | Uint64_literal _ -> Some []
          | Map_read _ -> None
        in
        (match key_ref key, key_ref read_key, amount_args with
        | Some updated_key, Some returned_key, Some amount_args
          when updated_key = returned_key && e.arguments = updated_key :: amount_args -> ()
        | _ -> fail adjust_span "MIDNIGHT-MAP-AMOUNT"
            "Adjustment requires its public key and a public Uint<64> amount or canonical literal, followed by a same-key result read")
    | [Transfer_disclosed { map; source_key; target_key; amount;
          same_key_rejection; span = transfer_span };
       Return_uint64 { value = Map_read { map = read_map; key = read_key; span = read_span }; span = return_span }] ->
        check_span transfer_span;
        check_span same_key_rejection.span;
        check_span read_span;
        check_span return_span;
        check_id transfer_span map;
        check_id read_span read_map;
        if map <> c.map || read_map <> c.map then
          fail transfer_span "MIDNIGHT-MAP-WRITE" "Transfer reads and writes must target the declared map";
        if same_key_rejection.code = "" || same_key_rejection.message = "" then
          fail same_key_rejection.span "MIDNIGHT-TRANSFER-GUARD"
            "A map transfer requires a source-located rejection for equal keys";
        check_expr Bytes32 source_key;
        check_expr Bytes32 target_key;
        check_expr Uint64 amount;
        check_expr Bytes32 read_key;
        let amount_args = match amount with
          | Reference (amount_id, _) -> Some [amount_id]
          | Uint64_literal _ -> Some []
          | Map_read _ -> None in
        (match key_ref source_key, key_ref target_key, key_ref read_key, amount_args with
        | Some source_id, Some target_id, Some returned_id, Some amount_args
          when source_id <> target_id && target_id = returned_id
               && e.arguments = [source_id; target_id] @ amount_args -> ()
        | _ -> fail transfer_span "MIDNIGHT-MAP-TRANSFER"
            "Transfer requires distinct public source and target keys, its public Uint<64> amount, and a same-target result read")
    | [Cross_cell_transfer_disclosed { source_map; target_map; key; amount; span = transfer_span };
       Return_uint64 { value = Map_read { map = read_map; key = read_key; span = read_span }; span = return_span }]
      when List.length map_ids = 2 ->
        check_span transfer_span;
        check_span read_span;
        check_span return_span;
        check_id transfer_span source_map;
        check_id transfer_span target_map;
        check_id read_span read_map;
        if source_map <> c.map || Some target_map <> List.nth_opt map_ids 1
           || read_map <> target_map then
          fail transfer_span "MIDNIGHT-CROSS-CELL" "Cross-cell transfer must use cell 0 as source and cell 1 as target/result";
        check_expr Bytes32 key;
        check_expr Uint64 amount;
        check_expr Bytes32 read_key;
        let amount_args = match amount with
          | Reference (amount_id, _) -> Some [amount_id]
          | Uint64_literal _ -> Some []
          | Map_read _ -> None in
        (match key_ref key, key_ref read_key, amount_args with
        | Some key_id, Some result_key, Some amount_args
          when key_id = result_key && e.arguments = key_id :: amount_args -> ()
        | _ -> fail transfer_span "MIDNIGHT-CROSS-CELL-ARGUMENTS"
            "Cross-cell transfer requires one shared public key and a public Uint<64> amount or canonical literal")
    | _ -> fail e.span "MIDNIGHT-OPERATIONS" "Only a single map read, disclosed insert/read, or checked adjustment/read is admitted" end) c.entries;
  (if not is_field_ledger && List.length map_ids = 2 then (
    let transfers = List.filter (fun (e : entry) ->
      List.exists (function Cross_cell_transfer_disclosed _ -> true | _ -> false) e.effects) c.entries in
    if List.length transfers <> 1 then
      fail c.span "MIDNIGHT-CROSS-CELL-BUNDLE" "A two-cell map contract must contain exactly one checked cross-cell transfer"));
  match List.rev !errors with [] -> Ok (Checked c) | diagnostics -> Error diagnostics

let native_name (Checked c) wanted =
  let declarations = List.filter (fun (d : declaration) -> d.storage = Public_argument) c.declarations in
  let target = List.find_opt (fun (d : declaration) -> d.id = wanted) declarations in
  match target with
  | None -> invalid_arg "Map_input.native_name: unresolved public declaration ID"
  | Some _ ->
      let ledgers = List.filter (fun (d : declaration) -> d.storage = Public_ledger) c.declarations in
      let reserved = List.map (fun (d : declaration) -> compact_name d.name) c.declarations in
      let assigned = ref (List.map (fun (d : declaration) -> compact_name d.name) ledgers) in
      let allocate (d : declaration) =
        let base = compact_name d.name in
        let duplicates = List.filter (fun (other : declaration) -> compact_name other.name = base) declarations in
        let rec fresh attempt =
          let candidate = base ^ "__p" ^ string_of_int d.id.ordinal
            ^ (if attempt = 0 then "" else "_" ^ string_of_int attempt) in
          if List.mem candidate reserved || List.mem candidate !assigned then fresh (attempt + 1)
          else candidate
        in
        let native = if List.length duplicates = 1 && not (List.mem base !assigned) then base
          else fresh 0 in
        assigned := native :: !assigned;
        d.id, native
      in
      let names = List.map allocate declarations in
      List.assoc wanted names

let provenance (Checked c) =
  let id (i : declaration_id) = `Assoc ["frontend", `String i.frontend; "ordinal", `Int i.ordinal] in
  let span s = `Assoc ["file", `String s.filename; "lineStart", `Int s.line_start;
    "columnStart", `Int s.col_start; "lineEnd", `Int s.line_end; "columnEnd", `Int s.col_end] in
  let typ = function
    | Bytes32 -> `String "Bytes<32>" | Uint64 -> `String "Uint<64>"
    | Field -> `String "Field"
    | Map_bytes32_uint64 -> `String "Map<Bytes<32>, Uint<64>>"
    | Map_bytes32_field -> `String "Map<Bytes<32>, Field>"
    | Unit -> `String "Unit" in
  let rec expr = function
    | Reference (decl, s) -> `Assoc ["kind", `String "reference"; "declaration", id decl; "span", span s]
    | Uint64_literal (_, s) -> `Assoc ["kind", `String "uint64-literal"; "span", span s]
    | Map_read {map; key; span=s} -> `Assoc ["kind", `String "map-read"; "map", id map; "key", expr key; "span", span s] in
  let statement = function
    | Insert_disclosed {map; key; value; span=s} -> `Assoc ["kind", `String "disclosed-insert";
        "map", id map; "key", expr key; "value", expr value; "span", span s]
    | Adjust_disclosed {map; key; amount; operation; span=s} ->
        `Assoc ["kind", `String "disclosed-adjustment";
          "operation", `String (match operation with Credit -> "credit" | Debit -> "debit");
          "map", id map; "key", expr key; "amount", expr amount; "span", span s]
    | Transfer_disclosed {map; source_key; target_key; amount; same_key_rejection; span=s} ->
        `Assoc ["kind", `String "disclosed-transfer";
          "map", id map; "sourceKey", expr source_key; "targetKey", expr target_key;
          "amount", expr amount; "sameKeyRejection", `Assoc [
            "code", `String same_key_rejection.code;
            "message", `String same_key_rejection.message;
            "span", span same_key_rejection.span]; "span", span s]
    | Cross_cell_transfer_disclosed {source_map; target_map; key; amount; span=s} ->
        `Assoc ["kind", `String "cross-cell-disclosed-transfer";
          "sourceMap", id source_map; "targetMap", id target_map;
          "key", expr key; "amount", expr amount; "span", span s]
    | Return_uint64 {value; span=s} -> `Assoc ["kind", `String "return-uint64"; "value", expr value; "span", span s]
    | Return_field {value; span=s} -> `Assoc ["kind", `String "return-field"; "value", expr value; "span", span s]
    | Exit_circuit {span=s} -> `Assoc ["kind", `String "exit-circuit"; "span", span s] in
  `Assoc ["format", `String map_type_format_id; "frontend", `String c.frontend;
    "contract", `String c.name; "target", `String (match c.target with Midnight_zkir_v1 -> "MIDNIGHT-ZKIR-V1" | Unsupported_target t -> t);
    "span", span c.span; "map", id c.map;
    "additionalMaps", `List (List.map id c.additional_maps);
    "declarations", `List (List.map (fun (d : declaration) -> `Assoc ["id", id d.id;
      "name", `String d.name; "type", typ d.value_type;
      "sourceMetadata", (match d.source_metadata with
        | None -> `Null
        | Some metadata -> `Assoc ["groupPath", `List (List.map (fun x -> `String x) metadata.group_path);
            "picture", (match metadata.picture with None -> `Null | Some x -> `String x);
            "usage", (match metadata.usage with None -> `Null | Some x -> `String x)]);
      "span", span d.span]) c.declarations);
    "entries", `List (List.map (fun (e : entry) -> `Assoc ["id", id e.id; "name", `String e.name;
      "span", span e.span; "arguments", `List (List.map id e.arguments);
      "body", `List (List.map statement e.effects)]) c.entries)]

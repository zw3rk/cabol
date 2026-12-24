exception Narrow of string

let env_var = "CABOL_MIDNIGHT_MAP_READS"
let capability_id = "c1-map-bytes32-uint64-v1"
let rmw_capability_id = "c2-map-rmw-bytes32-uint64-v1"
let guarded_rmw_capability_id = "c3-map-guarded-rmw-bytes32-uint64-v1"
let transfer_capability_id = "c4-map-transfer-bytes32-uint64-v1"
let cross_cell_transfer_capability_id = "c5-map-cross-cell-transfer-bytes32-uint64-v1"
let guarded_transfer_capability_id = "c7-map-guarded-transfer-bytes32-uint64-v1"
let guarded_cross_cell_transfer_capability_id = "c8-map-guarded-cross-cell-transfer-bytes32-uint64-v1"
let enrolled_map_compact = "Map<Bytes<32>, Uint<64>>"
let enrolled_map_key = "Bytes<32>"
let enrolled_map_value = "Uint<64>"
let field_capability_id = "c1-map-bytes32-field-v1"
let guarded_field_capability_id = "c3-map-guarded-bytes32-field-v1"
let enrolled_field_map_compact = "Map<Bytes<32>, Field>"
let enrolled_field_key = "Bytes<32>"
let enrolled_field_value = "Field"

let opt_in_enabled () =
  match Sys.getenv_opt env_var with Some "1" -> true | _ -> false

let fail s = raise (Narrow s)
let obj = function `Assoc xs -> xs | _ -> fail "Expected object"
let get k j = match List.assoc_opt k (obj j) with Some x -> x | None -> fail ("Missing " ^ k)
let opt k j = List.assoc_opt k (obj j)
let str = function `String s -> s | _ -> fail "Expected string"
let ss k j = str (get k j)
let num = function `Int n -> n | _ -> fail "Expected integer"
let nn k j = num (get k j)
let list = function `List xs -> xs | _ -> fail "Expected array"
let ls k j = list (get k j)

let assoc_string k j =
  match List.assoc_opt k (obj j) with Some (`String s) -> Some s | _ -> None

let descriptor_table exec =
  let descriptors = ls "descriptors" exec in
  List.map (fun d -> (ss "id" d, ss "compactType" d, d)) descriptors

let find_descriptor table id =
  match List.find_opt (fun (did, _, _) -> did = id) table with
  | Some (_, compact, raw) -> (compact, raw)
  | None -> fail ("Unknown descriptor " ^ id)

let check_descriptors ?(guarded = false) ?(transfer = false) table =
  let compacts = List.map (fun (_, c, _) -> c) table in
  let maps = List.filter (fun c -> c = enrolled_map_compact) compacts in
  if List.length maps <> 1 then fail "Promotion admits exactly one map cell";
  List.iter
    (fun c ->
      if String.length c > 4 && String.sub c 0 4 = "Map<" && c <> enrolled_map_compact
      then fail "Map shape is outside the promoted subset")
    compacts;
  List.iter
    (fun c ->
      if not (List.mem c ([ enrolled_map_key; enrolled_map_value; enrolled_map_compact; "Uint<8>" ]
          @ if guarded then ["Bytes<10>"; "Boolean"]
            else if transfer then ["Boolean"] else []))
      then fail ("Scalar width is outside the promoted subset: " ^ c))
    compacts;
  (* The single map descriptor must reference the exact key/value widths. *)
  (match List.find_opt (fun (_, c, _) -> c = enrolled_map_compact) table with
  | None -> fail "Promotion admits exactly one map cell"
  | Some (mid, _, raw) ->
      let ref_compact role =
        match opt role raw with
        | Some (`Assoc kv) -> (
            match List.assoc_opt "compactType" kv with
            | Some (`String ct) -> ct
            | _ -> fail "Map descriptor is missing its key/value type")
        | _ -> fail "Map descriptor is missing its key/value reference"
      in
      if ref_compact "key" <> enrolled_map_key then fail "Promoted map key width mismatch";
      if ref_compact "value" <> enrolled_map_value then fail "Promoted map value width mismatch";
      mid)

let check_cells ~count ~exec ~map_desc_id =
  let cells = ls "cells" exec in
  if List.length cells <> count then fail "Promotion has the wrong map cell count";
  List.iteri (fun index c ->
    if nn "index" c <> index then fail "Promoted map cell index mismatch";
    if ss "descriptor" c <> map_desc_id then fail "Promoted map cell descriptor mismatch";
    (match get "initial" c with
    | `Assoc [ ("kind", `String "map-initial") ] -> ()
    | _ -> fail "Promoted map cell requires the empty-map constructor initial")) cells;
  let names = List.map (ss "name") cells in
  if List.length (List.sort_uniq String.compare names) <> count then
    fail "Promoted map cells must have distinct names"

let check_abi ?(guarded = false) ?(count = 1) ~abi () =
  let decl =
    match opt "declarationAbi" abi with Some j -> j | None -> fail "Missing declarationAbi"
  in
  let storage = (try ls "storage" decl with Narrow _ -> fail "Missing ledger storage") in
  let ledger = List.filter (fun j -> (try ss "storage" j = "ledger" with Narrow _ -> false)) storage in
  if List.length ledger <> count then fail "Promotion has the wrong ledger cell count";
  List.iter (fun row ->
    if ss "compactType" row <> enrolled_map_compact then
      fail "Promoted ledger cell is not the enrolled map type") ledger;
  let ledger_names = List.map (ss "sourceName") ledger in
  if List.length (List.sort_uniq String.compare ledger_names) <> count then
    fail "Promoted ledger cells must have distinct names";
  let callbacks = (try ls "witnessCallbacks" decl with Narrow _ -> fail "Missing witness callbacks") in
  if guarded then (
    match callbacks with
    | [callback] when ss "sourceName" callback = "GET-LOCAL-WITNESS"
        && ss "compactName" callback = "get_local_witness"
        && ss "returnType" callback = enrolled_map_key
        && ls "arguments" callback = [] -> ()
    | _ -> fail "Guarded map requires exactly the enrolled Bytes32 witness callback"
  ) else if callbacks <> [] then fail "Promoted map circuits carry no witnesses";
  let iface =
    match opt "contractInterface" abi with Some j -> j | None -> fail "Missing contract interface"
  in
  let boundary = (try ls "circuits" iface with Narrow _ -> fail "Missing boundary circuits") in
  List.iter
    (fun b ->
      let wits = try ls "witnessCallbacks" b with Narrow _ -> fail "Missing boundary witnesses" in
      if guarded then (
        if wits <> [] && not (List.length wits = 1
          && ss "compactName" (List.hd wits) = "get_local_witness")
        then fail "Guarded map boundary carries an unknown witness"
      ) else if wits <> [] then fail "Promoted map circuits carry no witnesses")
    boundary

let check_field_descriptors ?(guarded = false) table =
  let compacts = List.map (fun (_, c, _) -> c) table in
  let maps = List.filter (fun c -> c = enrolled_field_map_compact) compacts in
  if List.length maps <> 1 then fail "Field promotion admits exactly one map cell";
  List.iter
    (fun c ->
      if String.length c > 4 && String.sub c 0 4 = "Map<" && c <> enrolled_field_map_compact
      then fail "Map shape is outside the promoted field subset")
    compacts;
  List.iter
    (fun c ->
      if not (List.mem c ([enrolled_field_key; enrolled_field_value; enrolled_field_map_compact; "Uint<8>"]
        @ if guarded then ["Bytes<10>"; "Boolean"] else []))
      then fail ("Field scalar width is outside the promoted subset: " ^ c))
    compacts;
  (match List.find_opt (fun (_, c, _) -> c = enrolled_field_map_compact) table with
  | None -> fail "Field promotion admits exactly one map cell"
  | Some (mid, _, raw) ->
      let ref_compact role =
        match opt role raw with
        | Some (`Assoc kv) -> (
            match List.assoc_opt "compactType" kv with
            | Some (`String ct) -> ct
            | _ -> fail "Field map descriptor is missing its key/value type")
        | _ -> fail "Field map descriptor is missing its key/value reference"
      in
      if ref_compact "key" <> enrolled_field_key then fail "Promoted field map key width mismatch";
      if ref_compact "value" <> enrolled_field_value then fail "Promoted field map value width mismatch";
      mid)

let check_field_abi ?(guarded = false) ~abi () =
  let decl =
    match opt "declarationAbi" abi with Some j -> j | None -> fail "Missing declarationAbi"
  in
  let storage = (try ls "storage" decl with Narrow _ -> fail "Missing ledger storage") in
  let ledger = List.filter (fun j -> (try ss "storage" j = "ledger" with Narrow _ -> false)) storage in
  if List.length ledger <> 1 then fail "Field promotion has the wrong ledger cell count";
  List.iter (fun row ->
    if ss "compactType" row <> enrolled_field_map_compact then
      fail "Promoted field ledger cell is not the enrolled map type") ledger;
  let callbacks = (try ls "witnessCallbacks" decl with Narrow _ -> fail "Missing witness callbacks") in
  if guarded then (
    match callbacks with
    | [callback] when ss "sourceName" callback = "GET-LOCAL-WITNESS"
        && ss "compactName" callback = "get_local_witness"
        && ss "returnType" callback = enrolled_field_key
        && ls "arguments" callback = [] -> ()
    | _ -> fail "Guarded field map requires exactly the enrolled Bytes32 witness callback"
  ) else if callbacks <> [] then fail "Promoted field map circuits carry no witnesses";
  let iface =
    match opt "contractInterface" abi with Some j -> j | None -> fail "Missing contract interface"
  in
  let boundary = (try ls "circuits" iface with Narrow _ -> fail "Missing boundary circuits") in
  List.iter
    (fun b ->
      let wits = try ls "witnessCallbacks" b with Narrow _ -> fail "Missing boundary witnesses" in
      if guarded then (
        if wits <> [] && not (List.length wits = 1
          && ss "compactName" (List.hd wits) = "get_local_witness")
        then fail "Guarded field map boundary carries an unknown witness"
      ) else if wits <> [] then fail "Promoted field map circuits carry no witnesses")
    boundary

let wire_table circuit =
  let wires = ls "wires" circuit in
  List.map
    (fun w ->
      let id = ss "id" w in
      let typ =
        match opt "type" w with Some (`String t) -> t | _ -> fail ("Wire is missing its type: " ^ id)
      in
      let role = assoc_string "role" w in
      (id, typ, role, w))
    wires

let wire_type table id =
  match List.find_opt (fun (wid, _, _, _) -> wid = id) table with
  | Some (_, t, _, _) -> t
  | None -> fail ("Unknown execution wire " ^ id)

let is_public_input table id =
  match List.find_opt (fun (wid, _, _, _) -> wid = id) table with
  | Some (_, _, Some "public-input", _) -> true
  | _ -> false

let public_input_types ~exec_table circuit =
  let inputs = ls "publicInputs" circuit in
  List.map
    (fun p ->
      let wire = ss "wire" p in
      let desc = ss "descriptor" p in
      let compact, _ = find_descriptor exec_table desc in
      let wtyp = wire_type (wire_table circuit) wire in
      if wtyp <> compact then fail "Public input wire type mismatch";
      if not (is_public_input (wire_table circuit) wire) then fail "Public input is not a public wire";
      compact)
    inputs

let resolve_alias alias_map wire =
  let rec go seen w =
    if List.mem w seen then fail "Reference alias cycle";
    match List.assoc_opt w alias_map with None -> w | Some src -> go (w :: seen) src
  in
  go [] wire

let check_transcript_order ~circuit ~public_inputs ~queries =
  (* queries: (kind, cell, body_index) list in body order. *)
  let actual = ls "transcriptOrder" circuit in
  let expected_len = List.length public_inputs + List.length queries + 1 in
  if List.length actual <> expected_len then fail "Transcript order length mismatch";
  List.iteri
    (fun seq entry ->
      if nn "seq" entry <> seq then fail "Transcript order sequence mismatch";
      if seq < List.length public_inputs then (
        if ss "kind" entry <> "input" then fail "Transcript input kind mismatch";
        let wire, desc = List.nth public_inputs seq in
        if ss "wire" entry <> wire then fail "Transcript input wire mismatch";
        if ss "descriptor" entry <> desc then fail "Transcript input descriptor mismatch")
      else if seq < List.length public_inputs + List.length queries then (
        let qi = seq - List.length public_inputs in
        let kind, cell, step_index = List.nth queries qi in
        if ss "kind" entry <> kind then fail "Transcript query kind mismatch";
        if nn "cell" entry <> cell then fail "Transcript query cell mismatch";
        if ss "stepIndex" entry <> Printf.sprintf "body[%d]" step_index
        then fail "Transcript query order mismatch")
      else (
        if ss "kind" entry <> "return" then fail "Transcript return kind mismatch";
        let body_len = List.length (ls "body" circuit) in
        if ss "stepIndex" entry <> Printf.sprintf "body[%d]" (body_len - 1)
        then fail "Transcript return order mismatch"))
    actual

let classify_circuit ?(allow_insert_unit = false) ~cell_index ~exec_table ~map_desc_id ~uint64_desc ~circuit () =
  let wtable = wire_table circuit in
  List.iter
    (fun (_, t, _, _) ->
      if not (List.mem t [ enrolled_map_key; enrolled_map_value; enrolled_map_compact ])
      then fail (Printf.sprintf "Circuit %s wire type %s is outside the promoted subset"
        (ss "compactName" circuit) t))
    wtable;
  let return_type = ss "returnType" circuit in
  let return_desc_opt = opt "returnDescriptor" circuit in
  let is_unit_return =
    return_type = "[]"
    && (match return_desc_opt with None | Some `Null -> true | _ -> false)
  in
  let inputs = ls "publicInputs" circuit in
  let input_descs = List.map (fun p -> ss "descriptor" p) inputs in
  let input_compacts =
    List.map (fun d -> let c, _ = find_descriptor exec_table d in c) input_descs
  in
  (match input_compacts with
  | [_] | [_; _] -> ()
  | _ -> fail "Promoted map circuits carry key inputs only");
  let input_wires = List.map (fun p -> (ss "wire" p, ss "descriptor" p)) inputs in
  let body = ls "body" circuit in
  if body = [] then fail "Promoted map circuit body is empty";
  (* Single-assignment destinations: public inputs, constant-carrying wires
     and ledger wires already hold values, so each eval/query-read
     destination must be fresh and is recorded once. Immutable definitions
     make resolving a query origin at its own position final: a later
     rebinding cannot retroactively change what a query read, and no dead
     step after a return can hide. *)
  let defined = ref [] in
  List.iter
    (fun (id, _, role, w) ->
      let carries_constant =
        match opt "constant" w with None | Some `Null -> false | Some _ -> true
      in
      if role = Some "public-input" || role = Some "ledger" || carries_constant then
        defined := id :: !defined)
    wtable;
  let claim_fresh what id =
    if List.mem id !defined then fail ("Promoted map wires are assigned once: " ^ what);
    defined := id :: !defined
  in
  let alias_map = ref [] in
  let queries = ref [] in
  let returns = ref [] in
  List.iteri
    (fun index step ->
      match ss "step" step with
      | "eval" ->
          let into = ss "into" step in
          let expr = get "expr" step in
          if ss "kind" expr <> "reference" then fail "Promoted map evals are reference copies only";
          let src = ss "wire" expr in
          ignore (wire_type wtable src);
          ignore (wire_type wtable into);
          (* Copies of the ledger-map marker (the authentic C1 shape aliases
             the live cell wire without reading it) are recorded like any
             other reference copy. Query origins below must still resolve to
             public inputs at their own position, never to the marker, a
             constant or a computed wire. *)
          claim_fresh "eval destination" into;
          alias_map := (into, src) :: !alias_map
      | "query-map-insert" | "query-map-read" as kind ->
          let cell = nn "cell" step in
          if cell <> cell_index then fail "Promoted map cell index mismatch";
          if ss "descriptor" step <> map_desc_id then fail "Promoted map descriptor mismatch";
          let key = ss "keyWire" step in
          if wire_type wtable key <> enrolled_map_key then fail "Promoted map key width mismatch";
          let key_root = resolve_alias !alias_map key in
          if not (is_public_input wtable key_root) then fail "Promoted map key is a public input";
          let value_root =
            match kind with
            | "query-map-insert" ->
                let value = ss "valueWire" step in
                if wire_type wtable value <> enrolled_map_value
                then fail "Promoted map value width mismatch";
                (match get "disclosure" step with
                | `Bool true -> ()
                | _ -> fail "Map insert requires disclosure=true");
                (match opt "mapWrite" step with
                | Some (`Assoc kv) -> (
                    (match List.assoc_opt "operation" kv with
                    | Some (`String "insert") -> ()
                    | _ -> fail "Promotion admits insert operations only");
                    match List.assoc_opt "readModifyWrite" kv with
                    | Some (`Bool false) -> ()
                    | _ -> fail "Promotion admits plain inserts only")
                | _ -> fail "Map insert needs its write semantics");
                let root = resolve_alias !alias_map value in
                if not (is_public_input wtable root)
                then fail "Promoted map value is a public input";
                if root = key_root then fail "Promoted map key and value are distinct inputs";
                Some root
            | _ -> None
          in
          let into =
            match kind with
            | "query-map-read" ->
                let into = ss "into" step in
                if wire_type wtable into <> enrolled_map_value
                then fail "Promoted map value width mismatch";
                claim_fresh "read destination" into;
                Some into
            | _ -> None
          in
          queries := !queries @ [ (kind, cell, index, key_root, value_root, into) ]
      | "return" -> returns := !returns @ [ index ]
      | "query-read" | "query-write" -> fail "Scalar ledger codecs cannot carry map state"
      | "witness" -> fail "Promoted map circuits carry no witnesses"
      | "if" -> fail "Promoted map circuits carry no branches"
      | "assign" -> fail "Map cells move only through map operations"
      | "fail" -> fail "Promoted map circuits carry no rejection"
      | _ -> fail "Unsupported execution step")
    body;
  if allow_insert_unit && cell_index = 0 && is_unit_return then (
    let sorted = List.sort String.compare input_compacts in
    if sorted <> List.sort String.compare [ enrolled_map_key; enrolled_map_value ] then
      fail "Promoted map insert-unit circuits carry one Bytes32 key and one Uint64 value";
    let insert_key, value_root =
      match !queries with
      | [ ("query-map-insert", c0, _, key_root, Some value, None) ] ->
          if c0 <> cell_index then fail "Promoted map cell index mismatch";
          if wire_type wtable key_root <> enrolled_map_key then
            fail "Promoted map key width mismatch";
          if wire_type wtable value <> enrolled_map_value then
            fail "Promoted map value width mismatch";
          if key_root = value then fail "Promoted map key and value are distinct inputs";
          (key_root, value)
      | _ -> fail "Promoted map insert-unit holds one disclosed insert"
    in
    let param_compact wire =
      match List.find_opt (fun (w, _) -> w = wire) input_wires with
      | Some (_, desc) -> let c, _ = find_descriptor exec_table desc in Some c
      | None -> None
    in
    (match param_compact insert_key, param_compact value_root with
    | Some k, Some v ->
        if k <> enrolled_map_key then fail "Promoted map key width mismatch";
        if v <> enrolled_map_value then fail "Promoted map value width mismatch"
    | _ -> fail "Promoted map insert-unit inputs are public inputs");
    (match !returns with
    | [ index ] when index = List.length body - 1 -> ()
    | _ -> fail "Promoted map circuit returns once at its body end");
    let return_step = List.nth body (List.length body - 1) in
    (match get "wire" return_step with
    | `Null -> ()
    | _ -> fail "Promoted map insert-unit returns Unit");
    check_transcript_order ~circuit ~public_inputs:input_wires
      ~queries:(List.map (fun (k, c, i, _, _, _) -> (k, c, i)) !queries);
    ignore (public_input_types ~exec_table circuit);
    "insert-unit"
  ) else (
    if return_type <> enrolled_map_value then fail "Promoted map circuits return the read value";
    (match return_desc_opt with
    | Some (`String s) when s = uint64_desc -> ()
    | _ -> fail "Promoted map return width mismatch");
    let query_shape =
      match List.map (fun (k, _, _, _, _, _) -> k) !queries with
      | [ "query-map-read" ] -> "present-read"
      | [ "query-map-insert"; "query-map-read" ] -> "insert-present-read"
      | _ -> fail "Promoted map circuits hold one read or one insert then one read"
    in
    let expected_inputs =
      if query_shape = "present-read" then [ enrolled_map_key ]
      else [ enrolled_map_key; enrolled_map_value ]
    in
    if input_compacts <> expected_inputs then
      fail "Promoted map query shape requires exactly its consumed public inputs";
    let read_key, read_into =
      match List.find_opt (fun (k, _, _, _, _, _) -> k = "query-map-read") !queries with
      | Some (_, _, _, key, _, Some into) -> (key, into)
      | _ -> fail "Promoted map circuit has no present read"
    in
    (match query_shape with
    | "insert-present-read" -> (
        match List.find_opt (fun (k, _, _, _, _, _) -> k = "query-map-insert") !queries with
        | Some (_, _, _, insert_key, _, _) ->
            if read_key <> insert_key then fail "Insert and read share one disclosed key"
        | None -> fail "Promoted insert circuit has no insert")
    | _ -> ());
    (* Exactly one return, at the body end: an early return cannot bypass the
       queries above while later body steps mimic the admitted shape, and no
       dead query survives after the result. *)
    (match !returns with
    | [ index ] when index = List.length body - 1 -> ()
    | _ -> fail "Promoted map circuit returns once at its body end");
    let return_step = List.nth body (List.length body - 1) in
    let return_wire =
      match get "wire" return_step with `String w -> w | _ -> fail "Promoted map circuit returns its read result"
    in
    if resolve_alias !alias_map return_wire <> read_into then fail "Promoted map circuit returns its read result";
    check_transcript_order ~circuit ~public_inputs:input_wires
      ~queries:(List.map (fun (k, c, i, _, _, _) -> (k, c, i)) !queries);
    ignore (public_input_types ~exec_table circuit);
    query_shape
  )

let classify_rmw_circuit ~exec_table ~map_desc_id ~uint64_desc ~circuit =
  let wires = wire_table circuit in
  let typ = wire_type wires in
  let inputs = ls "publicInputs" circuit in
  let input_wires = List.map (fun p -> ss "wire" p, ss "descriptor" p) inputs in
  let input_types = public_input_types ~exec_table circuit in
  if not (List.mem input_types
      [[enrolled_map_key]; [enrolled_map_key; enrolled_map_value]])
  then fail "RMW arguments must be key and optional Uint64 amount";
  let _, map_descriptor = find_descriptor exec_table map_desc_id in
  let key_descriptor = ss "descriptor" (get "key" map_descriptor) in
  (match inputs with
  | key :: rest ->
    if ss "descriptor" key <> key_descriptor then fail "RMW key descriptor mismatch";
    List.iter (fun p ->
      if ss "descriptor" p <> uint64_desc then fail "RMW amount descriptor mismatch") rest
  | [] -> fail "RMW key input missing");
  if ss "returnType" circuit <> enrolled_map_value
     || ss "returnDescriptor" circuit <> uint64_desc
  then fail "RMW must return Uint64";
  List.iter (fun (_, t, _, _) ->
    if not (List.mem t [enrolled_map_key; enrolled_map_value; enrolled_map_compact])
    then fail "RMW wire width is outside the enrolled subset") wires;
  let body = ls "body" circuit in
  let defined = ref [] and aliases = ref [] and literals = ref [] and binaries = ref []
  and queries = ref [] and returns = ref [] in
  List.iter (fun (id, _, role, w) ->
    if role = Some "public-input" || role = Some "ledger"
       || (match opt "constant" w with None | Some `Null -> false | Some _ -> true)
    then defined := id :: !defined) wires;
  let fresh id =
    ignore (typ id);
    if List.mem id !defined then fail "RMW rebinds a defined wire";
    defined := id :: !defined in
  let root id = resolve_alias !aliases id in
  let key_input = fst (List.hd input_wires) in
  let amount_input = match input_wires with [_; (w, _)] -> Some w | _ -> None in
  let canonical_uint64 n =
    let len = String.length n in
    len > 0 && (len = 1 || n.[0] <> '0')
    && String.for_all (function '0'..'9' -> true | _ -> false) n
    && (len < 20 || (len = 20 && n <= "18446744073709551615")) in
  let constant_uint64 wire =
    if List.mem wire !literals then true else
    match List.find_opt (fun (id, _, _, _) -> id = wire) wires with
    | Some (_, t, _, raw) when t = enrolled_map_value ->
      (match opt "constant" raw with
      | Some (`Assoc fields) ->
        (match List.assoc_opt "kind" fields, List.assoc_opt "value" fields with
        | Some (`String "uint"), Some (`String n) -> canonical_uint64 n
        | _ -> false)
      | _ -> false)
    | _ -> false in
  let check_key step =
    if nn "cell" step <> 0 || ss "descriptor" step <> map_desc_id
    then fail "RMW map cell/descriptor mismatch";
    let key = ss "keyWire" step in
    if typ key <> enrolled_map_key || root key <> key_input
    then fail "RMW key must be the same public key" in
  List.iteri (fun index step ->
    match ss "step" step with
    | "eval" ->
      let into = ss "into" step and expr = get "expr" step in
      (match ss "kind" expr with
      | "reference" ->
        let src = ss "wire" expr in
        if typ src <> typ into then fail "RMW reference copy type mismatch";
        if not (List.mem src !defined) then fail "RMW copy reads an unbound wire";
        fresh into; aliases := (into, src) :: !aliases
      | "binary-op" ->
        if typ into <> enrolled_map_value then fail "RMW arithmetic output is not Uint64";
        let operand field = ss "wire" (get field expr) in
        let left = operand "left" and right = operand "right" in
        if typ left <> enrolled_map_value || typ right <> enrolled_map_value
        then fail "RMW arithmetic operands are not Uint64";
        if not (List.mem left !defined && List.mem right !defined)
        then fail "RMW arithmetic reads an unbound wire";
        let op = match opt "operatorKind" expr with
          | Some (`String s) -> s | _ -> ss "operator" expr in
        if not (List.mem op ["add"; "+"; "subtract"; "-"])
        then fail "RMW arithmetic operation unsupported";
        fresh into; binaries := (into, root left, root right, op) :: !binaries
      | "uint-literal" ->
        if typ into <> enrolled_map_value || not (canonical_uint64 (ss "value" expr))
        then fail "RMW literal must be Uint64";
        fresh into; literals := into :: !literals
      | _ -> fail "RMW admits only copies and one arithmetic evaluation")
    | "query-map-read" ->
      check_key step;
      let into = ss "into" step in
      if typ into <> enrolled_map_value then fail "RMW read is not Uint64";
      fresh into;
      queries := !queries @ [("query-map-read", index, Some into, None)]
    | "query-map-insert" ->
      check_key step;
      let value = ss "valueWire" step in
      if typ value <> enrolled_map_value then fail "RMW insert value is not Uint64";
      if not (List.mem value !defined) then fail "RMW insert reads an unbound wire";
      (match get "disclosure" step with `Bool true -> () | _ -> fail "RMW requires disclosure");
      let meta = get "mapWrite" step in
      let operation = ss "operation" meta in
      if not (List.mem operation ["add"; "subtract"])
         || ss "sourceOperation" meta <> operation
         || ss "operationSemantics" meta <> "read-modify-write"
         || get "readModifyWrite" meta <> `Bool true
         || ss "readModifyOperator" meta <> (if operation = "add" then "+" else "-")
      then fail "RMW mapWrite metadata mismatch";
      queries := !queries @ [("query-map-insert", index, None, Some (root value, operation))]
    | "return" -> returns := (index, ss "wire" step) :: !returns
    | _ -> fail "RMW contains an unsupported execution step") body;
  let old, value, operation, final_read =
    match !queries with
    | [("query-map-read", _, Some old, _);
       ("query-map-insert", _, _, Some (value, operation));
       ("query-map-read", _, Some final_read, _)] -> old, value, operation, final_read
    | _ -> fail "RMW requires read, insert, final read in that order" in
  let delta = match !binaries with
    | [(output, left, right, op)] when root output = value
        && left = old
        && List.mem op (if operation = "add" then ["add"; "+"] else ["subtract"; "-"]) -> right
    | _ -> fail "RMW insert value must be the old-value arithmetic output" in
  (match amount_input with
  | Some amount when delta = amount -> ()
  | None when constant_uint64 delta -> ()
  | _ -> fail "RMW delta must be a public Uint64 or literal");
  (match !returns with
  | [(index, returned)] when index = List.length body - 1 && root returned = final_read -> ()
  | _ -> fail "RMW returns exactly its final read");
  check_transcript_order ~circuit ~public_inputs:input_wires
    ~queries:(List.map (fun (kind, index, _, _) -> kind, 0, index) !queries);
  if operation = "add" then "credit-present-read" else "debit-present-read"

(* C4 is a single transfer transaction. Both prior balances and both checked
   arithmetic results must exist before either disclosed write. A later
   query cannot be substituted for a prior balance or the returned balance. *)
let classify_transfer_circuit ~exec_table ~map_desc_id ~uint64_desc ~circuit =
  let wires = wire_table circuit in
  let typ = wire_type wires in
  let inputs = ls "publicInputs" circuit in
  let input_wires = List.map (fun p -> ss "wire" p, ss "descriptor" p) inputs in
  if public_input_types ~exec_table circuit <>
     [enrolled_map_key; enrolled_map_key; enrolled_map_value]
  then fail "Transfer arguments must be source key, target key, Uint64 amount";
  let _, map_desc = find_descriptor exec_table map_desc_id in
  let key_desc = ss "descriptor" (get "key" map_desc) in
  (match inputs with
  | [source; target; amount] when
      ss "descriptor" source = key_desc && ss "descriptor" target = key_desc
      && ss "descriptor" amount = uint64_desc -> ()
  | _ -> fail "Transfer argument descriptors mismatch");
  if ss "returnType" circuit <> enrolled_map_value
     || ss "returnDescriptor" circuit <> uint64_desc
  then fail "Transfer must return Uint64";
  List.iter (fun (_, t, _, _) ->
    if not (List.mem t [enrolled_map_key; enrolled_map_value;
                        enrolled_map_compact; "Boolean"])
    then fail "Transfer wire width is outside the enrolled subset") wires;
  let source_key, _ = List.nth input_wires 0
  and target_key, _ = List.nth input_wires 1
  and amount, _ = List.nth input_wires 2 in
  if source_key = target_key then fail "Transfer keys must be distinct public inputs";
  let defined = ref [] and aliases = ref [] and binaries = ref []
  and queries = ref [] and returns = ref [] in
  List.iter (fun (id, _, role, raw) ->
    if role = Some "public-input" || role = Some "ledger"
       || (match opt "constant" raw with None | Some `Null -> false | Some _ -> true)
    then defined := id :: !defined) wires;
  let root id = resolve_alias !aliases id in
  let bound id =
    ignore (typ id);
    if not (List.mem id !defined) then fail "Transfer reads an unbound wire" in
  let fresh id =
    ignore (typ id);
    if List.mem id !defined then fail "Transfer rebinds a defined wire";
    defined := id :: !defined in
  let body = ls "body" circuit in
  let guard = ref None in
  List.iteri (fun index step ->
    match ss "step" step with
    | "eval" ->
      let output = ss "into" step and expr = get "expr" step in
      (match ss "kind" expr with
      | "reference" ->
        let source = ss "wire" expr in
        bound source;
        if typ output <> typ source then fail "Transfer reference width mismatch";
        fresh output; aliases := (output, source) :: !aliases
      | "binary-op" ->
        let left = ss "wire" (get "left" expr)
        and right = ss "wire" (get "right" expr) in
        bound left; bound right;
        let op = match opt "operatorKind" expr with
          | Some (`String value) -> value | _ -> ss "operator" expr in
        if List.mem op ["equal"; "=="] then (
          if !guard <> None || !queries <> [] || typ output <> "Boolean"
             || root left <> source_key || root right <> target_key
          then fail "Transfer guard must compare source and target keys before reads";
          fresh output; guard := Some (output, false))
        else if List.mem op ["subtract"; "-"; "add"; "+"] then (
          if !guard = None || not (snd (Option.get !guard))
             || List.length !queries > 2
             || typ output <> enrolled_map_value
             || typ left <> enrolled_map_value || typ right <> enrolled_map_value
          then fail "Transfer arithmetic must precede both writes";
          fresh output; binaries := (output, root left, root right, op, index) :: !binaries)
        else fail "Transfer expression operator unsupported"
      | _ -> fail "Transfer admits only copies, guard, and checked arithmetic")
    | "assign" ->
      let target = ss "targetWire" step and value = ss "valueWire" step in
      bound value;
      if typ target <> typ value || typ target = enrolled_map_compact
         || get "disclosure" step <> `Bool false
      then fail "Transfer local assignment mismatch";
      fresh target; aliases := (target, value) :: !aliases
    | "if" ->
      let condition = ss "conditionWire" step in
      bound condition;
      (match !guard with
      | Some (comparison, false) when root condition = comparison && !queries = [] ->
        (match ls "then" step, ls "else" step with
        | [rejection], [] when ss "step" rejection = "fail" ->
          ignore (ss "code" rejection); (match opt "reason" rejection with None|Some `Null|Some (`String _)->()|Some _->fail "Invalid fail reason");
          guard := Some (comparison, true)
        | _ -> fail "Transfer equal-key guard must reject")
      | _ -> fail "Transfer key guard must precede map reads")
    | "query-map-read" | "query-map-insert" as kind ->
      if !guard = None || not (snd (Option.get !guard)) then
        fail "Transfer key guard must precede map queries";
      if nn "cell" step <> 0 || ss "descriptor" step <> map_desc_id
      then fail "Transfer map cell/descriptor mismatch";
      let key = ss "keyWire" step in
      bound key;
      if typ key <> enrolled_map_key then fail "Transfer map key width mismatch";
      let key_root = root key in
      if kind = "query-map-read" then (
        let output = ss "into" step in
        if typ output <> enrolled_map_value then fail "Transfer read width mismatch";
        fresh output;
        queries := !queries @ [(kind, key_root, output, index)])
      else (
        let value = ss "valueWire" step in
        bound value;
        if typ value <> enrolled_map_value || get "disclosure" step <> `Bool true
        then fail "Transfer writes require disclosed Uint64 values";
        let meta = get "mapWrite" step in
        let op = ss "operation" meta in
        if not (List.mem op ["subtract"; "add"])
           || ss "sourceOperation" meta <> op
           || ss "operationSemantics" meta <> "read-modify-write"
           || get "readModifyWrite" meta <> `Bool true
           || ss "readModifyOperator" meta <> (if op = "subtract" then "-" else "+")
        then fail "Transfer mapWrite metadata mismatch";
        queries := !queries @ [(kind, key_root, root value, index)])
    | "return" ->
      let returned = ss "wire" step in
      bound returned; returns := (index, root returned) :: !returns
    | _ -> fail "Transfer contains an unsupported execution step") body;
  (match !guard with Some (_, true) -> () | _ -> fail "Transfer needs equal-key rejection");
  let source_old, target_old, source_new, target_new, final_read, first_write =
    match !queries with
    | [("query-map-read", k1, old1, _);
       ("query-map-read", k2, old2, _);
       ("query-map-insert", k3, new1, write1);
       ("query-map-insert", k4, new2, _);
       ("query-map-read", k5, post, _)]
      when k1 = source_key && k2 = target_key && k3 = source_key
           && k4 = target_key && k5 = target_key ->
        old1, old2, new1, new2, post, write1
    | _ -> fail "Transfer requires two prior reads, two ordered writes, and target post-read" in
  (match !binaries with
  | [(add_out, add_left, add_right, add_op, add_index);
     (sub_out, sub_left, sub_right, sub_op, sub_index)]
     when add_out = target_new && sub_out = source_new
       && add_left = target_old && add_right = amount
       && sub_left = source_old && sub_right = amount
       && List.mem add_op ["add"; "+"]
       && List.mem sub_op ["subtract"; "-"]
       && add_index < first_write && sub_index < first_write -> ()
  | _ -> fail "Transfer writes must use preflight old-value arithmetic");
  (match !returns with
  | [(index, result)] when index = List.length body - 1 && result = final_read -> ()
  | _ -> fail "Transfer must return exactly the target post-read");
  check_transcript_order ~circuit ~public_inputs:input_wires
    ~queries:(List.map (fun (kind, _, _, index) -> kind, 0, index) !queries);
  "transfer-present-read"

(* C5 moves one checked amount between two distinct map cells at the same
   public key. Both old values and both arithmetic results precede any write. *)
let classify_cross_cell_transfer ~exec_table ~map_desc_id ~uint64_desc ~circuit =
  let wires = wire_table circuit in
  let typ = wire_type wires in
  let inputs = ls "publicInputs" circuit in
  let input_wires = List.map (fun p -> ss "wire" p, ss "descriptor" p) inputs in
  if public_input_types ~exec_table circuit <> [enrolled_map_key; enrolled_map_value]
     || ss "returnType" circuit <> enrolled_map_value
     || ss "returnDescriptor" circuit <> uint64_desc
  then fail "Cross-cell transfer requires a public key, Uint64 amount and Uint64 return";
  let _, map_desc = find_descriptor exec_table map_desc_id in
  let key_desc = ss "descriptor" (get "key" map_desc) in
  let key, amount = match inputs with
    | [key; amount] when ss "descriptor" key = key_desc
        && ss "descriptor" amount = uint64_desc ->
          ss "wire" key, ss "wire" amount
    | _ -> fail "Cross-cell transfer argument descriptors mismatch" in
  List.iter (fun (_, t, _, _) ->
    if not (List.mem t [enrolled_map_key; enrolled_map_value; enrolled_map_compact])
    then fail "Cross-cell transfer wire width is outside the enrolled subset") wires;
  let defined = ref [] and aliases = ref [] and binaries = ref []
  and queries = ref [] and returns = ref [] in
  List.iter (fun (id, _, role, raw) ->
    if role = Some "public-input" || role = Some "ledger"
       || (match opt "constant" raw with None | Some `Null -> false | Some _ -> true)
    then defined := id :: !defined) wires;
  let root id = resolve_alias !aliases id in
  let bound id =
    ignore (typ id);
    if not (List.mem id !defined) then fail "Cross-cell transfer reads an unbound wire" in
  let fresh id =
    ignore (typ id);
    if List.mem id !defined then fail "Cross-cell transfer rebinds a defined wire";
    defined := id :: !defined in
  let body = ls "body" circuit in
  List.iteri (fun index step ->
    match ss "step" step with
    | "eval" ->
      let output = ss "into" step and expr = get "expr" step in
      (match ss "kind" expr with
      | "reference" ->
        let source = ss "wire" expr in
        bound source;
        if typ output <> typ source then fail "Cross-cell reference width mismatch";
        fresh output; aliases := (output, source) :: !aliases
      | "binary-op" ->
        let left = ss "wire" (get "left" expr)
        and right = ss "wire" (get "right" expr) in
        bound left; bound right;
        let op = match opt "operatorKind" expr with
          | Some (`String value) -> value | _ -> ss "operator" expr in
        if not (List.mem op ["subtract"; "-"; "add"; "+"])
           || List.length !queries > 2 || typ output <> enrolled_map_value
           || typ left <> enrolled_map_value || typ right <> enrolled_map_value
        then fail "Cross-cell arithmetic must precede both writes";
        fresh output; binaries := (output, root left, root right, op, index) :: !binaries
      | _ -> fail "Cross-cell transfer admits only copies and checked arithmetic")
    | "assign" ->
      let target = ss "targetWire" step and value = ss "valueWire" step in
      bound value;
      if typ target <> typ value || typ target = enrolled_map_compact
         || get "disclosure" step <> `Bool false
      then fail "Cross-cell local assignment mismatch";
      fresh target; aliases := (target, value) :: !aliases
    | "query-map-read" | "query-map-insert" as kind ->
      let cell = nn "cell" step in
      if not (List.mem cell [0; 1]) || ss "descriptor" step <> map_desc_id
      then fail "Cross-cell map cell/descriptor mismatch";
      let key_wire = ss "keyWire" step in
      bound key_wire;
      if typ key_wire <> enrolled_map_key || root key_wire <> key
      then fail "Cross-cell query key must be the public key";
      if kind = "query-map-read" then (
        let output = ss "into" step in
        if typ output <> enrolled_map_value then fail "Cross-cell read width mismatch";
        fresh output;
        queries := !queries @ [(kind, cell, output, index)])
      else (
        let value = ss "valueWire" step in
        bound value;
        if typ value <> enrolled_map_value || get "disclosure" step <> `Bool true
        then fail "Cross-cell writes require disclosed Uint64 values";
        let meta = get "mapWrite" step in
        let op = ss "operation" meta in
        if (cell = 0 && op <> "subtract") || (cell = 1 && op <> "add")
           || ss "sourceOperation" meta <> op
           || ss "operationSemantics" meta <> "read-modify-write"
           || get "readModifyWrite" meta <> `Bool true
           || ss "readModifyOperator" meta <> (if cell = 0 then "-" else "+")
        then fail "Cross-cell mapWrite metadata mismatch";
        queries := !queries @ [(kind, cell, root value, index)])
    | "return" ->
      let returned = ss "wire" step in
      bound returned; returns := (index, root returned) :: !returns
    | _ -> fail "Cross-cell transfer contains an unsupported step") body;
  let old0, old1, new0, new1, post, first_write = match !queries with
    | [("query-map-read", 0, old0, _);
       ("query-map-read", 1, old1, _);
       ("query-map-insert", 0, new0, first_write);
       ("query-map-insert", 1, new1, _);
       ("query-map-read", 1, post, _)] -> old0, old1, new0, new1, post, first_write
    | _ -> fail "Cross-cell transfer requires two preflight reads, two ordered writes and target post-read" in
  (match !binaries with
  | [(add_out, add_left, add_right, add_op, add_index);
     (sub_out, sub_left, sub_right, sub_op, sub_index)]
    when add_out = new1 && sub_out = new0
      && add_left = old1 && add_right = amount
      && sub_left = old0 && sub_right = amount
      && List.mem add_op ["add"; "+"] && List.mem sub_op ["subtract"; "-"]
      && add_index < first_write && sub_index < first_write -> ()
  | _ -> fail "Cross-cell writes must use preflight old-value arithmetic");
  (match !returns with
  | [(index, result)] when index = List.length body - 1 && result = post -> ()
  | _ -> fail "Cross-cell transfer must return the target post-read");
  check_transcript_order ~circuit ~public_inputs:input_wires
    ~queries:(List.map (fun (kind, cell, _, index) -> kind, cell, index) !queries);
  "cross-cell-transfer-present-read"

(* C3 checks the complete witness/hash/guard lineage before reusing the C2
   arithmetic and map-state check on the suffix. Projecting the suffix is safe
   only after the prefix and its transcript event have been checked: no prefix
   wire except the public inputs can serve as C2's key or amount. *)
let classify_guarded_rmw_circuit ?(transfer = false) ?(cross_cell = false)
    ~exec_table ~map_desc_id ~uint64_desc ~circuit () =
  let body = ls "body" circuit in
  let first_read =
    let rec find index = function
      | [] -> fail "Guarded RMW needs a map read"
      | step :: rest ->
          if ss "step" step = "query-map-read" then index else find (index + 1) rest in
    find 0 body in
  let guard_index =
    let rec find index = function
      | [] -> fail "Guarded RMW needs a rejection guard"
      | step :: rest ->
          if ss "step" step = "if" then index else find (index + 1) rest in
    find 0 body in
  if guard_index >= first_read then fail "Guarded RMW guard must precede map read";
  let suffix_start = guard_index + 1 in
  let prefix = List.filteri (fun index _ -> index < suffix_start) body in
  let suffix = List.filteri (fun index _ -> index >= suffix_start) body in
  let wires = wire_table circuit in
  let typ = wire_type wires in
  let raw_wire id =
    match List.find_opt (fun (wire, _, _, _) -> wire = id) wires with
    | Some (_, _, _, raw) -> raw
    | None -> fail "Guarded RMW references an unknown wire" in
  let inputs = ls "publicInputs" circuit in
  let key_input = match inputs with
    | key :: _ -> ss "wire" key
    | [] -> fail "Guarded RMW needs a public key" in
  if typ key_input <> enrolled_map_key then fail "Guarded RMW public key type mismatch";
  let defined = ref (List.filter_map (fun (id, _, role, raw) ->
    if role = Some "public-input" || role = Some "ledger"
       || (match opt "constant" raw with Some (`Assoc _) -> true | _ -> false)
    then Some id else None) wires) in
  let aliases = ref [] in
  let root id = resolve_alias !aliases id in
  let fresh id =
    ignore (typ id);
    if List.mem id !defined then fail "Guarded RMW rebinds a defined wire";
    defined := id :: !defined in
  let bound id = if not (List.mem id !defined) then fail "Guarded RMW reads an unbound wire" in
  let witness = ref None and hash = ref None and mismatch = ref None and guard = ref false in
  List.iteri (fun index step ->
    if !guard then fail "Guarded RMW has a step between guard and map read";
    match ss "step" step with
    | "witness" ->
        if !witness <> None || ss "target" step <> "GET-LOCAL-WITNESS"
           || ss "compactTarget" step <> "get_local_witness"
           || ls "args" step <> [] || ss "returnType" step <> enrolled_map_key
           || ss "returnDescriptor" step <> ss "descriptor" (get "key"
                (let _, raw = find_descriptor exec_table map_desc_id in raw))
        then fail "Guarded RMW witness callback mismatch";
        let output = ss "into" step in
        if typ output <> enrolled_map_key then fail "Guarded RMW witness width mismatch";
        fresh output; witness := Some (output, index)
    | "eval" ->
        let output = ss "into" step and expression = get "expr" step in
        (match ss "kind" expression with
        | "reference" ->
            let source = ss "wire" expression in
            bound source;
            if typ source <> typ output then fail "Guarded RMW reference type mismatch";
            fresh output; aliases := (output, source) :: !aliases
        | "persistent-hash" ->
            if !hash <> None || typ output <> enrolled_map_key then
              fail "Guarded RMW hash output mismatch";
            let parts = ls "inputs" expression in
            (match parts, !witness with
            | [domain; secret], Some (witness_wire, _) ->
                let domain_wire = ss "wire" domain and secret_wire = ss "wire" secret in
                bound domain_wire; bound secret_wire;
                if typ domain_wire <> "Bytes<10>" || typ secret_wire <> enrolled_map_key
                   || root secret_wire <> witness_wire
                   || ss "descriptor" secret <> ss "descriptor" (get "key"
                        (let _, raw = find_descriptor exec_table map_desc_id in raw))
                   || ss "descriptor" domain <> (let rec find = function
                     | [] -> fail "Guarded RMW domain descriptor missing"
                     | (id, "Bytes<10>", _) :: _ -> id
                     | _ :: rest -> find rest in find exec_table)
                   || typ (root domain_wire) <> "Bytes<10>"
                then fail "Guarded RMW hash inputs mismatch";
                (match opt "constant" (raw_wire (root domain_wire)) with
                | Some (`Assoc fields) when List.assoc_opt "kind" fields = Some (`String "bytes")
                    && List.assoc_opt "hex" fields = Some (`String "62626f6172643a706b3a") -> ()
                | _ -> fail "Guarded RMW domain must be the enrolled fixed constant");
                fresh output; hash := Some output
            | _ -> fail "Guarded RMW needs domain and enrolled witness hash inputs")
        | "binary-op" ->
            if !mismatch <> None || typ output <> "Boolean" then
              fail "Guarded RMW comparison output mismatch";
            let left = ss "wire" (get "left" expression)
            and right = ss "wire" (get "right" expression) in
            bound left; bound right;
            let op = match opt "operatorKind" expression with
              | Some (`String value) -> value | _ -> ss "operator" expression in
            (match !hash with
            | Some hash_wire when op = "not-equal" || op = "!=" ->
                if root left <> hash_wire || root right <> key_input then
                  fail "Guarded RMW comparison must bind hash to public key"
            | _ -> fail "Guarded RMW needs a not-equal hash/key comparison");
            fresh output; mismatch := Some output
        | _ -> fail "Guarded RMW prelude has an unsupported expression")
    | "assign" ->
        let target = ss "targetWire" step and value = ss "valueWire" step in
        bound value;
        if typ target <> enrolled_map_key || typ value <> enrolled_map_key
           || get "disclosure" step <> `Bool false
           || (match !hash with Some output -> root value <> output | None -> true)
        then fail "Guarded RMW derived-key assignment mismatch";
        fresh target; aliases := (target, value) :: !aliases
    | "if" ->
        let condition = ss "conditionWire" step in
        bound condition;
        if Some (root condition) <> !mismatch then
          fail "Guarded RMW branch is not the hash/key mismatch";
        (match ls "then" step, ls "else" step with
        | [rejection], [] when ss "step" rejection = "fail" ->
            ignore (ss "code" rejection); (match opt "reason" rejection with None|Some `Null|Some (`String _)->()|Some _->fail "Invalid fail reason")
        | _ -> fail "Guarded RMW guard must reject only the mismatched key");
        guard := true
    | _ -> fail "Guarded RMW has an unsupported step before its map read") prefix;
  if !witness = None || !hash = None || !mismatch = None || not !guard then
    fail "Guarded RMW needs witness, hash, key guard before map read";
  List.iter (fun step -> match ss "step" step with
    | "eval" | "query-map-read" ->
        if List.mem (ss "into" step) !defined then
          fail "Guarded RMW suffix rebinds a pre-guard wire"
    | _ -> ()) suffix;
  let original_transcript = ls "transcriptOrder" circuit in
  let witness_index = snd (Option.get !witness) in
  List.iteri (fun seq row -> if nn "seq" row <> seq then
    fail "Guarded RMW transcript sequence mismatch") original_transcript;
  let witness_events = List.filter (fun row -> ss "kind" row = "witness") original_transcript in
  (match witness_events with
  | [row] when ss "compactTarget" row = "get_local_witness"
      && ss "stepIndex" row = Printf.sprintf "body[%d]" witness_index
      && nn "seq" row = List.length inputs -> ()
  | _ -> fail "Guarded RMW witness transcript mismatch");
  let shift row = match row with
    | `Assoc fields ->
        let fields = List.map (fun (key, value) ->
          if key = "stepIndex" then (
            let text = str value in
            let index = try Scanf.sscanf text "body[%d]" Fun.id
              with _ -> fail "Guarded RMW transcript index malformed" in
            if index < suffix_start then fail "Guarded RMW has an unexpected prefix transcript";
            key, `String (Printf.sprintf "body[%d]" (index - suffix_start)))
          else key, value) fields in
        `Assoc fields
    | _ -> fail "Guarded RMW transcript row malformed" in
  let projected_transcript = original_transcript
    |> List.filter (fun row -> ss "kind" row <> "witness")
    |> List.mapi (fun index row -> match shift row with
       | `Assoc fields -> `Assoc (("seq", `Int index) :: List.remove_assoc "seq" fields)
       | _ -> assert false) in
  let projected_wires = List.filter_map (fun (_, t, _, raw) ->
    if List.mem t ([enrolled_map_key; enrolled_map_value; enrolled_map_compact]
      @ if transfer && not cross_cell then ["Boolean"] else [])
    then Some raw else None) wires in
  let projected = `Assoc (
    ("body", `List suffix) :: ("wires", `List projected_wires) ::
    ("transcriptOrder", `List projected_transcript) ::
    List.remove_assoc "body" (List.remove_assoc "wires"
      (List.remove_assoc "transcriptOrder" (obj circuit)))) in
  let shape = if cross_cell then
      classify_cross_cell_transfer ~exec_table ~map_desc_id ~uint64_desc ~circuit:projected
    else if transfer then
      classify_transfer_circuit ~exec_table ~map_desc_id ~uint64_desc ~circuit:projected
    else classify_rmw_circuit ~exec_table ~map_desc_id ~uint64_desc ~circuit:projected in
  "guarded-" ^ shape

let classify_field_circuit ~exec_table ~map_desc_id ~field_desc ~circuit =
  let wtable = wire_table circuit in
  List.iter
    (fun (_, t, _, _) ->
      if not (List.mem t [enrolled_field_key; enrolled_field_value; enrolled_field_map_compact])
      then fail (Printf.sprintf "Field circuit %s wire type %s is outside the promoted subset"
        (ss "compactName" circuit) t))
    wtable;
  let return_type = ss "returnType" circuit in
  let return_desc_opt = opt "returnDescriptor" circuit in
  let is_unit_return =
    return_type = "[]"
    && (match return_desc_opt with None | Some `Null -> true | _ -> false)
  in
  let inputs = ls "publicInputs" circuit in
  let input_descs = List.map (fun p -> ss "descriptor" p) inputs in
  let input_compacts =
    List.map (fun d -> let c, _ = find_descriptor exec_table d in c) input_descs
  in
  (match input_compacts with
  | [_] | [_; _] -> ()
  | _ -> fail "Promoted field map circuits carry key inputs only");
  let input_wires = List.map (fun p -> (ss "wire" p, ss "descriptor" p)) inputs in
  let body = ls "body" circuit in
  if body = [] then fail "Promoted field map circuit body is empty";
  let defined = ref [] in
  List.iter
    (fun (id, _, role, w) ->
      let carries_constant =
        match opt "constant" w with None | Some `Null -> false | Some _ -> true
      in
      if role = Some "public-input" || role = Some "ledger" || carries_constant then
        defined := id :: !defined)
    wtable;
  let claim_fresh what id =
    if List.mem id !defined then fail ("Promoted field map wires are assigned once: " ^ what);
    defined := id :: !defined
  in
  let alias_map = ref [] in
  let queries = ref [] in
  let returns = ref [] in
  List.iteri
    (fun index step ->
      match ss "step" step with
      | "eval" ->
          let into = ss "into" step in
          let expr = get "expr" step in
          if ss "kind" expr <> "reference" then fail "Promoted field map evals are reference copies only";
          let src = ss "wire" expr in
          ignore (wire_type wtable src);
          ignore (wire_type wtable into);
          claim_fresh "eval destination" into;
          alias_map := (into, src) :: !alias_map
      | "query-map-insert" | "query-map-read" as kind ->
          let cell = nn "cell" step in
          if cell <> 0 then fail "Promoted field map cell index mismatch";
          if ss "descriptor" step <> map_desc_id then fail "Promoted field map descriptor mismatch";
          let key = ss "keyWire" step in
          if wire_type wtable key <> enrolled_field_key then fail "Promoted field map key width mismatch";
          let key_root = resolve_alias !alias_map key in
          if not (is_public_input wtable key_root) then fail "Promoted field map key is a public input";
          let value_root =
            match kind with
            | "query-map-insert" ->
                let value = ss "valueWire" step in
                if wire_type wtable value <> enrolled_field_value
                then fail "Promoted field map value width mismatch";
                (match get "disclosure" step with
                | `Bool true -> ()
                | _ -> fail "Field map insert requires disclosure=true");
                (match opt "mapWrite" step with
                | Some (`Assoc kv) -> (
                    (match List.assoc_opt "operation" kv with
                    | Some (`String "insert") -> ()
                    | _ -> fail "Field promotion admits insert operations only");
                    match List.assoc_opt "readModifyWrite" kv with
                    | Some (`Bool false) -> ()
                    | _ -> fail "Field promotion admits plain inserts only")
                | _ -> fail "Field map insert needs its write semantics");
                let root = resolve_alias !alias_map value in
                if not (is_public_input wtable root)
                then fail "Promoted field map value is a public input";
                if root = key_root then fail "Promoted field map key and value are distinct inputs";
                Some root
            | _ -> None
          in
          let into =
            match kind with
            | "query-map-read" ->
                let into = ss "into" step in
                if wire_type wtable into <> enrolled_field_value
                then fail "Promoted field map value width mismatch";
                claim_fresh "read destination" into;
                Some into
            | _ -> None
          in
          queries := !queries @ [ (kind, cell, index, key_root, value_root, into) ]
      | "return" -> returns := !returns @ [ index ]
      | "query-read" | "query-write" -> fail "Scalar ledger codecs cannot carry map state"
      | "witness" -> fail "Promoted field map circuits carry no witnesses"
      | "if" -> fail "Promoted field map circuits carry no branches"
      | "assign" -> fail "Field map cells move only through map operations"
      | "fail" -> fail "Promoted field map circuits carry no rejection"
      | _ -> fail "Unsupported field execution step")
    body;
  if is_unit_return then (
    let sorted = List.sort String.compare input_compacts in
    if sorted <> List.sort String.compare [ enrolled_field_key; enrolled_field_value ] then
      fail "Promoted field map insert-unit circuits carry one Bytes32 key and one Field value";
    let insert_key, value_root =
      match !queries with
      | [ ("query-map-insert", c0, _, key_root, Some value, None) ] ->
          if c0 <> 0 then fail "Promoted field map cell index mismatch";
          if wire_type wtable key_root <> enrolled_field_key then
            fail "Promoted field map key width mismatch";
          if wire_type wtable value <> enrolled_field_value then
            fail "Promoted field map value width mismatch";
          if key_root = value then fail "Promoted field map key and value are distinct inputs";
          (key_root, value)
      | _ -> fail "Promoted field map insert-unit holds one disclosed insert"
    in
    let param_compact wire =
      match List.find_opt (fun (w, _) -> w = wire) input_wires with
      | Some (_, desc) -> let c, _ = find_descriptor exec_table desc in Some c
      | None -> None
    in
    (match param_compact insert_key, param_compact value_root with
    | Some k, Some v ->
        if k <> enrolled_field_key then fail "Promoted field map key width mismatch";
        if v <> enrolled_field_value then fail "Promoted field map value width mismatch"
    | _ -> fail "Promoted field map insert-unit inputs are public inputs");
    (match !returns with
    | [ index ] when index = List.length body - 1 -> ()
    | _ -> fail "Promoted field map circuit returns once at its body end");
    let return_step = List.nth body (List.length body - 1) in
    (match get "wire" return_step with
    | `Null -> ()
    | _ -> fail "Promoted field map insert-unit returns Unit");
    check_transcript_order ~circuit ~public_inputs:input_wires
      ~queries:(List.map (fun (k, c, i, _, _, _) -> (k, c, i)) !queries);
    ignore (public_input_types ~exec_table circuit);
    "insert-unit"
  ) else (
    if return_type <> enrolled_field_value then fail "Promoted field map circuits return the read value";
    (match return_desc_opt with
    | Some (`String s) when s = field_desc -> ()
    | _ -> fail "Promoted field map return width mismatch");
    let query_shape =
      match List.map (fun (k, _, _, _, _, _) -> k) !queries with
      | [ "query-map-read" ] -> "present-read"
      | [ "query-map-insert"; "query-map-read" ] -> "insert-present-read"
      | _ -> fail "Promoted field map circuits hold one read or one insert then one read"
    in
    let expected_inputs =
      if query_shape = "present-read" then [ enrolled_field_key ]
      else [ enrolled_field_key; enrolled_field_value ]
    in
    if input_compacts <> expected_inputs then
      fail "Promoted field map query shape requires exactly its consumed public inputs";
    let read_key, read_into =
      match List.find_opt (fun (k, _, _, _, _, _) -> k = "query-map-read") !queries with
      | Some (_, _, _, key, _, Some into) -> (key, into)
      | _ -> fail "Promoted field map circuit has no present read"
    in
    (match query_shape with
    | "insert-present-read" -> (
        match List.find_opt (fun (k, _, _, _, _, _) -> k = "query-map-insert") !queries with
        | Some (_, _, _, insert_key, _, _) ->
            if read_key <> insert_key then fail "Field insert and read share one disclosed key"
        | None -> fail "Promoted field insert circuit has no insert")
    | _ -> ());
    (match !returns with
    | [ index ] when index = List.length body - 1 -> ()
    | _ -> fail "Promoted field map circuit returns once at its body end");
    let return_step = List.nth body (List.length body - 1) in
    let return_wire =
      match get "wire" return_step with `String w -> w | _ -> fail "Promoted field map circuit returns its read result"
    in
    if resolve_alias !alias_map return_wire <> read_into then fail "Promoted field map circuit returns its read result";
    check_transcript_order ~circuit ~public_inputs:input_wires
      ~queries:(List.map (fun (k, c, i, _, _, _) -> (k, c, i)) !queries);
    ignore (public_input_types ~exec_table circuit);
    query_shape
  )

let classify_guarded_field_circuit ~exec_table ~map_desc_id ~field_desc ~circuit =
  let body = ls "body" circuit in
  let first_query =
    let rec find index = function
      | [] -> fail "Guarded field map needs a map query"
      | step :: rest ->
          let kind = ss "step" step in
          if kind = "query-map-insert" || kind = "query-map-read" then index
          else find (index + 1) rest in
    find 0 body in
  let guard_index =
    let rec find index = function
      | [] -> fail "Guarded field map needs a rejection guard"
      | step :: rest ->
          if ss "step" step = "if" then index else find (index + 1) rest in
    find 0 body in
  if guard_index >= first_query then fail "Guarded field map guard must precede map query";
  let suffix_start = guard_index + 1 in
  let prefix = List.filteri (fun index _ -> index < suffix_start) body in
  let suffix = List.filteri (fun index _ -> index >= suffix_start) body in
  let wires = wire_table circuit in
  let typ = wire_type wires in
  let raw_wire id =
    match List.find_opt (fun (wire, _, _, _) -> wire = id) wires with
    | Some (_, _, _, raw) -> raw
    | None -> fail "Guarded field references an unknown wire" in
  let inputs = ls "publicInputs" circuit in
  let input_compacts = public_input_types ~exec_table circuit in
  (match input_compacts with
  | [k] when k = enrolled_field_key -> ()
  | [k; v] when k = enrolled_field_key && v = enrolled_field_value -> ()
  | _ -> fail "Guarded field map query shape requires exactly its consumed public inputs");
  let key_input = match inputs with
    | key :: _ -> ss "wire" key
    | [] -> fail "Guarded field map needs a public key" in
  if typ key_input <> enrolled_field_key then fail "Guarded field map public key type mismatch";
  let defined = ref (List.filter_map (fun (id, _, role, raw) ->
    if role = Some "public-input" || role = Some "ledger"
       || (match opt "constant" raw with Some (`Assoc _) -> true | _ -> false)
    then Some id else None) wires) in
  let aliases = ref [] in
  let root id = resolve_alias !aliases id in
  let fresh id =
    ignore (typ id);
    if List.mem id !defined then fail "Guarded field map rebinds a defined wire";
    defined := id :: !defined in
  let bound id = if not (List.mem id !defined) then fail "Guarded field map reads an unbound wire" in
  let witness = ref None and hash = ref None and mismatch = ref None and guard = ref false in
  List.iteri (fun index step ->
    if !guard then fail "Guarded field map has a step between guard and map query";
    match ss "step" step with
    | "witness" ->
        if !witness <> None || ss "target" step <> "GET-LOCAL-WITNESS"
           || ss "compactTarget" step <> "get_local_witness"
           || ls "args" step <> [] || ss "returnType" step <> enrolled_field_key
           || ss "returnDescriptor" step <> ss "descriptor" (get "key"
                (let _, raw = find_descriptor exec_table map_desc_id in raw))
        then fail "Guarded field map witness callback mismatch";
        let output = ss "into" step in
        if typ output <> enrolled_field_key then fail "Guarded field map witness width mismatch";
        fresh output; witness := Some (output, index)
    | "eval" ->
        let output = ss "into" step and expression = get "expr" step in
        (match ss "kind" expression with
        | "reference" ->
            let source = ss "wire" expression in
            bound source;
            if typ source <> typ output then fail "Guarded field map reference type mismatch";
            fresh output; aliases := (output, source) :: !aliases
        | "persistent-hash" ->
            if !hash <> None || typ output <> enrolled_field_key then
              fail "Guarded field map hash output mismatch";
            let parts = ls "inputs" expression in
            (match parts, !witness with
            | [domain; secret], Some (witness_wire, _) ->
                let domain_wire = ss "wire" domain and secret_wire = ss "wire" secret in
                bound domain_wire; bound secret_wire;
                if typ domain_wire <> "Bytes<10>" || typ secret_wire <> enrolled_field_key
                   || root secret_wire <> witness_wire
                   || ss "descriptor" secret <> ss "descriptor" (get "key"
                        (let _, raw = find_descriptor exec_table map_desc_id in raw))
                   || ss "descriptor" domain <> (let rec find = function
                     | [] -> fail "Guarded field map domain descriptor missing"
                     | (id, "Bytes<10>", _) :: _ -> id
                     | _ :: rest -> find rest in find exec_table)
                   || typ (root domain_wire) <> "Bytes<10>"
                then fail "Guarded field map hash inputs mismatch";
                (match opt "constant" (raw_wire (root domain_wire)) with
                | Some (`Assoc fields) when List.assoc_opt "kind" fields = Some (`String "bytes")
                    && List.assoc_opt "hex" fields = Some (`String "62626f6172643a706b3a") -> ()
                | _ -> fail "Guarded field map domain must be the enrolled fixed constant");
                fresh output; hash := Some output
            | _ -> fail "Guarded field map needs domain and enrolled witness hash inputs")
        | "binary-op" ->
            if !mismatch <> None || typ output <> "Boolean" then
              fail "Guarded field map comparison output mismatch";
            let left = ss "wire" (get "left" expression)
            and right = ss "wire" (get "right" expression) in
            bound left; bound right;
            let op = match opt "operatorKind" expression with
              | Some (`String value) -> value | _ -> ss "operator" expression in
            (match !hash with
            | Some hash_wire when op = "not-equal" || op = "!=" ->
                if root left <> hash_wire || root right <> key_input then
                  fail "Guarded field map comparison must bind hash to public key"
            | _ -> fail "Guarded field map needs a not-equal hash/key comparison");
            fresh output; mismatch := Some output
        | _ -> fail "Guarded field map prelude has an unsupported expression")
    | "assign" ->
        let target = ss "targetWire" step and value = ss "valueWire" step in
        bound value;
        if typ target <> enrolled_field_key || typ value <> enrolled_field_key
           || get "disclosure" step <> `Bool false
           || (match !hash with Some output -> root value <> output | None -> true)
        then fail "Guarded field map derived-key assignment mismatch";
        fresh target; aliases := (target, value) :: !aliases
    | "if" ->
        let condition = ss "conditionWire" step in
        bound condition;
        if Some (root condition) <> !mismatch then
          fail "Guarded field map branch is not the hash/key mismatch";
        (match ls "then" step, ls "else" step with
        | [rejection], [] when ss "step" rejection = "fail" ->
            ignore (ss "code" rejection); (match opt "reason" rejection with None|Some `Null|Some (`String _)->()|Some _->fail "Invalid fail reason")
        | _ -> fail "Guarded field map guard must reject only the mismatched key");
        guard := true
    | _ -> fail "Guarded field map has an unsupported step before its map query") prefix;
  if !witness = None || !hash = None || !mismatch = None || not !guard then
    fail "Guarded field map needs witness, hash, key guard before map query";
  List.iter (fun step -> match ss "step" step with
    | "eval" | "query-map-read" ->
        if List.mem (ss "into" step) !defined then
          fail "Guarded field map suffix rebinds a pre-guard wire"
    | _ -> ()) suffix;
  let original_transcript = ls "transcriptOrder" circuit in
  let witness_index = snd (Option.get !witness) in
  List.iteri (fun seq row -> if nn "seq" row <> seq then
    fail "Guarded field map transcript sequence mismatch") original_transcript;
  let witness_events = List.filter (fun row -> ss "kind" row = "witness") original_transcript in
  (match witness_events with
  | [row] when ss "compactTarget" row = "get_local_witness"
      && ss "stepIndex" row = Printf.sprintf "body[%d]" witness_index
      && nn "seq" row = List.length inputs -> ()
  | _ -> fail "Guarded field map witness transcript mismatch");
  let shift row = match row with
    | `Assoc fields ->
        let fields = List.map (fun (key, value) ->
          if key = "stepIndex" then (
            let text = str value in
            let index = try Scanf.sscanf text "body[%d]" Fun.id
              with _ -> fail "Guarded field map transcript index malformed" in
            if index < suffix_start then fail "Guarded field map has an unexpected prefix transcript";
            key, `String (Printf.sprintf "body[%d]" (index - suffix_start)))
          else key, value) fields in
        `Assoc fields
    | _ -> fail "Guarded field map transcript row malformed" in
  let projected_transcript = original_transcript
    |> List.filter (fun row -> ss "kind" row <> "witness")
    |> List.mapi (fun index row -> match shift row with
       | `Assoc fields -> `Assoc (("seq", `Int index) :: List.remove_assoc "seq" fields)
       | _ -> assert false) in
  let projected_wires = List.filter_map (fun (_, t, _, raw) ->
    if List.mem t [enrolled_field_key; enrolled_field_value; enrolled_field_map_compact]
    then Some raw else None) wires in
  (* The emitter threads guard-internal copies (such as the comparison's
     public-key copy) into later map queries. Canonicalize suffix references
     through the checked prefix aliases so the suffix check observes the same
     values at their public roots. Definitions are never rewritten, and the
     transcript carries no rewritten wires. *)
  let rec rewrite_json = function
    | `Assoc fields ->
        `Assoc (List.map (fun (key, value) ->
          if key = "into" || key = "targetWire" then (key, value)
          else if key = "wire" || key = "keyWire" || key = "valueWire"
               || key = "conditionWire" then
            (match value with
            | `String wire -> (key, `String (resolve_alias !aliases wire))
            | _ -> (key, rewrite_json value))
          else (key, rewrite_json value)) fields)
    | `List items -> `List (List.map rewrite_json items)
    | value -> value in
  let suffix = List.map rewrite_json suffix in
  let projected = `Assoc (
    ("body", `List suffix) :: ("wires", `List projected_wires) ::
    ("transcriptOrder", `List projected_transcript) ::
    List.remove_assoc "body" (List.remove_assoc "wires"
      (List.remove_assoc "transcriptOrder" (obj circuit)))) in
  let shape = classify_field_circuit ~exec_table ~map_desc_id ~field_desc ~circuit:projected in
  "guarded-" ^ shape

let narrow_field_capability ~abi ~exec =
  let exec_table = descriptor_table exec in
  let map_desc_id = check_field_descriptors exec_table in
  let field_desc =
    match List.find_opt (fun (_, c, _) -> c = enrolled_field_value) exec_table with
    | Some (id, _, _) -> id
    | None -> fail "Promoted field value width mismatch"
  in
  check_cells ~count:1 ~exec ~map_desc_id;
  check_field_abi ~abi ();
  let circuits = ls "circuits" exec in
  if circuits = [] then fail "Field promotion admits at least one map circuit";
  let rows =
    List.map
      (fun circuit ->
        let compact = ss "compactName" circuit in
        let shape = classify_field_circuit ~exec_table ~map_desc_id ~field_desc ~circuit in
        `Assoc [("compactName", `String compact); ("queryShape", `String shape)])
      circuits
  in
  (* valueWidth 32 is the 32-byte canonical field element width in the transcript. *)
  `Assoc
    [
      ("id", `String field_capability_id);
      ("cell", `Int 0);
      ("keyWidth", `Int 32);
      ("valueWidth", `Int 32);
      ("circuits", `List rows);
    ]

let narrow_guarded_field_capability ~abi ~exec =
  let exec_table = descriptor_table exec in
  let map_desc_id = check_field_descriptors ~guarded:true exec_table in
  let field_desc =
    match List.find_opt (fun (_, c, _) -> c = enrolled_field_value) exec_table with
    | Some (id, _, _) -> id
    | None -> fail "Promoted field value width mismatch"
  in
  check_cells ~count:1 ~exec ~map_desc_id;
  check_field_abi ~guarded:true ~abi ();
  let circuits = ls "circuits" exec in
  if circuits = [] then fail "Guarded field map bundle has no circuits";
  let guarded = ref false in
  let rows = List.map (fun circuit ->
    let compact = ss "compactName" circuit in
    let has_witness = List.exists (fun step -> ss "step" step = "witness")
      (ls "body" circuit) in
    let shape = if has_witness then (
      guarded := true;
      classify_guarded_field_circuit ~exec_table ~map_desc_id ~field_desc ~circuit)
      else (
        let visible_wires = ls "wires" circuit |> List.filter (fun wire ->
          List.mem (ss "type" wire)
            [enrolled_field_key; enrolled_field_value; enrolled_field_map_compact]) in
        let projected = `Assoc (("wires", `List visible_wires)
          :: List.remove_assoc "wires" (obj circuit)) in
        classify_field_circuit ~exec_table ~map_desc_id ~field_desc ~circuit:projected) in
    `Assoc ["compactName", `String compact; "queryShape", `String shape]) circuits in
  if not !guarded then fail "Guarded field map capability requires a guarded entry";
  `Assoc [
    "id", `String guarded_field_capability_id;
    "cell", `Int 0;
    "keyWidth", `Int 32;
    "valueWidth", `Int 32;
    "circuits", `List rows;
  ]

let narrow_capability ~abi ~exec =
  let exec_table = descriptor_table exec in
  let map_desc_id = check_descriptors exec_table in
  let uint64_desc =
    match List.find_opt (fun (_, c, _) -> c = enrolled_map_value) exec_table with
    | Some (id, _, _) -> id
    | None -> fail "Promoted map value width mismatch"
  in
  check_cells ~count:1 ~exec ~map_desc_id;
  check_abi ~abi ();
  let circuits = ls "circuits" exec in
  if circuits = [] then fail "Promotion admits at least one map circuit";
  let rows =
    List.map
      (fun circuit ->
        let compact = ss "compactName" circuit in
        let shape =
          classify_circuit ~allow_insert_unit:true ~cell_index:0 ~exec_table
            ~map_desc_id ~uint64_desc ~circuit ()
        in
        `Assoc [ ("compactName", `String compact); ("queryShape", `String shape) ])
      circuits
  in
  `Assoc
    [
      ("id", `String capability_id);
      ("cell", `Int 0);
      ("keyWidth", `Int 32);
      ("valueWidth", `Int 8);
      ("circuits", `List rows);
    ]

let narrow_rmw_capability ~abi ~exec =
  let exec_table = descriptor_table exec in
  let map_desc_id = check_descriptors exec_table in
  let uint64_desc =
    match List.find_opt (fun (_, c, _) -> c = enrolled_map_value) exec_table with
    | Some (id, _, _) -> id
    | None -> fail "RMW value descriptor missing" in
  check_cells ~count:1 ~exec ~map_desc_id;
  check_abi ~abi ();
  let circuits = ls "circuits" exec in
  if circuits = [] then fail "RMW bundle has no circuits";
  let has_rmw = ref false in
  let rows = List.map (fun circuit ->
    let compact = ss "compactName" circuit in
    let rmw = List.exists (fun step ->
      opt "step" step = Some (`String "query-map-insert")
      && (match opt "mapWrite" step with
          | Some (`Assoc kv) -> List.assoc_opt "readModifyWrite" kv = Some (`Bool true)
          | _ -> false)) (ls "body" circuit) in
    let shape = if rmw then (
      has_rmw := true;
      classify_rmw_circuit ~exec_table ~map_desc_id ~uint64_desc ~circuit)
      else
        let s = classify_circuit ~cell_index:0 ~exec_table ~map_desc_id ~uint64_desc ~circuit () in
        if s = "insert-unit" then fail "RMW capability admits no standalone insert";
        s in
    `Assoc ["compactName", `String compact; "queryShape", `String shape]) circuits in
  if not !has_rmw then fail "RMW capability requires an RMW entry";
  `Assoc [
    "id", `String rmw_capability_id;
    "cell", `Int 0;
    "keyWidth", `Int 32;
    "valueWidth", `Int 8;
    "circuits", `List rows;
  ]

let narrow_guarded_rmw_capability ~abi ~exec =
  let exec_table = descriptor_table exec in
  let map_desc_id = check_descriptors ~guarded:true exec_table in
  let uint64_desc =
    match List.find_opt (fun (_, compact, _) -> compact = enrolled_map_value) exec_table with
    | Some (id, _, _) -> id
    | None -> fail "Guarded RMW value descriptor missing" in
  check_cells ~count:1 ~exec ~map_desc_id;
  check_abi ~guarded:true ~abi ();
  let circuits = ls "circuits" exec in
  if circuits = [] then fail "Guarded RMW bundle has no circuits";
  let guarded = ref false in
  let rows = List.map (fun circuit ->
    let compact = ss "compactName" circuit in
    let has_witness = List.exists (fun step -> ss "step" step = "witness")
      (ls "body" circuit) in
    let shape = if has_witness then (
      guarded := true;
      classify_guarded_rmw_circuit ~exec_table ~map_desc_id ~uint64_desc ~circuit ())
      else (
        let visible_wires = ls "wires" circuit |> List.filter (fun wire ->
          List.mem (ss "type" wire)
            [enrolled_map_key; enrolled_map_value; enrolled_map_compact]) in
        let projected = `Assoc (("wires", `List visible_wires)
          :: List.remove_assoc "wires" (obj circuit)) in
        let s = classify_circuit ~cell_index:0 ~exec_table ~map_desc_id ~uint64_desc ~circuit:projected () in
        if s = "insert-unit" then fail "Guarded RMW capability admits no standalone insert";
        s) in
    `Assoc ["compactName", `String compact; "queryShape", `String shape]) circuits in
  if not !guarded then fail "Guarded RMW capability requires a guarded entry";
  `Assoc [
    "id", `String guarded_rmw_capability_id;
    "cell", `Int 0;
    "keyWidth", `Int 32;
    "valueWidth", `Int 8;
    "circuits", `List rows;
  ]

let narrow_transfer_capability ~abi ~exec =
  let exec_table = descriptor_table exec in
  let map_desc_id = check_descriptors ~transfer:true exec_table in
  let uint64_desc =
    match List.find_opt (fun (_, compact, _) -> compact = enrolled_map_value) exec_table with
    | Some (id, _, _) -> id
    | None -> fail "Transfer value descriptor missing" in
  check_cells ~count:1 ~exec ~map_desc_id;
  check_abi ~abi ();
  let transfer = ref false in
  let rows = List.map (fun circuit ->
    let inserts = List.fold_left (fun count step ->
      if ss "step" step = "query-map-insert" then count + 1 else count)
      0 (ls "body" circuit) in
    let shape = if inserts = 2 then (
      transfer := true;
      classify_transfer_circuit ~exec_table ~map_desc_id ~uint64_desc ~circuit)
      else if inserts <= 1 then
        let s = classify_circuit ~cell_index:0 ~exec_table ~map_desc_id ~uint64_desc ~circuit () in
        if s = "insert-unit" then fail "Transfer capability admits no standalone insert";
        s
      else fail "Transfer capability has too many map writes" in
    `Assoc ["compactName", `String (ss "compactName" circuit);
            "queryShape", `String shape]) (ls "circuits" exec) in
  if not !transfer then fail "Transfer capability requires a transfer entry";
  `Assoc [
    "id", `String transfer_capability_id;
    "cell", `Int 0;
    "keyWidth", `Int 32;
    "valueWidth", `Int 8;
    "circuits", `List rows;
  ]

let narrow_cross_cell_transfer_capability ~abi ~exec =
  let exec_table = descriptor_table exec in
  let map_desc_id = check_descriptors ~transfer:true exec_table in
  let uint64_desc =
    match List.find_opt (fun (_, compact, _) -> compact = enrolled_map_value) exec_table with
    | Some (id, _, _) -> id
    | None -> fail "Cross-cell value descriptor missing" in
  check_cells ~count:2 ~exec ~map_desc_id;
  check_abi ~count:2 ~abi ();
  let transfer = ref false in
  let rows = List.map (fun circuit ->
    let body = ls "body" circuit in
    let inserts = List.filter (fun step -> ss "step" step = "query-map-insert") body in
    let shape = match inserts with
      | [_; _] ->
          transfer := true;
          classify_cross_cell_transfer ~exec_table ~map_desc_id ~uint64_desc ~circuit
      | [] | [_] ->
          let queries = List.filter (fun step ->
            List.mem (ss "step" step) ["query-map-read"; "query-map-insert"]) body in
          let cell_index = match queries with
            | first :: _ -> nn "cell" first
            | [] -> fail "Cross-cell helper circuit has no map query" in
          if not (List.mem cell_index [0; 1]) then fail "Cross-cell helper cell mismatch";
          let shape = classify_circuit ~cell_index ~exec_table ~map_desc_id
            ~uint64_desc ~circuit () in
          if shape = "insert-unit" then fail "Cross-cell capability admits no standalone insert";
          Printf.sprintf "cell%d-%s" cell_index shape
      | _ -> fail "Cross-cell capability has too many writes" in
    `Assoc ["compactName", `String (ss "compactName" circuit);
            "queryShape", `String shape]) (ls "circuits" exec) in
  if not !transfer then fail "Cross-cell capability requires a transfer entry";
  `Assoc [
    "id", `String cross_cell_transfer_capability_id;
    "cells", `List [`Int 0; `Int 1];
    "keyWidth", `Int 32;
    "valueWidth", `Int 8;
    "circuits", `List rows;
  ]

let narrow_guarded_transfer_capability ~count ~abi ~exec =
  let cross_cell = count = 2 in
  let exec_table = descriptor_table exec in
  let map_desc_id = check_descriptors ~guarded:true ~transfer:true exec_table in
  let uint64_desc =
    match List.find_opt (fun (_, compact, _) -> compact = enrolled_map_value) exec_table with
    | Some (id, _, _) -> id
    | None -> fail "Guarded transfer value descriptor missing" in
  check_cells ~count ~exec ~map_desc_id;
  check_abi ~count ~guarded:true ~abi ();
  let guarded = ref false and transfer = ref false in
  let rows = List.map (fun circuit ->
    let body = ls "body" circuit in
    let helper_circuit =
      let visible_wires = ls "wires" circuit |> List.filter (fun wire ->
        List.mem (ss "type" wire)
          [enrolled_map_key; enrolled_map_value; enrolled_map_compact]) in
      `Assoc ( ("wires", `List visible_wires) :: List.remove_assoc "wires" (obj circuit)) in
    let has_witness = List.exists (fun step -> ss "step" step = "witness") body in
    let inserts = List.filter (fun step -> ss "step" step = "query-map-insert") body in
    let shape = match List.length inserts, has_witness with
      | 2, true ->
          transfer := true; guarded := true;
          classify_guarded_rmw_circuit ~transfer:true ~cross_cell
            ~exec_table ~map_desc_id ~uint64_desc ~circuit ()
      | 2, false ->
          transfer := true;
          if cross_cell then
            classify_cross_cell_transfer ~exec_table ~map_desc_id ~uint64_desc ~circuit
          else classify_transfer_circuit ~exec_table ~map_desc_id ~uint64_desc ~circuit
      | _, true -> fail "A guarded transfer requires exactly two ordered map writes"
      | (0 | 1), false when cross_cell ->
          let queries = List.filter (fun step ->
            List.mem (ss "step" step) ["query-map-read"; "query-map-insert"]) body in
          let cell_index = match queries with
            | first :: _ -> nn "cell" first
            | [] -> fail "Cross-cell helper circuit has no map query" in
          if not (List.mem cell_index [0; 1]) then fail "Cross-cell helper cell mismatch";
          let s = classify_circuit ~cell_index ~exec_table ~map_desc_id ~uint64_desc
              ~circuit:helper_circuit () in
          if s = "insert-unit" then fail "Guarded transfer admits no standalone insert";
          Printf.sprintf "cell%d-%s" cell_index s
      | (0 | 1), false ->
          let s = classify_circuit ~cell_index:0 ~exec_table ~map_desc_id ~uint64_desc
            ~circuit:helper_circuit () in
          if s = "insert-unit" then fail "Guarded transfer admits no standalone insert";
          s
      | _ -> fail "Guarded transfer has too many map writes" in
    `Assoc ["compactName", `String (ss "compactName" circuit);
            "queryShape", `String shape]) (ls "circuits" exec) in
  if not !guarded || not !transfer then
    fail "Guarded transfer capability requires a guarded two-write entry";
  `Assoc [
    "id", `String (if cross_cell then guarded_cross_cell_transfer_capability_id
      else guarded_transfer_capability_id);
    (if cross_cell then "cells", `List [`Int 0; `Int 1] else "cell", `Int 0);
    "keyWidth", `Int 32;
    "valueWidth", `Int 8;
    "circuits", `List rows;
  ]

let validate_for_product ~abi ~exec =
  match Direct_executor_template.validate ~abi ~exec with
  | Ok circuits -> Ok (circuits, None)
  | Error scalar_error -> (
      let has_field_map =
        try
          let descriptors = ls "descriptors" exec in
          List.exists (fun d -> ss "compactType" d = enrolled_field_map_compact) descriptors
        with Narrow _ -> false in
      if has_field_map then (
        match Direct_executor_template.validate_field_map_audit ~abi ~exec with
        | Error err -> Error err
        | Ok circuits ->
            if not (opt_in_enabled ()) then
              Error { Direct_executor_template.code = "executor-invalid";
                detail = "Map promotion requires CABOL_MIDNIGHT_MAP_READS=1" }
            else
              try
                let has_witness = List.exists (fun circuit -> List.exists (fun step ->
                  opt "step" step = Some (`String "witness")) (ls "body" circuit))
                  (ls "circuits" exec) in
                let cap = if has_witness then narrow_guarded_field_capability ~abi ~exec
                  else narrow_field_capability ~abi ~exec in
                Ok (circuits, Some cap)
              with Narrow detail ->
                Error { Direct_executor_template.code = "executor-invalid"; detail })
      else (
      let map_result = Direct_executor_template.validate_map_audit ~abi ~exec in
      let rmw_result = Direct_executor_template.validate_map_rmw_audit ~abi ~exec in
      let has_witness = List.exists (fun circuit -> List.exists (fun step ->
        opt "step" step = Some (`String "witness")) (ls "body" circuit))
        (ls "circuits" exec) in
      let has_transfer = List.exists (fun circuit ->
        List.length (List.filter (fun step ->
          opt "step" step = Some (`String "query-map-insert"))
          (ls "body" circuit)) = 2) (ls "circuits" exec) in
      let selected = match map_result with
        | Ok circuits -> Some (circuits, narrow_capability)
        | Error _ -> (match rmw_result with
          | Ok circuits -> Some (circuits,
              if has_witness && has_transfer then (
                if List.length (ls "cells" exec) = 2 then
                  narrow_guarded_transfer_capability ~count:2
                else narrow_guarded_transfer_capability ~count:1)
              else if has_witness then narrow_guarded_rmw_capability
              else if has_transfer then (
                if List.length (ls "cells" exec) = 2 then
                  narrow_cross_cell_transfer_capability
                else narrow_transfer_capability)
              else narrow_rmw_capability)
          | Error _ -> None) in
      match selected with
      | None ->
          let has_map = List.exists (fun d -> opt "kind" d = Some (`String "map"))
            (ls "descriptors" exec) in
          let has_rmw = List.exists (fun c -> List.exists (fun step ->
            opt "step" step = Some (`String "query-map-insert")
            && (match opt "mapWrite" step with
                | Some (`Assoc fields) ->
                    List.assoc_opt "readModifyWrite" fields = Some (`Bool true)
                | _ -> false)) (ls "body" c)) (ls "circuits" exec) in
          if has_map then
            (match (if has_rmw then rmw_result else map_result) with
            | Error error -> Error error
            | Ok _ -> assert false)
          else Error scalar_error
      | Some (circuits, derive) ->
          if not (opt_in_enabled ()) then
            Error { Direct_executor_template.code = "executor-invalid";
              detail = "Map promotion requires CABOL_MIDNIGHT_MAP_READS=1" }
          else
            try Ok (circuits, Some (derive ~abi ~exec))
            with Narrow detail ->
              Error { Direct_executor_template.code = "executor-invalid"; detail }))

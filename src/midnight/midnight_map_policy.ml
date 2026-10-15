exception Narrow of string

let env_var = "CABOL_MIDNIGHT_MAP_READS"
let capability_id = "c1-map-bytes32-uint64-v1"
let rmw_capability_id = "c2-map-rmw-bytes32-uint64-v1"
let enrolled_map_compact = "Map<Bytes<32>, Uint<64>>"
let enrolled_map_key = "Bytes<32>"
let enrolled_map_value = "Uint<64>"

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

let check_descriptors table =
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
      if not (List.mem c [ enrolled_map_key; enrolled_map_value; enrolled_map_compact; "Uint<8>" ])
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

let check_cells ~exec ~map_desc_id =
  let cells = ls "cells" exec in
  if List.length cells <> 1 then fail "Promotion admits exactly one map cell";
  let c = List.hd cells in
  if nn "index" c <> 0 then fail "Promoted map cell must be index 0";
  if ss "descriptor" c <> map_desc_id then fail "Promoted map cell descriptor mismatch";
  (match get "initial" c with
  | `Assoc [ ("kind", `String "map-initial") ] -> ()
  | _ -> fail "Promoted map cell requires the empty-map constructor initial")

let check_abi ~abi =
  let decl =
    match opt "declarationAbi" abi with Some j -> j | None -> fail "Missing declarationAbi"
  in
  let storage = (try ls "storage" decl with Narrow _ -> fail "Missing ledger storage") in
  let ledger = List.filter (fun j -> (try ss "storage" j = "ledger" with Narrow _ -> false)) storage in
  if List.length ledger <> 1 then fail "Promotion admits exactly one ledger cell";
  if ss "compactType" (List.hd ledger) <> enrolled_map_compact
  then fail "Promoted ledger cell is not the enrolled map type";
  let callbacks = (try ls "witnessCallbacks" decl with Narrow _ -> fail "Missing witness callbacks") in
  if callbacks <> [] then fail "Promoted map circuits carry no witnesses";
  let iface =
    match opt "contractInterface" abi with Some j -> j | None -> fail "Missing contract interface"
  in
  let boundary = (try ls "circuits" iface with Narrow _ -> fail "Missing boundary circuits") in
  List.iter
    (fun b ->
      let wits = try ls "witnessCallbacks" b with Narrow _ -> fail "Missing boundary witnesses" in
      if wits <> [] then fail "Promoted map circuits carry no witnesses")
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

let classify_circuit ~exec_table ~map_desc_id ~uint64_desc ~circuit =
  let wtable = wire_table circuit in
  List.iter
    (fun (_, t, _, _) ->
      if not (List.mem t [ enrolled_map_key; enrolled_map_value; enrolled_map_compact ])
      then fail "Circuit wire width is outside the promoted subset")
    wtable;
  let return_type = ss "returnType" circuit in
  if return_type <> enrolled_map_value then fail "Promoted map circuits return the read value";
  if ss "returnDescriptor" circuit <> uint64_desc then fail "Promoted map return width mismatch";
  let inputs = ls "publicInputs" circuit in
  let input_descs = List.map (fun p -> ss "descriptor" p) inputs in
  let input_compacts =
    List.map (fun d -> let c, _ = find_descriptor exec_table d in c) input_descs
  in
  (match input_compacts with
  | [ k ] -> if k <> enrolled_map_key then fail "Promoted map key width mismatch"
  | [ k; v ] ->
      if k <> enrolled_map_key then fail "Promoted map key width mismatch";
      if v <> enrolled_map_value then fail "Promoted map value width mismatch"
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
          if cell <> 0 then fail "Promoted map cell must be index 0";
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

let narrow_capability ~abi ~exec =
  let exec_table = descriptor_table exec in
  let map_desc_id = check_descriptors exec_table in
  let uint64_desc =
    match List.find_opt (fun (_, c, _) -> c = enrolled_map_value) exec_table with
    | Some (id, _, _) -> id
    | None -> fail "Promoted map value width mismatch"
  in
  check_cells ~exec ~map_desc_id;
  check_abi ~abi;
  let circuits = ls "circuits" exec in
  if circuits = [] then fail "Promotion admits at least one map circuit";
  let rows =
    List.map
      (fun circuit ->
        let compact = ss "compactName" circuit in
        let shape = classify_circuit ~exec_table ~map_desc_id ~uint64_desc ~circuit in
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
  check_cells ~exec ~map_desc_id;
  check_abi ~abi;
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
      else classify_circuit ~exec_table ~map_desc_id ~uint64_desc ~circuit in
    `Assoc ["compactName", `String compact; "queryShape", `String shape]) circuits in
  if not !has_rmw then fail "RMW capability requires an RMW entry";
  `Assoc [
    "id", `String rmw_capability_id;
    "cell", `Int 0;
    "keyWidth", `Int 32;
    "valueWidth", `Int 8;
    "circuits", `List rows;
  ]

let validate_for_product ~abi ~exec =
  match Direct_executor_template.validate ~abi ~exec with
  | Ok circuits -> Ok (circuits, None)
  | Error scalar_error -> (
      let map_result = Direct_executor_template.validate_map_audit ~abi ~exec in
      let rmw_result = Direct_executor_template.validate_map_rmw_audit ~abi ~exec in
      let selected = match map_result with
        | Ok circuits -> Some (circuits, narrow_capability)
        | Error _ -> (match rmw_result with
          | Ok circuits -> Some (circuits, narrow_rmw_capability)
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
              Error { Direct_executor_template.code = "executor-invalid"; detail })

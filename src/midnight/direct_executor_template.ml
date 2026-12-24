type error = { code : string; detail : string }
type circuit = { source_name : string; compact_name : string; classification : string }
module Names = Set.Make(String)
exception Invalid of string
let fail s = raise (Invalid s)
let obj = function `Assoc xs -> xs | _ -> fail "Expected object"
let get k j = match List.assoc_opt k (obj j) with Some x -> x | None -> fail ("Missing " ^ k)
let opt k j = List.assoc_opt k (obj j)
let str = function `String s -> s | _ -> fail "Expected string"
let ss k j = str (get k j)
let num = function `Int n -> n | _ -> fail "Expected integer"
let nn k j = num (get k j)
let list = function `List xs -> xs | _ -> fail "Expected array"
let ls k j = list (get k j)
let same a b = if a <> b then fail "Inconsistent ABI and execution metadata"
let unique xs = if List.length xs <> List.length (List.sort_uniq String.compare xs) then fail "Duplicate name"
let name s =
  if s = "" || not (String.for_all (function 'a'..'z'|'A'..'Z'|'0'..'9'|'_'|'-' -> true | _ -> false) s)
     || List.mem s ["__proto__";"constructor";"prototype"] then fail "Unsafe identifier"
(* Wire ids travel as JSON strings only and never become JS identifiers.
   The emitter renders stale-duplication wires as "<wire>_dup_<n>"
   (exec_ir_emit dup_emitted_row), which [name] already accepts; [wire_id]
   additionally accepts the "<base>#<n>" shape with a numeric suffix (and
   refuses any other '#' use), as pinned by the stale-dup test. *)
let wire_id s =
  match String.split_on_char '#' s with
  | [base; suffix] when base <> "" && suffix <> "" ->
      name base;
      if not (String.for_all (function '0'..'9' -> true | _ -> false) suffix)
      then fail "Unsafe wire identifier"
  | [single] -> name single
  | _ -> fail "Unsafe wire identifier"
let rec json_safe = function
  | `Assoc xs -> unique (List.map fst xs); List.iter (fun (k,v) -> if List.mem k ["__proto__";"constructor";"prototype"] then fail "Unsafe object key"; json_safe v) xs
  | `List xs -> List.iter json_safe xs
  | `Float _ | `Intlit _ -> fail "Unsupported numeric JSON value"
  | _ -> ()
let identity =
  `Assoc ["name",`String Midnight_js_package.executor_name;
          "version",`String Midnight_js_package.executor_version;
          "digestSha256",`String (Cabol_common.Sha256.hex_string
             (String.concat "" (List.map snd Midnight_js_package.executor_sources)))]
let required_assets c = if c.classification = "provable" then
    ["zkir/"^c.compact_name^".bzkir"; "keys/"^c.compact_name^".prover"; "keys/"^c.compact_name^".verifier"] else []
let circuit_json c = `Assoc ["sourceName",`String c.source_name;"compactName",`String c.compact_name;
  "class",`String c.classification; "requiredAssets",`List(List.map (fun p->`String p) (required_assets c))]
let canonical_exec_ir_text text =
  (* Yojson accepts comments. Only its parsed data crosses into generated code,
     through standard JSON serialization. Retain the compiler's deterministic
     pretty layout for existing bundles. *)
  Yojson.Safe.pretty_to_string ~std:true (Yojson.Safe.from_string text) ^ "\n"
let render ~contract_name ~exec_ir_text ~circuits =
  let exec_ir_json = canonical_exec_ir_text exec_ir_text in
  Midnight_js_package.assemble_index_js ~contract_name ~exec_ir_json
    ~exec_ir_digest:(Cabol_common.Sha256.hex_string exec_ir_text)
    ~pure_circuits:(List.filter_map(fun c->if c.classification="pure" then Some c.compact_name else None) circuits)
    ~provable_circuits:(List.filter_map(fun c->if c.classification="provable" then Some c.compact_name else None) circuits)
let decimal s =
  if s = "" || (String.length s > 1 && s.[0]='0') || not(String.for_all(function '0'..'9'->true|_->false) s) then fail "Expected canonical unsigned decimal string";
  Z.of_string s
let hex s = if String.length s mod 2 <> 0 || not(String.for_all(function '0'..'9'|'a'..'f'->true|_->false) s) then fail "Invalid lowercase byte string"
let bounded n maximum = if n < 0 || n > maximum then fail "Scalar size is outside supported limits"
let vector_element_type text =
  let prefix = "Vector<" in
  if String.starts_with ~prefix text && String.length text > String.length prefix
     && text.[String.length text - 1] = '>' then
    Some (String.sub text (String.length prefix)
      (String.length text - String.length prefix - 1) |> String.trim)
  else None
let vector_kind = function
  | "Boolean" -> "boolean"
  | "Field" -> "field"
  | typ when String.starts_with ~prefix:"Uint<" typ -> "uint"
  | typ when String.starts_with ~prefix:"Bytes<" typ -> "bytes"
  | _ -> fail "Unsupported vector element type"
let scalar text =
  if text="Boolean" || text="Field" then text
  else let parameter prefix =
    let p=String.length prefix in
    if String.length text > p+2 && String.sub text 0 p=prefix && text.[p]='<' && text.[String.length text-1]='>' then
      int_of_string_opt(String.sub text (p+1) (String.length text-p-2)) else None in
    match parameter "Uint",parameter "Bytes" with
    | Some n,_ when n>0 && n<=64 && n mod 8=0 -> text
    | _,Some n when n>=0 && n<=524287 -> text
    | _ -> fail "Unsupported scalar or composite type"
let rec value typ j =
  let kind = ss "kind" j in
  if typ="Boolean" then (same kind "boolean"; match get "value" j with `Bool _ -> ()|_->fail "Expected boolean")
  else if vector_element_type typ <> None then (
    same kind "vector";
    let values = ls "values" j in
    same (List.length values) 2;
    let element = Option.get (vector_element_type typ) in
    List.iter (value element) values)
  else if typ="Field" then (
    if kind<>"field" && kind<>"uint" then fail "Expected field";
    let n=decimal(ss "value" j) in
    if Z.compare n (Z.of_string Field_policy.modulus)>=0 then fail "Field outside modulus")
  else if String.starts_with ~prefix:"Uint<" typ then (
    same kind "uint"; let bits=int_of_string(String.sub typ 5 (String.length typ-6)) in
    if Z.numbits(decimal(ss "value" j))>bits then fail "Integer outside declared range")
  else (same kind "bytes"; let h=ss "hex" j in hex h;
        same (String.length h/2) (int_of_string(String.sub typ 6 (String.length typ-7))))
(* Structural-shape check for the enrolled C1 audit spelling
   [Map<Bytes<32>, Uint<64>>] only: descriptor key/value refs, ABI map
   boundaries, empty-map constructor initials and query-map step shapes.
   Anything else fails closed, and [validate] refuses every map spelling.
   This checks shape, not exact code-owned C1 circuit/artifact enrollment
   (Rust owner) and never promotes maps. There is no environment-flag
   bypass: the audit path runs only when called explicitly. *)
let enrolled_map_compact = "Map<Bytes<32>, Uint<64>>"
let enrolled_map_key = "Bytes<32>"
let enrolled_map_value = "Uint<64>"
let enrolled_field_map_compact = "Map<Bytes<32>, Field>"
let enrolled_field_map_key = "Bytes<32>"
let enrolled_field_map_value = "Field"
let is_map_compact text =
  String.length text > 4 && String.sub text 0 4 = "Map<"
let map_initial = function
  | `Assoc [ ("kind", `String "map-initial") ] -> ()
  | _ -> fail "Map cells require the empty-map constructor initial"

let validate_inner ~map_audit ~map_rmw ~field_map_audit ~abi ~exec = try
  let active_map_compact = if field_map_audit then enrolled_field_map_compact else enrolled_map_compact in
  let active_map_key = if field_map_audit then enrolled_field_map_key else enrolled_map_key in
  let active_map_value = if field_map_audit then enrolled_field_map_value else enrolled_map_value in
  json_safe abi; json_safe exec;
  same (ss "format" abi) "cabol-midnight-abi"; same (nn "version" abi) 1;
  same (nn "abiSchemaVersion" abi) 3;
  if not(List.mem(ss "backendMode" abi)["direct-zkir";"official-direct-zkir"]) then fail "ABI backend is not direct ZKIR";
  same (ss "format" exec) "cabol-midnight-exec-ir"; same (nn "execIrVersion" exec) 1;
  same (ss "runtime" (get "costModel" exec)) "@midnight-ntwrk/compact-runtime@0.16.0";
  same (ss "target" abi) "MIDNIGHT-ZKIR-V1"; same (ss "target" exec) "MIDNIGHT-ZKIR-V1";
  same (ss "contract" abi) (ss "contract" exec); name(ss "contract" exec);
  same (ss "compactContract" abi) (ss "compactContract" exec); name(ss "compactContract" exec);
  same (ss "status" exec) "ready";
  let decl=get "declarationAbi" abi in same (nn "version" decl) 3;
  let descriptors=ls "descriptors" exec in
  unique(List.map (ss "id") descriptors);
  let pending_maps = ref [] in
  let pending_vectors = ref [] in
  let types=List.map(fun d->
    let id=ss "id" d and ccompact=ss "compactType" d in
    let typ =
      if vector_element_type ccompact <> None then ccompact
      else if map_audit && ccompact = active_map_compact then ccompact
      else if map_audit && is_map_compact ccompact then fail "Map shape is outside the enrolled audit subset"
      else scalar ccompact in
    name id;
    (match ss "kind" d with
     | "uint" -> let n=nn "bits" d in bounded n 64; if n=0 || n mod 8<>0 then fail "Invalid uint width";
       same typ (Printf.sprintf "Uint<%d>" n); same (decimal(ss "max" d)) Z.(pred(shift_left one n))
     | "bytes" -> let n=nn "length" d in bounded n 524287; same typ (Printf.sprintf "Bytes<%d>" n)
     | "boolean" -> same typ "Boolean"
     | "field" -> same typ "Field"
     | "vector" ->
       if vector_element_type ccompact <> Some "Uint<64>" then fail "Unsupported vector shape";
       same (nn "length" d) 2;
       pending_vectors := (id,d) :: !pending_vectors
     | "map" ->
       if not map_audit then fail "Unsupported descriptor";
       same ccompact active_map_compact;
       List.iter(fun k->match opt k d with None|Some `Null->()|_->fail "Map descriptor carries scalar fields") ["bits";"max";"length"];
       pending_maps:=(id,d)::!pending_maps
     | _ -> fail "Unsupported descriptor"); id,typ) descriptors in
  let descriptor id = match List.assoc_opt id types with Some t->t|None->fail "Unknown descriptor" in
  let dtype j=descriptor(ss "descriptor" j) in
  List.iter(fun (id,d)->
    let ref_type role expected =
      match opt role d with
      | Some (`Assoc kv) ->
        let rid=(match List.assoc_opt "descriptor" kv with Some (`String s)->s|_->fail "Map descriptor is missing its key/value reference") in
        (match List.assoc_opt "compactType" kv with Some (`String ct)->same ct expected|_->fail "Map descriptor is missing its key/value type");
        same (descriptor rid) expected
      | _ -> fail "Map descriptor is missing its key/value reference" in
    ignore id;
    ref_type "key" active_map_key; ref_type "value" active_map_value) !pending_maps;
  List.iter(fun (id,d)->
    ignore id;
    let element = match opt "element" d with
      | Some (`Assoc fields) -> `Assoc fields
      | _ -> fail "Vector descriptor is missing its element type" in
    let element_type = Option.get (vector_element_type (ss "compactType" d)) in
    same (ss "compactType" element) element_type;
    same (descriptor (ss "descriptor" element)) element_type;
    same (ss "kind" (List.find(fun row->ss "id" row=ss "descriptor" element) descriptors)) (vector_kind element_type)
    ) !pending_vectors;
  let map_boundary j =
    same (ss "compactType" j) active_map_compact;
    same (ss "boundaryKind" j) "map";
    List.iter(fun k->match opt k j with None|Some `Null ->()|_->fail "Composite boundary unsupported") ["occursCount";"vectorElementType"];
    List.iter(fun k->match opt k j with None|Some `Null ->()|_->fail "Map boundary carries scalar width") ["exactByteLength";"byteLengthPolicy";"minimumInteger"];
    (match opt "mapOf" j with
     | Some (`Assoc kv) ->
       (match List.assoc_opt "key_type" kv with Some (`String "BYTESTRING")->()|_->fail "Map declaration key is not BYTESTRING");
       if field_map_audit then
         (match List.assoc_opt "value_type" kv with Some (`String "DATA")->()|_->fail "Map declaration value is not DATA")
       else
         (match List.assoc_opt "value_type" kv with Some (`String "INTEGER")->()|_->fail "Map declaration value is not INTEGER")
     | _ -> fail "Map boundary is missing its map declaration");
    (match opt "mapBoundary" j with
     | Some (`Assoc kv) ->
       let key_j = match List.assoc_opt "key" kv with Some (`Assoc pkv)->`Assoc pkv|_->fail "Map boundary is missing its key boundary" in
       let value_j = match List.assoc_opt "value" kv with Some (`Assoc pkv)->`Assoc pkv|_->fail "Map boundary is missing its value boundary" in
       same (ss "compactType" key_j) active_map_key;
       same (ss "boundaryKind" key_j) "bytes";
       same (get "exactByteLength" key_j) (`Int 32);
       same (ss "byteLengthPolicy" key_j) "exact";
       (match opt "mapType" key_j with Some (`String "BYTESTRING")->()|_->fail "Map key is not BYTESTRING");
       if field_map_audit then (
         same (ss "compactType" value_j) active_map_value;
         same (ss "boundaryKind" value_j) "field";
         (match opt "mapType" value_j with Some (`String "DATA")->()|_->fail "Map value is not DATA");
         (match opt "fieldPayloadKind" value_j with Some (`String "raw-data")->()|_->fail "Field map value payload is not raw-data");
         (match opt "fieldPayloadShape" value_j with Some (`String "non-empty-data-payload")->()|_->fail "Field map value payload shape is not non-empty-data-payload");
         List.iter(fun k->match opt k value_j with None|Some `Null->()|_->fail "Field map value carries a scalar width") ["fieldRangePolicy";"fieldMinimumInteger";"fieldMaximumInteger";"fieldModulus";"exactByteLength";"byteLengthPolicy";"minimumInteger"]
       ) else (
         same (ss "compactType" value_j) active_map_value;
         same (ss "boundaryKind" value_j) "uint";
         same (get "minimumInteger" value_j) (`Int 0);
         (match opt "exactByteLength" value_j with None|Some `Null->()|_->fail "Map value carries byte width");
         (match opt "byteLengthPolicy" value_j with None|Some `Null->()|_->fail "Map value carries byte policy");
         (match opt "mapType" value_j with Some (`String "INTEGER")->()|_->fail "Map value is not INTEGER"))
     | _ -> fail "Map boundary is missing its key/value boundary");
    active_map_compact in
  let check_boundary ?(allow_vector=false) j =
    if map_audit && ss "compactType" j = active_map_compact then map_boundary j
    else if vector_element_type (ss "compactType" j) <> None then (
      if not allow_vector then fail "Vector boundary is outside the enrolled subset";
      let typ = ss "compactType" j in
      let element = Option.get (vector_element_type typ) in
      if element <> "Uint<64>" then fail "Unsupported vector shape";
      same (ss "boundaryKind" j) "vector";
      same (ss "vectorElementType" j) element;
      same (ss "vectorElementKind" j) "uint";
      same (nn "occursCount" j) 2;
      List.iter(fun k->match opt k j with None|Some `Null->()|_->fail "Composite boundary unsupported") ["mapOf";"mapBoundary";"exactByteLength";"byteLengthPolicy";"minimumInteger"];
      typ)
    else
    let typ=scalar(ss "compactType" j) in
    if typ="Field" && (opt "fieldPayloadKind" j=Some(`String "raw-data") || opt "usage" j=Some(`String "DATA")) then (
      if field_map_audit then (
        (match opt "fieldPayloadShape" j with Some (`String "non-empty-data-payload")->()|_->fail "Field payload shape is outside the enrolled audit subset");
        List.iter(fun k->match opt k j with None|Some `Null->()|_->fail "Field range policy is outside the enrolled audit subset") ["fieldRangePolicy";"fieldMinimumInteger";"fieldMaximumInteger";"fieldModulus"])
      else fail "Raw data Field boundaries are unsupported");
    if String.starts_with ~prefix:"Bytes<" typ then (
      let width=int_of_string(String.sub typ 6(String.length typ-7)) in
      same(get "exactByteLength" j)(`Int width);
      if not(List.mem(ss "byteLengthPolicy" j)["exact";"max"]) then fail "Invalid byte boundary policy");
    List.iter(fun k->match opt k j with None|Some `Null ->()|_->fail "Composite boundary unsupported") ["occursCount";"mapOf";"vectorElementType"];
    (match opt "boundaryKind" j with Some (`String k) ->
       same k (if typ="Boolean" then "boolean" else if typ="Field" then "field" else if String.starts_with ~prefix:"Uint" typ then "uint" else "bytes") |_->fail "Missing boundary kind");
    typ in
  let storage=ls "storage" decl in
  unique(List.map (ss "compactName") storage);
  let vector_storage = List.filter (fun row -> vector_element_type (ss "compactType" row) <> None) storage in
  if List.length vector_storage > 1 then fail "Only one fixed vector declaration is enrolled";
  List.iter(fun j->name(ss "compactName" j);
    ignore(check_boundary ~allow_vector:(ss "storage" j = "linkage") j)) storage;
  let cells=ls "cells" exec in
  if List.length cells>256 then fail "Ledger exceeds the installed cell index type";
  if cells<>[] then same(descriptor "dcell") "Uint<8>";
  List.iteri(fun index c->same (nn "index" c) index; let typ=dtype c in
    if map_audit && typ=active_map_compact then map_initial (get "initial" c) else value typ (get "initial" c)) cells;
  let ledger=List.filter(fun j->ss "storage" j="ledger") storage in
  same (List.map(ss "compactName") ledger) (List.map(ss "compactName") cells);
  List.iter2(fun a c->same (ss "compactType" a) (dtype c);same (ss "sourceName" a) (ss "name" c)) ledger cells;
  let callbacks=ls "witnessCallbacks" decl in
  unique(List.map(ss "compactName") callbacks);
  List.iter(fun w->name(ss "compactName" w);ignore(scalar(ss "returnType" w));
    if opt "returnFieldPayloadKind" w=Some(`String "raw-data") || opt "returnUsage" w=Some(`String "DATA") then fail "Raw data witness result is unsupported";
    List.iter(fun a->ignore(check_boundary a)) (ls "arguments" w)) callbacks;
  let entries=ls "entries" decl and circuits=ls "circuits" exec in
  let boundary_circuits=ls "circuits" (get "contractInterface" abi) in
  let sorted_names xs=List.sort String.compare (List.map(ss "compactName") xs) in
  unique(List.map(ss "compactName") circuits); unique(List.map(fun c->String.uppercase_ascii(ss "sourceName" c)) circuits);
  unique(List.map(ss "compactName") entries);unique(List.map(ss "compactName") boundary_circuits);
  same (sorted_names entries) (sorted_names circuits);same (sorted_names boundary_circuits) (sorted_names circuits);
  let find n rows=match List.find_opt(fun r->ss "compactName" r=n) rows with Some r->r|None->fail "Missing matching ABI row" in
  let checked=List.map(fun c->
    let source_name=ss "sourceName" c and compact_name=ss "compactName" c in name source_name;name compact_name;
    same (ss "status" c) "ready";same(get "unavailable" c) `Null;
    let entry=find compact_name entries and boundary=find compact_name boundary_circuits in
    if opt "returnFieldPayloadKind" entry=Some(`String "raw-data") || opt "returnUsage" entry=Some(`String "DATA") then fail "Raw data circuit result is unsupported";
    same (ss "sourceName" entry) source_name;same(ss "sourceName" boundary) source_name;
    same(ss "returnType" entry) (ss "returnType" c);
    let wires=ls "wires" c in unique(List.map(ss "id") wires);
    let wiretypes=List.map(fun w->let id=ss "id" w and t=dtype w in
      wire_id id;same(ss "type" w) t;
      (match get "constant" w with `Null->()|j->
        if map_audit && t=active_map_compact then fail "Map wires carry no constant" else value t j);id,t) wires in
    let wt id=match List.assoc_opt id wiretypes with Some t->t|None->fail "Unknown execution wire" in
    let ref_type j=wt(ss "wire" j) in
    let vector_length wire_id =
      let wire = List.find (fun row -> ss "id" row = wire_id) wires in
      let vector_descriptor = List.find (fun row ->
        ss "id" row = ss "descriptor" wire) descriptors in
      if ss "kind" vector_descriptor <> "vector" then fail "Index receiver is not a vector";
      nn "length" vector_descriptor
    in
    let public=ls "publicInputs" c and args=ls "publicArgs" entry in
    same(List.length public)(List.length args);
    let vector_args = List.filter (fun row -> vector_element_type (ss "compactType" row) <> None) args in
    if vector_args <> [] && (List.length vector_args <> 1 || List.length args <> 1) then
      fail "A fixed vector must be the entry's only public argument";
    List.iteri(fun i p->same(nn "order" p)i;let a=List.nth args i in
      same(ss "compactName" p)(ss "compactName" a);same(ss "name" p)(ss "sourceName" a);
      same(dtype p)(check_boundary ~allow_vector:true a);same(dtype p)(wt(ss "wire" p));
      if map_audit && dtype p=active_map_compact then fail "Map public inputs are outside the enrolled audit subset";
      let wire=List.find(fun w->ss "id" w=ss "wire" p)wires in
      same(get "role" wire)(`String "public-input");same(get "constant" wire)`Null) public;
    same (List.map (ss "compactName") (ls "publicInputs" boundary)) (List.map (ss "compactName") public);
    let interface_public = ls "publicInputs" boundary in
    same (List.length interface_public) (List.length public);
    List.iter2(fun p b ->
      same (ss "compactName" p) (ss "compactName" b);
      same (dtype p) (check_boundary ~allow_vector:true b);
      match vector_element_type (ss "compactType" b) with
      | Some _ -> same (nn "occursCount" b) 2
      | None -> ()) public interface_public;
    let return_type=ss "returnType" c in
    if vector_element_type return_type <> None then fail "Vector results are outside the enrolled subset";
    (if return_type="[]" then same(get "returnDescriptor" c) `Null
     else same(descriptor(ss "returnDescriptor" c))(scalar return_type));
    let query=ref false and witnesses=ref [] in
    let uint_literals = Hashtbl.create 8 in
    let rec expression e = match ss "kind" e with
      | "reference" -> ref_type e
      | "uint-literal" -> ignore(decimal(ss "value" e)); "uint-literal"
      | "boolean-literal" -> (match get "value" e with `Bool _->"Boolean"|_->fail "Invalid boolean literal")
      | "bytes-literal" -> let h=ss "hex" e in hex h;Printf.sprintf "Bytes<%d>" (String.length h/2)
      | "pad-bytes" -> let n=nn "width" e in bounded n 524287;let t=ref_type(get "value" e) in
        if not(String.starts_with ~prefix:"Bytes<" t) then fail "Pad requires bytes";
        let input_width=int_of_string(String.sub t 6(String.length t-7)) in
        if n<input_width then fail "Pad width is smaller than its input byte width";
        Printf.sprintf "Bytes<%d>" n
      | "bytes-concat" -> let n=List.fold_left(fun n p->let t=ref_type p in
          if not(String.starts_with ~prefix:"Bytes<" t) then fail "Concat requires bytes";
          n+int_of_string(String.sub t 6 (String.length t-7))) 0 (ls "parts" e) in bounded n 524287;Printf.sprintf "Bytes<%d>" n
      | "slice" -> let t=ref_type(get "source" e) in
        if not(String.starts_with ~prefix:"Bytes<" t) then fail "Slice requires bytes";
        let size=int_of_string(String.sub t 6(String.length t-7)) in
        let off=nn "offset" e and n=nn "width" e in bounded off size;bounded n (size-off);Printf.sprintf "Bytes<%d>" n
      | "index-access" ->
        let receiver = get "receiver" e and index = get "index" e in
        let receiver_wire = ss "wire" receiver in
        let receiver_type = ref_type receiver in
        let element = match vector_element_type receiver_type with
          | Some element -> element | None -> fail "Index receiver is not a vector" in
        same element "Uint<64>";
        same (ref_type index) "Uint<64>";
        let length = nn "length" e in
        same length 2;
        same (vector_length receiver_wire) length;
        let index_wire = ss "wire" index in
        (match Hashtbl.find_opt uint_literals index_wire with
         | Some index when Z.compare index Z.zero >= 0 && Z.compare index (Z.of_int length) < 0 -> ()
         | Some _ -> fail "Fixed vector index is outside its declared range"
         | None -> fail "Dynamic vector indexing is outside the enrolled subset");
        element
      | "binary-op" -> let l=ref_type(get "left" e) and r=ref_type(get "right" e) in same l r;
        if map_audit && (l=active_map_compact || r=active_map_compact) then fail "Map values never flow through scalar operators";
        (match (match opt "operatorKind" e with
          | None|Some `Null->ss "operator" e
          | Some (`String s)->s
          | Some _->fail "Operator kind must be null or a supported string") with
         | "equal"|"=="|"not-equal"|"!=" -> "Boolean"
         | "greater-than"|">" -> if not(String.starts_with ~prefix:"Uint<" l) then fail "Comparison requires uint";"Boolean"
         | "less-than"|"<" -> if not(String.starts_with ~prefix:"Uint<" l) then fail "Comparison requires uint";"Boolean"
         | "and"|"&&"|"or"|"||" ->same l "Boolean";"Boolean"
         | "add"|"+" -> if not(String.starts_with ~prefix:"Uint<" l) then fail "Addition requires uint";l
         | ("subtract"|"-") when map_rmw -> if not(String.starts_with ~prefix:"Uint<" l) then fail "Subtraction requires uint";l
         | _->fail "Unsupported binary operator")
      | "unary-op" ->same(ss "operator" e) "!";same(ref_type(get "operand" e)) "Boolean";"Boolean"
      | "conditional" ->same(ref_type(get "condition" e)) "Boolean";let t=ref_type(get "then" e) in same t(ref_type(get "else" e));
        if map_audit && t=active_map_compact then fail "Map values never flow through conditionals";t
      | "persistent-hash" ->List.iter(fun p->same(dtype p)(ref_type p)) (ls "inputs" e);
        List.iter(fun p->if map_audit && ref_type p=active_map_compact then fail "Map values never flow through hashing") (ls "inputs" e);"Bytes<32>"
      | _->fail "Unsupported expression"
    and steps body = List.iter(fun s->match ss "step" s with
      | "eval" -> let t=expression(get "expr" s) and dest=wt(ss "into" s) in
        if t="uint-literal" then (
          let literal = get "value" (get "expr" s) in
          value dest (`Assoc["kind",`String "uint";"value",literal]);
          Hashtbl.replace uint_literals (ss "into" s) (decimal (ss "value" (get "expr" s))))
        else same t dest
      | "query-read"|"query-write" as op -> query:=true; let i=nn "cell" s in
        if i<0 || i>=List.length cells then fail "Unknown ledger cell";
        let scalar_type = dtype s in
        if scalar_type = active_map_compact || is_map_compact scalar_type then
          fail "Scalar ledger codecs cannot carry map state";
        same scalar_type (dtype(List.nth cells i));same scalar_type (wt(ss (if op="query-read" then "into" else "valueWire") s))
      | "query-map-read"|"query-map-insert" as op ->
        if not map_audit then fail "Unsupported execution step";
        query:=true; let i=nn "cell" s in
        if i<0 || i>=List.length cells then fail "Unknown ledger cell";
        same (ss "descriptor" s) (ss "descriptor" (List.nth cells i));
        same (dtype s) active_map_compact;
        same (wt (ss "keyWire" s)) active_map_key;
        (* Broad structural/type audit only: exact C1 query-shape parity
           (argument order, shared key root, return-descriptor identity, and
           single-cell invariants) is enforced downstream by
           Midnight_map_policy.classify_field_circuit and
           runtime/midnight/map-capability.mjs on the product route. *)
        if op="query-map-read" then (
          same (wt (ss "into" s)) active_map_value)
        else (
          same (wt (ss "valueWire" s)) active_map_value;
          (match get "disclosure" s with `Bool true->()|_->fail "Map insert requires disclosure=true");
          match opt "mapWrite" s with
          | Some (`Assoc kv) ->
            (match List.assoc_opt "operation" kv, List.assoc_opt "readModifyWrite" kv with
             | Some (`String "insert"), Some (`Bool false) -> ()
             | (Some (`String "add") | Some (`String "subtract")), Some (`Bool true) when map_rmw -> ()
             | _ -> fail "Map audit admits only enrolled write operations")
          | _ -> fail "Map insert needs its write semantics")
      | "witness" -> let target=ss "compactTarget" s in witnesses:=target::!witnesses;
        let w=find target callbacks in same(ss "returnType" s)(ss "returnType" w);
        same(descriptor(ss "returnDescriptor" s))(ss "returnType" w);same(wt(ss "into" s))(ss "returnType" w);
        let actual=ls "args" s and expected=ls "arguments" w in same(List.length actual)(List.length expected);
        List.iter2(fun a b->let t=ref_type a in
          if map_audit && t=active_map_compact then fail "Map values never flow through witnesses";same t(check_boundary b)) actual expected
      | "if" ->same(wt(ss "conditionWire" s)) "Boolean";steps(ls "then" s);steps(ls "else" s)
      | "assign" ->same(wt(ss "targetWire" s))(wt(ss "valueWire" s));
        if map_audit && wt(ss "targetWire" s)=active_map_compact then fail "Map cells move only through map operations";
        (match get "disclosure" s with `Bool _->()|_->fail "Invalid disclosure flag")
      | "return" ->(match get "wire" s with `Null->same return_type "[]"|`String w->same(wt w)return_type|_->fail "Invalid return wire");
        (match opt "descriptor" s with None|Some `Null->()|Some id->same(descriptor(str id))return_type)
      | "fail" ->ignore(ss "code" s);
        (* [reason] is optional on a fail step: absent or null is valid,
           a string is valid, any other shape is rejected. *)
        (match opt "reason" s with None|Some `Null|Some (`String _)->()|Some _->fail "Invalid fail reason")
      | _->fail "Unsupported execution step") body in
    steps(ls "body" c);
    (* Definite assignment is independent of wire-table membership: a declared
       wire is not a value until its input, constant, or defining step runs. *)
    let initial=List.fold_left(fun bound w->
      if get "constant" w<>`Null && get "role" w<>`String "ledger" then Names.add(ss "id" w)bound else bound)
      (List.fold_left(fun bound p->Names.add(ss "wire" p)bound)Names.empty public)wires in
    let read_wire bound id=if not(Names.mem id bound) then fail "Execution reads an unbound wire" in
    let rec read_refs bound=function
      | `Assoc fields->List.iter(fun(k,v)->if k="wire" then read_wire bound(str v) else read_refs bound v)fields
      | `List xs->List.iter(read_refs bound)xs|_->() in
    let ledger_map_wire id =
      map_audit
      && List.assoc_opt id wiretypes = Some active_map_compact
      && (match List.find_opt(fun w->ss "id" w=id) wires with
          | Some w -> get "role" w = `String "ledger"
          | None -> false) in
    let rec flow bound=function
      | []->bound,false
      | step::rest->
        let bind key=flow(Names.add(ss key step)bound)rest in
        match ss "step" step with
        | "eval"->
          (* A reference to a ledger-map wire binds the non-readable cell
             marker without reading a value; every other eval reads. *)
          (match get "expr" step with
           | `Assoc fields when List.assoc_opt "kind" fields = Some (`String "reference") -> (
             match List.assoc_opt "wire" fields with
             | Some (`String w) when ledger_map_wire w -> ()
             | _ -> read_refs bound (get "expr" step))
           | _ -> read_refs bound (get "expr" step));
          bind "into"
        | "query-read"->bind "into"
        | "query-write"->read_wire bound(ss "valueWire" step);flow bound rest
        | "query-map-read"->read_wire bound(ss "keyWire" step);bind "into"
        | "query-map-insert"->read_wire bound(ss "keyWire" step);read_wire bound(ss "valueWire" step);flow bound rest
        | "witness"->List.iter(read_refs bound)(ls "args" step);bind "into"
        | "assign"->read_wire bound(ss "valueWire" step);bind "targetWire"
        | "fail"->bound,true
        | "return"->(match get "wire" step with `Null->()|j->read_wire bound(str j));bound,true
        | "if"->read_wire bound(ss "conditionWire" step);
          let yes,yes_end=flow bound(ls "then" step) and no,no_end=flow bound(ls "else" step) in
          if yes_end && no_end then bound,true
          else flow (if yes_end then no else if no_end then yes else Names.inter yes no) rest
        | _->fail "Unsupported execution step" in
    let _,terminated=flow initial(ls "body" c) in
    if not terminated then fail "Circuit can end without a return or rejection";
    same(List.sort_uniq String.compare !witnesses)
      (List.sort_uniq String.compare(List.map(ss "compactName")(ls "witnessCallbacks" boundary)));
    List.iter(fun w->let declared=find(ss "compactName" w)callbacks in
      same(ss "returnType" w)(ss "returnType" declared);
      same(List.map check_boundary(ls "arguments" w))(List.map check_boundary(ls "arguments" declared)))
      (ls "witnessCallbacks" boundary);
    let classification=if !query then "provable" else if !witnesses<>[] then "witness-runtime" else "pure" in
    let surface=match classification with "provable"->"provable-zkir"|"pure"->"pure-runtime"|_->"impure-witness-runtime" in
    same(ss "proofSurface" boundary) surface;same(get "proofRequired" boundary)(`Bool(!query));
    {source_name;compact_name;classification}) circuits in
  Ok checked
with Invalid detail -> Error {code="executor-invalid";detail}
   | Invalid_argument _ | Failure _ -> Error {code="executor-invalid";detail="Invalid scalar metadata"}

let validate ~abi ~exec = validate_inner ~map_audit:false ~map_rmw:false ~field_map_audit:false ~abi ~exec
let validate_map_audit ~abi ~exec = validate_inner ~map_audit:true ~map_rmw:false ~field_map_audit:false ~abi ~exec
let validate_map_rmw_audit ~abi ~exec = validate_inner ~map_audit:true ~map_rmw:true ~field_map_audit:false ~abi ~exec
let validate_field_map_audit ~abi ~exec = validate_inner ~map_audit:true ~map_rmw:false ~field_map_audit:true ~abi ~exec

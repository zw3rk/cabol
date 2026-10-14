type declaration_id = { frontend : string; ordinal : int }
type span = { filename : string; line_start : int; col_start : int; line_end : int; col_end : int }
type value_type = Bytes32 | Uint64 | Map_bytes32_uint64 | Unit
type storage = Public_ledger | Public_argument
type initial_value = Empty_map | No_initial_value
type declaration = { id : declaration_id; name : string; value_type : value_type; storage : storage; initial_value : initial_value; span : span }
type expression = Reference of declaration_id * span | Uint64_literal of string * span | Map_read of { map : declaration_id; key : expression; span : span }
type statement = Insert_disclosed of { map : declaration_id; key : expression; value : expression; span : span } | Return_uint64 of { value : expression; span : span }
type entry = { id : declaration_id; name : string; arguments : declaration_id list; effects : statement list; result_type : value_type; span : span }
type contract = { frontend : string; name : string; map : declaration_id; declarations : declaration list; entries : entry list; span : span }
type diagnostic = { code : string; message : string; span : span }
type checked = Checked of contract
let map_type_format_id = "cabol-midnight-map-input-v1"
let contract (Checked c) = c
let check c =
  let errors = ref [] in
  let fail span code message = errors := {code;message;span} :: !errors in
  let valid_span s = s.filename <> "" && s.line_start >= 1 && s.line_end >= s.line_start && s.col_start >= 0 && s.col_end >= 0 && (s.line_start < s.line_end || s.col_start <= s.col_end) in
  let span s = if not (valid_span s) then fail s "MIDNIGHT-SPAN" "Source span must identify an original file and ordered line/column range" in
  let id s i = span s; if i.frontend <> c.frontend || i.ordinal < 0 then fail s "MIDNIGHT-DECLARATION-ID" "Declaration ID must belong to this frontend and have a non-negative ordinal" in
  let name s n =
    span s;
    let first = function 'A'..'Z'|'a'..'z'|'_' -> true | _ -> false in
    let rest = function 'A'..'Z'|'a'..'z'|'0'..'9'|'_'|'-' -> true | _ -> false in
    if n="" || not(first n.[0] && String.for_all rest n) then
      fail s "MIDNIGHT-NAME" "Names must use letters, digits, underscore or hyphen and start with a letter or underscore" in
  span c.span;
  if c.frontend = "" then fail c.span "MIDNIGHT-FRONTEND" "Frontend identity is required";
  name c.span c.name;
  let ids = List.map (fun d -> id d.span d.id; name d.span d.name; d.id) c.declarations @ List.map(fun e->id e.span e.id;name e.span e.name;e.id)c.entries in
  if List.length (List.sort_uniq compare ids) <> List.length ids then fail c.span "MIDNIGHT-DECLARATION-ID" "Declaration and entry IDs must be unique";
  let compact_name = Midnight_ir.compact_name_of_identifier in
  let declaration_names=List.map(fun d->compact_name d.name)c.declarations in
  let entry_names=List.map(fun e->compact_name e.name)c.entries in
  if List.length(List.sort_uniq String.compare declaration_names)<>List.length declaration_names
     || List.length(List.sort_uniq String.compare entry_names)<>List.length entry_names then
    fail c.span "MIDNIGHT-NAME-COLLISION" "Native declaration and entry names must be unique";
  if List.length(List.sort_uniq String.compare (List.map String.uppercase_ascii (List.map(fun e->e.name)c.entries)))<>List.length c.entries then
    fail c.span "MIDNIGHT-ENTRY-NAME" "Entry names must be unique without regard to case";
  let maps = List.filter (fun d -> d.storage=Public_ledger) c.declarations in
  (match maps with [m] when m.id=c.map && m.value_type=Map_bytes32_uint64 && m.initial_value=Empty_map -> () | _ -> ());
  let map_decl = List.find_opt(fun d->d.id=c.map)c.declarations in
  (match map_decl with Some d when d.storage=Public_ledger && d.initial_value=Empty_map -> () | _ -> fail c.span "MIDNIGHT-MAP" "Exactly one public ledger map must be initialized to the empty map");
  if List.length maps <> 1 then fail c.span "MIDNIGHT-MAP" "Exactly one public ledger map is admitted";
  List.iter(fun d -> span d.span; match d.storage,d.initial_value with
    | Public_ledger,Empty_map when d.id=c.map && d.value_type=Map_bytes32_uint64 -> ()
    | Public_argument,No_initial_value when d.value_type=Bytes32 || d.value_type=Uint64 -> ()
    | _ -> fail d.span "MIDNIGHT-DECLARATION" "Only the empty public map and Bytes<32>/Uint<64> public arguments are admitted") c.declarations;
  let find i = List.find_opt(fun d->d.id=i)c.declarations in
  let public_arguments=List.filter(fun d->d.storage=Public_argument)c.declarations in
  let used_arguments=List.concat_map(fun e->e.arguments)c.entries in
  if List.exists(fun d->not(List.mem d.id used_arguments))public_arguments then
    fail c.span "MIDNIGHT-ARGUMENT" "Every public input must belong to an admitted map entry";
  let rec check_expr expected = function
    | Reference(i,s) -> span s; (match find i with Some d when d.storage=Public_argument && d.value_type=expected -> () | _ -> fail s "MIDNIGHT-REFERENCE" "Reference must name an argument with the required type")
    | Uint64_literal(n,s) -> span s; if expected<>Uint64 || not (let l=String.length n in l>0 && (l=1 || n.[0]<>'0') && String.for_all(fun ch->ch>='0'&&ch<='9')n && (l<20 || (l=20 && String.compare n "18446744073709551615"<=0))) then fail s "MIDNIGHT-UINT64" "Expected a canonical unsigned Uint<64> decimal literal"
    | Map_read {map;key;span=s} -> span s; id s map; if map<>c.map then fail s "MIDNIGHT-MAP-READ" "Read must use the declared map"; check_expr Bytes32 key; if expected<>Uint64 then fail s "MIDNIGHT-TYPE" "Map reads return Uint<64>" in
  let key_ref = function Reference(i,_) -> Some i | _ -> None in
  if c.entries=[] then fail c.span "MIDNIGHT-ENTRY" "At least one map entry is required";
  let same_ids a b = a = b in
  List.iter(fun e -> span e.span; name e.span e.name; List.iter(fun i->match find i with Some d when d.storage=Public_argument -> () | _ -> fail e.span "MIDNIGHT-ARGUMENT" "Entry arguments must be public inputs")e.arguments;
    if e.result_type<>Uint64 then fail e.span "MIDNIGHT-RESULT" "Map entries return Uint<64>";
    (match e.effects with
    | [Return_uint64 {value=Map_read {map;key;_};_}] -> if map<>c.map then fail e.span "MIDNIGHT-MAP-READ" "Read must use the declared map"; check_expr Uint64 (Map_read {map;key;span=e.span}); (match key_ref key with Some k when same_ids e.arguments [k] -> () | _ -> fail e.span "MIDNIGHT-ARGUMENT" "Read entry accepts only its key argument")
    | [Insert_disclosed {map;key;value;span=s}; Return_uint64 {value=Map_read {map=read_map;key=read_key;_};_}] ->
       span s; if map<>c.map || read_map<>c.map then fail s "MIDNIGHT-MAP-WRITE" "Insert and read must target the declared map";
       check_expr Bytes32 key; check_expr Uint64 value;
       (match key_ref key,key_ref read_key,key_ref value with Some a,Some b,Some v when a=b && same_ids e.arguments [a;v] -> (match find v with Some d when d.value_type=Uint64 -> () | _ -> fail s "MIDNIGHT-MAP-VALUE" "Inserted value must be a public Uint<64> argument") | _ -> fail s "MIDNIGHT-MAP-KEY" "Insert and read entry arguments must be its public key and Uint<64> value"); check_expr Bytes32 read_key
    | _ -> fail e.span "MIDNIGHT-OPERATIONS" "Only a single map read or disclosed insert followed by same-key read is admitted")) c.entries;
  match List.rev !errors with [] -> Ok(Checked c) | es -> Error es
let provenance (Checked c) =
 let id i = `Assoc["frontend",`String i.frontend;"ordinal",`Int i.ordinal] in
 let span s = `Assoc["file",`String s.filename;"lineStart",`Int s.line_start;"columnStart",`Int s.col_start;"lineEnd",`Int s.line_end;"columnEnd",`Int s.col_end] in
 let typ = function Bytes32->`String "Bytes<32>"|Uint64->`String "Uint<64>"|Map_bytes32_uint64->`String "Map<Bytes<32>, Uint<64>>"|Unit->`String "Unit" in
 `Assoc["format",`String map_type_format_id;"frontend",`String c.frontend;"contract",`String c.name;"span",span c.span;
 "map",id c.map;
 "declarations",`List(List.map(fun d->`Assoc["id",id d.id;"name",`String d.name;"type",typ d.value_type;"span",span d.span])c.declarations);
 "entries",`List(List.map(fun e->`Assoc["id",id e.id;"name",`String e.name;"span",span e.span;"arguments",`List(List.map id e.arguments);"operations",`List(List.map(function Insert_disclosed x->`Assoc["kind",`String "disclosed-insert";"span",span x.span]|Return_uint64 x->`Assoc["kind",`String "return-uint64";"span",span x.span])e.effects)])c.entries)]
